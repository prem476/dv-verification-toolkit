# DV Verification Toolkit

[![Portable regression](https://github.com/prem476/dv-verification-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/prem476/dv-verification-toolkit/actions/workflows/ci.yml)

An original, MIT-licensed learning and experimentation project for digital design verification. It demonstrates a reproducible AXI4-Lite register-bank verification flow with a small teaching DUT, a portable self-checking testbench, a UVM environment, assertions, coverage, and constrained-random examples.

**Status:** Portable regression passed on GitHub Actions with Icarus Verilog 12.0: 8 Python tests, 334 AXI data/response checks per seed (476 and 12345), and 6 directed concurrency/reset scenarios with 112 additional checks. UVM, SVA and constraint examples still require a suitable simulator. See [validation](docs/VALIDATION.md) and [expanded regression run](https://github.com/prem476/dv-verification-toolkit/actions/runs/50737378054).

## What is included

| Directory | Contents |
|---|---|
| `rtl/` | 16 × 32-bit register-bank DUT |
| `tb/smoke/` | Self-checking SV vector replay and directed corner tests |
| `tb/common/` | Interface, signal connections and protocol stability assertions |
| `tb/uvm/` | Transaction, sequencer, driver, monitor, scoreboard, coverage, agent, environment, sequences and tests |
| `examples/` | Standalone constraints and temporal assertion examples |
| `tools/` | Python reference model, reproducible vector generator, UVM log checker |
| `tests/` | Python unit tests |
| `docs/` | Architecture, verification plan and validation scope |
| `.github/workflows/` | Portable regression workflow (runs after push/PR) |

## Quick start

Requirements: Python 3.10+, GNU Make, Bash. For HDL smoke tests install Icarus Verilog (11 or newer recommended). No vendor VIP or UVM is required for the portable test.

```sh
make test                     # Python model and log checker
make vectors SEED=476 COUNT=128
make smoke SEED=476 COUNT=128  # compile DUT and run vector replay
make smoke SEED=12345         # alternate deterministic stimulus
make corners                  # overlap, error responses, and in-flight reset
```

On Ubuntu: `sudo apt-get install iverilog make python3`.
On Windows, WSL is recommended. The testbench exits on mismatch or watchdog timeout; the Make target also requires the success marker.

## UVM execution

Requires a simulator with SV classes, constraint solving, assertions, covergroups and UVM (e.g. VCS with UVM 1.2, or Xcelium with built-in UVM).
Commands are starter recipes, not verified against a local licensed installation. Adjust simulator/version-specific options as needed.

```sh
make uvm-vcs TEST=axil_base_test SEED=476
make uvm-vcs TEST=axil_random_test SEED=12345
# Or
make uvm-xrun TEST=axil_base_test SEED=476
make uvm-xrun TEST=axil_random_test SEED=12345
make constraints-vcs
```

Both UVM targets run a log gate requiring zero UVM errors/fatals and a nonzero scoreboard verdict. Read the compiler and simulation logs under `build/`. For native coverage databases, enable your simulator's coverage options. Do not interpret the printed covergroup percentage as proof of complete verification.

## DUT contract

- One outstanding write and one outstanding read supported internally, with independent AW and W channel buffering. This implementation deliberately inserts bubbles.
- Register addresses are byte addresses `0x00, 0x04, ..., 0x3C`. Registers reset to zero.
- Four write strobes select the four byte lanes. All-zero mask is a valid no-op.
- Aligned in-range requests return OKAY (0); unaligned or out-of-range requests return SLVERR (2), and rejected reads return zero. Invalid writes do not mutate state.
- If a read accepts on the exact cycle a write updates the same register, the DUT returns the pre-write value. The directed corner suite checks this collision and independent response stalls; the UVM scoreboard still assumes serialized traffic.
- Reduced AXI4-Lite teaching endpoint: AWPROT/ARPROT are omitted, no bursts, IDs, AXI full features, interconnect or external memory. This is not a production-ready compliance IP or full protocol VIP.

Example: writing `0x11223344` with strobe `0xF`, then `0xAABBCCDD` with strobe `0x5` at the same address results in `0x11BB33DD`. A write of all-zero strobe preserves the previous value.

## Verification architecture

```text
Sequence -> Sequencer -> Driver -> AXI interface -> Register bank
                                       |
                                       v
                                    Monitor
                                       |
                     +-----------------+------------------+
                     v                                    v
                 Scoreboard                        Functional coverage
                     ^
                Reference memory
```

The monitor reconstructs AW/W/AR independently and publishes transactions at B/R handshake. The scoreboard checks response and read data using its own register model, not DUT hierarchy. The portable test instead uses expected values generated by the Python model.

See [architecture](docs/ARCHITECTURE.md), [verification plan](docs/VPLAN.md), [corner scenarios](docs/CORNER_CASES.md) and [validation](docs/VALIDATION.md).

## Contributing

Open an issue describing the test or defect, include simulator version and seed, and attach a minimal reproducible example. Add a test for each fix. Do not submit proprietary code, restricted specifications, customer logs, credentials or simulator license files.

See [contribution guidelines](CONTRIBUTING.md). Licensed under [MIT](LICENSE).

For first-time publishing, see [publish instructions](docs/PUBLISH.md).
