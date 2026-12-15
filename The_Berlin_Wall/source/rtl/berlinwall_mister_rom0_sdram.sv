// SPDX-License-Identifier: GPL-3.0-only
// Kaneko BW002 — actual MiSTer HPS ROM0 (0x620000 bytes) to SDRAM and
// original-game 64-bit burst read requests, not a simulation-only stub.
// Uses IDENTICAL, SHA-proven alphanu1 B.Rap production SDRAM/CDC/FIFO
// controller/loader under GPL-3.0-or-later.
// CLOCK DOMAIN: clk_sys for game+HPS; clk_fast = 2*clk_sys
// from PLL; clk_sdram_out is that PLL's independent phase-shifted
// SDRAM clock pin (not a fabric-inverted clock).
// SDRAM 64MB geometry COL_BITS=10; AW25 word address.
// Controller request priority: audio+CPU+2 VIEW2+bitmap urgent; two
// sprite burst ports slack, while loader writes ROM0. 8th slot idle.
// IMPORTANT: actual pixel bitmap NEXT-LINE prefetch and final emu
// V3.3/OSD/HPS carrier are still separate. No playable RBF claimed.
module berlinwall_mister_rom0_sdram #(
 parameter integer SDR_AW=25
)(
 input wire clk_sys,clk_sdram_fast,clk_sdram_ps,clk_sdram_read,pll_locked,
 input wire game_cache_reset, // BW1120: only invalidates ROM read caches, not HPS SDRAM loader
 input wire [2:0] sdram_capture_delay,
 input wire ioctl_download,ioctl_wr,
 input wire [15:0]ioctl_index,ioctl_dout,
 input wire [26:0]ioctl_addr,
 output wire ioctl_wait,rom_loaded,loader_overflow,mem_ready,
 // Original 68000 program 16bit ROM.
 input wire cpu_rom_req,
 input wire [17:0]cpu_rom_byte_addr,
 output wire [15:0]cpu_rom_word_data,
 output wire [63:0] bw1103_first_burst,
 output wire bw1103_burst_seen,
 output wire cpu_rom_ready,
 // Original VIEW2 independent two layer 8bit ROM fetches.
 input wire [24:0]tile_rom0_byte_addr0,tile_rom0_byte_addr1,
 output wire [7:0]tile_byte0,tile_byte1,
 output wire tile_hit0,tile_hit1,
 // Original OKI sample 8bit.
 input wire [17:0]oki_rom_byte_addr,
 output wire [7:0]oki_rom_byte_data,
 output wire oki_rom_ready,
 // Bitmap original GRB15: requests absolute ROM0 word address
 // aligned to a 64bit read, 64bit data returned with handshake.
 // NEXT-LINE raster prefetch adapter is still an OPEN integration step.
 input wire bitmap_burst_req,
 input wire [SDR_AW:1] bitmap_burst_word_addr,
 output wire bitmap_burst_ack,
 output wire [63:0]bitmap_burst_data,
 // 2 original sprite 64bit SDRAM burst ports from VU002 donor.
 input wire [1:0]sprite_burst_req,
 input wire [1:0][SDR_AW:1]sprite_burst_word_addr,
 output wire [1:0]sprite_burst_ack,
 output wire [1:0][63:0]sprite_burst_data,
 // MiSTer SDRAM discrete physical pins
 output wire SDRAM_CLK,SDRAM_CKE,SDRAM_nCS,SDRAM_nRAS,
 output wire SDRAM_nCAS,SDRAM_nWE,
 output wire [1:0]SDRAM_BA,
 output wire [12:0]SDRAM_A,
 output wire SDRAM_DQMH,SDRAM_DQML,
 inout wire [15:0]SDRAM_DQ
);
 // BW110: lock asserts reset asynchronously on PLL loss, but releases
 // independently after three active edges in each destination domain.
 // The original direct pll_locked->rst_n crossed arbitrary edges.
 reg [2:0] sys_lock_pipe=3'b000;
 reg [2:0] fast_lock_pipe=3'b000;
 always @(posedge clk_sys or negedge pll_locked) begin
   if(!pll_locked) sys_lock_pipe<=3'b000;
   else sys_lock_pipe<={sys_lock_pipe[1:0],1'b1};
 end
 always @(posedge clk_sdram_fast or negedge pll_locked) begin
   if(!pll_locked) fast_lock_pipe<=3'b000;
   else fast_lock_pipe<={fast_lock_pipe[1:0],1'b1};
 end
 wire sys_reset_n=sys_lock_pipe[2];
 wire fast_reset_n=fast_lock_pipe[2];
 localparam integer NPORTS=8;
 wire wreq,wack;
 wire[SDR_AW:1]waddr;
 wire[15:0]wdata;
 wire[1:0]wbe;
 wire[3:0]cache_req,cache_ack;
 wire[3:0][SDR_AW:1]cache_addr;
 wire[3:0][63:0]cache_data;
 wire[NPORTS-1:0]slow_req,slow_ack;
 wire[NPORTS-1:0][SDR_AW:1]slow_addr;
 wire[NPORTS-1:0][63:0]slow_data;
 wire[NPORTS-1:0]fast_req,fast_ack,fast_we;
 wire[NPORTS-1:0][SDR_AW:1]fast_addr;
 wire[NPORTS-1:0][15:0]fast_din;
 wire[NPORTS-1:0][1:0]fast_be;
 wire[NPORTS-1:0][63:0]fast_dout;
 wire fast_wr_req,fast_wr_ack;
 wire[SDR_AW:1]fast_wr_addr;
 wire[15:0]fast_wr_din;
 wire[1:0]fast_wr_be;
 wire[15:0]sd_dq_o;
 wire sd_dq_oe;
 assign SDRAM_DQ=sd_dq_oe?sd_dq_o:16'bz;
 assign SDRAM_CLK=clk_sdram_ps;
 // P005: preserve the closed external IO timing. A full read-clock cycle
 // carries the IOE register to a fabric register before the phase crossing.
 // The fabric-only crossing then has 6.35ns; CL+4 tags cover the extra cycle.
 reg [15:0] dq_sample;
 (* preserve *) reg [15:0] dq_bridge;
 reg [15:0] dq_retime;
 always @(posedge clk_sdram_read) begin
   dq_sample <= SDRAM_DQ;
   dq_bridge <= dq_sample;
 end
 always @(negedge clk_sdram_fast) dq_retime <= dq_bridge;
 // Game reading blocks ROM0 download until HPS has finished;
 // this prevented confirmed SDRAM starvation in sister build.
 assign slow_req=rom_loaded?{
   1'b0,sprite_burst_req[1],sprite_burst_req[0],
   bitmap_burst_req,cache_req[3],cache_req[2],
   cache_req[1],cache_req[0]
 }:8'd0;
 assign slow_addr={
   {SDR_AW{1'b0}},
   sprite_burst_word_addr[1],sprite_burst_word_addr[0],
   bitmap_burst_word_addr,
   cache_addr[3],cache_addr[2],cache_addr[1],cache_addr[0]
 };
 assign cache_ack=slow_ack[3:0];
 assign cache_data=slow_data[3:0];
 assign bitmap_burst_ack=slow_ack[4];
 assign bitmap_burst_data=slow_data[4];
 assign sprite_burst_ack={slow_ack[6],slow_ack[5]};
 assign sprite_burst_data={slow_data[6],slow_data[5]};
 berlinwall_rom0_read_cache_group #(.SDR_AW(SDR_AW))
 u_verified_berlwall_rom0_byte_order(
  .clk_sys(clk_sys),.reset(!sys_reset_n || game_cache_reset),.rom_loaded(rom_loaded),
  .cpu_read_req(cpu_rom_req),.cpu_rom_byte_addr(cpu_rom_byte_addr),
  .cpu_ready(cpu_rom_ready),.cpu_word(cpu_rom_word_data),
  .bw1103_first_burst(bw1103_first_burst),.bw1103_burst_seen(bw1103_burst_seen),
  .tile_rom0_byte_addr0(tile_rom0_byte_addr0),
  .tile_rom0_byte_addr1(tile_rom0_byte_addr1),
  .tile_byte0(tile_byte0),.tile_byte1(tile_byte1),
  .tile_hit0(tile_hit0),.tile_hit1(tile_hit1),
  .oki_rom_byte_addr(oki_rom_byte_addr),
  .oki_byte(oki_rom_byte_data),.oki_ready(oki_rom_ready),
  .sdr_req(cache_req),.sdr_addr(cache_addr),
  .sdr_ack(cache_ack),.sdr_dout(cache_data));
 kaneko_rom_loader #(.SDR_AW(SDR_AW)) u_owner_hps_loader(
  .clk(clk_sys),.rst(!sys_reset_n),.mem_ready(mem_ready),
  .ioctl_download(ioctl_download),.ioctl_index(ioctl_index),
  .ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),
  .ioctl_dout(ioctl_dout),.ioctl_wait(ioctl_wait),
  .sdr_wr_req(wreq),.sdr_wr_addr(waddr),.sdr_wr_din(wdata),
  .sdr_wr_be(wbe),.sdr_wr_ack(wack),
  .rom_loaded(rom_loaded),.overflow(loader_overflow));
 kaneko_sdram_x2 #(.NP(NPORTS),.AW(SDR_AW))
 u_owner_2x_clock_req_bridge(
  .clk_fast(clk_sdram_fast),.rst_n(fast_reset_n),
  .s_req(slow_req),.s_addr(slow_addr),
  .s_we({NPORTS{1'b0}}),
  .s_din({NPORTS{16'd0}}),.s_be({NPORTS{2'b11}}),
  .s_ack(slow_ack),.s_dout(slow_data),
  .s_wr_req(wreq),.s_wr_addr(waddr),.s_wr_din(wdata),
  .s_wr_be(wbe),.s_wr_ack(wack),
  .f_req(fast_req),.f_addr(fast_addr),.f_ack(fast_ack),
  .f_dout(fast_dout),.f_we(fast_we),.f_din(fast_din),
  .f_be(fast_be),.f_wr_req(fast_wr_req),
  .f_wr_addr(fast_wr_addr),.f_wr_din(fast_wr_din),
  .f_wr_be(fast_wr_be),.f_wr_ack(fast_wr_ack));
 // BW-043 deadline tier must include BOTH original OKI audio (port3)
 // and BG15's 64 64-bit bursts per 3200-sysclk native scanline (port4).
 // Local kaneko_sdram now enforces bounded service to CPU/VIEW2/sprites;
 // the former strict AUDIO_CRIT mask could starve those clients forever.
 kaneko_sdram #(.COL_BITS(10),.NP(NPORTS),.T_REFI(700),.CL(3),.T_RC(8),
                .URGENT(8'b0001_1111),.AUDIO_CRIT(8'b0001_1000))
 u_owner_physical_sdram_controller(
  .clk(clk_sdram_fast),.rst_n(fast_reset_n),.ready(mem_ready),
  .rd_lat_sel(sdram_capture_delay),
  .sd_cke(SDRAM_CKE),.sd_cs_n(SDRAM_nCS),
  .sd_ras_n(SDRAM_nRAS),.sd_cas_n(SDRAM_nCAS),
  .sd_we_n(SDRAM_nWE),.sd_ba(SDRAM_BA),
  .sd_a(SDRAM_A),.sd_dqm({SDRAM_DQMH,SDRAM_DQML}),
  .sd_dq_o(sd_dq_o),.sd_dq_oe(sd_dq_oe),.sd_dq_i(dq_retime),
  .wr_req(fast_wr_req),.wr_addr(fast_wr_addr),
  .wr_din(fast_wr_din),.wr_be(fast_wr_be),.wr_ack(fast_wr_ack),
  .p_req(fast_req),.p_addr(fast_addr),
  .dbg_req(),.dbg_grant(),
  .p_din(fast_din),.p_be(fast_be),.p_we(fast_we),
  .p_ack(fast_ack),.p_dout(fast_dout)
 );
endmodule
