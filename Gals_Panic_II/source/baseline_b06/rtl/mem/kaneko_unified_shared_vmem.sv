// SPDX-License-Identifier: GPL-3.0-or-later
// BAZSET shared Family/Tier1 VIEW2+sprite+palette memory.
// Physically ONE kaneko_bonk_vmem4(CHIPS=2), not two vmem copies.
// Family: 32K x 16 palette and 15-bit CPU/pixel addresses.
// Tier1: same VIEW2/sprite layout; 2K x 16 palette, mask upper 4 bits
// for both CPU reads/writes and video palette reads.
// Frontend CPU address/data enables and video tile addresses must be muxed
// by the active unified board mode outside this adapter.
// Inputs from inactive CPU/video backends MUST be gated at its caller.
// Keep unmodified original working Family RAM block for bit-exact behavior.
// NOTE: RAM contents must be cleared/reinitialized per ROM/game mode switch
// at a higher layer; this adapter does not sweep FPGA memories on reset.
module kaneko_unified_shared_vmem (
    input wire clk,
    input wire tier1_mode,
    input wire cpu_palette_cs,
    input wire [14:0] cpu_addr,
    input wire [15:0] cpu_din,
    input wire we_vram0,we_vram1,we_spr,we_pal,
    input wire uds,lds,
    output wire [15:0] q_vram0,q_vram1,q_spr,q_pal,
    input wire [9:0] c0_t0_addr,c0_t1_addr,c1_t0_addr,c1_t1_addr,
    output wire [31:0] c0_t0_q,c0_t1_q,c1_t0_q,c1_t1_q,
    input wire [10:0] c0_s0_addr,c0_s1_addr,c1_s0_addr,c1_s1_addr,
    output wire [15:0] c0_s0_q,c0_s1_q,c1_s0_q,c1_s1_q,
    input wire [11:0] spr_addr,
    output wire [15:0] spr_q,
    input wire [14:0] pal_addr,
    output wire [15:0] pal_q
);
    wire [14:0] local_cpu_addr = tier1_mode ?
          (cpu_palette_cs ? {4'd0,cpu_addr[10:0]} :
                            {2'd0,cpu_addr[12:0]}) : cpu_addr;
    wire [14:0] local_pal_addr = tier1_mode ?
          {4'd0,pal_addr[10:0]} : pal_addr;
    kaneko_bonk_vmem4 #(.CHIPS(2)) u_one_physical_view2_sprite_palette_ram(
        .clk(clk),.cpu_addr(local_cpu_addr),.cpu_din(cpu_din),
        .we_vram0(we_vram0),.we_vram1(we_vram1),
        .we_spr(we_spr),.we_pal(we_pal),.uds(uds),.lds(lds),
        .q_vram0(q_vram0),.q_vram1(q_vram1),.q_spr(q_spr),.q_pal(q_pal),
        .c0_t0_addr(c0_t0_addr),.c0_t1_addr(c0_t1_addr),
        .c0_t0_q(c0_t0_q),.c0_t1_q(c0_t1_q),
        .c0_s0_addr(c0_s0_addr),.c0_s1_addr(c0_s1_addr),
        .c0_s0_q(c0_s0_q),.c0_s1_q(c0_s1_q),
        .c1_t0_addr(c1_t0_addr),.c1_t1_addr(c1_t1_addr),
        .c1_t0_q(c1_t0_q),.c1_t1_q(c1_t1_q),
        .c1_s0_addr(c1_s0_addr),.c1_s1_addr(c1_s1_addr),
        .c1_s0_q(c1_s0_q),.c1_s1_q(c1_s1_q),
        .spr_addr(spr_addr),.spr_q(spr_q),
        .pal_addr(local_pal_addr),.pal_q(pal_q)
    );
endmodule
