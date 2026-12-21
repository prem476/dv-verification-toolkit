// SPDX-License-Identifier: MIT
interface axil_if(input logic clk);
  logic rst_n;
  logic [31:0] awaddr, wdata, araddr, rdata;
  logic [3:0] wstrb;
  logic [1:0] bresp, rresp;
  logic awvalid, awready, wvalid, wready;
  logic bvalid, bready, arvalid, arready, rvalid, rready;
  // Drives on falling edges; monitors sample before the active clock edge.
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, awaddr, awvalid, awready, wdata, wstrb, wvalid, wready;
    input bresp, bvalid, bready, araddr, arvalid, arready, rresp, rdata, rvalid, rready;
  endclocking
endinterface
