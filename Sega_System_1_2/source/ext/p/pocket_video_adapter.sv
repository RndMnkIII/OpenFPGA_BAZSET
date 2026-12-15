// Generic same-clock raster adaptation experiment. Not a physical APF interface.
// Native samples and active-low sync levels must be valid at pixel_ce.
// A falling sync edge sampled on pixel_ce becomes one clk pulse. No startup
// pulse is inferred from the first sample after reset: the level is unknown.
// Active pixels hold between enables; video_skip identifies only held active
// pixels. Blank samples drive RGB zero and are not marked as repeated active.
module pocket_video_adapter #(
 parameter integer RGB_WIDTH=24
)(
 input wire clk, reset, pixel_ce,
 input wire [RGB_WIDTH-1:0] native_rgb,
 input wire native_hblank, native_vblank,
 input wire native_hs_n, native_vs_n,
 output reg [RGB_WIDTH-1:0] video_rgb,
 output reg video_de, video_skip,
 output reg video_hs, video_vs
);
 reg prev_hs_n, prev_vs_n, sync_sample_valid;
 always @(posedge clk) begin
  if(reset) begin
   video_rgb<=0;
   video_de<=0;
   video_skip<=0;
   video_hs<=0;
   video_vs<=0;
   prev_hs_n<=1;
   prev_vs_n<=1;
   sync_sample_valid<=0;
  end else begin
   video_hs<=0;
   video_vs<=0;
   video_skip<=0;
   if(pixel_ce) begin
    video_de<=!native_hblank&&!native_vblank;
    video_rgb<=(!native_hblank&&!native_vblank)?native_rgb:0;
    video_hs<=sync_sample_valid&&prev_hs_n&&!native_hs_n;
    video_vs<=sync_sample_valid&&prev_vs_n&&!native_vs_n;
    prev_hs_n<=native_hs_n;
    prev_vs_n<=native_vs_n;
    sync_sample_valid<=1;
   end else begin
    video_skip<=video_de;
   end
  end
 end
endmodule

// APF end-of-line scaler slot command: parameter [23:13], function 0.
// B24 header byte0: bit1 vertical, bit2 240-wide, bit4 CW (else CCW).
// Emit only on first inactive sample after an active line; zero at VS/HS.
module pocket_apf_video_profile(
 input wire clk, reset, input wire [31:0] sysmode,
 input wire [23:0] raster_rgb, input wire de, hs, vs,
 output wire [23:0] apf_rgb
);
 reg previous_de;
 always @(posedge clk) begin
   if(reset) previous_de <= 0;
   else previous_de <= de;
 end
 wire [2:0] slot = !sysmode[1] ? {2'b00,sysmode[2]} :
                    sysmode[4] ? {2'b10,sysmode[2]} :
                                  {2'b01,sysmode[2]};
 assign apf_rgb = reset ? 24'd0 : de ? raster_rgb :
                  (previous_de && !vs && !hs) ? {8'b0,slot,13'b0} : 24'd0;
endmodule

