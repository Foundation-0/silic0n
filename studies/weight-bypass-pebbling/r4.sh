#!/bin/sh
# r4.sh - Pass-2 R6-hardened verification script for Track W1:
# Stage-1 pre-Python all-tree symlink ban, strict manifest guard, bidirectional SHA256SUMS,
# full 69/70 non-r4.sh bundle tree pin, early read-only verdict pin, 3-mode isolated Python
# determinism, CS33_NO_INPUT(2), check_w1.py replay, 50-case kind-pinned fault-injection,
# and post-run bidirectional file-set + strict checksum re-verification.
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
cd "$ROOT"

TMPDIR_R4="$(mktemp -d "${TMPDIR:-/tmp}/w1_r4.XXXXXX")"
trap 'rm -rf "$TMPDIR_R4"' EXIT

EXPECTED_MANIFEST_LINES=70
EXPECTED_VERDICT_SHA256="d00b94c4d5cb80ef0fbf0651412b536a2de0bbac5cde3a0ed21099a5079ac981"
EXPECTED_BUNDLE_TREE_SHA256="11a2f9e62571ea062323bb0c01caaa07ab0f117d798456da93d58d1b10aba462"

# 1. Pre-Python symlink ban (everywhere, incl. inside lean/.lake), strict format & path guard,
# bidirectional SHA256SUMS check (tolerates regular local lean/.lake build artifacts),
# full 69/70 non-r4.sh bundle tree pin, and early verdict digest pin BEFORE any Python runs.
if [ -n "$(find . -type l)" ]; then
    echo "r4.sh: symlink forbidden" >&2
    exit 1
fi
if [ ! -f SHA256SUMS ] || [ -n "$(tail -c 1 SHA256SUMS)" ]; then
    echo "r4.sh: missing SHA256SUMS or missing trailing newline" >&2
    exit 1
fi
if grep -nvE '^[0-9a-f]{64}  [A-Za-z0-9._][A-Za-z0-9._/-]*$' SHA256SUMS; then
    echo "r4.sh: malformed SHA256SUMS line" >&2
    exit 1
fi
if grep -nE '  (\.git/|.*/SHA256SUMS$|(.*/)?\.\.(/|$))' SHA256SUMS; then
    echo "r4.sh: forbidden path in SHA256SUMS" >&2
    exit 1
fi
MANIFEST_LINES="$(wc -l < SHA256SUMS | tr -d '[:space:]')"
if [ "$MANIFEST_LINES" -ne "$EXPECTED_MANIFEST_LINES" ]; then
    echo "r4.sh: expected $EXPECTED_MANIFEST_LINES manifest lines, got $MANIFEST_LINES" >&2
    exit 1
fi
find . ! -type d ! -path './SHA256SUMS' ! -path './lean/.lake/*' | sed 's|^\./||' | LC_ALL=C sort > "$TMPDIR_R4/actual.txt"
awk '{print $2}' SHA256SUMS | LC_ALL=C sort > "$TMPDIR_R4/manifest.txt"
if ! cmp -s "$TMPDIR_R4/actual.txt" "$TMPDIR_R4/manifest.txt"; then
    echo "r4.sh: bidirectional manifest mismatch" >&2
    diff -u "$TMPDIR_R4/manifest.txt" "$TMPDIR_R4/actual.txt" >&2 || true
    exit 1
fi
if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 --strict -c SHA256SUMS > /dev/null
    BUNDLE_TREE_SHA="$(grep -v '  r4\.sh$' SHA256SUMS | LC_ALL=C sort -k2 | shasum -a 256 | awk '{print $1}')"
    VERDICT_SHA_BEFORE="$(shasum -a 256 data/w1_verdict.json | awk '{print $1}')"
else
    sha256sum --strict -c SHA256SUMS > /dev/null
    BUNDLE_TREE_SHA="$(grep -v '  r4\.sh$' SHA256SUMS | LC_ALL=C sort -k2 | sha256sum | awk '{print $1}')"
    VERDICT_SHA_BEFORE="$(sha256sum data/w1_verdict.json | awk '{print $1}')"
fi
if [ "$BUNDLE_TREE_SHA" != "$EXPECTED_BUNDLE_TREE_SHA256" ]; then
    echo "r4.sh: bundle non-r4.sh tree digest mismatch: $BUNDLE_TREE_SHA" >&2
    exit 1
fi
if [ "$VERDICT_SHA_BEFORE" != "$EXPECTED_VERDICT_SHA256" ]; then
    echo "r4.sh: pre-run data/w1_verdict.json digest mismatch: $VERDICT_SHA_BEFORE" >&2
    exit 1
fi

# 2. Three-mode isolated Python determinism parity + read-only shipped verdict snapshot
run_mode() {
    out="$1"
    shift
    if ! python3 "$@" src/verify_w1_pebbling.py --out-json "$out"; then
        if [ -f "$out" ]; then
            cat "$out" >&2
        fi
        exit 1
    fi
}

run_mode "$TMPDIR_R4/m1.json" -I -B
run_mode "$TMPDIR_R4/m2.json" -I -O -B
run_mode "$TMPDIR_R4/m3.json" -I -B -W error

cmp -s "$TMPDIR_R4/m1.json" "$TMPDIR_R4/m2.json"
cmp -s "$TMPDIR_R4/m1.json" "$TMPDIR_R4/m3.json"

if command -v shasum >/dev/null 2>&1; then
    VERDICT_SHA_AFTER="$(shasum -a 256 data/w1_verdict.json | awk '{print $1}')"
else
    VERDICT_SHA_AFTER="$(sha256sum data/w1_verdict.json | awk '{print $1}')"
fi
if [ "$VERDICT_SHA_BEFORE" != "$VERDICT_SHA_AFTER" ]; then
    echo "r4.sh: data/w1_verdict.json mutated during verification" >&2
    exit 1
fi

# 3. Independent brute-force finite check replay (lean/checks/check_w1.py)
for part in table tiled spill fork; do
    python3 -I -B lean/checks/check_w1.py "$part" > /dev/null
done

# 4. Law 2b CS33_NO_INPUT exit-2 check on empty directory
mkdir -p "$TMPDIR_R4/empty_dir"
set +e
python3 -I -B src/verify_w1_pebbling.py --root "$TMPDIR_R4/empty_dir" > "$TMPDIR_R4/empty_out.json"
EMPTY_RC=$?
set -e
if [ "$EMPTY_RC" -ne 2 ]; then
    echo "r4.sh: expected CS33_NO_INPUT exit 2, got $EMPTY_RC" >&2
    exit 1
fi

# 5. 50-case kind-pinned fault-injection suite (assert exact 50/50 count!)
python3 -I -B src/verify_w1_pebbling.py --fault-test > "$TMPDIR_R4/faults.json"
python3 -I -B -c '
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
c, t = d.get("caught"), d.get("total")
if not (d.get("fault_test_all_caught") is True and c == 50 and t == 50):
    raise SystemExit(f"fault-test mismatch: {c}/{t}")
' "$TMPDIR_R4/faults.json"

# 6. Post-run strict checksum + tree pin FOLLOWED BY final symlink & bidirectional file-set check
if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 --strict -c SHA256SUMS > /dev/null
    BUNDLE_TREE_SHA_AFTER="$(grep -v '  r4\.sh$' SHA256SUMS | LC_ALL=C sort -k2 | shasum -a 256 | awk '{print $1}')"
else
    sha256sum --strict -c SHA256SUMS > /dev/null
    BUNDLE_TREE_SHA_AFTER="$(grep -v '  r4\.sh$' SHA256SUMS | LC_ALL=C sort -k2 | sha256sum | awk '{print $1}')"
fi
if [ "$BUNDLE_TREE_SHA_AFTER" != "$EXPECTED_BUNDLE_TREE_SHA256" ]; then
    echo "r4.sh: post-run bundle tree digest mismatch: $BUNDLE_TREE_SHA_AFTER" >&2
    exit 1
fi
if [ -n "$(find . -type l)" ]; then
    echo "r4.sh: post-run symlink forbidden" >&2
    exit 1
fi
find . ! -type d ! -path './SHA256SUMS' ! -path './lean/.lake/*' | sed 's|^\./||' | LC_ALL=C sort > "$TMPDIR_R4/actual_after.txt"
if ! cmp -s "$TMPDIR_R4/actual_after.txt" "$TMPDIR_R4/manifest.txt"; then
    echo "r4.sh: post-run bidirectional manifest mismatch" >&2
    diff -u "$TMPDIR_R4/manifest.txt" "$TMPDIR_R4/actual_after.txt" >&2 || true
    exit 1
fi

echo "r4.sh: bidirectional SHA256SUMS (70/70) + Stage-1 69/70 tree & verdict pin + 3-mode -I parity + check_w1.py + CS33_NO_INPUT(2) + 50/50 kind-pinned faults + post-run tree check PASS"
