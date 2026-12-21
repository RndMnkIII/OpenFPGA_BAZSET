// SPDX-License-Identifier: GPL-3.0-only
// Pocket AS1C8M16PL-70BIN per package PHY candidate, 48 MHz.
`timescale 1ns/1ps
module expro02_pocket_psram_phy #(
 parameter integer INIT_CYCLES=8000, // >= 150 us at 48 MHz
 parameter integer MAX_ACTIVE_CYCLES=64
)(
 input logic clk,cram_clk_in,reset,req,wr,
 input logic [16:0] addr,
 input logic [7:0] count,
 input logic [15:0] wdata,
 input logic [1:0] be,
 output logic ready,rsp,output logic [15:0] rdata,
 output logic init_done,fault,
 output logic [3:0] dbg_state,output logic [2:0] dbg_step,output logic [15:0] dbg_dq,output logic [1:0] dbg_why,
 output logic [15:0] dbg_atest,output logic [15:0] dbg_bcr,
 output logic [15:0] dbg_bcr1,dbg_didr,output wire [3:0] dbg_cal,
 output logic rd_skew_o,wr_skew_o,
 output wire [14:0] dbg_wh,output wire [15:0] dbg_qa,dbg_qb,dbg_qc,
 output wire [1:0] rd_delay_o,
 output logic [21:16] cram_a,
 inout wire [15:0] cram_dq,input wire cram_wait,output wire cram_clk,
 output logic cram_adv_n,cram_cre,cram_ce0_n,
 output wire cram_ce1_n,
 output logic cram_oe_n,cram_we_n,cram_ub_n,cram_lb_n,
 input logic [255:0] burst_wdata
);
 // BCR: synchronous, variable latency code 3 (4 clocks), active-low WAIT,
 // WAIT contemporaneous to data (WC=0), half strength, continuous no-wrap.
 localparam logic [15:0] BCR=16'h191f; // P026: reference WC=1 (WAIT one clock before data), continuous
 // Test word beyond both 256 KiB project apertures, excludes top-of-die register sequence.
 localparam logic [21:0] TEST_ADDR=22'h020000;
 localparam logic [15:0] TEST_WORD=16'h96a5;
 localparam integer INIT_BITS=$clog2(INIT_CYCLES+1);
 localparam integer ACTIVE_BITS=$clog2(MAX_ACTIVE_CYCLES+1);
 typedef enum logic [3:0] {PWR,CFG_SETUP,CFG_ADDR,CFG_WRITE,CFG_HOLD,CFG_GAP,
                          CLOCK_START,IDLE,ADDR,TURN,STREAM,GAP,FAIL,AOP} state_t;
 state_t state;
 logic [INIT_BITS-1:0] init_ctr;
 logic [ACTIVE_BITS-1:0] ttl;
 logic [3:0] phase_ctr;
 logic [2:0] self_step;
 // P023 WAIT/DQ skew calibration: skew=1 pairs DQ at edge k+1 with WAIT at edge k.
 logic [1:0] rd_skew; logic wr_skew,wait_q; logic [2:0] wait_sr;
 // cal 0 = probe (delay 3, rising capture, never accepted); cal 1..8 = {cap_neg,delay}.
 logic [3:0] cal; wire cap_neg=(cal>=4'd5);
 // P028: end-to-end 4-word sync burst write/read check (steps 5/6).
 localparam logic [21:0] BURST_ADDR=22'h020010;
 localparam logic [63:0] BURST_PAT={16'hc3a3,16'hc3a2,16'hc3a1,16'hc3a0};
 logic hitw1,chk_bad; logic [2:0] chk_i;
 // P030 write-placement probe: two sync single writes before the read probe.
 logic [1:0] pre;
 // P035: never let a sync burst cross a 128-word physical row; split and re-issue.
 logic [21:0] cur_a; logic resume;
 wire [21:0] next_a=cur_a+22'd1;
 // P037 (measured P036): a sync read never returns the FIRST word of a chip row.
 // Game traffic maps each 64-word logical block to its own 128-word physical row at
 // offsets 1..64, so no access ever touches a row-start word or crosses a row.
 function automatic [21:0] rowmap(input logic [21:0] l);
  rowmap={l[20:6],1'b0,l[5:0]};
 endfunction
 wire row_cross=init_done&&(next_a[5:0]==6'd0); // split bursts at logical 64-word blocks
 wire [15:0] chk_exp=16'hc3a0|{13'd0,chk_i};
 wire [255:0] init_bw={192'd0,BURST_PAT};
 wire chk_now=(!init_done&&self_step==3'd6&&read_sample_valid);
 wire chk_miss=chk_now&&(rdata!==chk_exp);
 assign dbg_cal=cal;
 always @(posedge clk) begin wait_q<=cram_wait; wait_sr<={wait_sr[1:0],cram_wait}; end
 assign rd_skew_o=|rd_skew; assign rd_delay_o=rd_skew; assign wr_skew_o=wr_skew;
 wire rd_wait=(rd_skew==0)?cram_wait:wait_sr[rd_skew-1];
 // P029: ignore WAIT samples taken before E3 (pin undriven/not yet asserted after CE#
 // low can read high). ttl at STREAM edge Ek equals k; the WAIT sample used is from
 // edge E(k-delay).
 wire [ACTIVE_BITS:0] wait_age=writing?({1'b0,ttl}-{{ACTIVE_BITS{1'b0}},wr_skew}):({1'b0,ttl}-{{(ACTIVE_BITS-1){1'b0}},rd_skew});
 wire wait_trust=(wait_age>=3)&&!wait_age[ACTIVE_BITS];
 wire wait_eff=wait_trust&&(writing?(wr_skew?wait_q:cram_wait):rd_wait);
 // P021 async init engine (proven Pocket ADMUX async timing, 1 cycle ADV pulse).
 logic [2:0] ainit; logic [3:0] ak;
 // P027 ops. The PSRAM keeps its BCR across Pocket core reloads, so it may start in
 // SYNC mode. op0 (clock running) writes the power-on default BCR to force async.
 // 0 CR write 9D1F (clock on)  1 CR read (pre 0000)  2 ramp write x8 (clock off)
 // 3 read word0  4 read word1  5 CR write BCR  6 CR read (pre FFFF)
 localparam logic [15:0] BCR_ASYNC=16'h9d1f;
 wire a_wr=(ainit==3'd0)||(ainit==3'd2)||(ainit==3'd5);
 wire a_cr=(ainit==3'd0)||(ainit==3'd1)||(ainit==3'd5)||(ainit==3'd6);
 localparam logic [15:0] ATEST_WORD=16'h5a30; // P024: ramp 5a30..5a37 at TEST_ADDR+0..7
 logic [2:0] an;
 logic [7:0] beats;
 logic writing;
 logic [15:0] wr_buf,dq_out;
  // Sample DQ at the SAME SYS edge as each accepted WAIT beat. Direct input FF:
  // no mux, enable, reset or compare on the pad-to-FF data path.
  logic [15:0] dq_sample;
  // P025: board round trip (clock out + tACLK 9 ns + return) is ~1 clock, so the
  // posedge sample sits on the data transition. Capture DQ on the falling edge
  // (mid-eye), then retime into the posedge domain. Calibration selects delay 1.
  logic [15:0] dq_neg;
  always @(negedge clk) dq_neg<=cram_dq;
  always @(posedge clk) dq_sample<=cap_neg?dq_neg:cram_dq;
  // The previous published rdata value remains stable on invalid cycles just
  // as before. A valid read exposes the new same-edge sample; a write/no-op
  // exposes zero. This removes WAIT and write-mode muxing from the DQ input FF.
  logic read_sample_valid,write_zero;
  logic [15:0] held_rdata;
  assign rdata=read_sample_valid?dq_sample:write_zero?16'd0:held_rdata;
  always @(posedge clk or posedge local_reset)begin
   if(local_reset)held_rdata<=0;else held_rdata<=rdata;
  end
 logic [3:0] wr_index;
 wire [3:0] wr_next=wr_index+1'b1;
 logic [1:0] be_buf;
 logic dq_drive,clk_run,clk_gate;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic clock_run_meta,clock_run_sync;
 // Async reset assertion with synchronized deassertion. Explicit FPGA power-up init gives
 // the FPGA configured-output state the same safety polarity as asserted reset.
 // Neither controller nor pin stages depend on a running clock to reach safe state.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic reset_meta,reset_sync;
 wire local_reset=reset_sync;
 // The initial block is synthesis power-up state, so use ordinary edge-triggered
 // always blocks below rather than always_ff single-process declarations.
 initial begin
  reset_meta=1'b1;reset_sync=1'b1;
  clk_run=1'b0;clk_gate=1'b0;dq_drive=1'b0;
  clock_run_meta=1'b0;clock_run_sync=1'b0;
  cram_a=6'd0;cram_adv_n=1;cram_cre=0;cram_ce0_n=1;cram_oe_n=1;
  cram_we_n=1;cram_ub_n=1;cram_lb_n=1;rsp=0;init_done=0;fault=0;read_sample_valid=0;write_zero=0;
 end
 always @(posedge clk or posedge reset)begin
  if(reset)begin reset_meta<=1;reset_sync<=1;end
  else begin reset_meta<=0;reset_sync<=reset_meta;end
 end
 wire [17:0] addr_end={1'b0,addr}+{10'd0,count};
 // Enable changes ONLY on the falling edge, never asynchronously. If reset
 // arrives while clk is stopped high, the current high pulse is allowed to
 // finish; pins are asynchronously deselected independently. If stopped low,
 // a few complete clocks may precede synchronized disable with CE high. No runt
 // pulse or active memory command; BCR setup is >INIT_CYCLES later.
 // Clock-to-pin / generated-clock setup/hold still requires board STA.
 // clk_run is asynchronously cleared for bus safety. Isolate that async
 // edge from the clock gate by two positive-edge stages with no async clear.
 // These power up disabled and settle while CE is inactive.
 always @(posedge clk)begin
  clock_run_meta<=clk_run;clock_run_sync<=clock_run_meta;
 end
 always @(negedge clk)begin
  clk_gate<=clock_run_sync;
 end
 // P027: phase-advanced PLL clock forwarded through a DDIO output so it can be
 // stopped LOW cleanly for asynchronous accesses and run for sync/CR-reset ops.
 logic run_c1,run_c;
 always @(posedge cram_clk_in) begin run_c1<=clock_run_sync; run_c<=run_c1; end
 altddio_out #(.extend_oe_disable("OFF"),.intended_device_family("Cyclone V"),
  .invert_output("OFF"),.lpm_hint("UNUSED"),.lpm_type("altddio_out"),
  .oe_reg("UNREGISTERED"),.power_up_high("OFF"),.width(1)) cram_clk_ddio(
  .datain_h(run_c),.datain_l(1'b0),.outclock(cram_clk_in),.dataout(cram_clk),
  .aclr(1'b0),.aset(1'b0),.oe(1'b1),.outclocken(1'b1),.sclr(1'b0),.sset(1'b0));
 assign cram_ce1_n=1'b1; // one die/package; CE1 never enabled
 assign cram_dq=dq_drive ? dq_out : 16'hzzzz;
 assign ready=(state==IDLE)&&init_done&&!local_reset&&!fault&&!resume;
 // P022 waveform capture of the self-test step-2 sync read. E0 = edge in ADDR.
 // dbg_wh[14] = WAIT at E0 ... dbg_wh[0] = WAIT at E14.
 // dbg_qa/qb/qc = DQ pin at E2/E3/E4 (E2 is the first STREAM evaluation).
 logic [3:0] wcyc; logic wcap; logic [59:0] codes;
 // P024 capture: first sync read (step0, delay 0). code(Ek) = {DQ[15:4]==5a3, DQ[3:0]}.
 // codes[59:55]=E1 ... codes[4:0]=E12.
 wire [4:0] code_now={wait_q,dq_sample[15:4]==12'h5a3,dq_sample[3],dq_sample[1:0]}; // P030: bit3 marks 5a3e/5a3f
 always @(posedge clk or posedge local_reset)begin
  if(local_reset)begin wcyc<=0;wcap<=0;codes<=0;end
  else begin
   if(state==ADDR&&!init_done&&self_step==0&&pre==2'd2&&!wcap)begin wcap<=1;wcyc<=1;end
   else if(wcap&&wcyc!=0&&wcyc<4'd14)begin
    wcyc<=wcyc+1'b1;
    if(wcyc>=4'd2)codes<={codes[54:0],code_now}; // dq_sample at wcyc k = pin at E(k-1)
   end
  end
 end
 assign dbg_wh=codes[59:45]; assign dbg_qa={1'b0,codes[44:30]}; assign dbg_qb={1'b0,codes[29:15]}; assign dbg_qc={1'b0,codes[14:0]};
 // P020 boot diagnostics (observer only).
 assign dbg_state=state; assign dbg_step=self_step;
 always @(posedge clk or posedge local_reset)begin
  if(local_reset)begin dbg_dq<=16'h0000;dbg_why<=0;end
  else begin
   if(state==GAP&&!init_done)dbg_dq<=dq_sample;
   if(state!=FAIL&&dbg_why==0)begin
    if(state==GAP&&!init_done&&((self_step==2&&dq_sample!==TEST_WORD)||(self_step==4&&dq_sample!==16'h3ca5)))dbg_why<=1;
    else if(state==STREAM&&ttl==ACTIVE_BITS'(MAX_ACTIVE_CYCLES-1))dbg_why<=2;
    else if(state==FAIL)dbg_why<=3;
   end
  end
 end
 // Fall-edge output staging gives approximately half-period setup/hold
 // to external active clock edge. Register DQ data, direction and control together.
 logic [21:16] phase_cram_a;
 logic phase_cram_adv_n,phase_cram_cre,phase_cram_ce0_n,phase_cram_oe_n,
       phase_cram_we_n,phase_cram_ub_n,phase_cram_lb_n,phase_dq_drive;
 logic [15:0] phase_dq_out;
 always @(negedge clk or posedge local_reset)begin
  if(local_reset)begin
   cram_a<=0;cram_adv_n<=1;cram_cre<=0;cram_ce0_n<=1;cram_oe_n<=1;
   cram_we_n<=1;cram_ub_n<=1;cram_lb_n<=1;dq_drive<=0;dq_out<=0;
  end else begin
   cram_a<=phase_cram_a;
   cram_adv_n<=phase_cram_adv_n;
   cram_cre<=phase_cram_cre;
   cram_ce0_n<=phase_cram_ce0_n;
   cram_oe_n<=phase_cram_oe_n;
   cram_we_n<=phase_cram_we_n;
   cram_ub_n<=phase_cram_ub_n;
   cram_lb_n<=phase_cram_lb_n;
   dq_drive<=phase_dq_drive;
   dq_out<=phase_dq_out;
  end
 end
 task automatic begin_transfer(input logic ww,input logic [21:0] aa,
                               input logic [7:0] nn,input logic [15:0] dd,
                               input logic [1:0] bb,input logic [255:0] dd_burst);
 logic [21:0] ae;
 begin
   ae=(init_done?rowmap(aa):aa)+{21'd0,ww};
   beats<=nn;writing<=ww;wr_buf<=nn!=1&&ww?dd_burst[15:0]:dd;wr_index<=0;be_buf<=bb;
   // P031 (measured P030): sync read data for word n arrives at E(4+n) but word 0 is
   // never driven, so reads take E5 = physical A+1. Sync writes (timing 1) land at A.
   // Writes therefore go to physical A+1; logical address A is consistent for both.
   phase_cram_a<=ae[21:16];phase_dq_out<=ae[15:0];phase_dq_drive<=1;
   phase_cram_ce0_n<=0;phase_cram_adv_n<=0;phase_cram_we_n<=!ww;phase_cram_oe_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;
   cur_a<=aa;ttl<=0;state<=ADDR;
 end
 endtask
 task automatic restart_transfer();
 logic [21:0] ae;
 begin
   ae=(init_done?rowmap(cur_a):cur_a)+{21'd0,writing};
   phase_cram_a<=ae[21:16];phase_dq_out<=ae[15:0];phase_dq_drive<=1;
   phase_cram_ce0_n<=0;phase_cram_adv_n<=0;phase_cram_we_n<=!writing;phase_cram_oe_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;
   ttl<=0;state<=ADDR;
 end
 endtask
 always @(posedge clk or posedge local_reset) begin
  if(local_reset)begin
   rsp<=0;read_sample_valid<=0;write_zero<=0;
    begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end state<=PWR;init_ctr<=0;ttl<=0;phase_ctr<=0;self_step<=0;
   init_done<=0;fault<=0;beats<=0;writing<=0;wr_buf<=0;ainit<=0;ak<=0;an<=0;rd_skew<=2'd3;cal<=0;pre<=0;resume<=0;cur_a<=0;hitw1<=0;chk_bad<=0;chk_i<=0;wr_skew<=0;dbg_atest<=16'hdead;dbg_bcr<=16'hdead;dbg_bcr1<=16'hdead;dbg_didr<=16'hdead;
   be_buf<=0;wr_index<=0;phase_dq_out<=0;phase_cram_a<=0;clk_run<=0;
  end else begin
   if(chk_now)begin chk_i<=chk_i+1'b1;if(chk_miss)chk_bad<=1;end
   rsp<=0;read_sample_valid<=0;write_zero<=0;
    case(state)
   PWR:if(init_ctr==INIT_BITS'(INIT_CYCLES-1))begin
     ainit<=0;ak<=0;clk_run<=1;state<=AOP;
    end else begin init_ctr<=init_ctr+1'b1;if(init_ctr==INIT_BITS'(INIT_CYCLES-33))clk_run<=1;end
   // ainit 0: async array write ATEST_WORD @TEST_ADDR; 1: async array read;
   // 2: async BCR write (CRE=1, A19:18=10, value on A/DQ); 3: async BCR read.
   AOP:begin
    ak<=ak+1'b1;
    case(ak)
     4'd0:begin
      phase_cram_cre<=a_cr;
      phase_cram_a<=a_cr?6'b001000:TEST_ADDR[21:16];
      case(ainit)
       3'd0:phase_dq_out<=BCR_ASYNC;
       3'd2:phase_dq_out<=TEST_ADDR[15:0]|{13'd0,an};
       3'd4:phase_dq_out<=TEST_ADDR[15:0]|16'd1;
       3'd5:phase_dq_out<=BCR;
       3'd6:phase_dq_out<=16'hffff;
       3'd3:phase_dq_out<=TEST_ADDR[15:0];
       default:phase_dq_out<=16'h0000;
      endcase
      phase_dq_drive<=1;
      phase_cram_ce0_n<=0;phase_cram_adv_n<=0;phase_cram_oe_n<=1;
      phase_cram_we_n<=!a_wr;
      phase_cram_lb_n<=0;phase_cram_ub_n<=0;
     end
     4'd1:phase_cram_adv_n<=1;           // address latched on ADV rising
     4'd2:phase_dq_drive<=0;             // address hold, then release bus
     4'd3:if(a_wr)begin phase_dq_drive<=1;
           phase_dq_out<=(ainit==3'd0)?BCR_ASYNC:(ainit==3'd5)?BCR:(ATEST_WORD|{13'd0,an});end
          else phase_cram_oe_n<=0;
     4'd6:phase_cram_we_n<=1;            // >=125 ns write pulse
     4'd7:begin
      case(ainit)
       3'd1:dbg_bcr<=dq_sample;
       3'd3:dbg_atest<=dq_sample;
       3'd4:dbg_didr<=dq_sample;          // reused slot: async read of word1 (expect 5a31)
       3'd6:dbg_bcr1<=dq_sample;
       default:;
      endcase
      phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
      phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0;
     end
     4'd9:if(ainit==3'd0)clk_run<=0;    // stop the clock (CE# high) before async ops
     4'd12:if(ainit!=3'd0)begin
      ak<=0;
      if(ainit==3'd6)begin phase_ctr<=3;state<=CFG_GAP;end
      else if(ainit==3'd2&&an!=3'd7)an<=an+1'b1;
      else begin an<=0;ainit<=ainit+1'b1;end
     end
     4'd15:begin ak<=0;ainit<=3'd1;end   // op0 ends late: clock fully stopped
     default:;
    endcase
   end
   CFG_SETUP:if(phase_ctr==0)begin phase_cram_ce0_n<=0;phase_cram_adv_n<=0;phase_ctr<=2;state<=CFG_ADDR;end
     else phase_ctr<=phase_ctr-1'b1;
   CFG_ADDR:if(phase_ctr==0)begin phase_cram_we_n<=0;phase_ctr<=4;state<=CFG_WRITE;end
     else phase_ctr<=phase_ctr-1'b1;
   CFG_WRITE:if(phase_ctr==0)begin phase_cram_we_n<=1;phase_ctr<=2;state<=CFG_HOLD;end
     else phase_ctr<=phase_ctr-1'b1;
   CFG_HOLD:if(phase_ctr==0)begin begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end phase_ctr<=3;state<=CFG_GAP;end
     else phase_ctr<=phase_ctr-1'b1;
   CFG_GAP:if(phase_ctr==0)begin clk_run<=1;phase_ctr<=3;state<=CLOCK_START;end
     else phase_ctr<=phase_ctr-1'b1;
   CLOCK_START:if(phase_ctr==0)state<=IDLE;else phase_ctr<=phase_ctr-1'b1;
   IDLE:begin
    if(resume)begin resume<=0;restart_transfer();end
    else if(!init_done&&pre==2'd0)begin wr_skew<=1;begin_transfer(1,TEST_ADDR+22'd2,8'd1,16'h5a3e,2'b11,256'd0);end
    else if(!init_done&&pre==2'd1)begin wr_skew<=1;begin_transfer(1,TEST_ADDR+22'd5,8'd1,16'h5a3f,2'b11,256'd0);end
    else if(!init_done)case(self_step)
     0:begin if(pre==2'd2)wr_skew<=1;begin_transfer(0,TEST_ADDR,(cal==4'd0)?8'd8:8'd1,16'd0,2'b11,256'd0);end
     1:begin_transfer(1,TEST_ADDR,8'd1,TEST_WORD,2'b11,256'd0);
     2:begin_transfer(0,TEST_ADDR,8'd1,16'd0,2'b11,256'd0);
     3:begin_transfer(1,TEST_ADDR,8'd1,16'h3c81,2'b10,256'd0); // high-lane-only write
     4:begin_transfer(0,TEST_ADDR,8'd1,16'd0,2'b11,256'd0);
     5:begin_transfer(1,BURST_ADDR,8'd4,16'd0,2'b11,{192'd0,BURST_PAT});
     6:begin chk_i<=0;chk_bad<=0;begin_transfer(0,BURST_ADDR,8'd4,16'd0,2'b11,256'd0);end
     default:begin init_done<=1;dbg_didr<={8'h00,cal,wr_skew,hitw1,chk_bad,1'b1};end
    endcase
    else if(req)begin
     if(count==0||count>128||addr_end>18'd131072||(wr&&!(count==1||(count>=4&&count<=16&&count[1:0]==0&&be==2'b11))))begin state<=FAIL;fault<=1;init_done<=0;begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end end
     else if(wr&&be==0)begin rsp<=1;write_zero<=1;end
     else begin_transfer(wr,{5'b0,addr},count,wdata,be,burst_wdata);
    end
   end
   ADDR:begin
    // Address sampled by device at this edge. Release address before enabling OE.
    phase_cram_adv_n<=1;phase_cram_we_n<=1;
    // P026: keep the address driven one clock after ADV# rises (tAVH), like the async engine.
    phase_cram_lb_n<=writing?!be_buf[0]:1'b0;phase_cram_ub_n<=writing?!be_buf[1]:1'b0;
    ttl<=ttl+1'b1;state<=TURN;
   end
   TURN:begin
    phase_dq_drive<=writing;phase_dq_out<=wr_buf;phase_cram_oe_n<=writing;ttl<=ttl+1'b1;state<=STREAM;
   end
   STREAM:begin
    ttl<=ttl+1'b1;
    // No async synchronization of WAIT: synchronous data-valid paired with DQ.
    // Active-low stall, same-cycle data. Both inputs must be captured at common edge.
    if(wait_eff)begin
     if(!init_done&&self_step<3'd5&&pre==2'd3&&!(self_step==0&&cal==4'd0))begin
      // End the one-beat boot transfer on the original WAIT edge.
       // Compare captured data in the already-deselected GAP next SYS edge.
       begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
        phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0;end
       state<=GAP;
     end else begin
      read_sample_valid<=!writing;write_zero<=writing;rsp<=!writing||beats==1;
      if(beats==1)begin begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end state<=GAP;end
      else begin
       beats<=beats-1'b1;cur_a<=next_a;
       if(writing)begin wr_index<=wr_next;phase_dq_out<=init_done?burst_wdata[16*wr_next+:16]:init_bw[16*wr_next+:16];
        wr_buf<=init_done?burst_wdata[16*wr_next+:16]:init_bw[16*wr_next+:16];end
       if(row_cross)begin
        resume<=1;state<=GAP;
        phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
        phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0;
       end
      end
     end
    end
    // Bound CE# active duration, provide refresh and terminate on a nonresponding die.
    // Strict timeout even if some beats arrived; never corrupt or retry a write.
    if(ttl==ACTIVE_BITS'(MAX_ACTIVE_CYCLES-1))begin rsp<=0;begin state<=FAIL;fault<=1;init_done<=0;begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end end end
   end
   GAP:if(resume)begin state<=IDLE;phase_cram_ce0_n<=1;phase_dq_drive<=0;end else begin begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end
     // A bad boot read reports fault one SYS edge later; CE is already high
     // and init_done remains false. Successful boot advances at the same IDLE edge.
     if(!init_done&&pre!=2'd3&&!(pre==2'd2&&self_step==0&&cal==4'd0))begin pre<=pre+1'b1;state<=IDLE;end
     else if(!init_done)begin
      if(pre==2'd2)pre<=2'd3;
      // step0: sync read of the async-written ATEST_WORD calibrates read skew.
      // step2: read-back of sync write calibrates write skew (one retry each).
      if(self_step==0&&(dq_sample!==(ATEST_WORD|16'd1)||cal==4'd0))begin
       if(cal!=4'd8)begin cal<=cal+1'b1;rd_skew<=cal[1:0];state<=IDLE;end
       else begin state<=FAIL;fault<=1;init_done<=0;end
      end else if(self_step==2&&dq_sample!==TEST_WORD)begin
       state<=FAIL;fault<=1;init_done<=0;
      end else if(self_step==4&&dq_sample!==16'h3ca5)
       begin state<=FAIL;fault<=1;init_done<=0;end
      else if(self_step==6&&(chk_bad||chk_miss||(chk_i+{2'd0,chk_now})!=3'd4))
       begin state<=FAIL;fault<=1;init_done<=0;dbg_didr<={8'h00,cal,wr_skew,hitw1,1'b1,1'b0};end
      else begin if(self_step==0)hitw1<=(dq_sample===(ATEST_WORD|16'd1));self_step<=self_step+1'b1;state<=IDLE;end
     end else state<=IDLE;
    end // >=2 complete clock periods CE# high before next address
   FAIL:begin begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end fault<=1;end
   default:begin state<=FAIL;fault<=1;init_done<=0;begin phase_cram_ce0_n<=1;phase_cram_oe_n<=1;phase_cram_we_n<=1;phase_cram_adv_n<=1;
   phase_cram_lb_n<=1;phase_cram_ub_n<=1;phase_cram_cre<=0;phase_dq_drive<=0; end end
   endcase
  end
 end
endmodule

