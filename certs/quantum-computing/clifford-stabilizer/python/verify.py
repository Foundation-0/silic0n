"""Check the complete, ordered certificate file and print its SHA-256."""
import hashlib
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bell
import group
import ring
import tableau


SCHEMA = (
    (ring, "RING", "H S T CNOT H2 S4 HS3 CCZ TOFFOLI MAGIC BORN RS5 RS13 DRIFT"),
    (bell, "BELL", "FACET GHZ PHI PR SOS SQUARE"),
    (group, "GROUP", "PAULI2 H S CNOT CZ SWAP ORDER1 ORDER2"),
    (tableau, "TAB", "GHZ3 GHZ64 CLUSTER16 CLUSTER64 FIVE STEANE SHOR SURFACE BENCH64 BENCH256"),
)
LIMIT = 1 << 20


def inventory():
    for module, prefix, tags in SCHEMA:
        for tag in tags.split():
            yield module, prefix + "_" + tag


def check(stream):
    digest = hashlib.sha256()
    for module, name in inventory():
        raw = stream.readline(LIMIT + 1)
        if len(raw) > LIMIT or not raw.endswith(b"\n"):
            raise ValueError(f"expected bounded LF record for {name}")
        label, _, payload = raw[:-1].partition(b" ")
        if label != name.encode("ascii") or not payload:
            raise ValueError(f"expected {name} and a payload")
        if not (min(payload) >= 33 and max(payload) <= 126):
            raise ValueError("invalid payload character")
        try:
            module.verify(name, payload.decode("ascii"))
        except (ValueError, IndexError, ArithmeticError) as ex:
            raise ValueError(f"{name} rejected ({ex})") from ex
        digest.update(raw)
    if stream.read(1):
        raise ValueError("extra bytes after final record")
    return digest.hexdigest()


def main(args):
    if sys.stdout is None:
        raise ValueError("cannot write to stdout")
    if len(args) == 2 and args[0] == "--bench" and args[1] in ("64", "256"):
        print(tableau.bench(int(args[1])), flush=True)
    elif len(args) == 1:
        with open(args[0], "rb") as stream:
            verified = check(stream)
        print(verified, flush=True)
    else:
        raise ValueError("expected a certificate path or --bench {64,256}")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except (OSError, ValueError) as exc:
        print(f"rejected: {exc}", file=sys.stderr)
        sys.exit(1)
