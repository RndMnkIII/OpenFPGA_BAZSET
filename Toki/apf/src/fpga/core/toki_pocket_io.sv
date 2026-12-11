// Modified 2026-12-10 by Javier (RndMnkIII): Exports video signals for the Analogizer video path. Analogizer support only; core logic unchanged. See Analogizer.md.
// BAZSET Pocket P001: APF bus-to-existing Toki loader, native scaler and I2S.
// The bridge has no backpressure: excess/malformed writes fail closed.
module toki_pocket_loader #(parameter integer BYTES=2949632, AW=10)(
 input wire host_clk, sys_clk, reset,
 input wire [31:0] addr, data, input wire wr, complete,
 input wire wait_byte,
 output reg download=0, output wire byte_wr,
 output wire [26:0] byte_addr, output wire [7:0] byte_data,
 output reg host_error=0, output wire drained
);
 // Async assertion reaches even a stopped clock; release needs two local edges.
 (* async_reg="true" *) reg [1:0] host_reset_pipe=2'b11,sys_reset_pipe=2'b11;
 always @(posedge host_clk or posedge reset)
  if(reset)host_reset_pipe<=2'b11;else host_reset_pipe<={host_reset_pipe[0],1'b0};
 always @(posedge sys_clk or posedge reset)
  if(reset)sys_reset_pipe<=2'b11;else sys_reset_pipe<={sys_reset_pipe[0],1'b0};
 localparam DEPTH=1<<AW;
 reg [31:0] fifo[0:DEPTH-1];
 reg [AW:0] wp=0,rp=0,wg=0,rg=0;
 (* async_reg="true" *) reg [AW:0] r1=0,r2=0,w1=0,w2=0;
 wire [AW:0] wn=wp+1'b1,rn=rp+1'b1;
 wire [AW:0] wgn=(wn>>1)^wn,rgn=(rn>>1)^rn;
 wire full=(wgn=={~r2[AW:AW-1],r2[AW-2:0]});
 wire empty=(rg==w2);
 // P021: bounded counters, exact zero-extended host address check.
 localparam integer BCW=$clog2(BYTES+4);
 reg [BCW-1:0] next_addr=0,byte_count=0;
 assign byte_addr={{(27-BCW){1'b0}},byte_count};
 reg finish=0;
 wire push=wr && addr<32'h01000000;
 always @(posedge host_clk) begin
  if(host_reset_pipe[1]) begin wp<=0;wg<=0;r1<=0;r2<=0;next_addr<=0;finish<=0;host_error<=0;end
  else begin
   r1<=rg;r2<=r1;
   if(push) begin
    if(full||finish||addr!={{(32-BCW){1'b0}},next_addr}||addr>=BYTES||addr[1:0]!=0)host_error<=1;
    else begin fifo[wp[AW-1:0]]<=data;wp<=wn;wg<=wgn;next_addr<=next_addr+BCW'(4);end
   end
   if(complete) begin finish<=1;if(next_addr!=BCW'(BYTES))host_error<=1;end
  end
 end
 (* async_reg="true" *) reg fin1=0,fin2=0,err1=0,err2=0;
 reg [31:0] word_data=0;
 reg have=0, closed=0;
 reg [1:0] lane=0;
 assign byte_data=word_data[31:24];
 assign byte_wr=download&&have&&!wait_byte&&!err2&&!sys_reset_pipe[1];
 assign drained=closed&&!err2&&!sys_reset_pipe[1];
 always @(posedge sys_clk) begin
  if(sys_reset_pipe[1]) begin
   rp<=0;rg<=0;w1<=0;w2<=0;fin1<=0;fin2<=0;err1<=0;err2<=0;
   byte_count<=0;word_data<=0;have<=0;closed<=0;lane<=0;download<=0;
  end else begin
   w1<=wg;w2<=w1;fin1<=finish;fin2<=fin1;err1<=host_error;err2<=err1;
   if(err2) begin download<=0;have<=0;closed<=1;end
   else if(!closed)begin
    if(!empty&&!have)begin
     word_data<=fifo[rp[AW-1:0]];rp<=rn;rg<=rgn;have<=1;lane<=0;download<=1;
    end
    if(byte_wr)begin
     word_data<=word_data<<8;byte_count<=byte_count+1'b1;lane<=lane+1'b1;
     if(lane==3)have<=0;
    end
    if(fin2&&empty&&!have&&byte_count==BCW'(BYTES))begin download<=0;closed<=1;end
   end
  end
 end
endmodule

// 12MHz APF video port, 6MHz native pixels (one valid pixel and one skip).
// The input pixel bundle is registered in the related 60MHz PLL domain
// and held for 10 cycles; use the event toggle to avoid duplicate pixels.
module toki_pocket_video(
 input wire clk, reset, pixel_toggle, input wire [8:0] x,y,
 input wire [23:0] rgb_in,input wire de_in,
 output reg [23:0] rgb=0, output reg de=0,output reg skip=0,output reg hs=0,output reg vs=0
);
 reg seen=0;
 always @(posedge clk)begin
  if(reset)begin seen<=pixel_toggle;rgb<=0;de<=0;skip<=0;hs<=0;vs<=0;end
  else begin
   hs<=0;vs<=0;
   if(seen!=pixel_toggle)begin
    seen<=pixel_toggle;de<=de_in;skip<=0;rgb<=de_in?rgb_in:24'd0;
    hs<=x==380;vs<=x==370&&y==257;
   end else skip<=de;
  end
 end
endmodule

// 48kHz I2S: 256 MCLK/sample, 32 bits per channel, one-bit I2S delay.
module toki_pocket_i2s(input wire mclk,reset,input wire [15:0] pcm,
 output reg lrck=1, output reg dac=0);
 reg [7:0] count=0;
 reg [15:0] sample=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk)begin
  if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)dac<=sample[16-bitnum];
    else dac<=0;
   end
  end
 end
endmodule

// P004: APF pad words are updated in host_clk. Register type validation
// before crossing; reuse T932's acknowledged coherent-word boundary.
module toki_pocket_pad(input wire host_clk,sys_clk,input wire [31:0] packet,
 output wire [31:0] joy);
 reg [8:0] decoded=0;
 wire [8:0] coherent;
 always @(posedge host_clk)begin
  if(packet[31:28]>=1&&packet[31:28]<=3)
   decoded<={packet[9],packet[14],packet[15],packet[5],packet[4],
             packet[0],packet[1],packet[2],packet[3]};
  else decoded<=0;
 end
 toki_core_pcm_cdc_T932 #(.W(9)) boundary(
  .src_clk(host_clk),.dst_clk(sys_clk),.src_data(decoded),.dst_data(coherent));
 assign joy={23'b0,coherent};
endmodule

// P007: APF Interact register bank, independent of one-shot ROM slot.
module toki_pocket_options(
 input wire host_clk,sys_clk, input wire [31:0] addr,data,input wire wr,
 input wire menu_write, input wire [31:0] menu_addr,menu_data,
 output reg [31:0] rd_data,output reg [127:0] legacy_status,output wire game_reset,
 output wire [59:0] menu_values
);
 reg [25:0] host_opts=0;
 // Ordered by APF register offset. Pad each native setting to one nibble.
 assign menu_values={
  host_opts[24:21],{3'd0,host_opts[20]},{2'd0,host_opts[19:18]},
  {3'd0,host_opts[17]},{3'd0,host_opts[16]},{3'd0,host_opts[15]},
  {3'd0,host_opts[14]},{3'd0,host_opts[13]},{3'd0,host_opts[12]},
  {3'd0,host_opts[11]},{3'd0,host_opts[10]},{1'd0,host_opts[9:7]},
  {3'd0,host_opts[6]},{1'd0,host_opts[5:3]},{1'd0,host_opts[2:0]}
 };
 wire [25:0] sys_opts;
 wire [31:0] write_addr=wr?addr:menu_addr;
 wire [31:0] write_data=wr?data:menu_data;
 always @(posedge host_clk)if(wr || menu_write)case(write_addr)
  32'h11000000: if(write_data<=32'd7)host_opts[2:0]<=write_data[2:0]; // Autofire
  32'h11000004: if(write_data<=32'd6)host_opts[5:3]<=write_data[2:0]; // Always Have Weapon
  32'h11000008: if(write_data<=32'd1)host_opts[6]<=write_data[0]; // Infinite Lives (PCB)
  32'h1100000c: if(write_data<=32'd5)host_opts[9:7]<=write_data[2:0]; // Starting Level
  32'h11000010: if(write_data<=32'd1)host_opts[10]<=write_data[0]; // Sneakers
  32'h11000014: if(write_data<=32'd1)host_opts[11]<=write_data[0]; // Helmet
  32'h11000018: if(write_data<=32'd1)host_opts[12]<=write_data[0]; // Invincibility (No Pits)
  32'h1100001c: if(write_data<=32'd1)host_opts[13]<=write_data[0]; // Freeze Stage Timer
  32'h11000020: if(write_data<=32'd1)host_opts[14]<=write_data[0]; // Disable Flying Skulls
  32'h11000024: if(write_data<=32'd1)host_opts[15]<=write_data[0]; // Early Toki
  32'h11000028: if(write_data<=32'd1)host_opts[16]<=write_data[0]; // Title Screen
  32'h1100002c: if(write_data<=32'd1)host_opts[17]<=write_data[0]; // Weight Artwork
  32'h11000030: if(write_data<=32'd2)host_opts[19:18]<=write_data[1:0]; // Ice Platform
  32'h11000034: if(write_data<=32'd1)host_opts[20]<=write_data[0]; // Blastums Attacks
  32'h11000038: if(write_data<=32'd8)host_opts[24:21]<=write_data[3:0]; // Victory Animations
  32'h1100003c: if(write_data==32'd1)host_opts[25]<=~host_opts[25];
  default:;
 endcase
 always_comb begin
  rd_data=0;
  case(addr)
   32'h11000000: rd_data={{29{1'b0}},host_opts[2:0]};
   32'h11000004: rd_data={{29{1'b0}},host_opts[5:3]};
   32'h11000008: rd_data={{31{1'b0}},host_opts[6]};
   32'h1100000c: rd_data={{29{1'b0}},host_opts[9:7]};
   32'h11000010: rd_data={{31{1'b0}},host_opts[10]};
   32'h11000014: rd_data={{31{1'b0}},host_opts[11]};
   32'h11000018: rd_data={{31{1'b0}},host_opts[12]};
   32'h1100001c: rd_data={{31{1'b0}},host_opts[13]};
   32'h11000020: rd_data={{31{1'b0}},host_opts[14]};
   32'h11000024: rd_data={{31{1'b0}},host_opts[15]};
   32'h11000028: rd_data={{31{1'b0}},host_opts[16]};
   32'h1100002c: rd_data={{31{1'b0}},host_opts[17]};
   32'h11000030: rd_data={{30{1'b0}},host_opts[19:18]};
   32'h11000034: rd_data={{31{1'b0}},host_opts[20]};
   32'h11000038: rd_data={{28{1'b0}},host_opts[24:21]};
   default:;
  endcase
 end
 // Coherent snapshot, independent of the game reset / ROM loader.
 toki_core_pcm_cdc_T932 #(.W(26)) boundary(
  .src_clk(host_clk),.dst_clk(sys_clk),.src_data(host_opts),.dst_data(sys_opts));
 always_comb begin
  legacy_status=0;
  legacy_status[67:65]=sys_opts[2:0];
  legacy_status[71:69]=sys_opts[5:3];
  legacy_status[57]=sys_opts[6];
  legacy_status[95:93]=sys_opts[9:7];
  legacy_status[96]=sys_opts[10];
  legacy_status[97]=sys_opts[11];
  legacy_status[76]=sys_opts[12];
  legacy_status[77]=sys_opts[13];
  legacy_status[78]=sys_opts[14];
  legacy_status[81]=sys_opts[15];
  legacy_status[79]=sys_opts[16];
  legacy_status[100]=sys_opts[17];
  legacy_status[104:103]=sys_opts[19:18];
  legacy_status[105]=sys_opts[20];
  legacy_status[75:72]=sys_opts[24:21];
 end
 // APF action, not a persistent setting. Hold game reset for ~1 ms at 60 MHz.
 reg reset_seen=0;
 reg [15:0] reset_timer=0;
 always @(posedge sys_clk)begin
  if(reset_seen!=sys_opts[25])begin reset_seen<=sys_opts[25];reset_timer<=16'hffff;end
  else if(reset_timer!=0)reset_timer<=reset_timer-1'b1;
 end
 assign game_reset=|reset_timer;
endmodule

module toki_pocket_io(
 output wire [16:0] sram_a, inout wire [15:0] sram_dq, output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,
 input wire bridge_wr,allcomplete,option_wr,input wire [31:0] pad1,pad2,
 output wire [31:0] option_read,output wire score_file_ready,
 input wire score_load_req,input wire [31:0] score_load_size,output wire score_load_ok,
 input wire score_read_req,output wire score_read_ok,score_read_ack,
 input wire score_allcomplete,score_bridge_wr,output wire [31:0] score_bridge_read,

 output wire boot_done,setup_done,error,output wire [31:0] debug_data,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [23:0] video_rgb,output wire video_rgb_clock,video_rgb_clock_90,
 output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_mclk,audio_lrck,audio_dac,
 // Analogizer export: native raster in the game clock (60 MHz).
 output wire ana_clk,ana_locked,ana_ce,ana_hs,ana_vs,ana_hblank,ana_vblank,
 output wire [23:0] ana_rgb
);
 wire sysclk,locked,game_ready,game_error,download,byte_wr,byte_wait,drained,host_error;
 wire [26:0] byte_addr;wire [7:0] byte_data;
 wire px_toggle,px_de;wire [8:0] px_x,px_y;wire [23:0] px_rgb;wire [15:0] audio;
 wire audio_lock;
 mf_pllbase audpll(.refclk(host_clk),.rst(1'b0),.outclk_0(audio_mclk),.locked(audio_lock));
 (* async_reg="true" *) reg [1:0] lock_h=0, audio_lock_h=0, ready_h=0, err_h=0, reset_s=0;
 reg [17:0] settle=0;
 always @(posedge host_clk)begin
  lock_h<={lock_h[0],locked};
  audio_lock_h<={audio_lock_h[0],audio_lock};
  ready_h<={ready_h[0],game_ready&&drained};
  err_h<={err_h[0],game_error};
  if(!lock_h[1]||!audio_lock_h[1])settle<=0;else if(!(&settle))settle<=settle+1'b1;
 end
 assign boot_done=&settle;
 assign error=host_error||err_h[1];
 assign setup_done=boot_done&&ready_h[1]&&!error;
 // The loader counter belongs to sysclk. Publish a coherent,
 // acknowledged snapshot to the host instead of a live asynchronous bus.
 wire [23:0] debug_addr_host;
 toki_core_pcm_cdc_T932 #(.W(24)) debug_addr_link(
  .src_clk(sysclk),.dst_clk(host_clk),.src_data(byte_addr[23:0]),.dst_data(debug_addr_host));
 assign debug_data={debug_addr_host,4'b0,setup_done,boot_done,error,host_reset_n};
 always @(posedge sysclk)reset_s<={reset_s[0],host_reset_n&&!error};
 wire score_button;

 wire [31:0] normal_option_read,score_status;
 assign score_file_ready=score_status[0];
 assign option_read=bridge_addr==32'h11000040 ? score_status:normal_option_read;
 wire score_save,score_pending,score_restore_valid,score_snapshot_valid,score_completed,score_restored,score_known,score_japan,score_failed;
 wire [7:0] score_restore_index,score_restore_byte,score_snap_index,score_snap_byte;
 toki_pocket_score_runtime scores(
 .hc(host_clk),.sc(sysclk),.host_running(host_reset_n),.game_ready(game_ready),.region_known(score_known),.japan(score_japan),
 .load_req(score_load_req),.load_size(score_load_size),.load_ok(score_load_ok),
 .read_req(score_read_req),.read_ok(score_read_ok),.read_ack(score_read_ack),.allcomplete(score_allcomplete),
 .bridge_wr(score_bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),.bridge_read(score_bridge_read),
 .save_request(score_button||(option_wr&&bridge_addr==32'h11000040&&bridge_data==1)),.save_pulse(score_save),
 .restore_index(score_restore_index),.restore_byte(score_restore_byte),.restore_valid(score_restore_valid),
 .snapshot_index(score_snap_index),.snapshot_byte(score_snap_byte),.snapshot_valid(score_snapshot_valid),
 .snapshot_completed(score_completed),.game_failed(score_failed),.pending(score_pending),.status(score_status));
 wire [127:0] option_status;wire option_reset;
 wire menu_write,menu_pause,menu_block,manual_toggle;
 wire [31:0] menu_addr,menu_data;
 wire [1:0] menu_page;
 wire [2:0] menu_row;
 wire [59:0] menu_values;
 toki_pocket_menu settings(
  .clk(host_clk),.enabled(setup_done&&host_reset_n),.packet(pad1),.values(menu_values),
  .write_ready(!option_wr),.write_pending(menu_write),.write_addr(menu_addr),.write_data(menu_data),
  .save(score_button),.manual_toggle(manual_toggle),.pause(menu_pause),
  .block_player_one(menu_block),.page(menu_page),.row(menu_row));
 wire use_menu_write=menu_write&&!option_wr;
 toki_pocket_options options(
  .host_clk(host_clk),.sys_clk(sysclk),.addr(bridge_addr),.data(bridge_data),.wr(option_wr),
  .menu_write(use_menu_write),.menu_addr(menu_addr),.menu_data(menu_data),
  .rd_data(normal_option_read),.legacy_status(option_status),.game_reset(option_reset),.menu_values(menu_values));
 wire [127:0] status=option_status|{127'b0,(!reset_s[1]||option_reset)};
 (* async_reg="true" *) reg [1:0] pause_sys=0, block_sys=0, manual_sys=0;
 reg manual_prev=0;
 always @(posedge sysclk) begin
  pause_sys<={pause_sys[0],menu_pause};
  block_sys<={block_sys[0],menu_block};
  manual_sys<={manual_sys[0],manual_toggle};
  manual_prev<=manual_sys[1];
 end
 wire manual_press=manual_sys[1]^manual_prev;
 wire [64:0] video_menu_state;
 toki_core_pcm_cdc_T932 #(.W(65)) menu_video_cdc(
  .src_clk(host_clk),.dst_clk(video_rgb_clock),
  .src_data({menu_page,menu_row,menu_values}),.dst_data(video_menu_state));
 wire [31:0] j1,j2;
 toki_pocket_pad pad_p1(.host_clk(host_clk),.sys_clk(sysclk),.packet(pad1),.joy(j1));
 toki_pocket_pad pad_p2(.host_clk(host_clk),.sys_clk(sysclk),.packet(pad2),.joy(j2));
 toki_pocket_loader loader(.host_clk(host_clk),.sys_clk(sysclk),.reset(!locked),
  .addr(bridge_addr),.data(bridge_data),.wr(bridge_wr),.complete(allcomplete),
  .wait_byte(byte_wait),.download(download),.byte_wr(byte_wr),.byte_addr(byte_addr),.byte_data(byte_data),
  .host_error(host_error),.drained(drained));
 toki_pocket_game game(
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
  .CLK_50M(host_clk),.RESET(1'b0),.CLK_AUDIO(audio_mclk),
  .pocket_status(status),.pocket_menu_pause(pause_sys[1]),
  .pocket_joy1({23'd0,manual_press,block_sys[1]?8'd0:j1[7:0]}),
  .pocket_joy2(pause_sys[1]?32'd0:j2),
  .pocket_download(download),.pocket_wr(byte_wr),.pocket_addr(byte_addr),.pocket_data(byte_data),
  .pocket_wait(byte_wait),.pocket_ready(game_ready),.pocket_error(game_error),
  .pocket_locked(locked),.pocket_sysclk(sysclk),.pocket_vidclk(video_rgb_clock),.pocket_vidclk90(video_rgb_clock_90),
  .pocket_pixel_toggle(px_toggle),.pocket_x(px_x),.pocket_y(px_y),.pocket_rgb(px_rgb),.pocket_de(px_de),
  .pocket_ana_ce(ana_ce),.pocket_ana_hs(ana_hs),.pocket_ana_vs(ana_vs),
  .pocket_ana_hblank(ana_hblank),.pocket_ana_vblank(ana_vblank),.pocket_ana_rgb(ana_rgb),
  .SDRAM_A(dram_a),.SDRAM_BA(dram_ba),.SDRAM_DQ(dram_dq),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),
  .SDRAM_CLK(dram_clk),.SDRAM_CKE(dram_cke),.SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_nWE(dram_we_n),
  .AUDIO_L(audio),.DDRAM_BUSY(1'b1),.DDRAM_DOUT_READY(1'b0),.DDRAM_DOUT(64'b0),
  .OSD_STATUS(1'b0),.HDMI_WIDTH(12'd0),.HDMI_HEIGHT(12'd0),.LFB_FMT(6'd0),.LFB_BASE(32'd0),
  .LFB_WIDTH(12'd0),.LFB_HEIGHT(12'd0),.LFB_STRIDE(14'd0),
  .SD_MISO(1'b0),.SD_CD(1'b0),.UART_CTS(1'b0),.UART_RXD(1'b0),.UART_DSR(1'b0),.USER_IN(7'd0),
  .pocket_score_save(score_save),.pocket_score_pending(score_pending),.pocket_score_restore_valid(score_restore_valid),
  .pocket_score_restore_byte(score_restore_byte),.pocket_score_snapshot_index(score_snap_index),
  .pocket_score_restore_index(score_restore_index),.pocket_score_snapshot_byte(score_snap_byte),
  .pocket_score_snapshot_valid(score_snapshot_valid),.pocket_score_completed(score_completed),.pocket_score_restored(score_restored),
  .pocket_score_region_known(score_known),.pocket_score_japan(score_japan),.pocket_score_failed(score_failed),
  .T895_HOST_AUDIO(8'd0),.T896_AUDIO_OBSERVE(32'd0));
 assign ana_clk=sysclk;
 assign ana_locked=locked;
 wire [23:0] menu_rgb;
 toki_pocket_menu_video menu_osd(
  .clk(video_rgb_clock),.pixel_toggle(px_toggle),.de(px_de),.x(px_x),.y(px_y),
  .game_rgb(px_rgb),.state(video_menu_state),.rgb(menu_rgb));
 toki_pocket_video vid(.clk(video_rgb_clock),.reset(!locked),.pixel_toggle(px_toggle),
  .x(px_x),.y(px_y),.rgb_in(menu_rgb),.de_in(px_de),.rgb(video_rgb),.de(video_de),.skip(video_skip),
  .hs(video_hs),.vs(video_vs));
 // PLL lock assertion may not be synchronous to the audio clock.
 (* async_reg="true" *) reg [1:0] audio_run=0;
 always @(posedge audio_mclk or negedge audio_lock)
  if(!audio_lock)audio_run<=0;else audio_run<={audio_run[0],1'b1};
 toki_pocket_i2s aud(.mclk(audio_mclk),.reset(!audio_run[1]),.pcm(audio),.lrck(audio_lrck),.dac(audio_dac));
endmodule

// Pocket P003 one-shot boot asset admission. APF publishes request fields
// with its request strobe; acknowledging before that strobe reads stale IDs.
module toki_pocket_slot_guard #(parameter integer BYTES=2949632)(
 input wire clk,boot_ready,host_running,failed,
 input wire request,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire ack,ok,output reg admitted=0
);
 assign ack=request;
 assign ok=request&&boot_ready&&!host_running&&!failed&&!admitted&&slot_id==0&&slot_size==BYTES;
 always @(posedge clk)if(ack&&ok)admitted<=1;
endmodule
