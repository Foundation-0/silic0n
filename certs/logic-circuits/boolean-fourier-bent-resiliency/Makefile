override export OMP_NUM_THREADS := 1
PYTHON ?= python3
STRICT := -std=c11 -Wall -Wextra -Werror -Wpedantic -ffp-contract=off
RELEASE := -O3 -fno-tree-vectorize
SAN := -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer -no-pie
COMMON := native/engine.c native/engine.h Makefile

.PHONY: check python-check native-check sanitize benchmark regenerate clean
.NOTPARALLEL:
check: python-check native-check sanitize benchmark
	@echo "PASS make check (OMP_NUM_THREADS=$(OMP_NUM_THREADS))"

build:
	mkdir -p $@

build/native: native/main.c $(COMMON) | build
	$(CC) $(STRICT) $(RELEASE) $< native/engine.c -o $@

build/drift: native/drift.c $(COMMON) | build
	$(CC) $(STRICT) $(RELEASE) $< native/engine.c -o $@

build/sanitize: native/main.c $(COMMON) | build
	$(CC) $(STRICT) $(SAN) $< native/engine.c -o $@

build/drift-sanitize: native/drift.c $(COMMON) | build
	$(CC) $(STRICT) $(SAN) $< native/engine.c -o $@

python-check: build/native build/drift
	sha256sum --check --strict SHA256SUMS
	@set -eu; for flags in '-I -B' '-I -O -B' '-I -B -W error'; do \
		echo "$(PYTHON) $$flags"; \
		$(PYTHON) $$flags python/generate.py; \
		$(PYTHON) $$flags python/operators.py; \
		$(PYTHON) $$flags python/truth.py; \
		$(PYTHON) $$flags python/verify.py; \
		$(PYTHON) $$flags python/fixtures.py; \
	done

native-check: build/native
	build/native

sanitize: export ASAN_OPTIONS := detect_leaks=1:halt_on_error=1
sanitize: export UBSAN_OPTIONS := halt_on_error=1:print_stacktrace=1
sanitize: build/sanitize build/drift-sanitize
	build/sanitize
	build/sanitize --bench > /dev/null
	$(PYTHON) -I -B -W error python/fixtures.py build/sanitize
	$(PYTHON) -I -B -W error python/verify.py build/drift-sanitize

benchmark: build/native
	build/native --bench

regenerate:
	$(PYTHON) -I -B -W error python/generate.py --write

clean:
	rm -rf build
