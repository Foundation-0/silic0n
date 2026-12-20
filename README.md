# silic0n

Subject repository for pure science and research on computing technology and physical computing substrates inside [Foundation-0](https://github.com/Foundation-0).

## Scope

`silic0n` studies computation itself and the physical substrates that carry it:

- **Algorithms and circuit cost:** integer multiplication bounds, $GF(2^m)$ circuits, Möbius transforms, complexity and exact optimality certificates.
- **Machine arithmetic:** modular arithmetic, exact Fourier transforms, numerical kernels and rounding invariants.
- **Logic, satisfiability and cryptography:** Boolean functions, SAT/CDCL proof certificates, secret sharing, zero-knowledge primitives and post-quantum lattice transforms.
- **Quantum computation:** Clifford/stabiliser circuits and fault-tolerant structure.
- **Computing substrates:** semiconductor, photonic and deterministic-reduction hardware research.

### Boundaries

- **ML/AI-specific work** (models, training, inference, interpretability) belongs in [Moissanite-Labs](https://github.com/Moissanite-Labs), not here.
- **Pure mathematics** without computational cost or substrate structure stays in [`math0`](https://github.com/Foundation-0/math0) (including coding theory and information theory alongside `gfq-codes`).
- **Physics and Earth science** outside computing devices and substrates stays in [`physics0`](https://github.com/Foundation-0/physics0).

## Layout (folder-first)

New studies and exact certificate suites start as folders here via pull request rather than spawning new repositories (see [Foundation-0/f0#79](https://github.com/Foundation-0/f0/issues/79)):

```text
silic0n/
  README.md                scope, boundaries and checking rules
  catalog.json             machine-readable index of folders in this repository
  projects/<slug>/         self-contained research projects
  certs/<area>/<slug>/     exact certificate suites with their own verifier, Makefile, SHA256SUMS and LICENSE
  site/                    static site that demonstrates the research in the browser
  tools/build-site.sh      assembles the published site in _site/
```

Each imported or contributed folder keeps its own `README.md`, `LICENSE`, `Makefile`, `SHA256SUMS` and tests intact so every verifier runs from inside its folder without altering checksums.

## Status

`catalog.json` currently holds an empty schema scaffold. No repositories have been moved, renamed or archived yet; imports and cross-links wait on the open decisions in [Foundation-0/f0#79](https://github.com/Foundation-0/f0/issues/79).

## Site

`site/` is a static site with no build step and no dependencies. It takes a visitor from a whole chip down to the silicon lattice, then back up through the research in this repository. The physics demos are teaching sketches. The research demos recompute results in the browser with exact integers, and the last chapter checks the real `certificate.json` of the conductive-medium study row by row.

- **Preview:** run `python3 -m http.server` at the repository root and open `http://localhost:8000/site/`.
- **Build:** `tools/build-site.sh` writes `_site/`, which holds the pages and byte-for-byte copies of the certificate files they read.
- **Publish:** `.github/workflows/pages.yml` deploys `_site/` on each push to `main`. Pages must be turned on once under Settings → Pages, with the source set to "GitHub Actions".
