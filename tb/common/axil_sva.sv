// SPDX-License-Identifier: MIT
module axil_sva (
  input logic clk, rst_n,
  input logic [31:0] awaddr, wdata, araddr, rdata,
  input logic [3:0] wstrb,
  input logic [1:0] bresp, rresp,
  input logic awvalid, awready, wvalid, wready, bvalid, bready,
  input logic arvalid, arready, rvalid, rready
);
  default clocking cb @(posedge clk); endclocking
  default disable iff (!rst_n);
  aw_stable: assert property (awvalid && !awready |=> awvalid && $stable(awaddr)) else $fatal(1,"AW changed while stalled");
  w_stable: assert property (wvalid && !wready |=> wvalid && $stable({wdata,wstrb})) else $fatal(1,"W changed while stalled");
  ar_stable: assert property (arvalid && !arready |=> arvalid && $stable(araddr)) else $fatal(1,"AR changed while stalled");
  b_stable: assert property (bvalid && !bready |=> bvalid && $stable(bresp)) else $fatal(1,"B changed while stalled");
  r_stable: assert property (rvalid && !rready |=> rvalid && $stable({rdata,rresp})) else $fatal(1,"R changed while stalled");
  known_controls: assert property (!$isunknown({awvalid,awready,wvalid,wready,bvalid,bready,arvalid,arready,rvalid,rready})) else $fatal(1,"Unknown handshake");
  b_stall: cover property (bvalid && !bready ##1 bvalid && bready);
  r_stall: cover property (rvalid && !rready ##1 rvalid && rready);
endmodule
