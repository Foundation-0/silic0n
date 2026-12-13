"""Linux test driver. Capture output as bytes and check per-child high-water RSS."""
import hashlib
import os
from pathlib import Path
import sys
import tempfile
from time import perf_counter_ns

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
TMP = ROOT / "build" / "tmp"
TMP.mkdir(parents=True, exist_ok=True)
os.environ.update(TMPDIR=str(TMP), TABLEAU_BACKEND="auto", OMP_NUM_THREADS="1",
                  CUDA_VISIBLE_DEVICES="", ASAN_OPTIONS="halt_on_error=1:detect_leaks=1",
                  UBSAN_OPTIONS="halt_on_error=1:print_stacktrace=1")
CORPUS = "certs/corpus.txt"
PYTHON = [sys.executable, "-I", "-B", "python/verify.py"]
FAST, SAN = "build/verify", "build/verify-san"
PEAK = {}


def need(ok, message):
    if not ok:
        raise ValueError(message)


def digest(raw):
    return (hashlib.sha256(raw).hexdigest() + "\n").encode("ascii")


def run(args, backend="auto", reject=False):
    """Time from spawn to wait, including CLI startup, file reads and printing."""
    env = dict(os.environ, TABLEAU_BACKEND=backend)
    with tempfile.TemporaryFile(dir=TMP) as out, tempfile.TemporaryFile(dir=TMP) as err:
        actions = [(os.POSIX_SPAWN_DUP2, out.fileno(), 1), (os.POSIX_SPAWN_DUP2, err.fileno(), 2)]
        start = perf_counter_ns()
        child = os.posix_spawn(args[0], args, env, file_actions=actions)
        _, status, usage = os.wait4(child, 0)
        elapsed = perf_counter_ns() - start
        out.seek(0)
        err.seek(0)
        data, diag = out.read(), err.read()
    code = os.waitstatus_to_exitcode(status)
    need(code == int(reject), f"{args} exit {code}, diagnostics {diag[:500]!r}")
    if reject:
        need(not data and diag.startswith(b"rejected: ") and diag.count(b"\n") == 1,
             f"unclean rejection {args}, {diag[:500]!r}")
    else:
        need(not diag, f"diagnostic output {diag[:500]!r}")
    rss = usage.ru_maxrss
    need(0 < rss < 250*1024, f"RSS {rss} KiB out of bounds")
    PEAK[args[0]] = max(PEAK.get(args[0], 0), rss)
    return data, elapsed, rss
