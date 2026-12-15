`timescale 1ns/1ps
`default_nettype none
// Gals Panic II original MAME0.289 dual-68000 program ROM mapping.
// Each CPU reads its own bank in ONE unchanged merged index0 MRA stream.
// main: 0x000000..0x0fffff; sub: 0x100000..0x13ffff.
// Same-clock bus arbitration ONLY; separate CDC bridge still needed to
// connect 54MHz GP2 CPU read requests to MiSTer SDRAM 96MHz port.
module kaneko_gp2_dual_program_rom_arbiter(
 input wire clk,input wire reset,input wire gp2_active,input wire rom_loaded,
 input wire main_req,input wire [23:1] main_word_addr,
 input wire sub_req,input wire [23:1] sub_word_addr,
 output wire main_invalid,output wire sub_invalid,
 output wire main_ack,output wire sub_ack,
 output wire [63:0] main_raw_burst,output wire [63:0] sub_raw_burst,
 output wire [1:0] main_word_lane,output wire [1:0] sub_word_lane,
 output wire sdram_req,output wire [26:0] sdram_byte_addr_aligned,
 input wire sdram_ack,input wire [63:0] sdram_raw_burst,
 output wire busy,output wire response_waiting,output wire selected_sub_o
);
 wire main_valid_addr=(main_word_addr[23:20]==0);
 wire sub_valid_addr=(sub_word_addr[23:18]==0);
 assign main_invalid=gp2_active&&rom_loaded&&main_req&&!main_valid_addr;
 assign sub_invalid=gp2_active&&rom_loaded&&sub_req&&!sub_valid_addr;
 wire m_ok=gp2_active&&rom_loaded&&main_req&&main_valid_addr;
 wire s_ok=gp2_active&&rom_loaded&&sub_req&&sub_valid_addr;
 wire [26:0] m_abs={7'd0,main_word_addr[19:1],1'b0};
 wire [26:0] s_abs=27'h0100000+{9'd0,sub_word_addr[17:1],1'b0};
 reg pending=0,answered=0,owner_sub=0,last_owner_sub=1;
 reg [26:0] accepted_byte=0;
 reg [63:0] saved_data=0;
 reg [1:0] saved_lane=0;
 wire choose_sub=(!m_ok&&s_ok)||(m_ok&&s_ok&&!last_owner_sub);
 // The CPU must still be reading the EXACT accepted word address.
 // A dropped/replaced 68000 AS transaction may not receive an old
 // SDRAM completion (especially during resets and ROM switches).
 wire owner_cycle_valid=owner_sub ? (s_ok&&s_abs==accepted_byte)
                                  : (m_ok&&m_abs==accepted_byte);
 assign sdram_req=pending&&!answered;
 assign sdram_byte_addr_aligned={accepted_byte[26:3],3'b000};
 assign main_ack=pending&&answered&&!owner_sub&&owner_cycle_valid;
 assign sub_ack=pending&&answered&&owner_sub&&owner_cycle_valid;
 assign main_raw_burst=main_ack?saved_data:64'd0;
 assign sub_raw_burst=sub_ack?saved_data:64'd0;
 assign main_word_lane=main_ack?saved_lane:2'b0;
 assign sub_word_lane=sub_ack?saved_lane:2'b0;
 assign busy=pending;
 assign response_waiting=pending&&answered&&owner_cycle_valid;
 assign selected_sub_o=owner_sub;
 always_ff @(posedge clk)begin
  if(reset||!gp2_active||!rom_loaded)begin
   pending<=0;answered<=0;owner_sub<=0;
   last_owner_sub<=1;
   accepted_byte<=0;saved_data<=0;saved_lane<=0;
  end else if(!pending)begin
   if(m_ok||s_ok)begin
    owner_sub<=choose_sub;
    accepted_byte<=choose_sub?s_abs:m_abs;
    saved_lane<=choose_sub?s_abs[2:1]:m_abs[2:1];
    pending<=1;answered<=0;
   end
  end else if(!answered)begin
   if(sdram_ack)begin
    // Drain a late SDRAM response, but never report it to an aborted
    // or address-mutated CPU transaction. Outstanding memory fetch
    // is drained rather than allowing a new request to steal its ACK.
    if(owner_cycle_valid)begin
      saved_data<=sdram_raw_burst;
      answered<=1;
    end else begin
      last_owner_sub<=owner_sub;
      pending<=0;answered<=0;
    end
   end
  end else begin
   // Only retain a response while the exact requesting CPU ROM
   // cycle is held. CPU deassertion or address change cancels it.
   if(!owner_cycle_valid)begin
    last_owner_sub<=owner_sub;
    pending<=0;answered<=0;
   end
  end
 end
endmodule
`default_nettype wire
