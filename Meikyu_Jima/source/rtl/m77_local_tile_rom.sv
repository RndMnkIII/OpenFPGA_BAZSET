// SPDX-License-Identifier: GPL-3.0-or-later
// Dedicated immutable tile region (0x50000..0x6ffff in external image).
// Every accepted host-loader word in this range is copied to block RAM.
// The board only runs after the complete upload drains; reads never overlap writes.
module m77_local_tile_rom(
 input wire write_clk,write_valid,input wire [31:0] write_index,write_data,
 input wire read_clk,read_enable,tile_cs,input wire [15:0] tile_addr,
 output wire tile_ok,output reg [31:0] tile_data
);
 (* ramstyle="M10K, no_rw_check" *) reg [31:0] storage[0:32767];
 wire in_region=write_index>=32'h14000&&write_index<32'h1c000;
 wire [14:0] waddr=write_index[14:0]-15'h4000;
 always @(posedge write_clk)
  if(write_valid&&in_region)storage[waddr]<=write_data;
 reg [14:0] tag;
 reg valid=0;
 always @(posedge read_clk)begin
  valid<=read_enable&&tile_cs&&!tile_addr[15];
  if(read_enable&&tile_cs&&!tile_addr[15])begin
   tag<=tile_addr[14:0];
   tile_data<=storage[tile_addr[14:0]];
  end
 end
 assign tile_ok=read_enable&&tile_cs&&!tile_addr[15]&&valid&&tag==tile_addr[14:0];
endmodule
