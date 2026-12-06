# =====================================================================
#  Generic Questa simulation / regression Makefile
#  Run from the project root.  Override anything on the command line:
#      make run FL=bad SEED=7 N=2000
# =====================================================================
SHELL := /bin/bash

# ---------------- project configuration ----------------
# top-level testbench module
TOP        ?= alu_tb
# file list used by compile/run: filelists/$(FL).f
FL         ?= rtl
# regression: design that must PASS / faulty design that must FAIL (optional)
GOOD_FL    ?= rtl
BAD_FL     ?= bad
FLDIR      ?= filelists
BUILD      ?= build
# loaded by 'make gui' if it exists
WAVE_DO    ?= scripts/wave.do
# seed for a single run / seeds for 'make regress'
SEED       ?= 1
SEEDS      ?= 1 2 3 4 5
# +N= (testbench: random tests per op) and any extra +args for vsim
N          ?= 200
PLUSARGS   ?=
# string the testbench prints only on success
PASS_STR   ?= TEST PASSED
VLOG_OPTS  ?=
VOPT_OPTS  ?= +acc

# ---------------- derived (don't edit) ----------------
FLIST := $(FLDIR)/$(FL).f
OUT   := $(BUILD)/$(FL)
WORK  := $(OUT)/work
STAMP := $(OUT)/.compiled
LOG   := $(OUT)/sim_$(SEED).log
# source files named in the .f file (skips blank lines, +define, -opts, comments)
SRCS  := $(shell grep -hvE '^[[:space:]]*($$|\+|-|//|\#)' $(FLIST) 2>/dev/null)

VSIM_RUN = vsim -c -lib $(WORK) -l $(LOG) -wlf $(OUT)/sim_$(SEED).wlf \
           -do "run -all; quit -f" $(TOP)_opt +SEED=$(SEED) +N=$(N) $(PLUSARGS)

.DEFAULT_GOAL := help
.PHONY: help compile run expect-fail regress gui lint clean

help:
	@echo "Targets (variables: FL TOP SEED SEEDS N PLUSARGS):"
	@echo "  make compile       compile + optimize filelists/<FL>.f"
	@echo "  make run           one simulation, checks for '$(PASS_STR)'"
	@echo "  make expect-fail   one simulation that must NOT pass (faulty design)"
	@echo "  make regress       GOOD_FL over SEEDS, then BAD_FL must be caught"
	@echo "  make gui           Questa GUI with waves"
	@echo "  make lint          vlog -lint"
	@echo "  make clean         remove build/ and tool files"
	@echo "Examples:"
	@echo "  make run SEED=7 N=2000"
	@echo "  make expect-fail FL=bad"
	@echo "  make regress SEEDS='1 2 3 4 5 6 7 8'"

# rebuilds only when the file list or a listed source changes
$(STAMP): $(FLIST) $(SRCS)
	@mkdir -p $(OUT)
	rm -rf $(WORK)
	vlib $(WORK)
	vlog -work $(WORK) $(VLOG_OPTS) -f $(FLIST)
	vopt -work $(WORK) $(TOP) $(VOPT_OPTS) -o $(TOP)_opt
	@touch $@

compile: $(STAMP)

run: $(STAMP)
	$(VSIM_RUN)
	@if grep -q "$(PASS_STR)" $(LOG); then \
	  echo ">>> [$(FL) seed $(SEED)] PASS"; \
	else echo ">>> [$(FL) seed $(SEED)] FAIL  (log: $(LOG))"; exit 1; fi

expect-fail: $(STAMP)
	$(VSIM_RUN)
	@if grep -q "$(PASS_STR)" $(LOG); then \
	  echo ">>> [$(FL)] PASSED but was expected to fail - testbench is too weak"; exit 1; \
	else echo ">>> [$(FL)] failed as expected - fault detected"; fi

regress:
	@$(MAKE) --no-print-directory compile FL=$(GOOD_FL) || exit 1
	@fail=0; \
	for s in $(SEEDS); do \
	  if $(MAKE) --no-print-directory run FL=$(GOOD_FL) SEED=$$s >/dev/null 2>&1; then \
	    echo "  $(GOOD_FL) seed $$s: PASS"; \
	  else echo "  $(GOOD_FL) seed $$s: FAIL  ($(BUILD)/$(GOOD_FL)/sim_$$s.log)"; fail=1; fi; \
	done; \
	if [ -f $(FLDIR)/$(BAD_FL).f ]; then \
	  if ! $(MAKE) --no-print-directory compile FL=$(BAD_FL) >/dev/null 2>&1; then \
	    echo "  $(BAD_FL): COMPILE ERROR"; fail=1; \
	  elif $(MAKE) --no-print-directory expect-fail FL=$(BAD_FL) SEED=1 >/dev/null 2>&1; then \
	    echo "  $(BAD_FL): faulty design correctly detected"; \
	  else echo "  $(BAD_FL): faulty design NOT detected - testbench too weak"; fail=1; fi; \
	fi; \
	if [ $$fail -eq 0 ]; then echo "REGRESSION PASSED"; else echo "REGRESSION FAILED"; fi; \
	exit $$fail

gui: $(STAMP)
	vsim -lib $(WORK) -voptargs=+acc $(TOP) +SEED=$(SEED) +N=$(N) $(PLUSARGS) \
	  -do "if {[file exists $(WAVE_DO)]} {do $(WAVE_DO)} else {add wave -r /*}; run -all; wave zoom full"

lint:
	@mkdir -p $(OUT)
	@test -d $(WORK) || vlib $(WORK)
	vlog -lint -work $(WORK) $(VLOG_OPTS) -f $(FLIST)

clean:
	rm -rf $(BUILD) transcript vsim.wlf modelsim.ini
