// SPDX-License-Identifier: GPL-3.0-only
// Consolidated original Berlin Wall ROM0 SDRAM *read cache* interface.
// ROM0 0x000000 CPU / 0x040000 sprite / 0x160000 VIEW2,
// 0x1e0000 BG15 / 0x5e0000 OKI (0x620000 total).
// Four prioritized read clients: 68000 + two VIEW2 + original OKI.
// Sprite uses two donor 64bit ports directly; BG15 needs a
// double-buffered next-scanline prefetch and is NOT wired here yet.
// All ports return 64bit HPS little-byte packed SDRAM words;
// CPU cache only swaps consecutive bytes to 68000 big-endian.
// Do not synthesize a final RBF until DMA/arbitration and bitmap complete.
module berlinwall_rom0_read_cache_group #(
 parameter integer SDR_AW=25
)(
 input wire clk_sys,reset,rom_loaded,
 input wire cpu_read_req,
 input wire [17:0] cpu_rom_byte_addr,
 output wire cpu_ready,
 output wire [15:0] cpu_word,
 output wire [63:0] bw1103_first_burst,
 output wire bw1103_burst_seen,
 input wire [24:0] tile_rom0_byte_addr0,tile_rom0_byte_addr1,
 output wire [7:0] tile_byte0,tile_byte1,
 output wire tile_hit0,tile_hit1,
 input wire [17:0] oki_rom_byte_addr,
 output wire [7:0] oki_byte,
 output wire oki_ready,
 output wire [3:0] sdr_req,
 output wire [3:0][SDR_AW:1] sdr_addr,
 input wire [3:0] sdr_ack,
 input wire [3:0][63:0] sdr_dout
);
 // A fresh HPS ROM0 load can occur without PLL loss. Clear ALL ROM
 // caches while rom_loaded=0, or reset-stack opcode bytes from a previous
 // game selection can be accepted from stale CPU/gfx/audio cache lines.
 wire cache_reset=reset || !rom_loaded;
 wire raw_cpu_ready;
 assign cpu_ready=rom_loaded && raw_cpu_ready;
 wire req0;
 berlinwall_68000_rom0_cache #(.SDR_AW(SDR_AW)) u_program(
   .clk_sys(clk_sys),.reset(cache_reset),
   .cpu_req(rom_loaded&&cpu_read_req),
   .cpu_rom_byte_addr(cpu_rom_byte_addr),
   .cpu_ready(raw_cpu_ready),.cpu_word(cpu_word),
   .bw1103_first_burst(bw1103_first_burst),.bw1103_burst_seen(bw1103_burst_seen),
   .sdr_req(req0),.sdr_addr(sdr_addr[0]),
   .sdr_ack(sdr_ack[0]),.sdr_dout(sdr_dout[0]));
 assign sdr_req[0]=req0;
 wire[2:0][23:0] region_byte_offset={
      {6'b0,oki_rom_byte_addr},
      24'(tile_rom0_byte_addr1-25'h160000),
      24'(tile_rom0_byte_addr0-25'h160000)
 };
 wire[2:0][SDR_AW:1] regions={
     SDR_AW'(25'h2f0000),
     SDR_AW'(25'h0b0000),
     SDR_AW'(25'h0b0000)
 };
 wire[2:0][7:0] bytes;
 wire[2:0] hits;
 kaneko_tilerom #(.NREQ(3),.LINES(1),.SDR_AW(SDR_AW))
    u_tile_and_original_oki(
   .clk(clk_sys),.rst(cache_reset),.req_addr(region_byte_offset),
   .base_addr(regions),.req_data(bytes),.port_ready(hits),
   .sdr_req(sdr_req[3:1]),.sdr_addr(sdr_addr[3:1]),
   .sdr_ack(sdr_ack[3:1]),.sdr_dout(sdr_dout[3:1]));
 assign tile_byte0=bytes[0];
 assign tile_byte1=bytes[1];
 assign oki_byte=bytes[2];
 assign tile_hit0=rom_loaded&&hits[0];
 assign tile_hit1=rom_loaded&&hits[1];
 assign oki_ready=rom_loaded&&hits[2];
endmodule
