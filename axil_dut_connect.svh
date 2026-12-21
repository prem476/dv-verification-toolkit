// SPDX-License-Identifier: MIT
// Included only inside a top that declares clk and bus.
axil_reg_bank dut (
  .clk(clk), .rst_n(bus.rst_n),
  .awaddr(bus.awaddr), .awvalid(bus.awvalid), .awready(bus.awready),
  .wdata(bus.wdata), .wstrb(bus.wstrb), .wvalid(bus.wvalid), .wready(bus.wready),
  .bresp(bus.bresp), .bvalid(bus.bvalid), .bready(bus.bready),
  .araddr(bus.araddr), .arvalid(bus.arvalid), .arready(bus.arready),
  .rdata(bus.rdata), .rresp(bus.rresp), .rvalid(bus.rvalid), .rready(bus.rready)
);
axil_sva protocol_checks (
  .clk(clk), .rst_n(bus.rst_n),
  .awaddr(bus.awaddr), .awvalid(bus.awvalid), .awready(bus.awready),
  .wdata(bus.wdata), .wstrb(bus.wstrb), .wvalid(bus.wvalid), .wready(bus.wready),
  .bresp(bus.bresp), .bvalid(bus.bvalid), .bready(bus.bready),
  .araddr(bus.araddr), .arvalid(bus.arvalid), .arready(bus.arready),
  .rdata(bus.rdata), .rresp(bus.rresp), .rvalid(bus.rvalid), .rready(bus.rready)
);
