# GNU Make 3.81 timestamp-safe build for Track S1 (3-Engine M1 Max Silicon Suite)
# Builds portable SENSE_DIR=0 or full IOReport SENSE_DIR=1 into ../bin/ (zero binaries committed!)

CXX      := clang++
CXXFLAGS := -std=c++17 -O3 -mcpu=apple-m1 -fobjc-arc -Wall -Wextra -Werror

# Detect m1max_sense_helper unless overridden (SENSE_DIR=0 forces portable mode)
SENSE_DIR ?= ../../04_sensors_physical_world/m1max_sense_helper

BIN_DIR    := ../bin
METAL_BIN  := $(BIN_DIR)/s1_metal_gpu_rne
AMX_BIN    := $(BIN_DIR)/s1_amx_cpu_rne
ANE_BIN    := $(BIN_DIR)/s1_ane_runner
MODE_STAMP := $(BIN_DIR)/.s1_ane_runner.mode

ifeq ($(SENSE_DIR),0)
  SENSE_MODE  := sense_0
  SENSE_FLAGS := -DHAVE_M1MAX_SENSE=0
  SENSE_SRCS  :=
  SENSE_LIBS  :=
else ifneq ($(wildcard $(SENSE_DIR)/m1max_sense.mm),)
  SENSE_MODE  := sense_1_$(subst /,_,$(subst .,up,$(SENSE_DIR)))
  SENSE_FLAGS := -DHAVE_M1MAX_SENSE=1 -I$(SENSE_DIR)
  SENSE_SRCS  := $(SENSE_DIR)/m1max_sense.mm
  SENSE_LIBS  := -framework CoreFoundation -framework IOKit
else ifneq ($(origin SENSE_DIR),file)
  $(error SENSE_DIR='$(SENSE_DIR)' does not contain m1max_sense.mm (pass SENSE_DIR=0 for portable mode))
else
  SENSE_MODE  := sense_0
  SENSE_FLAGS := -DHAVE_M1MAX_SENSE=0
  SENSE_SRCS  :=
  SENSE_LIBS  :=
endif

# Parse-time mode-stamp comparison (immune to 1-second mtime truncation on GNU Make 3.81!)
PREV_MODE := $(strip $(shell cat $(MODE_STAMP) 2>/dev/null))
ifneq ($(PREV_MODE),$(SENSE_MODE))
  $(shell mkdir -p $(BIN_DIR) && rm -f $(ANE_BIN) && printf '%s\n' '$(SENSE_MODE)' > $(MODE_STAMP))
endif

.PHONY: all build clean selftest

all: build

build: $(METAL_BIN) $(AMX_BIN) $(ANE_BIN)

$(BIN_DIR):
	mkdir -p $(BIN_DIR)

$(METAL_BIN): src/s1_metal_gpu_rne.mm | $(BIN_DIR)
	$(CXX) $(CXXFLAGS) -o $@ $< -framework Foundation -framework Metal

$(AMX_BIN): src/s1_amx_cpu_rne.mm | $(BIN_DIR)
	$(CXX) $(CXXFLAGS) -DACCELERATE_NEW_LAPACK -o $@ $< -framework Foundation -framework Accelerate

$(ANE_BIN): src/s1_ane_runner.mm $(SENSE_SRCS) | $(BIN_DIR)
	$(CXX) $(CXXFLAGS) $(SENSE_FLAGS) -o $@ $< $(SENSE_SRCS) -framework Foundation -framework CoreML $(SENSE_LIBS)

selftest: build
	$(METAL_BIN) --selftest
	$(AMX_BIN) --selftest
	$(ANE_BIN) --selftest

clean:
	rm -f $(METAL_BIN) $(AMX_BIN) $(ANE_BIN) $(MODE_STAMP)
