export OMP_NUM_THREADS := 1
PYTHON ?= python3
CC ?= cc
STRICT := -std=c11 -Wall -Wextra -Werror -Wpedantic -fno-tree-vectorize
SAN := -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=all
SOURCES := native/check.c native/kernels.c
HEADERS := native/engine.h

.PHONY: check generate bench clean
check: build/ntt build/sanitize
	$(PYTHON) -I -B verify.py --native build/ntt
	$(PYTHON) -I -O -B verify.py --native build/ntt
	$(PYTHON) -I -B -W error verify.py --native build/ntt
	./build/ntt
	ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1 ./build/sanitize
	./build/ntt --bench

build:
	mkdir -p build

build/ntt: $(SOURCES) $(HEADERS) Makefile | build
	$(CC) $(STRICT) -O3 $(SOURCES) -o $@

build/sanitize: $(SOURCES) $(HEADERS) Makefile | build
	$(CC) $(STRICT) $(SAN) $(SOURCES) -o $@

generate:
	$(PYTHON) -I -B -W error verify.py --generate

bench: build/ntt
	./build/ntt --bench

clean:
	rm -rf build
