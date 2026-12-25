// bus68k.sv — 68000 bus controller / address decoder for Fantasia.
// Machine config `comad` = expro02 base + addrmap `fantasia_map` + VIEW2
// (invert_flip) + no CALC1 (MAME expro02.cpp), for ROM set `fantasia`
// (940429 PCB). Word address = CPU byte address >> 1 (fx68k eab is [23:1]).
//
//   bytes 0x000000-0x4FFFFF  ROM maincpu region            [backend RO]
//   bytes 0x500000-0x51FFFF  fg_ind8 bitmap RAM            [backend RW]
//   bytes 0x520000-0x53FFFF  bg_rgb555 bitmap RAM          [backend RW]
//   bytes 0x580000-0x583FFF  VIEW2 vram/scroll             [BRAM in view2]
//   bytes 0x600000-0x600FFF  palette RAM (GRBx_555)        [BRAM in fb_layers]
//   bytes 0x680000-0x68001F  VIEW2 regs                    [regs in view2]
//   bytes 0x700000-0x700FFF  sprite RAM (512 x 4 words)    [BRAM in spr]
//   bytes 0x780000-0x78001F  sprite regs                   [regs in spr]
//   bytes 0x800000/2/4       DSW1 / DSW2 / SYSTEM (0x800006-7 nop)
//   byte  0x900000           OKI bank (even byte, data&0x0F)
//   bytes 0xA00000-1         nop write
//   bytes 0xC80000-0xC8FFFF  work RAM                      [BRAM here]
//   byte  0xD80001 / 0xE80001 VIEW2 tilebank layer1/layer0 (odd byte)
//   byte  0xF00000           OKI M6295 (even byte; read = real chip status)
//
// Bus discipline (matches real periphery):
//  - READS: zero-wait-state. Local BRAM reads pipe 2 ticks (sync read) before
//    data is latched; backend reads wait for the memory's ack. iEdb is driven
//    once when valid and held until ASn rises.
//  - WRITES: the 68000 only drives write data mid-cycle (after the opcode
//    fetches), so data is latched at cycle completion and strobes fire one
//    tick later. Backend writes are held in a pending register until acked.
//  - IACK cycles (FC=111) assert VPAn (autovector), never DTACK.
//  - Unmapped reads return 0xFFFF; unmapped writes are ignored.
module bus68k
  import fantasia_pkg::*;
(
    input  logic clk,
    input  logic reset,
    input  logic [3:0] board_mode,

    // fx68k bus
    input  logic [23:1] eab,
    input  logic [15:0] oEdb,
    output logic [15:0] iEdb,
    input  logic        ASn, eRWn, UDSn, LDSn,
    output logic        DTACKn,
    output logic        VPAn,
    input  logic        FC0, FC1, FC2,

    // memory backend (ROM + bitmap framebuffers)
    output logic [22:0] mr_addr,
    output logic        mr_req,
    output logic        mr_wr,
    output logic [1:0]  mr_be,
    output logic [15:0] mr_dout,
    input  logic        mr_ack,
    input  logic [15:0] mr_q,
    // Backpressure for posted FG/BG writes.  A write is not DTACKed until
    // the shared core has guaranteed storage for it.
    input  logic        mr_wr_ready,

    // VIEW2 vram/scroll + regs
    output logic [12:0] v2_addr,
    output logic        v2_wr,
    output logic [15:0] v2_dout,
    output logic [1:0]  v2_be,
    input  logic [15:0] v2_din,
    output logic [4:0]  v2r_addr,
    output logic        v2r_wr,
    output logic [15:0] v2r_dout,
    output logic [1:0]  v2r_be,
    input  logic [15:0] v2r_din,

    // palette RAM
    output logic [10:0] pal_addr,
    output logic        pal_wr,
    output logic [15:0] pal_dout,
    output logic [1:0]  pal_be,
    input  logic [15:0] pal_din,

    // sprite RAM + regs
    output logic [10:0] spr_addr,
    output logic        spr_wr,
    output logic [15:0] spr_dout,
    output logic [1:0]  spr_be,
    input  logic [15:0] spr_din,
    output logic [4:0]  sr_addr,
    output logic        sr_wr,
    output logic [15:0] sr_dout,
    output logic [1:0]  sr_be,
    input  logic [15:0] sr_din,

    // work RAM
    output logic [14:0] wram_addr,
    output logic        wram_bank,
    output logic        wram_wr,
    output logic [15:0] wram_dout,
    output logic [1:0]  wram_be,
    output logic        wram_busy,
    input  logic [15:0] wram_din,

    // VIEW2 tilebanks (byte writes)
    output logic        tb1_wr, tb0_wr,
    output logic [7:0]  tb_dout,

    // inputs (active-low words)
    input  logic [15:0] dsw1, dsw2, system_in,
    input  logic [8:0]  vpos,

    // OKI interface
    output logic        oki_wr,
    output logic [7:0]  oki_dout,
    input  logic [7:0]  oki_status,
    output logic        oki_bank_wr,
    output logic [3:0]  oki_bank,
    output logic        board_flip
);

  // ---------------- decode ----------------
  typedef enum logic [4:0] {
    SEL_ROM, SEL_FGFB, SEL_BGFB, SEL_V2, SEL_PAL, SEL_V2R, SEL_SPRRAM,
    SEL_SPRR, SEL_INP, SEL_TIMER, SEL_BANK, SEL_NOP, SEL_WRAM, SEL_TB1, SEL_TB0, SEL_OKI,
    SEL_HIT, SEL_RZ, SEL_OPEN, SEL_ZIP_EXT
  } sel_t;
  sel_t sel;
  sel_t sel_r;      // frozen at cycle start

  wire [22:0] wa = eab;
  // MAME comad_okim6295_r: these derivative boards read floating/random-style data, not true busy status.
  wire mode_fake_oki_status = (board_mode == MODE_COMAD_NOVIEW2) || (board_mode == MODE_SUPMODEL) ||
                              (board_mode == MODE_SMISSW) || (board_mode == MODE_FANTSIA2) ||
                              (board_mode == MODE_SUPMODL2) || (board_mode == MODE_ZIPZAP);

  wire mode_has_view2 = (board_mode == MODE_EXPRO02) || (board_mode == MODE_COMAD_VIEW2);
  wire mode_bootleg_spr = (board_mode == MODE_GALHUSTL) || (board_mode == MODE_ZIPZAP);
  // Comad-family boards use the odd byte at 0x900001 as a separate control latch.
  // Exact ROM disassembly across Modes 1-6 proves bit 6 is active-high board flip.
  wire mode_comad_ctrl = (board_mode >= MODE_COMAD_VIEW2) && (board_mode <= MODE_SUPMODL2);
  logic wram_bank_c;

  // Kaneko CALC1 type-0 block used by original EXPRO-02 Gals Panic.
  logic [15:0] hit_x1p, hit_x1s, hit_y1p, hit_y1s;
  logic [15:0] hit_x2p, hit_x2s, hit_y2p, hit_y2s;
  logic [15:0] hit_mult_a, hit_mult_b, hit_rng;
  logic [7:0]  oki_fake_rng;
  logic [3:0]  hit_addr_r;
  wire [31:0]  hit_product = hit_mult_a * hit_mult_b;
  wire [16:0] hit_dx = {1'b0, hit_x1p} - {1'b0, hit_x2p};
  wire [16:0] hit_dy = {1'b0, hit_y1p} - {1'b0, hit_y2p};
  wire signed [15:0] hit_x12 = $signed(hit_dx[15:0] - hit_x2s);
  wire signed [15:0] hit_y12 = $signed(hit_dy[15:0] - hit_y2s);
  wire signed [15:0] hit_x21 = $signed(hit_dx[15:0] + hit_x1s);
  wire signed [15:0] hit_y21 = $signed(hit_dy[15:0] + hit_y1s);

  // CALC1 type-0 does not merge byte writes with the previous register value.
  // MAME's kaneko_hit_w masks data by the active byte lane, and Jotego's
  // independent jtgals_calc does the same: an unselected byte is written as 0.
  function automatic logic [15:0] hit_write16(
      input logic [15:0] newv, input logic [1:0] be);
    hit_write16 = {be[1] ? newv[15:8] : 8'h00,
                   be[0] ? newv[7:0]  : 8'h00};
  endfunction

  logic [15:0] hit_rdata;
  always_comb begin
    hit_rdata = 16'h0000;
    unique case (wa[3:0])
      4'h0: hit_rdata = 16'h0000; // watchdog/reset read
      4'h1: hit_rdata = 16'h0000; // unknown on real CALC1
      4'h2: begin
        if      (hit_dx[16]) hit_rdata |= 16'h0800;
        else if (hit_dx[15:0] == 16'h0000) hit_rdata |= 16'h0400;
        else                         hit_rdata |= 16'h0200;
        if      (hit_dy[16]) hit_rdata |= 16'h8000;
        else if (hit_dy[15:0] == 16'h0000) hit_rdata |= 16'h4000;
        else                         hit_rdata |= 16'h2000;
        if ((hit_x12 < 0) && (hit_y12 < 0) && (hit_x21 >= 0) && (hit_y21 >= 0))
          hit_rdata |= 16'h0001;
      end
      4'h8: hit_rdata = hit_product[31:16];
      4'h9: hit_rdata = hit_product[15:0];
      4'hA: hit_rdata = hit_rng;
      default: hit_rdata = 16'h0000;
    endcase
  end

  always_comb begin
    sel = SEL_OPEN;
    wram_bank_c = 1'b0;

    // 0x000000-0x4fffff: ROM/data area. Original EXPRO-02 has its OKI at
    // 0x400001; Gals Hustler has a split 0x000000/0x200000 ROM map.
    if (wa < 23'h280000) begin
      if (board_mode == MODE_EXPRO02) begin
        if ((wa < 23'h020000) || ((wa >= 23'h040000) && (wa < 23'h200000))) sel = SEL_ROM;
        else if (wa == 23'h200000) sel = SEL_OKI;
      end else if (board_mode == MODE_GALHUSTL) begin
        if ((wa < 23'h080000) || ((wa >= 23'h100000) && (wa < 23'h180000))) sel = SEL_ROM;
      end else begin
        sel = SEL_ROM;
      end
    end
    // Video base map shared by every derivative. No-VIEW2 boards still make
    // leftover accesses to the VIEW2 ranges; MAME models those as noprw.
    else if (wa < 23'h290000) sel = SEL_FGFB;
    else if (wa < 23'h2A0000) sel = SEL_BGFB;
    else if (wa < 23'h2C0000) sel = SEL_OPEN;
    else if (wa < 23'h2C2000) sel = mode_has_view2 ? SEL_V2 : SEL_RZ;
    else if (wa < 23'h300000) sel = SEL_OPEN;
    else if (wa < 23'h300800) sel = SEL_PAL;
    else if (wa < 23'h340000) sel = SEL_OPEN;
    else if (wa < 23'h340010) sel = mode_has_view2 ? SEL_V2R : SEL_RZ;
    else if (wa < 23'h380000) sel = SEL_OPEN;
    else if (wa < 23'h380800) sel = SEL_SPRRAM;
    // Zip & Zap MAME 701000..71ffff: upper 64 KiB must not alias the BRAM bank.
    else if ((board_mode == MODE_ZIPZAP) && (wa < 23'h388000)) begin sel = SEL_WRAM; wram_bank_c = 1'b1; end
    else if ((board_mode == MODE_ZIPZAP) && (wa < 23'h390000)) sel = SEL_ZIP_EXT;
    else if (wa < 23'h3C0000) sel = SEL_OPEN;
    else if (wa < 23'h3C0010) sel = mode_bootleg_spr ? SEL_RZ : SEL_SPRR;
    else if (wa < 23'h400000) sel = SEL_OPEN;
    else if (wa < 23'h400003) sel = SEL_INP;
    else begin
      unique case (board_mode)
        MODE_EXPRO02: begin
          if      (wa == 23'h480000) sel = SEL_BANK;
          else if ((wa >= 23'h640000) && (wa < 23'h648000)) sel = SEL_WRAM;
          // VIEW2 tile-bank byte registers are part of the original EXPRO-02
          // video base map too (MAME: D80001=layer1, E80001=layer0).
          else if (wa == 23'h6C0000) sel = SEL_TB1;
          else if (wa == 23'h740000) sel = SEL_TB0;
          // CALC1 type-0 protection / hitbox calculator (byte E00000-E00015).
          else if ((wa >= 23'h700000) && (wa < 23'h70000B)) sel = SEL_HIT;
        end
        MODE_COMAD_VIEW2: begin
          if      (wa == 23'h400003) sel = SEL_RZ;
          else if (wa == 23'h480000) sel = SEL_BANK;
          else if (wa == 23'h500000) sel = SEL_NOP;
          else if ((wa >= 23'h640000) && (wa < 23'h648000)) sel = SEL_WRAM;
          else if (wa == 23'h6C0000) sel = SEL_TB1;
          else if (wa == 23'h740000) sel = SEL_TB0;
          else if (wa == 23'h780000) sel = SEL_OKI;
        end
        MODE_COMAD_NOVIEW2: begin
          if      ((wa == 23'h400005) || (wa == 23'h400006)) sel = SEL_TIMER;
          else if (wa == 23'h480000) sel = SEL_BANK;
          else if ((wa >= 23'h600000) && (wa < 23'h608000)) begin sel = SEL_WRAM; wram_bank_c = 1'b1; end
          else if ((wa >= 23'h640000) && (wa < 23'h648000)) sel = SEL_WRAM;
          else if ((wa == 23'h6C0000) || (wa == 23'h740000)) sel = SEL_RZ;
          else if ((wa == 23'h780000) || (wa == 23'h7C0000)) sel = SEL_OKI;
        end
        MODE_SUPMODEL: begin
          if      ((wa == 23'h400003) || (wa == 23'h400004)) sel = SEL_TIMER;
          else if (wa == 23'h480000) sel = SEL_BANK;
          else if (wa == 23'h500000) sel = SEL_NOP;
          else if ((wa >= 23'h640000) && (wa < 23'h648000)) sel = SEL_WRAM;
          else if ((wa == 23'h6C0000) || (wa == 23'h740000)) sel = SEL_RZ;
          else if (wa == 23'h700009) sel = SEL_NOP;
          else if (wa == 23'h7C0000) sel = SEL_OKI;
        end
        MODE_SMISSW: begin
          if      ((wa == 23'h400003) || (wa == 23'h400007)) sel = SEL_TIMER;
          else if (wa == 23'h480000) sel = SEL_BANK;
          else if (wa == 23'h500000) sel = SEL_NOP;
          else if ((wa >= 23'h600000) && (wa < 23'h608000)) sel = SEL_WRAM;
          else if ((wa == 23'h6C0000) || (wa == 23'h740000)) sel = SEL_RZ;
          else if (wa == 23'h700009) sel = SEL_NOP;
          else if (wa == 23'h780000) sel = SEL_OKI;
        end
        MODE_FANTSIA2: begin
          if      (wa == 23'h400004) sel = SEL_TIMER;
          else if (wa == 23'h480000) sel = SEL_BANK;
          else if (wa == 23'h500000) sel = SEL_NOP;
          else if (wa == 23'h640000) sel = SEL_OKI;
          else if ((wa == 23'h6C0000) || (wa == 23'h740000)) sel = SEL_RZ;
          else if ((wa >= 23'h7C0000) && (wa < 23'h7C8000)) sel = SEL_WRAM;
        end
        MODE_SUPMODL2: begin
          if      ((wa == 23'h400003) || (wa == 23'h400004) || (wa == 23'h400005)) sel = SEL_TIMER;
          else if (wa == 23'h480000) sel = SEL_BANK;
          else if (wa == 23'h500000) sel = SEL_NOP;
          // MAME supmodl2 inherits fantsia2_map -> no-VIEW2 base: D80000/E80000 are noprw.
          else if ((wa == 23'h6C0000) || (wa == 23'h740000)) sel = SEL_RZ;
          else if (wa == 23'h640000) sel = SEL_OKI;
          else if ((wa >= 23'h7C0000) && (wa < 23'h7C8000)) sel = SEL_WRAM;
        end
        MODE_GALHUSTL: begin
          if      (wa == 23'h480000) sel = SEL_BANK;
          else if (wa == 23'h500000) sel = SEL_NOP;
          else if (wa == 23'h680000) sel = SEL_OKI;
          else if (wa == 23'h6C0000) sel = SEL_RZ;
          else if ((wa >= 23'h740000) && (wa < 23'h748000)) sel = SEL_WRAM;
        end
        MODE_ZIPZAP: begin
          if      (wa == 23'h480000) sel = SEL_BANK;
          else if (wa == 23'h600000) sel = SEL_OKI;
          else if ((wa >= 23'h640000) && (wa < 23'h648000)) sel = SEL_WRAM;
          else if ((wa == 23'h6C0000) || (wa == 23'h740000)) sel = SEL_RZ;
        end
        default: ;
      endcase
    end
  end

  wire iack_cyc = FC0 & FC1 & FC2 & ~ASn;
  assign VPAn = ~iack_cyc;

  // ---------------- backend path (reads + buffered writes) ----------------
  wire mem_sel = (sel == SEL_ROM) || (sel == SEL_FGFB) || (sel == SEL_BGFB) || (sel == SEL_ZIP_EXT);
  wire cyc     = ~ASn & ~iack_cyc;

  // region-local word address for backend regions
  logic [22:0] mr_addr_r, mr_addr_c;
  always_comb begin
    if (sel == SEL_FGFB)      mr_addr_c = {MR_FGFB[22:16], wa[15:0]};
    else if (sel == SEL_BGFB) mr_addr_c = {MR_BGFB[22:16], wa[15:0]};
    else if (sel == SEL_ZIP_EXT) mr_addr_c = {MR_ZIP_AUX[22:15], wa[14:0]};
    else                      mr_addr_c = MR_MAIN + wa[21:0];
  end

  logic mem_done;
  logic loc_w3;                     // write-completion strobe tick
  logic wr_backend;                 // 1-tick: backend write using frozen metadata
  logic [31:0] dbg_backend_writes;
  // Declare frozen bus data before its first combinational use (ModelSim 10.5b compatible).
  logic [15:0] wr_data_r;
  logic [1:0]  wr_be_r;
  logic [15:0] rd_data;

  assign mr_addr = wr_backend ? mr_addr_r : mr_addr_c;
  assign mr_dout = wr_backend ? wr_data_r : oEdb;
  assign mr_be   = wr_backend ? wr_be_r : {~UDSn, ~LDSn};
  // wr_backend is the frozen transaction type for a posted bitmap write.
  // eRWn is live CPU state and may already describe the following cycle.
  assign mr_wr   = wr_backend;
  // Only real read phases own the backend; a held-AS RMW lane gap is idle.
  assign mr_req  = (cyc & mem_sel & eRWn & ~mem_done & (~UDSn | ~LDSn)) | wr_backend;

  // ---------------- local path state machine ----------------
  typedef enum logic [1:0] { B_IDLE, B_RUN } bstate_t;
  bstate_t bstate;
  // CPU owns the physical WRAM port for the entire decoded WRAM bus cycle.
  // High-score logic may steal only cycles where this is false.
  assign wram_busy = cyc && ((bstate == B_RUN) ? (sel_r == SEL_WRAM)
                                                : (sel == SEL_WRAM));
  logic        fast_done, wr_cycle_r;
  logic        loc_d1, loc_d2;      // local read pipeline
  logic        loc_w1, loc_w2;      // local write pipeline
  logic        wr_fired;
  logic        rearm_wait_lanes; // held-AS RMW interphase must await a fresh lane
  logic        dtack_seen, lanes_ever; // cycle tracking (back-to-back re-arm)            // fire one-shot per write cycle
  logic [15:0] data_l;

  // frozen write metadata (captured at completion, strobes fire one tick later)
  logic        wr_fire;             // 1-tick: issue local device strobe

  // DTACK — combinational, gated on B_RUN (no stale-flag glitches)
  wire in_run = (bstate == B_RUN);
  wire rom_write = wr_cycle_r && (sel_r == SEL_ROM);
  wire local_rd_done  = loc_d2;
  // ACK only after the data/BE latch and one-shot write issue are guaranteed.
  // An early loc_w2 ACK lets a legal lane release discard a palette/WRAM/sprite write.
  wire local_wr_done  = wr_fired;
  wire cycle_complete = mem_sel ? (wr_cycle_r ? (rom_write || loc_w3) : mem_done)
                                : (wr_cycle_r ? local_wr_done : local_rd_done);
  // Backend bitmap writes must not complete on the early local-write pulse:
  // the single-entry SDRAM adapter needs the CPU held until mr_ack, or
  // consecutive 68000 writes overwrite/drop the pending transaction.
  assign DTACKn = (!cyc || !in_run) ? 1'b1 : (cycle_complete ? 1'b0 : 1'b1);

  always_ff @(posedge clk) begin
    if (reset) begin
      bstate <= B_IDLE;
      rearm_wait_lanes <= 1'b0;
      iEdb <= 16'h0000;
      dbg_backend_writes <= 0;
      mem_done <= 0; fast_done <= 0;
      loc_d1 <= 0; loc_d2 <= 0; loc_w1 <= 0; loc_w2 <= 0;
      wr_fire <= 0;
      sel_r <= SEL_OPEN; wr_cycle_r <= 0;
      v2_addr <= 0; v2r_addr <= 0; pal_addr <= 0; spr_addr <= 0;
      wram_addr <= 0; wram_bank <= 1'b0; sr_addr <= 0;
      v2_dout <= 0; v2r_dout <= 0; pal_dout <= 0; spr_dout <= 0;
      wram_dout <= 0; sr_dout <= 0; tb_dout <= 0; oki_dout <= 0; oki_bank <= 0;
      board_flip <= 1'b0;
      v2_be <= 0; v2r_be <= 0; pal_be <= 0; spr_be <= 0; wram_be <= 0;
      sr_be <= 0;
      sr_wr <= 0;
      // A watchdog resets CPU/bus without resetting the shared arbiter or
      // peripheral RAM. Retire every one-shot strobe; never replay it.
      wr_backend <= 0;
      v2_wr <= 0; v2r_wr <= 0; pal_wr <= 0; spr_wr <= 0; wram_wr <= 0;
      tb0_wr <= 0; tb1_wr <= 0; oki_wr <= 0; oki_bank_wr <= 0;
      loc_w3 <= 0; wr_fired <= 0; dtack_seen <= 0; lanes_ever <= 0;
      hit_x1p <= 0; hit_x1s <= 0; hit_y1p <= 0; hit_y1s <= 0;
      hit_x2p <= 0; hit_x2s <= 0; hit_y2p <= 0; hit_y2s <= 0;
      hit_mult_a <= 0; hit_mult_b <= 0; hit_rng <= 16'h1ACE; hit_addr_r <= 0;
      oki_fake_rng <= 8'hA5;
    end else begin
      // Free-running deterministic LFSR models CALC1's hardware random read.
      hit_rng <= {hit_rng[14:0], hit_rng[15] ^ hit_rng[13] ^ hit_rng[12] ^ hit_rng[10]};
      // one-tick pulses
      v2_wr <= 0; v2r_wr <= 0; pal_wr <= 0; spr_wr <= 0; wram_wr <= 0;
      sr_wr <= 0;
      tb0_wr <= 0; tb1_wr <= 0; oki_wr <= 0; oki_bank_wr <= 0;
      wr_fire <= 0; wr_backend <= 0;
      if (wr_backend) dbg_backend_writes <= dbg_backend_writes + 1'b1;

      // cycle tracking: dtack_seen = this cycle's data/strobe accepted;
      // lanes_ever = the CPU asserted UDS/LDS at least once this cycle.
      // A cycle ENDS when ASn rises, OR — for fx68k's back-to-back cycles,
      // where ASn stays low — when the CPU releases both lanes after DTACK.
      if (bstate == B_RUN) begin
        if (cycle_complete) dtack_seen <= 1'b1;
        if (~UDSn | ~LDSn)  lanes_ever <= 1'b1;
      end

      // If AS was released, a later ordinary write can pre-decode before lanes.
      if (ASn) rearm_wait_lanes <= 1'b0;
      if (bstate == B_IDLE) begin
        mem_done  <= 0;
        fast_done <= 0;
        loc_d1 <= 0; loc_d2 <= 0; loc_w1 <= 0; loc_w2 <= 0; loc_w3 <= 0;
        wr_fired <= 0; dtack_seen <= 0; lanes_ever <= 0;
        if (~ASn && ~iack_cyc && (!rearm_wait_lanes || ~UDSn || ~LDSn)) begin
          rearm_wait_lanes <= 1'b0;
          sel_r <= sel;
          wr_cycle_r <= ~eRWn;
          mr_addr_r <= mr_addr_c;
          // freeze read/step addresses for this cycle
          v2_addr  <= wa[12:0];
          v2r_addr <= wa[4:0];
          pal_addr <= wa[10:0];
          spr_addr <= wa[10:0];
          sr_addr  <= wa[4:0];
          wram_addr <= wa[14:0];
          wram_bank <= wram_bank_c;
          hit_addr_r <= wa[3:0];
          v2_be    <= {~UDSn, ~LDSn};
          v2r_be   <= {~UDSn, ~LDSn};
          pal_be   <= {~UDSn, ~LDSn};
          spr_be   <= {~UDSn, ~LDSn};
          wram_be  <= {~UDSn, ~LDSn};
          bstate   <= B_RUN;
        end
      end else begin // B_RUN
        if (mem_sel && !wr_cycle_r) begin
          // backend READ
          if (mr_ack && !mem_done) begin
            mem_done <= 1;
            data_l   <= mr_q;
            iEdb     <= mr_q; // registered data and DTACK become valid together
          end
          fast_done <= mem_done | (mr_ack & ~mem_done);
        end else if (mem_sel && wr_cycle_r) begin
          // backend WRITE (FGFB/BGFB): latch only when the downstream
          // posted-write FIFO guarantees a slot.  If it is full, leave
          // loc_w3 low so DTACK stays high and fx68k naturally waits.  This
          // prevents an already-acknowledged low-byte FG clear from being
          // silently lost under heavy raster/SDRAM contention.
          if (!loc_w1) begin
            loc_w1 <= 1'b1;
          end else if (!loc_w2) begin
            loc_w2    <= 1'b1;
            fast_done <= 1'b1;
          end else if (!loc_w3) begin
            if ((~UDSn | ~LDSn) && mr_wr_ready) begin
              loc_w3     <= 1'b1;
              wr_data_r  <= oEdb;
              wr_be_r    <= {~UDSn, ~LDSn};
              // Main ROM is mapped read-only.  The ROM-write bus cycle is
              // acknowledged above but must never become a posted SDRAM write
              // if fx68k happens to hold its lanes for additional ticks.
              if (sel_r == SEL_FGFB || sel_r == SEL_BGFB || sel_r == SEL_ZIP_EXT)
                wr_backend <= 1'b1;   // apply bitmap write via backend port
            end
          end
        end else if (!wr_cycle_r) begin
          // local READ: sync-BRAM q valid one tick after addr registers
          if (!loc_d1) begin
            loc_d1 <= 1'b1;
          end else if (!loc_d2) begin
            loc_d2    <= 1'b1;
            data_l    <= rd_data;
            iEdb      <= rd_data; // freeze exactly the acknowledged read value
            fast_done <= 1'b1;
            if ((sel_r == SEL_OKI) && mode_fake_oki_status)
              oki_fake_rng <= {oki_fake_rng[6:0], oki_fake_rng[7] ^ oki_fake_rng[5] ^ oki_fake_rng[4] ^ oki_fake_rng[3]};
          end
        end else begin
          // local WRITE: same discipline — latch data+be when the CPU's byte
          // strobes assert, fire the device strobe the tick after. The CPU
          // holds UDS/LDS asserted until the bus cycle ends.
          if (!loc_w1) begin
            loc_w1 <= 1'b1;
          end else if (!loc_w2) begin
            loc_w2    <= 1'b1;
            fast_done <= 1'b1;
          end else if (!loc_w3) begin
            if (~UDSn | ~LDSn) begin
              loc_w3    <= 1'b1;
              wr_data_r <= oEdb;
              wr_be_r   <= {~UDSn, ~LDSn};
            end
          end else if (!wr_fired) begin
            wr_fired <= 1'b1;
            wr_fire  <= 1'b1;
          end
        end
        if (ASn || (dtack_seen && lanes_ever && UDSn && LDSn)) begin
          bstate <= B_IDLE;
          // AS may remain low between 68000 RMW read/write phases.
          // Re-arm only after a new byte lane becomes active.
          rearm_wait_lanes <= !ASn;
        end
      end

      // local device write strobes (fired one tick after data latch)
      if (wr_fire) begin
        wram_dout <= wr_data_r; v2_dout <= wr_data_r; v2r_dout <= wr_data_r;
        pal_dout <= wr_data_r;  spr_dout <= wr_data_r; sr_dout <= wr_data_r;
        tb_dout <= wr_data_r[7:0];
        oki_dout <= (board_mode == MODE_EXPRO02) ? wr_data_r[7:0] : wr_data_r[15:8];
        // byte-enables from the completion latch: the cycle-start capture saw
        // the lanes still deasserted (the CPU asserts them mid-cycle)
        wram_be <= wr_be_r; v2_be <= wr_be_r; v2r_be <= wr_be_r;
        pal_be <= wr_be_r;  spr_be <= wr_be_r; sr_be <= wr_be_r;
        unique case (sel_r)
          SEL_V2:     v2_wr  <= 1;
          SEL_V2R:    v2r_wr <= 1;
          SEL_PAL:    pal_wr <= 1;
          SEL_SPRRAM: spr_wr <= 1;
          SEL_SPRR:   sr_wr  <= 1;
          SEL_WRAM:   wram_wr <= 1;
          SEL_TB1:    if (wr_be_r[0]) begin tb1_wr <= 1; end   // odd byte
          SEL_TB0:    if (wr_be_r[0]) begin tb0_wr <= 1; end   // odd byte
          SEL_BANK: begin
            // Even/UDS byte: four-bit OKI bank, matching MAME's modeled path.
            if (wr_be_r[1]) begin oki_bank_wr <= 1; oki_bank <= wr_data_r[11:8]; end
            // Odd/LDS byte: Comad board-control latch.  Only the proven flip bit
            // is consumed; bits 7/5/4 remain intentionally behavior-neutral.
            if (mode_comad_ctrl && wr_be_r[0]) board_flip <= wr_data_r[6];
          end
          SEL_OKI:    if ((board_mode == MODE_EXPRO02) ? wr_be_r[0] : wr_be_r[1]) begin oki_wr <= 1; end
          SEL_HIT: begin
            unique case (hit_addr_r)
              4'h0: hit_x1p    <= hit_write16(wr_data_r, wr_be_r);
              4'h1: hit_x1s    <= hit_write16(wr_data_r, wr_be_r);
              4'h2: hit_y1p    <= hit_write16(wr_data_r, wr_be_r);
              4'h3: hit_y1s    <= hit_write16(wr_data_r, wr_be_r);
              4'h4: hit_x2p    <= hit_write16(wr_data_r, wr_be_r);
              4'h5: hit_x2s    <= hit_write16(wr_data_r, wr_be_r);
              4'h6: hit_y2p    <= hit_write16(wr_data_r, wr_be_r);
              4'h7: hit_y2s    <= hit_write16(wr_data_r, wr_be_r);
              4'h8: hit_mult_a <= hit_write16(wr_data_r, wr_be_r);
              4'h9: hit_mult_b <= hit_write16(wr_data_r, wr_be_r);
              default: ;
            endcase
          end
          default: ;
        endcase
      end
    end
  end

  // ---------------- read data ----------------
  always_comb begin
    unique case (sel)
      SEL_ROM, SEL_FGFB, SEL_BGFB, SEL_ZIP_EXT: rd_data = data_l;
      SEL_V2:     rd_data = v2_din;
      SEL_V2R:    rd_data = v2r_din;
      SEL_PAL:    rd_data = pal_din;
      SEL_SPRRAM: rd_data = spr_din;
      SEL_SPRR:   rd_data = sr_din;
      SEL_WRAM:   rd_data = wram_din;
      SEL_INP:    rd_data = (eab[2:1] == 2'b00) ? dsw1 :
                            (eab[2:1] == 2'b01) ? dsw2 : system_in;
      SEL_TIMER:  rd_data = {5'd0, vpos[2:0], 8'h00};
      SEL_OKI:    rd_data = (board_mode == MODE_EXPRO02) ? {8'hFF, oki_status} :
                              (mode_fake_oki_status ? {oki_fake_rng, 8'hFF} : {oki_status, 8'hFF});
      SEL_HIT:    rd_data = hit_rdata;
      SEL_RZ:     rd_data = 16'h0000;   // MAME noprw reads return 0
      default:    rd_data = 16'hFFFF;
    endcase
  end

  // iEdb is held between acknowledged reads; see the completion branches.

endmodule
