// SPDX-License-Identifier: BSD-3-Clause
// Stateful MAME CALC3 transfer stack pointer with per-transfer commit.
// Sticky CALC3 init_done is edge-detected, never reload every cycle.
// Ordinary data pointer advanced ONLY after U44 authenticated DMA success.
// Original MAME mode06 sets B.Rap/Special stack pointer to 0x202000;
// Original MAME also resets Shogun on mode06; actual arcade PCB behavior uncertain.
// No fake protection ready; no reset/powerloss RAM rollback.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_runtime_pointer(
 input wire clk,input wire reset,
 input wire [7:0] game_id,
 input wire init_done_level,input wire [31:0] init_address,
 input wire transfer_begin,input wire transfer_commit,
 input wire transfer_error,input wire [31:0] transfer_next_address,
 input wire mode06_reset,
 output wire transfer_allowed,
 output logic [31:0] current_address,
 output logic ready,output logic active,output logic fault
);
 logic init_done_d;
 wire valid_init=init_address[31:16]==16'h0020;
 wire valid_next=transfer_next_address[31:16]==16'h0020 &&
                  transfer_next_address>=current_address;
 assign transfer_allowed=ready&&!active&&!fault;
 always_ff @(posedge clk)begin
  if(reset)begin
   current_address<=0;ready<=0;active<=0;fault<=0;
   init_done_d<=0;
  end else begin
   init_done_d<=init_done_level;
   if(init_done_level&&!init_done_d)begin
    if(active||!valid_init)begin fault<=1;ready<=0;active<=0;end
    else begin
     current_address<=init_address;ready<=1;active<=0;fault<=0;
    end
   end else if(transfer_error&&active)begin
    active<=0;fault<=1;ready<=0;
   end else if(transfer_commit&&active)begin
    active<=0;
    if(!valid_next)begin fault<=1;ready<=0;end
    else current_address<=transfer_next_address;
   end else if(transfer_begin)begin
    if(transfer_allowed)active<=1;
    else begin fault<=1;ready<=0;active<=0;end
   end else if(mode06_reset)begin
    if(!active&&ready&&!fault&&(game_id==8'h10||game_id==8'h11||game_id==8'h12))
      current_address<=32'h00202000;
    else begin fault<=1;ready<=0;end
   end
  end
 end
endmodule
`default_nettype wire
