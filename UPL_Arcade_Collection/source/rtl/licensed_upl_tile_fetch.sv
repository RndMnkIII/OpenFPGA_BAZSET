// SPDX-License-Identifier: BSD-3-Clause
// One generic background/foreground tile sample pipeline.
// Descriptor and ROM returns must follow request acceptance by at least one clock.
// No VRAM cache: consecutive calls always observe CPU-visible descriptor changes.
module licensed_upl_tile_fetch(
 input wire clk,reset,sample_valid,
 output wire sample_ready,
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
 input wire [7:0] rom_data,
 output wire result_valid,
 input wire result_ready,
 output wire [7:0] result_color
);
 localparam IDLE=0,VREQ=1,VWAIT=2,RREQ=3,RWAIT=4,RESULT=5;
 reg [2:0] state;
 reg [1:0] prof;
 reg fg;
 reg [10:0] px;
 reg [8:0] py;
 reg [15:0] sx,sy,descriptor;
 reg [7:0] graphic_byte;
 wire [11:0] tile_number;
 wire [3:0] palette,tex_x,tex_y,pen;
 licensed_upl_tile locate(prof,fg,px,py,sx,sy,descriptor[7:0],descriptor[15:8],vram_address,tile_number,palette,tex_x,tex_y);
 licensed_upl_gfx_addr gfx(fg,prof>=2,tile_number,tex_x,tex_y,graphic_byte,rom_address,pen);
 assign sample_ready=state==IDLE;
 assign vram_req=state==VREQ;
 assign rom_req=state==RREQ;
 assign result_valid=state==RESULT;
 assign result_color={palette,pen};
 always @(posedge clk)begin
  if(reset)begin state<=IDLE;prof<=0;fg<=0;px<=0;py<=0;sx<=0;sy<=0;descriptor<=0;graphic_byte<=0;end
  else case(state)
   IDLE:if(sample_valid)begin prof<=profile;fg<=foreground;px<=pixel_x;py<=pixel_y;sx<=scroll_x;sy<=scroll_y;state<=VREQ;end
   VREQ:if(vram_ready)state<=VWAIT;
   VWAIT:if(vram_valid)begin descriptor<=vram_data;state<=RREQ;end
   RREQ:if(rom_ready)state<=RWAIT;
   RWAIT:if(rom_valid)begin graphic_byte<=rom_data;state<=RESULT;end
   RESULT:if(result_ready)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule

// Palette formats are selected by the four framebuffer board profiles.
module licensed_upl_palette(
 input wire [1:0] profile,
 input wire [15:0] palette_word,
 output wire [7:0] red,green,blue
);
 wire [4:0] r5={palette_word[15:12],palette_word[3]};
 wire [4:0] g5={palette_word[11:8],palette_word[2]};
 wire [4:0] b5={palette_word[7:4],palette_word[1]};
 assign red=profile>=2?{r5,r5[4:2]}:{palette_word[15:12],palette_word[15:12]};
 assign green=profile>=2?{g5,g5[4:2]}:{palette_word[11:8],palette_word[11:8]};
 assign blue=profile>=2?{b5,b5[4:2]}:{palette_word[7:4],palette_word[7:4]};
endmodule

