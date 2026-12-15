// SPDX-License-Identifier: GPL-3.0-only
// GP2 R14 passive correlation ONLY: MAME process_sub_queue 0x0c lookup
// associates address+2 with the pending decoder param, but only after
// ROM image header classification. No ROM-header interface is yet proven.
// Do not allow this passive candidate trace to assert protection ready,
// alter SUB CPU DTACK, invent an MCU reply, or gate valid task on its own.
module gp2_pisces_sub_nmi2_lookup_param_trace_r14 #(
 parameter integer HISTORY_LOG2=4
)(
 input wire clk,reset,active,
 input wire pending_girl,new_girl_request,
 input wire job_done,
 input wire[7:0]job_command,
 input wire[15:0]job_descriptor_offset,
 input wire job_image_out_of_range,
 input wire real_A6_task_valid,
 input wire[23:0]real_A6_bound_param,
 output wire task_matches_0c_lookup_candidate,
 output wire task_unmatched_with_history,
 output reg[23:0]latest_param_candidate,
 output reg[15:0]total_0c_lookups,
 output reg[15:0]matching_lookup_count,
 output reg[15:0]invalid_or_ignored,
 output reg history_overwritten
);
localparam integer DEPTH=(1<<HISTORY_LOG2);
reg[23:0]params[0:DEPTH-1];
reg[DEPTH-1:0]valid=0;
reg[HISTORY_LOG2-1:0]wr_slot=0;
reg prior_done=0,prior_match=0;
wire valid_0c=(job_descriptor_offset<=16'hfffd &&
               !job_descriptor_offset[0] &&
               job_command==8'h0c && !job_image_out_of_range);
wire new_done=job_done&&!prior_done;
wire capture=active&&pending_girl&&new_done&&valid_0c;
wire[23:0]new_param=24'h100000+
    {8'd0,job_descriptor_offset}+24'd2;
reg found;
integer i;
always @*begin
 found=0;
 for(integer n=0;n<DEPTH;n=n+1)
  if(valid[n]&&params[n]==real_A6_bound_param)found=1;
end
assign task_matches_0c_lookup_candidate=
 active&&pending_girl&&real_A6_task_valid&&found;
assign task_unmatched_with_history=
 active&&pending_girl&&real_A6_task_valid&&(|valid)&&!found;
always @(posedge clk)begin
 prior_done<=(reset||!active)?1'b0:job_done;
 prior_match<=(reset||!active||!pending_girl||new_girl_request)?
               1'b0:task_matches_0c_lookup_candidate;
 if(reset||!active||!pending_girl||new_girl_request)begin
  valid<=0;wr_slot<=0;
  latest_param_candidate<=0;total_0c_lookups<=0;
  matching_lookup_count<=0;invalid_or_ignored<=0;
  history_overwritten<=0;
 end else begin
  if(new_done)begin
   if(capture)begin
    if(valid[wr_slot])history_overwritten<=1;
    params[wr_slot]<=new_param;
    valid[wr_slot]<=1;
    wr_slot<=wr_slot+1'b1;
    latest_param_candidate<=new_param;
    if(total_0c_lookups!=16'hffff)
     total_0c_lookups<=total_0c_lookups+1'b1;
   end else if(invalid_or_ignored!=16'hffff)
    invalid_or_ignored<=invalid_or_ignored+1'b1;
  end
  if(task_matches_0c_lookup_candidate&&!prior_match&&matching_lookup_count!=16'hffff)
   matching_lookup_count<=matching_lookup_count+1'b1;
 end
end
endmodule
