// Shared donor dependencies (not copied or modified here):
// cpu/kaneko_cpu16_ce.sv, cpu/kaneko_irq.sv, vendor/fx68k/{fx68k,fx68kAlu,uaddrPla}.sv,
// mem/kaneko_bonk_vmem4.sv, mem/kaneko_dp8.sv, video/kaneko_regs16.sv,
// protection/kaneko_toybox_eeprom_dma.sv, io/kaneko_eeprom93c46.sv.
// Local COM and shared MCU RAM retain their original interfaces and arbitration.
// Integration caveat: donor EEPROM DMA command 43 reads
// rtl/protection/bonk_eeprom_default.hex; Blood Warrior defaults need owner resolution.
// fx68k also requires its original microrom.mem and nanorom.mem runtime images.
// Blood Warrior CPU/protection machine, derived from Bonk's Adventure.
// Stand-alone Bonk-compatible device buses; in_extra carries the P2 fourth action.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bloodwar_machine #(parameter integer SDR_AW=25)(
 input wire clk,input wire rst,input wire pause,input wire [9:0] vcnt,
 output wire wram_req,wram_write,
 output wire [15:0] wram_addr,
 output wire [15:0] wram_din,
 output wire [1:0] wram_be,
 input wire wram_busy,wram_ack,
 input wire [15:0] wram_q,
 output wire rom_req,output wire [SDR_AW:1] rom_addr,input wire rom_ack,input wire [63:0] rom_dout,
 input wire [15:0] in_p1,in_p2,in_system,in_extra,input wire [15:0] dsw,
 input wire [7:0] oki0_q,oki1_q,output wire oki0_we,oki1_we,output wire [7:0] oki_din,
 output wire oki_bank0_we,oki_bank1_we,output wire [3:0] oki_bank_data,
 output wire display_enable,
`ifdef BW_SIM_DIAGNOSTICS
 output wire [19:0] bus_cycles,output wire unmapped_hit,output wire [23:1] unmapped_addr,
`endif
 input wire [9:0] c0_t0_addr,c0_t1_addr,c1_t0_addr,c1_t1_addr,
 output wire [31:0] c0_t0_q,c0_t1_q,c1_t0_q,c1_t1_q,
 input wire [10:0] c0_s0_addr,c0_s1_addr,c1_s0_addr,c1_s1_addr,
 output wire [15:0] c0_s0_q,c0_s1_q,c1_s0_q,c1_s1_q,
 input wire [11:0] video_spr_addr,output wire [15:0] video_spr_q,
 input wire [14:0] video_pal_addr,output wire [15:0] video_pal_q,
 output wire [255:0] v2r0_flat,v2r1_flat,sprreg_flat,
 output wire toyrom_req,output wire [15:0] toyrom_addr,input wire toyrom_ready,input wire [7:0] toyrom_data,
 input wire [5:0] backup_addr,input wire [15:0] backup_din,input wire backup_we,
 output wire [15:0] backup_q,output wire backup_dirty,output wire backup_busy,input wire backup_dirty_clr,
 input wire hs_req,input wire [14:0] hs_addr,input wire [7:0] hs_data,
 input wire hs_hi,hs_lo,hs_busy,output wire hs_grant,output wire [15:0] hs_q
);
 wire hs_hold;
 // Freeze only on a clock with no CPU phase enabled. AS cannot start a
 // transaction on the same edge that acquires the score RAM port.
 wire enPhi1,enPhi2;kaneko_cpu16_ce u_ce(.clk(clk),.rst(rst),.pause(pause|hs_busy),
  .bus_idle(ASn),.paused(hs_hold),.enPhi1(enPhi1),.enPhi2(enPhi2));
 wire ASn,LDSn,UDSn,eRWn,DTACKn;wire [15:0] oEdb,iEdb;wire [23:1] eab;wire [2:0] fc,ipl_n;wire vpa_n,iack;
 fx68k u_cpu(.clk(clk),.HALTn(1'b1),.extReset(rst),.pwrUp(rst),.enPhi1(enPhi1),.enPhi2(enPhi2),
  .eRWn(eRWn),.ASn(ASn),.LDSn(LDSn),.UDSn(UDSn),.E(),.VMAn(),.FC0(fc[0]),.FC1(fc[1]),.FC2(fc[2]),
  .BGn(),.oRESETn(),.oHALTEDn(),.DTACKn(DTACKn),.VPAn(vpa_n),.BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),
  .IPL0n(ipl_n[0]),.IPL1n(ipl_n[1]),.IPL2n(ipl_n[2]),.iEdb(iEdb),.oEdb(oEdb),.eab(eab));
 kaneko_irq u_irq(.clk(clk),.rst(rst),.calc3_io(1'b0),.vcnt(vcnt),.fc(fc),.as(~ASn),.a_level(eab[3:1]),.ipl_n(ipl_n),.vpa_n(vpa_n),.iack(iack));

 wire v0we,v1we,sprwe,palwe,r0we,r1we,srwe,mcu_cpu_en,mcu_cpu_we,hit_we,coin_we,disp_we;
 wire [14:0] mem_addr,mcu_cpu_addr;wire [15:0] mem_din,reg_din,mcu_q,hit_q;wire [3:0] reg_addr,toy_we;wire [5:0] hit_addr;wire [1:0] mcu_be,toy_be;wire [15:0] toy_data;
 wire [15:0] qv0,qv1,qspr,qpal;wire [15:0] qr0,qr1,qsr;
 kaneko_bonk_vmem4_packed_round2 #(.CHIPS(2)) u_vmem(.clk(clk),.cpu_addr(mem_addr),.cpu_din(mem_din),.uds(~UDSn),.lds(~LDSn),
  .we_vram0(v0we),.we_vram1(v1we),.we_spr(sprwe),.we_pal(palwe),.q_vram0(qv0),.q_vram1(qv1),.q_spr(qspr),.q_pal(qpal),
  .c0_t0_addr(c0_t0_addr),.c0_t0_q(c0_t0_q),.c0_t1_addr(c0_t1_addr),.c0_t1_q(c0_t1_q),
  .c0_s0_addr(c0_s0_addr),.c0_s0_q(c0_s0_q),.c0_s1_addr(c0_s1_addr),.c0_s1_q(c0_s1_q),
  .c1_t0_addr(c1_t0_addr),.c1_t0_q(c1_t0_q),.c1_t1_addr(c1_t1_addr),.c1_t1_q(c1_t1_q),
  .c1_s0_addr(c1_s0_addr),.c1_s0_q(c1_s0_q),.c1_s1_addr(c1_s1_addr),.c1_s1_q(c1_s1_q),
  .spr_addr(video_spr_addr),.spr_q(video_spr_q),.pal_addr(video_pal_addr),.pal_q(video_pal_q));
 kaneko_regs16 u_r0(.clk(clk),.we(r0we),.addr(reg_addr),.din(reg_din),.uds(~UDSn),.lds(~LDSn),.rd_addr(reg_addr),.rd_q(qr0),.regs_flat(v2r0_flat));
 kaneko_regs16 u_r1(.clk(clk),.we(r1we),.addr(reg_addr),.din(reg_din),.uds(~UDSn),.lds(~LDSn),.rd_addr(reg_addr),.rd_q(qr1),.regs_flat(v2r1_flat));
 kaneko_regs16 u_sr(.clk(clk),.we(srwe),.addr(reg_addr),.din(reg_din),.uds(~UDSn),.lds(~LDSn),.rd_addr(reg_addr),.rd_q(qsr),.regs_flat(sprreg_flat));

 wire [3:0] bank_data;wire bank0we,bank1we;wire [15:0] display_data;wire toybox_busy;
 kaneko_bloodwar_bus_sram #(.SDR_AW(SDR_AW)) u_bus(.clk(clk),.rst(rst),.eab(eab),.ASn(ASn),.LDSn(LDSn),.UDSn(UDSn),.eRWn(eRWn),.oEdb(oEdb),.cpu_space(iack),.iEdb(iEdb),.DTACKn(DTACKn),
  .rom_req(rom_req),.rom_addr(rom_addr),.rom_ack(rom_ack),.rom_dout(rom_dout),
 .wram_req(wram_req),.wram_write(wram_write),.wram_addr(wram_addr),.wram_din(wram_din),.wram_be(wram_be),
 .wram_busy(wram_busy),.wram_ack(wram_ack),.wram_q(wram_q),
  .hs_req(hs_req),.hs_addr(hs_addr),.hs_data(hs_data),.hs_hi(hs_hi),.hs_lo(hs_lo),.hs_hold(hs_hold),.hs_grant(hs_grant),.hs_q(hs_q),
  .vram0_we(v0we),.vram1_we(v1we),.spr_we(sprwe),.pal_we(palwe),.mem_addr(mem_addr),.mem_din(mem_din),.vram0_q(qv0),.vram1_q(qv1),.spr_q(qspr),.pal_q(qpal),
  .v2r0_we(r0we),.v2r1_we(r1we),.sprreg_we(srwe),.reg_addr(reg_addr),.reg_din(reg_din),.v2r0_q(qr0),.v2r1_q(qr1),.sprreg_q(qsr),
  .mcu_cpu_en(mcu_cpu_en),.mcu_cpu_we(mcu_cpu_we),.mcu_cpu_be(mcu_be),.mcu_cpu_addr(mcu_cpu_addr),.mcu_cpu_q(mcu_q),
  .toy_com_we(toy_we),.toy_com_data(toy_data),.toy_com_be(toy_be),
  .oki0_we(oki0_we),.oki1_we(oki1_we),.oki_din(oki_din),.oki0_q(oki0_q),.oki1_q(oki1_q),.oki_bank0_we(bank0we),.oki_bank1_we(bank1we),.oki_bank_data(bank_data),
  .hit_we(hit_we),.hit_addr(hit_addr),.hit_q(hit_q),.coin_we(coin_we),.display_we(disp_we),.display_data(display_data),
  .in_p1(in_p1),.in_p2(in_p2),.in_system(in_system),.in_extra(in_extra),.toybox_busy(toybox_busy)
`ifdef BW_SIM_DIAGNOSTICS
  ,.unmapped_hit(unmapped_hit),.unmapped_addr(unmapped_addr)
`endif
  );
 assign oki_bank0_we=bank0we;assign oki_bank1_we=bank1we;assign oki_bank_data=bank_data;
 // MAME bloodwar_coin_lockout_w: bits 0/1 are physical coin counters and bit 7
 // drives both chute lockouts. Preserve the board output register semantics;
 // do not gate MiSTer coin inputs with the physical lockout output.
 logic [7:0] coin_ctrl; logic [1:0] coin_counter_out; logic coin_lockout_out;
 always_ff @(posedge clk) begin
  if(rst) begin coin_ctrl<=8'h00; coin_counter_out<=2'b00; coin_lockout_out<=1'b0; end
  else if(coin_we) begin
   coin_ctrl <= ~UDSn ? oEdb[15:8] : oEdb[7:0];
   coin_counter_out <= ~UDSn ? oEdb[9:8] : oEdb[1:0];
   coin_lockout_out <= ~UDSn ? oEdb[15] : oEdb[7];
  end
 end
 logic [15:0] disp_word;always_ff @(posedge clk)begin if(rst)disp_word<=16'h0001;else if(disp_we)begin if(~UDSn)disp_word[15:8]<=display_data[15:8];if(~LDSn)disp_word[7:0]<=display_data[7:0];end end assign display_enable=|disp_word;

 logic [15:0] lfsr;always_ff @(posedge clk)if(rst)lfsr<=16'hace1;else lfsr<={lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};
 kaneko_bloodwar_hit_type1 u_hit(.clk(clk),.rst(rst),.addr(hit_addr),.din(oEdb),.we(hit_we),.uds(~UDSn),.lds(~LDSn),.rnd(lfsr),.dout(hit_q));

 wire com_start;kaneko_toybox_com u_com(.clk(clk),.rst(rst),.we(toy_we),.din(toy_data),.be(toy_be),.start(com_start));
 wire fe_en,fe_we,ee_en,ee_we;wire [15:0] fe_addr,ee_addr;wire [7:0] fe_din,ee_din,mcu_byte_q;wire lr,sr,dr,fe_busy;wire [15:0] param_dest;
 kaneko_toybox_bloodwar_frontend u_fe(.clk(clk),.rst(rst),.com_start(com_start),.dsw(dsw),.mcu_en(fe_en),.mcu_we(fe_we),.mcu_addr(fe_addr),.mcu_din(fe_din),.mcu_dout(mcu_byte_q),
  .eeprom_load_req(lr),.eeprom_save_req(sr),.eeprom_default_req(dr),.busy(fe_busy),.done(),.param_dest(param_dest),
 .rom_req(toyrom_req),.rom_addr(toyrom_addr),.rom_ready(toyrom_ready),.rom_rdata(toyrom_data));
 wire [5:0] bk_addr,int_addr;wire [15:0] bk_q,int_din;wire int_we,ee_busy;
 // Include COM pulse before frontend state advances, plus the EEPROM handoff.
 // Busy clears only after the last MCU/EEPROM byte has been committed.
 assign toybox_busy=com_start|fe_busy|ee_busy|lr|sr|dr;
 kaneko_toybox_eeprom_dma u_eedma(.clk(clk),.rst(rst),.load_req(lr),.save_req(sr),.default_req(dr),.dest(param_dest),
  .mcu_en(ee_en),.mcu_we(ee_we),.mcu_addr(ee_addr),.mcu_din(ee_din),.mcu_dout(mcu_byte_q),.bk_addr(bk_addr),.bk_q(bk_q),.int_we(int_we),.int_addr(int_addr),.int_din(int_din),.busy(ee_busy),.done());
 wire mcu_side_en=ee_busy?ee_en:fe_en;wire mcu_side_we=ee_busy?ee_we:fe_we;wire [15:0] mcu_side_addr=ee_busy?ee_addr:fe_addr;wire [7:0] mcu_side_din=ee_busy?ee_din:fe_din;
 kaneko_mcuram_packed_round2 u_mcu(.clk(clk),.cpu_en(mcu_cpu_en),.cpu_we(mcu_cpu_we),.cpu_be(mcu_be),.cpu_addr(mcu_cpu_addr),.cpu_din(oEdb),.cpu_dout(mcu_q),
  .mcu_en(mcu_side_en),.mcu_we(mcu_side_we),.mcu_addr(mcu_side_addr),.mcu_din(mcu_side_din),.mcu_dout(mcu_byte_q));
 wire [5:0] ee_bk_addr = ee_busy ? bk_addr : backup_addr;
 kaneko_eeprom93c46 #(.CLK_HZ(48_000_000)) u_ee(.clk(clk),.rst(rst),.cs(1'b0),.sk(1'b0),.di(1'b0),.do_out(),.bk_addr(ee_bk_addr),.bk_din(backup_din),.bk_we(backup_we & ~ee_busy),.bk_q(bk_q),
  .int_we(int_we),.int_addr(int_addr),.int_din(int_din),.dirty(backup_dirty),.dirty_clr(backup_dirty_clr));
 assign backup_q=bk_q;assign backup_busy=ee_busy;

`ifdef BW_SIM_DIAGNOSTICS
 logic dt_d;logic [19:0] bc;always_ff @(posedge clk)begin dt_d<=~DTACKn;if(rst)bc<=0;else if((~DTACKn)&&!dt_d)bc<=bc+1'b1;end assign bus_cycles=bc;
`endif
endmodule
`default_nettype wire
