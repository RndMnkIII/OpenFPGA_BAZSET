// SPDX-License-Identifier: GPL-3.0-only
// U646 — two REAL independent fx68k MC68000 CPU instances @ 13.5 MHz.
// Source-stage backend: authentic GP2 ROM0 main/sub regions, shared ROM
// read arbitration and asynchronous 54->108 MHz SDRAM bridge.
// Peripheral RAM/bitmap/MCU/sprite/audio are external, NOT IMPLEMENTED HERE.
// GP2 must never be represented as bootable before external bus integration.
// Not connected to the unified physical top. No source ROM modifications.
`timescale 1ns/1ps
module kaneko_gp2_dual_cpu_rom_machine_48_96 (
  input  wire clk_48, clk_96,
  input  wire reset, gp2_active, rom_loaded,
  input  wire pause,
  input  wire gp2_boot_turbo,
  input  wire [1:0] gp2_lastcheck_delay_mode,
  input wire [7:0] gp2_game_id,
  input  wire ioctl_download,
  output wire [23:1] main_addr, sub_addr,
  output wire [15:0] main_wdata, sub_wdata,
  output wire main_as_n,main_uds_n,main_lds_n,main_rw_n,
  output wire sub_as_n,sub_uds_n,sub_lds_n,sub_rw_n,
  output wire [2:0] main_fc,sub_fc,
  input  wire [15:0] main_ext_rdata,sub_ext_rdata,
  input  wire main_ext_dtack_n,sub_ext_dtack_n,
  input  wire [2:0] main_ipl_n,sub_ipl_n,
  input  wire main_vpa_n,sub_vpa_n,
  output wire [23:0] main_cs,
  output wire [4:0] main_aux_cs,
  output wire [6:0] sub_cs,
  output wire sdram_req,
  output wire [26:0] sdram_byte_addr_aligned,
  input  wire sdram_ack,input wire [63:0] sdram_raw_burst,
  output wire main_rom_invalid,sub_rom_invalid,
  output wire main_rom_ack,sub_rom_ack,
  output wire fabric_busy,
  output wire trace_main_ack_n, trace_sub_ack_n,
  output wire [15:0] trace_main_rdata, trace_sub_rdata,
  output wire [31:0] sub_cpu_a6
);
 wire cold=reset||!gp2_active||!rom_loaded;
 wire ce_m1,ce_m2,ce_s1,ce_s2;
 // Software pause keeps pending buses and synchronous CDC alive
 // while preventing the next emulated CPU phase from advancing.
 kaneko_gp2_dual_cpu_fractional48_ce ce(.clk48(clk_48),.reset(cold),.pause(pause),
   .gp2_mode(gp2_active),.boot_turbo(gp2_boot_turbo),
   .main_phi1(ce_m1),.main_phi2(ce_m2),
   .sub_phi1(ce_s1),.sub_phi2(ce_s2));
 wire [15:0] m_data_in,s_data_in;
 wire m_dtack_n,s_dtack_n;
 fx68k cpu1(
   .clk(clk_48),.HALTn(1'b1),.extReset(cold),.pwrUp(cold),
   .enPhi1(ce_m1),.enPhi2(ce_m2),
   .eRWn(main_rw_n),.ASn(main_as_n),
   .UDSn(main_uds_n),.LDSn(main_lds_n),.E(),.VMAn(),
   .FC0(main_fc[0]),.FC1(main_fc[1]),.FC2(main_fc[2]),
   .BGn(),.oRESETn(),.oHALTEDn(),.DTACKn(m_dtack_n),
   .VPAn(main_vpa_n),.BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),
   .IPL0n(main_ipl_n[0]),.IPL1n(main_ipl_n[1]),.IPL2n(main_ipl_n[2]),
   .iEdb(m_data_in),.oEdb(main_wdata),.eab(main_addr),.debugA6());
 fx68k cpu2(
   .clk(clk_48),.HALTn(1'b1),.extReset(cold),.pwrUp(cold),
   .enPhi1(ce_s1),.enPhi2(ce_s2),
   .eRWn(sub_rw_n),.ASn(sub_as_n),
   .UDSn(sub_uds_n),.LDSn(sub_lds_n),.E(),.VMAn(),
   .FC0(sub_fc[0]),.FC1(sub_fc[1]),.FC2(sub_fc[2]),
   .BGn(),.oRESETn(),.oHALTEDn(),.DTACKn(s_dtack_n),
   .VPAn(sub_vpa_n),.BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),
   .IPL0n(sub_ipl_n[0]),.IPL1n(sub_ipl_n[1]),.IPL2n(sub_ipl_n[2]),
   .iEdb(s_data_in),.oEdb(sub_wdata),.eab(sub_addr),.debugA6(sub_cpu_a6));
 kaneko_galpani2_bus_decode decode(
   .main_addr({main_addr,1'b0}),.sub_addr({sub_addr,1'b0}),
   .main_cs(main_cs),.sub_cs(sub_cs),.main_aux_cs(main_aux_cs));
 // Never accept data from a newer bus operation or memory phase.
 wire m_select_rom=gp2_active&&!main_as_n&&main_rw_n&&main_fc!=3'b111&&main_cs[0];
 wire s_select_rom=gp2_active&&!sub_as_n&&sub_rw_n&&sub_fc!=3'b111&&sub_cs[0];
 wire [63:0] mrburst,srburst;
 wire [1:0] m_lane,s_lane;
 wire mbusy,mpending,mcdbusy;
 // U775 real MAME CPU2 0x7c0000 4bank (8MiB each) control and
 // its 0x800000..0xffffff 32MiB background data-ROM read requester.
 wire[1:0]bank_sel,subdata_unused_lane;
 wire sub_bank_dtack_n,sub_data_req,sub_data_ack,sub_data_invalid;
 wire[26:0]subdata_rom_absolute,subdata_rom_aligned;
 wire[63:0]sub_data_burst;
 wire[1:0]sub_data_lane;
 gp2_mame_subdata_32m_banked_addr u775_MAME_32MiB_data_rom_selector(
  .clk48(clk_48),.reset(cold),.active(gp2_active),
  .rom_loaded(rom_loaded),.ioctl_download(ioctl_download),
  .sub_addr(sub_addr),.sub_cs(sub_cs),
  .sub_as_n(sub_as_n),.sub_rw_n(sub_rw_n),
  .sub_uds_n(sub_uds_n),.sub_lds_n(sub_lds_n),
  .sub_fc(sub_fc),.sub_wdata(sub_wdata),.bank(bank_sel),
  .sub_bank_dtack_n(sub_bank_dtack_n),
  .data_read_req(sub_data_req),
  .data_abs_byte_addr(subdata_rom_absolute),
  .data_abs_aligned_burst_addr(subdata_rom_aligned),
  .data_burst_lane(subdata_unused_lane));
 kaneko_gp2_dual_rom_fabric fabric(
   .clk_cpu(clk_48),.clk_sdram(clk_96),.reset(cold),
   .gp2_active(gp2_active),.rom_loaded(rom_loaded),
   .main_req(m_select_rom),.main_word_addr(main_addr),
   .sub_req(s_select_rom),.sub_word_addr(sub_addr),
   .subdata_req(sub_data_req),.subdata_abs_byte(subdata_rom_absolute),
   .subdata_invalid(sub_data_invalid),.subdata_ack(sub_data_ack),
   .subdata_raw_burst(sub_data_burst),.subdata_word_lane(sub_data_lane),
   .main_invalid(main_rom_invalid),.sub_invalid(sub_rom_invalid),
   .main_ack(main_rom_ack),.sub_ack(sub_rom_ack),
   .main_raw_burst(mrburst),.sub_raw_burst(srburst),
   .main_word_lane(m_lane),.sub_word_lane(s_lane),
   .sdram_req(sdram_req),.sdram_byte_addr_aligned(sdram_byte_addr_aligned),
   .sdram_ack(sdram_ack),.sdram_raw_burst(sdram_raw_burst),
   .busy(mbusy),.cpu_response_waiting(mpending),.sdram_cdc_busy(mcdbusy));
 assign fabric_busy=mbusy||mcdbusy;
 // Existing MiSTer SDRAM read path stores 68k program words byte-swapped.
 wire [15:0] mraw=mrburst[{m_lane,4'd0}+:16];
 wire [15:0] sraw=srburst[{s_lane,4'd0}+:16];
 wire [15:0] draw=sub_data_burst[{sub_data_lane,4'd0}+:16];
 wire[15:0] u1846_rom_patched_data;
 wire u1846_override_d0,u1846_override_d1;
 gp2_lastcheck_rom_fetch_override_u1846 u1846_fast_lastcheck(
  .active(gp2_active),.game_id(gp2_game_id),.rom_read(m_select_rom),
  .cpu_fc(main_fc),.cpu_word_addr(main_addr),
  .mode(gp2_lastcheck_delay_mode),
  .original_rom_word({mraw[7:0],mraw[15:8]}),
  .cpu_visible_word(u1846_rom_patched_data),
  .override_d0(u1846_override_d0),.override_d1(u1846_override_d1));
 assign m_data_in=m_select_rom ? u1846_rom_patched_data : main_ext_rdata;
 assign s_data_in=s_select_rom ? {sraw[7:0],sraw[15:8]} :
  sub_data_req ? {draw[7:0],draw[15:8]} : sub_ext_rdata;
 // Crucial: a missing peripheral backend must KEEP DTACK HIGH.
 // IACK is answered by per-CPU VPAn, not arbitrary ROM completion.
 assign m_dtack_n = cold ? 1'b1 : (m_select_rom ? !main_rom_ack : main_ext_dtack_n);
 assign s_dtack_n = cold ? 1'b1 : (s_select_rom ? !sub_rom_ack :
  sub_data_req ? !sub_data_ack : (sub_bank_dtack_n && sub_ext_dtack_n));
assign trace_main_ack_n=m_dtack_n;
assign trace_sub_ack_n=s_dtack_n;
assign trace_main_rdata=m_data_in;
assign trace_sub_rdata=s_data_in;
endmodule
