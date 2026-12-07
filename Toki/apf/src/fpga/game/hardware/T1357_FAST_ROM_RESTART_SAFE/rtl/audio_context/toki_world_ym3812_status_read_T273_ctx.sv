// Copyright (c) 2026 BAZSET. Original 1989 TAD World YM3812
// authentic MAME 0.289 status fixed low bits.
// MAME unmodified original Z80 program reads at 0x4008 return
// A6/C6/E6 timer status and fixed bits[2:1]=2'b11.
// Independent Greg Taylor LGPL3 OPL2 timer exposes upper bits only;
// MAME/PCB lower bits must be supplied at original Seibu Z80 bus.
// This does not alter upper timer timing or claim full soundtrack parity.
module toki_world_ym3812_status_read_T273_ctx(input wire context_capture,context_restore,context_reset,

 input wire [7:0] independent_opl2_status,
 output wire [7:0] mame_ym3812_status
);
 assign mame_ym3812_status=(independent_opl2_status & 8'he0) | 8'h06;
endmodule
