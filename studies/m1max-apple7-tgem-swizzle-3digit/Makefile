# Makefile for Apple7 Metal TGEM 3-Digit SRAM Swizzle Benchmark & Falsification Study
# Zero binaries or build stamps are placed inside this study directory; artifacts go to ../bin/.
#
# Portable telemetry:
#   - Auto-detects m1max_sense_helper if present locally or in a sibling checkout.
#   - Pass SENSE_DIR=/path/to/sense/tests/m1max_portals/m1max_sense_helper to enable live
#     120 Hz IOReport (GPU Energy, GPUPH P6 residency) and Tick-2 AppleSMC telemetry.
#   - When absent, compiles cleanly with -DHAVE_M1MAX_SENSE=0 (0 warnings) on macOS Apple Silicon,
#     preserving all exact swizzle proofs, functional tile checks, and Metal GPU timings.
#   - Mode stamp in $(BIN_DIR) forces rebuild automatically whenever SENSE mode switches.

CXX := clang++
BIN_DIR ?= ../bin
TARGET := $(BIN_DIR)/tgem_swizzle_3digit

ifndef SENSE_DIR
  ifneq ($(wildcard ../m1max_sense_helper/m1max_sense.h),)
    SENSE_DIR := ../m1max_sense_helper
  else ifneq ($(wildcard ../../04_sensors_physical_world/m1max_sense_helper/m1max_sense.h),)
    SENSE_DIR := ../../04_sensors_physical_world/m1max_sense_helper
  else ifneq ($(wildcard ../../../sense/tests/m1max_portals/m1max_sense_helper/m1max_sense.h),)
    SENSE_DIR := ../../../sense/tests/m1max_portals/m1max_sense_helper
  endif
endif

BASE_CXXFLAGS := -std=c++17 -O3 -mcpu=apple-m1 -fobjc-arc -Wall -Wextra -Werror
BASE_LDFLAGS  := -framework Foundation -framework Metal

ifneq ($(and $(SENSE_DIR),$(wildcard $(SENSE_DIR)/m1max_sense.h),$(wildcard $(SENSE_DIR)/m1max_sense.mm)),)
  HAVE_SENSE := 1
  CXXFLAGS := $(BASE_CXXFLAGS) -DHAVE_M1MAX_SENSE=1 -I$(SENSE_DIR)
  LDFLAGS  := $(BASE_LDFLAGS) -framework CoreFoundation -framework IOKit
  SENSE_SRCS := $(SENSE_DIR)/m1max_sense.mm
  SENSE_DEPS := $(SENSE_DIR)/m1max_sense.mm $(SENSE_DIR)/m1max_sense.h
  MODE_KEY := sense_1_$(subst /,_,$(subst ..,up,$(SENSE_DIR)))
else
  HAVE_SENSE := 0
  CXXFLAGS := $(BASE_CXXFLAGS) -DHAVE_M1MAX_SENSE=0
  LDFLAGS  := $(BASE_LDFLAGS)
  SENSE_SRCS :=
  SENSE_DEPS :=
  MODE_KEY := sense_0
endif

MODE_FILE := $(BIN_DIR)/.tgem_swizzle_3digit.mode
PREV_MODE := $(strip $(shell cat $(MODE_FILE) 2>/dev/null))
ifneq ($(PREV_MODE),$(MODE_KEY))
  MODE_FORCE := .force_mode_rebuild
else
  MODE_FORCE :=
endif

.PHONY: all build selftest verify clean .force_mode_rebuild

all: build

$(BIN_DIR):
	mkdir -p $(BIN_DIR)

.force_mode_rebuild: ;

build: $(TARGET)

$(TARGET): src/tgem_swizzle_3digit.mm $(SENSE_DEPS) $(MODE_FORCE) | $(BIN_DIR)
	$(CXX) $(CXXFLAGS) -o $@ src/tgem_swizzle_3digit.mm $(SENSE_SRCS) $(LDFLAGS)
	@printf '%s\n' '$(MODE_KEY)' > $(MODE_FILE)

selftest: build
	$(TARGET) data selftest

verify:
	./r4.sh

clean:
	rm -f $(TARGET) $(MODE_FILE) $(BIN_DIR)/.tgem_swizzle_3digit_sense_*.stamp
