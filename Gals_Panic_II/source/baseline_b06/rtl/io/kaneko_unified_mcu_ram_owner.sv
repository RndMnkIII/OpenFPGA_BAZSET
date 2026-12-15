// U60 Unified MCU RAM owner: one physical 64KiB dual port Kaneko RAM.
// BloodWar/Bonk/GTMR family or CALC3 may own it, never simultaneously.
// A game ID transition triggers a full 32768-word M10K scrub before
// permitting CPU or MCU writes. This is necessary because games can switch
// without reprogramming the MiSTer FPGA / shared RBF.
// No RAM snapshot survives a change of hardware board class/game identity.
`timescale 1ns/1ps
`default_nettype none
module kaneko_unified_mcu_ram_owner(
 input wire clk,input wire reset,input wire rom_loaded,
 input wire [7:0] game_id,
 input wire family_active,calc3_active,
 input wire f_cpu_en,f_cpu_we,input wire [1:0] f_cpu_be,
 input wire [14:0] f_cpu_addr,input wire [15:0] f_cpu_din,
 output wire [15:0] f_cpu_dout,
 input wire f_mcu_en,f_mcu_we,input wire [15:0] f_mcu_addr,
 input wire [7:0] f_mcu_din,output wire [7:0] f_mcu_dout,
 input wire c_cpu_en,c_cpu_we,input wire [1:0] c_cpu_be,
 input wire [14:0] c_cpu_addr,input wire [15:0] c_cpu_din,
 output wire [15:0] c_cpu_dout,
 input wire c_mcu_en,c_mcu_we,input wire [15:0] c_mcu_addr,
 input wire [7:0] c_mcu_din,output wire [7:0] c_mcu_dout,
 output wire ready,output wire scrubbing
);
 localparam [1:0] WAIT_GAME=0,CLEAR_MEM=1,RUN=2;
 logic [1:0] state=WAIT_GAME;
 logic [14:0] clear_addr=0;
 logic [7:0] active_id=8'hff;
 wire active=family_active ^ calc3_active;
 assign ready=!reset&&rom_loaded&&active&&state==RUN&&active_id==game_id;
 assign scrubbing=state==CLEAR_MEM;
 always_ff @(posedge clk)begin
  if(reset||!rom_loaded||!active)begin
   state<=WAIT_GAME;clear_addr<=0;active_id<=8'hff;
  end else if(state==WAIT_GAME||active_id!=game_id)begin
   state<=CLEAR_MEM;active_id<=game_id;clear_addr<=0;
  end else if(state==CLEAR_MEM)begin
   if(clear_addr==15'h7fff)state<=RUN;
   else clear_addr<=clear_addr+15'd1;
  end
 end
 wire cpu_en=scrubbing|| (ready && (family_active ? f_cpu_en:c_cpu_en));
 wire cpu_we=scrubbing|| (ready && (family_active ? f_cpu_we:c_cpu_we));
 wire [1:0] cpu_be=scrubbing ? 2'b11 : (family_active ? f_cpu_be:c_cpu_be);
 wire [14:0] cpu_addr=scrubbing ? clear_addr : (family_active ? f_cpu_addr:c_cpu_addr);
 wire [15:0] cpu_din=scrubbing ? 16'h0000 : (family_active ? f_cpu_din:c_cpu_din);
 wire mcu_en=ready&&(family_active ? f_mcu_en:c_mcu_en);
 wire mcu_we=ready&&(family_active ? f_mcu_we:c_mcu_we);
 wire [15:0] mcu_addr=family_active ? f_mcu_addr:c_mcu_addr;
 wire [7:0] mcu_din=family_active ? f_mcu_din:c_mcu_din;
 wire [15:0] cpu_q;
 wire [7:0] mcu_q;
 kaneko_mcuram u_one_physical_family_or_calc3_mcu_ram(
  .clk(clk),.cpu_en(cpu_en),.cpu_we(cpu_we),.cpu_be(cpu_be),
  .cpu_addr(cpu_addr),.cpu_din(cpu_din),.cpu_dout(cpu_q),
  .mcu_en(mcu_en),.mcu_we(mcu_we),.mcu_addr(mcu_addr),
  .mcu_din(mcu_din),.mcu_dout(mcu_q));
 assign f_cpu_dout=family_active ? cpu_q : 16'hffff;
 assign c_cpu_dout=calc3_active ? cpu_q : 16'hffff;
 assign f_mcu_dout=family_active ? mcu_q : 8'hff;
 assign c_mcu_dout=calc3_active ? mcu_q : 8'hff;
endmodule
`default_nettype wire
