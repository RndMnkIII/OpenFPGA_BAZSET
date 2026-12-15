// SPDX-License-Identifier: GPL-3.0-or-later
// Tier1 four-title 68000 bus backend for ONE shared Kaneko main CPU.
// Reuses exact original Kaneko Tier1 gamecfg and bus decoder, so memory
// windows, ROM sizes, and input mapping are MAME-derived and not guessed.
// This module has NO fx68k, NO VIEW2 RAM, and NO SDRAM controller.
// Those are supplied by unified top, shared by all board classes.
// Requires original kaneko_bus and kaneko_gamecfg sources from B07 donor.
// Graphics/YP2149/OKI/Z80 video/audio must be migrated separately.
module kaneko_unified_tier1_bus_bridge #(
 parameter integer SDR_AW=25
)(
 input wire clk,
 input wire reset,
 input wire [7:0] unified_game_id,
 input wire [23:1] cpu_eab,
 input wire cpu_as_n,cpu_uds_n,cpu_lds_n,cpu_rw_n,
 input wire [2:0] cpu_fc,
 input wire [15:0] cpu_wdata,
 output wire [15:0] cpu_rdata,
 output wire cpu_dtack_n,
 output wire rom_req,
 output wire [SDR_AW:1] rom_addr,
 input wire rom_ack,
 input wire [63:0] rom_dout,
 output wire [12:0] vmem_addr,
 output wire [15:0] vmem_din,
 output wire vmem_we0,vmem_we1,vmem_wespr,vmem_wepal,
 input wire [15:0] vmem_q0,vmem_q1,vmem_qspr,vmem_qpal,
 output wire ym0_we,ym1_we,
 output wire [3:0] ym_addr,
 output wire [7:0] ym_din,
 input wire [7:0] ym0_q,ym1_q,
 output wire eeprom_we,
 output wire [7:0] eeprom_din,
 output wire oki_we,
 output wire oki2_we,okibk_we,
 output wire [7:0] oki_din,
 input wire [7:0] oki_q,oki2_q,
 output wire snd_we,
 output wire [7:0] snd_din,
 output wire v2r0_we,v2r1_we,sprreg_we,sprreg2_we,
 output wire [3:0] reg_addr,
 output wire [15:0] reg_din,
 input wire [15:0] v2r0_q,v2r1_q,sprreg_q,sprreg2_q,
 input wire [15:0] p1,p2,sys,
 input wire calc3_protection_ready,
 output wire calc3_mode,
 output wire [3:0] calc3_strobe,
 output wire mcu_cpu_we,
 output wire [14:0] mcu_cpu_addr,
 output wire [15:0] mcu_cpu_din,
 output wire [1:0] mcu_cpu_be,
 input wire [15:0] mcu_cpu_q,
 output wire [7:0] cfg_game_id,
 output wire signed [10:0] tier_v2_dx,tier_v2_dy,
 output wire tier_two_chips,
 output wire tier_view2_2_pri,
 output wire [15:0] tier_sprite_pri_f,
 output wire [10:0] tier_tile_colbase,tier_spr_colbase,
 output wire [10:0] tier_sprite_count,
 output wire [17:0] tier_sprite_elements,
 output wire [15:0] tier_sprite_xoffs,tier_sprite_yoffs,
 output wire [8:0] tier_visarea_min_y,
 output wire tier_sprite_wide,tier_sprite_fliptype,
 output wire [9:0] h_vis,v_vis,v_start,h_sync_start,
 output wire [8:0] h_start,
 output wire [SDR_AW:1] base_trom0,base_trom1,base_spr,base_oki,base_oki2,
 output wire [SDR_AW-1:0] base_z80,
 output wire has_z80,oki_on_z80,oki_cen_half,
 output wire [2:0] oki_max_bank,
 output wire invalid_mode,
 output wire unmapped_hit,
 output wire [23:1] unmapped_addr,
 input wire [15:0] shared_wram_q,
 output wire [14:0] shared_wram_addr,
 output wire [15:0] shared_wram_din,
 output wire shared_wram_we_hi,shared_wram_we_lo
);
 wire tier=(unified_game_id<=8'h03);
 wire calc3=unified_game_id==8'h10||unified_game_id==8'h11||unified_game_id==8'h12;
 wire active=tier||calc3;
 wire [7:0] donor_id=calc3 ?
   (unified_game_id==8'h12 ? 8'd4 : 8'd5) : unified_game_id;
 assign calc3_mode=calc3;
 assign invalid_mode=!active||(calc3&&!calc3_protection_ready);
 wire [7:0] pg_wram,pg_v2w0,pg_v2w1,pg_spr,pg_pal,pg_wdog,pg_in,pg_snd;
 wire rom_1mb,blazeon_io;
 wire [15:0] in_unk;
 wire [7:0] cfg_id;
 kaneko_gamecfg #(.SDR_AW(SDR_AW)) u_mame_original_gamecfg(
   .clk(clk),.rst(reset),.ioctl_wr(1'b0),
   .ioctl_index(8'd0),.ioctl_dout(8'd0),
   .id_force_en(1'b1),.id_force(donor_id),.game_id(cfg_id),
   .pg_wram(pg_wram),.pg_v2w0(pg_v2w0),.pg_v2w1(pg_v2w1),
   .pg_spr(pg_spr),.pg_pal(pg_pal),.pg_wdog(pg_wdog),
   .pg_in(pg_in),.pg_snd(pg_snd),
   .rom_1mb(rom_1mb),.blazeon_io(blazeon_io),
   .base_trom0(base_trom0),.base_trom1(base_trom1),
   .base_spr(base_spr),.base_oki(base_oki),.base_oki2(base_oki2),
   .base_z80(base_z80),.has_z80(has_z80),
   .oki_on_z80(oki_on_z80),.oki_cen_half(oki_cen_half),
   .oki_max_bank(oki_max_bank),
   .h_vis(h_vis),.v_vis(v_vis),.v_start(v_start),
   .h_sync_start(h_sync_start),.h_start(h_start),
   .in_unk_val(in_unk),
   .v2_dx(tier_v2_dx),.v2_dy(tier_v2_dy),
   .two_chips(tier_two_chips),
   .view2_2_pri(tier_view2_2_pri),
   .spr_pri_f(tier_sprite_pri_f),
   .tile_colbase(tier_tile_colbase),
   .spr_colbase(tier_spr_colbase),
   .spr_count(tier_sprite_count),
   .spr_elements(tier_sprite_elements),
   .spr_xoffs(tier_sprite_xoffs),
   .spr_yoffs(tier_sprite_yoffs),
   .visarea_min_y(tier_visarea_min_y),
   .wide_screen(tier_sprite_wide),
   .fliptype(tier_sprite_fliptype));
 assign cfg_game_id=unified_game_id;
 // The backend receives the main fx68k's bus via socket lane zero.
 // No duplicate main CPU is instantiated here.
 wire raw_dtack_n,c3_mcu_we;
 wire [15:0] c3_mcu_addr;
 // U79: preserve B07 genuine CALC3 hit calculator, not a fake 0xffff response.
 // Isolated per-board logic, no second 68000 or RAM bank.
 wire c3_hit_we;
 wire [5:0] c3_hit_addr;
 wire [15:0] c3_hit_data;
 reg [15:0] c3_hit_lfsr=16'hace1;
 always @(posedge clk)
   if(reset||!calc3) c3_hit_lfsr<=16'hace1;
   else c3_hit_lfsr<={c3_hit_lfsr[14:0],
       c3_hit_lfsr[15]^c3_hit_lfsr[13]^c3_hit_lfsr[12]^c3_hit_lfsr[10]};
 kaneko_hit_type2 u_b07_original_calc3_hit(
   .clk(clk),.rst(reset||!calc3),
   .addr(c3_hit_addr),.din(cpu_wdata),
   .we(calc3&&c3_hit_we),
   .uds(~cpu_uds_n),.lds(~cpu_lds_n),
   .dout(c3_hit_data),.rnd(c3_hit_lfsr));
 // U293 donor compatibility: keep fail-closed first-boot authentication,
// but after original boot was authenticated, a single transient bad runtime
// table transfer must not globally stall *all* CPU bus reads forever.
// Preserve the fatal status for diagnostics; don't fake MCU bytes or bypass
// the actual original CALC3 MCU DMA validation state machine.
reg u293_original_boot_was_authenticated=1'b0;
always @(posedge clk) begin
 if(reset||!calc3)u293_original_boot_was_authenticated<=1'b0;
 else if(calc3_protection_ready)u293_original_boot_was_authenticated<=1'b1;
end
assign cpu_dtack_n=(calc3&&!calc3_protection_ready&&
                    !u293_original_boot_was_authenticated)?1'b1:raw_dtack_n;
 assign mcu_cpu_we=calc3&&c3_mcu_we;
 // U208: the authentic kaneko_bus output c3_mcu_addr=a[16:1] is
 // ALREADY a 68000 word address. B07 donor wires .cpu_addr(mcu_addr[14:0]).
 // Shifting it again aliased CPU 0x200002 to 0x200000 and lost word 0x7FFF.
 assign mcu_cpu_addr=c3_mcu_addr[14:0];
 assign mcu_cpu_din=cpu_wdata;
 assign mcu_cpu_be={~cpu_uds_n,~cpu_lds_n};
 kaneko_bus #(.SDR_AW(SDR_AW),.ROM_BASE(25'd0)) u_tier1_mame_bus(
   .clk(clk),.rst(reset || !active),.eab(cpu_eab),
   .ASn(cpu_as_n),.LDSn(cpu_lds_n),.UDSn(cpu_uds_n),
   .eRWn(cpu_rw_n),.oEdb(cpu_wdata),
   .iEdb(cpu_rdata),.DTACKn(raw_dtack_n),
   .cpu_space(cpu_fc==3'b111),
   .rom_req(rom_req),.rom_addr(rom_addr),
   .rom_ack(rom_ack),.rom_dout(rom_dout),
   .vram0_we(vmem_we0),.vram1_we(vmem_we1),
   .spr_we(vmem_wespr),.pal_we(vmem_wepal),
   .vmem_addr(vmem_addr),.vmem_din(vmem_din),
   .vram0_q(vmem_q0),.vram1_q(vmem_q1),
   .spr_q(vmem_qspr),.pal_q(vmem_qpal),
   .ym0_we(ym0_we),.ym1_we(ym1_we),
   .ym_addr(ym_addr),.ym_din(ym_din),
   .ym0_q(ym0_q),.ym1_q(ym1_q),
   .eeprom_we(eeprom_we),.eeprom_din(eeprom_din),
   .oki_we(oki_we),.oki2_we(oki2_we),.okibk_we(okibk_we),
   .oki_din(oki_din),.oki_dout(oki_q),
   .snd_we(snd_we),.snd_din(snd_din),
   .v2r0_we(v2r0_we),.v2r1_we(v2r1_we),
   .sprreg_we(sprreg_we),.sprreg2_we(sprreg2_we),
   .reg_addr(reg_addr),.reg_din(reg_din),
   .v2r0_q(v2r0_q),.v2r1_q(v2r1_q),
   .sprreg_q(sprreg_q),.sprreg2_q(sprreg2_q),
   .pg_wram(pg_wram),.pg_v2w0(pg_v2w0),.pg_v2w1(pg_v2w1),
   .pg_spr(pg_spr),.pg_pal(pg_pal),.pg_wdog(pg_wdog),
   .pg_in(pg_in),.pg_snd(pg_snd),
   .rom_1mb(rom_1mb),.blazeon_io(blazeon_io),
   .calc3_io(calc3),.oki2_dout(oki2_q),
   .hit_we(c3_hit_we),.hit_addr(c3_hit_addr),
   .hit_dout(calc3?c3_hit_data:16'hffff),
   .mcu_dout(mcu_cpu_q),.mcu_we(c3_mcu_we),
   .mcu_addr(c3_mcu_addr),.calc3_strobe(calc3_strobe),
   .in_p1(p1),.in_p2(p2),.in_system(sys),.in_unk(in_unk),
   .unmapped_hit(unmapped_hit),.unmapped_addr(unmapped_addr),
   .ext_wram_q(shared_wram_q),.ext_wram_addr(shared_wram_addr),
   .ext_wram_din(shared_wram_din),
   .ext_wram_we_hi(shared_wram_we_hi),
   .ext_wram_we_lo(shared_wram_we_lo)
 );
endmodule
