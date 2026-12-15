// Board-neutral GP2 native boot integration, NOT Pocket APF or a memory PHY.
// Host must issue begin_load only while begin_ready and obey word ready/valid.
// A platform reset or lost SDRAM/PLL epoch discards the stream.
module gp2_pocket_native_boot_p012(
 input wire clk_sys,clk_sdram,pll_locked,platform_reset,host_play_enable,
 output wire hardware_ready,
 input wire [127:0] status,
 input wire [1:0] buttons,
 input wire [15:0] joystick_0,joystick_1,joystick_2,
 input wire begin_load,
 input wire [31:0] asset_bytes,
 input wire in_valid,in_last,abort_load,
 input wire [15:0] in_word,
 output wire begin_ready,in_ready,transfer_complete,transfer_failed,play_ready,
 output wire SDRAM_CKE,SDRAM_nCS,SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE,
 output wire [1:0] SDRAM_BA,
 output wire [12:0] SDRAM_A,
 output wire SDRAM_DQMH,SDRAM_DQML,
 input wire [15:0] SDRAM_DQ_IN,
 output wire [15:0] SDRAM_DQ_OUT,
 output wire SDRAM_DQ_OE,
 output wire video_ce,video_hs,video_vs,video_de,
 output wire [23:0] video_rgb,
 output wire [15:0] audio_l,audio_r,
 output wire [191:0] diag_sys_payload
);
 wire host_ready,game_ready,rom_loaded,load_error,stream_busy;
 wire stream_reset=platform_reset||!host_ready;
 wire ioctl_wait,download,wr;
 wire [15:0] index,dout;
 wire [26:0] addr;
 wire failed,complete;
 wire [23:0] native_rgb;
 wire [15:0] native_audio_l,native_audio_r;
 assign hardware_ready=host_ready&&!platform_reset;
 assign begin_ready=!stream_reset&&!stream_busy&&!failed&&!complete&&!load_error_q;
 assign transfer_complete=complete&&!stream_reset;
 // Game load error is a same-clock, sticky epoch fault. Register it before
 // feeding the APF ingress gates; otherwise ioctl_download -> training
 // error -> APF protocol_ok -> ioctl_download is a combinational loop.
 reg load_error_q=1'b0;
 always @(posedge clk_sys) begin
  if(stream_reset)load_error_q<=1'b0;
  else if(load_error)load_error_q<=1'b1;
 end
 assign transfer_failed=failed||load_error_q;
 // Preserve immediate fail-closed screen/audio response to a raw fault.
 assign play_ready=transfer_complete&&rom_loaded&&game_ready&&!transfer_failed&&!load_error;
 assign video_rgb=(play_ready&&host_play_enable)?native_rgb:24'd0;
 assign audio_l=(play_ready&&host_play_enable)?native_audio_l:16'd0;
 assign audio_r=(play_ready&&host_play_enable)?native_audio_r:16'd0;
 gp2_pocket_rom_stream stream(
  .clk(clk_sys),.reset(stream_reset),.begin_load(begin_load&&begin_ready),.asset_bytes(asset_bytes),
  .in_valid(in_valid),.in_word(in_word),.in_last(in_last),.abort_load(abort_load||load_error_q),
  .in_ready(in_ready),.busy(stream_busy),.complete(complete),.failed(failed),
  .ioctl_wait(ioctl_wait),.ioctl_download(download),.ioctl_wr(wr),
  .ioctl_index(index),.ioctl_dout(dout),.ioctl_addr(addr)
 );
 gp2_pocket_game game(
  .clk_sys(clk_sys),.clk_sdram(clk_sdram),.pll_locked(pll_locked),
  .RESET(platform_reset||!host_play_enable||!transfer_complete||failed||load_error_q||!host_ready),
  .hps_status_raw(status),.buttons(buttons),.joystick_0(joystick_0),
  .joystick_1(joystick_1),.joystick_2(joystick_2),
  .ioctl_download(download),.ioctl_wr(wr),.ioctl_upload(1'b0),
  .ioctl_index(index),.ioctl_dout(dout),.ioctl_addr(addr),
  .ioctl_wait(ioctl_wait),.ioctl_din(),.save_request(),
  .game_ready(game_ready),.rom_loaded(rom_loaded),.load_error(load_error),.host_ready(host_ready),
  .SDRAM_CKE(SDRAM_CKE),.SDRAM_nCS(SDRAM_nCS),.SDRAM_nRAS(SDRAM_nRAS),
  .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_nWE(SDRAM_nWE),.SDRAM_BA(SDRAM_BA),.SDRAM_A(SDRAM_A),
  .SDRAM_DQMH(SDRAM_DQMH),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQ_IN(SDRAM_DQ_IN),
  .SDRAM_DQ_OUT(SDRAM_DQ_OUT),.SDRAM_DQ_OE(SDRAM_DQ_OE),
  .video_ce(video_ce),.video_hs(video_hs),.video_vs(video_vs),.video_de(video_de),
  .video_rgb(native_rgb),.AUDIO_L(native_audio_l),.AUDIO_R(native_audio_r),
  .diag_sys_payload(diag_sys_payload)
 );
endmodule


// P029 passive crash witness. Never drives reset, CPU, memory or video.
module gp2_diag_capture_p029 #(
 parameter integer POLL_CYCLES=9281250 // 74.25MHz -> 125ms
)(
 input wire host_clk,sys_clk,pll_locked,
 input wire [191:0] sys_payload,
 input wire [31:0] host_flags,
 output reg [255:0] snapshot,
 output reg snapshot_valid=1'b0
);
 localparam integer CW=(POLL_CYCLES>1)?$clog2(POLL_CYCLES):1;
 reg [CW-1:0] poll=0;
 wire due=(poll==POLL_CYCLES-1);
 reg req=0,ack=0,pending=0,pending_lost=0,stale=0;
 reg seen_lock=0,pll_lost=0,seen_running=0;
 (* async_reg="true" *) reg [1:0] pll_h=0,pll_s=0;
 (* async_reg="true" *) reg [1:0] ack_h=0,req_s=0;
 (* preserve *) reg [191:0] held=0,host_payload=0;
 // No game/host/PLL reset clears the retained host-side evidence.  On lost
 // SYS clock no new acknowledgement is generated; host flags stay alive.
 // Request/ack state retained across PLL stop; discard any in-flight
 // sample when synchronously observed PLL loss crosses its epoch.
 wire capture_enable=!seen_running||host_flags[7];
 always @(posedge sys_clk) begin
  pll_s<={pll_s[0],pll_locked};
  req_s<={req_s[0],req};
  if(pll_s[1] && req_s[1]!=ack) begin
   held<=sys_payload;
   ack<=req_s[1];
  end
 end
 always @(posedge host_clk) begin
  pll_h<={pll_h[0],pll_locked};
  ack_h<={ack_h[0],ack};
  if(host_flags[7])seen_running<=1'b1;
  if(pll_h[1])seen_lock<=1'b1;
  if(seen_lock&&!pll_h[1]) begin
   pll_lost<=1'b1;stale<=1'b1;
   if(pending)pending_lost<=1'b1;
  end
  if(due)begin
   poll<=0;
   if(pending)stale<=1'b1;
   else if(pll_h[1]&&capture_enable)begin
    req<=~req;pending<=1'b1;pending_lost<=1'b0;
   end
  end else poll<=poll+1'b1;
  if(pending&&ack_h[1]==req)begin
   pending<=1'b0;pending_lost<=1'b0;
   if(!pending_lost&&pll_h[1]&&capture_enable)begin
    host_payload<=held;snapshot_valid<=1'b1;stale<=1'b0;
   end
  end
 end
 // Word0 at lowest bridge address. Word1 live host facts, not a claim of
 // simultaneous time with the last successful held SYS sample.
 // Host flags bit0 normalized to synchronized PLL; high16 accepted KiB.
 always @* snapshot={host_payload,
  host_flags[31:16],snapshot_valid,pll_lost,stale,2'b01,
  host_flags[10:1],pll_h[1],32'h47503244};
endmodule
