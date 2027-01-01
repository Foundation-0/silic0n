#!/bin/sh
set -eu
cd "$(dirname "$0")"
export CUDA_VISIBLE_DEVICES=""
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
sha256sum -c SHA256SUMS
for flags in '-I -B' '-I -O -B' '-I -B -W error'
do
    printf 'Checking Python modes %s\n' "$flags"
    python3 $flags yosys_verify_zeroskip.py > "$out/RESULTS.json"
    python3 $flags stress.py > "$out/STRESS.json"
    cmp RESULTS.json "$out/RESULTS.json"
    cmp STRESS.json "$out/STRESS.json"
    sha256sum -c SHA256SUMS
done
