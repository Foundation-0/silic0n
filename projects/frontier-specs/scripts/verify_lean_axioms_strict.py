#!/usr/bin/env python3
"""Fail-closed Pure-Init Lean 4.36.0 zero-axiom and kernel-replay verifier.

Verifies every module in `lean/` with zero exemptions:
1. Self-AST purity (pure stdlib, zero floats/complex, zero ast.Div/ast.Pow,
   zero bare asserts, zero dynamic code execution, zero CRLF).
2. Package metadata and stripped Lean source purity across all 6 modules:
   - `lean-toolchain` == `leanprover/lean4:v4.36.0`
   - `lake-manifest.json` declares `"packages": []`
   - `lakefile.toml` declares no external `require` dependencies and matches
     the expected library targets
   - Zero forbidden axiom/tactic/escape tokens (`import`, `axiom`, `sorry`,
     `sorryAx`, `admit`, `opaque`, `unsafe`, `partial`, `noncomputable`,
     `extern`, `implemented_by`, `csimp`, `native_decide`, `bv_decide`,
     `decide`, `omega`, `simp`, `grind`, `Float`, `lemma`, `example`,
     `run_cmd`, `run_meta`, `initialize`, `builtin_initialize`, `skipKernelTC`,
     `byAsSorry`, `proofAsSorry`, `terminalTacticsAsSorry`, `Classical.choice`,
     `propext`, `Quot.sound`, `Lean.ofReduceBool`, `Lean.trustCompiler`)
   - Positive literal denominators in all `frac` calls
3. Exact 1-to-1 ordered theorem coverage across ALL declared theorems in all
   6 modules and `#print axioms` statements in `lean/VerifyAxioms.lean`
   (zero omitted theorems, zero non-query statements, zero duplicates).
4. Isolated temporary-directory `lake build` (`RC=0`, 0 warnings), uncached
   `lake env lean VerifyAxioms.lean` requiring literal
   `'<Theorem>' does not depend on any axioms` on every theorem, and
   `lake env leanchecker --fresh` (`RC=0`) across all 7 modules.
5. Optional `--negative-controls` probing 4 fail-closed failure modes in
   isolated temp copies (`propext` injection, omitted `#print axioms`,
   `#eval` spoof, forbidden `axiom` declaration).
"""

from __future__ import annotations

import argparse
import ast
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any, Sequence


EXPECTED_TOOLCHAIN = "leanprover/lean4:v4.36.0"

SOURCE_MODULES: tuple[str, ...] = (
    "CausalEndocrineGate",
    "QuorumQuenchingSafety",
    "MultiChannelQSIContraction",
    "HBRIIntertwiner",
    "Packed24Ternary",
    "FlowCutConservation",
)

ALL_LIBRARIES: tuple[str, ...] = SOURCE_MODULES + ("VerifyAxioms",)

HEADLINE_COUNTS: dict[str, int] = {
    "CausalEndocrineGate": 17,
    "QuorumQuenchingSafety": 8,
    "MultiChannelQSIContraction": 13,
    "HBRIIntertwiner": 353,
    "Packed24Ternary": 96,
    "FlowCutConservation": 104,
}

PACKAGE_METADATA_FILES: tuple[str, ...] = (
    "lean-toolchain",
    "lakefile.toml",
    "lake-manifest.json",
    "VerifyAxioms.lean",
)

FORBIDDEN_LEAN_WORDS: tuple[str, ...] = (
    "import",
    "axiom",
    "sorry",
    "sorryAx",
    "admit",
    "opaque",
    "unsafe",
    "partial",
    "noncomputable",
    "extern",
    "implemented_by",
    "csimp",
    "native_decide",
    "bv_decide",
    "decide",
    "omega",
    "simp",
    "grind",
    "Float",
    "lemma",
    "example",
    "run_cmd",
    "run_meta",
    "initialize",
    "builtin_initialize",
    "skipKernelTC",
    "byAsSorry",
    "proofAsSorry",
    "terminalTacticsAsSorry",
    "Classical.choice",
    "propext",
    "Quot.sound",
    "Lean.ofReduceBool",
    "Lean.trustCompiler",
)

_FORBIDDEN_WORD_RE = re.compile(
    r"(?<![A-Za-z0-9_'.])(?:"
    + "|".join(re.escape(w) for w in FORBIDDEN_LEAN_WORDS)
    + r")(?![A-Za-z0-9_'])"
)

_DECL_TOKEN_RE = re.compile(
    r"(?<![A-Za-z0-9_'.])"
    r"(?:@\[[^\]]*\]\s*)*(?:(?:private|protected)\s+)*"
    r"(namespace|section|end|theorem)\s+([A-Za-z_][A-Za-z0-9_'.]*)"
)

_BARE_SECTION_OR_END_RE = re.compile(r"(?m)^[ \t]*(section|end)[ \t]*$")
_IMPORT_LINE_RE = re.compile(r"\Aimport[ \t]+([A-Za-z_][A-Za-z0-9_]*)\Z")
_PRINT_AXIOMS_LINE_RE = re.compile(
    r"\A#print[ \t]+axioms[ \t]+([A-Za-z_][A-Za-z0-9_'.]*)\Z"
)
_FRAC_DEN_LITERAL_RE = re.compile(
    r"(?<![A-Za-z0-9_'.])frac\s+(?:\([^)\n]*\)|[^\s()\n]+)\s+([0-9]+)(?![A-Za-z0-9_'])"
)
_TOML_LIB_NAME_RE = re.compile(
    r"(?ms)^\[\[lean_lib\]\]\s*name\s*=\s*\"([A-Za-z_][A-Za-z0-9_]*)\""
)
_TOML_REQUIRE_RE = re.compile(r"(?m)^\s*\[\[?require\b|^\s*(?:git|path)\s*=")


class LeanStrictVerifyError(Exception):
    """Fail-closed error carrying a machine-readable verification code."""

    def __init__(self, code: str, detail: str) -> None:
        super().__init__(f"{code}: {detail}")
        self.code = code
        self.detail = detail


def require_ok(cond: bool, code: str, detail: str) -> None:
    if type(cond) is not bool or not cond:
        raise LeanStrictVerifyError(code, detail)


def _sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def audit_self_ast(source_path: Path) -> dict[str, Any]:
    """Fail-closed self-AST check forbidding floats, division, powers, bare asserts, and eval."""
    require_ok(
        not source_path.is_symlink() and source_path.is_file(),
        "ERR_SELF_PATH",
        "verifier script must be a regular non-symlink file",
    )
    raw = source_path.read_bytes()
    require_ok(b"\r" not in raw, "ERR_CRLF_DETECTED", "CRLF byte in verifier script")
    src = raw.decode("utf-8")
    tree = ast.parse(src, filename=source_path.name)

    allowed_imports = frozenset(
        (
            "__future__",
            "argparse",
            "ast",
            "hashlib",
            "json",
            "pathlib",
            "re",
            "shutil",
            "subprocess",
            "sys",
            "tempfile",
            "typing",
        )
    )
    forbidden_names = frozenset(
        (
            "fl" + "oat",
            "com" + "plex",
            "p" + "ow",
            "ro" + "und",
            "div" + "mod",
            "ev" + "al",
            "ex" + "ec",
            "com" + "pile",
            "__" + "import__",
            "get" + "attr",
            "set" + "attr",
            "del" + "attr",
            "glo" + "bals",
            "lo" + "cals",
            "va" + "rs",
            "break" + "point",
        )
    )
    forbidden_attrs = frozenset(
        (
            "fl" + "oat",
            "com" + "plex",
            "p" + "ow",
            "ro" + "und",
            "true" + "div",
            "itrue" + "div",
            "from_" + "float",
            "from_" + "decimal",
            "for" + "mat",
            "format_" + "map",
            "__" + "truediv__",
            "__" + "float__",
            "__" + "pow__",
            "__" + "import__",
            "__" + "builtins__",
            "__" + "globals__",
            "__" + "subclasses__",
        )
    )
    float_fmt_codes = frozenset(("f", "F", "e", "E", "g", "G", "%"))

    for node in ast.walk(tree):
        require_ok(not isinstance(node, ast.Assert), "ERR_AST_BARE_ASSERT", "bare assert forbidden")
        require_ok(not isinstance(node, ast.Div), "ERR_AST_FLOAT_DIV", "ast.Div forbidden")
        require_ok(not isinstance(node, ast.Pow), "ERR_AST_POW_OP", "ast.Pow forbidden")
        if isinstance(node, ast.AugAssign):
            require_ok(not isinstance(node.op, ast.Div), "ERR_AST_FLOAT_DIV", "'/=' forbidden")
            require_ok(not isinstance(node.op, ast.Pow), "ERR_AST_POW_OP", "'**=' forbidden")
        if isinstance(node, ast.Constant):
            require_ok(
                type(node.value).__name__ not in ("fl" + "oat", "com" + "plex"),
                "ERR_AST_FLOAT_LITERAL",
                "float/complex literal forbidden",
            )
        if isinstance(node, ast.Import):
            for alias in node.names:
                root = alias.name.split(".", 1)[0]
                require_ok(root in allowed_imports, "ERR_AST_IMPORT", f"import {root}")
        if isinstance(node, ast.ImportFrom):
            require_ok(node.module is not None, "ERR_AST_REL_IMPORT", "relative import forbidden")
            mod_name = node.module if node.module is not None else ""
            root = mod_name.split(".", 1)[0]
            require_ok(root in allowed_imports, "ERR_AST_IMPORT", f"from {root}")
        if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Load):
            require_ok(node.id not in forbidden_names, "ERR_AST_FORBIDDEN_NAME", node.id)
        if isinstance(node, ast.Call) and isinstance(node.func, ast.Name):
            require_ok(node.func.id not in forbidden_names, "ERR_AST_FORBIDDEN_CALL", node.func.id)
        if isinstance(node, ast.Attribute):
            require_ok(node.attr not in forbidden_attrs, "ERR_AST_FORBIDDEN_ATTR", node.attr)
        if isinstance(node, ast.FormattedValue) and node.format_spec is not None:
            for spec_node in ast.walk(node.format_spec):
                if isinstance(spec_node, ast.Constant) and type(spec_node.value) is str:
                    for ch in spec_node.value:
                        require_ok(
                            ch not in float_fmt_codes,
                            "ERR_AST_FLOAT_FMT",
                            f"float format spec {spec_node.value!r}",
                        )
        if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Mod):
            if isinstance(node.left, ast.Constant) and type(node.left.value) is str:
                raise LeanStrictVerifyError("ERR_AST_PERCENT_FMT", "str % formatting forbidden")

    return {"ast_purity": "PASS", "bare_asserts": 0, "float_literals": 0}


def _load_strict_json(raw_text: str, label: str) -> Any:
    def _reject_dup_pairs(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
        out: dict[str, Any] = {}
        for key, val in pairs:
            require_ok(key not in out, "ERR_JSON_DUP_KEY", f"{label}: duplicate key {key!r}")
            out[key] = val
        return out

    def _reject_const(token: str) -> Any:
        raise LeanStrictVerifyError("ERR_JSON_CONST", f"{label}: forbidden constant {token!r}")

    try:
        return json.loads(
            raw_text,
            object_pairs_hook=_reject_dup_pairs,
            parse_constant=_reject_const,
        )
    except json.JSONDecodeError as exc:
        raise LeanStrictVerifyError("ERR_JSON_DECODE", f"{label}: invalid JSON ({exc})") from exc


def strip_lean_comments_and_strings(source: str, label: str) -> str:
    """Strip Lean line/nested-block comments, strings, and char literals preserving line numbers."""
    out: list[str] = []
    idx = 0
    length = len(source)
    block_depth = 0

    while idx < length:
        ch = source[idx]
        nxt = source[idx + 1] if idx + 1 < length else ""

        if block_depth > 0:
            if ch == "/" and nxt == "-":
                block_depth += 1
                out.append("  ")
                idx += 2
            elif ch == "-" and nxt == "/":
                block_depth -= 1
                out.append("  ")
                idx += 2
            elif ch == "\n":
                out.append("\n")
                idx += 1
            else:
                out.append(" ")
                idx += 1
            continue

        if ch == "/" and nxt == "-":
            block_depth = 1
            out.append("  ")
            idx += 2
            continue

        if ch == "-" and nxt == "-":
            while idx < length and source[idx] != "\n":
                out.append(" ")
                idx += 1
            continue

        if ch == '"':
            out.append(" ")
            idx += 1
            closed = False
            while idx < length:
                c_str = source[idx]
                if c_str == "\\":
                    require_ok(
                        idx + 1 < length,
                        "ERR_UNCLOSED_STRING",
                        f"{label}: trailing backslash in string",
                    )
                    out.append("  ")
                    idx += 2
                elif c_str == '"':
                    out.append(" ")
                    idx += 1
                    closed = True
                    break
                elif c_str == "\n":
                    out.append("\n")
                    idx += 1
                else:
                    out.append(" ")
                    idx += 1
            require_ok(closed, "ERR_UNCLOSED_STRING", f"{label}: unclosed string literal")
            continue

        if ch == "'":
            prev = source[idx - 1] if idx > 0 else ""
            is_ident_prime = prev.isalnum() or prev in ("_", "'")
            if not is_ident_prime:
                if idx + 2 < length and source[idx + 1] != "\\" and source[idx + 1] != "\n" and source[idx + 2] == "'":
                    out.append("   ")
                    idx += 3
                    continue
                if idx + 3 < length and source[idx + 1] == "\\" and source[idx + 2] != "\n" and source[idx + 3] == "'":
                    out.append("    ")
                    idx += 4
                    continue

        out.append(ch)
        idx += 1

    require_ok(
        block_depth == 0,
        "ERR_UNTERMINATED_COMMENT",
        f"{label}: unclosed block comment (depth {block_depth})",
    )
    return "".join(out)


def extract_module_theorems(stripped_src: str, filename: str) -> tuple[list[str], dict[str, int]]:
    """Verify purity of a stripped Lean module and extract ordered qualified theorem names."""
    bad_word = _FORBIDDEN_WORD_RE.search(stripped_src)
    if bad_word is not None:
        line_no = stripped_src.count("\n", 0, bad_word.start()) + 1
        raise LeanStrictVerifyError(
            "ERR_FORBIDDEN_LEAN_TOKEN",
            f"{filename}:{line_no}: forbidden token {bad_word.group(0)!r}",
        )

    bare_sec = _BARE_SECTION_OR_END_RE.search(stripped_src)
    if bare_sec is not None:
        line_no = stripped_src.count("\n", 0, bare_sec.start()) + 1
        raise LeanStrictVerifyError(
            "ERR_BARE_SECTION_OR_END",
            f"{filename}:{line_no}: bare {bare_sec.group(1)!r} not permitted",
        )

    for m_frac in _FRAC_DEN_LITERAL_RE.finditer(stripped_src):
        den_val = int(m_frac.group(1))
        if den_val < 1:
            line_no = stripped_src.count("\n", 0, m_frac.start()) + 1
            raise LeanStrictVerifyError(
                "ERR_NONPOSITIVE_FRAC_DEN",
                f"{filename}:{line_no}: non-positive frac denominator {den_val}",
            )

    ns_stack: list[str] = []
    theorems: list[str] = []
    seen: set[str] = set()
    ns_counts: dict[str, int] = {}

    for m_decl in _DECL_TOKEN_RE.finditer(stripped_src):
        kw = m_decl.group(1)
        ident = m_decl.group(2)
        line_no = stripped_src.count("\n", 0, m_decl.start()) + 1
        if kw == "section":
            raise LeanStrictVerifyError(
                "ERR_SECTION_FORBIDDEN",
                f"{filename}:{line_no}: section {ident!r} not permitted",
            )
        if kw == "namespace":
            for part in ident.split("."):
                ns_stack.append(part)
        elif kw == "end":
            parts = ident.split(".")
            require_ok(
                len(ns_stack) >= len(parts) and ns_stack[-len(parts) :] == parts,
                "ERR_MISMATCHED_END",
                f"{filename}:{line_no}: mismatched 'end {ident}' for stack {ns_stack!r}",
            )
            del ns_stack[-len(parts) :]
        elif kw == "theorem":
            qual = ".".join(ns_stack + [ident]) if ns_stack else ident
            require_ok(
                qual not in seen,
                "ERR_DUPLICATE_THEOREM",
                f"{filename}:{line_no}: duplicate theorem {qual!r}",
            )
            seen.add(qual)
            theorems.append(qual)
            ns_key = ".".join(ns_stack) if ns_stack else "<root>"
            ns_counts[ns_key] = ns_counts.get(ns_key, 0) + 1

    require_ok(
        not ns_stack,
        "ERR_UNCLOSED_NAMESPACE",
        f"{filename}: unclosed namespace stack {ns_stack!r}",
    )
    require_ok(len(theorems) > 0, "ERR_ZERO_THEOREMS", f"{filename}: zero theorems extracted")
    return theorems, ns_counts


def extract_verify_axioms_queries(stripped_verify: str) -> list[str]:
    """Parse VerifyAxioms.lean strictly: only allowed imports + ordered `#print axioms` queries."""
    nonempty_lines: list[tuple[int, str]] = []
    for idx, raw_line in enumerate(stripped_verify.splitlines(), start=1):
        clean_line = raw_line.strip()
        if clean_line:
            nonempty_lines.append((idx, clean_line))

    require_ok(len(nonempty_lines) > 0, "ERR_EMPTY_VERIFY_AXIOMS", "VerifyAxioms.lean is empty")

    imported: list[str] = []
    queries: list[str] = []
    seen_queries: set[str] = set()
    in_imports = True

    for line_no, stmt in nonempty_lines:
        m_imp = _IMPORT_LINE_RE.match(stmt)
        if m_imp is not None and in_imports:
            mod = m_imp.group(1)
            require_ok(
                mod in SOURCE_MODULES,
                "ERR_DISALLOWED_IMPORT",
                f"VerifyAxioms.lean:{line_no}: disallowed import {mod!r}",
            )
            require_ok(
                mod not in imported,
                "ERR_DUPLICATE_IMPORT",
                f"VerifyAxioms.lean:{line_no}: duplicate import {mod!r}",
            )
            imported.append(mod)
            continue

        in_imports = False
        m_print = _PRINT_AXIOMS_LINE_RE.match(stmt)
        require_ok(
            m_print is not None,
            "ERR_FORBIDDEN_VERIFY_STMT",
            f"VerifyAxioms.lean:{line_no}: disallowed statement {stmt!r}",
        )
        qual = m_print.group(1) if m_print is not None else ""
        require_ok(
            qual not in seen_queries,
            "ERR_DUPLICATE_PRINT_AXIOMS",
            f"VerifyAxioms.lean:{line_no}: duplicate #print axioms {qual!r}",
        )
        seen_queries.add(qual)
        queries.append(qual)

    require_ok(
        set(imported) == set(SOURCE_MODULES),
        "ERR_INCOMPLETE_IMPORTS",
        f"VerifyAxioms.lean imports {imported!r} != expected {list(SOURCE_MODULES)!r}",
    )
    require_ok(len(queries) > 0, "ERR_ZERO_VERIFY_QUERIES", "VerifyAxioms.lean has zero queries")
    return queries


def stage_clean_package(lean_dir: Path, dst_dir: Path) -> None:
    package_files = PACKAGE_METADATA_FILES + tuple(f"{m}.lean" for m in SOURCE_MODULES)
    for fname in package_files:
        src = lean_dir.joinpath(fname)
        require_ok(
            not src.is_symlink() and src.is_file(),
            "ERR_MISSING_PACKAGE_FILE",
            f"missing or symlinked package file: {fname}",
        )
        shutil.copy2(src, dst_dir.joinpath(fname))


def verify_lean_package(
    lean_dir: Path,
    run_leanchecker: bool = True,
) -> dict[str, Any]:
    """Verify static purity, 1-to-1 theorem coverage, isolated build, [] axioms, and leanchecker."""
    require_ok(
        lean_dir.exists() and lean_dir.is_dir() and not lean_dir.is_symlink(),
        "ERR_INVALID_LEAN_DIR",
        f"invalid Lean directory: {lean_dir.name!r}",
    )

    package_files = PACKAGE_METADATA_FILES + tuple(f"{m}.lean" for m in SOURCE_MODULES)
    source_hashes: dict[str, str] = {}
    raw_texts: dict[str, str] = {}

    for fname in package_files:
        fpath = lean_dir.joinpath(fname)
        require_ok(
            not fpath.is_symlink() and fpath.is_file(),
            "ERR_MISSING_PACKAGE_FILE",
            f"missing or symlinked package file: {fname}",
        )
        raw_bytes = fpath.read_bytes()
        require_ok(b"\r" not in raw_bytes, "ERR_CRLF_DETECTED", f"{fname}: CRLF/CR detected")
        try:
            text = raw_bytes.decode("utf-8")
        except UnicodeDecodeError as exc:
            raise LeanStrictVerifyError("ERR_INVALID_UTF8", f"{fname}: {exc}") from exc
        source_hashes[fname] = _sha256_bytes(raw_bytes)
        raw_texts[fname] = text

    toolchain = raw_texts["lean-toolchain"].strip()
    require_ok(
        toolchain == EXPECTED_TOOLCHAIN,
        "ERR_TOOLCHAIN_MISMATCH",
        f"expected {EXPECTED_TOOLCHAIN!r}, got {toolchain!r}",
    )

    manifest_obj = _load_strict_json(raw_texts["lake-manifest.json"], "lake-manifest.json")
    require_ok(
        isinstance(manifest_obj, dict) and manifest_obj.get("packages") == [],
        "ERR_MANIFEST_PACKAGES_NONEMPTY",
        "lake-manifest.json must declare strictly empty 'packages': []",
    )

    lakefile_text = raw_texts["lakefile.toml"]
    require_ok(
        _TOML_REQUIRE_RE.search(lakefile_text) is None,
        "ERR_LAKEFILE_EXTERNAL_REQUIRE",
        "lakefile.toml must not declare external dependencies",
    )
    lib_names = _TOML_LIB_NAME_RE.findall(lakefile_text)
    require_ok(
        lib_names == list(ALL_LIBRARIES),
        "ERR_LAKEFILE_TARGETS_MISMATCH",
        f"lakefile.toml libs {lib_names!r} != {list(ALL_LIBRARIES)!r}",
    )

    declared_theorems: list[str] = []
    module_theorem_counts: dict[str, int] = {}
    namespace_theorem_counts: dict[str, dict[str, int]] = {}

    for mod in SOURCE_MODULES:
        fname = f"{mod}.lean"
        stripped = strip_lean_comments_and_strings(raw_texts[fname], fname)
        mod_thms, ns_counts = extract_module_theorems(stripped, fname)
        module_theorem_counts[mod] = len(mod_thms)
        namespace_theorem_counts[mod] = ns_counts
        declared_theorems.extend(mod_thms)

    stripped_verify = strip_lean_comments_and_strings(
        raw_texts["VerifyAxioms.lean"], "VerifyAxioms.lean"
    )
    verify_queries = extract_verify_axioms_queries(stripped_verify)

    declared_set = set(declared_theorems)
    verify_set = set(verify_queries)
    require_ok(
        declared_set == verify_set,
        "ERR_THEOREM_COVERAGE_MISMATCH",
        f"missing_in_verify={sorted(declared_set - verify_set)[:5]}, "
        f"extra_in_verify={sorted(verify_set - declared_set)[:5]}",
    )
    require_ok(
        declared_theorems == verify_queries,
        "ERR_THEOREM_ORDER_MISMATCH",
        "declared theorem order differs from VerifyAxioms.lean",
    )

    with tempfile.TemporaryDirectory(prefix="frontier_specs_lean_check_") as tmp_str:
        tmp_dir = Path(tmp_str)
        stage_clean_package(lean_dir, tmp_dir)

        build_proc = subprocess.run(
            ["lake", "build"],
            cwd=tmp_dir,
            capture_output=True,
            text=True,
            check=False,
        )
        require_ok(
            build_proc.returncode == 0,
            "ERR_LAKE_BUILD_FAILED",
            f"rc={build_proc.returncode}: {(build_proc.stderr or build_proc.stdout).strip()[:300]}",
        )
        require_ok(
            build_proc.stderr.strip() == "",
            "ERR_LAKE_BUILD_STDERR",
            build_proc.stderr.strip()[:300],
        )
        lower_build_out = build_proc.stdout.lower()
        require_ok(
            "warning:" not in lower_build_out and "error:" not in lower_build_out,
            "ERR_LAKE_BUILD_WARNINGS",
            build_proc.stdout.strip()[:300],
        )

        olean_hashes: dict[str, str] = {}
        for lib in ALL_LIBRARIES:
            olean_path = tmp_dir.joinpath(".lake", "build", "lib", "lean", f"{lib}.olean")
            require_ok(
                olean_path.is_file(),
                "ERR_MISSING_OLEAN",
                f"missing built artifact: {lib}.olean",
            )
            olean_hashes[f"{lib}.olean"] = _sha256_bytes(olean_path.read_bytes())

        verify_proc = subprocess.run(
            ["lake", "env", "lean", "VerifyAxioms.lean"],
            cwd=tmp_dir,
            capture_output=True,
            text=True,
            check=False,
        )
        require_ok(
            verify_proc.returncode == 0,
            "ERR_VERIFY_AXIOMS_FAILED",
            f"rc={verify_proc.returncode}: {verify_proc.stderr.strip()[:300]}",
        )
        require_ok(
            verify_proc.stderr.strip() == "",
            "ERR_VERIFY_AXIOMS_STDERR",
            verify_proc.stderr.strip()[:300],
        )

        out_lines = verify_proc.stdout.splitlines()
        require_ok(
            len(out_lines) == len(declared_theorems),
            "ERR_AXIOM_LINE_COUNT",
            f"stdout lines {len(out_lines)} != theorem count {len(declared_theorems)}",
        )

        for idx, thm in enumerate(declared_theorems):
            actual_line = out_lines[idx]
            if "depends on axioms:" in actual_line:
                raise LeanStrictVerifyError("ERR_NONEMPTY_AXIOMS", actual_line)
            expected_line = f"'{thm}' does not depend on any axioms"
            require_ok(
                actual_line == expected_line,
                "ERR_UNEXPECTED_AXIOM_OUTPUT",
                f"index {idx} ({thm}): expected {expected_line!r}, got {actual_line!r}",
            )

        leanchecker_status: dict[str, str] = {}
        if run_leanchecker:
            procs: dict[str, subprocess.Popen[str]] = {}
            for lib in ALL_LIBRARIES:
                procs[lib] = subprocess.Popen(
                    ["lake", "env", "leanchecker", "--fresh", lib],
                    cwd=tmp_dir,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                    text=True,
                )
            for lib in ALL_LIBRARIES:
                c_out, c_err = procs[lib].communicate()
                rc = procs[lib].returncode
                require_ok(
                    rc == 0,
                    "ERR_LEANCHECKER_FRESH_FAILED",
                    f"{lib} rc={rc}: {c_err.strip()[:200]}",
                )
                combined = f"{c_out}\n{c_err}".lower()
                require_ok(
                    "error" not in combined and "failed" not in combined,
                    "ERR_LEANCHECKER_ERROR_TEXT",
                    f"{lib}: {combined.strip()[:200]}",
                )
                leanchecker_status[lib] = "PASS"

    headline_total = sum(HEADLINE_COUNTS.values())
    return {
        "forbidden_axiom_count": 0,
        "headline_manifest_theorems": headline_total,
        "lake_build_rc": 0,
        "lake_build_warnings": 0,
        "lake_manifest_external_packages": 0,
        "lean_toolchain": toolchain,
        "leanchecker_fresh": leanchecker_status,
        "module_theorem_counts": module_theorem_counts,
        "namespace_theorem_counts": namespace_theorem_counts,
        "olean_sha256": olean_hashes,
        "one_to_one_verify_axioms_match": True,
        "source_sha256": source_hashes,
        "status": "PASS",
        "total_declared_theorems": len(declared_theorems),
        "zero_axiom_verified_count": len(declared_theorems),
    }


def run_negative_controls(lean_dir: Path) -> list[dict[str, str]]:
    """Verify fail-closed rejection on 4 independent mutation probes in isolated temp dirs."""
    controls: list[dict[str, str]] = []

    # 1. Inject a Classical.em-using theorem + matching #print axioms -> ERR_NONEMPTY_AXIOMS
    with tempfile.TemporaryDirectory(prefix="frontier_nc_propext_") as tmp_str:
        mut_dir = Path(tmp_str)
        stage_clean_package(lean_dir, mut_dir)
        fc_path = mut_dir.joinpath("FlowCutConservation.lean")
        va_path = mut_dir.joinpath("VerifyAxioms.lean")
        fc_src = fc_path.read_text(encoding="utf-8")
        require_ok(
            fc_src.rstrip().endswith("end FlowCutConservation"),
            "ERR_NC_SETUP",
            "FlowCutConservation.lean must end with 'end FlowCutConservation'",
        )
        injected = (
            "\ntheorem nc_classical_em_probe (P : Prop) : P ∨ ¬P := Classical.em P\n"
            "\nend FlowCutConservation\n"
        )
        fc_path.write_text(
            fc_src.rstrip()[: -len("end FlowCutConservation")] + injected,
            encoding="utf-8",
        )
        va_path.write_text(
            va_path.read_text(encoding="utf-8") + "#print axioms FlowCutConservation.nc_classical_em_probe\n",
            encoding="utf-8",
        )
        caught: str | None = None
        try:
            verify_lean_package(mut_dir, run_leanchecker=False)
        except LeanStrictVerifyError as exc:
            caught = exc.code
        require_ok(
            caught == "ERR_NONEMPTY_AXIOMS",
            "ERR_NC_NONEMPTY_AXIOM_ESCAPED",
            f"expected ERR_NONEMPTY_AXIOMS, got {caught}",
        )
        controls.append({"control_id": "NC_01_CLASSICAL_EM_AXIOM_INJECTION", "caught_code": "ERR_NONEMPTY_AXIOMS"})

    # 2. Omit one #print axioms line from VerifyAxioms.lean -> ERR_THEOREM_COVERAGE_MISMATCH
    with tempfile.TemporaryDirectory(prefix="frontier_nc_omit_") as tmp_str:
        mut_dir = Path(tmp_str)
        stage_clean_package(lean_dir, mut_dir)
        va_path = mut_dir.joinpath("VerifyAxioms.lean")
        lines = va_path.read_text(encoding="utf-8").splitlines()
        target_line = "#print axioms Packed24Ternary.T_A11_lut_gemv_exact_equivalence"
        dropped = [ln for ln in lines if ln.strip() != target_line]
        require_ok(len(dropped) == len(lines) - 1, "ERR_NC_SETUP", "failed to drop target line")
        va_path.write_text("\n".join(dropped) + "\n", encoding="utf-8")
        caught = None
        try:
            verify_lean_package(mut_dir, run_leanchecker=False)
        except LeanStrictVerifyError as exc:
            caught = exc.code
        require_ok(
            caught == "ERR_THEOREM_COVERAGE_MISMATCH",
            "ERR_NC_OMIT_ESCAPED",
            f"expected ERR_THEOREM_COVERAGE_MISMATCH, got {caught}",
        )
        controls.append({"control_id": "NC_02_OMITTED_PRINT_AXIOMS", "caught_code": "ERR_THEOREM_COVERAGE_MISMATCH"})

    # 3. Spoof stdout via #eval IO.println in VerifyAxioms.lean -> ERR_FORBIDDEN_VERIFY_STMT
    with tempfile.TemporaryDirectory(prefix="frontier_nc_eval_") as tmp_str:
        mut_dir = Path(tmp_str)
        stage_clean_package(lean_dir, mut_dir)
        va_path = mut_dir.joinpath("VerifyAxioms.lean")
        va_path.write_text(
            va_path.read_text(encoding="utf-8") + '#eval IO.println "spoof"\n',
            encoding="utf-8",
        )
        caught = None
        try:
            verify_lean_package(mut_dir, run_leanchecker=False)
        except LeanStrictVerifyError as exc:
            caught = exc.code
        require_ok(
            caught == "ERR_FORBIDDEN_VERIFY_STMT",
            "ERR_NC_EVAL_ESCAPED",
            f"expected ERR_FORBIDDEN_VERIFY_STMT, got {caught}",
        )
        controls.append({"control_id": "NC_03_EVAL_SPOOF_STATEMENT", "caught_code": "ERR_FORBIDDEN_VERIFY_STMT"})

    # 4. Inject forbidden `axiom` declaration into HBRIIntertwiner.lean -> ERR_FORBIDDEN_LEAN_TOKEN
    with tempfile.TemporaryDirectory(prefix="frontier_nc_axiom_") as tmp_str:
        mut_dir = Path(tmp_str)
        stage_clean_package(lean_dir, mut_dir)
        hbri_path = mut_dir.joinpath("HBRIIntertwiner.lean")
        hbri_path.write_text(
            hbri_path.read_text(encoding="utf-8") + "\naxiom nc_bad_ax : False\n",
            encoding="utf-8",
        )
        caught = None
        try:
            verify_lean_package(mut_dir, run_leanchecker=False)
        except LeanStrictVerifyError as exc:
            caught = exc.code
        require_ok(
            caught == "ERR_FORBIDDEN_LEAN_TOKEN",
            "ERR_NC_AXIOM_ESCAPED",
            f"expected ERR_FORBIDDEN_LEAN_TOKEN, got {caught}",
        )
        controls.append({"control_id": "NC_04_FORBIDDEN_AXIOM_KEYWORD", "caught_code": "ERR_FORBIDDEN_LEAN_TOKEN"})

    return controls


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Fail-closed Pure-Init Lean 4.36.0 zero-axiom & kernel-replay verifier."
    )
    parser.add_argument(
        "--lean-dir",
        type=Path,
        default=None,
        help="Path to Lean package directory (defaults to ../lean relative to script).",
    )
    parser.add_argument(
        "--no-leanchecker",
        action="store_true",
        help="Skip leanchecker --fresh replay (useful for fast multi-mode determinism checks).",
    )
    parser.add_argument(
        "--negative-controls",
        action="store_true",
        help="Run 4 fail-closed negative control probes in isolated temp directories.",
    )
    args = parser.parse_args(argv)

    script_path = Path(__file__).resolve()
    lean_dir = (
        args.lean_dir.resolve()
        if args.lean_dir is not None
        else script_path.parent.parent.joinpath("lean")
    )

    try:
        self_audit = audit_self_ast(script_path)
        lean_report = verify_lean_package(
            lean_dir, run_leanchecker=not args.no_leanchecker
        )
        controls: list[dict[str, str]] = []
        if args.negative_controls:
            controls = run_negative_controls(lean_dir)
    except LeanStrictVerifyError as exc:
        sys.stderr.write(f"FATAL [{exc.code}]: {exc.detail}\n")
        return 1

    payload: dict[str, Any] = {
        "schema": "aletheia.frontier_specs_lean_strict.v1",
        "status": "PASS",
        "self_ast_audit": self_audit,
        "lean_verification": lean_report,
        "negative_controls_passed": len(controls),
        "negative_controls": controls,
    }
    canon = json.dumps(payload, sort_keys=True, separators=(",", ":"), allow_nan=False).encode("utf-8")
    envelope = {
        "payload_sha256": _sha256_bytes(canon),
        "payload": payload,
    }
    sys.stdout.write(json.dumps(envelope, indent=2, sort_keys=True, allow_nan=False) + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
