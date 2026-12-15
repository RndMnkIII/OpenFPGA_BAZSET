// GP2 SOURCE-ONLY passive per-frame Girl Select black diagnostic.
// Every input is sampled only; no outputs drive the real game, SDRAM,
// video, CPU, interrupts, pause, NMI1 or MCU. When N consecutive black
// screens occur, distinguish deliberate release block vs stale/invalid
// pixel stream vs legitimate black MAME fade vs valid nonblack recovered.
// Counts sampled native video pixels at ce_pix && de only.
// Snapshots one completed frame at GP2 frame_start, never forces gating.
module gp2_girl_select_video_frame_observer_sourceonly(
 input wire clk,reset,active,frame_start,ce_pixel,video_de,
 input wire gfx_init_done,sprite_setup_done,video_release,
 input wire bg15_photo_valid,input wire[7:0]bg15_brightness,
 input wire mixer_valid,input wire final_valid,
 input wire[23:0]final_rgb,
 output reg[31:0] frame_number=0,
 output reg[23:0] last_visible_samples=0,
 output reg[23:0] last_release_blocked=0,
 output reg[23:0] last_final_invalid=0,
 output reg[23:0] last_final_black=0,
 output reg[23:0] last_final_nonblack=0,
 output reg[23:0] last_photo_fading=0,
 output reg[23:0] last_photo_full=0,
 output reg[23:0] last_photo_black=0,
 output reg[7:0] last_status=0
);
reg[23:0]visible=0,blocked=0,invalid=0,black=0,nonblack=0;
reg[23:0]photo_fading=0,photo_full=0,photo_dark=0;
wire counted=active&&ce_pixel&&video_de;
always @(posedge clk)begin
 if(reset)begin
  visible<=0;blocked<=0;invalid<=0;black<=0;nonblack<=0;
  photo_fading<=0;photo_full<=0;photo_dark<=0;
  frame_number<=0;
  last_visible_samples<=0;last_release_blocked<=0;
  last_final_invalid<=0;last_final_black<=0;
  last_final_nonblack<=0;last_photo_fading<=0;
  last_photo_full<=0;last_photo_black<=0;
  last_status<=0;
 end else if(frame_start&&active)begin
  last_visible_samples<=visible;
  last_release_blocked<=blocked;
  last_final_invalid<=invalid;
  last_final_black<=black;
  last_final_nonblack<=nonblack;
  last_photo_fading<=photo_fading;
  last_photo_full<=photo_full;
  last_photo_black<=photo_dark;
  // 0 waiting for INIT; 1 waiting for sprite setup;
  // 2 released, no RGB-valid; 3 released, all valid pixels black;
  // 4 visible nonblack video; 5 no native visible samples.
  last_status[2:0] <= visible==0 ? 3'd5 :
    blocked!=0 ? (!gfx_init_done?3'd0:
                  !sprite_setup_done?3'd1:3'd0):
    invalid!=0 && nonblack==0 ? 3'd2:
    black!=0 && nonblack==0 ? 3'd3:
    nonblack!=0 ? 3'd4 : 3'd5;
  last_status[3]<=video_release;
  last_status[4]<=gfx_init_done;
  last_status[5]<=sprite_setup_done;
  last_status[6]<=mixer_valid;
  last_status[7]<=bg15_photo_valid;
  frame_number<=frame_number+32'd1;
  visible<=0;blocked<=0;invalid<=0;black<=0;nonblack<=0;
  photo_fading<=0;photo_full<=0;photo_dark<=0;
 end else if(counted)begin
  if(visible!=24'hffffff)visible<=visible+24'd1;
  if(!video_release)begin
   if(blocked!=24'hffffff)blocked<=blocked+24'd1;
  end else if(!final_valid)begin
   if(invalid!=24'hffffff)invalid<=invalid+24'd1;
  end else if(final_rgb==24'd0)begin
   if(black!=24'hffffff)black<=black+24'd1;
  end else if(nonblack!=24'hffffff)
   nonblack<=nonblack+24'd1;
  if(bg15_photo_valid)begin
   if(bg15_brightness==8'd0)begin
    if(photo_dark!=24'hffffff)photo_dark<=photo_dark+24'd1;
   end else if(bg15_brightness==8'hff)begin
    if(photo_full!=24'hffffff)photo_full<=photo_full+24'd1;
   end else if(photo_fading!=24'hffffff)
    photo_fading<=photo_fading+24'd1;
  end
 end
end
endmodule
