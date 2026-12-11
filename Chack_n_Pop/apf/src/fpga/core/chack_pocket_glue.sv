// Modified 2026-12-10 by Javier (RndMnkIII): Exports native video timing for the Analogizer video path. Analogizer support only; core logic unchanged. See Analogizer.md.
// BAZSET APF transport from Toki P024 generic loader, adapted for Chack'n Pop.
// The bridge has no backpressure: excess/malformed writes fail closed.
module chack_pocket_loader #(parameter integer BYTES=77824, AW=10, BYTE_INTERVAL=1)(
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
 // Pocket CRC consumes one bit per system cycle. Only the APF instance
 // uses interval=8; keep the generic transport usable at interval=1.
 localparam integer CIW=(BYTE_INTERVAL<=1)?1:$clog2(BYTE_INTERVAL);
 reg [CIW-1:0] cooldown=0;
 assign byte_wr=download&&have&&!wait_byte&&cooldown==0&&!err2&&!sys_reset_pipe[1];
 always @(posedge sys_clk)
  if(sys_reset_pipe[1])cooldown<=0;
  else if(byte_wr)cooldown<=CIW'(BYTE_INTERVAL-1);
  else if(cooldown!=0)cooldown<=cooldown-1'b1;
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

// 48kHz I2S: 256 MCLK/sample, 32 bits per channel, one-bit I2S delay.
module chack_pocket_i2s(input wire mclk,reset,input wire [15:0] pcm,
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


// Coherent continuously sampled asynchronous mailbox; payload stays fixed until acknowledged.
module chack_pocket_mailbox #(parameter W=32,parameter [W-1:0] INIT=0)(
 input wire src_clk,dst_clk,reset,input wire [W-1:0] src_data,output reg [W-1:0] dst_data=INIT
);
 reg [W-1:0] held=INIT;reg req=0,ack=0;
 (* async_reg="true" *) reg [1:0] req_sync=0,ack_sync=0;
 reg settle=0;
 (* async_reg="true" *) reg [1:0] sr=2'b11,dr=2'b11;
 always @(posedge src_clk or posedge reset)
  if(reset)sr<=2'b11;else sr<={sr[0],1'b0};
 always @(posedge dst_clk or posedge reset)
  if(reset)dr<=2'b11;else dr<={dr[0],1'b0};
 always @(posedge src_clk) if(sr[1]) begin
  held<=INIT;req<=0;ack_sync<=0;
 end else begin
  ack_sync<={ack_sync[0],ack};
  if(req==ack_sync[1])begin held<=src_data;req<=~req;end
 end
 always @(posedge dst_clk) if(dr[1]) begin
  dst_data<=INIT;ack<=0;req_sync<=0;settle<=0;
 end else begin
  req_sync<={req_sync[0],req};
  if(req_sync[1]!=ack)begin
   if(settle)begin dst_data<=held;ack<=req_sync[1];settle<=0;end
   else settle<=1;
  end else settle<=0;
 end
endmodule

// PLL parameter targets only: legal clock realization must be checked by vendor map and STA.
module chack_pocket_clocks(input wire refclk,output wire sys,vid,vid90,aud,locked);
 wire [2:0] clocks;wire [0:0] audio_clk;wire sys_locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(3),
  .output_clock_frequency0("48.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("12.0 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
  .output_clock_frequency2("12.0 MHz"),.phase_shift2("20833 ps"),.duty_cycle2(50),
  .pll_type("General"),.pll_subtype("General"))
 sys_pll(.refclk(refclk),.rst(1'b0),.outclk(clocks),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(1),
  .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General"))
 aud_pll(.refclk(refclk),.rst(1'b0),.outclk(audio_clk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign {vid90,vid,sys}=clocks;assign aud=audio_clk[0];assign locked=sys_locked&&aud_locked;
endmodule

// APF one-shot native sync and skip adapter (related-clock domain).
module chack_pocket_video(
 input wire sys_clk,video_clk,ce_pixel,game_reset,input wire de,
 input wire [8:0] x,input wire [7:0] y,input wire [23:0] rgb,
 output reg [23:0] video_rgb=0,output reg video_de=0,
 output reg video_skip=0,output reg video_hs=0,output reg video_vs=0
);
 reg [23:0] held_rgb=0;reg held_de=0,held_hs=0,held_vs=0,pixel_toggle=0,seen=0;
 always @(posedge sys_clk)if(ce_pixel)begin
  held_rgb<=game_reset?24'd0:rgb;held_de<=de;
  held_hs<=x==9'd272;held_vs<=x==9'd260&&y==8'd248;pixel_toggle<=~pixel_toggle;
 end
 always @(posedge video_clk)begin
  video_hs<=0;video_vs<=0;
  if(seen!=pixel_toggle)begin
   seen<=pixel_toggle;video_rgb<=held_de?held_rgb:0;video_de<=held_de;video_skip<=0;
   video_hs<=held_hs;video_vs<=held_vs;
  end else video_skip<=video_de;
 end
endmodule

module chack_pocket_glue(
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,output wire [31:0] debug_data,dip_read_data,
 output wire [23:0] video_rgb,output wire video_rgb_clock,video_rgb_clock_90,
 output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_mclk,audio_lrck,audio_dac,
 // Analogizer export: native raster in sys_clk (48 MHz), 6 MHz pixel enable.
 output wire ana_clk,ana_locked,ana_ce,ana_hs,ana_vs,ana_hblank,ana_vblank,
 output wire [23:0] ana_rgb
);
 localparam integer ROM_BYTES=77824;
 wire sys_clk,locked;
 chack_pocket_clocks clocks(.refclk(host_clk),.sys(sys_clk),.vid(video_rgb_clock),.vid90(video_rgb_clock_90),.aud(audio_mclk),.locked(locked));
 (* async_reg="true" *) reg [1:0] host_lock=0,host_run=0;
 always @(posedge host_clk or negedge locked)
  if(!locked)host_lock<=0;else host_lock<={host_lock[0],1'b1};
 reg ever_locked=0,lock_fault=0;
 always @(posedge host_clk)begin
  if(host_lock[1])ever_locked<=1;
  if(ever_locked&&!host_lock[1])lock_fault<=1;
 end
 wire run_authorized=locked&&host_reset_n&&setup_done&&!lock_fault;
 always @(posedge sys_clk or negedge run_authorized)
  if(!run_authorized)host_run<=0;else host_run<={host_run[0],1'b1};
 wire board_loader_init;
 (* async_reg="true" *) reg [1:0] board_por_h=0;
 always @(posedge host_clk)board_por_h<={board_por_h[0],!board_loader_init};
 assign boot_done=host_lock[1]&&board_por_h[1]&&!lock_fault;
 reg admitted=0;
 assign slot_ack=slot_req;
 assign slot_ok=slot_req && boot_done && !host_reset_n && !error && !admitted && slot_id==16'd0 && slot_size==ROM_BYTES;
 always @(posedge host_clk)begin
  if(slot_req&&slot_ok) admitted<=1;
 end
 wire transfer_wr,download,ioctl_wr,drained,load_error;
 wire [26:0] ioctl_addr;wire [7:0] ioctl_dout;
 assign transfer_wr=bridge_wr&&admitted&&!lock_fault;
 chack_pocket_loader #(.BYTES(ROM_BYTES),.AW(4),.BYTE_INTERVAL(8)) loader(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(!locked),.addr(bridge_addr),.data(bridge_data),
  .wr(transfer_wr),.complete(allcomplete&&admitted),.wait_byte(1'b0),
  .download(download),.byte_wr(ioctl_wr),.byte_addr(ioctl_addr),.byte_data(ioctl_dout),
  .host_error(load_error),.drained(drained));
 function automatic [31:0] map_pad(input [31:0] p);
  reg [31:0] j;
  begin
   j=0;
   if(p[31:28]>=1&&p[31:28]<=3)begin
    j[3:0]={p[0],p[1],p[2],p[3]};j[4]=p[4];j[5]=p[5];j[6]=p[15];j[8]=p[14];j[9]=p[6];j[10]=p[9];
   end
   map_pad=j;
  end
 endfunction
 wire [31:0] m1=map_pad(pad1),m2=map_pad(pad2);
 wire [22:0] pad_sys;
 chack_pocket_mailbox #(.W(23)) pads(.src_clk(host_clk),.dst_clk(sys_clk),.reset(!locked||lock_fault),
  .src_data({in_menu,m2[10:0],m1[10:0]}),.dst_data(pad_sys));
 wire [31:0] joy1={21'd0,pad_sys[10:0]},joy2={21'd0,pad_sys[21:11]};
 wire [23:0] dip_host,dip_sys;
 chack_pocket_dips dips(.clk(host_clk),.addr(bridge_addr),.wr(bridge_wr&&!lock_fault),.data(bridge_data),.banks(dip_host),.rd_data(dip_read_data));
 chack_pocket_mailbox #(.W(24),.INIT(24'h7d4f00)) dip_mail(.src_clk(host_clk),.dst_clk(sys_clk),.reset(!locked||lock_fault),
  .src_data(dip_host),.dst_data(dip_sys));
 wire [7:0] p1,p2,sys_in;
 chack_input_mapper inputs(.joystick_0(joy1),.joystick_1(joy2),.p1_n(p1),.p2_n(p2),.system_n(sys_in));
 reg pause_edge=0,paused=0;
 always @(posedge sys_clk)begin
  pause_edge<=joy1[10]|joy2[10];
  if(!host_run[1])paused<=0;
  else if(!pause_edge&&(joy1[10]|joy2[10]))paused<=~paused;
 end
 wire ready,reject,game_reset,ce_pixel,de,hs,vs;
 wire [8:0] x;wire [7:0] y;wire [11:0] audio;wire [9:0] palette_index;
 wire [16:0] rom_loaded_count;
 wire [7:0] red,green,blue;
 chack_game_board #(.POCKET_AUDIO_PIPELINE(1)) game(
  .clk_sys(sys_clk),.reset_user(!host_run[1]),
  .pause_game(paused||pad_sys[22]),.hs_hold(1'b0),.hs_ram_addr(11'd0),.hs_ram_wr(1'b0),.hs_ram_wdata(8'd0),
  .ioctl_download(download),.ioctl_index(16'd0),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),
  .joy_p1(p1),.joy_p2(p2),.joy_system(sys_in),.dswa(dip_sys[7:0]),.dswb(dip_sys[15:8]),.dswc(dip_sys[23:16]),
  .ce_pixel(ce_pixel),.video_de(de),.video_hs(hs),.video_vs(vs),.raster_hpos(x),.raster_vpos(y),
  .audio_mono(audio),.game_palette_index(palette_index),
  .rom_ready(ready),.rom_reject(reject),.game_reset(game_reset),.rom_loaded_count(rom_loaded_count),.loader_initializing(board_loader_init));
 chack_live_palette pal(.clk_sys(sys_clk),.ioctl_download(download),.ioctl_index(16'd0),
  .ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),.palette_index(palette_index),
  .red(red),.green(green),.blue(blue));
 (* async_reg="true" *) reg [1:0] ready_h=0,reject_h=0;
 always @(posedge host_clk)begin ready_h<={ready_h[0],ready&&drained};reject_h<={reject_h[0],reject};end
 assign setup_done=boot_done&&ready_h[1]&&!load_error&&!reject_h[1];
 assign error=lock_fault||load_error||reject_h[1];
 assign debug_data={27'd0,lock_fault,admitted,error,setup_done,boot_done};
 chack_pocket_video vid(.sys_clk(sys_clk),.video_clk(video_rgb_clock),.ce_pixel(ce_pixel),.game_reset(game_reset),
  .de(de),.x(x),.y(y),.rgb({red,green,blue}),.video_rgb(video_rgb),.video_de(video_de),
  .video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 // Analogizer export only. Blanks split chack_native_timing's own
 // de=(hpos<256 && vpos>=16 && vpos<240) into its horizontal and vertical
 // terms; sync/RGB are the board's native signals, as sampled by the Pocket path.
 assign ana_clk=sys_clk;
 assign ana_locked=locked;
 assign ana_ce=ce_pixel;
 assign ana_hs=hs;
 assign ana_vs=vs;
 assign ana_hblank=(x>=9'd256);
 assign ana_vblank=(y<8'd16)||(y>=8'd240);
 assign ana_rgb=game_reset?24'd0:{red,green,blue};
 // First-pass unsigned-to-positive signed amplitude mapping, never wrap sign.
 // Real PCM capture, gain and DC validation remain mandatory.
 wire [15:0] aud_pcm;
 chack_pocket_mailbox #(.W(16)) audio_mail(.src_clk(sys_clk),.dst_clk(audio_mclk),.reset(!locked||lock_fault),
  .src_data((game_reset||paused||pad_sys[22])?16'd0:{1'b0,audio,3'd0}),.dst_data(aud_pcm));
 (* async_reg="true" *) reg [1:0] audio_run=0;
 wire audio_allowed=locked&&!lock_fault;
 always @(posedge audio_mclk or negedge audio_allowed) if(!audio_allowed)audio_run<=0;else audio_run<={audio_run[0],1'b1};
 chack_pocket_i2s audio_ser(.mclk(audio_mclk),.reset(!audio_run[1]),.pcm(aud_pcm),.lrck(audio_lrck),.dac(audio_dac));
endmodule

// Exact MRA DIP mapping: full-value validation, no overlapping bridge writes.
module chack_pocket_dips(input wire clk,wr,input wire [31:0] addr,data,
 output reg [23:0] banks=24'h7d4f00, output reg [31:0] rd_data);
 always @(posedge clk) if(wr) case(addr)
   32'h11000000: if(data<32'd16)banks[3:0]<=data[3:0];
   32'h11000004: if(data<32'd16)banks[7:4]<=data[3:0];
   32'h11000008: if(data<32'd4)banks[9:8]<=data[1:0];
   32'h1100000c: if(data<32'd2)banks[10:10]<=data[0:0];
   32'h11000010: if(data<32'd4)banks[12:11]<=data[1:0];
   32'h11000014: if(data<32'd2)banks[13:13]<=data[0:0];
   32'h11000018: if(data<32'd2)banks[14:14]<=data[0:0];
   32'h1100001c: if(data<32'd2)banks[15:15]<=data[0:0];
   32'h11000020: if(data<32'd2)banks[16:16]<=data[0:0];
   32'h11000024: if(data<32'd2)banks[17:17]<=data[0:0];
   32'h11000028: if(data<32'd2)banks[18:18]<=data[0:0];
   32'h1100002c: if(data<32'd2)banks[19:19]<=data[0:0];
   32'h11000030: if(data<32'd2)banks[20:20]<=data[0:0];
   32'h11000034: if(data<32'd2)banks[21:21]<=data[0:0];
   32'h11000038: if(data<32'd2)banks[22:22]<=data[0:0];
   32'h1100003c: if(data<32'd2)banks[23:23]<=data[0:0];
   default: ;
 endcase
 always @* case(addr)
   32'h11000000: rd_data={ 28'd0,banks[3:0] };
   32'h11000004: rd_data={ 28'd0,banks[7:4] };
   32'h11000008: rd_data={ 30'd0,banks[9:8] };
   32'h1100000c: rd_data={ 31'd0,banks[10:10] };
   32'h11000010: rd_data={ 30'd0,banks[12:11] };
   32'h11000014: rd_data={ 31'd0,banks[13:13] };
   32'h11000018: rd_data={ 31'd0,banks[14:14] };
   32'h1100001c: rd_data={ 31'd0,banks[15:15] };
   32'h11000020: rd_data={ 31'd0,banks[16:16] };
   32'h11000024: rd_data={ 31'd0,banks[17:17] };
   32'h11000028: rd_data={ 31'd0,banks[18:18] };
   32'h1100002c: rd_data={ 31'd0,banks[19:19] };
   32'h11000030: rd_data={ 31'd0,banks[20:20] };
   32'h11000034: rd_data={ 31'd0,banks[21:21] };
   32'h11000038: rd_data={ 31'd0,banks[22:22] };
   32'h1100003c: rd_data={ 31'd0,banks[23:23] };
   default: rd_data=0;
 endcase
endmodule
