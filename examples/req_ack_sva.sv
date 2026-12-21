// SPDX-License-Identifier: MIT
module req_ack_sva(input logic clk, rst_n, req, ack, busy);
  // Each sampled rising request requires acknowledgment 2..5 cycles later.
  req_ack: assert property (@(posedge clk) disable iff (!rst_n)
    $rose(req) |-> ##[2:5] ack) else $error("Request timeout");
  // A rising busy lasts at least two and at most six sampled cycles.
  busy_width: assert property (@(posedge clk) disable iff (!rst_n)
    $rose(busy) |-> busy[*2:6] ##1 !busy) else $error("Invalid busy width");
endmodule
