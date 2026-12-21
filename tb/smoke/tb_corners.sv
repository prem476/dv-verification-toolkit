// SPDX-License-Identifier: MIT
// Directed transaction-level corner tests for this teaching DUT.
// Intentionally checks the documented register bank timing, not generic AXI latency.
`timescale 1ns/1ps
module tb_corners;
  logic clk=0, rst_n=0;
  always #5 clk=~clk;
  logic [31:0] awaddr=0,wdata=0,araddr=0;
  wire [31:0] rdata;
  logic [3:0] wstrb=0;
  wire [1:0] bresp,rresp;
  logic awvalid=0,wvalid=0,bready=0,arvalid=0,rready=0;
  wire awready,wready,bvalid,arready,rvalid;
  axil_reg_bank dut(.*);
  int checks=0, scenarios=0;
  localparam logic [1:0] OKAY=2'b00, SLVERR=2'b10;

  // All stimulus/checks run on falling edges, away from DUT NBA updates.
  task automatic tick();
    @(negedge clk);
  endtask

  task automatic ck(input logic condition, input string message);
    if (condition !== 1'b1) $fatal(1,"CORNER FAIL: %s",message);
    checks++;
  endtask

  task automatic reset_bus();
    awvalid=0; wvalid=0; arvalid=0; bready=0; rready=0;
    rst_n=0;
    // Ensure reset is sampled even at time zero.
    tick();
    ck(!bvalid && !rvalid,"reset clears pending responses");
    ck(!awready && !wready && !arready,"requests blocked during reset");
    tick();
    rst_n=1;
    #1;
    ck(awready && wready && arready,"all channels available after reset");
    ck(!bvalid && !rvalid,"no phantom response after reset");
    tick();
  endtask

  task automatic start_write(input logic [31:0] a,d);
    ck(awready && wready,"AW/W ready before issue");
    awaddr=a; wdata=d; wstrb=4'hf; awvalid=1; wvalid=1;
    tick();
    awvalid=0; wvalid=0;
    ck(!awready && !wready && !bvalid,"both write halves buffered");
  endtask

  task automatic drain_b(input logic [1:0] response);
    ck(bvalid && bresp===response,"write response");
    bready=1;
    tick();
    bready=0;
    ck(!bvalid,"B clears after handshake");
  endtask

  task automatic write_word(input logic [31:0] a,d);
    start_write(a,d);
    tick();
    drain_b(OKAY);
  endtask

  task automatic read_word(input logic [31:0] a,d);
    ck(arready,"AR ready before issue");
    araddr=a; arvalid=1;
    tick();
    arvalid=0;
    ck(rvalid && rresp===OKAY && rdata===d,$sformatf("read addr=%h expected=%h actual=%h",a,d,rdata));
    rready=1;
    tick();
    rready=0;
    ck(!rvalid,"R clears after handshake");
  endtask

  task automatic finish_scenario(input string name);
    scenarios++;
    $display("CORNER SCENARIO PASS: %s",name);
  endtask

  initial begin
    tick();
    reset_bus();

    // 1. AR handshake coincides with the internal write commit.
    // Read must see OLD data, and a following read sees NEW data even before B is accepted.
    write_word(0,32'h11223344);
    start_write(0,32'hAABBCCDD);
    ck(arready,"collision AR ready");
    araddr=0; arvalid=1;
    tick();
    arvalid=0;
    repeat(3) begin
      ck(bvalid && bresp===OKAY,"B stable through stall");
      ck(rvalid && rresp===OKAY && rdata===32'h11223344,"collision read sees old data");
      ck(!awready && !wready && !arready,"one pending response per direction");
      tick();
    end
    rready=1;
    tick();
    rready=0;
    ck(bvalid && bresp===OKAY,"R completes independently of B");
    read_word(0,32'hAABBCCDD);
    ck(bvalid && bresp===OKAY,"new read completes while B still stalled");
    drain_b(OKAY);
    finish_scenario("same-address read/write collision and independent response stalls");

    // 2. A held R response must not change when a later write modifies the backing register.
    araddr=0; arvalid=1;
    ck(arready,"held R request accepted");
    tick();
    arvalid=0;
    ck(rvalid && rdata===32'hAABBCCDD && rresp===OKAY,"initial read snapshot");
    write_word(0,32'h55667788);
    ck(rvalid && rdata===32'hAABBCCDD && rresp===OKAY,"stalled read snapshot unaffected by write");
    rready=1;
    tick();
    rready=0;
    read_word(0,32'h55667788);
    finish_scenario("write during pending read response");

    // 3. Reset after AW only; a post-reset W cannot pair with the stale AW.
    ck(awready,"AW-only ready");
    awaddr=4; awvalid=1;
    tick();
    awvalid=0;
    ck(!awready && wready && !bvalid,"AW buffered without W");
    reset_bus();
    wdata=32'hCAFE1234; wstrb=4'hf; wvalid=1;
    tick();
    wvalid=0;
    repeat(3) begin
      ck(!bvalid && awready && !wready,"old AW discarded; new W waits");
      tick();
    end
    awaddr=8; awvalid=1;
    tick();
    awvalid=0;
    tick();
    drain_b(OKAY);
    read_word(4,0);
    read_word(8,32'hCAFE1234);
    finish_scenario("reset discards orphan AW");

    // 4. Reset after W only; post-reset AW cannot pair with stale W.
    ck(wready,"W-only ready");
    wdata=32'hDEADBEEF; wstrb=4'hf; wvalid=1;
    tick();
    wvalid=0;
    ck(awready && !wready && !bvalid,"W buffered without AW");
    reset_bus();
    awaddr=12; awvalid=1;
    tick();
    awvalid=0;
    repeat(3) begin
      ck(!bvalid && !awready && wready,"old W discarded; new AW waits");
      tick();
    end
    wdata=32'h01020304; wstrb=4'hf; wvalid=1;
    tick();
    wvalid=0;
    tick();
    drain_b(OKAY);
    read_word(12,32'h01020304);
    finish_scenario("reset discards orphan W");

    // 5. Reset while both B and R are stalled; flush them and clear the register file.
    start_write(16,32'hFFFFFFFF);
    araddr=12; arvalid=1;
    ck(arready,"AR ready for dual pending response");
    tick();
    arvalid=0;
    ck(bvalid && rvalid && bresp===OKAY && rresp===OKAY && rdata===32'h01020304,
       "both responses pending before reset");
    reset_bus();
    repeat(3) begin
      ck(!bvalid && !rvalid,"no late responses from pre-reset transactions");
      tick();
    end
    read_word(12,0);
    read_word(16,0);
    write_word(16,32'h12345678);
    read_word(16,32'h12345678);
    finish_scenario("reset flushes stalled B/R and permits recovery");

    // 6. Simultaneous invalid requests must return independent error responses.
    start_write(64,32'hFFFFFFFF);
    araddr=3; arvalid=1;
    ck(arready,"invalid AR ready");
    tick();
    arvalid=0;
    repeat(3) begin
      ck(bvalid && bresp===SLVERR,"invalid write SLVERR stable");
      ck(rvalid && rresp===SLVERR && rdata===0,"invalid read SLVERR/zero stable");
      tick();
    end
    drain_b(SLVERR);
    ck(rvalid && rresp===SLVERR && rdata===0,"invalid read survives B handshake");
    rready=1;
    tick();
    rready=0;
    ck(!rvalid,"invalid R clears after handshake");
    read_word(0,0);
    read_word(16,32'h12345678);
    finish_scenario("overlapping invalid accesses and independent error responses");

    ck(scenarios==6,"all corner scenarios completed");
    $display("CORNERS PASS: %0d scenarios, %0d checks",scenarios,checks);
    $finish;
  end
  initial begin
    #100000; $fatal(1,"Corner watchdog timeout");
  end
endmodule
