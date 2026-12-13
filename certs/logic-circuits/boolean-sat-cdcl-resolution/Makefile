export OMP_NUM_THREADS := 1
export LC_ALL := C
export ASAN_OPTIONS := detect_leaks=1:halt_on_error=1
export UBSAN_OPTIONS := halt_on_error=1:print_stacktrace=1

PYTHON ?= python3
STRICT := -std=c11 -Wall -Wextra -Werror -Wpedantic
OPT := -O3 -fno-tree-vectorize
SAN := -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=all -no-pie
HEADERS := native/engine.h
BUNDLES := $(foreach stem,$(basename $(wildcard data/*.cnf)),$(stem).cnf $(stem).res $(stem).drat)

.PHONY: check verify native-check sanitize bench generate clean
check: verify native-check sanitize bench

verify:
	sha256sum --check --quiet --strict SHA256SUMS
	@sha256sum data/* | cmp SHA256SUMS -
	@set -eu; tmp=$$(mktemp -d); trap 'rm -r -- "$${tmp:?}"' EXIT; \
	for flags in '-I -B' '-I -O -B' '-I -B -W error'; do \
		echo "$(PYTHON) $$flags"; \
		mkdir "$$tmp/generated"; \
		$(PYTHON) $$flags scripts/generate_proofs.py "$$tmp/generated"; \
		$(PYTHON) $$flags scripts/generate_tractable.py "$$tmp/generated"; \
		diff -r data "$$tmp/generated"; \
		rm -r -- "$${tmp:?}/generated"; \
		$(PYTHON) $$flags scripts/verify_proofs.py; \
		$(PYTHON) $$flags scripts/verify_tractable.py; \
	done

build:
	mkdir -p $@

build/%: native/%.c native/engine.c $(HEADERS) Makefile | build
	$(CC) $(STRICT) $(OPT) native/engine.c $< -o $@

build/san-%: native/%.c native/engine.c $(HEADERS) Makefile | build
	$(CC) $(STRICT) $(SAN) native/engine.c $< -o $@

native-check: build/test_engine build/replay
	build/test_engine
	build/replay --self-test
	@build/replay $(BUNDLES)

sanitize: build/san-test_engine build/san-replay
	build/san-test_engine
	build/san-replay --self-test
	@build/san-replay $(BUNDLES)

bench: build/test_engine
	build/test_engine --bench

generate:
	$(PYTHON) -I -B scripts/generate_proofs.py
	$(PYTHON) -I -B scripts/generate_tractable.py
	sha256sum data/* > SHA256SUMS

clean:
	$(RM) build/test_engine build/replay build/san-test_engine build/san-replay
