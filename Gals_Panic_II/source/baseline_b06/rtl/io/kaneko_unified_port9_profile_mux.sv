// SPDX-License-Identifier: GPL-3.0-only
// Shared MiSTer SDRAM port9 for original user-ROM metadata (CALC3) and
// Gals Panic II program ROM. ONLY inputs ALREADY SYNCHRONIZED to clk96.
// CALC3 48MHz and GP2 54MHz CPU-side request logic each require their
// own toggle CDC before reaching this 96MHz physical memory arbiter.
// Exactly one outstanding 64bit beat; stale reply cannot cross game ID.
`timescale 1ns/1ps
`default_nettype none
module kaneko_unified_port9_profile_mux #(parameter int AW=25)(
 input wire clk96,input wire reset,input wire rom_loaded,
 input wire calc3_active,input wire gp2_active,
 input wire calc3_req,input wire [AW:1] calc3_addr,
 output logic calc3_ack,output logic [63:0] calc3_data,
 input wire gp2_req,input wire [AW:1] gp2_addr,
 output logic gp2_ack,output logic [63:0] gp2_data,
 output wire s_req,output wire [AW:1] s_addr,
 input wire s_ack,input wire [63:0] s_data,
 output wire busy,output wire invalid_multiowner
);
 localparam logic[1:0] IDLE=2'd0,ISSUE=2'd1,DRAIN=2'd2;
 logic[1:0] state=IDLE;
 logic selected_gp2=0;
 logic[AW:1] selected_addr='0;
 wire valid_class=calc3_active ^ gp2_active;
 assign invalid_multiowner=calc3_active && gp2_active;
 wire c_valid=rom_loaded&&calc3_active&&!gp2_active&&calc3_req&&
              (calc3_addr[2:1]==2'b0);
 wire g_valid=rom_loaded&&gp2_active&&!calc3_active&&gp2_req&&
              (gp2_addr[2:1]==2'b0);
 wire selected_valid=selected_gp2 ?
         (g_valid && gp2_addr==selected_addr) :
         (c_valid && calc3_addr==selected_addr);
 assign s_req=rom_loaded&&(state==ISSUE);
 assign s_addr=selected_addr;
 assign busy=state!=IDLE;
 always_ff @(posedge clk96) begin
   if(reset||!rom_loaded)begin
     state<=IDLE;selected_gp2<=0;selected_addr<='0;
     calc3_ack<=0;gp2_ack<=0;calc3_data<=0;gp2_data<=0;
   end else begin
     calc3_ack<=0;gp2_ack<=0;
     case(state)
     IDLE:if(valid_class && (c_valid||g_valid))begin
       selected_gp2<=g_valid;
       selected_addr<=g_valid?gp2_addr:calc3_addr;
       state<=ISSUE;
     end
     ISSUE:if(s_ack)begin
       // Drain stale physical SDRAM return, but never ACK a changed
       // board class, cancelled 68000 cycle, or replaced word address.
       if(selected_valid)begin
         if(selected_gp2)begin gp2_ack<=1;gp2_data<=s_data;end
         else begin calc3_ack<=1;calc3_data<=s_data;end
         state<=DRAIN;
       end else state<=IDLE;
     end
     DRAIN:if(!selected_valid)state<=IDLE;
     default:state<=IDLE;
     endcase
   end
 end
endmodule
`default_nettype wire
