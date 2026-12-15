// SPDX-License-Identifier: GPL-3.0-only
// Original-ROM-verified CALC3 EEPROM save command lifetime and quarantine.
// If CPU withdraws descriptor mid-save, EEPROM FSM cannot roll back: do not
// ACK that old transfer, and hold rearm until previous done/command release.
// Genuine completion emits exactly one ready while previous command remains.
// No EEPROM save except current ORIGINAL ROM mode08/length0 metadata, all three CALC3 profiles.
`timescale 1ns/1ps
`default_nettype none
module kaneko_unified_calc3_mode08_dispatch(
 input wire clk,input wire reset,input wire pause,
 input wire [7:0] game_id,input wire metadata_ok,input wire desc_valid,
 input wire [7:0] table_id,input wire [7:0] scanned_table_id,
 input wire ee_busy,input wire ee_done,
 output wire ee_start,output wire desc_ready
);
 localparam logic[1:0] S_IDLE=2'd0, S_ACTIVE=2'd1,
                       S_ABORT_WAIT=2'd2, S_ACK_HOLD=2'd3;
 logic[1:0] state=S_IDLE;
 // Must match EXACT table index latched when current original-ROM
 // metadata scan started; no previous descriptor may authorize a new save.
 wire authorised=metadata_ok&&
       (game_id==8'h10||game_id==8'h11||game_id==8'h12)&&
       desc_valid&&(table_id==scanned_table_id);
 assign ee_start=state==S_IDLE&&authorised&&!pause&&!ee_busy&&!ee_done;
 assign desc_ready=state==S_ACTIVE&&authorised&&!pause&&ee_done;
 always_ff @(posedge clk)begin
  if(reset) state<=S_IDLE;
  else case(state)
   S_IDLE:if(ee_start)state<=S_ACTIVE;
   S_ACTIVE:begin
     if(!authorised)state<=S_ABORT_WAIT;
     else if(desc_ready)state<=S_ACK_HOLD;
   end
   S_ABORT_WAIT:if(!desc_valid&&!ee_busy&&!ee_done)state<=S_IDLE;
   S_ACK_HOLD:if(!desc_valid&&!ee_busy&&!ee_done)state<=S_IDLE;
   default:state<=S_IDLE;
  endcase
 end
endmodule
`default_nettype wire
