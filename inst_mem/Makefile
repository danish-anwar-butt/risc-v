# Simple Questa flow. Run from the project root.
#   make NAME=<block>       compile and run, checks for TEST PASSED
#   make sim NAME=<block>   Questa with waves
# Files per block:  tb/<block>_tb.sv   filelists/<block>.f

SHELL := /bin/bash

NAME ?= inst_mem
TOP  := $(NAME)_tb
LIST := filelists/rtl.f
WORK := build/$(NAME)/work
LOG  := build/$(NAME)/sim.log

.DEFAULT_GOAL := run
.PHONY: run sim lint clean

run:
	@mkdir -p build/$(NAME)
	rm -rf $(WORK)
	vlib $(WORK)
	vlog -work $(WORK) -f $(LIST)
	vsim -c -lib $(WORK) -voptargs=+acc -l $(LOG) -do "run -all; quit -f" $(TOP)
	@grep -q "TEST PASSED" $(LOG) && echo ">>> [$(NAME)] PASS" \
	  || { echo ">>> [$(NAME)] FAIL (log: $(LOG))"; exit 1; }

sim:
	@mkdir -p build/$(NAME)
	rm -rf $(WORK)
	vlib $(WORK)
	vlog -work $(WORK) -f $(LIST)
	vsim -lib $(WORK) -voptargs=+acc $(TOP) \
	  -do "add wave -r /*; run -all; wave zoom full"

lint:
	@mkdir -p build/$(NAME)
	vlib $(WORK)
	vlog -lint -work $(WORK) -f $(LIST)

clean:
	rm -rf build transcript vsim.wlf modelsim.ini