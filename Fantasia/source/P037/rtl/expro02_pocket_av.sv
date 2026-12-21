// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02 P002 Pocket native video / signed dual-mono I2S.
// No screen framebuffer, line rotation, generated/gated clocks, or game code.
// video clock ports are supplied by PLL: 48 MHz and +90 degrees.
// mclk is 12.288 MHz. reset is HARD board reset; game_reset is SYS-local
// warm reset intent. Never drive the MCLK asynchronous reset from game_reset.
module expro02_pocket_av(
 input logic clk,reset,game_reset,clk90,mclk,
 input logic audio_locked,
 input logic out_ce,out_on,input logic [8:0] out_x,out_y,
 input logic [23:0] rgb_out,input logic portrait,
 input logic signed [19:0] pcm_out,input logic ce_sample,mute,
 output logic [23:0] video_rgb,
 output wire video_rgb_clock,video_rgb_clock_90,
 output logic video_de,video_skip,video_vs,video_hs,
 output wire audio_mclk,output logic audio_dac,audio_lrck,
 output logic contract_fault
);
 assign video_rgb_clock=clk;
 assign video_rgb_clock_90=clk90;
 assign audio_mclk=mclk;

 // Hard board reset must assert even with SYS stopped; release reaches
 // functional SYS-domain AV state after two SYS edges. Warm reset is timed
 // SYS logic, NOT an asynchronous reset source.
 (* preserve, altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic sys_reset_meta,sys_reset;
 always_ff @(posedge clk or posedge reset)begin
  if(reset)begin sys_reset_meta<=1;sys_reset<=1;end
  else begin sys_reset_meta<=0;sys_reset<=sys_reset_meta;end
 end

 // fb_layers computes RGB and tags on the edge of out_ce; sample one
 // edge later, as B96 does. x=511 is its previous-line last blank pixel.
 logic pixel_ce,frame_valid,frame_portrait;
 logic [8:0] expected_x,expected_y;
 wire [8:0] x=(out_x==9'd511)?9'd340:out_x;
 wire [8:0] y=(out_x==9'd511)?((out_y==0)?9'd261:out_y-9'd1):out_y;
 wire active=(x<9'd256&&y<9'd224);
 wire start_frame=(x==0&&y==9'd224);
 // HS occurs in blanking at x=257, never alongside VS or DE transition.
 wire start_line=(x==9'd257);
 wire bad_geometry=(x>9'd340||y>9'd261||out_on!=active);
 wire bad_sequence=frame_valid&&(x!=expected_x||y!=expected_y);
 always_ff @(posedge clk or posedge sys_reset) begin
  if(sys_reset)begin
   pixel_ce<=0;frame_valid<=0;frame_portrait<=0;
   expected_x<=0;expected_y<=0;contract_fault<=0;
   video_rgb<=0;video_de<=0;video_skip<=0;video_vs<=0;video_hs<=0;
  end else if(game_reset)begin
   // SYS-local warm reset blanks video on the next SYS edge; hard reset
   // above still blanks asynchronously on POR/clock loss.
   pixel_ce<=0;frame_valid<=0;frame_portrait<=0;
   expected_x<=0;expected_y<=0;contract_fault<=0;
   video_rgb<=0;video_de<=0;video_skip<=0;video_vs<=0;video_hs<=0;
  end else begin
   pixel_ce<=out_ce;
   video_vs<=0;video_hs<=0;video_skip<=video_de;
   if(!video_de)video_rgb<=0;
   if(pixel_ce)begin
    expected_x<=(x==9'd340)?9'd0:x+9'd1;
    expected_y<=(x==9'd340)?((y==9'd261)?9'd0:y+9'd1):y;
    video_skip<=0;
    // A malformed completed raster may not be silently passed to scaler.
    // Wait for next genuine VS to resume; sticky fault aids verification.
    if((frame_valid||start_frame)&&(bad_geometry||bad_sequence))begin
     frame_valid<=0;contract_fault<=1;video_rgb<=0;video_de<=0;
    end else if(start_frame)begin
     frame_valid<=1;frame_portrait<=portrait;
     video_vs<=1;video_rgb<=0;video_de<=0;
    end else if(frame_valid)begin
     video_de<=active;
     video_hs<=start_line;
     if(active)video_rgb<=rgb_out;
     // APF end-of-line "Set Scaler Slot" function 000, slot 0 or 1.
     // This is intentionally nonblack for ONE first-blank cycle if portrait.
     else if(video_de)video_rgb<={10'd0,frame_portrait,13'd0};
     else video_rgb<=0;
    end else begin
     video_de<=0;video_rgb<=0;
    end
   end
  end
 end

 // Match B96: the OKI mix is signed volume-numerator output, /2 yields
 // signed 16-bit PCM at unity gain, with saturating clip (not wraparound).
 wire signed [19:0] scaled=pcm_out>>>1;
 wire signed [15:0] sample=(scaled>20'sd32767)?16'sh7fff:
                           (scaled< -20'sd32768)?16'sh8000:scaled[15:0];
 // Pulse delayed one clock to sample the newly decoded PCM, not the
 // pre-update nibble. Continuous mute is a separately synchronized control.
 logic ce_sample_d;
 logic [15:0] pending_sample,audio_payload;
 logic pending,req_tgl,ack_tgl;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic ack_meta,ack_sync,req_meta,req_sync;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic mute_meta,mute_sync;
 // Warm reset is a level request/acknowledge handshake in addition to the
 // independent audio data toggle handshake. A one-SYS-edge game_reset is
 // stretched until MCLK has applied reset. Hold sender until ack returns low.
 (* preserve *) logic warm_req,warm_ack;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic warm_ack_meta,warm_ack_sync;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic warm_req_meta,warm_req_sync;
 // Audio loss forces a new sender/receiver reset handshake without resetting video.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic audio_online_meta,audio_online;
 always_ff @(posedge clk or posedge audio_hard_reset)begin
  if(audio_hard_reset)begin audio_online_meta<=0;audio_online<=0;end
  else begin audio_online_meta<=1;audio_online<=audio_online_meta;end
 end
 always_ff @(posedge clk or posedge sys_reset)begin
  if(sys_reset)begin warm_req<=1;warm_ack_meta<=0;warm_ack_sync<=0;end
  else begin
   warm_ack_meta<=warm_ack;warm_ack_sync<=warm_ack_meta;
   if(game_reset||!audio_online)warm_req<=1;
   else if(warm_ack_sync)warm_req<=0;
  end
 end
 always_ff @(posedge clk or posedge sys_reset)begin
  if(sys_reset)begin
   ce_sample_d<=0;pending_sample<=0;audio_payload<=0;pending<=0;req_tgl<=0;
   ack_meta<=0;ack_sync<=0;
  end else begin
   ack_meta<=ack_tgl;ack_sync<=ack_meta;
   if(game_reset||!audio_online||warm_req||warm_ack_sync)begin
    // Stop new offers immediately, discard unsent samples, and hold the
    // outstanding payload/toggle stable until receiver reset is confirmed.
    ce_sample_d<=0;pending_sample<=0;pending<=0;
    if(warm_ack_sync)begin
     audio_payload<=0;req_tgl<=0;ack_meta<=0;ack_sync<=0;
    end
   end else begin
    ce_sample_d<=ce_sample;
    if(req_tgl==ack_sync&&(pending||ce_sample_d))begin
     audio_payload<=ce_sample_d?sample:pending_sample;
     req_tgl<=!req_tgl;pending<=0;
    end else if(ce_sample_d)begin
     pending_sample<=sample;pending<=1;
    end
   end
  end
 end
 // Bundled-data audio_payload: payload stable from request until acknowledged.
 // Receiver holds latest sample and I2S snapshots it once per stereo frame.
 // HARD reset only: asynchronous assertion, synchronized release into MCLK.
 // Warm request uses the named two-stage MCLK chain and local synchronous
 // reset below; it must never feed an asynchronous reset pin.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic audio_reset_meta,audio_reset;
 wire audio_hard_reset=reset||!audio_locked;
 always_ff @(posedge mclk or posedge audio_hard_reset)begin
  if(audio_hard_reset)begin audio_reset_meta<=1;audio_reset<=1;end
  else begin audio_reset_meta<=0;audio_reset<=audio_reset_meta;end
 end
 // Acknowledgment tracks applied MCLK receiver reset. While warm_req_sync
 // stays high both the receiver and the following-negedge serializer stay
 // synchronously reset. Sender clears req/payload before request release.
 always_ff @(posedge mclk or posedge audio_reset)begin
  if(audio_reset)begin warm_req_meta<=1;warm_req_sync<=1;warm_ack<=0;end
  else begin
   warm_req_meta<=warm_req;warm_req_sync<=warm_req_meta;
   warm_ack<=warm_req_sync;
  end
 end
 logic [15:0] latest_pcm;
 always_ff @(posedge mclk or posedge audio_reset)begin
  if(audio_reset)begin
   req_meta<=0;req_sync<=0;ack_tgl<=0;latest_pcm<=0;
   mute_meta<=1;mute_sync<=1;
  end else if(warm_req_sync)begin
   req_meta<=0;req_sync<=0;ack_tgl<=0;latest_pcm<=0;
   mute_meta<=1;mute_sync<=1;
  end else begin
   req_meta<=req_tgl;req_sync<=req_meta;
   mute_meta<=mute;mute_sync<=mute_meta;
   if(req_sync!=ack_tgl)begin latest_pcm<=audio_payload;ack_tgl<=req_sync;end
  end
 end
 logic [1:0] mdiv;
 logic [5:0] slot;
 logic [15:0] left_shift,right_shift;
 wire [15:0] frame_sample=mute_sync?16'b0:latest_pcm;
 // SCLK reconstructed by Pocket at MCLK/4, 64 bits per stereo frame.
 // Change data on MCLK negedge, then sample at the following SCLK rise.
 // LRCK transitions one SCLK before each channel MSB; remaining bits zero.
 always_ff @(negedge mclk or posedge audio_reset)begin
  if(audio_reset)begin
   mdiv<=0;slot<=0;audio_lrck<=1;audio_dac<=0;
   left_shift<=0;right_shift<=0;
  end else if(warm_req_sync)begin
   // Timed MCLK half-cycle from warm_req_sync, no asynchronous warm clear.
   mdiv<=0;slot<=0;audio_lrck<=1;audio_dac<=0;
   left_shift<=0;right_shift<=0;
  end else begin
   mdiv<=mdiv+1'b1;
   if(mdiv==2'd3)begin
    slot<=slot+1'b1;
    audio_lrck<=slot[5];
    if(slot==0)begin left_shift<=frame_sample;right_shift<=frame_sample;audio_dac<=0;end
    else if(slot>=1&&slot<=16)begin audio_dac<=left_shift[15];left_shift<={left_shift[14:0],1'b0};end
    else if(slot>=33&&slot<=48)begin audio_dac<=right_shift[15];right_shift<={right_shift[14:0],1'b0};end
    else audio_dac<=0;
   end
  end
 end
endmodule
