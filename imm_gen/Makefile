# Simple Questa flow. Run from the project root.
#   make test     good design must pass, faulty design must fail
#   make run      one simulation of the good design
#   make sim      Questa with waves
SHELL := /bin/bash

TOP      ?= imm_gen_tb
FL       ?= rtl
WAVE_DO  ?= scripts/wave.do
PASS_STR ?= TEST PASSED

OUT   := build/$(FL)
WORK  := $(OUT)/work
LOG   := $(OUT)/sim.log
STAMP := $(OUT)/.compiled
SRCS  := $(shell grep -hvE '^[[:space:]]*($$|\+|-|//|\#)' filelists/$(FL).f 2>/dev/null)

.DEFAULT_GOAL := test
.PHONY: compile run expect-fail test sim lint clean

# rebuilds only when the file list or a listed source changes
$(STAMP): filelists/$(FL).f $(SRCS)
	@mkdir -p $(OUT)
	rm -rf $(WORK)
	vlib $(WORK)
	vlog -work $(WORK) -f filelists/$(FL).f
	vopt -work $(WORK) $(TOP) +acc -o $(TOP)_opt
	@touch $@

compile: $(STAMP)

run: $(STAMP)
	vsim -c -lib $(WORK) -l $(LOG) -do "run -all; quit -f" $(TOP)_opt
	@grep -q "$(PASS_STR)" $(LOG) && echo ">>> [$(FL)] PASS" \
	  || { echo ">>> [$(FL)] FAIL (log: $(LOG))"; exit 1; }

expect-fail: $(STAMP)
	vsim -c -lib $(WORK) -l $(LOG) -do "run -all; quit -f" $(TOP)_opt
	@if grep -q "$(PASS_STR)" $(LOG); then \
	  echo ">>> [$(FL)] passed but should fail: testbench too weak"; exit 1; \
	else echo ">>> [$(FL)] failed as expected: fault detected"; fi

test:
	@$(MAKE) --no-print-directory run FL=rtl
	@$(MAKE) --no-print-directory expect-fail FL=bad
	@echo "ALL OK"

sim: $(STAMP)
	vsim -lib $(WORK) -voptargs=+acc $(TOP) \
	  -do "if {[file exists $(WAVE_DO)]} {do $(WAVE_DO)} else {add wave -r /*}; run -all; wave zoom full"

lint:
	@mkdir -p $(OUT)
	@test -d $(WORK) || vlib $(WORK)
	vlog -lint -work $(WORK) -f filelists/$(FL).f

clean:
	rm -rf build transcript vsim.wlf modelsim.ini
