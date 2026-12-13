"""Write a reproducible certificate stream to stdout."""
import io
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "python"))
import verify


def corpus():
    return b"".join(f"{name} {payload}\n".encode("ascii")
                    for module, _, _ in verify.SCHEMA
                    for name, payload in module.records())


if __name__ == "__main__":
    data = corpus()
    verify.check(io.BytesIO(data))
    sys.stdout.buffer.write(data)
