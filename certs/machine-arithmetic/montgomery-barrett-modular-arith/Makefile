.DEFAULT_GOAL := check
.DELETE_ON_ERROR:
override export OMP_NUM_THREADS := 1
PYTHON ?= python3

.PHONY: check certificates regenerate native-check clean force
check: certificates native-check

certificates:
	@set -e; for mode in '-I -B' '-I -O -B' '-I -B -W error'; do \
	    echo "Interpreter flags $$mode"; \
	    $(PYTHON) $$mode generate.py; \
	    $(PYTHON) $$mode verify.py; \
	    $(PYTHON) $$mode mutate.py; \
	done
	sha256sum --check --strict SHA256SUMS

regenerate:
	$(PYTHON) -I -B -W error generate.py --write

build/vectors.bin: force
	$(PYTHON) -I -B -W error vectors.py

strict := -std=c11 -Wall -Wextra -Wpedantic -pedantic-errors -Werror -Wshadow \
          -Wformat=2 -Wstrict-prototypes -Wmissing-prototypes -Wundef -fno-tree-vectorize
build/opt/%: flags := -O3
build/san/%: flags := -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer \
                      -fno-sanitize-recover=all -fno-pie -no-pie
isa_avx2 := -mavx2
isa_avx512 := -mavx512f
objects := check.o scalar.o avx2.o avx512.o bad_scalar.o bad_avx2.o bad_avx512.o
headers := native/kernels.h native/simd.h Makefile

# Each control omits exactly the last correction of its own operation.
define compile_rules
build/$(1)/%.o: native/%.c $$(headers)
	@mkdir -p $$(@D)
	$$(CC) $$(strict) $$(flags) $$(isa_$$*) -c $$< -o $$@

build/$(1)/bad_%.o: native/%.c $$(headers)
	@mkdir -p $$(@D)
	$$(CC) $$(strict) $$(flags) $$(isa_$$*) -DMUTATE_MONT -DMUTATE_BARRETT -DMUTATE_LIMB \
	    $$(foreach op,mont barrett limb,-D$$*_$$(op)=bad_$$*_$$(op)) -c $$< -o $$@

build/$(1)/check: $$(addprefix build/$(1)/,$$(objects))
	$$(CC) $$(flags) $$^ -o $$@
endef
$(foreach variant,opt san,$(eval $(call compile_rules,$(variant))))

native-check: build/vectors.bin build/opt/check build/san/check
	build/opt/check verify build/vectors.bin
	build/san/check verify build/vectors.bin
	build/opt/check bench build/vectors.bin

clean:
	rm -rf build
