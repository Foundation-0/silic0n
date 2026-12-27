#!/bin/sh
set -eu
cd "$(dirname "$0")"

echo "[1/6] Checking pre-Python symlink ban and bidirectional SHA256SUMS manifest completeness..."
if [ -L lean/.lake ]; then
    echo "FAIL: lean/.lake is a symlink" >&2
    exit 1
fi
if [ -n "$(find . -path './lean/.lake' -type d -prune -o -type l -print)" ]; then
    echo "FAIL: symlink present in study directory" >&2
    exit 1
fi
if grep -nvE '^[0-9a-f]{64}  [A-Za-z0-9_./-]+$' SHA256SUMS; then
    echo "FAIL: malformed SHA256SUMS line" >&2
    exit 1
fi
if grep -nE '(^|/)\.\.(/|$)|  (.*/)?SHA256SUMS$|  (\.git/|.*/\.git/)' SHA256SUMS; then
    echo "FAIL: forbidden path in SHA256SUMS" >&2
    exit 1
fi
MANIFEST_COUNT="$(wc -l < SHA256SUMS | tr -d ' ')"
if [ "$MANIFEST_COUNT" != "47" ]; then
    echo "FAIL: SHA256SUMS line count $MANIFEST_COUNT != 47" >&2
    exit 1
fi
TMP_FOUND="$(mktemp)"
TMP_LISTED="$(mktemp)"
trap 'rm -f "$TMP_FOUND" "$TMP_LISTED"' EXIT
find . -path './lean/.lake' -type d -prune -o ! -type d ! -path './SHA256SUMS' -print \
    | sed 's|^\./||' | LC_ALL=C sort > "$TMP_FOUND"
awk '{print $2}' SHA256SUMS | LC_ALL=C sort > "$TMP_LISTED"
if ! diff -u "$TMP_LISTED" "$TMP_FOUND"; then
    echo "FAIL: SHA256SUMS file inventory mismatch (missing or unlisted file)" >&2
    exit 1
fi
shasum -a 256 --strict -c SHA256SUMS >/dev/null
echo "Manifest PASS ($MANIFEST_COUNT files exact bidirectional SHA-256 match)"

echo "[2/6] Running packaging, prose, and Lean token hygiene checks..."
if [ -n "$(find . -path './lean/.lake' -type d -prune -o -name "__pycache__" -print)" ]; then
    echo "FAIL: __pycache__ directory present" >&2
    exit 1
fi
if grep -rnE '\bsorry\b|\bsorryAx\b|\badmit\b|\baxiom\b|native_decide|\bFloat\b|\bunsafe\b|implemented_by' \
    lean/InterconnectDoublePhase.lean lean/InterconnectDoublePhase/; then
    echo "FAIL: banned Lean token found" >&2
    exit 1
fi
python3 -I -B - <<'PY'
from pathlib import Path
bad_crlf, bad_host, bad_bin = [], [], []
needles = (b"/" + b"Users/", b"C:\\" + b"Users\\")
for p in sorted(Path(".").rglob("*")):
    if ".lake" in p.parts or not p.is_file():
        continue
    raw = p.read_bytes()
    if b"\r" in raw or "\u2028".encode("utf-8") in raw or "\u2029".encode("utf-8") in raw:
        bad_crlf.append(str(p))
    if any(n in raw for n in needles):
        bad_host.append(str(p))
    if b"\x00" in raw:
        bad_bin.append(str(p))
if bad_crlf:
    raise SystemExit("FAIL: CRLF/LS/PS bytes in " + ", ".join(bad_crlf))
if bad_host:
    raise SystemExit("FAIL: hardcoded host path in " + ", ".join(bad_host))
if bad_bin:
    raise SystemExit("FAIL: binary file in study dir: " + ", ".join(bad_bin))
print("Hygiene PASS (0 banned Lean tokens, 0 host leaks, 0 CRLF/U+2028, 0 binaries, 0 __pycache__)")
PY

echo "[3/6] Building pure-Init Lean v4.36.0 library, running leanchecker --fresh, and checking certificates..."
CHECK_OUT="$(mktemp)"
CERT_OUT="$(mktemp)"
trap 'rm -f "$TMP_FOUND" "$TMP_LISTED" "$CHECK_OUT" "$CERT_OUT"' EXIT
(
    cd lean
    LEAN_NUM_THREADS=1 lake build
    lake env leanchecker --fresh InterconnectDoublePhase.Check
    lake env lean InterconnectDoublePhase/Check.lean >"$CHECK_OUT"
    lake exe check_s2_certs ../data >"$CERT_OUT"
)
CHECK_SHA="$(shasum -a 256 "$CHECK_OUT" | awk '{print $1}')"
CERT_SHA="$(shasum -a 256 "$CERT_OUT" | awk '{print $1}')"
if [ "$CHECK_SHA" != "251164be656df77bc93279f1329f3ae1cdf42eec15d73773f5b00516682c3527" ]; then
    echo "FAIL: Check.lean stdout sha256 mismatch: $CHECK_SHA" >&2
    exit 1
fi
if [ "$CERT_SHA" != "4f674169bf22170fa9d13b37f384acf908ffc724cab65eb06da1705abae60305" ]; then
    echo "FAIL: check_s2_certs stdout sha256 mismatch: $CERT_SHA" >&2
    exit 1
fi
grep -q "ALL_LEAN_CERT_CHECKS_PASSED" "$CERT_OUT"
echo "Lean v4.36.0 + leanchecker --fresh + check_s2_certs PASS (Check=$CHECK_SHA, Certs=$CERT_SHA)"

echo "[4/6] Running 3-mode isolated Python exact-Fraction verifier (-I -B, -I -O -B, -I -B -W error)..."
OUT1="$(mktemp)"
OUT2="$(mktemp)"
OUT3="$(mktemp)"
ERR1="$(mktemp)"
ERR2="$(mktemp)"
ERR3="$(mktemp)"
trap 'rm -f "$TMP_FOUND" "$TMP_LISTED" "$CHECK_OUT" "$CERT_OUT" "$OUT1" "$OUT2" "$OUT3" "$ERR1" "$ERR2" "$ERR3"' EXIT
python3 -I -B verify_s2_double_phase.py --require-lean >"$OUT1" 2>"$ERR1"
python3 -I -O -B verify_s2_double_phase.py --require-lean >"$OUT2" 2>"$ERR2"
python3 -I -B -W error verify_s2_double_phase.py --require-lean >"$OUT3" 2>"$ERR3"
if [ -s "$ERR1" ] || [ -s "$ERR2" ] || [ -s "$ERR3" ]; then
    echo "FAIL: non-empty stderr during 3-mode verification" >&2
    cat "$ERR1" "$ERR2" "$ERR3" >&2
    exit 1
fi
diff -u "$OUT1" "$OUT2"
diff -u "$OUT1" "$OUT3"
echo "3-mode -I parity PASS (stdout sha256: $(shasum -a 256 "$OUT1" | awk '{print $1}'))"

echo "[5/6] Running pinned 78-case kind-pinned Aletheia #171-#175 fault suite..."
FAULT_OUT="$(python3 -I -B verify_s2_double_phase.py --fault-test)"
echo "$FAULT_OUT"
python3 -I -B - "$FAULT_OUT" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
if d.get("fault_test") != "PASS" or d.get("passed") != 78 or d.get("total") != 78 or d.get("distinct_codes") != 45:
    raise SystemExit(f"FAIL: unexpected fault summary {d}")
PY

echo "[6/6] Grading data/s2_verdict.json and running vendored counterfactual-harness self-test..."
python3 -I -B -c 'import runpy, sys; sys.path.insert(0, "vendor"); sys.argv = ["counterfactual_harness", "grade", "data/s2_verdict.json"]; runpy.run_module("counterfactual_harness", run_name="__main__")' >"$OUT1"
python3 -I -B - "$OUT1" <<'PY'
import json, sys
g = json.loads(open(sys.argv[1], encoding="utf-8").read())
if g.get("all_gates_passed") is not True or g.get("final_score") != "0.826407416976":
    raise SystemExit(f"FAIL: unexpected harness grade {g}")
print(f"counterfactual-harness CLI PASS (all_gates_passed=True, final_score={g['final_score']})")
PY
python3 -I -B -c 'import runpy, sys; sys.path.insert(0, "vendor"); sys.argv = ["counterfactual_harness", "self-test"]; runpy.run_module("counterfactual_harness", run_name="__main__")' >"$OUT1" 2>"$ERR1"
if grep -vE '^(network isolation: unavailable|[[:space:]]*)$' "$ERR1" >/dev/null 2>&1; then
    cat "$ERR1" >&2
    exit 1
fi
python3 -I -B - "$OUT1" <<'PY'
import json, sys
s = json.loads(open(sys.argv[1], encoding="utf-8").read())
if s.get("all_passed") is not True or s.get("faults_planted") != 13 or s.get("faults_rejected") != 13:
    raise SystemExit(f"FAIL: unexpected harness self-test {s}")
print(f"counterfactual-harness self-test PASS ({s['faults_rejected']}/{s['faults_planted']} faults rejected)")
PY

echo "ALL_R4_CHECKS_PASSED"
