CC ?= cc
PY = python3 -I -B -W error
STRICT = -std=c11 -O3 -Wall -Wextra -Werror
SAN = -fsanitize=address,undefined -fno-omit-frame-pointer -fno-sanitize-recover=all -no-pie
SOURCES = c/main.c c/group.c c/ring.c c/tableau.c c/bell.c c/sha256.c
OBJECTS = $(SOURCES:c/%.c=build/%.o)
CHECKED = $(SOURCES:c/%.c=build/san-%.o)
export TMPDIR := $(CURDIR)/build/tmp
export CUDA_VISIBLE_DEVICES :=
export OMP_NUM_THREADS := 1

.PHONY: all test parity audit benchmark drift generate manifest clean
all: build/verify build/verify-san

build/tmp:
	mkdir -p $@

build/%.o: c/%.c c/sha256.h Makefile | build/tmp
	$(CC) $(STRICT) -c $< -o $@

build/san-%.o: c/%.c c/sha256.h Makefile | build/tmp
	$(CC) $(STRICT) $(SAN) -c $< -o $@

build/verify: $(OBJECTS)
	$(CC) $(STRICT) $^ -o $@

build/verify-san: $(CHECKED)
	$(CC) $(STRICT) $(SAN) $^ -o $@

test: parity audit

build/bounds: tools/bounds.c c/ring.c c/sha256.h c/sha256.c Makefile | build/tmp
	$(CC) $(STRICT) $< c/sha256.c -o $@

build/bounds-san: tools/bounds.c c/ring.c c/sha256.h c/sha256.c Makefile | build/tmp
	$(CC) $(STRICT) $(SAN) $< c/sha256.c -o $@

parity: all build/bounds build/bounds-san
	$(PY) tools/parity.py

audit: all
	$(PY) tools/audit.py

benchmark: build/verify
	$(PY) tools/benchmark.py

drift:
	$(PY) tools/drift.py

generate: | build/tmp
	$(PY) tools/generate.py > build/corpus.txt
	mv build/corpus.txt certs/corpus.txt

manifest:
	sha256sum -c SHA256SUMS

clean:
	rm -rf build
