export OMP_NUM_THREADS := 1
export ASAN_OPTIONS := detect_leaks=1:halt_on_error=1
export UBSAN_OPTIONS := halt_on_error=1:print_stacktrace=1

CC ?= cc
PYTHON ?= python3
STRICT := -std=c11 -Wall -Wextra -Werror -Wpedantic
OPT := -O3 -fno-tree-vectorize
SAN := -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=all -fno-pie -no-pie
HEADERS := native/check.h native/field.h native/vector.h
ENGINE := native/main.c native/field.c native/replay.c native/exhaustive.c

.PHONY: check python native sanitize mutate bench generate clean
.DELETE_ON_ERROR:

check: python native sanitize mutate bench

python:
	$(PYTHON) -I -B generate.py
	$(PYTHON) -I -B verify.py
	$(PYTHON) -I -O -B verify.py
	$(PYTHON) -I -B -W error verify.py

generate:
	$(PYTHON) -I -B -W error generate.py --write

build:
	mkdir -p $@

build/native-verifier: $(ENGINE) $(HEADERS) Makefile | build
	$(CC) $(CPPFLAGS) $(CFLAGS) $(STRICT) $(OPT) $(ENGINE) -o $@

build/native-san: $(ENGINE) $(HEADERS) Makefile | build
	$(CC) $(CPPFLAGS) $(CFLAGS) $(STRICT) $(SAN) $(ENGINE) -o $@

native: build/native-verifier
	build/native-verifier --check
	build/native-verifier --replay < data/sharing.jsonl
	$(PYTHON) -I -B replay_test.py build/native-verifier
	$(PYTHON) -I -O -B replay_test.py build/native-verifier

sanitize: build/native-san
	build/native-san --check
	build/native-san --replay < data/sharing.jsonl
	$(PYTHON) -I -B -W error replay_test.py build/native-san

mutate:
	$(PYTHON) -I -B -W error mutate.py $(CC)

bench: build/native-verifier
	build/native-verifier --bench

clean:
	rm -rf build
