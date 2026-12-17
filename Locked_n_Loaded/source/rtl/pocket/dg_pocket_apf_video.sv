// APF 12-bit DDR wire encoding at 7MHz from native 56MHz raster.
// All physical outputs are registered by gfx_clk; no fabric-generated clock
// drives internal logic. Data changes at phase 0/4, clock at phase 2/6,
// providing a quarter-pixel phase shift and 2 gfx clocks of setup/hold.
module dg_pocket_apf_video(
 input wire gfx_clk,cold_reset,pixel_ce,video_hs,video_vs,video_de,
 input wire [23:0] video_rgb,
 output reg [11:0] scal_vid,
 output reg scal_clk,scal_hs,scal_vs,scal_de,
 output wire scal_skip,output reg phase_fault
);
 reg [2:0] phase;
 reg [11:0] low_lane;
 reg hs_prev,vs_prev,started;
 assign scal_skip=0;
 always @(posedge gfx_clk) begin
  if(cold_reset) begin
   phase<=7;low_lane<=0;scal_vid<=0;scal_clk<=0;
   scal_hs<=0;scal_vs<=0;scal_de<=0;hs_prev<=0;vs_prev<=0;started<=0;phase_fault<=0;
  end else if(pixel_ce) begin
   if(started&&phase!=7)phase_fault<=1;
   started<=1;phase<=0;
   hs_prev<=video_hs;vs_prev<=video_vs;
   scal_hs<=video_hs&&!hs_prev;scal_vs<=video_vs&&!vs_prev;
   scal_de<=video_de;
   scal_vid<=video_de?video_rgb[23:12]:12'd0;
   low_lane<=video_de?video_rgb[11:0]:12'd0;
  end else if(started) begin
   if(phase!=7)phase<=phase+1'b1;
   else phase_fault<=1; // next CE missing
   case(phase)
    1:scal_clk<=1;
    3:scal_vid<=low_lane;
    5:scal_clk<=0;
    default:;
   endcase
  end
 end
endmodule
