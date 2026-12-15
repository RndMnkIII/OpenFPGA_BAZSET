// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall BW258 V3.3 EXPERIMENTAL, OUTPUT-ONLY, NOT HARDWARE CERTIFIED.
// Real original Kaneko320pix/10 sysclk -> uniform MiSTer 400pix/8 sysclk.
// 128 native scanline x256pixel x24bit SRAM ring buffers capture RGB888;
// no legacy shared CRT Adjust. Original CPU/IRQ/video raster left untouched.
// Fixed line=3200 SYSCLK, frame=256 lines/60.08148Hz (PROVISIONAL).
// Original PCB pixel crystal/CRT sync hardware acceptance OPEN.
// Native zero and master OFF produce IDENTICAL current-frame presentation.
// WARNING: default 400px carrier image centered at x40,y12 (new test baseline);
// differs from failed BW251 x0,y17 presentation; NEVER claim old-RBF identity.
// HPos �32px nominal; HSize ~76%-124%; VPos �10lines nominal;
// VSize ~91%-109%; combinations CLAMP within pre-HS/VS blank.
// Clamp effective range MUST be verified on actual CRT; no owner proof.
module berlinwall_v33_output_line_retime #(
 parameter integer OUTPUT_H_TOTAL=400,
 parameter integer OUTPUT_VS_LINES=4,
 parameter integer OUTPUT_V_TOTAL=262
)(
 input wire clk_sys,reset,
 input wire source_valid,source_de,
 input wire[7:0]source_x,source_y,
 input wire[23:0]source_rgb,
 input wire crt_enable,
 input wire[6:0]crt_hpos,
 input wire[4:0]crt_vpos,
 input wire[5:0]crt_hsize,
 input wire[4:0]crt_vsize,
 output wire ce_pixel,
 output wire[8:0]video_hpos,
 output wire[8:0]video_vpos,
 output reg video_hs,video_vs,
 output reg video_de=0,
 output reg[23:0]video_rgb=0,
 output wire line_tick,frame_tick,
 output reg[15:0]frames_valid=0,
 output reg[8:0]effective_width,
 output reg signed[9:0]effective_left,
 output reg[8:0]effective_height,
 output reg signed[9:0]effective_top
);
 // 128 scanline ring: captures original RGB888 with source X/Y addresses.
 // The output raster is phase-offset by64 lines (reset output V=192)
 // so every supported mapped source row is captured before its first use.
 // 128-line depth protects +-10 VPos and +-10*2 VSize changes.
 reg[23:0]frame_ring[0:28671];
  function automatic [6:0] row_mod112(input[7:0]sy);
 reg[7:0] z;
 begin
  if(sy>=8'd224)z=sy-8'd224;
  else if(sy>=8'd112)z=sy-8'd112;
  else z=sy;
  row_mod112=z[6:0];
 end endfunction
wire[14:0]write_addr={row_mod112(source_y),source_x};
 // Real Quartus BW258 failure: conditional/step-gated wide RAM read
 // prevented CycloneV M10K inference -> >device-register Error276003.
 // Independent unconditional registered read port is synchronous BRAM.
 reg[23:0]frame_read=0;
 always @(posedge clk_sys)
  frame_read<=frame_ring[{row_mod112(src_read_y),src_read_x}];
 reg[23:0]pixel_fetch=0;
 reg fetch_de=0;
 wire source_sample=source_valid && source_de &&
                    source_y>=8'd16 && source_y<8'd240;
 always @(posedge clk_sys)
  if(source_sample)frame_ring[write_addr]<=source_rgb;

 function automatic integer hpos_decode(input[6:0]c);
 begin if(c<=32)hpos_decode=c;
 else if(c<=64)hpos_decode=$signed({1'b0,c})-65;
 else hpos_decode=0; end endfunction
 function automatic integer vpos_decode(input[4:0]c);
 begin if(c<=10)vpos_decode=c;
 else if(c<=20)vpos_decode=$signed({1'b0,c})-21;
 else vpos_decode=0; end endfunction
 function automatic integer hsize_decode(input[5:0]c);
 begin if(c<=25)hsize_decode=c;
 else if(c<=50)hsize_decode=$signed({1'b0,c})-51;
 else hsize_decode=0; end endfunction
 function automatic integer vsize_decode(input[4:0]c);
 begin if(c<=10)vsize_decode=c;
 else if(c<=20)vsize_decode=$signed({1'b0,c})-21;
 else vsize_decode=0; end endfunction

 // BW364 TEST ONLY: exact MAME 60Hz at 400x256 output through fractional CE
 reg[25:0]output_phase=0;
 always @(posedge clk_sys)begin
   if(reset)output_phase<=0;
   else if(step)output_phase<=output_phase+26'd6288000-26'd49218750;
   else output_phase<=output_phase+26'd6288000;
 end
 reg[8:0]h=0,sample_h=0;
 reg[8:0]v=9'd192,sample_v=9'd192;
 reg emit=0,step_d=0;
 wire step=(output_phase>=26'd42930750);
 assign ce_pixel=emit;
 assign video_hpos=sample_h;
 assign video_vpos=sample_v;
 assign line_tick=emit && sample_h==9'd399;
 assign frame_tick=line_tick && sample_v==(OUTPUT_V_TOTAL-1);
 always @* begin
  video_hs=(sample_h>=9'd336 && sample_h<9'd368);
  video_vs=(sample_v>=9'd254 && sample_v<(9'd254+OUTPUT_VS_LINES));
 end
 reg[7:0]src_read_x=0,src_read_y=16;
 reg[9:0]xerr=0,verr=0;
 reg fetch_valid=0;
 integer size_w,size_h,pos_x,pos_y;
 integer next_error;
 reg[8:0]width=256,height=224;
 reg signed[9:0]left=40,top=12;
 assign effective_width=width;
 assign effective_left=left;
 assign effective_height=height;
 assign effective_top=top;

 // Output CE and coherent sampled HS/VS/DE/RGB are never gated on ROM.
 // Full frame-atomic OSD updates at frame rollover only.
 always @(posedge clk_sys) begin
  if(reset)begin
   h<=0;v<=9'd192;sample_h<=0;sample_v<=9'd192;
   step_d<=0;emit<=0;video_de<=0;video_rgb<=0;
   frames_valid<=0;fetch_valid<=0;pixel_fetch<=0;fetch_de<=0;
   src_read_x<=0;src_read_y<=16;xerr<=0;verr<=0;
   width<=256;height<=224;left<=40;top<=12;
  end else begin
   step_d<=step;
   emit<=step_d;
   if(source_valid && source_x==8'd255 && source_y==8'd255 &&
      frames_valid!=16'hffff)frames_valid<=frames_valid+1'b1;
   if(step)begin
     sample_h<=h;sample_v<=v;
    if(h>=left && h<left+width &&
       v>=top && v<top+height && !video_hs && !video_vs)begin
     // Core boot diagnostic fix: HDMI display-enable does not depend
     // on original ROM loading or the original game producing frames.
     // Mask uninitialized SRAM content; never alter game RGB after frame0.
     pixel_fetch<=frames_valid!=0 ? frame_read : 24'd0;
     fetch_de<=1;
    end else begin
     pixel_fetch<=0;fetch_de<=0;
    end
    if(h>=left && h<left+width)begin
     next_error=xerr+256;
     if(next_error>=(width<<1))begin
      xerr<=next_error-(width<<1);
      src_read_x<=src_read_x+8'd2;
     end else if(next_error>=width)begin
      xerr<=next_error-width;
      src_read_x<=src_read_x+8'd1;
     end else xerr<=next_error;
    end
    if(h==OUTPUT_H_TOTAL-1)begin
     h<=0;src_read_x<=0;xerr<=0;
     if(v==OUTPUT_V_TOTAL-1)begin
      v<=0;src_read_y<=16;verr<=0;
      if(crt_enable)begin
       size_w=256+(hsize_decode(crt_hsize)*5)/2;
       size_h=224+vsize_decode(crt_vsize)*2;
       if(size_w<192)size_w=192;
       if(size_w>320)size_w=320;
       if(size_h<204)size_h=204;
       if(size_h>244)size_h=244;
       pos_x=(336-size_w)/2+hpos_decode(crt_hpos);
       pos_y=(248-size_h)/2+vpos_decode(crt_vpos);
       if(pos_x<8)pos_x=8;
       if(pos_x>328-size_w)pos_x=328-size_w;
       if(pos_y<2)pos_y=2;
       if(pos_y>246-size_h)pos_y=246-size_h;
       width<=size_w;height<=size_h;
       left<=pos_x;top<=pos_y;
      end else begin
       width<=256;height<=224;left<=40;top<=12;
      end
     end else begin
      v<=v+9'd1;
      if(v+8'd1==top)begin
       src_read_y<=16;verr<=0;
      end else if(v>=top && v<top+height-1)begin
       next_error=verr+224;
       if(next_error>=(height<<1))begin
        verr<=next_error-(height<<1);
        src_read_y<=src_read_y+8'd2;
       end else if(next_error>=height)begin
        verr<=next_error-height;
        src_read_y<=src_read_y+8'd1;
       end else verr<=next_error;
      end
     end
    end else h<=h+9'd1;
   end
   if(step_d)begin
    video_de<=fetch_de;
    video_rgb<=fetch_de?pixel_fetch:24'd0;
   end
  end
 end
endmodule
