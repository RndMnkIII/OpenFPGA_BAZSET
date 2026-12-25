// GPL-3.0. Native Pocket clocks, video pulse output and stereo I2S.
module seta_pocket_clocks(input wire refclk,audio_refclk,output wire clk,vidclk,vid90,sdclk,sdreadclk,mclk,reset,audio_reset);
 wire [4:0] c;wire [0:0] a;wire locked,aud_locked;
 // APF-proven house convention: stable input references, PLL reset tied inactive.
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(5),
 .output_clock_frequency0("96.000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("48.000 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
 .output_clock_frequency2("96.000 MHz"),.phase_shift2("6700 ps"),.duty_cycle2(50),
 .output_clock_frequency3("48.000 MHz"),.phase_shift3("5208 ps"),.duty_cycle3(50),
 // Separate related capture phase; its I/O input register feeds next sys edge.
 .output_clock_frequency4("96.000 MHz"),.phase_shift4("1116 ps"),.duty_cycle4(50),
 .pll_type("General"),.pll_subtype("General")) pll(.refclk(refclk),.rst(1'b0),.outclk(c),.locked(locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General")) apll(.refclk(audio_refclk),.rst(1'b0),.outclk(a),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign {sdreadclk,vid90,sdclk,vidclk,clk}=c;assign mclk=a[0];
 // Main PLL alone qualifies memory, host, video and game release. Audio
 // must never restart memory initialization or make APF wait for setup.
 // Main loss still asynchronously closes both independent reset domains.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [7:0] stable=0;
 always @(posedge refclk or negedge locked)if(!locked)stable<=0;else stable<={stable[6:0],1'b1};
 assign reset=!stable[7];
 wire audio_locks=locked&&aud_locked;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [7:0] audio_stable=0;
 // Audio releases only after main is qualified and eight further ref edges.
 // Both audio mailbox endpoints receive this single raw reset source.
 always @(posedge refclk or negedge audio_locks)if(!audio_locks)audio_stable<=0;else audio_stable<={audio_stable[6:0],stable[7]};
 assign audio_reset=!audio_stable[7];
endmodule
module seta_local_reset(input wire clk,input wire raw_reset,output wire reset);
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [2:0] sync_reset=3'b111;
 always @(posedge clk or posedge raw_reset) if(raw_reset)sync_reset<=3'b111;else sync_reset<={sync_reset[1:0],1'b0};
 assign reset=sync_reset[2];
endmodule

// APF scaler slot indices. Keep video.json in this order:
// 0 384x240 ROT0    1 384x240 ROT90    2 384x240 ROT270
// 3 320x240 ROT0    4 384x224 ROT270   5 384x224 ROT90
// 6 320x224 ROT0
module seta_scaler_mode(input wire [4:0] game,input wire [1:0] rotation,
 output reg [2:0] mode);
 always @* begin
  case(game)
   5'h17,5'h18:mode=3'd3;
   5'h19:mode=3'd4;
   5'h10:mode=3'd5;
   5'h11:mode=3'd6;
   default:mode={1'b0,rotation};
  endcase
 end
endmodule

// 8 MHz events from the 96 MHz board cross to the 48 MHz APF interface.
// Native vga_ce and RGB are registered together by seta_video. Each event
// holds the entire pixel/flags/slot bundle for 12 sys ticks (6 video ticks).
// Two toggle sync stages + destination sample register capture before reuse;
// an added destination valid stage serializes data/events to the APF pins.
// A new game starts with the first observed VS after activation, avoiding an
// unterminated partial initial line. No scope-wide clock exception required.
module seta_video_out(input wire clk,reset,vidclk,vid_reset,active,ce,hs,vs,de,input wire [23:0] rgb,
 input wire [4:0] game,input wire [1:0] rotation,
 output reg [23:0] video_rgb=0,output reg video_de=0,video_skip=0,video_hs=0,video_vs=0);
 wire [2:0] mode;
 seta_scaler_mode scaler_mode(game,rotation,mode);
 reg [29:0] pix_hold=0;
 reg pix_toggle=0;
 always @(posedge clk) begin
  if(reset) begin pix_hold<=0;pix_toggle<=0;end
  else if(active&&ce) begin pix_hold<={hs,vs,de,mode,rgb};pix_toggle<=~pix_toggle;end
 end
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] pixel_sync=0,active_sync=0;
 reg pix_seen=0;
 reg [29:0] pixel_sample=0;
 reg pixel_valid=0,frame_armed=0,hs_d=0,vs_d=0;
 reg [1:0] delayed_hs=0;
 wire sample_hs=pixel_sample[29],sample_vs=pixel_sample[28],sample_de=pixel_sample[27];
 wire hs_edge=sample_hs&&!hs_d,vs_edge=sample_vs&&!vs_d;
 always @(posedge vidclk) begin
  if(vid_reset) begin
   pixel_sync<=0;active_sync<=0;pix_seen<=0;pixel_sample<=0;pixel_valid<=0;
   frame_armed<=0;hs_d<=0;vs_d<=0;delayed_hs<=0;
   video_rgb<=0;video_de<=0;video_skip<=0;video_hs<=0;video_vs<=0;
  end else begin
   pixel_sync<={pixel_sync[0],pix_toggle};
   active_sync<={active_sync[0],active};
   video_hs<=0;video_vs<=0;pixel_valid<=0;
   if(!active_sync[1]) begin
    pix_seen<=pixel_sync[1];frame_armed<=0;hs_d<=0;vs_d<=0;delayed_hs<=0;
    video_rgb<=0;video_de<=0;video_skip<=0;
   end else begin
    // Retain DE between actual dots, but SKIP only invalidates repeated
    // active data. All blanking cycles have SKIP deasserted.
    video_skip<=video_de;
    if(!video_de)video_rgb<=0;
    if(pixel_sync[1]!=pix_seen)begin
     pix_seen<=pixel_sync[1];pixel_sample<=pix_hold;pixel_valid<=1;
    end
    if(delayed_hs!=0)begin
     delayed_hs<=delayed_hs-1'b1;if(delayed_hs==1)video_hs<=1;
    end
    if(pixel_valid)begin
     hs_d<=sample_hs;vs_d<=sample_vs;
     if(vs_edge)begin
      frame_armed<=1;video_vs<=1;
      video_de<=0;video_skip<=0;video_rgb<=0;
      if(hs_edge)delayed_hs<=3;
     end else if(frame_armed)begin
      video_hs<=hs_edge;
      video_skip<=0;video_de<=sample_de;
      // Analogue end-of-line control on DE falling edge: slot index in
      // [23:13], function 0 in [2:0], reserved bits 0. One cycle only.
      if(sample_de)video_rgb<=pixel_sample[23:0];
      else if(video_de)video_rgb<={8'd0,pixel_sample[26:24],13'd0};
      else video_rgb<=0;
     end
    end
   end
  end
 end
endmodule
module seta_stereo_i2s(input wire mclk,reset,input wire [31:0] pcm,output reg lrck=1,dac=0);
 reg [7:0] count=0;reg [31:0] sample=0;wire [4:0] bitnum=count[6:2];
 always @(negedge mclk) begin
  if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin count<=count+1'b1;
   if(count[1:0]==3) begin
    lrck<=count[7];if(count==3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)dac<=count[7]?sample[16-bitnum]:sample[32-bitnum];else dac<=0;
   end
  end
 end
endmodule

// P035: same PLL frequency, physical clock launched from output DDIO cell.
// High on source posedge, low on source negedge; no gating or inversion.
module seta_ddio_clock_forward(input wire clk, output wire pin_clock);
  altddio_out #(
    .extend_oe_disable("OFF"), .intended_device_family("Cyclone V"),
    .invert_output("OFF"), .lpm_hint("UNUSED"), .lpm_type("altddio_out"),
    .oe_reg("UNREGISTERED"), .power_up_high("OFF"), .width(1)
  ) ddr (
    .datain_h(1'b1), .datain_l(1'b0), .outclock(clk),
    .dataout(pin_clock), .aclr(1'b0), .aset(1'b0),
    .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0)
  );
endmodule


