// SPDX-License-Identifier: MIT
// Original teaching DUT: 16 x 32-bit registers at byte addresses 0x00..0x3c.
module axil_reg_bank (
  input  logic        clk, rst_n,
  input  logic [31:0] awaddr,
  input  logic        awvalid,
  output logic        awready,
  input  logic [31:0] wdata,
  input  logic [3:0]  wstrb,
  input  logic        wvalid,
  output logic        wready,
  output logic [1:0]  bresp,
  output logic        bvalid,
  input  logic        bready,
  input  logic [31:0] araddr,
  input  logic        arvalid,
  output logic        arready,
  output logic [31:0] rdata,
  output logic [1:0]  rresp,
  output logic        rvalid,
  input  logic        rready
);
  logic [31:0] regs [0:15];
  logic aw_pending, w_pending;
  logic [31:0] saved_aw, saved_w;
  logic [3:0] saved_strb;
  localparam logic [1:0] OKAY = 2'b00, SLVERR = 2'b10;

  function automatic logic legal(input logic [31:0] addr);
    return (addr[31:6] == '0 && addr[1:0] == 2'b00);
  endfunction

  // Independently buffer address and data (either may arrive first).
  assign awready = rst_n && !aw_pending && !bvalid;
  assign wready  = rst_n && !w_pending  && !bvalid;
  assign arready = rst_n && !rvalid;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      aw_pending <= 0; w_pending <= 0;
      saved_aw <= 0; saved_w <= 0; saved_strb <= 0;
      bvalid <= 0; bresp <= OKAY;
      rvalid <= 0; rresp <= OKAY; rdata <= 0;
      for (int i=0; i<16; i++) regs[i] <= 0;
    end else begin
      if (awvalid && awready) begin
        saved_aw <= awaddr; aw_pending <= 1;
      end
      if (wvalid && wready) begin
        saved_w <= wdata; saved_strb <= wstrb; w_pending <= 1;
      end
      if (bvalid && bready) bvalid <= 0;
      if (aw_pending && w_pending && !bvalid) begin
        if (legal(saved_aw)) begin
          for (int i=0; i<4; i++)
            if (saved_strb[i])
              regs[saved_aw[5:2]][8*i +: 8] <= saved_w[8*i +: 8];
          bresp <= OKAY;
        end else bresp <= SLVERR;
        aw_pending <= 0; w_pending <= 0; bvalid <= 1;
      end
      if (rvalid && rready) rvalid <= 0;
      if (arvalid && arready) begin
        rvalid <= 1;
        if (legal(araddr)) begin
          rdata <= regs[araddr[5:2]]; rresp <= OKAY;
        end else begin
          rdata <= 0; rresp <= SLVERR;
        end
      end
    end
  end
endmodule
