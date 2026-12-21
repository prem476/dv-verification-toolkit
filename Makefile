PYTHON ?= python3
IVERILOG ?= iverilog
VVP ?= vvp
VCS ?= vcs
XRUN ?= xrun
SEED ?= 476
COUNT ?= 128
TEST ?= axil_base_test
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c

.PHONY: help test vectors smoke corners uvm-vcs uvm-xrun constraints-vcs clean
help:
	@echo "make test | vectors | smoke | corners | uvm-vcs | uvm-xrun | constraints-vcs | clean"
test:
	$(PYTHON) -m unittest discover -s tests -v
vectors:
	$(PYTHON) tools/vectors.py --seed $(SEED) --count $(COUNT)
smoke: vectors
	command -v $(IVERILOG)
	command -v $(VVP)
	$(IVERILOG) -g2012 -s tb_smoke -o build/smoke rtl/axil_reg_bank.sv tb/smoke/tb_smoke.sv
	$(VVP) build/smoke +VECTORS=build/vectors.txt | tee build/smoke.log
	grep -q 'SMOKE PASS:' build/smoke.log
corners:
	mkdir -p build
	$(IVERILOG) -g2012 -s tb_corners -o build/corners rtl/axil_reg_bank.sv tb/smoke/tb_corners.sv
	$(VVP) build/corners | tee build/corners.log
	grep -q 'CORNERS PASS:' build/corners.log
uvm-vcs:
	mkdir -p build
	$(VCS) -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1ps -f tb/uvm/files.f -top tb_top -o build/simv -l build/vcs_compile.log
	build/simv +UVM_TESTNAME=$(TEST) +ntb_random_seed=$(SEED) -l build/uvm-vcs.log
	$(PYTHON) tools/check_uvm_log.py build/uvm-vcs.log
uvm-xrun:
	mkdir -p build
	$(XRUN) -64bit -sv -uvm -timescale 1ns/1ps -f tb/uvm/files.f -top tb_top +UVM_TESTNAME=$(TEST) -svseed $(SEED) -l build/uvm-xrun.log
	$(PYTHON) tools/check_uvm_log.py build/uvm-xrun.log
constraints-vcs:
	mkdir -p build
	$(VCS) -full64 -sverilog examples/constraints.sv -top constraints_demo -o build/constraints
	build/constraints
clean:
	rm -rf build csrc simv.daidir xcelium.d xrun.history xrun.log ucli.key vc_hdrs.h
