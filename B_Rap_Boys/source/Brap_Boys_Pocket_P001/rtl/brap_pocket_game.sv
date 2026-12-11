// Modified 2026-12-10 by Javier (RndMnkIII): Exports blanking signals to the Analogizer video path. Analogizer support only; core logic unchanged. See Analogizer.md.
// SPDX-License-Identifier: GPL-3.0-or-later
// Derived from existing B.Rap Boys donor, copyright (C) 2026 alphanu1.
// BAZSET P001 platform-neutral interface; no MiSTer shell or video overlays.
`default_nettype none
module brap_pocket_game(
 output wire [16:0] sram_a,
 input wire [15:0] sram_dq_in,
 output wire [15:0] sram_dq_out,
 output wire sram_dq_oe,sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input wire clk_sys, clk_sdram, pll_locked, RESET,
 input wire [63:0] status,
 input wire [15:0] joystick_0, joystick_1, joystick_2,
 input wire ioctl_download, ioctl_wr, ioctl_upload,
 input wire [15:0] ioctl_index, ioctl_dout,
 input wire [26:0] ioctl_addr,
 output wire ioctl_wait,
 output wire [15:0] ioctl_din,
 output wire save_request,
 input wire mem_ready,
 output wire [9:0] f_req, f_we,
 output wire [9:0][24:0] f_addr,
 output wire [9:0][15:0] f_din,
 output wire [9:0][1:0] f_be,
 input wire [9:0] f_ack,
 input wire [9:0][63:0] f_dout,
 output wire f_wr_req,
 output wire [24:0] f_wr_addr,
 output wire [15:0] f_wr_din,
 output wire [1:0] f_wr_be,
 input wire f_wr_ack,
 output wire rom_loaded, ldr_overflow,
 output wire CLK_VIDEO, CE_PIXEL, VGA_HS, VGA_VS, VGA_DE,
 output wire VGA_HB, VGA_VB, // Analogizer: same two-cycle alignment as VGA_DE
 output wire [7:0] VGA_R, VGA_G, VGA_B,
 output wire [15:0] AUDIO_L, AUDIO_R
);
assign AUDIO_L = HAS_Z80 ? z80_mix_l : ym_mix;
assign AUDIO_R = HAS_Z80 ? z80_mix_r : ym_mix;
assign save_request = bk_save_req;
wire [1:0] buttons = 2'b0;
wire ROT_EN, ROT_CCW;
reg [2:0] ce_div = 3'd0;
always @(posedge clk_sys) begin
	if(!pll_locked) ce_div <= 3'd0;
	else            ce_div <= ce_div + 3'd1;
end
wire ce_pix = (ce_div == 3'd0);

// POWER-ON RESET AND CORE RESET ARE NOT THE SAME THING
//
// rst_por is the PLL coming up. rst_sys adds the user's reset — the OSD entry,
// the physical button, and the HPS RESET line — and is what the CPU, the video
// timing and the rest of the logic use.
//
// The EEPROM takes rst_por ONLY. It is a non-volatile part: resetting the board
// does not erase it, and a core reset that wiped the game's settings and high
// scores would be wrong in a way that looks like the EEPROM not working at all.
// ------------------------------------------------------ save backup RAM
//
// The 93C46 holds the game's settings, high scores and whatever it calibrates
// on first boot. It is non-volatile on the board, so it has to be non-volatile
// here too — otherwise the game finds a blank part every time and spends about
// four seconds reformatting it before it will start.
//
// Index 2 is the arcade convention; the MRA declares
// `<nvram index="2" size="128"/>` and the HPS keeps a 128-byte file for it,
// which is 64 words of 16 bits.
localparam [7:0] NVRAM_INDEX = 8'd2;



wire        nv_sel = (ioctl_index[7:0] == NVRAM_INDEX);

// GAME ID, from MRA <rom index="1">.
//
// One bitstream serves every game and selects its memory-map pages and video
// constants from this byte. It arrives before the ROM stream, so it is settled
// long before the 68000 leaves reset. Held through a core reset and cleared
// only by power-on, because the OSD reset must not lose which game is loaded.
// ------------------------------------------------------- the game table
// Every per-game fact lives in kaneko_gamecfg, which has a testbench: 113
// checks covering the ioctl path that delivers the id, the fallback for an
// unknown id, and the whole configuration each id selects. That path decides
// the MEMORY MAP, and when it lived here — untestable — a wrong byte would
// have been a black screen with no way to tell why.
//
// Explosive Breaker is id 0 and id 0 is the reset value, so a game whose MRA
// carries no config byte gets its configuration, unchanged.
wire [7:0]  game_id;
wire [7:0]  PG_WRAM, PG_V2W0, PG_V2W1, PG_SPR, PG_PAL, PG_WDOG, PG_IN;
wire [SDR_AW:1] TROM0_BASE, TROM1_BASE, SPR_BASE, OKI_BASE;
wire signed [10:0] V2_DX_CFG, V2_DY_CFG;
wire        VIEW2_2_PRI, TWO_CHIPS, SPR_WIDE, SPR_FLIPTYPE;
wire [15:0] SPR_PRI_SEL, SPR_XOFFS_CFG, SPR_YOFFS_CFG;
wire [10:0] TILE_COLBASE_CFG, SPR_COLBASE_CFG, SPR_COUNT_CFG;
wire [8:0]  SPR_MIN_Y;
wire [9:0]  CFG_H_VIS, CFG_V_VIS, CFG_V_START, CFG_HSYNC;
wire [8:0] CFG_H_START;   // visible window's x origin; 40 on the CALC3 board
wire        INPUTS_BLAZEON;
wire [7:0]  PG_SND;
wire        ROM_1MB;
wire        BLAZEON_IO;
wire [SDR_AW-1:0] BASE_Z80;
wire        HAS_Z80;
wire [2:0]  OKI_MAX_BANK;
wire        OKI_ON_Z80;
wire        CALC3_IO;
wire [SDR_AW:1] OKI2_BASE;
wire [3:0]  OKI2_MAX_BANK;
wire [15:0] IN_UNK_VAL;
wire        OKI_CEN_HALF;

// THE MRA's GAME-ID BYTE DOES NOT ARRIVE, AND THIS IS BOTH THE PROBE AND THE
// WAY ROUND IT.
//
// Proven twice on hardware: Blaze On reports 256x224 in the OSD, which is
// Explosive Breaker's geometry, and Explosive Breaker's own ROMs relabelled as
// game 01 still boot Explosive Breaker. game_id is stuck at its reset value.
// Every wire has been checked — hps_io and this module share clk_sys, rst_por
// is only PLL lock, WIDE=1, index 1 is emitted with md5="none" after index 0 —
// and the byte still never lands.
//
// cfg_writes counts ioctl writes seen at index 1, which separates "the
// transfer never happens" from "it happens and the value is wrong". Those are
// different faults and nothing so far distinguishes them.
//
// The override exists so the rest of the core is testable meanwhile: the game
// table, the per-game map, the geometry and the inputs are all verified
// against MAME and none of them has ever been exercised on hardware, because
// the selector that reaches them never arrives. Off means use the MRA.
reg [15:0] cfg_writes;
always @(posedge clk_sys) begin
	if (rst_por) cfg_writes <= 16'd0;
	else if (ioctl_wr && (ioctl_index[7:0] == 8'd1) && ~&cfg_writes)
		cfg_writes <= cfg_writes + 1'd1;
end

// This source tree is the B.Rap build. The production top is deliberately
// fixed to B.Rap (game id 5): the accepted one-VIEW2 specialization removes
// hardware required by some donor games, so advertising a runtime game override
// would create invalid hybrid configurations. Shared lower modules remain reusable.

// Hardware previously failed to deliver MRA index 1 reliably. More importantly,
// this source is now physically specialized to B.Rap's one-VIEW2 board, so the
// runtime profile is intentionally fixed to ID 5 regardless of index-1 data.
kaneko_gamecfg #(.SDR_AW(SDR_AW), .DEFAULT_GAME_ID(8'd5)) u_gamecfg
(
	.clk(clk_sys), .rst(rst_por),
	.ioctl_wr(ioctl_wr), .ioctl_index(ioctl_index[7:0]),
	.ioctl_dout(ioctl_dout[7:0]),
	// Force inside the table so every consumer — pages, geometry, inputs and
	// ROM bases — sees the same B.Rap profile and synthesis can prune dead boards.
	.id_force_en(1'b1), .id_force(8'd5),
	.game_id(game_id),

	.pg_wram(PG_WRAM), .pg_v2w0(PG_V2W0), .pg_v2w1(PG_V2W1),
	.pg_spr(PG_SPR), .pg_pal(PG_PAL), .pg_wdog(PG_WDOG), .pg_in(PG_IN),
	.pg_snd(PG_SND), .rom_1mb(ROM_1MB), .blazeon_io(BLAZEON_IO),

	.base_trom0(TROM0_BASE), .base_trom1(TROM1_BASE),
	.base_spr(SPR_BASE), .base_oki(OKI_BASE),

	.v2_dx(V2_DX_CFG), .v2_dy(V2_DY_CFG),
	.view2_2_pri(VIEW2_2_PRI), .spr_pri_f(SPR_PRI_SEL),
	.tile_colbase(TILE_COLBASE_CFG), .spr_colbase(SPR_COLBASE_CFG),
	.two_chips(TWO_CHIPS),

	.spr_count(SPR_COUNT_CFG),
	.spr_xoffs(SPR_XOFFS_CFG), .spr_yoffs(SPR_YOFFS_CFG),
	.visarea_min_y(SPR_MIN_Y), .wide_screen(SPR_WIDE),
	.fliptype(SPR_FLIPTYPE),

	.h_vis(CFG_H_VIS), .v_vis(CFG_V_VIS),
	.v_start(CFG_V_START), .h_sync_start(CFG_HSYNC), .h_start(CFG_H_START),
	.inputs_blazeon(INPUTS_BLAZEON),
	.base_z80(BASE_Z80), .has_z80(HAS_Z80),
	.oki_max_bank(OKI_MAX_BANK), .oki_on_z80(OKI_ON_Z80),
	.calc3_io(CALC3_IO), .base_oki2(OKI2_BASE), .oki2_max_bank(OKI2_MAX_BANK),
	.in_unk_val(IN_UNK_VAL),
	.oki_cen_half(OKI_CEN_HALF),
	.rot_en(ROT_EN), .rot_ccw(ROT_CCW)
);

// WIDE=1, so ioctl_addr counts bytes and advances by two per word.
wire        c3_ee_rd_en, c3_ee_wr_en;
wire [5:0]  c3_ee_rd_addr, c3_ee_wr_addr;
wire [15:0] c3_ee_wr_data;
 // M15 single required asset: unchanged SDRAM prefix followed by local init words.
localparam [26:0] M15_ROM_END = 27'h0f60000;
localparam [26:0] M15_META_END = 27'h0f687b2;
localparam [26:0] M15_EE_END = 27'h0f68832;
wire m15_stream = ioctl_download && (ioctl_index == 16'd0);
wire m15_tail_write = m15_stream && ioctl_wr && !ioctl_addr[0];
wire m15_dma_write = m15_tail_write && ioctl_addr >= M15_ROM_END && ioctl_addr < M15_META_END;
wire m15_ee_write = m15_tail_write && ioctl_addr >= M15_META_END && ioctl_addr < M15_EE_END;
wire [15:0] m15_dma_addr = ioctl_addr[15:0] - M15_ROM_END[15:0];
wire [6:0] m15_ee_addr = ioctl_addr[6:0] - M15_META_END[6:0];
reg [15:0] m15_mcu_checksum = 16'd0;
reg m15_tail_complete = 1'b0;
always @(posedge clk_sys) begin
    if (!pll_locked) begin
        m15_mcu_checksum <= 16'd0;
        m15_tail_complete <= 1'b0;
    end else if (m15_tail_write && ioctl_addr == M15_EE_END) begin
        m15_mcu_checksum <= ioctl_dout;
        m15_tail_complete <= 1'b1;
    end
end
wire [5:0] bk_addr_hps = m15_ee_write ? m15_ee_addr[6:1] : ioctl_addr[6:1];
wire [5:0]  bk_addr = (c3_ee_rd_en && !m15_ee_write) ? c3_ee_rd_addr : bk_addr_hps;
wire [15:0] bk_din  = ioctl_dout;
wire        bk_we   = (ioctl_download && ioctl_wr && nv_sel) || m15_ee_write;
wire [15:0] bk_q;

// Driven only during an upload; hps_io ignores it otherwise, and gating it
// keeps the EEPROM's read port out of the picture the rest of the time.
assign ioctl_din = ioctl_upload ? bk_q : 16'd0;

// THE FRAMEWORK ASKS; THE CORE ONLY HAS TO SAY YES
//
// There is no menu entry to add. For arcade cores MiSTer checks
// UIO_CHK_UPLOAD each time the OSD is opened (menu.cpp MENU_SAVE_CHECK) and
// writes the file if the core says it has something — that is what "Autosave
// flushes when you open the OSD" actually is. hps_io answers that check from
// ioctl_upload_req, so all the core does is raise it when the EEPROM changes.
//
// Held rather than pulsed, and cleared when the upload finishes: hps_io latches
// the rising edge, so a write that happens while a save is already in flight
// still produces a fresh edge afterwards and is not lost.
wire bk_dirty;
reg  bk_save_req;
reg  bk_dirty_clr;
reg  upload_d;
always @(posedge clk_sys) begin
    upload_d <= ioctl_upload;
    bk_dirty_clr <= 1'b0;
    if (rst_por) begin
        bk_save_req <= 1'b0;
        bk_dirty_clr <= 1'b0;
    end else if (bk_dirty && !bk_save_req) begin
        // Capture this mutation and acknowledge exactly once.
        bk_save_req <= 1'b1;
        bk_dirty_clr <= 1'b1;
    end else if (upload_d && !ioctl_upload) begin
        bk_save_req <= 1'b0; // current image was taken
    end
end

// Dirty is not cleared while a save is in flight. A later EEPROM mutation
// therefore remains pending and produces a second upload request after the
// current upload completes.

wire rst_por = ~pll_locked;
wire rst_sys = rst_por | RESET | status[12] | buttons[1];

// ------------------------------------------------------------------ HPS





wire pause_button = joystick_0[8] | joystick_1[8] | joystick_2[8];
// Pause is a STATE, not the raw controller level.  Toggle once on each
// distinct rising edge so a held/pulsed button cannot make the pause overlay
// chatter on and off.  Every paused subsystem consumes this same latched bit.
reg pause_button_d;
reg pause;
always @(posedge clk_sys) begin
    if (rst_sys) begin
        pause_button_d <= pause_button; // held pause cannot toggle immediately on reset exit
        pause          <= 1'b0;
    end else begin
        pause_button_d <= pause_button;
        if (pause_button && !pause_button_d)
            pause <= ~pause;
    end
end
localparam int unsigned SDR_COL = 10;
localparam int unsigned SDR_AW  = 2 + 13 + SDR_COL;   // 25
// FIVE ports, not one. The controller sizes its arbiter state from NP, and at
// NP=1 that state is a single bit while the logic indexes three — it does not
// elaborate. Five is also the configuration its testbench covers, so this build
// runs the arrangement that is actually verified. Port 0 is the tile fetch;
// 1..4 are tied idle and cost nothing but arbiter slots.
// TEN. The tenth is the CALC3 board's second OKI, which fetches its own
// samples from its own region. It was going to be the sprite bitmap; that move
// is blocked on SDRAM bandwidth (D5), and this is a better use of the port
// meanwhile.
localparam int unsigned NPORTS  = 10;


wire              ldr_wr_req, ldr_wr_ack;
wire [SDR_AW:1]   ldr_wr_addr;
wire [15:0]       ldr_wr_din;
wire [1:0]        ldr_wr_be;

wire              p0_req;          // tile feeder, layer 0
wire [SDR_AW:1]   p0_addr;
wire              p1_req;          // 68000 ROM fetch
wire [SDR_AW:1]   p1_addr;
wire              p2_req, p3_req, p4_req;   // tile feeder, one per layer
wire [SDR_AW:1]   p2_addr, p3_addr, p4_addr;
wire              p5_req;                   // OKI M6295 sample fetch
wire [SDR_AW:1]   p5_addr;
// The Z80's program fetch. It used to be 48 KB of block RAM filled by snooping
// the loader, which cost 48 of the device's 553 M10K blocks and did not fit --
// see the header of kaneko_z80rom.sv for why those 48 were a cliff rather than
// a slope. It reads through a 256-byte cache now, like the 68000 does.
wire              p8_req;
wire [SDR_AW:1]   p8_addr;
// Second OKI sample fetch, CALC3 board only. Idle on every other game.
wire              p9_req;
wire [SDR_AW:1]   p9_addr;
// Two ports for the sprite ROM, not one: a sprite row needs a block from each
// half of its address space and they are fetched CONCURRENTLY. See the header
// of kaneko_sprrom for the derivation of that pattern.
wire [1:0]            p67_req;
wire [1:0][SDR_AW:1]  p67_addr;
wire [1:0]            p67_ack;
wire [1:0][63:0]      p67_dout;
// SDRAM OCCUPANCY, MEASURED ON THE BOARD.
//
// The sprite bitmap has to leave block RAM before Tier 3 is reachable -- see
// D5 -- and whether SDRAM has room for it is the open question. The estimates
// say no by a margin small enough to be inside their own error: bus efficiency
// was measured on wandering cursors rather than row-local runs, and the tile
// and write demands are both derived rather than observed.
//
// This counts what the arbiter actually grants, per scanline, in the 96 MHz
// domain. A line is 768 fast clocks, so the counters fit 16 bits with room and
// the number reads directly as occupancy.
wire [NPORTS-1:0] sdr_dbg_req = '0, sdr_dbg_grant = '0;



wire [NPORTS-1:0]       p_ack_bus;
wire [NPORTS-1:0][63:0] p_dout_bus;
wire              p0_ack  = p_ack_bus[0];
wire [63:0]       p0_dout = p_dout_bus[0];
wire              p1_ack  = p_ack_bus[1];
wire [63:0]       p1_dout = p_dout_bus[1];
wire              p2_ack  = p_ack_bus[2];
wire [63:0]       p2_dout = p_dout_bus[2];
wire              p3_ack  = p_ack_bus[3];
wire [63:0]       p3_dout = p_dout_bus[3];
wire              p4_ack  = p_ack_bus[4];
wire [63:0]       p4_dout = p_dout_bus[4];
wire              p5_ack  = p_ack_bus[5];
wire [63:0]       p5_dout = p_dout_bus[5];
wire              p9_ack  = p_ack_bus[9];
wire [63:0]       p9_dout = p_dout_bus[9];
assign p67_ack  = {p_ack_bus[7],  p_ack_bus[6]};
assign p67_dout = {p_dout_bus[7], p_dout_bus[6]};

kaneko_sdram_x2 #(.NP(NPORTS), .AW(SDR_AW)) u_sdr_x2
(
	.clk_fast(clk_sdram),

	.s_req  (rom_loaded ? {p9_req, p8_req, p67_req, p5_req, p4_req, p3_req, p2_req, p1_req, p0_req}
	                    : {NPORTS{1'b0}}),
	.s_addr ({p9_addr, p8_addr, p67_addr, p5_addr, p4_addr, p3_addr, p2_addr, p1_addr, p0_addr}),
	// No port writes yet: the sprite bitmap will be the first, and until it
	// exists every master is a reader. Driven explicitly rather than left off
	// the instance -- an omitted input is tied to GND without an error, which
	// is how the per-game memory map shipped broken for eleven commits.
	.s_we   ({NPORTS{1'b0}}),
	.s_din  ({NPORTS{16'd0}}),
	.s_be   ({NPORTS{2'b11}}),
	.s_ack  (p_ack_bus),
	.s_dout (p_dout_bus),

	.s_wr_req(ldr_wr_req), .s_wr_addr(ldr_wr_addr), .s_wr_din(ldr_wr_din),
	.s_wr_be(ldr_wr_be),   .s_wr_ack(ldr_wr_ack),

	.f_req(f_req), .f_addr(f_addr), .f_ack(f_ack), .f_dout(f_dout),
	.f_we(f_we), .f_din(f_din), .f_be(f_be),
	.f_wr_req(f_wr_req), .f_wr_addr(f_wr_addr), .f_wr_din(f_wr_din),
	.f_wr_be(f_wr_be),   .f_wr_ack(f_wr_ack)
);

wire m15_prefix_loaded;
assign rom_loaded = m15_prefix_loaded && m15_tail_complete;
brap_pocket_rom_loader_seq_candidate #(.SDR_AW(SDR_AW), .FIFO_DEPTH(64), .WAIT_MARGIN(32)) u_loader
(
	.clk(clk_sys), .rst(~pll_locked), .mem_ready(mem_ready),
	.ioctl_download(ioctl_download && (!m15_stream || ioctl_addr < M15_ROM_END)), .ioctl_index(ioctl_index),
	.ioctl_wr(ioctl_wr), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout),
	.ioctl_wait(ioctl_wait),
	.sdr_wr_req(ldr_wr_req), .sdr_wr_addr(ldr_wr_addr),
	.sdr_wr_din(ldr_wr_din), .sdr_wr_be(ldr_wr_be), .sdr_wr_ack(ldr_wr_ack),
	.rom_loaded(m15_prefix_loaded), .overflow(ldr_overflow)
);

// -------------------------------------------------------------------- CPU
// 12 MHz from the 48 MHz core clock: the CPU clock is clk/4 and enPhi1/enPhi2
// are its two halves, two cycles apart. 12 MHz is PCB-verified — MAME
// annotates explbrkr's 68000 as XTAL(12'000'000) "verified on pcb".
reg [1:0] cpu_phase=0;
always @(posedge clk_sys) if(rst_por) cpu_phase<=0; else cpu_phase<=cpu_phase+2'd1;
wire enPhi1 = (cpu_phase == 2'd0) && !pause;
wire enPhi2 = (cpu_phase == 2'd2) && !pause;

// Held in reset until the ROM is in SDRAM. Fetching before then reads whatever
// the module powered up with, and the 68000 would take that as its reset
// vectors — a crash with no evidence of why.
wire cpu_rst = rst_sys | ~rom_loaded;

wire        ASn, LDSn, UDSn, eRWn, DTACKn;
wire [15:0] oEdb, iEdb;
wire [23:1] eab;
wire [2:0]  cpu_fc;
wire [2:0]  cpu_ipl_n;
wire        cpu_vpa_n, cpu_iack;

fx68k u_cpu
(
	.clk(clk_sys), .HALTn(1'b1),
	.extReset(cpu_rst), .pwrUp(cpu_rst),
	.enPhi1(enPhi1), .enPhi2(enPhi2),
	.eRWn(eRWn), .ASn(ASn), .LDSn(LDSn), .UDSn(UDSn),
	.E(), .VMAn(), .FC0(cpu_fc[0]), .FC1(cpu_fc[1]), .FC2(cpu_fc[2]),
	.BGn(), .oRESETn(), .oHALTEDn(),
	.DTACKn(DTACKn), .VPAn(cpu_vpa_n), .BERRn(1'b1),
	.BRn(1'b1), .BGACKn(1'b1),
	.IPL0n(cpu_ipl_n[0]), .IPL1n(cpu_ipl_n[1]), .IPL2n(cpu_ipl_n[2]),
	.iEdb(iEdb), .oEdb(oEdb), .eab(eab)
);

wire        vram0_we, vram1_we, spr_we, pal_we;
wire        ym0_we, ym1_we, eeprom_we, oki_we;
wire [7:0]  oki_din, oki_dout;
wire        oki2_we, okibk_we;
wire [3:0]  ym_addr;
wire [7:0]  ym_din, eeprom_din;
wire        v2r0_we, v2r1_we, sprreg_we, sprreg2_we;
wire [15:0] q_sprreg2;
wire [12:0] vmem_addr;
wire [15:0] vmem_din;
wire [3:0]  reg_addr;
wire [15:0] reg_din;
wire [15:0] q_vram0, q_vram1, q_spr, q_pal;
wire [15:0] q_v2r0, q_v2r1, q_sprreg;

// VIEW2 video-side ports: a tile entry {code, attr} and a scroll word per
// layer, per chip.
wire [9:0]  c0_t0_addr, c0_t1_addr, c1_t0_addr, c1_t1_addr;
wire [31:0] c0_t0_q,    c0_t1_q,    c1_t0_q,    c1_t1_q;
wire [10:0] c0_s0_addr, c0_s1_addr, c1_s0_addr, c1_s1_addr;
wire [15:0] c0_s0_q,    c0_s1_q,    c1_s0_q,    c1_s1_q;
wire [255:0] v2r0_flat, v2r1_flat, sprreg_flat;
wire        unmapped_hit;
wire [23:1] unmapped_addr;

brap_pocket_bus #(.SDR_AW(SDR_AW), .ROM_BASE(25'd0)) u_bus
(
	.sram_a(sram_a),
 .sram_dq_in(sram_dq_in),
 .sram_dq_out(sram_dq_out),
 .sram_dq_oe(sram_dq_oe),
 .sram_oe_n(sram_oe_n),
 .sram_we_n(sram_we_n),
 .sram_ub_n(sram_ub_n),
 .sram_lb_n(sram_lb_n),
 .clk(clk_sys), .rst(cpu_rst),
	.eab(eab), .ASn(ASn), .LDSn(LDSn), .UDSn(UDSn), .eRWn(eRWn),
	.oEdb(oEdb), .iEdb(iEdb), .DTACKn(DTACKn), .cpu_space(cpu_iack),

	.rom_req(p1_req), .rom_addr(p1_addr), .rom_ack(p1_ack), .rom_dout(p1_dout),

	.vram0_we(vram0_we), .vram1_we(vram1_we), .spr_we(spr_we), .pal_we(pal_we),
	.vmem_addr(vmem_addr), .vmem_din(vmem_din),
	.vram0_q(q_vram0), .vram1_q(q_vram1), .spr_q(q_spr), .pal_q(q_pal),

	.ym0_we(ym0_we), .ym1_we(ym1_we), .ym_addr(ym_addr), .ym_din(ym_din),
	.ym0_q(ym0_q), .ym1_q(ym1_q),
	.eeprom_we(eeprom_we), .eeprom_din(eeprom_din),
	.oki_we(oki_we), .oki_din(oki_din), .oki_dout(oki_dout),
	.oki2_we(oki2_we), .okibk_we(okibk_we), .oki2_dout(oki2_dout),
	.hit_we(hit_we), .hit_addr(hit_addr), .hit_dout(hit_dout),
	.mcu_we(mcu_we), .mcu_addr(mcu_addr), .mcu_dout(mcu_dout),
	.calc3_strobe(calc3_strobe), .calc3_io(CALC3_IO),

	.v2r0_we(v2r0_we), .v2r1_we(v2r1_we), .sprreg_we(sprreg_we),
	.sprreg2_we(sprreg2_we), .sprreg2_q(q_sprreg2),
	.reg_addr(reg_addr), .reg_din(reg_din),
	.v2r0_q(q_v2r0), .v2r1_q(q_v2r1), .sprreg_q(q_sprreg),

	// EVERY window page, from the game table. These were declared on the bus
	// and connected by nothing for eleven commits: Quartus said so in the
	// build report every time —
	//
	//   pg_wram  Input  Warning  Declared by entity but not connected by
	//                            instance ... the port will be connected to GND
	//
	// — and nobody read it. The game table computed all seven pages and drove
	// a set of wires that went nowhere.
	.pg_wram(PG_WRAM), .pg_v2w0(PG_V2W0), .pg_v2w1(PG_V2W1),
	.pg_spr(PG_SPR), .pg_pal(PG_PAL), .pg_wdog(PG_WDOG), .pg_in(PG_IN),
	.pg_snd(PG_SND), .rom_1mb(ROM_1MB), .blazeon_io(BLAZEON_IO),
	.snd_we(z80_latch_we), .snd_din(z80_latch_din),

	// Inputs are per-game below. EEPROM/NVRAM is implemented separately and
	// CALC3 copies its 93C46 image through the shared-RAM command path.
	.in_p1(in_p1), .in_p2(in_p2),
	// The fourth word: Explosive Breaker has a port at e00006 that MAME
	// declares and leaves entirely empty, so it reads 0x0000, not 0xffff.
	// Magical Crystals has no such port at all.
	.in_system(in_system), .in_unk(IN_UNK_VAL),

	.unmapped_hit(unmapped_hit), .unmapped_addr(unmapped_addr)
);

// Video-side read ports. Only the palette is consumed in this build; the
// others are wired so the memories are real and the CPU's writes go somewhere.
wire [10:0] pal_rd_addr;
wire [15:0] pal_rd_q;

// B.Rap Boys has one VIEW2 chip. Compile out the second shared-core window so
// the FPGA matches the board and does not spend M10Ks on nonexistent VRAM.
brap_pocket_vmem #(.CHIPS(1)) u_vmem
(
	.clk(clk_sys),
	.cpu_addr(vmem_addr), .cpu_din(vmem_din),
	.we_vram0(vram0_we), .we_vram1(vram1_we),
	.we_spr(spr_we), .we_pal(pal_we),
	.uds(~UDSn), .lds(~LDSn),
	.q_vram0(q_vram0), .q_vram1(q_vram1), .q_spr(q_spr), .q_pal(q_pal),
	.c0_t0_addr(c0_t0_addr), .c0_t0_q(c0_t0_q),
	.c0_t1_addr(c0_t1_addr), .c0_t1_q(c0_t1_q),
	.c0_s0_addr(c0_s0_addr), .c0_s0_q(c0_s0_q),
	.c0_s1_addr(c0_s1_addr), .c0_s1_q(c0_s1_q),
	.c1_t0_addr(c1_t0_addr), .c1_t0_q(c1_t0_q),
	.c1_t1_addr(c1_t1_addr), .c1_t1_q(c1_t1_q),
	.c1_s0_addr(c1_s0_addr), .c1_s0_q(c1_s0_q),
	.c1_s1_addr(c1_s1_addr), .c1_s1_q(c1_s1_q),
	.spr_addr(spr_ram_addr), .spr_q(spr_ram_q),
	.pal_addr(pal_rd_addr), .pal_q(pal_rd_q)
);

// ------------------------------------------------------------- sound / EEPROM
//
// Two YM2149s at 12 MHz / 6, "verified on pcb". Only their register files
// matter today — the sound outputs are not connected yet — but they cannot be
// stubbed, because the EEPROM hangs off chip 1's ports:
//
//     CS   YM2149 #1 port B, written at 40021e
//     DO   YM2149 #1 port A, read at 40021c
//
// and the CLK/DI half arrives separately at d00001. The game reads real data
// back out during boot and will not finish its self-test without it.
//
// jt49 rather than a hand-rolled register file: it already models the port
// direction bits and the per-register read masks, and it is the sound chip this
// core will use anyway.
// B.Rap-only production specialization: the CALC3 PCB has no YM2149s.
// The shared Kaneko source used to keep a 2 MHz YM divider and two JT49s alive
// even though their bus selects are impossible for game ID 5.  Do not spend
// logic/RAM or create ghost sound hardware on this board.

// The OKI gets its own enable rather than sharing the YM2149s'. Its clock is a
// per-game fact — 2 MHz on Explosive Breaker and Magical Crystals, 1 MHz on
// Wing Force — and getting it wrong plays every sample an octave out, which
// sounds like a bad ROM rather than a bug in the core. Counting to 48 keeps
// both taps evenly spaced; a mask on a 24-counter would not.
reg [5:0] oki_div;
always @(posedge clk_sys) oki_div <= (oki_div == 6'd47) ? 6'd0 : oki_div + 6'd1;
wire oki_cen = (oki_div == 6'd0) || (!OKI_CEN_HALF && oki_div == 6'd24);

// oki1: byte 0x4c0000 on explbrkr, 0x500000 on mgcrystl (its kan_spr is
// larger). Word addresses.

wire [7:0] ym0_q, ym1_q;
wire [7:0] ym0_iob_out;
wire [9:0] ym0_snd, ym1_snd;

// Two 10-bit unsigned levels summed to 11 bits, then shifted up to fill the
// framework's 16-bit sample. Both chips are routed to the same speaker at the
// same gain in MAME (add_route(ALL_OUTPUTS, "mono", 0.5) each), so a plain sum
// is the right mix and the 0.5 is just MAME avoiding clipping its own bus.
wire [10:0] ym_sum = {1'b0, ym0_snd} + {1'b0, ym1_snd};

// Both parts made signed before mixing. jt49's level is unsigned around a
// midpoint; jt6295's sample is already signed. AUDIO_S is 1 accordingly.
wire signed [11:0] ym_ctr = $signed({1'b0, ym_sum}) - 12'sd1024;
// The CALC3 board has no YM2149 and two OKIs; every other board has two
// YM2149s and one OKI. Summing all three unconditionally is right for both:
// the parts that do not exist are held silent by their own reset, and MAME
// routes both OKIs at the same level on shogwarr.
wire signed [16:0] ym_mix_term = CALC3_IO ? 17'sd0 : {{3{ym_ctr[11]}}, ym_ctr, 2'd0};
wire signed [16:0] snd_mix = ym_mix_term                          // YM absent on CALC3
                           + {{3{oki_snd[13]}}, oki_snd}          // OKI 1
                           + {{3{oki2_snd[13]}}, oki2_snd};       // OKI 2
// SCALED UP, BECAUSE THE HEADROOM IS FOR A SUM THAT NEVER HAPPENS.
//
// This was snd_mix[16:1] -- a straight halving -- which reserves room for both
// chips at full tilt. Explosive Breaker keeps BOTH YM2149 volumes at zero and
// plays its entire soundtrack through the OKI, so in practice the sum is just
// the OKI at +/-8192, halved to +/-4096: 18 dB below full scale, and 12 dB
// below the Blaze On board's +/-16384. That went unnoticed until Blaze On had
// any sound at all to compare against.
//
// The real bound is tighter than the widths suggest. jt49's two 10-bit
// unsigned levels sum to 0..2046, so ym_ctr is about +/-1024 and its shift by
// two is +/-4096; jt6295's sample is +/-8192. The worst case is +/-12288, so
// doubling cannot reach +/-32767 -- but it is saturated rather than trusted,
// because a silent overflow inverts the waveform and sounds like a broken
// chip rather than a loud one.
// TWO MORE DOUBLINGS THAN THE ARITHMETIC CALLS SAFE, DELIBERATELY.
//
// Equalising the two boards' theoretical full scale was the wrong target.
// jt6295's sample is 14-bit and jt51's is 16-bit, so the YM2151 board is 4x
// louder before any gain, and MAME widens that further: Blaze On routes its
// YM2151 at 1.0 while Explosive Breaker routes everything at 0.5. Some of the
// difference is therefore authentic.
//
// The rest is that the OKI's full scale is theoretical. ADPCM samples carry
// their own volume attenuation and rarely approach +/-8192, while the YM2151
// really does use its range -- so matching the peaks left EB obviously quieter
// by ear. This scales past the point where the sum can be proven not to clip
// and relies on the saturation below, which is a judgement rather than a
// derivation: a rare clipped peak is a better trade than a soundtrack nobody
// can hear.
//
// That empirical gain applies only to the older Tier-1 path below.
// Tier-1 keeps its established empirical gain/saturation path.
// CALC3/B.Rap no longer uses this direct low-rate mix: the two native OKI
// streams are summed and reconstructed once by brap_mame_cubic_resampler.
// MAME's normalization and 0.5 route imply final signed-16 PCM = native_sum*8;
// that exact gain and saturation live inside the shared B.Rap resampler.
wire signed [18:0] snd_gain = ({{2{snd_mix[16]}}, snd_mix} <<< 2);
wire signed [15:0] mix_raw = (snd_gain >  19'sd32767) ? 16'sh7fff
                           : (snd_gain < -19'sd32768) ? -16'sh8000
                                                     : snd_gain[15:0];
wire [15:0] ym_mix = CALC3_IO ? brap_pcm48 : mix_raw;

// Blaze On board: the YM2151 in stereo, plus the OKI on Wing Force, which puts
// it on the Z80's I/O ports rather than the 68000's bus. Halved, because
// 32768 + 8192 does not fit a 16-bit sample and a quiet mix is recoverable
// where a clipped one is not.
wire signed [16:0] z80_sum_l = {{3{oki_snd[13]}}, oki_snd} + {ym2151_l[15], ym2151_l};
wire signed [16:0] z80_sum_r = {{3{oki_snd[13]}}, oki_snd} + {ym2151_r[15], ym2151_r};
wire [15:0] z80_mix_l = z80_sum_l[16:1];
wire [15:0] z80_mix_r = z80_sum_r[16:1];
// ZERO IN THE UPPER BITS, NOT ONES. MAME's read handler is
//
//     u8 kaneko16_state::eeprom_r() { return m_eeprom->do_read(); }
//
// and do_read() returns 0 or 1, so the byte the game sees is 0x00 or 0x01 --
// the other seven bits are not "unused and pulled high", they are zero. Both
// boards read the EEPROM this way: bakubrkr and mgcrystl each wire
// m_ym2149[1]->port_a_read_callback() to it, with MAME's own comment reading
// "inputs A: 0,EEPROM bit read".
//
// This is the third time today the same mistake has surfaced -- the P1/P2/
// SYSTEM words, the fourth input word, and now here. A bit that is not there
// reads ZERO, and driving it high is invisible on a game that tests only the
// bit it wants and fatal on one that compares the byte.
wire [7:0] ym1_ioa_in = {7'h00, eeprom_do};
wire [7:0] ym1_iob_out;

// No YM2149 devices exist on B.Rap's CALC3 board.  Tie the legacy shared-core
// signals to their inert values so synthesis removes the chips completely.
assign ym0_q       = 8'h00;
assign ym1_q       = 8'h00;
assign ym0_snd     = 10'd0;
assign ym1_snd     = 10'd0;
assign ym0_iob_out = 8'h00;
assign ym1_iob_out = 8'h00;

// eeprom_w at d00001 carries clk and di; they are held between writes, so they
// are latched rather than pulsed.
reg [7:0] eeprom_ctl;
always @(posedge clk_sys) begin
	if (cpu_rst)        eeprom_ctl <= 8'd0;
	else if (eeprom_we) eeprom_ctl <= eeprom_din;
end

wire eeprom_do=1'b1; // fixed B.Rap profile has no serial EEPROM/YM port
// CALC3 shares the EEPROM backup read port declared with the HPS backup mux.
// Do not redeclare/mux c3_ee_rd_* here: bk_addr already selects CALC3 while
// its init copy is active. The duplicate declarations made the production
// top inconsistent even though the CPU-only harness could still build.
brap_pocket_eeprom u_eeprom
(
	.clk(clk_sys), .rst(rst_por),
	.bk_addr(bk_addr), .bk_din(bk_din), .bk_we(bk_we & ~c3_ee_rd_en), .bk_q(bk_q),
	.int_we(c3_ee_wr_en), .int_addr(c3_ee_wr_addr), .int_din(c3_ee_wr_data),
	.dirty(bk_dirty), .dirty_clr(bk_dirty_clr)
);

// --------------------------------------------------------------- OKI M6295
//
// This is the whole soundtrack. The YM2149s are wired up and audible in
// principle, but explbrkr sets all their channel volumes to zero at frame 229
// and never raises them — it uses those chips for the EEPROM's port pins and
// nothing else. Everything you hear is samples from here.
//
// Shared first-OKI declaration. On the CALC3/B.Rap path the device below is
// configured separately for the board's 2 MHz M6295 clock with PIN7 LOW.
wire [17:0] oki_rom_addr;
wire oki_rom_adpcm, oki_adpcm_capture; wire [1:0] oki_rom_voice;
wire [17:0] oki_preload_addr; wire [3:0] oki_preload_mask; wire oki_preload_ready;
wire [7:0]  oki_rom_data;
wire [0:0]  oki_rom_ok;
wire signed [13:0] oki_snd_interp, oki_snd_raw;
wire signed [13:0] oki_snd = oki_snd_raw;
wire oki_sample_native, oki2_sample_native;
wire signed [14:0] brap_native_sum;
wire signed [15:0] brap_pcm48;
wire brap_pcm_ce;

// Bank switching: chip 0's port B drives oki_bank0_w<7>, and the OKI's window
// is laid out by common_oki_bank_install(0, 0x20000, 0x20000):
//
//   0x00000-0x1ffff   fixed, the first 128 KB of the region
//   0x20000-0x3ffff   bank b at region offset 0x20000 * (b + 1)
//
// Bank 7 aliases bank 6 — MAME fills the entries past max_bank with the last
// block, because the ROM is 1 MB and only seven banked windows fit above the
// fixed one.
// MAX_BANK follows from the oki1 region length and is a per-game fact — see
// the note in kaneko_oki_bank.sv. It is a per-game fact and now comes from the
// game table with everything else that differs across the driver: 7 for
// Explosive Breaker's 1 MB, 3 for Wing Force's 512 KB, 1 for Magical Crystals'
// 256 KB. It was a parameter fixed at 7, which would have played the wrong
// sample on two of the three rather than failing.
// WHO ACTUALLY DRIVES THE CHIP. Named once and used by both the chip and the
// debug overlay, because they disagreed: the overlay counted kaneko_bus's
// `oki_we` while Wing Force drives the OKI from the Z80, so its row read zero
// no matter what the Z80 did. A census of the wrong signal returns zero and
// looks exactly like an answer -- the failure CLAUDE.md's rule 6 is about.
wire       oki_we_eff  = OKI_ON_Z80 ? z80_oki_we  : oki_we;
wire [7:0] oki_din_eff = OKI_ON_Z80 ? z80_oki_din : oki_din;

// CALC3's e00001 bank register is independent of the Tier-1 YM2149 port.
reg [7:0] okibk_q;
always @(posedge clk_sys) begin
	if (rst_sys)       okibk_q <= 8'd0;
	else if (okibk_we) okibk_q <= oki_din;
end

wire [23:0] oki_region_addr_generic;
kaneko_oki_bank u_okibank
(
	.chip_addr(oki_rom_addr),
	.max_bank(OKI_MAX_BANK),
	.bank(OKI_ON_Z80 ? z80_oki_bank : ym0_iob_out[2:0]),
	.region_addr(oki_region_addr_generic)
);

// B.Rap: common_oki_bank_install(0, 0x30000, 0x10000).
// Banks 13..15 alias the final 64 KiB block, exactly as MAME configures them.
// MAME shogwarr_oki_bank_w: chip 0 is the UPPER nibble.
wire [3:0] bb_bank0 = okibk_q[7:4];
wire [3:0] bb_bank0_c = (bb_bank0 >= 4'd13) ? 4'd12 : bb_bank0;
wire [23:0] bb_oki0_region = (oki_rom_addr[17:16] == 2'b11)
	? (24'h30000 + ({20'd0,bb_bank0_c} << 16) + {8'd0,oki_rom_addr[15:0]})
	: {6'd0,oki_rom_addr};
wire [23:0] oki_region_addr = (game_id == 8'd5) ? bb_oki0_region : oki_region_addr_generic;
wire [23:0] bb_oki0_preload_region = (oki_preload_addr[17:16] == 2'b11)
	? (24'h30000 + ({20'd0,bb_bank0_c} << 16) + {8'd0,oki_preload_addr[15:0]})
	: {6'd0,oki_preload_addr};
wire [23:0] oki_preload_region = (game_id == 8'd5) ? bb_oki0_preload_region : {6'd0,oki_preload_addr};

// One byte port from SDRAM, the same feeder the tile layers use. The OKI reads
// a nibble per sample at 15 kHz across four channels — a few tens of kB a
// second, against the tile path's tens of megabytes.
wire [15:0] oki1_dbg_bad,oki1_dbg_lat; wire [23:0] oki1_dbg_addr;
wire [1:0] oki1_dbg_voice; wire oki1_dbg_sticky; wire [3:0] oki1_dbg_res; wire [15:0] oki1_dbg_cap,oki1_dbg_ctrl; wire [23:0] oki1_dbg_last;
brap_pocket_okicache_mlab #(.SDR_AW(SDR_AW)) u_okirom
(
	.clk(clk_sys), .rst(rst_sys),
	.req_addr(oki_region_addr), .req_adpcm(oki_rom_adpcm), .adpcm_capture(oki_adpcm_capture), .req_voice(oki_rom_voice),
	.preload_addr(oki_preload_region), .preload_mask(oki_preload_mask), .preload_ready(oki_preload_ready),
	.base_addr(OKI_BASE),
	.req_data(oki_rom_data),
	.ready(oki_rom_ok[0]),
	.sdr_req(p5_req), .sdr_addr(p5_addr),
	.sdr_ack(p5_ack), .sdr_dout(p5_dout), .dbg_bad_count(oki1_dbg_bad),.dbg_max_wait(oki1_dbg_lat),.dbg_first_bad_addr(oki1_dbg_addr),.dbg_first_bad_voice(oki1_dbg_voice),.dbg_bad_sticky(oki1_dbg_sticky),.dbg_resident(oki1_dbg_res),.dbg_adpcm_count(oki1_dbg_cap),.dbg_ctrl_miss(oki1_dbg_ctrl),.dbg_last_addr(oki1_dbg_last)
);

// ------------------------------------------- hit calculator and MCU RAM
// The CALC3 board only. Both are inert on every other game: the decode is
// gated by calc3_io, so nothing else can reach them, and the MCU RAM's block
// memory is the only cost they carry when idle.
wire        hit_we, mcu_we;
wire [5:0]  hit_addr;
wire [15:0] hit_dout;
wire [15:0] mcu_addr, mcu_dout;
wire [3:0]  calc3_strobe;

// A free-running LFSR for the calculator's random register. The oracle returns
// machine().rand() there, so there is nothing to agree with -- only a
// requirement that it not be constant, which a tie to zero would make it.
// Maximal-length 16-bit, taps 16,14,13,11.
reg [15:0] hit_lfsr;
always @(posedge clk_sys) begin
	if (rst_sys) hit_lfsr <= 16'hace1;
	else hit_lfsr <= {hit_lfsr[14:0],
	                  hit_lfsr[15] ^ hit_lfsr[13] ^ hit_lfsr[12] ^ hit_lfsr[10]};
end

brap_pocket_hit_type2_candidate u_hit
(
	.clk(clk_sys), .rst(rst_sys),
	.addr(hit_addr), .din(oEdb), .we(hit_we),
	.uds(~UDSn), .lds(~LDSn), .dout(hit_dout),
	.rnd(hit_lfsr)
);

// 64 KB dual-port shared RAM. The 68000 owns the word port while CALC3
// owns the byte port, matching MAME's shared m_mcuram without stealing CPU cycles.
wire c3_cmd_ram_en, c3_cmd_ram_we, c3_dma_ram_en, c3_dma_ram_we, c3_save_ram_en;
wire [15:0] c3_cmd_ram_addr, c3_dma_ram_addr, c3_save_ram_addr;
wire [7:0] c3_cmd_ram_wdata, c3_dma_ram_wdata, c3_ram_rdata;
wire c3_ram_en = c3_save_ram_en | c3_dma_ram_en | c3_cmd_ram_en;
wire c3_ram_we = c3_save_ram_en ? 1'b0 : (c3_dma_ram_en ? c3_dma_ram_we : c3_cmd_ram_we);
wire [15:0] c3_ram_addr = c3_save_ram_en ? c3_save_ram_addr : (c3_dma_ram_en ? c3_dma_ram_addr : c3_cmd_ram_addr);
wire [7:0] c3_ram_wdata = c3_dma_ram_en ? c3_dma_ram_wdata : c3_cmd_ram_wdata;
wire mcu_cpu_en = CALC3_IO && !ASn && (~LDSn || ~UDSn) && (eab[23:16] == 8'h20);
logic c3_cmd_ram_ready;
always_ff @(posedge clk_sys) c3_cmd_ram_ready <= cpu_rst ? 1'b0 : (c3_cmd_ram_en && !c3_cmd_ram_ready);

brap_pocket_mcuram_striped_candidate u_mcuram (
	.clk(clk_sys), .cpu_en(mcu_cpu_en), .cpu_we(mcu_we),
	.cpu_be({~UDSn,~LDSn}), .cpu_addr(mcu_addr[14:0]), .cpu_din(oEdb), .cpu_dout(mcu_dout),
	.mcu_en(c3_ram_en), .mcu_we(c3_ram_we), .mcu_addr(c3_ram_addr),
	.mcu_din(c3_ram_wdata), .mcu_dout(c3_ram_rdata)
);

// MAME services CALC3 at 59.1854 Hz. This divider schedules protection only;
// it does not alter the 68000, video, or gameplay clocks.
logic [19:0] c3_tick_ctr;
wire c3_run_tick = !pause && (c3_tick_ctr == 20'd811010);
always_ff @(posedge clk_sys) begin
	if (cpu_rst) c3_tick_ctr <= 0;
	else if (!pause) c3_tick_ctr <= c3_run_tick ? 20'd0 : c3_tick_ctr + 1'b1;
end

wire c3_init_done, c3_xfer_valid, c3_dma_ready, c3_ee_save_start, c3_ee_save_done, c3_ee_save_busy;
// M15 World runtime data: no game-derived initialization in the bitstream.
localparam integer C3_DATA_BYTES = 34474;
localparam integer C3_TABLES = 44;
wire [7:0] c3_xfer_table, c3_xfer_unk;
wire [15:0] c3_xfer_addr, c3_dsw, c3_ee, c3_cmd_off, c3_poll, c3_crc_addr;
wire [31:0] c3_write_addr, c3_dma_write_addr;
kaneko_calc3_cmd u_calc3_cmd (
	.clk(clk_sys), .reset(cpu_rst), .com_strobe(calc3_strobe), .run_tick(c3_run_tick), .mcu_crc(m15_mcu_checksum),
	// MAME CALC3 writes ~DSW1 each service. B.Rap's physical SW1 is:
	// b0 Flip Screen, b1 Service, b2 Switch Test, b4 Coin Slots, b5 Players,
	// b7:6 Difficulty. The MCU wants the INVERTED physical DSW byte, so an OSD
	// On bit is written as 1 here. VIEW2 reg4 global flip is implemented in
	// the production line renderer using MAME's flipped tilemap/scroll math.
	// Shogun has a different DSW layout and retains its established service-only
	// mapping rather than accidentally inheriting B.Rap's switches.
	.dsw_data((game_id == 8'd5)
	        ? {status[29:28],status[27],status[26],status[41],status[13],status[14],status[10]}
	        : {6'd0,status[14],1'b0}),
	.eeprom_rd_en(c3_ee_rd_en), .eeprom_rd_addr(c3_ee_rd_addr), .eeprom_rd_data(bk_q),
	.ram_en(c3_cmd_ram_en), .ram_we(c3_cmd_ram_we), .ram_addr(c3_cmd_ram_addr),
	.ram_wdata(c3_cmd_ram_wdata), .ram_rdata(c3_ram_rdata), .ram_ready(c3_cmd_ram_ready),
	.init_done(c3_init_done), .dsw_addr(c3_dsw), .eeprom_addr(c3_ee),
	.command_offset(c3_cmd_off), .poll_addr(c3_poll), .checksum_addr(c3_crc_addr),
	.write_addr(c3_write_addr), .transfer_valid(c3_xfer_valid), .transfer_ready(c3_dma_ready),
	.transfer_table(c3_xfer_table), .transfer_unk(c3_xfer_unk), .transfer_addr(c3_xfer_addr)
);
logic c3_init_seen;
always_ff @(posedge clk_sys) if(cpu_rst) c3_init_seen <= 1'b0; else if(!pause) c3_init_seen <= c3_init_done;
wire c3_init_pulse = c3_init_done & ~c3_init_seen;
brap_pocket_calc3_dma_sync #(.DATA_BYTES(C3_DATA_BYTES), .TABLES(C3_TABLES)
) u_calc3_dma (
	    .clk(clk_sys), .reset(cpu_rst), .pause(pause), .init_load(c3_init_pulse), .init_write_addr(c3_write_addr),
    .init_we(m15_dma_write), .init_addr(m15_dma_addr), .init_data(ioctl_dout),
	.desc_valid(c3_xfer_valid), .desc_ready(c3_dma_ready), .table_id(c3_xfer_table),
	.unk(c3_xfer_unk), .command_addr(c3_xfer_addr),
	.ram_en(c3_dma_ram_en), .ram_we(c3_dma_ram_we), .ram_addr(c3_dma_ram_addr),
	.ram_wdata(c3_dma_ram_wdata), .ee_save_start(c3_ee_save_start), .ee_save_done(c3_ee_save_done),
	.write_addr_current(c3_dma_write_addr)
);
kaneko_calc3_eesave u_calc3_eesave (
	.clk(clk_sys), .reset(cpu_rst), .pause(pause), .start(c3_ee_save_start), .src_base(c3_ee),
	.busy(c3_ee_save_busy), .done(c3_ee_save_done), .ram_en(c3_save_ram_en), .ram_addr(c3_save_ram_addr), .ram_rdata(c3_ram_rdata),
	.ee_we(c3_ee_wr_en), .ee_addr(c3_ee_wr_addr), .ee_data(c3_ee_wr_data)
);

// ---------------------------------------------------- second OKI (Tier 2)
// The CALC3 board carries two M6295s, at 400001 and 480001, both clocked
// 16 MHz/8 = 2 MHz with PIN7 LOW. Everything about the second is a copy of the
// first except its sample region and its half of the bank register.
//
// shogwarr_oki_bank_w writes one byte at e00001 holding BOTH banks: the UPPER
// nibble selects chip 0's bank and the LOWER nibble selects chip 1's. One
// register, two consumers, which is why the write strobe is shared.
wire [17:0] oki2_rom_addr;
wire oki2_rom_adpcm, oki2_adpcm_capture; wire [1:0] oki2_rom_voice;
wire [17:0] oki2_preload_addr; wire [3:0] oki2_preload_mask; wire oki2_preload_ready;
wire [7:0]  oki2_rom_data;
wire [0:0]  oki2_rom_ok;
wire signed [13:0] oki2_snd_interp, oki2_snd_raw;
wire signed [13:0] oki2_snd = oki2_snd_raw;
wire [7:0]  oki2_dout;
wire [23:0] oki2_region_addr_generic;

kaneko_oki_bank u_okibank2
(
	.chip_addr(oki2_rom_addr),
	.max_bank(OKI2_MAX_BANK),
	.bank(okibk_q[3:0]),
	.region_addr(oki2_region_addr_generic)
);

// B.Rap: common_oki_bank_install(1, 0x20000, 0x20000).
// The hardware register is a full high nibble; bank 15 aliases bank 14.
// MAME shogwarr_oki_bank_w: chip 1 is the LOWER nibble.
wire [3:0] bb_bank1 = okibk_q[3:0];
wire [3:0] bb_bank1_c = (bb_bank1 >= 4'd15) ? 4'd14 : bb_bank1;
wire [23:0] bb_oki1_region = oki2_rom_addr[17]
	? (24'h20000 + ({20'd0,bb_bank1_c} << 17) + {7'd0,oki2_rom_addr[16:0]})
	: {6'd0,oki2_rom_addr};
wire [23:0] oki2_region_addr = (game_id == 8'd5) ? bb_oki1_region : oki2_region_addr_generic;
wire [23:0] bb_oki1_preload_region = oki2_preload_addr[17]
	? (24'h20000 + ({20'd0,bb_bank1_c} << 17) + {7'd0,oki2_preload_addr[16:0]})
	: {6'd0,oki2_preload_addr};
wire [23:0] oki2_preload_region = (game_id == 8'd5) ? bb_oki1_preload_region : {6'd0,oki2_preload_addr};

wire [15:0] oki2_dbg_bad,oki2_dbg_lat; wire [23:0] oki2_dbg_addr;
wire [1:0] oki2_dbg_voice; wire oki2_dbg_sticky; wire [3:0] oki2_dbg_res; wire [15:0] oki2_dbg_cap,oki2_dbg_ctrl; wire [23:0] oki2_dbg_last;
brap_pocket_okicache_mlab #(.SDR_AW(SDR_AW)) u_oki2rom
(
	.clk(clk_sys), .rst(rst_sys),
	.req_addr(oki2_region_addr), .req_adpcm(oki2_rom_adpcm), .adpcm_capture(oki2_adpcm_capture), .req_voice(oki2_rom_voice),
	.preload_addr(oki2_preload_region), .preload_mask(oki2_preload_mask), .preload_ready(oki2_preload_ready),
	.base_addr(OKI2_BASE),
	.req_data(oki2_rom_data),
	.ready(oki2_rom_ok[0]),
	.sdr_req(p9_req), .sdr_addr(p9_addr),
	.sdr_ack(p9_ack), .sdr_dout(p9_dout), .dbg_bad_count(oki2_dbg_bad),.dbg_max_wait(oki2_dbg_lat),.dbg_first_bad_addr(oki2_dbg_addr),.dbg_first_bad_voice(oki2_dbg_voice),.dbg_bad_sticky(oki2_dbg_sticky),.dbg_resident(oki2_dbg_res),.dbg_adpcm_count(oki2_dbg_cap),.dbg_ctrl_miss(oki2_dbg_ctrl),.dbg_last_addr(oki2_dbg_last)
);

// Ultimate sound flight-recorder taps: observational only.
wire [3:0] o1_jbusy,o1_jstart,o1_jstop,o2_jbusy,o2_jstart,o2_jstop;
wire [17:0] o1_jstart_addr,o1_jstop_addr,o1_jch_addr,o2_jstart_addr,o2_jstop_addr,o2_jch_addr;
wire [7:0] o1_jbyte,o2_jbyte; wire [3:0] o1_jnib,o2_jnib; wire o1_jpipe,o2_jpipe,o1_jsample,o2_jsample;
reg [7:0] o1_last_cmd,o2_last_cmd; reg [15:0] o1_cmd_count,o2_cmd_count;
reg [15:0] o1_sample_count,o2_sample_count,o1_pipe_count,o2_pipe_count;
reg [15:0] o1_sample_frame,o2_sample_frame,o1_pipe_frame,o2_pipe_frame;
reg [15:0] o1_ack_count,o2_ack_count,o1_req_count,o2_req_count;
reg [15:0] o1_wait_cur,o2_wait_cur,o1_wait_last,o2_wait_last,o1_wait_maxwin,o2_wait_maxwin;
reg signed [13:0] o1_peak,o2_peak;
wire signed [13:0] o1_abs = oki_snd[13] ? -oki_snd : oki_snd;
wire signed [13:0] o2_abs = oki2_snd[13] ? -oki2_snd : oki2_snd;
reg p5_req_d,p9_req_d,p5_ack_d,p9_ack_d;
always @(posedge clk_sys) begin
 if(rst_sys) begin o1_last_cmd<=0;o2_last_cmd<=0;o1_cmd_count<=0;o2_cmd_count<=0;o1_sample_count<=0;o2_sample_count<=0;o1_pipe_count<=0;o2_pipe_count<=0;o1_sample_frame<=0;o2_sample_frame<=0;o1_pipe_frame<=0;o2_pipe_frame<=0;o1_ack_count<=0;o2_ack_count<=0;o1_req_count<=0;o2_req_count<=0;o1_wait_cur<=0;o2_wait_cur<=0;o1_wait_last<=0;o2_wait_last<=0;o1_wait_maxwin<=0;o2_wait_maxwin<=0;o1_peak<=0;o2_peak<=0;p5_req_d<=0;p9_req_d<=0;p5_ack_d<=0;p9_ack_d<=0; end
 else begin
  p5_req_d<=p5_req; p9_req_d<=p9_req; p5_ack_d<=p5_ack; p9_ack_d<=p9_ack;
  if(oki_we_eff) begin o1_last_cmd<=oki_din_eff; o1_cmd_count<=o1_cmd_count+1'b1; end
  if(oki2_we) begin o2_last_cmd<=oki_din; o2_cmd_count<=o2_cmd_count+1'b1; end
  if(o1_jsample) o1_sample_count<=o1_sample_count+1'b1; if(o2_jsample) o2_sample_count<=o2_sample_count+1'b1;
  if(o1_jpipe) o1_pipe_count<=o1_pipe_count+1'b1; if(o2_jpipe) o2_pipe_count<=o2_pipe_count+1'b1;
  if(p5_req&&!p5_req_d) begin o1_req_count<=o1_req_count+1'b1; o1_wait_cur<=0; end else if(p5_req&&!p5_ack) o1_wait_cur<=o1_wait_cur+1'b1;
  if(p9_req&&!p9_req_d) begin o2_req_count<=o2_req_count+1'b1; o2_wait_cur<=0; end else if(p9_req&&!p9_ack) o2_wait_cur<=o2_wait_cur+1'b1;
  if(p5_ack&&!p5_ack_d) begin o1_ack_count<=o1_ack_count+1'b1;o1_wait_last<=o1_wait_cur;if(o1_wait_cur>o1_wait_maxwin)o1_wait_maxwin<=o1_wait_cur;end
  if(p9_ack&&!p9_ack_d) begin o2_ack_count<=o2_ack_count+1'b1;o2_wait_last<=o2_wait_cur;if(o2_wait_cur>o2_wait_maxwin)o2_wait_maxwin<=o2_wait_cur;end
  if(o1_abs>o1_peak)o1_peak<=o1_abs; if(o2_abs>o2_peak)o2_peak<=o2_abs;
  if(vbl_rise) begin o1_sample_frame<=o1_sample_count;o2_sample_frame<=o2_sample_count;o1_pipe_frame<=o1_pipe_count;o2_pipe_frame<=o2_pipe_count;o1_sample_count<=0;o2_sample_count<=0;o1_pipe_count<=0;o2_pipe_count<=0;o1_wait_maxwin<=0;o2_wait_maxwin<=0;o1_peak<=0;o2_peak<=0; end
 end
end
jt6295 #(.INTERPOL(0), .SAMPLE(1)) u_oki2
(
	.rst(rst_sys), .clk(clk_sys), .cen(oki_cen),
	.ss(1'b0),                       // PIN7_LOW: divide by 165
	.wrn(~oki2_we), .din(oki_din), .dout(oki2_dout),
	.rom_addr(oki2_rom_addr), .rom_adpcm(oki2_rom_adpcm), .adpcm_capture(oki2_adpcm_capture), .rom_voice(oki2_rom_voice),
	.preload_addr(oki2_preload_addr), .preload_mask(oki2_preload_mask), .preload_ready(oki2_preload_ready), .rom_data(oki2_rom_data), .rom_ok(oki2_rom_ok[0]),
	.sound(oki2_snd_interp), .sound_raw(oki2_snd_raw), .sample(oki2_sample_native), .dbg_busy(o2_jbusy),.dbg_start(o2_jstart),.dbg_stop(o2_jstop),.dbg_start_addr(o2_jstart_addr),.dbg_stop_addr(o2_jstop_addr),.dbg_ch_addr(o2_jch_addr),.dbg_ch_data(o2_jbyte),.dbg_nibble(o2_jnib),.dbg_pipe_en(o2_jpipe),.dbg_sample(o2_jsample)
);

// -------------------------------------------------------- Z80 sound CPU
// The Blaze On board only: Z80 + YM2151, with the 68000 handing it one byte at
// a time through a latch. Held in reset on every other board, where the sound
// hardware is the two YM2149s and the OKI on the 68000's own bus.
//
// T80 is VHDL. That is why kaneko_z80snd brings the Z80 bus out instead of
// instantiating it — Verilator cannot build VHDL, and a module that hid the
// CPU inside itself could not be unit-tested at all. The join happens here,
// which is also where fx68k, jt49 and jt6295 are joined for the same reason.
wire        z80_latch_we;
wire [7:0]  z80_latch_din;

wire [15:0] z80_a;
wire [7:0]  z80_do, z80_di;
wire        z80_mreq_n, z80_iorq_n, z80_rd_n, z80_wr_n, z80_nmi_n;
wire [15:0] z80_rom_addr;
wire [7:0]  z80_rom_data;
wire        z80_oki_we;
wire [7:0]  z80_oki_din;
wire [2:0]  z80_oki_bank;
wire        z80_ym_cen, z80_ym_cen_p1, z80_ym_cs_n, z80_ym_wr_n, z80_ym_a0;
wire [7:0]  z80_ym_din, z80_ym_dout;

// 4 MHz, from MAME: Z80(config, m_audiocpu, 4000000) on Blaze On and
// XTAL(16'000'000)/4 on Wing Force, which is the same number. 48/12 is exact,
// so no fractional divider and no phase error.
reg [3:0] z80_cediv;
always @(posedge clk_sys) z80_cediv <= (z80_cediv == 4'd11) ? 4'd0 : z80_cediv + 4'd1;

// STALLED BY WITHHOLDING THE CLOCK ENABLE, NOT BY WAIT_n.
//
// The program ROM is a cache over SDRAM now, so a fetch can miss. Holding CEN
// low is the unambiguous way to say "not yet" to T80s: the CPU does not
// advance, its address and control lines hold, the line arrives, and it
// resumes. Driving WAIT_n correctly alongside CEN and IOWait would be a second
// timing contract to get right for no benefit.
//
// The divider keeps counting through a stall, so the cost of a miss is rounded
// up to the next 4 MHz tick. That is the right way round: it can only ever
// make the Z80 slower than 4 MHz, never faster.
wire        z80_rom_ready;
wire        z80_rom_rd = ~z80_mreq_n && ~z80_rd_n && (z80_a < 16'hc000);
wire        z80_stall  = z80_rom_rd && !z80_rom_ready;
// The CPU's enable stalls; the sound chip's does not. z80_ce_free is the
// unconditional 4 MHz tick and is what jt51 runs on.
wire z80_ce_free = (z80_cediv == 4'd0);
wire z80_ce      = z80_ce_free && !z80_stall;

// Held in reset when the board has no Z80. Not merely idle: a Z80 free-running
// over whatever the block RAM powered up with would drive the YM2151 with
// noise, and the OKI board would gain a sound source it does not have.
wire z80_rst_n = ~(cpu_rst | ~HAS_Z80);

// T80 is unreachable in the fixed profile.
assign z80_mreq_n=1'b1, z80_iorq_n=1'b1, z80_rd_n=1'b1, z80_wr_n=1'b1;
assign z80_a=16'b0, z80_do=8'b0;

kaneko_z80rom #(.SDR_AW(SDR_AW)) u_z80rom
(
	.clk(clk_sys), .rst(~z80_rst_n), .base(BASE_Z80),
	.rom_addr(z80_rom_addr), .rom_rd(z80_rom_rd),
	.rom_data(z80_rom_data), .rom_ready(z80_rom_ready),
	.p_req(p8_req), .p_addr(p8_addr),
	.p_ack(p_ack_bus[8]), .p_dout(p_dout_bus[8])
);

kaneko_z80snd u_z80snd
(
	.clk(clk_sys), .rst(~z80_rst_n), .ym_ce(z80_ce_free),
	.latch_we(z80_latch_we), .latch_din(z80_latch_din),
	.cpu_addr(z80_a), .cpu_dout(z80_do), .cpu_din(z80_di),
	.mreq_n(z80_mreq_n), .iorq_n(z80_iorq_n),
	.rd_n(z80_rd_n), .wr_n(z80_wr_n), .nmi_n(z80_nmi_n),
	.rom_addr(z80_rom_addr), .rom_data(z80_rom_data),
	.has_oki(OKI_ON_Z80),
	.dbg_oki_wr(z80_dbg_oki_wr), .dbg_ym_wr(z80_dbg_ym_wr),
	.dbg_latch_rd(z80_dbg_latch_rd), .dbg_bank_wr(z80_dbg_bank_wr),
	.oki_we(z80_oki_we), .oki_din(z80_oki_din), .oki_dout(oki_dout),
	.oki_bank(z80_oki_bank),
	.ym_cen(z80_ym_cen), .ym_cen_p1(z80_ym_cen_p1),
	.ym_cs_n(z80_ym_cs_n), .ym_wr_n(z80_ym_wr_n), .ym_a0(z80_ym_a0),
	.ym_din(z80_ym_din), .ym_dout(z80_ym_dout)
);

// The YM2151 is stereo on this board — MAME routes channel 0 left and 1 right,
// unlike every other Kaneko sound chip, which is mono to one speaker.
wire signed [15:0] ym2151_l, ym2151_r;

jt51 u_ym2151
(
	.rst(~z80_rst_n), .clk(clk_sys),
	.cen(z80_ym_cen), .cen_p1(z80_ym_cen_p1),
	.cs_n(z80_ym_cs_n), .wr_n(z80_ym_wr_n), .a0(z80_ym_a0),
	.din(z80_ym_din), .dout(z80_ym_dout),
	.ct1(), .ct2(), .irq_n(),
	.sample(), .left(), .right(),
	.xleft(ym2151_l), .xright(ym2151_r)
);

jt6295 #(.INTERPOL(0), .SAMPLE(1)) u_oki
(
	.rst(rst_sys), .clk(clk_sys), .cen(oki_cen),
	// CALC3 (B.Rap/Shogun) uses PIN7_LOW on both OKIs; Tier-1 uses HIGH.
	.ss(~CALC3_IO),
	.wrn(~oki_we_eff), .din(oki_din_eff), .dout(oki_dout),
	.rom_addr(oki_rom_addr), .rom_adpcm(oki_rom_adpcm), .adpcm_capture(oki_adpcm_capture), .rom_voice(oki_rom_voice),
	.preload_addr(oki_preload_addr), .preload_mask(oki_preload_mask), .preload_ready(oki_preload_ready), .rom_data(oki_rom_data), .rom_ok(oki_rom_ok[0]),
	.sound(oki_snd_interp), .sound_raw(oki_snd_raw), .sample(oki_sample_native), .dbg_busy(o1_jbusy),.dbg_start(o1_jstart),.dbg_stop(o1_jstop),.dbg_start_addr(o1_jstart_addr),.dbg_stop_addr(o1_jstop_addr),.dbg_ch_addr(o1_jch_addr),.dbg_ch_data(o1_jbyte),.dbg_nibble(o1_jnib),.dbg_pipe_en(o1_jpipe),.dbg_sample(o1_jsample)
);

// B.Rap's two OKIs are synchronous and MAME's resampler is linear, so summing
// before reconstruction is exactly equivalent to resampling each chip and then
// summing.  Doing it once is both closer to MAME and cheaper than two FIRs.
assign brap_native_sum = $signed({oki_snd_raw[13],oki_snd_raw})
                       + $signed({oki2_snd_raw[13],oki2_snd_raw});

brap_mame_cubic_resampler u_brap_audio_resample
(
	.clk(clk_sys), .rst(rst_sys),
	.native_ce(oki_sample_native),
	.native_sum(brap_native_sum),
	.pcm_out(brap_pcm48), .pcm_ce(brap_pcm_ce)
);

// Final-stage audio heartbeat for the sound flight recorder. This counter
// proves the post-cubic 48 kHz path is actually committing samples on hardware.
reg [15:0] brap_pcm_ce_count;
always @(posedge clk_sys) begin
	if (rst_sys) brap_pcm_ce_count <= 16'd0;
	else if (brap_pcm_ce) brap_pcm_ce_count <= brap_pcm_ce_count + 16'd1;
end

// VIEW2 and VU-002 register banks. These decoded but stored nothing until now:
// kaneko_bus raised a write strobe that went nowhere and read back a hardwired
// zero. Harmless while nothing consumed them — every register access explbrkr
// makes in its first 300,000 bus cycles is a write — and necessary the moment
// the pixel path needs the scroll values.
kaneko_regs16 u_v2r0
(
	.clk(clk_sys), .we(v2r0_we), .addr(reg_addr), .din(reg_din),
	.uds(~UDSn), .lds(~LDSn),
	.rd_addr(reg_addr), .rd_q(q_v2r0), .regs_flat(v2r0_flat)
);

kaneko_regs16 u_v2r1
(
	.clk(clk_sys), .we(v2r1_we), .addr(reg_addr), .din(reg_din),
	.uds(~UDSn), .lds(~LDSn),
	.rd_addr(reg_addr), .rd_q(q_v2r1), .regs_flat(v2r1_flat)
);

kaneko_regs16 u_sprreg
(
	.clk(clk_sys), .we(sprreg_we), .addr(reg_addr), .din(reg_din),
	.uds(~UDSn), .lds(~LDSn),
	.rd_addr(reg_addr), .rd_q(q_sprreg), .regs_flat(sprreg_flat)
);

// THE SECOND SPRITE REGISTER BLOCK AT 980000, ON THE BLAZE ON BOARD.
//
// blazeon_map declares it as plain RAM -- `map(0x980000, 0x98001f).ram()` --
// because the board has two VU-002 chips and this is the second one's window.
// MAME does not model that chip, but it does honour the RAM, so a read gives
// back what was written.
//
// This core answered 0xffff, and the Wing Force bus trace caught it as the
// FIRST divergence from the oracle, nineteen compared accesses in:
//
//     ours  980004 R ffff       mame  980004 R 0000
//
// The game writes 980000 and 980002 and then reads 980004 to 98001f expecting
// what it wrote. Every decision it took afterwards was made on values the
// hardware never produced, which is why nothing downstream of this was worth
// trusting.
//
// A register file, not a device: driving a second sprite bitmap from it is the
// open item in the design study, and storing the writes is the part that has
// to be right first either way.
kaneko_regs16 u_sprreg2
(
	.clk(clk_sys), .we(sprreg2_we), .addr(reg_addr), .din(reg_din),
	.uds(~UDSn), .lds(~LDSn),
	.rd_addr(reg_addr), .rd_q(q_sprreg2), .regs_flat()
);

// Scanline interrupts. vcnt comes from the video timing below. Tier-1 uses
// kaneko16_state::interrupt (IRQ5/4/3); CALC3 uses shogwarr_interrupt and the
// same raw scanlines with IRQ4 at 224, IRQ3 at 64 and IRQ2 at 144.
kaneko_irq u_irq
(
	.clk(clk_sys), .rst(cpu_rst), .pause(pause), .calc3_io(CALC3_IO),
	.vcnt(vcnt),
	.fc(cpu_fc), .as(~ASn), .a_level(eab[3:1]),
	.ipl_n(cpu_ipl_n), .vpa_n(cpu_vpa_n), .iack(cpu_iack)
);

// Interrupts acknowledged per frame. Zero while the game masks. Once running,
// Tier-1 takes IRQ5@224, IRQ4@64, IRQ3@144; B.Rap/CALC3 instead takes
// IRQ4@224, IRQ3@64, IRQ2@144, exactly as shogwarr_interrupt does in MAME.
//
// This remains useful hardware telemetry, but the integrated real-ROM B.Rap
// simulation now reaches the unmasked state and has accepted hundreds of
// interrupts. The on-screen counter is therefore a hardware cross-check, not
// the only evidence that the path works.
reg [15:0] irq_cnt, irq_cnt_lat;
reg        iack_d;
always @(posedge clk_sys) begin
	iack_d <= cpu_iack;
	if (vbl_rise) begin irq_cnt_lat <= irq_cnt; irq_cnt <= 16'd0; end
	else if (cpu_iack && !iack_d) irq_cnt <= irq_cnt + 16'd1;
end

// SDRAM OCCUPANCY PER SCANLINE, counted in the 96 MHz domain.
//
// Four numbers, all in fast clocks out of the 768 a scanline lasts:
//
//   any        clocks with SOME port granted -- total occupancy
//   tiles      the four tile feeders, ports 0, 2, 3, 4
//   sprrom     the two sprite ROM ports, 6 and 7
//   peak       the largest `any` seen in the last frame
//
// The line boundary is derived here rather than crossed from the video timing:
// hcnt is a slow-domain counter and sampling it in the fast domain would need
// care for no benefit, when a free-running divide-by-768 is exact. Both clocks
// come from one PLL at 2:1, so 768 fast clocks IS a scanline.
reg [15:0] occ_any, occ_tile, occ_spr, occ_peak;
reg [15:0] occ_any_l, occ_tile_l, occ_spr_l, occ_peak_l;
reg [9:0]  occ_div;
wire       occ_g_any  = |sdr_dbg_grant;
wire       occ_g_tile = |(sdr_dbg_grant & 9'b0_0001_1101);   // 0,2,3,4
wire       occ_g_spr  = |(sdr_dbg_grant & 9'b0_1100_0000);   // 6,7

// ONE CLOCK, ONE BLOCK. The first version updated occ_peak here and cleared it
// from a clk_sys block on vbl_rise, which is two drivers on one register and
// two different clocks driving it. Quartus refused it outright -- "Can't
// resolve multiple constant drivers" -- and Verilator's lint did not, because
// the top level is not verilated: it instantiates VHDL and vendor IP.
//
// vbl_rise is one slow clock wide, so it spans exactly two fast clocks at the
// 2:1 ratio and an edge detector in this domain sees it once.
reg vbl_f_d;
always @(posedge clk_sdram) begin
	vbl_f_d <= vbl_rise;

	if (occ_div == 10'd767) begin
		occ_div    <= 10'd0;
		occ_any_l  <= occ_any;
		occ_tile_l <= occ_tile;
		occ_spr_l  <= occ_spr;
		occ_peak   <= (occ_any > occ_peak) ? occ_any : occ_peak;
		occ_any    <= 16'd0;
		occ_tile   <= 16'd0;
		occ_spr    <= 16'd0;
	end else begin
		occ_div  <= occ_div + 10'd1;
		if (occ_g_any)  occ_any  <= occ_any  + 16'd1;
		if (occ_g_tile) occ_tile <= occ_tile + 16'd1;
		if (occ_g_spr)  occ_spr  <= occ_spr  + 16'd1;
	end

	// Peak resets on the FRAME, not the line, so one busy scanline cannot hide
	// behind an average. Last in the block, so it wins over the line update
	// when both land together.
	if (vbl_rise && !vbl_f_d) begin
		occ_peak_l <= occ_peak;
		occ_peak   <= 16'd0;
	end
end

// Z80 SOUND-PORT CENSUS, to diff against tools/mame_z80_ports.lua.
//
// Wing Force plays its in-game music and nothing else -- no OKI effects and no
// attract music -- and two plausible causes were checked and were both wrong:
// the fourth input word (real bug, fixed, changed nothing here) and jt6295
// missing the write because its clock enable is slower than the Z80's strobe
// (jt6295_ctrl samples wrn on the bare clock, so it cannot).
//
// MAME's census on wingforc, per second, is the thing to compare against:
//
//   w02/w03  232-564   YM2151, continuously, in attract AND in game
//   r03      6300-7200 YM2151 status polled
//   w0a      up to 54  OKI, ONLY during the attract demo
//   r06      1-2       the latch, read only inside the NMI handler
//
// Divide by 60 for the per-frame numbers these rows show.
wire z80_dbg_oki_wr, z80_dbg_ym_wr, z80_dbg_latch_rd, z80_dbg_bank_wr;
reg [15:0] zoki_cnt, zoki_lat, zym_cnt, zym_lat;
reg [15:0] zlat_cnt, zlat_lat, zbank_cnt, zbank_lat;
always @(posedge clk_sys) begin
	if (vbl_rise) begin
		zoki_lat  <= zoki_cnt;  zoki_cnt  <= 16'd0;
		zym_lat   <= zym_cnt;   zym_cnt   <= 16'd0;
		zlat_lat  <= zlat_cnt;  zlat_cnt  <= 16'd0;
		zbank_lat <= zbank_cnt; zbank_cnt <= 16'd0;
	end else begin
		if (z80_dbg_oki_wr   && !(&zoki_cnt))  zoki_cnt  <= zoki_cnt  + 16'd1;
		if (z80_dbg_ym_wr    && !(&zym_cnt))   zym_cnt   <= zym_cnt   + 16'd1;
		if (z80_dbg_latch_rd && !(&zlat_cnt))  zlat_cnt  <= zlat_cnt  + 16'd1;
		if (z80_dbg_bank_wr  && !(&zbank_cnt)) zbank_cnt <= zbank_cnt + 16'd1;
	end
end

// IPL ASSERTIONS, WHICH ARE NOT THE SAME THING AS ACKNOWLEDGEMENTS.
//
// irq_cnt above counts what the CPU ACCEPTED. Magical Crystals reads zero
// there on hardware while its 68000 runs at a healthy ~46,800 bus cycles a
// frame, and zero is ambiguous in exactly the way that matters:
//
//   kaneko_irq never asserts        -> the fault is in the interrupt path
//   it asserts and the CPU ignores  -> the 68000 is masked at level 7, so it
//                                      never got through its self-test and the
//                                      fault is upstream, nowhere near the IRQ
//
// Those want opposite work, and no counter in the build could tell them apart.
// MAME says the game spins in an idle loop at 01f820 -- 2.7 million fetches in
// 600 frames -- and does all of its work in the handlers, so "no interrupts"
// is a complete explanation of the black screen either way.
//
// COUNTED AS A LEVEL, NOT AN EDGE, and the first version got this wrong.
//
// Counting rising edges of "some IPL line is low" cannot answer the question.
// kaneko_irq HOLDS a request until it is acknowledged, the way MAME's
// HOLD_LINE does, so a request the CPU never answers asserts ONCE and then
// stays asserted -- no further edges, a per-frame count of zero, and a reading
// identical to never asserting at all. The two cases it was built to separate
// both read dark.
//
// Clocks with IPL asserted, saturating, is unambiguous:
//
//   0        never asserted            -> the fault is the interrupt path
//   0xffff   asserted and HELD all frame -> the 68000 is masked at level 7 and
//                                          never finished its self-test
//   small    asserted and promptly acknowledged -> working normally
//
// All sixteen blocks lit versus all dark is also the easiest thing to read off
// a photograph, which is how this gets looked at.
reg [15:0] ipl_cnt, ipl_cnt_lat;
wire       ipl_any = (cpu_ipl_n != 3'b111);
always @(posedge clk_sys) begin
	if (vbl_rise) begin ipl_cnt_lat <= ipl_cnt; ipl_cnt <= 16'd0; end
	else if (ipl_any && !(&ipl_cnt)) ipl_cnt <= ipl_cnt + 16'd1;
end

// OKI TELEMETRY: where does the sound path stop?
//
// The YM2149s are correctly silent (the game zeroes their volumes) and the OKI
// makes no sound either, so the question is which link is broken. Four
// counters, one per link, beat another round of reading the datasheet.
//
// sim/sound/tb_kaneko_oki.cpp drives jt6295 with the exact bytes the CPU is
// seen to write (08, 88, 13 — stop channel 0, select phrase 8, play it) and
// the chip starts a channel and produces samples. So every link below is
// known good against an ideal sample ROM, and whichever row goes dark on
// hardware is the one the model does not capture.
// Z80 SOUND-PORT CENSUS, to diff against MAME's on the same title.
//
// tools/mame_z80_ports.lua counts the same four things in the oracle. For
// Wing Force it reports, per second: the YM2151 written 232-540 times and its
// status polled about 7,000, continuously, in menu AND demo; the OKI written
// only during the demo. Per frame that is roughly:
//
//            YM writes   YM status reads   OKI writes
//   menu         8            120               0
//   demo        18            107               0-1
//
// Numbers far below those mean the Z80 is not getting through its driver
// loop; near zero means it is not running at all. The fourth row is how many
// 4 MHz ticks were LOST to a ROM-cache stall, saturating, which says whether
// the cause is the cache this session introduced.
wire        z80_io_wr = ~z80_iorq_n && ~z80_wr_n;
wire        z80_io_rd = ~z80_iorq_n && ~z80_rd_n;
reg         z80_io_wr_d, z80_io_rd_d;
always @(posedge clk_sys) begin
	z80_io_wr_d <= z80_io_wr;
	z80_io_rd_d <= z80_io_rd;
end
// Edges, because the Z80 holds its strobes for a whole 4 MHz bus cycle -- a
// dozen clk_sys ticks -- and a level would count each access twelve times and
// be incomparable with MAME's per-access figures.
wire        z80_io_wr_e = z80_io_wr && !z80_io_wr_d;
wire        z80_io_rd_e = z80_io_rd && !z80_io_rd_d;
wire [7:0]  z80_port    = z80_a[7:0];

reg [15:0] z80_ymw_cnt,  z80_ymw_lat;
reg [15:0] z80_ymr_cnt,  z80_ymr_lat;
reg [15:0] z80_okiw_cnt, z80_okiw_lat;
reg [15:0] z80_stl_cnt,  z80_stl_lat;
// THE ADDRESS HALF, LATCHED, so a write can be attributed to a register.
// The YM2151 is written as a pair: register number to port 02, value to port
// 03. Watching the delivered strobe rather than the Z80's bus, because the
// delivery is one-shot and held for cen_p1 -- counting the CPU side would
// count requests, not what the chip actually saw.
reg  [7:0] ym_reg_addr;
// The top-level wires, not a hierarchical reference into the instance. These
// are kaneko_z80snd's OUTPUTS and are already brought out here, so reaching
// inside was never necessary. Quartus does not resolve a hierarchical
// reference the way the simulator does -- it said "can't resolve reference to
// object ym_cs_n" and failed synthesis in seven seconds, which is at least a
// loud failure rather than a misleading one.
//
// (A comment must not put the simulator's name at the start of a line: it is
// parsed as a pragma. Recorded against kaneko_mixer.sv and walked into again
// writing this one.)
wire       ym_deliv  = ~z80_ym_cs_n && ~z80_ym_wr_n && z80_ym_cen_p1;
wire       ym_reg_wr = ym_deliv && z80_ym_a0;           // the data half
always @(posedge clk_sys) begin
	if (rst_sys)                     ym_reg_addr <= 8'd0;
	else if (ym_deliv && !z80_ym_a0) ym_reg_addr <= z80_ym_din;
end

// WHERE THE 68000 IS, for a game that runs and never enables interrupts.
// Magical Crystals shows a healthy bus-cycle count and zero interrupts
// acknowledged, which means it is executing and looping somewhere before it
// ever sets its interrupt mask. The address it keeps touching says where.
reg [15:0] bus_a_hi_lat, bus_a_lo_lat;
// THE SAME ADDRESS, HELD STILL FOR A WHOLE FRAME.
//
// bus_a_*_lat update on every acknowledged access, so what the overlay draws
// changes thousands of times while the screen is being scanned. On a phone
// camera the rolling shutter then smears several different values down the
// block and it reads as noise -- which is what the first two Magical Crystals
// photographs showed, and it cost a round trip each time.
//
// These sample the same value once per frame at vblank, so the block is
// constant while it is drawn and a photograph of it is a number.
reg [15:0] bus_a_hi_run, bus_a_lo_run;
reg [15:0] bus_a_hi_frm, bus_a_lo_frm;
reg [15:0] unmap_a_lat;
reg [15:0] unmap_cnt, unmap_cnt_lat;
always @(posedge clk_sys) begin
	if (rst_sys) begin
		bus_a_hi_lat <= 0; bus_a_lo_lat <= 0;
		bus_a_hi_run <= 0; bus_a_lo_run <= 0;
		bus_a_hi_frm <= 0; bus_a_lo_frm <= 0;
		unmap_a_lat  <= 0; unmap_cnt <= 0; unmap_cnt_lat <= 0;
	end else begin
		// Sampled on every acknowledged cycle, so what is displayed is
		// wherever it last was -- which for a tight loop is the loop.
		// The same edge the bus-cycle counter uses: an acknowledged cycle.
		if (~DTACKn && !dtack_d) begin
			bus_a_hi_lat <= {8'd0, eab[23:16]};
			bus_a_lo_lat <= {eab[15:1], 1'b0};
			bus_a_hi_run <= {8'd0, eab[23:16]};
			bus_a_lo_run <= {eab[15:1], 1'b0};
		end
		if (unmapped_hit) begin
			unmap_a_lat <= {unmapped_addr[15:1], 1'b0};
			if (!(&unmap_cnt)) unmap_cnt <= unmap_cnt + 1'd1;
		end
		if (vbl_rise) begin
			unmap_cnt_lat <= unmap_cnt; unmap_cnt <= 0;
			// One sample per frame, so the overlay draws a still number
			// rather than a smear the camera cannot resolve.
			bus_a_hi_frm <= bus_a_hi_run;
			bus_a_lo_frm <= bus_a_lo_run;
		end
	end
end

reg [15:0] ym_key_cnt,   ym_key_lat;     // writes to 0x08, KEY ON/OFF
reg [15:0] ym_tmr_cnt,   ym_tmr_lat;     // writes to 0x14, timer control
reg [15:0] ym_nz_cnt,    ym_nz_lat;      // clocks where jt51's output is non-zero
reg [15:0] mix_nz_cnt,   mix_nz_lat;     // clocks where the mixed output is non-zero
always @(posedge clk_sys) begin
	if (rst_sys) begin
		z80_ymw_cnt <= 0; z80_ymr_cnt <= 0; z80_okiw_cnt <= 0; z80_stl_cnt <= 0;
		ym_nz_cnt <= 0; mix_nz_cnt <= 0; ym_nz_lat <= 0; mix_nz_lat <= 0;
		ym_key_cnt <= 0; ym_tmr_cnt <= 0; ym_key_lat <= 0; ym_tmr_lat <= 0;
		// ym_reg_addr is NOT reset here: it has its own always block below,
		// and driving one register from two of them is two constant drivers
		// as far as Quartus is concerned -- eight errors, one per bit.
		z80_ymw_lat <= 0; z80_ymr_lat <= 0; z80_okiw_lat <= 0; z80_stl_lat <= 0;
	end else if (vbl_rise) begin
		z80_ymw_lat  <= z80_ymw_cnt;  z80_ymw_cnt  <= 0;
		z80_ymr_lat  <= z80_ymr_cnt;  z80_ymr_cnt  <= 0;
		z80_okiw_lat <= z80_okiw_cnt; z80_okiw_cnt <= 0;
		ym_nz_lat    <= ym_nz_cnt;    ym_nz_cnt    <= 0;
		ym_key_lat   <= ym_key_cnt;   ym_key_cnt   <= 0;
		ym_tmr_lat   <= ym_tmr_cnt;   ym_tmr_cnt   <= 0;
		mix_nz_lat   <= mix_nz_cnt;   mix_nz_cnt   <= 0;
		z80_stl_lat  <= z80_stl_cnt;  z80_stl_cnt  <= 0;
	end else begin
		if (z80_io_wr_e && (z80_port[7:1] == 7'h01)) z80_ymw_cnt  <= z80_ymw_cnt  + 1'd1;
		if (z80_io_rd_e && (z80_port[7:1] == 7'h01)) z80_ymr_cnt  <= z80_ymr_cnt  + 1'd1;
		if (z80_io_wr_e && (z80_port      == 8'h0a)) z80_okiw_cnt <= z80_okiw_cnt + 1'd1;
		// PAST THE YM INTERFACE. The two rows above proved the Z80 writes the
		// chip at MAME's rate while the board is silent, so the question moved
		// downstream: is jt51 producing anything, and does it survive the mix?
		if (ym2151_l != 16'sd0 && !(&ym_nz_cnt)) ym_nz_cnt <= ym_nz_cnt + 1'd1;
		// WHICH YM REGISTER, not how many writes. The counts already match
		// MAME; the content is the open question, and two registers decide
		// whether anything is audible at all.
		if (ym_reg_wr && (ym_reg_addr == 8'h08) && !(&ym_key_cnt))
			ym_key_cnt <= ym_key_cnt + 1'd1;
		if (ym_reg_wr && (ym_reg_addr == 8'h14) && !(&ym_tmr_cnt))
			ym_tmr_cnt <= ym_tmr_cnt + 1'd1;
		if (z80_mix_l != 16'd0 && !(&mix_nz_cnt)) mix_nz_cnt <= mix_nz_cnt + 1'd1;
		// Saturating: a fully starved Z80 loses far more than 65535 ticks a
		// frame, and a wrapped counter would read as a healthy small number.
		if ((z80_cediv == 4'd0) && z80_stall && !(&z80_stl_cnt))
			z80_stl_cnt <= z80_stl_cnt + 1'd1;
	end
end

reg        oki_we_eff_d;
always @(posedge clk_sys) oki_we_eff_d <= oki_we_eff;
reg [15:0] oki_wr_cnt, oki_wr_lat;
reg [15:0] oki_ok_cnt, oki_ok_lat;
reg [15:0] oki_busy_cnt, oki_busy_lat;
reg [15:0] oki_snd_cnt, oki_snd_lat;
reg        oki_ok_d;
always @(posedge clk_sys) begin
	oki_ok_d <= oki_rom_ok[0];
	if (rst_sys) begin
		oki_wr_cnt <= 0; oki_ok_cnt <= 0; oki_busy_cnt <= 0; oki_snd_cnt <= 0;
	end else if (vbl_rise) begin
		oki_wr_lat   <= oki_wr_cnt;   oki_wr_cnt   <= 0;
		oki_ok_lat   <= oki_ok_cnt;   oki_ok_cnt   <= 0;
		oki_busy_lat <= oki_busy_cnt; oki_busy_cnt <= 0;
		oki_snd_lat  <= oki_snd_cnt;  oki_snd_cnt  <= 0;
	end else begin
		// Counted on the EDGE, not the level. kaneko_bus pulses for one cycle
		// but the Z80's decode is a level held for a whole 4 MHz bus cycle --
		// about twelve of these -- so counting the level would read twelve
		// times higher on Wing Force and be incomparable with every other
		// game. jt6295 latches on the same falling edge.
		if (oki_we_eff && !oki_we_eff_d)   oki_wr_cnt   <= oki_wr_cnt   + 1'd1;
		if (oki_rom_ok[0] && !oki_ok_d)    oki_ok_cnt   <= oki_ok_cnt   + 1'd1;
		// dout's low nibble is the per-channel busy flag — the same byte the
		// game polls at 400401 and keeps reading back as zero.
		if (oki_dout[3:0] != 4'd0)         oki_busy_cnt <= oki_busy_cnt + 1'd1;
		if (oki_snd != 14'sd0)             oki_snd_cnt  <= oki_snd_cnt  + 1'd1;
	end
end

// The subsystem counts overruns continuously; the overlay wants a per-frame
// value like every other row, so latch and clear it at the frame boundary.
reg [15:0] spr_overrun_lat, spr_overrun_prev;
always @(posedge clk_sys) begin
	if (rst_sys) begin
		spr_overrun_lat <= 16'd0; spr_overrun_prev <= 16'd0;
	end else if (vbl_rise) begin
		spr_overrun_lat  <= spr_overrun - spr_overrun_prev;
		spr_overrun_prev <= spr_overrun;
	end
end

// CPU liveness, counted per frame. A number the display can show beats
// inferring "it is running" from a picture that might be static for other
// reasons.
reg [19:0] bus_cycles, bus_cycles_lat;
reg        dtack_d;
always @(posedge clk_sys) begin
	dtack_d <= ~DTACKn;
	if (vbl_rise) begin bus_cycles_lat <= bus_cycles; bus_cycles <= 20'd0; end
	else if (~DTACKn && !dtack_d) bus_cycles <= bus_cycles + 20'd1;
end

// WHAT THE CPU ASKED FOR THAT WE DID NOT ANSWER.
//
// Added for the Blaze On black screen: the overlay showed bus cycles running
// and interrupts at zero, which says the 68000 is executing but has them
// masked — stuck in early init. Simulation runs the same ROM and reaches its
// main loop, so the difference is something the harness does not model, and
// static reading of the memory map had already been wrong twice.
//
// An unmapped access is acknowledged, so it never hangs the bus; it just
// returns a value the game did not expect. That makes it invisible unless the
// address is reported, and it is the one thing that distinguishes "the map is
// wrong" from "the map is right and something else is". blazeon_map has at
// least one window this core does not decode — 0x980000, the second VU-002's
// registers, which MAME backs with plain RAM because the game touches it.
//
// The address is LATCHED AND HELD, not sampled per frame: a stuck CPU asks
// for the same thing every time, and a value that survives to the next frame
// is one a photograph can read.
// One sample per frame of wherever the CPU happens to be. A stuck 68000 is
// looping over a handful of addresses, so a photograph lands somewhere inside
// the loop — which names the routine even though it does not name the
// instruction. Sampled at vblank_rise rather than continuously, because a
// value that changes every bus cycle is not photographable.
reg [23:1] bus_addr_lat;
always @(posedge clk_sys) if (vbl_rise) bus_addr_lat <= eab;

// WHICH EXCEPTION THE 68000 TOOK.
//
// Blaze On parks in a three-instruction loop at 0x000100:
//
//     4e71  NOP     4e71  NOP     60fa  BRA.S -6
//
// and FIFTY-EIGHT of its exception vectors point at it. That was proved from
// the ROM image, and it matches every reading on screen: full-speed execution
// (a six-byte loop runs entirely out of the ROM cache), a[23:9] always zero,
// no unmapped accesses, no interrupts. The game has not stalled in init — it
// has crashed.
//
// The loop address cannot say WHICH exception, because they all land there.
// The vector FETCH can: the 68000 reads the vector from 0x000008-0x0000ff
// immediately before jumping, and once it is in the loop it never reads there
// again, so the last such read stays latched. vector = byte address / 4, and
// eab is bits 23:1 of the byte address, so the number is eab[7:2].
//
//   2 bus error (impossible here, BERR is never asserted)   3 address error
//   4 illegal instruction   5 divide by zero   6 CHK   7 TRAPV
//   8 privilege violation   9 trace   10 line-A   11 line-F
reg [5:0] vec_lat;
always @(posedge clk_sys) begin
	if (cpu_rst) vec_lat <= 6'd0;
	// On the DTACK edge, so one completed access latches once. eab[23:8]==0
	// is a byte address below 0x100, which is the vector table and nothing
	// else — the loop itself sits at 0x100 and is excluded deliberately.
	// eab[23:7], NOT eab[23:8]. eab is bits 23:1 of the byte address, so
	// eab[23:8]==0 admits byte addresses up to 0x1ff — which includes the park
	// loop at 0x100-0x105, and the loop then overwrote the latch with its own
	// fetches every pass. The instrument was measuring itself. CLAUDE.md:
	// check the instrument could have seen it.
	else if (~DTACKn && !dtack_d && eRWn && (eab[23:7] == 17'd0))
		vec_lat <= eab[7:2];
end

reg [23:1] unmapped_addr_lat;
reg [15:0] unmapped_cnt, unmapped_cnt_lat;
always @(posedge clk_sys) begin
	if (cpu_rst) begin
		unmapped_addr_lat <= 23'd0;
		unmapped_cnt <= 16'd0; unmapped_cnt_lat <= 16'd0;
	end else begin
		if (unmapped_hit) begin
			unmapped_addr_lat <= unmapped_addr;
			if (~&unmapped_cnt) unmapped_cnt <= unmapped_cnt + 1'd1;
		end
		if (vbl_rise) begin
			unmapped_cnt_lat <= unmapped_cnt;
			unmapped_cnt     <= unmapped_hit ? 16'd1 : 16'd0;
		end
	end
end

// Which view the OSD is showing. Declared here because the tilewall's SDRAM
// requests are gated on it — see the note at its instantiation.
// Test-build diagnostic mux. 00 normal, 01 boot overlay, 10 palette/CPU, 11 tilemaps only.
// status[9] independently selects sprites-only. Normal remains the reset/default path.
wire show_game = 1'b1; // release: diagnostic palette view pruned

// ------------------------------------------------------------------ video
wire [9:0] hcnt, vcnt;
wire [8:0] screen_x, screen_y;
wire hs, vs, hb, vb, de, vbl_rise;

kaneko_video_timing u_timing
(
	.clk(clk_sys), .rst(rst_sys), .ce_pix(ce_pix),
	// The visible window is per game — 256x224 from line 16 on this board,
	// 320x232 from line 0 on the Blaze On board. The totals are shared.
	.h_vis(CFG_H_VIS), .v_vis(CFG_V_VIS),
	.v_start(CFG_V_START), .h_sync_start(CFG_HSYNC), .h_start(CFG_H_START),
	.hcnt(hcnt), .vcnt(vcnt), .screen_x(screen_x), .screen_y(screen_y),
	.hsync(hs), .vsync(vs), .hblank(hb), .vblank(vb), .de(de),
	.vblank_rise(vbl_rise)
);

// The tile contact sheet is gone. It found the SDRAM byte order, the burst
// addressing and the loader during bring-up, and then caused two problems of
// its own: it kept fetching behind the game view and took half the bus, and its
// SDRAM port is worth more to the tile feeder than its picture is to anyone. A
// debug aid that outlives its usefulness becomes a liability.

// ------------------------------------------------------------- game video
//
// Four tile layers, fetched a line ahead and mixed. In MAME's draw order:
// chip0 layer 0, chip0 layer 1, chip1 layer 0, chip1 layer 1.
//
// THE NUMBERING RUNS OPPOSITE TO THE BYTE ORDER, EVERYWHERE
//
// Layer 0 takes registers 2/3, VRAM at 0x1000, scroll at 0x3000 and control
// bits 12/11. Layer 1 takes registers 0/1, VRAM at 0x0000, scroll at 0x2000
// and bits 4/3. So the FIRST register pair, the FIRST VRAM block and the FIRST
// scroll block all belong to layer 1, while the HIGHER control bits belong to
// layer 0. Four independent chances to wire a layer to the wrong memory and
// get a picture that looks plausible — see docs/findings.md.
//
// Scroll Y is shifted down by six inside the address engine; scroll X is not,
// because line scroll is added before the shift.

// PER-GAME, and this belongs in a configuration table before a second game
// runs (rule 9). explbrkr: set_offset(0x5b, -0x8, 256, 240), m_view2_2_pri set,
// sprite priorities {8,8,8,8}, tile colour base 0x400.


// Sprites, per game (hard rule 9). These are explbrkr's, read from
// bakubrkr(machine_config) and the frame gate's table, which is pixel-exact on
// three games:
//
//   KANEKO_VU002_SPRITE, set_priorities(8,8,8,8), set_color_base(0)
//   no set_offsets() call, so both offsets are 0
//   fliptype 0 (the VU-002 default; bakubrkr does not override it)
//   set_size(256,256), set_visarea(0, 255, 16, 239)
//
// Blaze On's board parses 512 records and carries a large X offset; Wing Force
// is 320 wide. Both move here when the game table lands.
// kan_spr @ byte 0x280000 on both, so word 0x140000.

// Tile ROM regions, as word addresses in SDRAM (D6, SDRAM_MAP):
//   view2_0 at byte 0x080000, view2_1 at byte 0x180000.
// REGION BASES ARE PER GAME, AND EXPLOSIVE BREAKER'S ARE FROZEN.
//
// One shared layout meant making room for an unimplemented game moved every
// region, which changed a working game's MRA and broke it. Each game has its
// own MRA and its own row here, so they do not share offsets and a new game
// cannot disturb an existing one.
//
// The explbrkr column is a FIXED CONTRACT: it is what its shipped MRA already
// uses. It does not change to tidy it, align it, or make room. Word addresses,
// so half the byte offset in tools/build_rom_regions.py.
//
//                     explbrkr    mgcrystl
//   view2_0           0x080000    0x080000
//   view2_1           0x180000    0x180000
//   kan_spr           0x280000    0x280000
//   oki1              0x4c0000    0x500000

wire [15:0] c0r0 = v2r0_flat[ 0*16 +: 16];
wire [15:0] c0r1 = v2r0_flat[ 1*16 +: 16];
wire [15:0] c0r2 = v2r0_flat[ 2*16 +: 16];
wire [15:0] c0r3 = v2r0_flat[ 3*16 +: 16];
wire [15:0] c0r4 = v2r0_flat[ 4*16 +: 16];
wire [15:0] c1r0 = v2r1_flat[ 0*16 +: 16];
wire [15:0] c1r1 = v2r1_flat[ 1*16 +: 16];
wire [15:0] c1r2 = v2r1_flat[ 2*16 +: 16];
wire [15:0] c1r3 = v2r1_flat[ 3*16 +: 16];
wire [15:0] c1r4 = v2r1_flat[ 4*16 +: 16];

// Enables are ACTIVE LOW in the register.
// ONE VIEW2 CHIP OR TWO.
//
// Layers 2 and 3 are the second chip. The Blaze On board has only one, and
// there is no second chip to read a disable bit from — its register window is
// not even decoded there — so the layers are masked off rather than left to
// whatever the undriven register file happens to hold. An enabled layer
// fetching from an unloaded tile region draws garbage over the picture, which
// is the "renders a plausible wrong picture rather than failing" case hard
// rule 9 is about.
wire [3:0] lay_en_live = { ~c1r4[4]  & TWO_CHIPS, ~c1r4[12] & TWO_CHIPS,
                           ~c0r4[4], ~c0r4[12] };
wire [3:0] lay_ls_live = {  c1r4[3],  c1r4[11],  c0r4[3],  c0r4[11] };
// VIEW2 reg4 bits 9/8 globally flip both layers of a chip in MAME.
wire [3:0] lay_fx_live = { c1r4[9] & TWO_CHIPS, c1r4[9] & TWO_CHIPS, c0r4[9], c0r4[9] };
wire [3:0] lay_fy_live = { c1r4[8] & TWO_CHIPS, c1r4[8] & TWO_CHIPS, c0r4[8], c0r4[8] };

wire [63:0] lay_sx_live = { c1r0, c1r2, c0r0, c0r2 };  // L1 reg0, L0 reg2
wire [63:0] lay_sy_live = { c1r1, c1r3, c0r1, c0r3 };

// LATCHED ONCE PER FRAME, AS MAME DOES
//
// kaneko_tmap.cpp reads these in prepare_common(), which runs once before the
// frame is rendered. Reading them live instead lets a scroll register the IRQ
// handler updates mid-frame apply to only part of the screen — and because the
// line fetch spans about 1800 clocks, not even a whole line is guaranteed to
// use one value. That is horizontal tearing, and it is exactly what the board
// does not do.
//
// Latched at the start of the visible area rather than at vblank so the frame
// being drawn uses the values the game set for it.
reg vb_d;
always @(posedge clk_sys) vb_d <= vb;
wire frame_start = vb_d && !vb;

reg [3:0]  lay_en, lay_ls, lay_fx, lay_fy;
reg [63:0] lay_sx, lay_sy;
always @(posedge clk_sys) begin
	if (rst_sys) begin
		lay_en <= 4'd0; lay_ls <= 4'd0; lay_fx <= 4'd0; lay_fy <= 4'd0;
		lay_sx <= 64'd0; lay_sy <= 64'd0;
	end else if (frame_start) begin
		lay_en <= lay_en_live;
		lay_ls <= lay_ls_live;
		lay_fx <= lay_fx_live;
		lay_fy <= lay_fy_live;
		lay_sx <= lay_sx_live;
		lay_sy <= lay_sy_live;
	end
end

// Layer 1's dx is two further along than layer 0's: MAME sets scrolldx to
// -(m_dx + 2) for tmap[1].
// Layer 1 sits two pixels further along than layer 0. That is REAL VIEW2
// behaviour, straight from MAME:
//
//   m_tmap[0]->set_scrolldx(-m_dx,     ...)
//   m_tmap[1]->set_scrolldx(-(m_dx+2), ...)
//
// and the game cancels it by writing layer 1's scroll two LOWER — 0x72c0
// against 0x7340, 459 against 461. Both halves are verified on the board, and
// the arithmetic makes the two layers coincide exactly.
//
// The board nevertheless draws them two pixels apart, and this offset is the
// only +2 anywhere in the path. `O[21]` removes it at run time so that can be
// tested by looking rather than argued about: if the picture comes good with
// it off, the game's compensation is NOT reaching the engine despite the
// overlay reading correct, and the fault is between the latch and the address
// engine. If nothing changes, this is not the cause.
//
// A switch, not an edit: the offset is correct per MAME and Explosive Breaker
// depends on it, so it must not be quietly removed to make one game look
// right — hard rule 9.
// FOUR POSITIONS, so the answer can be found by looking instead of by me
// getting the sign right in prose — which I have not managed twice running.
//
//   +2   what MAME does, and what the code has always done
//    0   no offset at all
//   -2   the opposite offset
//   +4   twice MAME's
//
// Larger dx makes the layer sample further right in the tilemap, so the IMAGE
// moves LEFT. Whichever position makes Blaze On's copyright screen and Atlas
// logo line up is the measurement; the difference from +2 is the bug.
wire signed [10:0] l1_dx = 11'(V2_DX_CFG + 11'sd2); // MAME VIEW2 layer-1 offset
wire [43:0] lay_dx = { 11'(l1_dx), 11'(V2_DX_CFG),
                       11'(l1_dx), 11'(V2_DX_CFG) };
wire [43:0] lay_dy = { 11'(V2_DY_CFG), 11'(V2_DY_CFG), 11'(V2_DY_CFG), 11'(V2_DY_CFG) };

// ------------------------------------------------------- tile ROM feeder
wire [95:0] trom_addr_f;
wire [31:0] trom_data_f;
wire [3:0]  trom_ready;
wire [SDR_AW*4-1:0] trom_base_f = { TROM1_BASE, TROM1_BASE,
                                    TROM0_BASE, TROM0_BASE };

kaneko_tilerom #(.NREQ(4), .SDR_AW(SDR_AW)) u_trom
(
	.clk(clk_sys), .rst(rst_sys),
	.req_addr(trom_addr_f),
	.base_addr(trom_base_f),
	.req_data(trom_data_f),
	.port_ready(trom_ready),
	// One port per layer. p1 is the 68000; the rest are the tile feeder's.
	.sdr_req({p4_req, p3_req, p2_req, p0_req}),
	.sdr_addr({p4_addr, p3_addr, p2_addr, p0_addr}),
	.sdr_ack({p4_ack, p3_ack, p2_ack, p0_ack}),
	.sdr_dout({p4_dout, p3_dout, p2_dout, p0_dout})
);

// ---------------------------------------------------------- line fetch
// Started at the top of every line for the NEXT one, so the display always
// reads a finished bank.
// TILEMAPS OFF: no line fetch is started, so the tile ROM feeder issues no
// SDRAM requests at all. Paired with the existing sprite switch — which holds
// kaneko_spr_sys in reset and therefore genuinely stops its fetching, not just
// its output — this leaves the 68000 as the ONLY consumer of SDRAM on a board
// whose OKI is idle.
//
// It exists to settle one question that nothing else can: both Blaze On board
// titles park their CPU on hardware while running 491 frames in simulation,
// and the one thing the boot harness does not model is the video path
// competing for memory. With both switches off the contention is gone. If the
// CPU still parks, contention is not the cause and the whole line of enquiry
// is closed; if it boots, it is.
wire tile_off = 1'b0; // release: diagnostic sprites-only mode pruned
wire line_start = ce_pix && (hcnt == 10'd0) && ~tile_off;

wire [35:0]  ln_scr_addr;
wire [63:0]  ln_scr_data;
wire [39:0]  ln_vram_addr;
wire [127:0] ln_vram_data;

// LINE OVERRUN: did the fetch finish before the line was needed?
//
// Two wrong guesses at the tearing — the scroll registers, then the tilewall
// stealing the bus — both plausible and neither settled by looking. This is
// the measurement that separates "the feeder cannot keep up" from everything
// else: if the line fetch is still running when the next line starts, the
// buffer being displayed is stale or half-written, and no amount of reasoning
// about scroll values matters.
//
// Zero means look elsewhere. Non-zero means bandwidth, and the count says how
// far short.
wire line_busy;
reg [15:0] overrun_cnt, overrun_lat;
always @(posedge clk_sys) begin
	if (rst_sys) begin
		overrun_cnt <= 16'd0; overrun_lat <= 16'd0;
	end else if (vbl_rise) begin
		overrun_lat <= overrun_cnt;
		overrun_cnt <= 16'd0;
	end else if (line_start && line_busy) begin
		overrun_cnt <= overrun_cnt + 16'd1;
	end
end

wire [3:0]  mix_solid;
wire [11:0] mix_cat;
wire [23:0] mix_colour;
wire [15:0] mix_pix;

kaneko_tmap_line #(.H_VIS(320)) u_line
(
	.clk(clk_sys), .rst(rst_sys),
	.start(line_start), .h_active(CFG_H_VIS), .x_origin(CFG_H_START),
	.y_origin(CFG_V_START[8:0]), .v_active(CFG_V_VIS),
	.map_xdim(SPR_WIDE ? 10'd320 : 10'd256), .map_ydim(10'd240),
	.line_y(screen_y + 9'd1), .busy(line_busy),

	.layer_en(lay_en), .dx_f(lay_dx), .dy_f(lay_dy),
	.scroll_x_f(lay_sx), .scroll_y_f(lay_sy), .linescroll_en(lay_ls),
	.global_flip_x(lay_fx), .global_flip_y(lay_fy),

	.scr_addr_f(ln_scr_addr),   .scr_data_f(ln_scr_data),
	.vram_addr_f(ln_vram_addr), .vram_data_f(ln_vram_data),
	.rom_addr_f(trom_addr_f),   .rom_data_f(trom_data_f),
	.rom_ready(trom_ready),

	.rd_x(screen_x),
	.out_solid(mix_solid), .out_cat_f(mix_cat),
	.out_colour_f(mix_colour), .out_pix_f(mix_pix)
);

// Video-side memory ports. Layer order is c0L0, c0L1, c1L0, c1L1.
assign c0_t0_addr = ln_vram_addr[ 0 +: 10];
assign c0_t1_addr = ln_vram_addr[10 +: 10];
assign c1_t0_addr = ln_vram_addr[20 +: 10];
assign c1_t1_addr = ln_vram_addr[30 +: 10];
assign ln_vram_data = { c1_t1_q, c1_t0_q, c0_t1_q, c0_t0_q };

assign c0_s0_addr = {2'b00, ln_scr_addr[ 0 +: 9]};
assign c0_s1_addr = {2'b00, ln_scr_addr[ 9 +: 9]};
assign c1_s0_addr = {2'b00, ln_scr_addr[18 +: 9]};
assign c1_s1_addr = {2'b00, ln_scr_addr[27 +: 9]};
assign ln_scr_data = { c1_s1_q, c1_s0_q, c0_s1_q, c0_s0_q };

// VU-002 "keep sprites on screen". MAME:
//
//     case 0:
//         if (ACCESSING_BITS_0_7) {
//             m_sprite_flipx = BIT(new_data, 1);
//             m_sprite_flipy = BIT(new_data, 0);
//             if (get_sprite_type() == 0)
//                 m_keep_sprites = BIT(~new_data, 2);
//         }
//
// Held in its own register rather than read out of the register file, because
// MAME only updates it on a write to register 0's LOW byte and starts it
// false. Deriving it from the stored register instead would make it true at
// power-up, when the file reads zero and the inversion turns that into "keep".
reg keep_sprites;
always @(posedge clk_sys) begin
	if (rst_sys)
		keep_sprites <= 1'b0;
	else if (sprreg_we && (reg_addr == 4'd0) && ~LDSn)
		keep_sprites <= ~reg_din[2];
end

// ------------------------------------------------------------- sprites
// The sprite surface is indexed in MAME's screen coordinates, where the
// visible area starts at visarea().min_y — the parser folds that offset into
// every record, and the frame gate composites with `sy = VIS_MIN_Y + row`. Our
// screen_y counts visible lines from 0, so the surface is read 16 lines down.
//
// Presented with the same screen_x that kaneko_tmap_line's line buffer is
// read at: both are registered reads, so both pixels arrive together and the
// mixer sees a consistent set.
wire [13:0] spr_pix;
wire [1:0]  spr_prio;
wire        spr_busy;
wire [15:0] spr_overrun;
wire [11:0] spr_ram_addr;
wire [15:0] spr_ram_q;
wire [11:0] spr_parse_addr;
wire [15:0] spr_parse_q;
wire [11:0] c3_spr_live_addr;
wire [15:0] c3_spr_parse_q;
wire        c3_spr_copying;
// screen_y is ALREADY in MAME's coordinate space — kaneko_video_timing
// documents it as "V_START .. V_START+V_VIS-1, the RAW scanline", so it runs
// 16..239 and not 0..223. The sprite surface is indexed the same way, because
// the parser folds visarea().min_y into every record. Adding the offset again
// here shifted every sprite 16 lines, which is a sixteenth of the screen.

// The surface is 320 wide because the Blaze On board is, and one bitstream
// serves every game — Explosive Breaker simply uses 256 columns of it. 320 is
// not a power of two, so the address is y*320 + x; rounding up to 512 would
// not fit in 553 M10K beside everything else.
// SPRITES OFF, AS A DIAGNOSTIC.
//
// Explosive Breaker went black and simulation clears every change made since
// it last worked — including a boot on all eight ports with the real sprite
// subsystem competing for the bus. What simulation does NOT have is the four
// tile layers fetching at the same time, so the one thing it cannot rule out
// is total SDRAM load.
//
// Held in reset, the subsystem makes no requests at all and its two ports go
// quiet, which takes the design back to six active requesters. Combined with
// forcing the sprite pixel transparent, this answers in one build whether the
// fault is anywhere in the sprite path — bus load or pixel path — instead of
// bisecting six commits at twenty minutes each.
wire spr_off = 1'b0; // release: diagnostic tilemaps-only mode pruned
// MAME shogwarr_interrupt renders/copies CALC3 sprite RAM at raw scanline 224,
// not at the end of the visible window. Preserve the established Tier-1
// vblank trigger and use the documented CALC3 snapshot point only there.
wire c3_spr_frame_start = !pause && ce_pix && (hcnt == 10'd0) && (vcnt == 10'd224);
wire spr_frame_start = CALC3_IO ? c3_spr_frame_start : vbl_rise;

// CALC3 hardware/MAME has buffered sprite RAM: scanline 224 renders the
// PREVIOUS copy, then copies live CPU RAM for the following frame. Tier-1
// boards keep the established direct path.
assign spr_ram_addr = CALC3_IO ? c3_spr_live_addr : spr_parse_addr;
assign spr_parse_q  = CALC3_IO ? c3_spr_parse_q : spr_ram_q;

brap_pocket_c3_sprbuf_striped_candidate u_c3_sprbuf (
    .clk(clk_sys), .rst(cpu_rst),
    .frame_start(c3_spr_frame_start),
    .live_addr(c3_spr_live_addr), .live_data(spr_ram_q),
    .parse_addr(spr_parse_addr), .parse_data(c3_spr_parse_q),
    .copying(c3_spr_copying)
);

brap_pocket_spr_sys #(
	// B.Rap's MAME-visible Y aperture is raw 16..239 = 224 rows. Sprite RAM
	// addresses subtract clip_y0 internally, so allocate exactly those rows.
	.BMP_W(256), .BMP_H(224), .SPRITES(1024), .SDR_AW(SDR_AW)
) u_spr
(
	// cpu_rst, NOT rst_sys: cpu_rst adds ~rom_loaded. Released on rst_sys
	// alone the sprite system starts parsing and fetching before the ROM is in
	// SDRAM, latches state from whatever it read, and never recovers. The
	// symptom was Blaze On showing no sprites at all until the OSD sprite
	// switch was toggled off and on, which re-reset it after the load had
	// finished. A toggle that fixes something is a reset that came too early.
	.clk(clk_sys), .rst(cpu_rst | spr_off),
	.frame_start(spr_frame_start),
	.keep_sprites(keep_sprites),
	.skip_en(1'b1),       // safe offscreen rejection is mandatory

	.sprite_count(SPR_COUNT_CFG),
	.sprite_xoffs(SPR_XOFFS_CFG), .sprite_yoffs(SPR_YOFFS_CFG),
	.visarea_min_y(SPR_MIN_Y),
	.wide_screen(SPR_WIDE), .fliptype(SPR_FLIPTYPE),
	// MAME clips sprite drawing to the visible area — and the visible area is
	// PER GAME. This was hardcoded to Explosive Breaker's 0..255 / 16..239, so
	// on the Blaze On board, which is 320 wide and starts at line 0, sprites
	// lost their last 64 columns and their top 16 rows. On hardware that read
	// as sprites sitting about a sixteenth of the screen too low (16 of 232)
	// and appearing an eighth too early, drawn half-complete at the boundary —
	// in Blaze On and Wing Force identically, which is what said it was shared
	// code and not per-game data.
	//
	// Derived from the geometry the game table already publishes, so it cannot
	// drift from the screen it is clipping to.
	.clip_x0({1'b0,CFG_H_START}),
	.clip_x1({1'b0,CFG_H_START} + CFG_H_VIS - 10'd1),
	.clip_y0(CFG_V_START), .clip_y1(CFG_V_START + CFG_V_VIS - 10'd1),

	.ram_addr(spr_parse_addr), .ram_data(spr_parse_q),
	.regs_flat(sprreg_flat),

	.rom_base(SPR_BASE),
	// B.Rap's downloaded sprite image is compacted to 8 MiB while MAME's
	// logical 16 MiB region zero-fills the upper half.
	.rom_zero_upper_8m(game_id == 8'd5),
	.sdr_req(p67_req), .sdr_addr(p67_addr),
	.sdr_ack(p67_ack), .sdr_dout(p67_dout),

	.rd_x(10'(screen_x)), .rd_y(10'(screen_y)),
	.spr_pix(spr_pix), .spr_prio(spr_prio),

	.busy(spr_busy), .overrun(spr_overrun)
);

// --------------------------------------------------------------- mixer
wire [10:0] mix_pen;

kaneko_mixer u_mix
(
	.layer_solid(mix_solid),
	.layer_cat_f(mix_cat),
	.layer_colour_f(mix_colour),
	.layer_pix_f(mix_pix),

	.spr_pix(spr_off ? 14'd0 : spr_pix),
	.spr_prio(spr_off ? 2'd0  : spr_prio),

	.view2_2_pri(VIEW2_2_PRI),
	.spr_pri_f(SPR_PRI_SEL),
	.tile_colbase(TILE_COLBASE_CFG),
	.spr_colbase(SPR_COLBASE_CFG),

	.pen(mix_pen), .prio_out(), .sprite_won()
);

// --------------------------------------------------------------- inputs
// Everything on this board is ACTIVE LOW, and the ports are read as words at
// e00000-e00007. Read from INPUT_PORTS_START(bakubrkr), not guessed:
//
//   e00000 P1      bit 0    flip screen DIP        bit 8   P1 up
//                  bit 1    service DIP            bit 9   P1 down
//                  bits 2-7 unused DIPs            bit 10  P1 left
//                                                  bit 11  P1 right
//                                                  bit 12  P1 button 1
//                                                  bit 13  P1 button 2
//   e00002 P2      bits 8-13, the same for player 2; low byte unused
//   e00004 SYSTEM  bit 8  start 1     bit 12  service (no toggle)
//                  bit 9  start 2     bit 13  tilt (the game's pause)
//                  bit 10 coin 1      bit 14  service 1
//                  bit 11 coin 2      bit 15  unknown
//   e00006 UNK     unused on this board; MAME reads all ones
//
// The DIPs in P1's low byte are the only two this game has — everything else
// is configured in its test mode, which is why there is no DIP menu here.
//
// MiSTer joystick bit order is from the main firmware's own table
// (menu.cpp: joy_button_map): RIGHT, LEFT, DOWN, UP, A, B, X, Y, L, R,
// SELECT, START. The CONF_STR J1 names attach to bit 4 upwards, so Attack is A
// and Jump is B; Start and Coin are named too AND accept the dedicated
// START/SELECT buttons, because players expect both to work.
//
// No "jn" line: this framework's firmware matches an UPPERCASE 'J' with 'D',
// 'A' or 'N' in the second position (user_io.cpp), so a lowercase "jn,..."
// is silently ignored rather than doing nothing visible but useful.
wire [15:0] joy = joystick_0 | joystick_1 | joystick_2;   // either pad may work the menus

wire p1_right = joystick_0[0], p1_left = joystick_0[1];
wire p1_down  = joystick_0[2], p1_up   = joystick_0[3];
wire p1_b1    = joystick_0[4], p1_b2   = joystick_0[5];

wire p2_right = joystick_1[0], p2_left = joystick_1[1];
wire p2_down  = joystick_1[2], p2_up   = joystick_1[3];
wire p2_b1    = joystick_1[4], p2_b2   = joystick_1[5];
wire p3_right = joystick_2[0], p3_left = joystick_2[1];
wire p3_down  = joystick_2[2], p3_up   = joystick_2[3];
wire p3_b1    = joystick_2[4], p3_b2   = joystick_2[5];

wire start1 = joystick_0[6] | joystick_0[11];
wire start2 = joystick_1[6] | joystick_1[11];
wire start3 = joystick_2[6] | joystick_2[11];
wire coin1  = joystick_0[7] | joystick_0[10];
wire coin2  = joystick_1[7] | joystick_1[10];
wire coin3  = joystick_2[7] | joystick_2[10];
// SERVICE COIN, not the service switch. This board has three separate service
// inputs and conflating them is easy:
//
//   P1 bit 1     PORT_SERVICE_DIPLOC   a DIP SWITCH  -> OSD toggle below
//   SYSTEM b12   PORT_SERVICE_NO_TOGGLE  momentary test button, left unpressed
//   SYSTEM b14   IPT_SERVICE1          service COIN, momentary -> this button
//
// The switch is the one that gets you into the test menu and it belongs in the
// OSD, where it is. This is the credit-without-a-coin button, which is
// momentary by nature and cannot be a toggle.
wire svc_coin = joy[9];

// Service is a DIP, not a button: held, and off by default. Flip screen is a
// DIP too but is no longer offered -- see dip_flip below.
// Active low, so 1 is "not set".
// HELD AT THE FACTORY POSITION, and no longer an OSD option.
//
// This is the board's Flip_Screen DIP -- bit 0 of the word at c00000/e00000,
// active low, so 1 is Off, which is what MAME defaults it to.
//
// It was exposed in the OSD and did nothing a player could see. Audit against
// kaneko_tmap.cpp found the actual missing path: VIEW2 register 4 bits 9/8
// globally flip both tile layers, but the current line renderer does not yet
// consume those bits. B.Rap's VU-002 fliptype=1 is correctly implemented and
// is unrelated. Keep the DIP at its factory position until VIEW2 global flip
// is implemented and oracle-tested; do not fake this with MiSTer rotation.
//
// Orientation is handled by the Rotation option, which turns the finished
// picture through MiSTer's framebuffer and is a different mechanism entirely.
//
// Bit 13 is now unused. The OSD names its bits explicitly, so nothing
// renumbered when the line went.
wire dip_flip    = 1'b1;
wire dip_service = ~status[14];

// THE INPUT WORDS ARE ASSEMBLED DIFFERENTLY PER BOARD, NOT JUST MOVED.
//
// This is the one per-game difference that is not a number. On this board the
// start and coin bits are in SYSTEM; on the Blaze On board they are in the P1
// and P2 words alongside that board's DIP switches, and SYSTEM carries only
// service, tilt and the service coin:
//
//   explbrkr / mgcrystl        blazeon / wingforc
//   P1     b0  flip DIP        DSW2_P1  b0-7  difficulty, lives, demo, service
//          b1  service DIP              b8-13 P1 up/down/left/right/B1/B2
//          b8-13 P1 controls            b14   START1     b15  COIN1
//   P2     b8-13 P2 controls    DSW1_P2 b0-7  Coin_A, Coin_B
//   SYSTEM b8  START1                   b8-13 P2 controls
//          b9  START2                   b14   START2     b15  COIN2
//          b10 COIN1            UNK     unused
//          b11 COIN2            SYSTEM  b13 service  b14 tilt  b15 service coin
//          b12 service
//          b13 tilt
//          b14 service coin
//
// Everything is active low on both. Blaze On also has REAL DIP switches where
// Explosive Breaker configures everything through its test mode, so those bits
// come from the OSD rather than reading as "not set".
wire [5:0] p1_bits = { ~p1_b2, ~p1_b1, ~p1_right, ~p1_left, ~p1_down, ~p1_up };
wire [5:0] p2_bits = { ~p2_b2, ~p2_b1, ~p2_right, ~p2_left, ~p2_down, ~p2_up };
wire [5:0] p3_bits = { ~p3_b2, ~p3_b1, ~p3_right, ~p3_left, ~p3_down, ~p3_up };

// ---- Explosive Breaker / Magical Crystals
//
// THESE TWO ARE NOT THE SAME WORDS, and every difference is in the bits that
// are NOT there. A bit MAME never mentions in INPUT_PORTS_START reads ZERO; a
// bit declared IPT_UNKNOWN with IP_ACTIVE_LOW reads ONE. The two look
// identical in a listing and are opposite on the bus. This is the fault that
// parked Blaze On for a session -- its SYSTEM word is 0xFF00 idle, not
// 0xFFFF -- and the same reading was never applied to these two games.
//
//                       Explosive Breaker            Magical Crystals
//   c00000/e00000  bits 2-7 DIPUNUSED   -> 1    bits 2-7 DIPUNUSED   -> 1
//   c00002/e00002  low byte  absent     -> 0    low byte IPT_UNKNOWN -> ff
//   c00004/e00004  low byte  absent     -> 0    low byte IPT_UNKNOWN -> ff
//   c00006         port exists, empty   -> 0    NO SUCH PORT
//
// Explosive Breaker plainly never tests the ones that differ, since it has run
// correctly all along. Magical Crystals reaches its test screen and stops with
// the 68000 masked at level 7, which is what sent this table back to
// INPUT_PORTS_START to be read bit by bit a second time.
wire [7:0]  eb_lo   = (game_id == 8'd1) ? 8'hff : 8'h00;   // 1 = mgcrystl

// BITS 7..2 ARE ONES, NOT ZEROS. They were zeros, and the comment above said
// they were "absent". They are not absent in either game:
//
//   PORT_DIPUNUSED_DIPLOC( 0x0004, 0x0004, "SW1:3" )  /* Listed as "Unused" */
//   ... 0x0008, 0x0010, 0x0020, 0x0040, 0x0080, all the same shape
//
// PORT_DIPUNUSED_DIPLOC(mask, default, loc) with default EQUAL TO THE MASK is a
// DIP switch in the off position, and these are active low, so the board pulls
// every one of them HIGH. bakubrkr and mgcrystl declare them identically.
//
// Explosive Breaker never tests them, which is why it has run correctly for
// weeks with all six driven low and why this was not noticed. "Listed as
// Unused" in the manual describes the CABINET, not the program -- it says
// nothing about whether the game reads the word.
wire [15:0] in_p1_eb  = { 2'b11, p1_bits, 6'b111111, dip_service, dip_flip };
wire [15:0] in_p2_eb  = { 2'b11, p2_bits, eb_lo };
wire [15:0] in_sys_eb = { 1'b1, ~svc_coin, ~pause, 1'b1,
                          ~coin2, ~coin1, ~start2, ~start1, eb_lo };

// ---- Blaze On board. The DIPs are OSD switches; default all ones, which is
// every setting at its factory position because they are active low.
wire [7:0]  dsw2 = { dip_service, 7'h7f };
wire [15:0] in_p1_bz  = { ~coin1, ~start1, p1_bits, dsw2 };
wire [15:0] in_p2_bz  = { ~coin2, ~start2, p2_bits, 8'hff };
// SYSTEM on this board reads 0xFF00 IDLE, NOT 0xFFFF. From MAME's
// INPUT_PORTS_START(blazeon), the port defines only the high byte:
//
//   0x8000  IPT_SERVICE1            (service coin)
//   0x4000  IPT_TILT
//   0x2000  PORT_SERVICE_NO_TOGGLE  (the service-mode DIP)
//   0x1000..0x0100  IPT_UNKNOWN     (active low, so 1 when idle)
//   0x00ff  NOT DEFINED AT ALL
//
// Undefined bits in a MAME port read ZERO. This core returned all ones, and
// the bus-trace diff against MAME caught it as the first divergence past the
// self-test:
//
//     ours   c00006 R ffff        mame   c00006 R ff00
//
// The game reads SYSTEM, tests the low byte, finds it non-zero and jumps to
// the park loop at 0x000100 — which is why the 68000 was found spinning in
// three instructions there with no exception ever taken. An idle input word is
// not "all ones"; it is whatever the board actually drives, and the unwired
// half of this one drives nothing.
wire [15:0] in_sys_bz = { ~svc_coin, ~pause, dip_service, 5'h1f, 8'h00 };

// CALC3 board (B.Rap/Shogun), from MAME brapboys/shogwarr inputs:
// high byte is controls plus Start/Coin; the undefined low byte reads zero.
// SYSTEM is player 3 on B.Rap; joystick_2 supplies its directions/buttons/start/coin.
wire [15:0] in_p1_c3  = { ~coin1, ~start1, p1_bits, 8'h00 };
wire [15:0] in_p2_c3  = { ~coin2, ~start2, p2_bits, 8'h00 };
wire [15:0] in_sys_c3 = { ~coin3, ~start3, p3_bits, 8'h00 };
wire [15:0] in_p1     = CALC3_IO ? in_p1_c3  : INPUTS_BLAZEON ? in_p1_bz  : in_p1_eb;
wire [15:0] in_p2     = CALC3_IO ? in_p2_c3  : INPUTS_BLAZEON ? in_p2_bz  : in_p2_eb;
wire [15:0] in_system = CALC3_IO ? in_sys_c3 : INPUTS_BLAZEON ? in_sys_bz : in_sys_eb;

// ----------------------------------------------------- palette / CPU view
// Mode 3 shows PALETTE RAM as a grid of swatches: 64 across by 32 down, each
// cell 4 x 7 pixels, covering all 2048 entries in 256 x 224.
//
// This is the cheapest proof that the CPU is running. The palette is RAM the
// game writes; if colours appear where the core powered up black, the 68000 is
// executing and its writes are reaching the right memory through the right
// decode. A tile view cannot show that — tiles come from ROM and look the same
// whether the CPU runs or not.
// Release build: palette-swatch diagnostic is unreachable. Keep constants here
// so Quartus cannot infer the old generic /7 divider before pruning the mux.
wire [5:0] sw_col = 6'd0;
wire [4:0] sw_row = 5'd0;

// One palette read port, two customers: the game path asks for the pen the
// mixer chose, the swatch view walks the whole table.
assign pal_rd_addr = mix_pen; // release: diagnostic palette walk pruned

wire [7:0] pal_r = {pal_rd_q[9:5],   pal_rd_q[9:7]};
wire [7:0] pal_g = {pal_rd_q[14:10], pal_rd_q[14:12]};
wire [7:0] pal_b = {pal_rd_q[4:0],   pal_rd_q[4:2]};

// Bus cycles per frame, across the top, as twenty binary blocks — MSB left,
// green for a set bit, dark red for a clear one so the field itself is visible
// and "no readout at all" cannot be confused with "the count is zero".
//
// It was a bar of length `bus_cycles_lat >> 8`, which needs 256 cycles in a
// frame to light one pixel. The 68000 was managing four, so the bar rendered
// empty and looked exactly like a CPU held in reset. Two failures that want
// opposite fixes cannot share one indicator — rule 6: check the instrument
// could have seen it.
localparam int unsigned ALV_BIT_W = 8;
localparam int unsigned ALV_BITS  = 20;
localparam int unsigned IRQ_BITS  = 8;

// Row 0, green: bus cycles per frame, 20 bits.
wire in_alive_row = (screen_y >= 9'd16) && (screen_y < 9'(16 + 6))
                 && (screen_x < 9'(ALV_BITS * ALV_BIT_W));
wire [4:0] alive_bit = 5'(ALV_BITS - 1) - 5'(screen_x[8:3]);
wire       alive_set = bus_cycles_lat[alive_bit];

// Row 1, amber: interrupts acknowledged per frame, 8 bits. A different colour
// so the two readouts cannot be mistaken for one wide number.
wire in_irq_row = (screen_y >= 9'd24) && (screen_y < 9'(24 + 6))
               && (screen_x < 9'(IRQ_BITS * ALV_BIT_W));
wire [2:0] irq_bit = 3'(IRQ_BITS - 1) - 3'(screen_x[5:3]);
wire       irq_set = irq_cnt_lat[irq_bit];

// Rows 4-7, yellow: the OKI sound path, per frame, one row per link in the
// chain. Top to bottom:
//
//   4  CPU writes reaching the chip at 400401
//   5  sample-ROM fetches the feeder answered
//   6  clocks with a channel flagged busy — the chip accepted a play command
//   7  clocks where the chip produced a non-zero sample
//
// The first dark row is where the path breaks, and each one rules out
// everything above it. Yellow because magenta read too close to the cyan
// overrun row above it to tell apart on a photograph.
wire in_oki_row = (screen_y >= 9'd40) && (screen_y < 9'(40 + 24))
               && (screen_x < 9'(16 * ALV_BIT_W));
wire [3:0] oki_bit = 4'd15 - 4'(screen_x[6:3]);
// THE Z80 SOUND-PORT CENSUS, 2026-08-22. Was the OKI chain for one build.
//
// That build answered its question: the OKI rows lit whenever Wing Force made
// any sound and were dark when it did not, so the whole OKI path -- writes,
// sample fetch, channel busy, non-zero output -- is correct and driven. The
// fault is upstream, in the Z80 not producing sound at all at those moments,
// and Wing Force's music is the YM2151 rather than the OKI (MAME writes the YM
// 232-540 times a second continuously; the OKI only during the demo).
//
// So the rows now count what the Z80 actually does, to diff against
// tools/mame_z80_ports.lua on the same title. Expected per frame, from MAME:
//
//   row 4  YM2151 writes        menu ~8    demo ~18
//   row 5  YM2151 status reads  menu ~120  demo ~107
//   row 6  OKI writes           menu 0     demo 0-1
//   row 7  4 MHz ticks LOST to a ROM-cache stall, saturating at ffff
//
// Rows 4-6 near MAME's numbers with no sound means the chips are being driven
// and the fault is past them. All three near zero means the Z80 is not getting
// round its loop -- and row 7 says whether the cache this session introduced
// is why. Row 7 saturated is the smoking gun for that; row 7 small clears it.
//
// Blaze On is NOT a control for this. Its music and effects sound right, which
// is not the same as being complete, and nobody has compared it against
// anything. Run the census there too.
// ROWS MOVED DOWNSTREAM, 2026-08-22. The census answered its question: with
// Wing Force silent, the Z80 wrote the YM about 15 times a frame and polled its
// status a hundred-odd times, which is MAME's rate (8-18 and ~107-120). The
// CPU, its ROM cache -- measured at a 0.5% miss rate against a real MAME fetch
// trace -- and the command path are all healthy, and the fault is past the
// chip's write port. So:
//
//   row 4  YM2151 writes per frame          the control, should stay ~15
//   row 5  clocks with jt51's output non-zero
//   row 6  clocks with the MIXED output non-zero
//   row 7  4 MHz ticks lost to a ROM-cache stall
//
// Row 5 dark with row 4 healthy means jt51 is being written and producing
// nothing -- its state or its enables. Row 5 lit and row 6 dark means the
// mix is eating it, which is where the OKI is summed in at full weight next
// to the YM before the halving.
// WHICH REGISTERS, against MAME's own figures for the same title.
// tools/mame_ym_regs.lua counts 900 frames of a working Wing Force:
//
//   0x14  timer control  3506 writes  ~3.9 per frame   the tempo loop
//   0x08  KEY ON/OFF     1007 writes  ~1.1 per frame   the notes themselves
//
// Row 4 near 4 and row 5 near 1 means the driver is doing what the oracle's
// does and the fault is inside jt51 or past it. Row 4 healthy with row 5 at
// zero means the tempo loop runs and no note is ever keyed, which is a
// different fault from anything chased so far. Both at zero means the writes
// are not reaching the chip after all.
// WHERE THE CPU IS. The YM census answered its question on the Blaze On
// board and is no use on Magical Crystals, which has no Z80 at all -- four
// dark rows that mean nothing. It runs with a healthy bus-cycle count and
// ZERO interrupts acknowledged, so it is looping before it enables them.
//
//   row 4  last bus address, high half (a[23:16])
//   row 5  last bus address, low half  (a[15:0])
//   row 6  last UNMAPPED address, low half
//   row 7  unmapped accesses per frame -- zero means it is not lost, it is
//          waiting for something that never comes
// The scratch block, pointed at the Z80 sound ports for Wing Force. The 68000
// probe it carried is no longer needed: Magical Crystals boots.
// The scratch block, pointed at SDRAM occupancy for the sprite-bitmap move.
// All four are fast clocks out of the 768 a scanline lasts.
// B.Rap diagnostic build: these four rows now expose the CALC3 boundary that
// differs between successful long simulation and the post-pass-5 hardware failure.
// Row 4: COM strobe mask in low nibble. Row 5: current CALC3 table/unknown byte.
// Row 6: current DMA write pointer low word. Row 7: CPU/CALC3 shared-RAM activity
// signature (init/xfer/save/busy plus high DMA pointer bits). This is intentionally
// test-build instrumentation; release restores the generic occupancy census.
wire [15:0] c3_diag_phase = {8'h00, c3_xfer_table};
wire [15:0] c3_diag_cmd   = {c3_xfer_table, c3_xfer_unk};
wire [15:0] c3_diag_dma   = c3_dma_write_addr[15:0];
wire [15:0] c3_diag_state = {c3_dma_write_addr[23:16], 2'b00,
                             c3_ee_save_busy, c3_xfer_valid, c3_init_done,
                             c3_cmd_ram_en, c3_dma_ram_en, c3_ram_we};
wire [15:0] oki_row_val = CALC3_IO
                        ? ((screen_y < 9'd46) ? {12'h000,calc3_strobe}
                         : (screen_y < 9'd52) ? c3_diag_cmd
                         : (screen_y < 9'd58) ? c3_diag_dma
                                              : c3_diag_state)
                        : ((screen_y < 9'd46) ? occ_any_l
                         : (screen_y < 9'd52) ? occ_tile_l
                         : (screen_y < 9'd58) ? occ_spr_l
                                              : occ_peak_l);
wire       oki_set = oki_row_val[oki_bit];

// Row 9, magenta: the RAW joystick word for pad 1, live — not a per-frame
// count like every other row. Set apart from the sprite row above it, which is
// in turn set apart from the four yellow sound rows: rows 4-7 are deliberately
// contiguous because they are one chain and read as a block, and anything that
// is NOT part of that chain has to be visibly separate or it looks like a
// fifth sound row. Bit 0 is at the RIGHT, so pressing the button
// mapped to A lights the fifth block from the right.
//
//   0 right  1 left  2 down  3 up  4 A  5 B  6 X  7 Y
//   8 L      9 R    10 select  11 start
//
// This exists because "there is no fire button" is not answerable from the
// RTL: the wiring matches MAME's INPUT_PORTS exactly, so the question is which
// bits the pad actually produces, and that is only visible here.
wire in_joy_row = (screen_y >= 9'd82) && (screen_y < 9'(82 + 6))
               && (screen_x < 9'(16 * ALV_BIT_W));
wire [3:0] joy_bit = 4'd15 - 4'(screen_x[6:3]);
// RESTORED to the live joystick word. The unmapped-access diagnostic that
// borrowed this row did its job: the memory map is now verified from three
// directions — the MAME bus trace, the per-game page table, and the register
// readout — and nothing is unmapped that should not be.
wire       joy_set = joystick_0[joy_bit];

// Row 8, white: sprite passes that did not finish before the next frame
// started. Zero is correct. Non-zero means the renderer ran out of frame —
// 1024 sprites at one pixel per clock, each pixel able to miss a 2.25 MB
// sample of ROM, is the one part of the video path with no fixed upper bound.
wire in_spr_row = (screen_y >= 9'd72) && (screen_y < 9'(72 + 6))
               && (screen_x < 9'(16 * ALV_BIT_W));
wire [3:0] spr_bit = 4'd15 - 4'(screen_x[6:3]);
// RESTORED. This row is sprite passes that did not finish before the next
// frame started, and it is the measurement that answers a real open question:
// the Blaze On board carries TWO VU-002 sprite chips reading one shared sprite
// list, for "double sprite bitmap size". This core renders that list with ONE
// engine into a 320-wide bitmap, which covers the same area — but unlike MAME
// it has a real per-frame time budget. If this row goes non-zero in a busy
// scene, one engine is not keeping up where two chips did.
wire       spr_set = spr_overrun_lat[spr_bit];

// Rows 10 and 11: the unmapped access. Added for the Blaze On black screen,
// where every other row read zero and there was nothing left to look at.
//
//   10  orange  unmapped accesses this frame, 16 bits
//   11  blue    the address of the last one, a[23:8] — the top 16 bits of the
//               23-bit word address, so 0x980000 reads as 9800 and a page is
//               identifiable without counting to 23
//
// Below the joystick row and separated from it, because they are a different
// kind of readout: row 10 is per-frame like the counters above, row 11 is a
// latched value that HOLDS until the next unmapped access, which is what makes
// a stuck CPU photographable.
wire in_unm_row = (screen_y >= 9'd92) && (screen_y < 9'(92 + 6))
               && (screen_x < 9'(16 * ALV_BIT_W));
wire [3:0] unm_bit = 4'd15 - 4'(screen_x[6:3]);
wire       unm_set = unmapped_cnt_lat[unm_bit];

wire in_uad_row = (screen_y >= 9'd100) && (screen_y < 9'(100 + 6))
               && (screen_x < 9'(16 * ALV_BIT_W));
wire [3:0] uad_bit = 4'd15 - 4'(screen_x[6:3]);
wire       uad_set = unmapped_addr_lat[uad_bit + 4'd8];

// Row 2, cyan: line fetches that overran, per frame, 16 bits. All dark means
// the feeder is keeping up and the tearing is somewhere else entirely.
wire in_ovr_row = (screen_y >= 9'd32) && (screen_y < 9'(32 + 6))
               && (screen_x < 9'(16 * ALV_BIT_W));
wire [3:0] ovr_bit = 4'd15 - 4'(screen_x[6:3]);
wire       ovr_set = overrun_lat[ovr_bit];

// One column of every block left dark, so adjacent set bits stay countable.
//
// Off by default. The readouts are how the CPU and the interrupts were
// diagnosed and they stay in the build for the next time something stops, but
// they sit on top of the picture, so the picture wins unless asked otherwise.
wire dbg_on   = 1'b0; // release: diagnostic boot/bus overlay pruned
// A SOLID BACKDROP, because three readings in a row were unreadable.
//
// The overlay used to paint only where a block is, so the game showed through
// the one-column gap between blocks and through every row's background. On a
// black screen that is fine and it is how Magical Crystals was diagnosed. Over
// a bright, busy picture -- Wing Force's ranking screen, a playfield full of
// sprites -- the blocks blend into the artwork and the readings are guesses.
//
// It now covers a solid rectangle over the whole readout: the panel is opaque
// black, the blocks are drawn on it, and nothing behind it is visible. The
// measurements this exists to take are taken on BUSY screens by definition,
// since that is where the bandwidth goes, so legibility over artwork is not a
// nicety.
wire in_dbg_panel = dbg_on
                 && (screen_y >= 9'd12) && (screen_y < 9'd108)
                 && (screen_x < 9'(20 * ALV_BIT_W));

wire in_dbg_blk = (in_alive_row || in_irq_row || in_ovr_row || in_oki_row
                   || in_spr_row || in_joy_row
                   || in_unm_row || in_uad_row)
                && (screen_x[2:0] != 3'd7);

wire in_dbg   = dbg_on && in_dbg_panel;
wire dbg_bit  = in_alive_row ? alive_set : in_irq_row ? irq_set
              : in_ovr_row ? ovr_set : in_spr_row ? spr_set
              : in_joy_row ? joy_set
              : in_unm_row ? unm_set : in_uad_row ? uad_set : oki_set;
// Outside a block the panel is black; inside, the bit decides lit or dark red.
wire dbg_set  = in_dbg_blk && dbg_bit;
wire dbg_dark = in_dbg_blk && !dbg_bit;

// NIBBLE SEPARATORS, so a sixteen-bit row reads as four hex digits instead of
// sixteen blocks to be counted. Every fourth gap column is dim grey rather
// than black. Counting to sixteen off a photograph is where the misreadings
// have come from, and hex is what every number in the notes is written in.
wire dbg_tick = dbg_on && in_dbg_panel && !in_dbg_blk
              && (screen_x[2:0] == 3'd7) && (screen_x[4:3] == 2'd3);

wire [7:0] dbg_r = dbg_set ? ((in_irq_row || in_oki_row || in_spr_row
                                || in_joy_row || in_unm_row) ? 8'hff : 8'h00)
                 : dbg_dark ? 8'h40 : dbg_tick ? 8'h30 : 8'h00;
wire [7:0] dbg_g = dbg_set ? (in_irq_row ? 8'hc0 : in_unm_row ? 8'h80
                              : (in_joy_row || in_uad_row) ? 8'h00 : 8'hff)
                 : dbg_tick ? 8'h30 : 8'h00;
wire [7:0] dbg_b = (dbg_set && (in_ovr_row || in_spr_row || in_joy_row
                                || in_uad_row)) ? 8'hff
                 : dbg_tick ? 8'h30 : 8'h00;

// The game picture and the palette swatches both come out of the palette RAM,
// so they share the same decode.
// Both remaining views come out of the palette RAM, so they share the decode
// and differ only in which address was asked for.
wire [7:0] src_r = pal_r;
wire [7:0] src_g = pal_g;
wire [7:0] src_b = pal_b;

wire [7:0] game_out_r = src_r;
wire [7:0] game_out_g = src_g;
// dbg_b, not 8'h00. The blue channel was hardcoded off whenever the overlay
// was on, so the cyan overrun row rendered green, the white sprite row
// rendered yellow and the magenta joystick row rendered red — three rows
// documented by colour and none of them that colour. It never mattered while
// every one of them read zero, because a clear bit is dark red regardless.
wire [7:0] game_out_b = src_b;
reg [1:0] hs_d, vs_d, de_d, cep_d;
reg [9:0] hcnt_d0, hcnt_d1, vcnt_d0, vcnt_d1;
always @(posedge clk_sys) begin
	if(rst_sys) begin
		hs_d <= 2'b00; vs_d <= 2'b00; de_d <= 2'b00; cep_d <= 2'b00;
		hcnt_d0 <= 10'd0; hcnt_d1 <= 10'd0;
		vcnt_d0 <= 10'd0; vcnt_d1 <= 10'd0;
	end else begin
		hs_d  <= {hs_d[0],  hs};
		vs_d  <= {vs_d[0],  vs};
		de_d  <= {de_d[0],  de};
		cep_d <= {cep_d[0], ce_pix};
		hcnt_d0 <= hcnt; hcnt_d1 <= hcnt_d0;
		vcnt_d0 <= vcnt; vcnt_d1 <= vcnt_d0;
	end
end


// Analogizer export only: hblank/vblank delayed exactly like hs/vs/de above.
reg [1:0] ana_hb_d, ana_vb_d;
always @(posedge clk_sys) begin
	if(rst_sys) begin ana_hb_d <= 2'b00; ana_vb_d <= 2'b00; end
	else begin ana_hb_d <= {ana_hb_d[0], hb}; ana_vb_d <= {ana_vb_d[0], vb}; end
end
assign VGA_HB = ana_hb_d[1];
assign VGA_VB = ana_vb_d[1];

assign CLK_VIDEO = clk_sys;
assign CE_PIXEL = cep_d[1];
assign VGA_HS = hs_d[1];
assign VGA_VS = vs_d[1];
assign VGA_DE = de_d[1];
assign VGA_R = de_d[1] ? game_out_r : 8'd0;
assign VGA_G = de_d[1] ? game_out_g : 8'd0;
assign VGA_B = de_d[1] ? game_out_b : 8'd0;
endmodule
`default_nettype wire
