// SPDX-License-Identifier: GPL-3.0-only
// Shared Berlin Wall / Pack'n Bang Bang BW002 68000 byte-address decoder.
// Exact ranges from MAME kaneko16_berlwall_state::berlwall_map.
// Bit indices correspond to emitted one-hot booleans and a future bus adapter.
// This is a stand-alone primitive. NOT IN A COMPILED MiSTer RBF YET.
module kaneko_bw002_bus_decode(
    input wire [23:0] cpu_byte_addr,
    output wire [15:0] cs
);
    assign cs[0]  = (cpu_byte_addr >= 24'h000000) && (cpu_byte_addr <= 24'h03ffff); // ROM
    assign cs[1]  = (cpu_byte_addr >= 24'h200000) && (cpu_byte_addr <= 24'h20ffff); // WRAM
    assign cs[2]  = (cpu_byte_addr >= 24'h30e000) && (cpu_byte_addr <= 24'h30ffff); // scrambled sprite RAM
    assign cs[3]  = (cpu_byte_addr >= 24'h400000) && (cpu_byte_addr <= 24'h400fff); // palette
    assign cs[4]  = (cpu_byte_addr >= 24'h480000) && (cpu_byte_addr <= 24'h480001); // bitmap scroll
    assign cs[5]  = (cpu_byte_addr == 24'h500001); // bitmap brightness (low byte)
    assign cs[6]  = (cpu_byte_addr == 24'h580001); // bitmap picture/flip (low byte)
    assign cs[7]  = (cpu_byte_addr >= 24'h600000) && (cpu_byte_addr <= 24'h60003f); // sprite registers
    assign cs[8]  = (cpu_byte_addr >= 24'h680000) && (cpu_byte_addr <= 24'h680005); // inputs
    assign cs[9]  = (cpu_byte_addr == 24'h700000); // coin lockout
    assign cs[10] = (cpu_byte_addr >= 24'h780000) && (cpu_byte_addr <= 24'h780001); // watchdog
    assign cs[11] = (cpu_byte_addr >= 24'h800000) && (cpu_byte_addr <= 24'h80001f); // YM2149 #1
    assign cs[12] = (cpu_byte_addr >= 24'h800200) && (cpu_byte_addr <= 24'h80021f); // YM2149 #2
    assign cs[13] = (cpu_byte_addr >= 24'h800400) && (cpu_byte_addr <= 24'h800401); // OKI
    assign cs[14] = (cpu_byte_addr >= 24'hc00000) && (cpu_byte_addr <= 24'hc03fff); // VIEW2 VRAM
    assign cs[15] = (cpu_byte_addr >= 24'hd00000) && (cpu_byte_addr <= 24'hd0001f); // VIEW2 regs
endmodule
