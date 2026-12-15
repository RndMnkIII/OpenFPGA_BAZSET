// M1378 source-only, predecoded sprite input; BG metadata deliberately describes underlying BG, not sprite.
// M88 isolated source-only candidate. Target an EXISTING M57 source-exact
// selected-U743 divergence: original PCB/MAME BG8 background pass first,
// BG15 RGB photo alpha next, BG8 foreground after photo.
// DO NOT select this into a production QSF absent native original RAM
// window alignment / full sprite tests / genuine MiSTer feedback.
// Input BG80 sampled per layer0 local scanner may differ from the window
// scroll used to classify BG81 foreground; this must be validated with
// original-ROM hardware. The source is a proposed experiment, NOT FIXED.
module gp2_m1385_asia_BG8_sprite_pipeline #(
 parameter BAD_IGNORE_SCENE_READY=0,
 parameter BAD_REQUIRE_GIRL_FLAG=0
)(
 input wire clk,reset,input wire special_profile,
 input wire [23:0] sprite_rgb,
 input wire sprite_valid,
 input wire [1:0] sprite_class,
 input wire valid15,valid80,valid81,
 input wire [15:0]bg15_word,bg80_word,bg81_word,
 input wire [15:0]clut80_grb,clut81_grb,
 input wire [7:0]aligned_photo_brightness,
 // Original selected M291 chosen-layer & M293 C06 snoop, aligned exactly
 // with BG15 word and brightness register. REQUIRED IN FULL TOP WIRING.
 input wire photo_scene_ready,
 input wire [3:0][15:0] all_bg15_word,
 input wire [3:0] all_bg15_valid,all_bg15_enabled,
 input wire [3:0][1:0] all_bg15_priority,
 input wire [3:0][7:0] all_bg15_brightness,
 input wire [8:0] all_bg15_screen_x,
 input wire photo_from_plane3,
 input wire [15:0]photo_cycle_word,
 input wire rgb_window_raw_from_original_independent_BG80_read,
 output wire [7:0]palette_index,
 output wire [23:0]pixel_rgb,
 output wire pixel_valid,
 output wire [1:0]chosen_layer,
 output wire photo_contributes,
 output wire bg81_is_background,
 output wire bg81_is_foreground,
 output wire[7:0] diag_compositor_flags
);
 function automatic[23:0] grb555(input [14:0]v);
 reg[4:0]r,g,b;
 begin
  g=v[14:10];r=v[9:5];b=v[4:0];
  grb555={r,r[4:2],g,g[4:2],b,b[4:2]};
 end endfunction
 // Native original Asia (not special SE) player photo window mask
 // 80A0 foreground shape cells are pass-through on original color key.
 wire bg80_mask_cell=special_profile?(bg80_word[7:0]==8'h50||bg80_word[7:0]==8'h60):(bg80_word[7:0]==8'ha0);
 wire bg80_color_key=(bg80_word[7] && clut80_grb<=16'h0001);
 wire bg80_opaque=valid80 && bg80_word!=16'd0 &&
                  !bg80_color_key && !(clut80_grb[15] && !bg80_word[11]);
 wire bg80_fg=bg80_opaque && !bg80_mask_cell;
 // IMPORTANT actual galpani2_v uses raw BG8.0 at independent 0x43
 // horizontal window scroll, NOT necessarily this currently aligned
 // U743 read pixel. Source-only approximation until that extra
 // actual physical BG8 0 window read-port is wired and timed. This
 // candidate is still research only; NO production QSF modification.
 wire rgb_window=rgb_window_raw_from_original_independent_BG80_read;
 // M2701 experimental: standard F2 rectangle covered-field mask.
 wire f2_field_recover = !special_profile && valid80 && valid81 &&
    (bg80_word==16'h00a0 || bg80_word==16'h80a0) &&
    rgb_window && (bg81_word==16'h00f2 || bg81_word==16'h50f2) &&
    all_bg15_valid[3] && all_bg15_enabled[3] &&
    all_bg15_brightness[3]!=0 &&
    all_bg15_screen_x>=9'd48 && all_bg15_screen_x<9'd304 &&
    !clut81_grb[15] && clut81_grb>16'h0001;
 wire [15:0] field_clut81=f2_field_recover?16'h8000:clut81_grb;
 wire bg81_capture=(!bg81_word[11]) &&
            (bg81_word[7:0]==8'hf9 || bg81_word[7:0]==8'hfd);
 wire bg81_colorkey=rgb_window && !bg81_word[11] &&
    bg81_word!=16'h00e0 && bg81_word!=16'h00e4 &&
    (field_clut81<=16'h0001);
 wire bg81_field_border=special_profile&&bg81_word==16'h00e4;
 wire bg81_covered_field=field_clut81[15] && !bg81_word[11] &&
                          !bg81_field_border;
 wire bg81_opaque=valid81 &&
                   !bg81_capture && !bg81_colorkey &&
                   !bg81_covered_field;
 wire bg81_fg=bg81_opaque && (
      !rgb_window || bg81_word[7] || field_clut81[15] ||
      (bg81_word[11] && !bg81_word[10]) ||
      (bg81_word[12] && bg81_word[9]));
 wire bg81_bg=bg81_opaque && !bg81_fg;
 wire[23:0]bg80_rgb=grb555(clut80_grb[14:0]);
 wire[23:0]bg81_rgb=grb555(field_clut81[14:0]);
 // The original program draws BG8 backgrounds first. Layer1 wins its
 // background pass when opaque; layer0's non-window mask cells usually
 // key out and do NOT mask the original photo. Do not invent a blank
 // BG8 background as an opaque photo.
 wire bg80_bg=bg80_opaque && !bg80_fg;
 wire[23:0]backdrop=bg81_bg?bg81_rgb:
                     bg80_bg?bg80_rgb:24'd0;
 // M1233 REAL original four BG15 pixels use existing native M295 SRAM
 // line buffer port, no new SDRAM requests or invented ROM data. Only
 // P3 needs the original scene-ready guard; other photo planes cannot
 // be suppressed merely because the current girl mask is unprepared.
 wire photo_scene_readable=photo_scene_ready ||
       (valid80 && rgb_window_raw_from_original_independent_BG80_read
          && !bg80_mask_cell) ||
       (valid81 && (bg81_word!=16'd0));
 wire[3:0] plane_qualified=all_bg15_valid & all_bg15_enabled;
 wire[3:0] photo_enable_with_epoch=special_profile?plane_qualified:{
       plane_qualified[3] && valid81 &&
         ((valid80 && rgb_window_raw_from_original_independent_BG80_read && !bg80_mask_cell) ||
          bg81_word!=16'd0), (plane_qualified[2] && valid81), plane_qualified[1:0]};

 // M2754 EXPERIMENT: original completion writes 0060/00E5.
 // Normalize the foreground alpha only during the measured paired fade.
 // Not an independently proven hardware mixer rule.
 wire se_reward_pair=special_profile && valid80 && valid81 &&
    bg80_word==16'h0060 && (bg81_word==16'h00e5 || bg81_word==16'h50e5) && clut81_grb<=16'h0001 &&
    photo_enable_with_epoch==4'b1100 &&
    all_bg15_priority[2]==2'd3 && all_bg15_priority[3]==2'd3 &&
    all_bg15_word[2][15] && (|all_bg15_word[2][14:0]) &&
    all_bg15_word[3][15] && (|all_bg15_word[3][14:0]) &&
    all_bg15_screen_x>=9'd32 && all_bg15_screen_x<9'd288;
 reg [7:0] se_reward_alpha;
 always @* begin
  se_reward_alpha=all_bg15_brightness[3];
  if(se_reward_pair)begin
   case({all_bg15_brightness[2],all_bg15_brightness[3]})
    16'h6708:se_reward_alpha=8'd13;
    16'h6f10:se_reward_alpha=8'd26;
    16'h7718:se_reward_alpha=8'd38;
    16'h7f20:se_reward_alpha=8'd51;
    16'h8728:se_reward_alpha=8'd64;
    16'h8f30:se_reward_alpha=8'd77;
    16'h9738:se_reward_alpha=8'd89;
    16'h9f40:se_reward_alpha=8'd102;
    16'ha748:se_reward_alpha=8'd115;
    16'haf50:se_reward_alpha=8'd128;
    16'hb758:se_reward_alpha=8'd140;
    16'hbf60:se_reward_alpha=8'd153;
    16'hc768:se_reward_alpha=8'd166;
    16'hcf70:se_reward_alpha=8'd179;
    16'hd778:se_reward_alpha=8'd191;
    16'hdf80:se_reward_alpha=8'd204;
    16'he788:se_reward_alpha=8'd217;
    16'hef90:se_reward_alpha=8'd230;
    16'hf798:se_reward_alpha=8'd242;
    16'hffa0:se_reward_alpha=8'd255;
    default:begin end
   endcase
  end
 end
 assign diag_compositor_flags={special_profile,bg80_fg,bg81_fg,bg81_covered_field,bg81_colorkey,se_reward_pair,(se_reward_alpha!=all_bg15_brightness[3]),sprite_valid};

 // M2798 SOURCE-ONLY experiment: SE gameplay capture/reward RGB must use
 // the replacement image rather than the previous-image mask carrier.
 // Preserve plane3's valid geometry, C06 silhouette, alpha, and all sprite
 // and BG8 decisions. Only substitute current image color in the observed
 // stable equal-priority pair. Not selected for production or PCB proven.
 wire se_stable_replacement_pair = special_profile && valid80 && valid81 &&
    bg80_word==16'h0060 &&
    photo_enable_with_epoch==4'b1100 &&
    all_bg15_priority[2]==2'd3 && all_bg15_priority[3]==2'd3 &&
    all_bg15_brightness[2]==8'hff && all_bg15_brightness[3]==8'ha0 &&
    all_bg15_word[2][15] && (|all_bg15_word[2][14:0]) &&
    all_bg15_word[3][15] && (|all_bg15_word[3][14:0]) &&
    all_bg15_screen_x>=9'd32 && all_bg15_screen_x<9'd288;
 wire se_captured_replacement_color = se_stable_replacement_pair &&
    ((bg81_capture && field_clut81[15]) || se_reward_pair);
 wire[3:0][15:0] se_replacement_pixel={
    se_captured_replacement_color ? all_bg15_word[2] : all_bg15_word[3],
    all_bg15_word[2:0]};
 wire[23:0] four_photo_mame_over_backdrop;
 wire four_photo_contributes;
 wire[3:0] four_photo_layers;
 gp2_m1385_asia_photo_pipe uM1378_INTERLEAVED_PIPE(
    .clk(clk),.reset(reset),.special_profile(special_profile),.shape_word(bg80_word),
    .plane_pixel(se_replacement_pixel),
    .plane_enabled(photo_enable_with_epoch),
    .plane_priority(all_bg15_priority),
    .plane_brightness(all_bg15_brightness),
    .late_alpha_valid(se_reward_alpha!=all_bg15_brightness[3]),.late_alpha(se_reward_alpha),
    .screen_x(all_bg15_screen_x),.field_origin_x(special_profile?9'd32:9'd48),
    .backdrop_rgb(backdrop),
    .sprite_rgb(sprite_rgb),.sprite_valid(sprite_valid),.sprite_class(sprite_class),
    .bg81_valid(valid81),.bg81_word(bg81_word),
    .clut81_grb(field_clut81),.photo_cycle_word(photo_cycle_word),
    .result_rgb(four_photo_mame_over_backdrop),
    .photo_visible(four_photo_contributes),
    .photo_layer_drawn(four_photo_layers));
 // M1255 exactly THREE sequential pixel-clock edges. Delayed BG8
 // foreground/background, sampled CLUT and palette indices MUST accompany
 // the real three-stage BG15 photo pipeline or pixels are mismatched.
 reg[4:0]d80_fg,d81_fg,d80_opaque,d81_opaque,d80_bg,d81_bg;
 reg[23:0]d80_rgb[0:4],d81_rgb[0:4],dbackdrop[0:4];
 reg[15:0]d80_word[0:4],d81_word[0:4];
 reg[4:0] dsprite_valid,dsprite_top;
 reg[23:0] dsprite_rgb[0:4];
 integer stage;
 always @(posedge clk)begin
  if(reset)begin
   dsprite_valid<=0;dsprite_top<=0;
   d80_fg<=0;d81_fg<=0;d80_opaque<=0;d81_opaque<=0;
   d80_bg<=0;d81_bg<=0;
   for(stage=0;stage<5;stage=stage+1)begin
    dsprite_rgb[stage]<=0;
    d80_rgb[stage]<=0;d81_rgb[stage]<=0;
    dbackdrop[stage]<=0;d80_word[stage]<=0;d81_word[stage]<=0;
   end
  end else begin
   dsprite_valid<={dsprite_valid[3:0],sprite_valid};
   dsprite_top<={dsprite_top[3:0],sprite_valid && sprite_class==2'd3};
   dsprite_rgb[0]<=sprite_rgb;
   d80_fg<={d80_fg[3:0],bg80_fg};
   d81_fg<={d81_fg[3:0],bg81_fg};
   d80_opaque<={d80_opaque[3:0],bg80_opaque};
   d81_opaque<={d81_opaque[3:0],bg81_opaque};
   d80_bg<={d80_bg[3:0],bg80_bg};
   d81_bg<={d81_bg[3:0],bg81_bg};
   d80_rgb[0]<=bg80_rgb;d81_rgb[0]<=bg81_rgb;
   dbackdrop[0]<=backdrop;
   d80_word[0]<=bg80_word;d81_word[0]<=bg81_word;
   for(stage=1;stage<5;stage=stage+1)begin
    dsprite_rgb[stage]<=dsprite_rgb[stage-1];
    d80_rgb[stage]<=d80_rgb[stage-1];
    d81_rgb[stage]<=d81_rgb[stage-1];
    dbackdrop[stage]<=dbackdrop[stage-1];
    d80_word[stage]<=d80_word[stage-1];
    d81_word[stage]<=d81_word[stage-1];
   end
  end
 end
 assign chosen_layer=d81_fg[4]?2'd2:
          d80_fg[4]?2'd1:
          four_photo_contributes?2'd0:
          d81_bg[4]?2'd2:
          d80_bg[4]?2'd1:2'd3;
 assign pixel_valid=four_photo_contributes||d80_opaque[4]||d81_opaque[4]||dsprite_valid[4];
 assign pixel_rgb=dsprite_top[4]?dsprite_rgb[4]:d81_fg[4]?d81_rgb[4]:
                  d80_fg[4]?d80_rgb[4]:
                  (four_photo_contributes||dsprite_valid[4])?four_photo_mame_over_backdrop:
                  dbackdrop[4];
 assign photo_contributes=four_photo_contributes&&!d80_fg[4]&&!d81_fg[4];
 assign palette_index=chosen_layer==2'd2 ?
            d81_word[4][7:0]:d80_word[4][7:0];
 assign bg81_is_background=d81_bg[4];
 assign bg81_is_foreground=d81_fg[4];
endmodule
