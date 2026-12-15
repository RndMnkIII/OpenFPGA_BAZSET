// SPDX-License-Identifier: GPL-3.0-only
// GP2 R67 source-only REARM on real new picture request
// GP2 R10 source-only original CPU A6 task binder and *later* C000 sampler.
// MAME 0.289: main girl request precedes sub MCU image lookup; A6 is useful
// only once the original SUB CPU writes BG15. The native task can finish long
// after the initial 7 physical word reads, and SUB A6 can then change.
// Absolutely no fabricated SUB RAM ACK, MCU write or protection reply.
// Triggers are true original SUB BG15 DTACK-served writes, not MAIN NMI1.
// Read status again at real VBlank until its C000 bits appear. Polls do not
// require the SUB CPU to retain its prior A6 register after task binding.
module gp2_pisces_native_A6_BG15_rearm_poll_r10(
 input wire clk,reset,active,pending_girl,new_picture_request,
 input wire begin_probe, vblank_tick,
 input wire special_profile,input wire [23:0] expected_param,
 input wire alias_request,
 input wire[23:0]alias_task,
 output reg alias_response_valid=0,alias_response_matches=0,
 output reg[23:0]alias_response_task=0,
 input wire matched_write,
 input wire[23:0]matched_task,
 input wire queue_idle,
 output wire reader_idle,
 input wire[23:0] sub_cpu_a6,
 output wire sub_ram_rd_req,
 output wire[23:0] sub_ram_rd_byte_addr,
 input wire sub_ram_rd_ack,
 input wire[15:0]sub_ram_rd_word,
 output reg done,valid_task_param,task_complete,rejected,
 output reg[23:0]bound_task,bound_param,decoded_dest,
 output reg[15:0]width_minus_one,height_minus_one,
 output reg[15:0]verified_read_count,status_poll_count
);
localparam[3:0] IDLE=0,RD=1,ACK_DROP=2,EVAL=3,POLL_RD=4,POLL_DROP=5,
 ALIAS_RD=6,ALIAS_DROP=7,ALIAS_EVAL=8,ALIAS_RESULT=9;
reg[3:0]state=IDLE;
reg[23:0]latest_task=0,poll_task=0,alias_held=0;
reg[15:0]alias_words[0:5];
reg poll_stale=0;
wire alias_live=active&&pending_girl&&valid_task_param&&alias_request&&alias_task==alias_held;
assign reader_idle=(state==IDLE)&&!alias_request&&!sub_ram_rd_ack;
reg[2:0]which=0;
reg[15:0]words[0:6];
reg[15:0]poll_word=0;
reg prior_begin=0,prior_vblank=0;
reg[7:0]retry_wait=0;
wire new_begin=begin_probe&&!prior_begin;
wire new_vblank=vblank_tick&&!prior_vblank;
wire a6_valid=sub_cpu_a6>=24'h100000&&sub_cpu_a6<=24'h13fff0&&
              !sub_cpu_a6[0];
wire still_binding=active&&pending_girl&&sub_cpu_a6==bound_task;
wire still_polling=active&&pending_girl&&valid_task_param;
assign sub_ram_rd_req=(state==RD&&still_binding)||
                      (state==POLL_RD&&still_polling)|| (state==ALIAS_RD&&alias_live);
assign sub_ram_rd_byte_addr=(state==POLL_RD)?poll_task:
  (state==ALIAS_RD)?((which==0)?alias_held+24'd8:
  (which==1)?alias_held+24'd10:
  (which==2)?bound_param+24'd4:
  (which==3)?bound_param+24'd6:
  (which==4)?bound_param+24'd8:bound_param+24'd10):
  (which==0)?bound_task+24'd8:
  (which==1)?bound_task+24'd10:
  (which==2)?bound_param+24'd4:
  (which==3)?bound_param+24'd6:
  (which==4)?bound_param+24'd8:
  (which==5)?bound_param+24'd10:bound_task;
wire[31:0]param_read={words[0],words[1]};
wire[31:0]dest_read={words[2],words[3]};
wire param_valid=(param_read[31:24]==8'd0)&&
  param_read[23:0]>=24'h100000&&param_read[23:0]<=24'h13fff0&&
  !param_read[0];
wire valid_geometry=param_valid&&(param_read[23:0]==bound_param)&&
  (!special_profile||param_read[23:0]==expected_param)&&
  dest_read>=32'h00400000&&dest_read<32'h00500000&&
  !dest_read[0]&&words[4]==16'h00ff&&words[5]==16'h00ff;
always @(posedge clk)begin
 prior_begin<=begin_probe;
 prior_vblank<=vblank_tick;
 done<=0;
 if(reset||!active||!pending_girl||new_picture_request)begin
  state<=IDLE;which<=0;prior_begin<=0;prior_vblank<=0;
  valid_task_param<=0;task_complete<=0;rejected<=0;
  bound_task<=0;bound_param<=0;decoded_dest<=0;
  width_minus_one<=0;height_minus_one<=0;
  verified_read_count<=0;status_poll_count<=0;
  retry_wait<=0;latest_task<=0;poll_task<=0;poll_stale<=0;
  alias_held<=0;alias_response_valid<=0;alias_response_matches<=0;alias_response_task<=0;
 end else if((state==RD||state==ACK_DROP)&&!still_binding)begin
  // CPU changed its live A6 while descriptor was being sampled:
  // cancel physical reader, never publish a potentially mixed task.
  state<=IDLE;which<=0;valid_task_param<=0;task_complete<=0;
  rejected<=1;retry_wait<=8'd32;
 end else if((state==POLL_RD||state==POLL_DROP)&&!still_polling)begin
  state<=IDLE;
 end else begin
  if(retry_wait!=0)retry_wait<=retry_wait-1'b1;
  case(state)
   IDLE:begin
    if(valid_task_param)begin
     if(alias_request&&!sub_ram_rd_ack)begin
      alias_held<=alias_task;which<=0;
      if(alias_task>=24'h100000&&alias_task<=24'h13fff0&&!alias_task[0])state<=ALIAS_RD;
      else begin alias_response_task<=alias_task;alias_response_matches<=0;alias_response_valid<=1;state<=ALIAS_RESULT;end
     end else if(!task_complete&&new_vblank&&queue_idle&&latest_task!=0&&!matched_write&&!sub_ram_rd_ack)begin
      poll_task<=latest_task;poll_stale<=0;state<=POLL_RD;
     end
    end else if(new_begin&&retry_wait==0)begin
     rejected<=0;status_poll_count<=0;
     verified_read_count<=0;task_complete<=0;
     bound_param<=0;decoded_dest<=0;
     if(a6_valid)begin
      bound_task<=sub_cpu_a6;which<=0;state<=RD;
     end else begin rejected<=1;retry_wait<=8'd32;end
    end
   end
   RD:if(sub_ram_rd_ack)begin
    words[which]<=sub_ram_rd_word;
    if(verified_read_count!=16'hffff)
     verified_read_count<=verified_read_count+1'b1;
    state<=ACK_DROP;
   end
   ACK_DROP:if(!sub_ram_rd_ack)begin
    if(which==3'd1)begin
     if(!param_valid)begin
      rejected<=1;valid_task_param<=0;task_complete<=0;
      done<=1;which<=0;state<=IDLE;retry_wait<=8'd32;
     end else begin
      bound_param<=param_read[23:0];which<=3'd2;state<=RD;
     end
    end else if(which==3'd6)state<=EVAL;
    else begin which<=which+1'b1;state<=RD;end
   end
   EVAL:begin
    decoded_dest<=dest_read[23:0];
    height_minus_one<=words[4];width_minus_one<=words[5];
    valid_task_param<=valid_geometry;
    latest_task<=valid_geometry?bound_task:24'd0;
    task_complete<=0; // Completion must be sampled after the last accepted matching write.
    rejected<=!valid_geometry;done<=1;state<=IDLE;
    if(!valid_geometry)retry_wait<=8'd32;
   end
   POLL_RD:if(sub_ram_rd_ack)begin
    poll_word<=sub_ram_rd_word;
    if(status_poll_count!=16'hffff)
     status_poll_count<=status_poll_count+1'b1;
    state<=POLL_DROP;
   end
   POLL_DROP:if(!sub_ram_rd_ack)begin
    if(!poll_stale&&!matched_write&&poll_task==latest_task&&(poll_word&16'hc000)==16'hc000)task_complete<=1;
    state<=IDLE;
   end
   ALIAS_RD:if(!alias_live)state<=ALIAS_DROP;else if(sub_ram_rd_ack)begin
    alias_words[which]<=sub_ram_rd_word;state<=ALIAS_DROP;
   end
   ALIAS_DROP:if(!sub_ram_rd_ack)begin
    if(!alias_live)state<=IDLE;
    else if(which==1&&{alias_words[0],alias_words[1]}!={8'h00,bound_param})begin
     alias_response_task<=alias_held;alias_response_matches<=0;alias_response_valid<=1;state<=ALIAS_RESULT;
    end else if(which==5)state<=ALIAS_EVAL;
    else begin which<=which+1'b1;state<=ALIAS_RD;end
   end
   ALIAS_EVAL:begin
    alias_response_task<=alias_held;
    alias_response_matches<=alias_live&&{alias_words[0],alias_words[1]}=={8'h00,bound_param}&&
     {alias_words[2],alias_words[3]}=={8'h00,decoded_dest}&&alias_words[4]==16'h00ff&&alias_words[5]==16'h00ff;
    alias_response_valid<=alias_live;state<=alias_live?ALIAS_RESULT:IDLE;
   end
   ALIAS_RESULT:if(!alias_live)begin alias_response_valid<=0;state<=IDLE;end
   default:state<=IDLE;
  endcase
  // MAME updates the pending task on every matching write. A concurrent
  // status read cannot certify a later write or another task's completion.
  if(matched_write&&valid_task_param)begin
   latest_task<=matched_task;task_complete<=0;poll_stale<=1;
  end
 end
end
endmodule
