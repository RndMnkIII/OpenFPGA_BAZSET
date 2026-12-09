// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall MAME 0.289 OKIM6295 at 0x800400/0x800401 (2 MHz, PIN7 low)
// and explicit 0x8003FE/0x8003FF NOP bus word for MOVEM/.l access.
// Uses unchanged Jose Tejada JT6295 GPL-3.0-or-later core.
// This is authentic ADPCM decoding, not final physical SDRAM/cache/audio.
// Requires externally supplied 0x40000-byte ORIGINAL sample ROM read port.
module berlinwall_oki6295_bridge #(
 parameter integer CLK_SYS_HZ=47185920
)(
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,
 output wire oki_selected,
 output wire nop_selected,
 output wire oki_write_pulse,
 output wire [15:0] cpu_read_data,
 output wire [17:0] sample_rom_addr,
 input wire [7:0] sample_rom_data,
 input wire sample_rom_ok,
 output wire signed [13:0] sample_signed,
 output wire sample_ce,
 output wire [3:0] voice_busy
);
 wire active=!as_n && (!uds_n||!lds_n);
 assign nop_selected=active && cpu_byte_addr==24'h8003fe;
 assign oki_selected=active && cpu_byte_addr==24'h800400;
 assign selected=nop_selected||oki_selected;
 reg held=1'b0;
 assign oki_write_pulse=oki_selected && !read_n && !held;
 always @(posedge clk_sys)begin
   if(reset || as_n || (uds_n&&lds_n))held<=0;
   else if(selected)held<=1;
 end
 // MAME berlwall_oki_w special case: an upper-byte-only write is
 // mirrored to the low 8bit register. Full word uses the low byte.
 wire [7:0] data_byte=(!lds_n) ? cpu_write_data[7:0] : cpu_write_data[15:8];
 wire [7:0] status_data;
 assign cpu_read_data=nop_selected ? 16'h0000 :
       (!uds_n && lds_n) ? {status_data,8'h00} : {8'h00,status_data};
 wire ce2_unused;
 wire clk_oki_2mhz;
 berlinwall_cpu_phase_nco #(.CLK_SYS_HZ(CLK_SYS_HZ),.M68K_HZ(2000000))
 u_oki_clock(.clk_sys(clk_sys),.reset(reset),.step_enable(1'b1),
             .cpu_phi1(clk_oki_2mhz),.cpu_phi2(ce2_unused));
 wire unused_rom_adpcm,unused_capture;
 wire[1:0] unused_rom_voice;
 wire[17:0] unused_preload_addr;
 wire[3:0] unused_preload_mask,unused_dbg_start,unused_dbg_stop;
 wire signed[13:0] unused_raw;
 jt6295 u_adpcm(
  .rst(reset),.clk(clk_sys),.cen(clk_oki_2mhz),.ss(1'b0),
  .wrn(!oki_write_pulse),.din(data_byte),.dout(status_data),
  .rom_addr(sample_rom_addr),.rom_adpcm(unused_rom_adpcm),
  .adpcm_capture(unused_capture),.rom_voice(unused_rom_voice),
  .preload_addr(unused_preload_addr),.preload_mask(unused_preload_mask),
  .preload_ready(1'b1),.rom_data(sample_rom_data),.rom_ok(sample_rom_ok),
  .sound(sample_signed),.sound_raw(unused_raw),.sample(sample_ce),
  .dbg_busy(voice_busy),.dbg_start(unused_dbg_start),.dbg_stop(unused_dbg_stop),
  .dbg_start_addr(),.dbg_stop_addr(),.dbg_ch_addr(),.dbg_ch_data(),
  .dbg_nibble(),.dbg_pipe_en(),.dbg_sample()
 );
endmodule
