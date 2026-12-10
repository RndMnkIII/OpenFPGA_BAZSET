// SPDX-License-Identifier: GPL-3.0-or-later
// Derived from Bonk's Adventure rtl/cpu/kaneko_bonk_bus.sv (source preserved).
// Blood Warrior MAME0.289 address delta: HIT 0x900000..0x900039, 6-bit word addr,
// EXTRA input at 0xB00006, second OKI bank mask 0x3. No RBF, not yet integrated.
// Bonk-specific CPU bus front end. Address map follows MAME 0.289 bonkadv_map.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bloodwar_bus_sram #(parameter integer SDR_AW=25, parameter integer ROM_LINES=16)(
 input wire clk,input wire rst,input wire [23:1] eab,input wire ASn,input wire LDSn,input wire UDSn,input wire eRWn,input wire [15:0] oEdb,input wire cpu_space,
 output logic [15:0] iEdb,output logic DTACKn,
 output logic rom_req,output logic [SDR_AW:1] rom_addr,input wire rom_ack,input wire [63:0] rom_dout,
 output logic vram0_we,vram1_we,spr_we,pal_we,output logic [14:0] mem_addr,output logic [15:0] mem_din,
 input wire [15:0] vram0_q,vram1_q,spr_q,pal_q,
 output logic v2r0_we,v2r1_we,sprreg_we,output logic [3:0] reg_addr,output logic [15:0] reg_din,
 input wire [15:0] v2r0_q,v2r1_q,sprreg_q,
 output logic mcu_cpu_en,output logic mcu_cpu_we,output logic [1:0] mcu_cpu_be,output logic [14:0] mcu_cpu_addr,
 input wire [15:0] mcu_cpu_q,
 output logic [3:0] toy_com_we,output logic [15:0] toy_com_data,output logic [1:0] toy_com_be,
 output logic oki0_we,oki1_we,output logic [7:0] oki_din,input wire [7:0] oki0_q,oki1_q,
 output logic oki_bank0_we,oki_bank1_we,output logic [3:0] oki_bank_data,
 output logic hit_we,output logic [5:0] hit_addr,input wire [15:0] hit_q,
 output logic coin_we,display_we,output logic [15:0] display_data,
 input wire [15:0] in_p1,in_p2,in_system,in_extra,
 input wire toybox_busy,
`ifdef BW_SIM_DIAGNOSTICS
 output logic unmapped_hit,output logic [23:1] unmapped_addr,
`endif
 output wire wram_req,wram_write,output wire [15:0] wram_addr,output wire [15:0] wram_din,output wire [1:0] wram_be,input wire wram_busy,wram_ack,input wire [15:0] wram_q,
 input wire hs_req,input wire [14:0] hs_addr,input wire [7:0] hs_data,
 input wire hs_hi,hs_lo,hs_hold,output wire hs_grant,output logic [15:0] hs_q
);
 wire [23:0] ba={eab,1'b0}; wire as=(~ASn)&(~cpu_space); wire wr=~eRWn; wire ds=(~UDSn)|(~LDSn);
 wire s_rom=ba<=24'h0fffff,s_wram=ba>=24'h100000&&ba<=24'h10ffff,s_mcu=ba>=24'h200000&&ba<=24'h20ffff;
 wire s_c0=ba>=24'h2a0000&&ba<=24'h2a0001,s_c1=ba>=24'h2b0000&&ba<=24'h2b0001,s_c2=ba>=24'h2c0000&&ba<=24'h2c0001,s_c3=ba>=24'h2d0000&&ba<=24'h2d0001;
 wire s_pal=ba>=24'h300000&&ba<=24'h30ffff,s_spr=ba>=24'h400000&&ba<=24'h401fff;
 wire s_v0=ba>=24'h500000&&ba<=24'h503fff,s_v1=ba>=24'h580000&&ba<=24'h583fff;
 wire [16:0] tail_word_addr;wire s_tail;
 bw_scroll_tail_map u_tail_map(.byte_addr(ba),.tail_select(s_tail),.tail_word_addr(tail_word_addr));
 // Palette video pen locality: 0x0000..0x03ff or 0x4000..0x7fff.
 // Preserve CPU-only words 0x0400..0x3fff in external SRAM 0xa000..0xdbff.
 wire s_palette_tail=s_pal&&!ba[15]&&(|ba[14:11]);
 wire [15:0] palette_tail_word=16'h9c00+{1'b0,ba[15:1]};
 wire s_external=s_wram||s_tail||s_palette_tail;
 wire s_r0=ba>=24'h600000&&ba<=24'h60001f,s_r1=ba>=24'h680000&&ba<=24'h68001f,s_sr=ba>=24'h700000&&ba<=24'h70001f;
 wire s_o0=ba==24'h800000,s_o1=ba==24'h880000,s_hit=ba>=24'h900000&&ba<=24'h900039;
 wire s_wd=ba>=24'ha00000&&ba<=24'ha00001,s_in=ba>=24'hb00000&&ba<=24'hb00007,s_coin=ba==24'hb80000;
 wire s_disp=ba>=24'hc00000&&ba<=24'hc00001,s_stat=ba>=24'hd00000&&ba<=24'hd00001,s_b0=ba==24'he00000,s_b1=ba==24'he80000;
`ifdef BW_SIM_DIAGNOSTICS
 wire decoded=s_rom|s_wram|s_mcu|s_c0|s_c1|s_c2|s_c3|s_pal|s_spr|s_v0|s_v1|s_r0|s_r1|s_sr|s_o0|s_o1|s_hit|s_wd|s_in|s_coin|s_disp|s_stat|s_b0|s_b1;
`endif
 // Standalone Pocket SRAM variant: CPU WRAM + CPU-only upper VIEW2 scroll; scoreboard injection remains disabled.
 // Issue only when backend idle, then require durable ACK before DTACK; CPU holds AS/data.
 typedef enum logic[2:0]{IDLE,ROMWAIT,MEMWAIT,DONE,WRAMISSUE,WRAMWAIT} bst_t;bst_t st;
 assign wram_req=!rst&&st==WRAMISSUE&&!wram_busy;
 assign wram_write=wr;
 assign wram_addr=s_palette_tail?palette_tail_word:s_tail?tail_word_addr[15:0]:{1'b0,ba[15:1]};
 assign wram_din=oEdb;
 assign wram_be={~UDSn,~LDSn};
 logic [15:0] wq;
 assign hs_grant=1'b0;
 assign hs_q=16'b0;
 always_comb begin
  mem_addr=ba[15:1];mem_din=oEdb;reg_addr=ba[4:1];reg_din=oEdb;
  mcu_cpu_en=as&&ds&&s_mcu;mcu_cpu_we=mcu_cpu_en&&wr;mcu_cpu_be={~UDSn,~LDSn};mcu_cpu_addr=ba[15:1];
  toy_com_we=0;toy_com_data=oEdb;toy_com_be={~UDSn,~LDSn};
  vram0_we=0;vram1_we=0;spr_we=0;pal_we=0;v2r0_we=0;v2r1_we=0;sprreg_we=0;
  oki0_we=0;oki1_we=0;oki_din=oEdb[7:0];oki_bank0_we=0;oki_bank1_we=0;oki_bank_data=oEdb[3:0];
  hit_we=0;hit_addr=ba[6:1];coin_we=0;display_we=0;display_data=oEdb;
  if(as&&ds&&wr) begin
   vram0_we=s_v0&&!s_tail;vram1_we=s_v1&&!s_tail;spr_we=s_spr;pal_we=s_pal&&!s_palette_tail;v2r0_we=s_r0;v2r1_we=s_r1;sprreg_we=s_sr;
   // COM is a side-effecting latch/trigger, not ordinary level-enabled RAM.
   // A held 68000 strobe must be one transaction, not multiple writes.
   // After all four FFFF latches fire and clear, repeated final writes
   // otherwise leave a stale FFFF in the next command's COM group.
   if(st==IDLE)begin
    if(s_c0)toy_com_we[0]=1;if(s_c1)toy_com_we[1]=1;if(s_c2)toy_com_we[2]=1;if(s_c3)toy_com_we[3]=1;
   end
   oki0_we=s_o0&&~LDSn;oki1_we=s_o1&&~LDSn;oki_bank0_we=s_b0&&~LDSn;oki_bank1_we=s_b1&&~LDSn;oki_bank_data=(s_b1?{2'b00,oEdb[1:0]}:oEdb[3:0]);
   hit_we=s_hit;coin_we=s_coin;display_we=s_disp;
  end
 end
 logic [15:0] rom_word;
 always_comb begin
  iEdb=s_rom ? rom_word : 16'h0000;
  if(!s_rom&&s_external)iEdb=wq;else if(s_mcu)iEdb=mcu_cpu_q;else if(s_pal)iEdb=pal_q;else if(s_spr)iEdb=spr_q;
  else if(s_v0)iEdb=vram0_q;else if(s_v1)iEdb=vram1_q;else if(s_r0)iEdb=v2r0_q;else if(s_r1)iEdb=v2r1_q;else if(s_sr)iEdb=sprreg_q;
  else if(s_o0)iEdb={8'h00,oki0_q};else if(s_o1)iEdb={8'h00,oki1_q};else if(s_hit)iEdb=hit_q;
  else if(s_in)case(ba[2:1])2'd0:iEdb=in_p1;2'd1:iEdb=in_p2;2'd2:iEdb=in_system;default:iEdb=in_extra;endcase
  // Blood Warrior software polls status bit0 before consuming TOYBOX DMA data.
  else if(s_stat)iEdb={15'd0,toybox_busy};else if(s_wd)iEdb=16'h0000;
 end
 // Four-word direct-mapped ROM cache. SDRAM returns four words per burst;
 // aligning and retaining all four avoids throwing away 75% of every fetch.
 localparam integer IDXW=$clog2(ROM_LINES);
 localparam integer TAGLO=3+IDXW;
 // CPU ROM is restricted to byte 0x000000..0x0fffff. Preserve generic fallback.
 localparam integer TAGHI=(TAGLO<=19)?19:SDR_AW;
 wire [SDR_AW:1] rom_wa={{(SDR_AW-23){1'b0}},eab};
 wire [IDXW-1:0] cidx=rom_wa[TAGLO-1:3];
 wire [1:0] lane=rom_wa[2:1];
 logic [63:0] cdata[0:ROM_LINES-1];
 logic [TAGHI:TAGLO] ctag[0:ROM_LINES-1];
 logic [ROM_LINES-1:0] cvalid;
 wire line_hit=cvalid[cidx]&&(ctag[cidx]==rom_wa[TAGHI:TAGLO]);
 wire [15:0] line_word=cdata[cidx][{lane,4'd0} +: 16];
 wire [15:0] burst_word=rom_dout[{lane,4'd0} +: 16];
 always_ff @(posedge clk) begin
  rom_req<=0;
`ifdef BW_SIM_DIAGNOSTICS
  unmapped_hit<=0;
`endif
  if(rst)begin st<=IDLE;DTACKn<=1;rom_addr<=0;
`ifdef BW_SIM_DIAGNOSTICS
  unmapped_addr<=0;
`endif
  cvalid<='0;end else case(st)
   IDLE:begin DTACKn<=1;if(as&&ds)begin if(s_rom&&!wr)begin if(line_hit)begin rom_word<={line_word[7:0],line_word[15:8]};DTACKn<=0;st<=DONE;end else begin rom_req<=1;rom_addr<={rom_wa[SDR_AW:3],2'b00};st<=ROMWAIT;end end else if(s_external)begin st<=WRAMISSUE;end else if(!wr&&(s_mcu||s_pal||s_spr||s_v0||s_v1))begin st<=MEMWAIT;end else begin DTACKn<=0;
`ifdef BW_SIM_DIAGNOSTICS
  if(!decoded)begin unmapped_hit<=1;unmapped_addr<=eab;end
`endif
  st<=DONE;end end end
   ROMWAIT:if(rom_ack)begin cdata[cidx]<=rom_dout;ctag[cidx]<=rom_wa[TAGHI:TAGLO];cvalid[cidx]<=s_rom; // out-of-range ACK cannot create a future in-range hit
     rom_word<={burst_word[7:0],burst_word[15:8]};DTACKn<=0;st<=DONE;end
   WRAMISSUE:if(!wram_busy)st<=WRAMWAIT;
   WRAMWAIT:if(wram_ack)begin wq<=wram_q;DTACKn<=0;st<=DONE;end
   MEMWAIT:begin DTACKn<=0;st<=DONE;end
   DONE:if(ASn)begin DTACKn<=1;st<=IDLE;end
   default:begin DTACKn<=1;st<=IDLE;end
  endcase
 end
endmodule
`default_nettype wire
