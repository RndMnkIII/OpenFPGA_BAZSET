// SPDX-License-Identifier: GPL-3.0-only
// Native 320 total x 256 total raster, 256x224 visible. APF consumes the
// 49.21875 MHz sys clock (and separately PLL-generated quadrature clock);
// SKIP preserves one native RGB sample per source_valid, no frame RAM.
// No pixel rotation here: video.json supplies the sole clockwise rotation.
module packbang_pocket_video(
 input wire clk_sys,reset,source_valid,source_de,rgb_ready,
 input wire [7:0] source_x,source_y,
 input wire [23:0] source_rgb,
 output reg [23:0] rgb=0,
 output reg de=0,skip=0,hs=0,vs=0,
 output reg locked=0, output reg frame_started=0,
 output reg alignment_fault=0
);
 reg [8:0] h=0;
 // x=64 is unique within each 320-pixel line even though source_x wraps
 // during blanking. Lock at that anchor; independently check every sample.
 always @(posedge clk_sys) begin
  if(reset)begin
   h<=0; rgb<=0;de<=0;skip<=0;hs<=0;vs<=0;
   locked<=0;frame_started<=0;alignment_fault<=0;
  end else begin
   hs<=0;vs<=0;skip<=de;
   if(source_valid)begin
    if(!locked)begin
     de<=0;skip<=0;rgb<=0;
     if(source_x==8'd64)begin locked<=1;h<=9'd65;end
    end else if(source_x!=h[7:0] || source_de!=((h<256)&&(source_y>=16)&&(source_y<240))) begin
     locked<=0;frame_started<=0;alignment_fault<=1;
     de<=0;skip<=0;rgb<=0;
    end else begin
     h<=(h==319)?0:h+1'b1;
     // VS first, then HS 20 native pixels later, followed by next line.
     if(h==280 && source_y==255)begin vs<=1;frame_started<=1;end
     if(h==300 && frame_started)hs<=1;
     de<=source_de&&frame_started;skip<=0;
     rgb<=(source_de&&frame_started&&rgb_ready)?source_rgb:24'd0;
    end
   end
  end
 end
endmodule
