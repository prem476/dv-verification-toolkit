// SPDX-License-Identifier: MIT
module constraints_demo;
  class request;
    rand bit [31:0] addr;
    rand bit [3:0] mask;
    rand byte unsigned lanes[4];
    constraint aligned { addr inside {[0:63]}; addr[1:0]==0; }
    constraint useful_mask { mask != 0; }
    constraint unique_lanes {
      foreach(lanes[i]) lanes[i] inside {[0:15]};
      foreach(lanes[i]) foreach(lanes[j]) if(i<j) lanes[i]!=lanes[j];
    }
  endclass
  class one_runs;
    rand bit [31:0] pattern;
    constraint exactly_three_runs {
      $countones(pattern)==12;
      $countones(pattern & ~(pattern << 1))==3;
    }
  endclass
  initial begin
    request req=new;
    one_runs runs=new;
    repeat(20) begin
      if (!req.randomize() || !runs.randomize()) $fatal(1,"Randomize failed");
      assert(req.addr[1:0]==0 && req.mask!=0) else $fatal(1,"Bad request");
      foreach(req.lanes[i]) foreach(req.lanes[j])
        if(i<j) assert(req.lanes[i]!=req.lanes[j]) else $fatal(1,"Duplicate lane");
      assert($countones(runs.pattern)==12 &&
             $countones(runs.pattern & ~(runs.pattern<<1))==3) else $fatal(1,"Bad runs");
    end
    $display("CONSTRAINTS PASS");
    $finish;
  end
endmodule
