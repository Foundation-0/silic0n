export OMP_NUM_THREADS := 1
export WEIGHTS := 0
PYTHON ?= python3
CC ?= cc
CFLAGS ?= -O3
FLAGS = $(CFLAGS) -std=c11 -Wall -Wextra -Werror -Icsrc
SOURCES = csrc/ntt.c csrc/reduce.c csrc/witness.c
HEADERS = $(wildcard csrc/*.h)
LIB = build/libntt.so
PY = $(PYTHON) -I -B
UBSAN = -fsanitize=undefined -fno-sanitize-recover=all

.PHONY: all check test verify parity bench native scalar sanitize clean regenerate checksums manifest
all: $(LIB) build/verify_native

build:
	mkdir -p $@

$(LIB): $(SOURCES) $(HEADERS) | build
	$(CC) $(CPPFLAGS) $(FLAGS) -fPIC -shared $(SOURCES) -o $@

build/verify_native: tests/verify_native.c $(SOURCES) $(HEADERS) | build
	$(CC) $(CPPFLAGS) $(FLAGS) $< $(SOURCES) -o $@

native: build/verify_native
	./build/verify_native

verify:
	$(PY) verify.py

test: $(LIB)
	$(PY) -m unittest discover -s tests

check: checksums native verify test
	$(PY) benchmark.py

parity: $(LIB)
	@set -e; for flags in '-I -B' '-I -O -B' '-I -B -W error'; do \
		echo "$(PYTHON) $$flags"; \
		$(PYTHON) $$flags verify.py; \
		$(PYTHON) $$flags -m unittest discover -s tests; \
		$(PYTHON) $$flags benchmark.py; \
	done

bench: $(LIB)
	$(PY) benchmark.py --measure

scalar: | build
	$(CC) $(CPPFLAGS) $(FLAGS) -DNTT_SCALAR_ONLY -fPIC -shared $(SOURCES) -o build/scalar.so
	NTT_LIB=./build/scalar.so $(PY) -W error tests/test_native.py

sanitize: | build
	$(CC) $(CPPFLAGS) $(FLAGS) $(UBSAN) -fsanitize=address -fno-omit-frame-pointer tests/verify_native.c $(SOURCES) -o build/sanitize
	./build/sanitize
	$(CC) $(CPPFLAGS) $(FLAGS) $(UBSAN) -fPIC -shared $(SOURCES) -o build/checked.so
	NTT_LIB=./build/checked.so $(PY) -W error -m unittest discover -s tests

regenerate:
	$(PY) verify.py --write

manifest:
	git ls-files -z -- . ':!SHA256SUMS' | xargs -0 sha256sum > SHA256SUMS

checksums:
	sha256sum --check SHA256SUMS
	@if test -e .git; then \
		git ls-files -z -- . ':!SHA256SUMS' | xargs -0 sha256sum | cmp - SHA256SUMS; \
	fi

clean:
	rm -rf build
