#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
export PYTHONDONTWRITEBYTECODE=1
export CUDA_VISIBLE_DEVICES=""

if ! command -v sha256sum >/dev/null; then
    sha256sum() { shasum -a 256 "$@"; }
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

python3 -I -B verify_tfp6_s8_codesign.py > "$tmp/r1"
python3 -I -O -B verify_tfp6_s8_codesign.py > "$tmp/r2"
python3 -I -B -W error verify_tfp6_s8_codesign.py > "$tmp/r3"
cmp -s "$tmp/r1" "$tmp/r2"
cmp -s "$tmp/r1" "$tmp/r3"
cat "$tmp/r1"
sha256sum < "$tmp/r1"
sha256sum -c SHA256SUMS
echo "ALL_CHECKS_PASS=1"
