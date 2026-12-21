# Directed concurrency and reset regression

Run `make corners` with Icarus Verilog. The self-checking testbench uses the teaching register bank's documented timing, including its one-outstanding-per-direction limit and write commit one cycle after AW/W have been buffered.

| Scenario | Stimulus | Expected outcome |
|---|---|---|
| C01 | AW/W accepted; AR accepts on the internal commit edge at the same address; stall both responses | R returns the pre-write value. A later read returns the new data even while B is stalled. |
| C02 | Accept AR and hold RREADY low; write a new value to the same address | R retains its original data/response; a subsequent read returns the new value. |
| C03 | Capture AW only, reset, then send W alone and wait; send a new AW | Old AW is discarded, no spurious B response, only the new address changes. |
| C04 | Capture W only, reset, then send AW alone and wait; send new W | Old W is discarded, no spurious B response, new data is written. |
| C05 | Hold a completed write response and an accepted read response, then reset | BVALID and RVALID clear, no late responses, registers reset and new accesses succeed. |
| C06 | Overlap an out-of-range write and misaligned read; stall both error responses | SLVERR and zero invalid-read data remain stable; B and R retire independently; legal registers retain their data. |

## Debugging

The testbench exits on the first failed check with an error label and has a watchdog. It prints one scenario verdict per completed case and a final marker with the number of assertions evaluated. See `build/corners.log`.

Reset only affects this teaching DUT contract. These are directed tests, not an exhaustive protocol compliance suite. The UVM scoreboard needs separate issue/commit ordering and reset-aware transaction tracking before the same concurrent scenarios can be reused in UVM.
