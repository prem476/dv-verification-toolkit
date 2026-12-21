# Validation record

## GitHub Actions: verified 21 December 2026

The first [Portable regression run](https://github.com/prem476/dv-verification-toolkit/actions/runs/50736124342) passed on commit `8c870c0944ee91acf46b0de4be8e62701df132b2`.

| Check | Result |
|---|---|
| Python unit suite | 8/8 passed |
| Icarus Verilog installation | Version 12.0 (package 12.0-3) |
| RTL + smoke test compilation and simulation, seed 476 | PASS: 334 checks, 335 vectors |
| RTL + smoke test compilation and simulation, seed 12345 | PASS: 334 checks, 335 vectors |

That is 668 data/response checks across the two simulations. The extra vector per seed is an idle reset. Results are taken from the completed job logs, not merely the presence of code.

## Expanded regression: concurrency and reset

[CI run #3](https://github.com/prem476/dv-verification-toolkit/actions/runs/50737378054) passed on commit `2a883dde35ba8d634e2f788ad651fd7e9a45d3d0`.

- Python unit tests: 8/8 passed.
- AXI vector replay, seed 476: 334 checks passed.
- AXI vector replay, seed 12345: 334 checks passed.
- Directed concurrency and reset suite: 6 scenarios and 112 checks passed.
- Total HDL checks per expanded regression: 780 (668 vector checks + 112 directed checks).

The six cases are same-address collision, write during pending read, reset after orphan AW, reset after orphan W, reset with both response channels held, and overlapping invalid accesses. See [corner cases](CORNER_CASES.md).

## Initial local checks

- All 8 Python tests passed; Python byte-compilation passed.
- Both seeds generated 335 records; alternate seed serialization was checked against the in-memory vector tuples.
- HDL tools were not installed in the initial creation environment; the GitHub run above subsequently validated the portable HDL path.

## Not yet verified

The portable CI does not compile or simulate the UVM package, AXI SVA module, coverage subscriber or standalone constrained-random and SVA examples. Those require a compatible simulator and UVM library (e.g. VCS or Xcelium). Their execution commands remain starter recipes.

No measured functional coverage percentage, full AXI4-Lite compliance, formal proof or synthesis result is claimed. Selected concurrent read/write and mid-transaction reset corner tests passed in the portable suite. Broader interleavings and reset corner cases remain to be explored. The UVM environment remains serialized and initial-reset-only.

## Reproduce

```sh
make test
make smoke SEED=476
make smoke SEED=12345
make corners
make uvm-vcs TEST=axil_base_test SEED=476
make uvm-vcs TEST=axil_random_test SEED=12345
```

Inspect logs, simulator versions and seeds. Report new results with their evidence.
