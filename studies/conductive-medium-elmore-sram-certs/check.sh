#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d "$PWD/.check.XXXXXXXX")
cleanup() {
    cd "$work" || return
    if [[ -d .lake ]]; then
        lake clean
        rmdir .lake
    fi
    for item in *; do
        if [[ -f "$item" ]]; then unlink "$item"; fi
    done
    cd ..
    rmdir "$work"
}
trap cleanup EXIT
oracle=python/verify_conductive_elmore.py
python3 -I -B "$oracle" > "$work/reference"
python3 -I -O -B "$oracle" > "$work/optimized"
python3 -I -B -W error "$oracle" > "$work/warnings"
cmp "$work/reference" "$work/optimized"
cmp "$work/reference" "$work/warnings"
sha256sum --check certificate.json.sha256
# Regenerate away from the originals, including the digest.
(cd "$work" && python3 -I -B "../$oracle" --write > generated)
cmp "$work/reference" "$work/generated"
cmp certificate.json "$work/certificate.json"
cmp certificate.json.sha256 "$work/certificate.json.sha256"

flags=(-std=c11 -Wall -Wextra -Werror -pedantic)
source_file=src/conductive_elmore_cert.c
"${CC:-cc}" "${flags[@]}" -O3 "$source_file" -o "$work/fast"
"${CC:-cc}" "${flags[@]}" -O1 -g -fsanitize=address,undefined "$source_file" -o "$work/san"
"$work/fast" --bench < certificate.json > "$work/fast.out"
UBSAN_OPTIONS=halt_on_error=1 "$work/san" < certificate.json > "$work/san.out"
cmp "$work/reference" "$work/fast.out"
cmp "$work/reference" "$work/san.out"
cat "$work/reference"

# Exercise both readers on modified files with freshly computed digests.
python3 -I -B - "$work" <<'PY'
import hashlib
import json
import pathlib
import subprocess
import sys

work = pathlib.Path(sys.argv[1])
cert = work / "certificate.json"
raw = cert.read_bytes()
doc = json.loads(raw)
cases = [raw[:-2], raw + b" ", raw.replace(b"[1,", b"[01,", 1),
         raw.replace(b"[1,", b"[" + b"9"*60 + b",", 1)]
for rows in doc.values():
    rows[0][-1] += 1
    cases.append((json.dumps(doc, separators=(",", ":")) + "\n").encode())
    rows[0][-1] -= 1
for bad in cases:
    cert.write_bytes(bad)
    (work / "certificate.json.sha256").write_text(
        hashlib.sha256(bad).hexdigest() + "  certificate.json\n")
    for command in [[sys.executable, "-I", "-B", "../python/verify_conductive_elmore.py"],
                    ["./fast"], ["./san"]]:
        result = subprocess.run(command, input=bad, cwd=work, capture_output=True)
        if result.returncode != 1 or b"runtime error:" in result.stderr or b"Sanitizer" in result.stderr:
            raise SystemExit(f"unexpected rejection behavior for {command}: {result.stderr!r}")
print(f"forged files rejected per reader={len(cases)}")
PY

# A fresh copy keeps the checkout clean and avoids relying on cached proofs.
cp lean/{ConductiveElmoreCert.lean,lean-toolchain,lakefile.toml,lake-manifest.json} "$work"
(
    cd "$work"
    lake build > build.log 2>&1 || { cat build.log; exit 1; }
    lake env python3 -I -B - <<'PY'
from pathlib import Path
import resource
import subprocess

src = Path("ConductiveElmoreCert.lean").read_text().splitlines()
names = [line.split()[1] for line in src if line.startswith("theorem ")]
prints = [line.split()[2] for line in src if line.startswith("#print axioms ")]
log = Path("build.log").read_text()
if len(names) < 45 or names != prints or "depends on axioms:" in log:
    raise SystemExit("theorem coverage or dependencies")
for name in names:
    if log.count(f"'{name}' does not depend on any axioms") != 1:
        raise SystemExit("missing clean dependency report for " + name)
print(f"lake build passed, {len(names)} theorems with empty dependencies")
checker = Path.home() / ".local/bin/leanchecker"
subprocess.run([checker, "--fresh", "ConductiveElmoreCert"], check=True)
peak = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
print(f"fresh kernel replay passed, peak RSS={peak} KiB")
if peak >= 200 * 1024:
    raise SystemExit("peak RSS reached 200 MiB")
PY
)
