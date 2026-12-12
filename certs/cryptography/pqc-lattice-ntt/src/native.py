"""Checked conversion and a narrow binding to the batched C11 interface."""

import ctypes as ct
import os
from pathlib import Path
import subprocess
import sys

if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))

from exact import N

ISA = ("scalar", "AVX2", "AVX-512F")
OPERATIONS = ("forward", "inverse", "basemul", "product")
DEFAULT = Path(__file__).resolve().parents[1] / "build" / "libntt.so"
Word = ct.c_int32
Pointer = ct.POINTER(Word)


def load():
    """Load the selected library, building the default on a fresh checkout."""
    if "NTT_LIB" not in os.environ and not DEFAULT.exists():
        subprocess.run(["make", "-s", "build/libntt.so"],
                       cwd=DEFAULT.parents[1], check=True)
    lib = ct.CDLL(str(os.environ.get("NTT_LIB", DEFAULT)))
    lib.ntt_supported.argtypes = [ct.c_int]
    lib.ntt_supported.restype = ct.c_int
    lib.ntt_batch.argtypes = [ct.c_int, ct.c_int, ct.c_int, ct.c_size_t,
                              Pointer, Pointer, Pointer]
    lib.ntt_batch.restype = ct.c_int
    return lib


def paths(lib):
    return [i for i in range(len(ISA)) if lib.ntt_supported(i)]


def pack(rows):
    if any(len(row) != N for row in rows):
        raise ValueError("expected a batch of length-256 rows")
    flat = [x for row in rows for x in row]
    if any(type(x) is not int or not -(1 << 31) <= x < 1 << 31 for x in flat):
        raise ValueError("coefficient outside signed 32-bit range")
    return (Word * len(flat))(*flat)


def unpack(buffer):
    return [buffer[i:i + N] for i in range(0, len(buffer), N)]
