// SPDX-License-Identifier: MIT
`timescale 1ns/1ps
module tb_top;
  import uvm_pkg::*;
  import axil_pkg::*;
  logic clk=0;
  always #5 clk=~clk;
  axil_if bus(clk);
  `include "axil_dut_connect.svh"
  initial begin
    bus.rst_n=0;
    repeat(4) @(negedge clk);
    bus.rst_n=1;
  end
  initial begin
    uvm_config_db#(virtual axil_if)::set(null,"uvm_test_top.env.agent.*","vif",bus);
    run_test();
  end
  initial begin
    #1000000;
    $fatal(1,"UVM watchdog timeout");
  end
endmodule
