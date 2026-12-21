// SPDX-License-Identifier: MIT
package axil_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class axil_item extends uvm_sequence_item;
    rand bit is_write;
    rand logic [31:0] addr, data;
    rand logic [3:0] strb;
    rand int unsigned aw_delay, w_delay, stall;
    logic [1:0] resp;
    int order; // -1: AW first, 0: same cycle, +1: W first
    constraint c_addr {
      addr dist { [32'h0:32'h3f] :/ 80, [32'h40:32'hff] :/ 20 };
      addr[1:0] dist { 0 := 8, [1:3] :/ 2 };
    }
    constraint c_delay { aw_delay inside {[0:3]}; w_delay inside {[0:3]}; stall inside {[0:4]}; }
    `uvm_object_utils(axil_item)
    function new(string name="axil_item"); super.new(name); endfunction
  endclass

  class axil_driver extends uvm_driver #(axil_item);
    `uvm_component_utils(axil_driver)
    virtual axil_if vif;
    function new(string name, uvm_component parent); super.new(name,parent); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db#(virtual axil_if)::get(this,"","vif",vif))
        `uvm_fatal("NOVIF","Missing virtual interface")
    endfunction
    task send_aw(axil_item t);
      repeat(t.aw_delay) @(negedge vif.clk);
      @(negedge vif.clk); vif.awaddr=t.addr; vif.awvalid=1;
      do @(vif.mon); while (vif.mon.awready !== 1'b1);
      @(negedge vif.clk); vif.awvalid=0;
    endtask
    task send_w(axil_item t);
      repeat(t.w_delay) @(negedge vif.clk);
      @(negedge vif.clk); vif.wdata=t.data; vif.wstrb=t.strb; vif.wvalid=1;
      do @(vif.mon); while (vif.mon.wready !== 1'b1);
      @(negedge vif.clk); vif.wvalid=0;
    endtask
    task drive_write(axil_item t);
      fork
        send_aw(t);
        send_w(t);
      join
      if (t.stall>0) begin
        do @(vif.mon); while (vif.mon.bvalid !== 1'b1);
        repeat(t.stall-1) @(vif.mon);
        @(negedge vif.clk);
      end
      vif.bready=1;
      do @(vif.mon); while (vif.mon.bvalid !== 1'b1);
      @(negedge vif.clk); vif.bready=0;
    endtask
    task drive_read(axil_item t);
      @(negedge vif.clk); vif.araddr=t.addr; vif.arvalid=1;
      do @(vif.mon); while (vif.mon.arready !== 1'b1);
      @(negedge vif.clk); vif.arvalid=0;
      if (t.stall>0) begin
        do @(vif.mon); while (vif.mon.rvalid !== 1'b1);
        repeat(t.stall-1) @(vif.mon);
        @(negedge vif.clk);
      end
      vif.rready=1;
      do @(vif.mon); while (vif.mon.rvalid !== 1'b1);
      @(negedge vif.clk); vif.rready=0;
    endtask
    task run_phase(uvm_phase phase);
      axil_item t;
      vif.awaddr=0; vif.awvalid=0; vif.wdata=0; vif.wstrb=0;
      vif.wvalid=0; vif.bready=0; vif.araddr=0; vif.arvalid=0; vif.rready=0;
      wait(vif.rst_n === 1'b1);
      forever begin
        seq_item_port.get_next_item(t);
        if (t.is_write) drive_write(t); else drive_read(t);
        seq_item_port.item_done();
      end
    endtask
  endclass

  class axil_monitor extends uvm_monitor;
    `uvm_component_utils(axil_monitor)
    virtual axil_if vif;
    uvm_analysis_port #(axil_item) ap;
    bit got_aw, got_w, got_ar;
    logic [31:0] wa, wd, ra;
    logic [3:0] ws;
    int unsigned cycle_no, aw_cycle, w_cycle, b_stalls, r_stalls;
    function new(string name,uvm_component parent);
      super.new(name,parent); ap=new("ap",this);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db#(virtual axil_if)::get(this,"","vif",vif))
        `uvm_fatal("NOVIF","Missing virtual interface")
    endfunction
    task run_phase(uvm_phase phase);
      axil_item t;
      forever begin
        @(vif.mon);
        if (vif.mon.rst_n !== 1'b1) begin
          got_aw=0; got_w=0; got_ar=0; cycle_no=0; b_stalls=0; r_stalls=0;
          continue;
        end
        cycle_no++;
        if (vif.mon.awvalid && vif.mon.awready) begin
          if (got_aw) `uvm_error("AW","Duplicate outstanding AW")
          got_aw=1; wa=vif.mon.awaddr; aw_cycle=cycle_no;
        end
        if (vif.mon.wvalid && vif.mon.wready) begin
          if (got_w) `uvm_error("W","Duplicate outstanding W")
          got_w=1; wd=vif.mon.wdata; ws=vif.mon.wstrb; w_cycle=cycle_no;
        end
        if (vif.mon.arvalid && vif.mon.arready) begin
          if (got_ar) `uvm_error("AR","Duplicate outstanding AR")
          got_ar=1; ra=vif.mon.araddr;
        end
        if (vif.mon.bvalid && !vif.mon.bready) b_stalls++;
        if (vif.mon.rvalid && !vif.mon.rready) r_stalls++;
        if (vif.mon.bvalid && vif.mon.bready) begin
          if (!(got_aw && got_w)) `uvm_error("B","Response without complete write")
          else begin
            t=axil_item::type_id::create("observed_write");
            t.is_write=1; t.addr=wa; t.data=wd; t.strb=ws; t.resp=vif.mon.bresp;
            t.order=aw_cycle<w_cycle ? -1 : (aw_cycle>w_cycle ? 1 : 0);
            t.stall=b_stalls;
            ap.write(t);
          end
          got_aw=0; got_w=0; b_stalls=0;
        end
        if (vif.mon.rvalid && vif.mon.rready) begin
          if (!got_ar) `uvm_error("R","Response without read request")
          else begin
            t=axil_item::type_id::create("observed_read");
            t.is_write=0; t.addr=ra; t.data=vif.mon.rdata; t.resp=vif.mon.rresp;
            t.stall=r_stalls;
            ap.write(t);
          end
          got_ar=0; r_stalls=0;
        end
      end
    endtask
    function void check_phase(uvm_phase phase);
      super.check_phase(phase);
      if (got_aw || got_w || got_ar) `uvm_error("PENDING","Uncompleted request")
    endfunction
  endclass

  // This scoreboard targets serialized transactions, as issued by this driver.
  class axil_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(axil_scoreboard)
    uvm_analysis_imp #(axil_item,axil_scoreboard) imp;
    logic [31:0] expected [0:15];
    int checked=0, expected_count=0;
    function new(string name,uvm_component parent);
      super.new(name,parent); imp=new("imp",this);
      foreach(expected[i]) expected[i]=0;
    endfunction
    function void write(axil_item t);
      bit legal;
      logic [1:0] er;
      logic [31:0] ed;
      checked++;
      if ($isunknown(t.addr) || (t.is_write && $isunknown({t.data,t.strb}))) begin
        `uvm_error("XINPUT","Unknown observed address/data/strobe")
        return;
      end
      legal=(t.addr[31:6]=='0 && t.addr[1:0]==0);
      er=legal ? 2'b00 : 2'b10;
      if (t.resp !== er)
        `uvm_error("RESP",$sformatf("addr=%h actual=%b expected=%b",t.addr,t.resp,er))
      if (t.is_write) begin
        if (legal)
          for (int i=0;i<4;i++)
            if (t.strb[i]) expected[t.addr[5:2]][8*i+:8]=t.data[8*i+:8];
      end else begin
        ed=legal ? expected[t.addr[5:2]] : 32'b0;
        if (t.data !== ed)
          `uvm_error("DATA",$sformatf("addr=%h actual=%h expected=%h",t.addr,t.data,ed))
      end
    endfunction
    function void check_phase(uvm_phase phase);
      super.check_phase(phase);
      if (checked==0 || checked!=expected_count)
        `uvm_error("COUNT",$sformatf("Observed %0d expected %0d",checked,expected_count))
      else `uvm_info("COUNT",$sformatf("Checked %0d responses",checked),UVM_LOW)
    endfunction
  endclass

  class axil_coverage extends uvm_subscriber #(axil_item);
    `uvm_component_utils(axil_coverage)
    covergroup cg with function sample(bit wr, bit valid_addr,
        logic [3:0] mask, logic [1:0] resp, int ord, int stalls);
      option.per_instance=1;
      cp_op: coverpoint wr;
      cp_addr: coverpoint valid_addr;
      cp_mask: coverpoint mask iff (wr) { bins masks[]={[0:15]}; }
      cp_resp: coverpoint resp { bins okay={0}; bins slverr={2}; }
      cp_order: coverpoint ord iff (wr) { bins aw_first={-1}; bins same_cycle={0}; bins w_first={1}; }
      cp_stall: coverpoint stalls { bins none={0}; bins backpressure={[1:$]}; }
      op_addr: cross cp_op,cp_addr;
      mask_order: cross cp_mask,cp_order;
    endgroup
    function new(string name,uvm_component parent);
      super.new(name,parent); cg=new;
    endfunction
    function void write(axil_item t);
      cg.sample(t.is_write,t.addr[31:6]=='0 && t.addr[1:0]==0,
                t.strb,t.resp,t.order,t.stall);
    endfunction
    function void report_phase(uvm_phase phase);
      super.report_phase(phase);
      `uvm_info("COV",$sformatf("Functional coverage: %0.2f%%",cg.get_inst_coverage()),UVM_LOW)
    endfunction
  endclass

  class axil_agent extends uvm_agent;
    `uvm_component_utils(axil_agent)
    uvm_sequencer #(axil_item) sqr;
    axil_driver drv;
    axil_monitor mon;
    function new(string name,uvm_component parent); super.new(name,parent); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      mon=axil_monitor::type_id::create("mon",this);
      if (get_is_active()==UVM_ACTIVE) begin
        sqr=uvm_sequencer#(axil_item)::type_id::create("sqr",this);
        drv=axil_driver::type_id::create("drv",this);
      end
    endfunction
    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      if (get_is_active()==UVM_ACTIVE) drv.seq_item_port.connect(sqr.seq_item_export);
    endfunction
  endclass

  class axil_env extends uvm_env;
    `uvm_component_utils(axil_env)
    axil_agent agent;
    axil_scoreboard sb;
    axil_coverage cov;
    function new(string name,uvm_component parent); super.new(name,parent); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      agent=axil_agent::type_id::create("agent",this);
      sb=axil_scoreboard::type_id::create("sb",this);
      cov=axil_coverage::type_id::create("cov",this);
    endfunction
    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      agent.mon.ap.connect(sb.imp);
      agent.mon.ap.connect(cov.analysis_export);
    endfunction
  endclass

  class axil_directed_seq extends uvm_sequence #(axil_item);
    `uvm_object_utils(axil_directed_seq)
    int sent=0;
    function new(string name="axil_directed_seq"); super.new(name); endfunction
    task tx(bit wr, bit [31:0] addr, bit [31:0] data=0, bit [3:0] mask=15,
            int aw=0,int w=0,int st=0);
      axil_item t=axil_item::type_id::create("t");
      start_item(t);
      t.is_write=wr; t.addr=addr; t.data=data; t.strb=mask;
      t.aw_delay=aw; t.w_delay=w; t.stall=st;
      finish_item(t); sent++;
    endtask
    task body();
      for (int i=0;i<16;i++) tx(0,4*i);
      tx(1,0,32'h11223344,15,0,3,2); tx(0,0,0,15,0,0,3);
      tx(1,0,32'hAABBCCDD,5,3,0,2); tx(0,0);
      for(int mask=0;mask<16;mask++)
        for(int order=0;order<3;order++) begin
          tx(1,60,32'hDEADBEEF^mask,mask,order==2?3:0,order==0?3:0,order);
          tx(0,60);
        end
      tx(1,1,32'hFFFFFFFF); tx(0,1);
      tx(1,64,32'hFFFFFFFF); tx(0,64);
      tx(0,0); tx(0,60);
    endtask
  endclass

  class axil_random_seq extends axil_directed_seq;
    `uvm_object_utils(axil_random_seq)
    function new(string name="axil_random_seq"); super.new(name); endfunction
    task body();
      axil_item t;
      bit [31:0] saved_addr;
      repeat(128) begin
        t=axil_item::type_id::create("random_write");
        start_item(t);
        if (!t.randomize() with { is_write==1; }) `uvm_fatal("RAND","Randomization failed")
        saved_addr=t.addr;
        finish_item(t); sent++;
        tx(0,saved_addr,0,15,0,0,2);
      end
    endtask
  endclass

  class axil_base_test extends uvm_test;
    `uvm_component_utils(axil_base_test)
    axil_env env;
    function new(string name,uvm_component parent); super.new(name,parent); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase); env=axil_env::type_id::create("env",this);
    endfunction
    virtual function axil_directed_seq make_seq();
      return axil_directed_seq::type_id::create("seq");
    endfunction
    task run_phase(uvm_phase phase);
      axil_directed_seq seq;
      phase.raise_objection(this);
      seq=make_seq();
      seq.start(env.agent.sqr);
      env.sb.expected_count=seq.sent;
      phase.drop_objection(this);
    endtask
  endclass
  class axil_random_test extends axil_base_test;
    `uvm_component_utils(axil_random_test)
    function new(string name,uvm_component parent); super.new(name,parent); endfunction
    virtual function axil_directed_seq make_seq();
      return axil_random_seq::type_id::create("seq");
    endfunction
  endclass
endpackage
