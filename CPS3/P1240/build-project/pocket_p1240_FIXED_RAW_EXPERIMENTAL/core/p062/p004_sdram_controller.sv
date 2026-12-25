`timescale 1ns/1ps
// Independent full-depth single-request SDR SDRAM protocol experiment.
// No physical clock/timing proof. Controller and clk_fwd must be phase-related.
// Runtime byte order: ascending physical 16-bit word at [16*i+:16], DQM high masks.
module p004_sdram_controller #(
 parameter integer INIT_CYCLES=12000, REFRESH_PERIOD=420,
 parameter integer TRCD=2, TRP=2, TRFC=6, TMRD=3, TWR=3
)(
 input logic clk,clk_fwd,rst,req,wr,
 input logic pair_read,
 input logic [26:0] byte_addr,
 input logic [4:0] nbytes,
 input logic [127:0] din,
 input logic [15:0] dsn,
 output logic ready,done,error,
 output wire stream_valid,output wire [15:0] stream_data,
 output logic [127:0] dout,
 output logic [127:0] pair_hi,
 output logic [12:0] dram_a,
 output logic [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,
 output logic dram_ras_n,dram_cas_n,dram_we_n
);
 typedef enum logic [3:0] {
    POWER,INIT_PRE,INIT_REF1,INIT_REF2,INIT_MRS,INIT_EMRS,INIT_DONE,
    WAIT_DELAY,IDLE,ACT,TRANSFER,DRAIN,PRE,COMPLETE,REFRESH
 } state_t;
 state_t state,after_wait;
 localparam integer DELAY_W=$clog2(INIT_CYCLES+1)>4?$clog2(INIT_CYCLES+1):4;
 localparam integer REFRESH_W=$clog2(REFRESH_PERIOD+65)>4?$clog2(REFRESH_PERIOD+65):4;
 logic [DELAY_W-1:0] delay_count;
 logic [REFRESH_W-1:0] refresh_age;
 logic seen,write_l,read_phase;
 logic [25:0] addr_l;
 logic [4:0] words_l,issue;
 logic [127:0] din_l;
 logic [15:0] dsn_l,tx_data;
 logic tx_oe;
 logic rd0,rd1,rd2,rd3;
 logic [3:0] rdidx0,rdidx1,rdidx2,rdidx3;
 // Capture returns on the existing related forward-clock phase. The
 // controller consumes this held word on the next controller edge.
 logic [15:0] dq_sample;
 always @(posedge clk_fwd) dq_sample<=dram_dq;
 // P587: capture phase crosses only into a 16-bit local register, not
 // the high-fanout indexed line assembly mux. Pipeline the validity/index
 // in lockstep; final word still retires before COMPLETE is observed.
 (* preserve *) logic [15:0] dq_stage;
 always @(posedge clk) dq_stage<=dq_sample;
 assign stream_valid=rd3&&!rst&&!write_l;
 assign stream_data=dq_stage;
 wire [4:0] words_req=pair_read?5'd16:{1'b0,nbytes[4:1]};
 wire [10:0] end_col={1'b0,byte_addr[10:1]}+{6'b0,words_req};
 wire acceptable=!byte_addr[26]&&!byte_addr[0]&&
     (nbytes==5'd2 || (nbytes==5'd4&&!byte_addr[1]) ||
      (nbytes==5'd16&&byte_addr[3:1]==0))&&end_col<=11'd1024&&(!pair_read||(!wr&&nbytes==5'd16&&byte_addr[4:0]==0));
 wire [10:0] beat_col={1'b0,addr_l[10:1]}+{6'b0,issue};
 assign dram_clk=clk_fwd;
 assign dram_cke=1'b1;
 assign dram_dq=tx_oe?tx_data:16'hzzzz;
 task automatic cmd(input logic [2:0] c,input logic[1:0] b,input logic[12:0] a);
   {dram_ras_n,dram_cas_n,dram_we_n}<=c; dram_ba<=b;dram_a<=a;
 endtask
 task automatic wait_after(input state_t s,input int clocks);
   if(clocks<=1) state<=s;
   else begin delay_count<=DELAY_W'(clocks-1);after_wait<=s;state<=WAIT_DELAY;end
 endtask
 always @(posedge clk) begin
    if(rst)begin
      state<=POWER;after_wait<=POWER;delay_count<=DELAY_W'(INIT_CYCLES);
      refresh_age<=0;seen<=0;write_l<=0;read_phase<=0;
      addr_l<=0;words_l<=0;issue<=0;din_l<=0;dsn_l<=16'hffff;
      rd0<=0;rd1<=0;rd2<=0;rd3<=0;rdidx0<=0;rdidx1<=0;rdidx2<=0;rdidx3<=0;
      ready<=0;done<=0;error<=0;dout<=0;
      cmd(3'b111,0,0);dram_dqm<=2'b11;tx_oe<=0;tx_data<=0;
    end else begin
      cmd(3'b111,dram_ba,0);dram_dqm<=read_phase?2'b00:2'b11;
      tx_oe<=0;done<=0;error<=0;
      if(!req)seen<=0;
      if(ready && !(&refresh_age))refresh_age<=refresh_age+1;
      rd0<=0;rd1<=rd0;rdidx1<=rdidx0;rd2<=rd1;rdidx2<=rdidx1;rd3<=rd2;rdidx3<=rdidx2;
      if(rd3)begin if(rdidx3[3])pair_hi[16*rdidx3[2:0]+:16]<=dq_stage;else dout[16*rdidx3[2:0]+:16]<=dq_stage;end
      case(state)
       POWER:if(delay_count==0)state<=INIT_PRE;else delay_count<=delay_count-1;
       INIT_PRE:begin cmd(3'b010,0,13'h400);wait_after(INIT_REF1,TRP);end
       INIT_REF1:begin cmd(3'b001,0,0);wait_after(INIT_REF2,TRFC);end
       INIT_REF2:begin cmd(3'b001,0,0);wait_after(INIT_MRS,TRFC);end
       INIT_MRS:begin cmd(3'b000,0,13'h220);wait_after(INIT_EMRS,TMRD);end // BL1 CL2
       INIT_EMRS:begin cmd(3'b000,2,0);wait_after(INIT_DONE,TMRD);end
       INIT_DONE:begin ready<=1;refresh_age<=0;state<=IDLE;end
       WAIT_DELAY:if(delay_count<=1)state<=after_wait;else delay_count<=delay_count-1;
       IDLE:begin
        if(refresh_age>=REFRESH_PERIOD)state<=REFRESH;
        else if(req&&!seen)begin
          seen<=1;
          if(!acceptable)begin done<=1;error<=1;end
          else begin
            addr_l<=byte_addr[25:0];words_l<=words_req;
            din_l<=din;dsn_l<=dsn;write_l<=wr;read_phase<=!wr;
            issue<=0;dout<=0;state<=ACT;
          end
        end
       end
       ACT:begin cmd(3'b011,addr_l[25:24],addr_l[23:11]);wait_after(TRANSFER,TRCD);end
       TRANSFER:begin
         // Explicit later PRE; no per-word auto-precharge or burst-stop command.
         cmd(write_l?3'b100:3'b101,addr_l[25:24],{3'b000,beat_col[9:0]});
         if(write_l)begin tx_oe<=1;tx_data<=din_l[16*issue[2:0]+:16];dram_dqm<=dsn_l[2*issue[2:0]+:2];end
         else begin rd0<=1;rdidx0<=issue[3:0];end
         issue<=issue+1;
         if(issue+1==words_l)begin
           if(write_l)wait_after(PRE,TWR);else state<=DRAIN;
         end
       end
       DRAIN:if(rd1&&({1'b0,rdidx1}+5'd1==words_l))state<=PRE;
       PRE:begin
         cmd(3'b010,addr_l[25:24],0);read_phase<=0;dram_dqm<=2'b11;
         wait_after(COMPLETE,TRP);
       end
       COMPLETE:begin done<=1;state<=IDLE;end
       REFRESH:begin cmd(3'b001,0,0);refresh_age<=0;wait_after(IDLE,TRFC);end
       default:state<=POWER;
      endcase
    end
 end
endmodule

