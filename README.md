# Standalone SystemVerilog examples
- `constraints.sv`: aligned addresses, nonzero write strobes, pairwise unique lanes, and exactly three runs of ones totaling 12 bits. Compile and run module `constraints_demo` with a simulator supporting class constraints.
- `req_ack_sva.sv`: response window and bounded pulse-width assertions. Integrate with your own clock, reset and signals; no standalone stimulus is supplied for this module.

Example patterns satisfying the second constraint: runs of 3, 4 and 5 ones separated by zeros; or runs of 2, 2 and 8 ones. Runs can appear at either end of the 32-bit vector.
These examples have not been simulator-tested in the creation environment.
