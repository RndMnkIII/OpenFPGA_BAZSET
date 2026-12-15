// SPDX-License-Identifier: GPL-3.0-only
// U644: BW002 CPU BUS INTEGRATION CANDIDATE — ISOLATED; NOT AN RBF.
// One shared 12MHz fx68k CPU, SDRAM ROM cache, external shared RAM.
// MAME kaneko16.cpp berlwall_map, same board for packbang/packbangp.
// All other board profiles are gated inactive. No MCU patches or ROM edits.
`timescale 1ns/1ps
module kaneko_bw002_cpu_bus_backend #(
  parameter integer AW = 25, parameter integer CACHE_BITS = 4
)(
  input  wire clk, reset, active,
  input wire [2:0] game_profile, // 0-2 Berlin; 3/4 Pack'n Bang, no MAME patches
  input  wire [23:1] cpu_eab,
  input  wire cpu_as_n, cpu_uds_n, cpu_lds_n, cpu_rw_n,
  input  wire [2:0] cpu_fc,
  input  wire [15:0] cpu_wdata,
  output reg  [15:0] cpu_rdata,
  output reg  cpu_dtack_n,
  // Standard common 48MHz->96MHz burst interface, 4 x 16-bit words.
  output reg  rom_req,
  output reg  [AW:1] rom_addr,
  input  wire rom_ack,
  input  wire [63:0] rom_data,
  // Other ROM-dependent devices are external, never fabricated.
  output wire [15:0] bus_cs,
  output wire [14:0] wram_addr,
  output wire [15:0] wram_wdata,
  output wire wram_we_hi, wram_we_lo,
  input  wire [15:0] wram_rdata,
  output wire [11:0] sprite_addr,
  output wire [12:0] view2_addr,
  output wire [10:0] palette_addr,
  output wire [3:0] sprite_reg_addr, view2_reg_addr,
  output wire [15:0] ram_write_data,
  output wire sprite_we, view2_we, palette_we,
  output wire sprite_reg_we, view2_reg_we,
  input  wire [15:0] sprite_rdata, view2_rdata,
  input  wire [15:0] palette_rdata, sprite_reg_rdata, view2_reg_rdata,
  output reg bg_scroll_we, bg_bright_we, bg_select_we,
  output reg ym0_we,ym1_we,oki_we,
  output wire [3:0] ym_reg,
  output wire [7:0] ym_data, oki_data,
  input wire [7:0] ym0_rdata, ym1_rdata, oki_rdata,
  input wire [15:0] in_p1,in_p2,in_system,
  input wire [15:0] bg_scroll_rdata,
  input wire [7:0] bg_bright_rdata,bg_select_rdata,
  output reg unmapped,
  output reg [23:1] unmapped_addr
);
  wire cpu_valid=active&&!cpu_as_n&&(!cpu_uds_n||!cpu_lds_n);
  wire cpu_iack=cpu_fc==3'b111;
  wire cpu_write=!cpu_rw_n;
  // fx68k addresses are EVEN word addresses; MAME's 500001 / 580001
  // low-byte devices must be selected with LDS (not zero bit0).
  wire [23:0] bus_byte_addr={cpu_eab,!cpu_lds_n};
  wire [15:0] cs_raw;
  kaneko_bw002_bus_decode u_mame_map(
      .cpu_byte_addr(bus_byte_addr),.cs(cs_raw));
  assign bus_cs=(active&&!cpu_iack)?cs_raw:16'h0000;
  assign wram_addr=cpu_eab[15:1];
  assign wram_wdata=cpu_wdata;
  wire write_strobe=(state==S_DECODE)&&cpu_valid&&!cpu_iack&&cpu_write;
  assign wram_we_hi=write_strobe&&cs_raw[1]&&!cpu_uds_n;
  assign wram_we_lo=write_strobe&&cs_raw[1]&&!cpu_lds_n;
  wire [15:0] scrambled_ram_offset;
  wire [7:0] scrambled_reg_offset;
  wire sprite_reg_valid;
  kaneko_bw002_sprite_address u_real_mame_scrambled_sprite(
    .ram_word_offset({4'd0,cpu_eab[12:1]}),
    .reg_word_offset({3'd0,cpu_eab[5:1]}),
    .physical_ram_word(scrambled_ram_offset),
    .physical_reg_word(scrambled_reg_offset),
    .reg_enable(sprite_reg_valid));
  assign sprite_addr=scrambled_ram_offset[11:0];
  assign view2_addr=cpu_eab[13:1]; // MAME 0xc00000..c03fff = 8192 words
  assign palette_addr=cpu_eab[11:1];
  assign sprite_reg_addr=scrambled_reg_offset[3:0];
  assign view2_reg_addr=cpu_eab[4:1];
  assign ram_write_data=cpu_wdata;
  assign sprite_we=write_strobe&&cs_raw[2];
  assign view2_we=write_strobe&&cs_raw[14];
  assign palette_we=write_strobe&&cs_raw[3];
  assign sprite_reg_we=write_strobe&&cs_raw[7]&&sprite_reg_valid;
  assign view2_reg_we=write_strobe&&cs_raw[15];
  assign ym_reg=cpu_eab[4:1];
  assign ym_data=!cpu_lds_n ? cpu_wdata[7:0] : cpu_wdata[15:8];
  assign oki_data=cpu_wdata[7:0];

  localparam [2:0] S_IDLE=0,S_DECODE=1,S_ROM=2,S_PERIPH=3,S_DONE=4;
  reg [2:0] state=0;
  localparam integer NLINES=(1<<CACHE_BITS);
  localparam integer TAG_LOW=3+CACHE_BITS;
  reg [63:0] cache_data[0:NLINES-1];
  reg [AW:TAG_LOW] cache_tag[0:NLINES-1];
  reg [NLINES-1:0] cache_valid=0;
  wire [AW:1] req_word_addr = {{(AW-23){1'b0}},cpu_eab};
  wire [CACHE_BITS-1:0] cache_index=req_word_addr[TAG_LOW-1:3];
  wire cache_hit=cache_valid[cache_index]&&
                 cache_tag[cache_index]==req_word_addr[AW:TAG_LOW];
  wire [1:0] cpu_lane=req_word_addr[2:1];
  wire [15:0] cached_word=cache_data[cache_index][{cpu_lane,4'd0}+:16];

  // ROM byte stream is always unchanged; MAME overrides exact two 68K
  // words at read time only for three protected Berlin Wall program sets.
  // Pack'n Bang must receive its original unmodified program data.
  wire [15:0] native_real_word = (state==S_ROM) ?
     swap16(rom_data[{pending_lane,4'd0}+:16]) : swap16(cached_word);
  wire [15:0] mame_real_word;
  wire rom_patch_hit;
  kaneko_bw002_rom_patch u_bw002_original_mame_protection(
    .game_profile(game_profile),
    .cpu_rom_word_addr(cpu_eab[17:1]),
    .native_rom_word(native_real_word),
    .patched_rom_word(mame_real_word),.patch_hit(rom_patch_hit));

  reg [CACHE_BITS-1:0] pending_index;
  reg [AW:TAG_LOW] pending_tag;
  reg [1:0] pending_lane;
  function automatic [15:0] swap16(input [15:0] x);
    swap16={x[7:0],x[15:8]};
  endfunction
  // READ side-effects are limited to the addresses MAME maps.
  // Peripheral latencies are two sys ticks for synchronous shared RAM.
  function automatic [15:0] read_select(
    input [15:0] c,
    input [23:1] eab,
    input [15:0] w,s,v,p,sr,vr,
    input [7:0] y0,y1,ok,
    input [15:0] joy1,joy2,sysp,
    input [15:0] bgs,input [7:0] bgb,bgp,
    input sprite_reg_enabled
  );
  begin
    read_select=16'hffff;
    if(c[1])read_select=w;
    else if(c[2])read_select=s;
    else if(c[3])read_select=p;
    else if(c[7])read_select=sprite_reg_enabled?sr:16'h0000;
    else if(c[14])read_select=v;
    else if(c[15])read_select=vr;
    else if(c[8])begin
      case(eab[2:1])
        2'd0:read_select=joy1;
        2'd1:read_select=joy2;
        2'd2:read_select=sysp;
        default:read_select=16'hffff;
      endcase
    end
    else if(c[11])read_select={8'hff,y0};
    else if(c[12])read_select={8'hff,y1};
    else if(c[13])read_select={8'hff,ok};
    else if(c[4])read_select=bgs;
    else if(c[5])read_select={8'hff,bgb};
    else if(c[6])read_select={8'hff,bgp};
    else if(c[9]||c[10])read_select=16'h0000;
  end
  endfunction
  always @(posedge clk)begin
    bg_scroll_we<=0;bg_bright_we<=0;bg_select_we<=0;
    ym0_we<=0;ym1_we<=0;oki_we<=0;unmapped<=0;
    if(reset||!active)begin
      state<=S_IDLE;cpu_dtack_n<=1;rom_req<=0;cache_valid<=0;
      cpu_rdata<=16'hffff;
      unmapped_addr<=0;
      rom_addr<=0;pending_index<=0;pending_tag<=0;pending_lane<=0;
    end else begin
      case(state)
        S_IDLE:begin
          cpu_dtack_n<=1;
          if(cpu_valid&&!cpu_iack)state<=S_DECODE;
        end
        S_DECODE:begin
          if(!cpu_valid||cpu_iack)state<=S_IDLE;
          else if(cs_raw[0]&&cpu_rw_n)begin
            if(cache_hit)begin
              cpu_rdata<=mame_real_word;
              cpu_dtack_n<=0;state<=S_DONE;
            end else begin
              rom_req<=1;
              rom_addr<={req_word_addr[AW:3],2'b00};
              pending_index<=cache_index;
              pending_tag<=req_word_addr[AW:TAG_LOW];
              pending_lane<=cpu_lane;
              state<=S_ROM;
            end
          end else begin
            if(cpu_write)begin
              bg_scroll_we<=cs_raw[4];
              bg_bright_we<=cs_raw[5]&&!cpu_lds_n;
              bg_select_we<=cs_raw[6]&&!cpu_lds_n;
              ym0_we<=cs_raw[11];
              ym1_we<=cs_raw[12];
              oki_we<=cs_raw[13]&&!cpu_lds_n;
            end
            if(!( |cs_raw))begin unmapped<=1;unmapped_addr<=cpu_eab;end
            state<=S_PERIPH;
          end
        end
        S_PERIPH:begin
          cpu_rdata<=read_select(cs_raw,cpu_eab,
                     wram_rdata,sprite_rdata,view2_rdata,palette_rdata,
                     sprite_reg_rdata,view2_reg_rdata,
                     ym0_rdata,ym1_rdata,oki_rdata,
                     in_p1,in_p2,in_system,
                     bg_scroll_rdata,bg_bright_rdata,bg_select_rdata,
                     sprite_reg_valid);
          cpu_dtack_n<=0;state<=S_DONE;
        end
        S_ROM:if(rom_ack)begin
          rom_req<=0;
          cache_data[pending_index]<=rom_data;
          cache_tag[pending_index]<=pending_tag;
          cache_valid[pending_index]<=1;
          cpu_rdata<=mame_real_word;
          cpu_dtack_n<=0;state<=S_DONE;
        end
        S_DONE:if(cpu_as_n)begin cpu_dtack_n<=1;state<=S_IDLE;end
        default:state<=S_IDLE;
      endcase
    end
  end
endmodule
