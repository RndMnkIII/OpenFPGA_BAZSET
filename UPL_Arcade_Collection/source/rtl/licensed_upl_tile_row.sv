// SPDX-License-Identifier: BSD-3-Clause
// Fetch 8 consecutive screen-order pixels from one tile half-row with one
// 32-bit graphics read, suitable for a scanline renderer. For nonaligned
// scrolling, skip indicates how many leading pixels precede the requested X.
module licensed_upl_tile_row(
 input wire clk,reset,req,
 output wire ready,
 input wire [1:0] profile,
 input wire foreground,
 input wire [10:0] pixel_x,
 input wire [8:0] pixel_y,
 input wire [15:0] scroll_x,scroll_y,
 output wire vram_req,
 input wire vram_ready,
 output wire [12:0] vram_address,
 input wire vram_valid,
 input wire [15:0] vram_data,
 output wire rom_req,
 input wire rom_ready,
 output wire [18:0] rom_address,
 input wire rom_valid,
 input wire [31:0] rom_data,
 output wire row_valid,
 input wire row_ready,
 output reg [63:0] row_pixels,
 output reg [2:0] skip
);
 localparam IDLE=0,VREQ=1,VWAIT=2,RREQ=3,RWAIT=4,RESULT=5;
 reg [2:0] state;
 reg [1:0] prof;
 reg fg;
 reg [10:0] px;
 reg [8:0] py;
 reg [15:0] sx,sy,descriptor;
 reg [31:0] bits;
 wire [11:0] tile_number;
 wire [3:0] palette,tx,ty,unused_pen;
 wire flipx=(fg||prof==0)&&descriptor[12];
 wire [2:0] source_skip=pixel_x[2:0]+(foreground?3'b0:scroll_x[2:0]);
 licensed_upl_tile locate(prof,fg,px,py,sx,sy,descriptor[7:0],descriptor[15:8],vram_address,tile_number,palette,tx,ty);
 licensed_upl_gfx_addr gfx(fg,prof>=2,tile_number,{tx[3],3'b0},ty,8'b0,rom_address,unused_pen);
 assign ready=state==IDLE;
 assign vram_req=state==VREQ;
 assign rom_req=state==RREQ;
 assign row_valid=state==RESULT;
 integer i,ri;
 reg [3:0] pen;
 always @*begin
  for(i=0;i<8;i=i+1)begin
   ri=flipx?7-i:i;
   if(ri%2==0)pen=bits[(ri/2)*8+4+:4];else pen=bits[(ri/2)*8+:4];
   row_pixels[i*8+:8]={palette,pen};
  end
 end
 always @(posedge clk)begin
  if(reset)begin state<=IDLE;prof<=0;fg<=0;px<=0;py<=0;sx<=0;sy<=0;descriptor<=0;bits<=0;skip<=0;end
  else case(state)
   IDLE:if(req)begin prof<=profile;fg<=foreground;px<=pixel_x;py<=pixel_y;sx<=scroll_x;sy<=scroll_y;skip<=source_skip;state<=VREQ;end
   VREQ:if(vram_ready)state<=VWAIT;
   VWAIT:if(vram_valid)begin descriptor<=vram_data;state<=RREQ;end
   RREQ:if(rom_ready)state<=RWAIT;
   RWAIT:if(rom_valid)begin bits<=rom_data;state<=RESULT;end
   RESULT:if(row_ready)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule

