#!/bin/sh
# Rebuild outside the sealed tree, then compare bytes for every report and all ten mappings.
set -eu
cd "$(dirname "$0")"
export CUDA_VISIBLE_DEVICES="" OMP_NUM_THREADS=1 RAYON_NUM_THREADS=1
sha256sum -c SHA256SUMS
python3 -I -B - <<'PY'
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
root = Path.cwd()
with tempfile.TemporaryDirectory(prefix="tile-check-") as scratch:
    run = Path(scratch)
    for src in root.iterdir():
        if src.suffix in (".sv",".py",".cpp") or src.name == "dualrail.json":
            shutil.copy2(src,run/src.name)
    reference = {}
    for flags in (["-I","-B"],["-I","-O","-B"],["-I","-B","-W","error"]):
        for script in ("tile_common","timed","formal","energy","stress","verify_asynctile"):
            print(*flags,script,flush=True)
            independent = script=="verify_asynctile"
            data = subprocess.check_output([sys.executable,*flags,script+".py"],cwd=root if independent else run)
            if reference.setdefault(script,data)!=data:
                raise ValueError(script+" mode mismatch")
            if script=="tile_common":
                for p in (root/"netlists").glob("*.json"):
                    if p.read_bytes()!=(run/"netlists"/p.name).read_bytes():
                        raise ValueError(p.name)
            if script in ("energy","formal","stress"):
                name = script.upper()+".json"
                if (root/name).read_bytes()!=data:
                    raise ValueError(name)
                (run/name).write_bytes(data)
            if independent:
                print(data.decode(),end="")
PY
python3 -I -B verify_asynctile.py --unpinned
sha256sum -c SHA256SUMS
