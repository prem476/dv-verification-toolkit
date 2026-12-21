// SPDX-License-Identifier: MIT
`timescale 1ns/1ps
module tb_smoke;
  logic clk=0, rst_n=0;
  always #5 clk=~clk;
  logic [31:0] awaddr=0,wdata=0,araddr=0;
  wire [31:0] rdata;
  logic [3:0] wstrb=0;
  wire [1:0] bresp,rresp;
  logic awvalid=0,wvalid=0,bready=0,arvalid=0,rready=0;
  wire awready,wready,bvalid,arready,rvalid;
  axil_reg_bank dut(.*);
  int checks=0;
  logic [31:0] held_data;
  logic [1:0] held_resp;

  task automatic send_aw(input logic [31:0] a, input int delay_cycles);
    repeat(delay_cycles) @(negedge clk);
    @(negedge clk); awaddr=a; awvalid=1;
    do @(posedge clk); while (!awready);
    @(negedge clk); awvalid=0;
  endtask
  task automatic send_w(input logic [31:0] d, input logic [3:0] s, input int delay_cycles);
    repeat(delay_cycles) @(negedge clk);
    @(negedge clk); wdata=d; wstrb=s; wvalid=1;
    do @(posedge clk); while (!wready);
    @(negedge clk); wvalid=0;
  endtask
  task automatic wr(input logic [31:0] a,d,input logic [3:0] s,
                    input int aw_delay,w_delay,stall,input logic [1:0] expected);
    fork
      send_aw(a,aw_delay);
      send_w(d,s,w_delay);
    join
    if (stall>0) begin
      do @(posedge clk); while (!bvalid);
      held_resp=bresp;
      repeat(stall-1) begin
        @(posedge clk);
        if (bvalid !== 1'b1 || bresp !== held_resp) $fatal(1,"B unstable");
      end
      @(negedge clk);
    end
    bready=1;
    do @(posedge clk); while (bvalid !== 1'b1);
    if (bvalid !== 1'b1 || bresp !== expected)
      $fatal(1,"WRITE addr=%h got=%b expected=%b",a,bresp,expected);
    checks++;
    @(negedge clk); bready=0;
  endtask
  task automatic rd(input logic [31:0] a,d,input int stall,input logic [1:0] expected);
    @(negedge clk); araddr=a; arvalid=1;
    do @(posedge clk); while (!arready);
    @(negedge clk); arvalid=0;
    if (stall>0) begin
      do @(posedge clk); while (!rvalid);
      held_resp=rresp; held_data=rdata;
      repeat(stall-1) begin
        @(posedge clk);
        if (rvalid !== 1'b1 || rresp !== held_resp || rdata !== held_data)
          $fatal(1,"R unstable");
      end
      @(negedge clk);
    end
    rready=1;
    do @(posedge clk); while (rvalid !== 1'b1);
    if (rvalid !== 1'b1 || rresp !== expected || rdata !== d)
      $fatal(1,"READ addr=%h got=%h/%b expected=%h/%b",a,rdata,rresp,d,expected);
    checks++;
    @(negedge clk); rready=0;
  endtask

  int fd, n, op, awd, wd, stall, line_no=0;
  logic [31:0] addr, data, exp_data;
  logic [3:0] strb;
  logic [1:0] resp;
  string vectors;
  initial begin
    repeat(4) @(negedge clk);
    rst_n=1;
    if (!$value$plusargs("VECTORS=%s",vectors)) vectors="build/vectors.txt";
    fd=$fopen(vectors,"r");
    if (!fd) $fatal(1,"Cannot open %s",vectors);
    while (!$feof(fd)) begin
      n=$fscanf(fd,"%d %h %h %h %d %d %d %h %h\n",
                 op,addr,data,strb,awd,wd,stall,resp,exp_data);
      if (n==9) begin
        line_no++;
        case(op)
          0: wr(addr,data,strb,awd,wd,stall,resp);
          1: rd(addr,exp_data,stall,resp);
          2: begin
            @(negedge clk); rst_n=0;
            repeat(3) @(negedge clk);
            rst_n=1;
          end
          default: $fatal(1,"Unknown vector operation");
        endcase
      end else if (n!=-1) $fatal(1,"Malformed vector after line %0d",line_no);
    end
    $fclose(fd);
    if (checks==0) $fatal(1,"No data checks executed");
    $display("SMOKE PASS: %0d checks, %0d vectors",checks,line_no);
    $finish;
  end
  initial begin
    #1000000; $fatal(1,"Watchdog timeout");
  end
endmodule
