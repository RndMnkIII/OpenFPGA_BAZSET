// Bonk/GTMR OKI region address mapping from MAME 0.226 init_gtmr.
`timescale 1ns/1ps
module kaneko_bonk_oki_map #(parameter bit BLOODWAR_MAP=1'b0)(
 input wire [17:0] chip0_addr,input wire [17:0] chip1_addr,
 input wire [3:0] bank0,input wire [3:0] bank1,
 output wire [23:0] region0_addr,output wire [23:0] region1_addr
);
 // GTMR common_oki_bank_install(0,0x30000,0x10000):
 // bank_offs=3, so entries 0,1,2 alias sample+0x30000; entry 3 also
 // starts at sample+0x30000, then 4=>0x40000 ... 15=>0xf0000.
 generate if (BLOODWAR_MAP) begin : g_bw
  // GTMR-style bank0 entries 0..3 alias page 3. All other entries map
  // their own page. No arithmetic because region base is 64 KiB aligned.
  wire [3:0] page0=(bank0<4'd3)?4'd3:bank0;
  assign region0_addr=(chip0_addr<18'h30000)?{6'd0,chip0_addr}:
                        {4'd0,page0,chip0_addr[15:0]};
  // Blood Warrior MAME 0.289: oki_bank1_w<0x3>; exactly 1 MiB.
  assign region1_addr={4'd0,bank1[1:0],chip1_addr};
 end else begin : g_bonk
 wire [3:0] b0_page=(bank0<4'd3)?4'd0:(bank0-4'd3);
 assign region0_addr=(chip0_addr<18'h30000)?{6'd0,chip0_addr}:
                     24'h30000+({20'd0,b0_page}<<16)+{8'd0,chip0_addr[15:0]};
 // GTMR common_oki_bank_install(1,0,0x40000): 3 MiB = 12 valid
 // 256 KiB pages. The game writes a 4-bit value; clamp unused values to
 // the final physical page rather than address outside the loaded region.
 wire [3:0] b1=(bank1>4'd11)?4'd11:bank1;
 assign region1_addr=({20'd0,b1}<<18)+{6'd0,chip1_addr};
 end endgenerate
endmodule
