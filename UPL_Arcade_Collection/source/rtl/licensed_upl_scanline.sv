// SPDX-License-Identifier: BSD-3-Clause
// Ping-pong line buffer feeding four layers from a shared 32-bit ROM reader.
// Publish only at a line boundary; a completed row remains immutable until then.
module licensed_upl_scanline(
 input wire clk,reset,start,publish,
 input wire [1:0] profile,
 input wire [8:0] render_y,
 input wire [47:0] scroll_x,scroll_y,
 output reg busy,line_ready,done,
 output wire [2:0] vram_select,
 output wire vram_req,
 input wire vram_ready,
 output wire [12:0] vram_address,
 input wire vram_valid,
 input wire [15:0] vram_data,
 output wire [1:0] rom_region,
 output wire rom_req,
 input wire rom_ready,
 output wire [18:0] rom_address,
 input wire rom_valid,
 input wire [31:0] rom_data,
 input wire [7:0] display_x,
 output wire [7:0] bg0,bg1,bg2,foreground,
 output reg display_valid
);

 // One-entry descriptor lookahead + one in-flight graphics word.
 // The producer fetches the next descriptor while the graphics request
 // is waiting. ROM responses remain strictly in issue order.
 reg [1:0] prof,gen_layer,desc_layer,q_layer,pend_layer;
 reg [8:0] y,gen_x,desc_x,q_x;
 reg [47:0] sx,sy;
 reg [5:0] gen_chunk,desc_chunk,q_chunk,pend_chunk;
 reg gen_done,desc_pending,q_valid,rom_pending;
 reg desc_last,q_last,pend_last;
 reg [2:0] desc_skip,q_skip,pend_skip;
 reg [15:0] q_desc;
 reg [3:0] pend_palette;
 reg pend_flip;
 reg front,back;
 reg [2:0] skips0[0:1],skips1[0:1],skips2[0:1],skips3[0:1];
 reg [63:0] line0[0:65],line1[0:65],line2[0:65],line3[0:65];
 wire [15:0] gsx=gen_layer==3?16'b0:sx[16*gen_layer+:16];
 wire [15:0] gsy=gen_layer==3?16'b0:sy[16*gen_layer+:16];
 wire [2:0] gen_skip=gen_x[2:0]+gsx[2:0];
 wire [8:0] next_x=gen_x+9'd8-{6'b0,gen_skip};
 wire [11:0] unused_tile;
 wire [3:0] unused_pal,unused_x,unused_y;
 licensed_upl_tile locate_gen(prof,gen_layer==3,{2'b0,gen_x},y,gsx,gsy,8'b0,8'b0,vram_address,unused_tile,unused_pal,unused_x,unused_y);
 // The board has independently registered VRAM banks followed by a
 // combinational bank mux. The accepted descriptor owns this mux until
 // its response is captured, including the final chunk of a plane.
 wire [1:0] vram_owner=desc_pending?desc_layer:gen_layer;
 assign vram_select=vram_owner==3?3'd1:3'd2+{1'b0,vram_owner};
 assign vram_req=busy&&!gen_done&&!desc_pending&&!q_valid;

 wire [15:0] qsx=q_layer==3?16'b0:sx[16*q_layer+:16];
 wire [15:0] qsy=q_layer==3?16'b0:sy[16*q_layer+:16];
 wire [12:0] unused_address;
 wire [11:0] tile_number;
 wire [3:0] palette,tx,ty,unused_pen;
 licensed_upl_tile locate_rom(prof,q_layer==3,{2'b0,q_x},y,qsx,qsy,q_desc[7:0],q_desc[15:8],unused_address,tile_number,palette,tx,ty);
 licensed_upl_gfx_addr gfx(q_layer==3,prof>=2,tile_number,{tx[3],3'b0},ty,8'b0,rom_address,unused_pen);
 assign rom_region=q_layer;
 assign rom_req=q_valid&&(!rom_pending||rom_valid);
 wire [6:0] wr_idx=(back?7'd33:7'd0)+{1'b0,pend_chunk};
 reg [63:0] pixels;
 integer i,ri;
 reg [3:0] pen;
 always @*begin
  for(i=0;i<8;i=i+1)begin
   ri=pend_flip?7-i:i;
   if(ri%2==0)pen=rom_data[(ri/2)*8+4+:4];else pen=rom_data[(ri/2)*8+:4];
   pixels[i*8+:8]={pend_palette,pen};
  end
 end
 wire [8:0] pos0={1'b0,display_x}+skips0[front];
 wire [8:0] pos1={1'b0,display_x}+skips1[front];
 wire [8:0] pos2={1'b0,display_x}+skips2[front];
 wire [8:0] pos3={1'b0,display_x}+skips3[front];
 reg [63:0] word0,word1,word2,word3;
 reg [2:0] sub0,sub1,sub2,sub3;
 assign bg0=word0[8*sub0+:8];
 assign bg1=word1[8*sub1+:8];
 assign bg2=word2[8*sub2+:8];
 assign foreground=word3[8*sub3+:8];
 always @(posedge clk)begin
  word0<=line0[(front?33:0)+(pos0>>3)];sub0<=pos0[2:0];
  word1<=line1[(front?33:0)+(pos1>>3)];sub1<=pos1[2:0];
  word2<=line2[(front?33:0)+(pos2>>3)];sub2<=pos2[2:0];
  word3<=line3[(front?33:0)+(pos3>>3)];sub3<=pos3[2:0];
  done<=0;
  if(reset)begin
   prof<=0;y<=0;sx<=0;sy<=0;gen_layer<=0;gen_x<=0;gen_chunk<=0;gen_done<=0;
   desc_pending<=0;q_valid<=0;rom_pending<=0;desc_layer<=0;q_layer<=0;pend_layer<=0;
   desc_x<=0;q_x<=0;desc_chunk<=0;q_chunk<=0;pend_chunk<=0;
   desc_last<=0;q_last<=0;pend_last<=0;desc_skip<=0;q_skip<=0;pend_skip<=0;
   q_desc<=0;pend_palette<=0;pend_flip<=0;front<=0;back<=1;
   busy<=0;line_ready<=0;display_valid<=0;
   skips0[0]<=0;skips0[1]<=0;skips1[0]<=0;skips1[1]<=0;
   skips2[0]<=0;skips2[1]<=0;skips3[0]<=0;skips3[1]<=0;
  end else begin
   if(publish&&line_ready)begin front<=back;line_ready<=0;display_valid<=1;end
   if(start&&!busy&&!line_ready)begin
    back<=!front;prof<=profile;y<=render_y;sx<=scroll_x;sy<=scroll_y;
    gen_layer<=0;gen_x<=0;gen_chunk<=0;gen_done<=0;busy<=1;
   end
   if(vram_req&&vram_ready)begin
    desc_pending<=1;desc_layer<=gen_layer;desc_x<=gen_x;desc_chunk<=gen_chunk;desc_skip<=gen_skip;
    desc_last<=gen_layer==3&&next_x>=256;
    if(next_x>=256)begin
     if(gen_layer==3)gen_done<=1;
     else begin gen_layer<=prof<2?2'd3:gen_layer+1'b1;gen_x<=0;gen_chunk<=0;end
    end else begin gen_x<=next_x;gen_chunk<=gen_chunk+1'b1;end
   end
   if(desc_pending&&vram_valid)begin
    desc_pending<=0;q_valid<=1;q_layer<=desc_layer;q_x<=desc_x;q_chunk<=desc_chunk;
    q_skip<=desc_skip;q_last<=desc_last;q_desc<=vram_data;
   end
   if(rom_pending&&rom_valid)begin
    rom_pending<=0;
    case(pend_layer)
     0:begin line0[wr_idx]<=pixels;if(pend_chunk==0)skips0[back]<=pend_skip;end
     1:begin line1[wr_idx]<=pixels;if(pend_chunk==0)skips1[back]<=pend_skip;end
     2:begin line2[wr_idx]<=pixels;if(pend_chunk==0)skips2[back]<=pend_skip;end
     3:begin line3[wr_idx]<=pixels;if(pend_chunk==0)skips3[back]<=pend_skip;end
    endcase
    if(pend_last)begin busy<=0;line_ready<=1;done<=1;end
   end
   if(rom_req&&rom_ready)begin
    q_valid<=0;rom_pending<=1;pend_layer<=q_layer;pend_chunk<=q_chunk;pend_skip<=q_skip;pend_last<=q_last;
    pend_palette<=palette;pend_flip<=(q_layer==3||prof==0)&&q_desc[12];
   end
  end
 end
endmodule
