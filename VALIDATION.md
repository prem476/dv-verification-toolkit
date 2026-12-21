# Validation record

## Executed during initial creation

- Python 3 unit suite: **8 tests passed**, including all 16 byte masks, invalid address isolation, reset, reproducibility, directed stimulus coverage, and log verdict checks.
- `python3 -m compileall -q tools tests`: passed.
- `make vectors SEED=476 COUNT=128`: generated 335 records (334 data/response checks and one reset record).
- `make vectors SEED=12345 COUNT=128`: generated 335 records; all serialized rows matched the in-memory vector tuples.
- Make recipes for smoke and both UVM simulators were dry-run inspected.

## Not executed / not verified

`make smoke` stopped before HDL compilation because Icarus Verilog was not installed. No VCS, Xcelium, Verilator or other suitable HDL simulator was available. Therefore **no claim is made that the RTL, smoke testbench, SVA, constraints or UVM package compiles or passes simulation**. The simulation commands are starter recipes.

The included GitHub Actions workflow is configured to install Icarus Verilog and run Python + smoke tests under two seeds. It has not yet run on GitHub. It does not run UVM. A green GitHub job would validate the portable path only.

UVM tests require an appropriate licensed simulator and compatible UVM library. Assertions and coverage must be exercised there. Coverage closure, concurrent read/write, in-flight reset, formal proof, synthesis results and full AXI4-Lite compliance are outside the verified scope of this release.

## Reproduce

```sh
make test
make smoke SEED=476
make smoke SEED=12345
make uvm-vcs TEST=axil_base_test SEED=476
make uvm-vcs TEST=axil_random_test SEED=12345
```

Inspect all logs and report the tool version and seed for any failure. Don't report a test as passing just because its source exists.
