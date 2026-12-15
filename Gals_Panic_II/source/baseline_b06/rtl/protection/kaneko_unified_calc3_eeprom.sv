// GPL-3.0-only; BAZSET isolated CALC3 EEPROM/NVRAM 64 x 16.
`timescale 1ns/1ps
`default_nettype none
module kaneko_unified_calc3_eeprom(
 input wire clk,input wire rst_por,input wire active,
 input wire hps_we,input wire [5:0] hps_addr,input wire [15:0] hps_din,
 output logic [15:0] hps_q,
 input wire read_en,input wire [5:0] read_addr,
 output logic [15:0] read_q,
 input wire game_write,input wire [5:0] game_addr,input wire [15:0] game_data,
 output logic dirty,input wire dirty_clr
);
 // CALC3 accesses a parallel 93C46 image through its MCU (not Tier1's
 // serial YM2149 pins). HPS index2 owns the persisted 128 bytes.
 // No generated ROM data: default is erased 0xffff until the HPS restores it.
 logic [15:0] nvram[0:63];
 integer i;
 initial begin
   for(i=0;i<64;i=i+1)nvram[i]=16'hffff;
   hps_q=16'hffff;read_q=16'hffff;dirty=0;
 end
 always_ff @(posedge clk) begin
   if(active) begin
     hps_q<=nvram[hps_addr];
     if(read_en)read_q<=nvram[read_addr];
     if(hps_we)nvram[hps_addr]<=hps_din;
     else if(game_write)nvram[game_addr]<=game_data;
   end else begin
     hps_q<=16'hffff;
     read_q<=16'hffff;
   end
   if(rst_por)dirty<=1'b0;
   else if(game_write && active && !hps_we)dirty<=1'b1;
   else if(dirty_clr)dirty<=1'b0;
 end
endmodule
`default_nettype wire
