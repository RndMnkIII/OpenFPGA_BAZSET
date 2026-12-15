// SPDX-License-Identifier: GPL-3.0-only
// Parallel two-layer BW-002 VIEW2 prefetch into one scanline buffer.
// Each layer uses a separate VIEW2 VRAM read port and a separate 8-bit
// tile-ROM response channel. The CPU still writes ONE shared 8192-word RAM.
// A line renders 256 pixels x two layers in parallel; typical 6clocks/pixel
// => 1536 clocks of fetch, under proposed 3072clk/raster line. This is only
// a bounded ideal-memory simulation timing proof. CPU/SDRAM/video arbitration,
// cache miss stalls and Quartus memory resource fit remain UNVERIFIED.
// line_buffer outputs are palette-index/PEN/priority/opaque; original
// pixel RGB palette mixer/VU-002 sprite priority layer remain OPEN.
module berlinwall_view2_dual_line_prefetch (
 input wire clk_sys,reset,
 input wire start,
 input wire [8:0] line_y,
 input wire [15:0] scrollx0,scrolly0,scrollx1,scrolly1,
 input wire line_en0,line_en1,
 output reg running,
 output reg line_ready,
 output reg [15:0] elapsed_sys_cycles,
 output wire [12:0] ram_addr0,ram_addr1,
 input wire [15:0] ram_data0,ram_data1,
 output wire rom_req0,rom_req1,
 output wire [24:0] rom0_addr0,rom0_addr1,
 input wire [7:0] rom_byte0,rom_byte1,
 input wire [7:0] display_x,
 output wire [18:0] display_l0,
 output wire [18:0] display_l1
);
 reg [8:0] req_x0=0,req_x1=0,got_x0=0,got_x1=0;
 reg [8:0] y_q=0;
 reg [15:0] sx0_q,sy0_q,sx1_q,sy1_q;
 reg en0_q,en1_q;
 wire[8:0] sample_x0,sample_y0,sample_x1,sample_y1;
 wire active0,active1,accepted0,accepted1,pvalid0,pvalid1;
 wire [3:0] pen0,pen1;
 wire [10:0] pal0,pal1;
 wire [2:0] prio0,prio1;
 wire opaque0,opaque1;
 wire pix_layer0,pix_layer1;
 wire launch0=running && req_x0<9'd256 && !active0;
 wire launch1=running && req_x1<9'd256 && !active1;
 reg[18:0] linebuf0[0:255],linebuf1[0:255];
 assign display_l0=linebuf0[display_x];
 assign display_l1=linebuf1[display_x];
 berlinwall_view2_vram_pixel_fetch u_l0 (
    .clk_sys(clk_sys),.reset(reset),.request(launch0),.layer(1'b0),
    .screen_x(req_x0),.screen_y(y_q),.scroll_x(sx0_q),
    .scroll_y(sy0_q),.linescroll_en(en0_q),.busy(active0),
    .request_accepted(accepted0),.video_word_addr(ram_addr0),
    .video_word_data(ram_data0),.tile_rom_req(rom_req0),
    .tile_rom0_addr(rom0_addr0),.tile_rom_data(rom_byte0),
    .pixel_valid(pvalid0),.pixel_x(sample_x0),.pixel_y(sample_y0),
    .pixel_layer(pix_layer0),.pixel_pen(pen0),.pixel_palette(pal0),
    .pixel_priority(prio0),.pixel_opaque(opaque0));
 berlinwall_view2_vram_pixel_fetch u_l1 (
    .clk_sys(clk_sys),.reset(reset),.request(launch1),.layer(1'b1),
    .screen_x(req_x1),.screen_y(y_q),.scroll_x(sx1_q),
    .scroll_y(sy1_q),.linescroll_en(en1_q),.busy(active1),
    .request_accepted(accepted1),.video_word_addr(ram_addr1),
    .video_word_data(ram_data1),.tile_rom_req(rom_req1),
    .tile_rom0_addr(rom0_addr1),.tile_rom_data(rom_byte1),
    .pixel_valid(pvalid1),.pixel_x(sample_x1),.pixel_y(sample_y1),
    .pixel_layer(pix_layer1),.pixel_pen(pen1),.pixel_palette(pal1),
    .pixel_priority(prio1),.pixel_opaque(opaque1));
 always @(posedge clk_sys) begin
  if(reset)begin
   running<=0;line_ready<=0;elapsed_sys_cycles<=0;
   req_x0<=0;req_x1<=0;got_x0<=0;got_x1<=0;
   y_q<=0;sx0_q<=0;sy0_q<=0;sx1_q<=0;sy1_q<=0;
   en0_q<=0;en1_q<=0;
  end else if(start && !running)begin
   running<=1;line_ready<=0;elapsed_sys_cycles<=0;
   req_x0<=0;req_x1<=0;got_x0<=0;got_x1<=0;
   y_q<=line_y;
   sx0_q<=scrollx0;sy0_q<=scrolly0;
   sx1_q<=scrollx1;sy1_q<=scrolly1;
   en0_q<=line_en0;en1_q<=line_en1;
  end else if(running)begin
   elapsed_sys_cycles<=elapsed_sys_cycles+1'b1;
   if(accepted0)req_x0<=req_x0+1'b1;
   if(accepted1)req_x1<=req_x1+1'b1;
   if(pvalid0 && got_x0<9'd256)begin
     linebuf0[got_x0[7:0]]<={opaque0,prio0,pal0,pen0};
     got_x0<=got_x0+1'b1;
   end
   if(pvalid1 && got_x1<9'd256)begin
     linebuf1[got_x1[7:0]]<={opaque1,prio1,pal1,pen1};
     got_x1<=got_x1+1'b1;
   end
   if(got_x0==9'd256 && got_x1==9'd256)begin
     running<=0;line_ready<=1;
   end
  end
 end
endmodule
