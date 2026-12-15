// P012 GP2 Analogue Pocket A/V/input endpoint.
// Native sysclk is 48MHz; APF RGB clock is same plus a 90deg PLL companion.
// See Analogue openFPGA Bus Communication VIDEO/AUDIO/PAD.
// Native 6MHz CE, 390x256 total, 320x240 active (~60.096Hz) unchanged.
module gp2_pocket_av_p012(
 input wire host_clk,clk_sys,reset,video_epoch_reset,
 input wire audio_mclk,audio_locked,
 input wire [31:0] pad1,pad2,
 input wire native_ce,native_hs,native_vs,native_de,
 input wire [23:0] native_rgb,
 input wire [15:0] native_audio_l,native_audio_r,
 output wire [15:0] joystick_0,joystick_1,joystick_2,
 output wire [1:0] buttons,
 output wire [23:0] video_rgb,
 output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_lrck,audio_dac
);
 wire [21:0] pads_sys;
 wire [31:0] pcm_audio;
 wire audio_reset=reset||!audio_locked;
 // Map original B06 MRA controls in their original MiSTer positions:
 // [10] service [9] button3 [8] pause [7] coin [6] start
 // [5] button2 [4] button1 [3:0] up,down,left,right.
 function automatic [10:0] decode_pad(input [31:0] packet);
  begin
   if(packet[31:28]>=4'd1&&packet[31:28]<=4'd3)
    decode_pad={packet[9],packet[6],packet[8],packet[14],packet[15],packet[5:4],{packet[0],packet[1],packet[2],packet[3]}};
   else decode_pad=11'd0;
  end
 endfunction
 // Source packet registered in host clock by APF.
 gp2_pocket_mailbox_p012 #(.W(22)) pads (
  .reset(reset),.src_clk(host_clk),.dst_clk(clk_sys),
  .src_data({decode_pad(pad2),decode_pad(pad1)}),.dst_data(pads_sys)
 );
 assign joystick_0={5'd0,pads_sys[10:0]};
 assign joystick_1={5'd0,pads_sys[21:11]};
 assign joystick_2=16'd0;
 assign buttons=2'd0;
 gp2_pocket_video_p012 vid(
  .clk(clk_sys),.reset(reset),.video_epoch_reset(video_epoch_reset),.native_ce(native_ce),.native_hs(native_hs),
  .native_vs(native_vs),.native_de(native_de),.native_rgb(native_rgb),
  .rgb(video_rgb),.de(video_de),.skip(video_skip),.hs(video_hs),.vs(video_vs)
 );
 // Coherent stereo pair snapshot. Request/acknowledge guarantees the
 // bundled data remains stable while crossing. Both channels latch together.
 gp2_pocket_mailbox_p012 #(.W(32)) audio (
  .reset(audio_reset),.src_clk(clk_sys),.dst_clk(audio_mclk),
  .src_data({native_audio_l,native_audio_r}),.dst_data(pcm_audio)
 );
 gp2_pocket_i2s_p012 i2s(.mclk(audio_mclk),.reset(audio_reset),
  .pcm(pcm_audio),.lrck(audio_lrck),.dac(audio_dac));
endmodule

// Reset both sides from one epoch; release locally and synchronously.
// Each transfer is a held coherent value, not independent bit synchronizers.
module gp2_pocket_mailbox_p012 #(parameter W=32)(
 input wire reset,src_clk,dst_clk,input wire [W-1:0] src_data,
 output reg [W-1:0] dst_data=0
);
 (* ASYNC_REG="TRUE" *) reg [1:0] src_run=0,dst_run=0;
 always @(posedge src_clk or posedge reset) begin
  if(reset)src_run<=0;else src_run<={src_run[0],1'b1};
 end
 always @(posedge dst_clk or posedge reset) begin
  if(reset)dst_run<=0;else dst_run<={dst_run[0],1'b1};
 end
 wire src_reset=!src_run[1],dst_reset=!dst_run[1];
 (* preserve *) reg [W-1:0] held=0,stage=0;
 reg req=0,ack=0,stage_pending=0;
 (* ASYNC_REG="TRUE" *) reg ack_meta=0,ack_sync=0,req_meta=0,req_sync=0;
 always @(posedge src_clk or posedge src_reset)begin
  if(src_reset)begin held<=0;req<=0;ack_meta<=0;ack_sync<=0;end
  else begin
   ack_meta<=ack;ack_sync<=ack_meta;
   if(req==ack_sync&&src_data!=held)begin held<=src_data;req<=~req;end
  end
 end
 always @(posedge dst_clk or posedge dst_reset)begin
  if(dst_reset)begin req_meta<=0;req_sync<=0;ack<=0;stage<=0;stage_pending<=0;dst_data<=0;end
  else begin
   req_meta<=req;req_sync<=req_meta;
   if(stage_pending)begin dst_data<=stage;ack<=req_sync;stage_pending<=0;end
   else if(req_sync!=ack)begin stage<=held;stage_pending<=1;end
  end
 end
endmodule

// APF expects one-clock high HS/VS strobes, not MiSTer sync levels.
// Once a complete native frame marker has arrived, latch only native CE
// samples; keep DE continuously high across skips in the active line.
module gp2_pocket_video_p012(
 input wire clk,reset,video_epoch_reset,native_ce,native_hs,native_vs,native_de,
 input wire [23:0] native_rgb,
 output reg [23:0] rgb=0,
 output reg de=0,output reg skip=0,output reg hs=0,output reg vs=0
);
 (* ASYNC_REG="TRUE" *) reg [1:0] run=0;
 always @(posedge clk or posedge reset)begin
  if(reset)run<=0;else run<={run[0],1'b1};
 end
 wire local_reset=!run[1];
 reg old_hs=0,old_vs=0,primed=0;
 always @(posedge clk or posedge local_reset)begin
  if(local_reset)begin
   old_hs<=0;old_vs<=0;primed<=0;rgb<=0;de<=0;skip<=0;hs<=0;vs<=0;
  end else if(video_epoch_reset)begin
   // Sys-clock epoch reset: abort active line and wait for the next native VS.
   // Do not reset controller mailbox or I2S when host resets game.
   old_hs<=0;old_vs<=0;primed<=0;rgb<=0;de<=0;skip<=0;hs<=0;vs<=0;
  end else begin
   old_hs<=native_hs;old_vs<=native_vs;
   hs<=primed&&native_hs&&!old_hs;
   vs<=native_vs&&!old_vs;
   if(native_vs&&!old_vs)primed<=1;
   if(!primed)begin rgb<=0;de<=0;skip<=0;end
   else if(native_ce)begin
    rgb<=native_de?native_rgb:24'd0;
    de<=native_de;skip<=0;
   end else skip<=de;
  end
 end
endmodule

// I2S stereo, signed 16-bit left/right data, 32 SCLK slots each, 4 MCLK
// per SCLK; LRCK transitions one bit before sample MSB. Source pair is
// captured atomically at left LRCK boundary and held across both channels.
module gp2_pocket_i2s_p012(
 input wire mclk,reset,input wire [31:0] pcm,
 output reg lrck=1,output reg dac=0
);
 (* ASYNC_REG="TRUE" *) reg [1:0] run=0;
 always @(negedge mclk or posedge reset)begin
  if(reset)run<=0;else run<={run[0],1'b1};
 end
 wire local_reset=!run[1];
 reg [7:0] count=0;
 reg [31:0] sample=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk or posedge local_reset)begin
  if(local_reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)
     dac<=count[7]?sample[16-bitnum]:sample[32-bitnum];
    else dac<=0;
   end
  end
 end
endmodule
