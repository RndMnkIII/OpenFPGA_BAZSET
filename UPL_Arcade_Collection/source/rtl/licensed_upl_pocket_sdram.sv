// SPDX-License-Identifier: BSD-3-Clause
// Original 16-bit mobile SDRAM controller, 32-bit aligned host words.
// Fast domain intended for 96 MHz; command/data presented on rising edge
// and external SDRAM clock sampled on the opposite edge. Burst length 2,
// CAS latency 2; open-page banks, all-bank refresh and conservative gaps.
// Physical clock phase / board timing must be validated separately.
module licensed_upl_pocket_sdram #(
 parameter integer INIT_CYCLES=12000, REFRESH_CYCLES=700,
 parameter integer TRCD=3, TRP=3, TRFC=8, TWR=3, TRAS=5
)(
 input wire clk,reset_n,
 input wire cmd_valid,cmd_write,
 input wire [21:0] cmd_addr,
 input wire [31:0] cmd_data,
 output wire cmd_ready,
 output reg resp_valid,
 output reg [31:0] resp_data,
 output wire initialized,
 output reg [12:0] dram_a,
 output reg [1:0] dram_ba,
 inout wire [15:0] dram_dq,
 output reg [1:0] dram_dqm,
 output wire dram_cke,
 output reg dram_ras_n,dram_cas_n,dram_we_n
);
 localparam INIT_WAIT=0,INIT_PRE=1,INIT_REF1=2,INIT_REF2=3,INIT_MODE=4,INIT_EXT=5,
 WAIT_GAP=6,IDLE=7,ROW_PRE=8,ROW_ACT=9,READ_CMD=10,READ_WAIT=11,READ_HI=12,
 WRITE_CMD=13,WRITE_HI=14,WRITE_DONE=15,REF_PRE=16,REF_CMD=17;
 reg [4:0] state,next_state;
 reg [15:0] wait_count,refresh_count;
 reg init_done;
 reg [3:0] row_open;
 reg [12:0] open_row[0:3];
 reg [1:0] bank;
 reg [12:0] row;
 reg [8:0] col;
 reg wr;
 reg [31:0] data;
 reg [15:0] low_word,dq_out;
 reg dq_oe;
 wire [1:0] req_bank=cmd_addr[11:10];
 wire [12:0] req_row={3'b0,cmd_addr[21:12]};
 wire [8:0] req_col=cmd_addr[9:1];
 wire refresh_due=refresh_count>=REFRESH_CYCLES;
 assign initialized=init_done;
 assign dram_cke=reset_n;
 assign cmd_ready=state==IDLE&&!refresh_due;
 assign dram_dq=dq_oe?dq_out:16'hzzzz;
 task gap(input [4:0] dest,input integer count);
  begin state<=WAIT_GAP;next_state<=dest;wait_count<=count-1;end
 endtask
 always @*begin
  dram_ras_n=1;dram_cas_n=1;dram_we_n=1;dram_a=0;dram_ba=bank;dram_dqm=0;dq_oe=0;dq_out=0;
  if(!reset_n)dram_dqm=3;
  else case(state)
   INIT_PRE,REF_PRE:begin dram_ras_n=0;dram_we_n=0;dram_a[10]=1;end
   ROW_PRE:begin dram_ras_n=0;dram_we_n=0;end
   INIT_REF1,INIT_REF2,REF_CMD:begin dram_ras_n=0;dram_cas_n=0;end
   INIT_MODE:begin dram_ras_n=0;dram_cas_n=0;dram_we_n=0;dram_ba=0;dram_a=13'h021;end
   INIT_EXT:begin dram_ras_n=0;dram_cas_n=0;dram_we_n=0;dram_ba=2;dram_a=0;end
   ROW_ACT:begin dram_ras_n=0;dram_a=row;end
   READ_CMD:begin dram_cas_n=0;dram_a={4'b0,col};end
   WRITE_CMD:begin dram_cas_n=0;dram_we_n=0;dram_a={4'b0,col};dq_oe=1;dq_out=data[15:0];end
   WRITE_HI:begin dq_oe=1;dq_out=data[31:16];end
   default:;
  endcase
 end
 always @(posedge clk or negedge reset_n)begin
  if(!reset_n)begin
   state<=INIT_WAIT;next_state<=INIT_WAIT;wait_count<=INIT_CYCLES;refresh_count<=0;init_done<=0;
   row_open<=0;bank<=0;row<=0;col<=0;wr<=0;data<=0;low_word<=0;resp_valid<=0;resp_data<=0;
  end else begin
   resp_valid<=0;
   if(init_done&&refresh_count<16'hffff)refresh_count<=refresh_count+1'b1;
   case(state)
    INIT_WAIT:if(wait_count==0)state<=INIT_PRE;else wait_count<=wait_count-1'b1;
    INIT_PRE:gap(INIT_REF1,TRP);
    INIT_REF1:gap(INIT_REF2,TRFC);
    INIT_REF2:gap(INIT_MODE,TRFC);
    INIT_MODE:gap(INIT_EXT,2);
    INIT_EXT:begin gap(IDLE,2);init_done<=1;refresh_count<=0;end
    WAIT_GAP:if(wait_count==0)state<=next_state;else wait_count<=wait_count-1'b1;
    IDLE:if(refresh_due)begin if(row_open!=0)state<=REF_PRE;else state<=REF_CMD;end
    else if(cmd_valid)begin
     bank<=req_bank;row<=req_row;col<=req_col;wr<=cmd_write;data<=cmd_data;
     if(row_open[req_bank]&&open_row[req_bank]==req_row)state<=cmd_write?WRITE_CMD:READ_CMD;
     else if(row_open[req_bank])state<=ROW_PRE;else state<=ROW_ACT;
    end
    ROW_PRE:begin row_open[bank]<=0;gap(ROW_ACT,TRP);end
    ROW_ACT:begin row_open[bank]<=1;open_row[bank]<=row;gap(wr?WRITE_CMD:READ_CMD,TRCD);end
    READ_CMD:begin state<=READ_WAIT;wait_count<=1;end
    READ_WAIT:if(wait_count==0)begin low_word<=dram_dq;state<=READ_HI;end else wait_count<=wait_count-1'b1;
    READ_HI:begin resp_data<={dram_dq,low_word};resp_valid<=1;gap(IDLE,2);end
    WRITE_CMD:state<=WRITE_HI;
    WRITE_HI:gap(WRITE_DONE,TWR);
    WRITE_DONE:begin resp_valid<=1;resp_data<=0;state<=IDLE;end
    REF_PRE:begin row_open<=0;gap(REF_CMD,TRP);end
    REF_CMD:begin refresh_count<=0;gap(IDLE,TRFC);end
    default:state<=INIT_WAIT;
   endcase
  end
 end
endmodule
