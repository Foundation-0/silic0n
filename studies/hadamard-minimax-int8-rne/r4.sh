#!/bin/sh
# Reproducible offline verification entrypoint (R4) for Track S1-B:
#   1. Bidirectional pre-Python SHA256SUMS manifest completeness + digest verification
#   2. 3-mode isolated Python (-I) parity check (identical stdout SHA-256 across -I -B, -I -O -B, -I -B -W error)
#   3. 60 kind-pinned planted-fault tests (each fault MUST fail with its exact error code)
#   4. Pure-Init Lean 4.36.0 fresh kernel verification (lake build + Check.lean + leanchecker --fresh)
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$SCRIPT_DIR"

PY=${PYTHON:-/usr/bin/python3}

TMPDIR_R4=$(mktemp -d "${TMPDIR:-/tmp}/s1b_r4.XXXXXX")
trap 'rm -rf "$TMPDIR_R4"' EXIT INT TERM

echo "[1/4] Verifying bidirectional SHA256SUMS manifest (pre-Python)..."
if [ -L lean/.lake ] || [ -n "$(find . -type l ! -path './lean/.lake/*')" ]; then
  echo "FAIL: symlink forbidden" >&2
  exit 1
fi
if grep -nvE '^[0-9a-f]{64}  [A-Za-z0-9_./-]+$' SHA256SUMS; then
  echo "FAIL: malformed SHA256SUMS line" >&2
  exit 1
fi
awk '{print $2}' SHA256SUMS | LC_ALL=C sort > "$TMPDIR_R4/manifest_files.txt"
find . ! -type d \
  ! -path './SHA256SUMS' \
  ! -path './lean/.lake/*' \
  | sed 's|^\./||' | LC_ALL=C sort > "$TMPDIR_R4/disk_files.txt"
if ! diff -u "$TMPDIR_R4/manifest_files.txt" "$TMPDIR_R4/disk_files.txt"; then
  echo "FAIL: bidirectional manifest file-set mismatch (unmanifested or missing files)" >&2
  exit 1
fi
COUNT_MAN=$(wc -l < "$TMPDIR_R4/manifest_files.txt" | tr -d ' ')
if [ "$COUNT_MAN" -ne 25 ]; then
  echo "FAIL: expected 25 manifested files, got $COUNT_MAN" >&2
  exit 1
fi
shasum -a 256 --strict -c SHA256SUMS

echo "[2/4] Verifying 3-mode isolated Python (-I) stdout parity..."
"$PY" -I -B src/verify_s1b_minimax_int8.py > "$TMPDIR_R4/out_normal.json"
"$PY" -I -O -B src/verify_s1b_minimax_int8.py > "$TMPDIR_R4/out_opt.json"
"$PY" -I -B -W error src/verify_s1b_minimax_int8.py > "$TMPDIR_R4/out_werr.json"

H_NORM=$(shasum -a 256 "$TMPDIR_R4/out_normal.json" | awk '{print $1}')
H_OPT=$(shasum -a 256 "$TMPDIR_R4/out_opt.json" | awk '{print $1}')
H_WERR=$(shasum -a 256 "$TMPDIR_R4/out_werr.json" | awk '{print $1}')
if [ "$H_NORM" != "$H_OPT" ] || [ "$H_NORM" != "$H_WERR" ]; then
  echo "FAIL: 3-mode Python -I stdout parity mismatch ($H_NORM / $H_OPT / $H_WERR)" >&2
  exit 1
fi
echo "3-mode Python -I parity PASS: stdout_sha256=$H_NORM"

echo "[3/4] Running kind-pinned planted-fault tests (--fault-test)..."
"$PY" -I -B src/verify_s1b_minimax_int8.py --fault-test > "$TMPDIR_R4/out_fault.json"
grep -q '"passed": 60' "$TMPDIR_R4/out_fault.json"
grep -q '"total": 60' "$TMPDIR_R4/out_fault.json"
echo "Kind-pinned fault-test PASS: 60/60"

echo "[4/4] Running Pure-Init Lean 4.36.0 kernel verification (lake build + Check.lean + leanchecker --fresh)..."
(
  cd lean
  lake build
  lake env lean Check.lean > "$TMPDIR_R4/live_check.txt"
  lake env leanchecker --fresh S1BMinimax
  lake env leanchecker --fresh Check
  printf 'leanchecker_fresh_exit=0\n' >> "$TMPDIR_R4/live_check.txt"
  if ! diff -u ../data/s1b_lean_axioms_receipt.txt "$TMPDIR_R4/live_check.txt"; then
    echo "FAIL: live Check.lean output differs from data/s1b_lean_axioms_receipt.txt" >&2
    exit 1
  fi
)
echo "Lean 4.36.0 fresh kernel verification PASS"
echo "R4_ALL_CHECKS_PASSED"
