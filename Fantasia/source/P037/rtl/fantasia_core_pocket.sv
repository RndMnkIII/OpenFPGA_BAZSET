// fantasia_core.sv — top level of the Fantasia FPGA core (clock-agnostic:
// runs at any clk >= ~24MHz; 48MHz nominal so 12MHz 68K phases and
// 16/3 MHz pixels are integral).
//
// Contains: fx68k (cycle-exact 68000), bus decoder, VIEW2 tilemap with the
// EXPRO-02 ROM decryption, Kaneko VU-002 sprites, dual bitmap layers + palette
// compositor, OKI M6295, scanline IRQs (5/4/3 at lines 0/112/224), and the
// memory backend arbiter (priority: CPU > OKI > framebuffers > VIEW2 > sprites).
module fantasia_core
  import fantasia_pkg::*;
(
    input  logic clk,
    input  logic reset,           // registered SYS lifecycle intent, high active
    input  logic cpu_hold_reset,  // registered SYS CPU hold intent
    input  logic guest_write_cancel, // immediate raw cancellation: SPR write ingress only
    input  logic guest_retained_cancel, // local SYS lifecycle cancellation, not raw APF run_enable
    input  logic guest_hard_reset, // board reset: async assertion, SYS-qualified release
    output logic guest_reset_active, // coherent local-reset epoch feedback
    input  logic [3:0] board_mode,
    input  logic [3:0] hs_profile,
    input  logic video_rotate180,
    input  logic video_flip,
    input  logic pause,
    input  logic force_60hz,
    input  logic [2:0] video_diag_view,

    input  logic        hs_save_req,
    input  logic        hs_clear_req,
    input  logic        ioctl_download,
    input  logic        ioctl_upload,
    input  logic        ioctl_wr,
    input  logic [26:0] ioctl_addr,
    input  logic [15:0] ioctl_dout,
    input  logic [15:0] ioctl_index,
    output logic [15:0] hs_ioctl_din,
    output logic        hs_upload_req,
    output logic        hs_busy_save,
    output logic        hs_save_done,
    output logic        hs_save_refused,
    output logic        hs_clear_done,
    output logic        hs_restored,
    output logic        hs_no_file,

    // memory backend
    output logic [22:0] mr_addr,
    output logic        mr_req,
    output logic        mr_new,       // 1-cycle pulse when arbiter starts a new Port-A transaction
    output logic        mr_wr,
    output logic [1:0]  mr_be,
    output logic [15:0] mr_dout,
    input  logic        mr_ack,
    input  logic [15:0] mr_q,

    output logic bitmap_prefetch_valid,
    output logic [7:0] bitmap_prefetch_y,
    output logic [22:0] fb_b_addr,
    output logic        fb_b_req,
    input  logic        fb_b_busy,
    input  logic        fb_b_valid,
    input  logic [31:0] fb_b_q,
    input  logic        fb_b_done,

    output logic [22:0] spr_b_addr,
    output logic        spr_b_req,
    input  logic        spr_b_busy,
    input  logic        spr_b_valid,
    input  logic [15:0] spr_b_q,
    input  logic        spr_b_done,

    output logic hist_mem_rd,hist_mem_wr,
    output logic [28:0] hist_mem_addr,
    output logic [7:0] hist_mem_count,
    output logic [63:0] hist_mem_wdata,
    input logic hist_mem_busy,hist_mem_rvalid,
    input logic [63:0] hist_mem_rdata,

    // inputs (active low, MAME default DIPs = all 1s)
    input  logic [15:0] dsw1,
    input  logic [15:0] dsw2,
    input  logic [15:0] system_in,

    // video
    output logic        ce_pix,
    output logic [8:0]  hcount,
    output logic [8:0]  vcount,
    output logic        hblank, vblank, hsync, vsync, video_on,
    output logic [15:0] pen_out,
    output logic [23:0] rgb_out,
    output logic        out_ce, out_on,   // strobe+visibility of the pixel on pen/rgb
    output logic [8:0]  out_x, out_y,

    // audio
    output logic signed [19:0] pcm_out,
    output logic        ce_sample,

    // debug/verification taps
    output logic        iack,
    output logic        debug_cpu_req,
    output logic [22:0] debug_cpu_addr,
    output logic        debug_cpu_ack,
    output logic        debug_cpu_grant,
    output logic        debug_cpu_raw_ack,
    output logic        debug_cpu_dtack,
    output logic        debug_tile_activity,
    output logic        debug_sprite_activity,
    output logic        debug_video_mem_activity,
    output logic        debug_fb_line_miss,
    output logic        debug_oki_activity,
    output logic [63:0] debug_sprite_bus,
    output logic [63:0] debug_view2_bus,
    output logic [63:0] debug_fb_bus,
    output logic        debug_cpu_extreset,
    output logic        debug_cpu_pwrup,
    output logic [2:0]  debug_cpu_tstate,
    output logic [6:0]  debug_tick
);

  // All local groups sample one registered board reset epoch at the same
  // SYS edge. Distinct preserved roots avoid a raw PSRAM/APF fanout tree.
  wire rst_cpu, rst_cpu_hold, rst_raster, rst_view2, rst_sprite, rst_fb;
  wire rst_audio, rst_storage, rst_wq, rst_arb;
  wire [1:0] guarded_sprite_wr;
  wire [5:0] guarded_retained_wr;
  wire spr_cpu_wr = guarded_sprite_wr[1], spr_reg_wr = guarded_sprite_wr[0];
  wire wram_wr_safe = guarded_retained_wr[5], pal_wr_safe = guarded_retained_wr[4];
  wire v2_wr_safe = guarded_retained_wr[3], v2r_wr_safe = guarded_retained_wr[2];
  wire tb1_wr_safe = guarded_retained_wr[1], tb0_wr_safe = guarded_retained_wr[0];

  wire mode_cpu_10 = (board_mode == MODE_COMAD_NOVIEW2);
  wire mode_view2  = (board_mode == MODE_EXPRO02) || (board_mode == MODE_COMAD_VIEW2);
  wire mode_oki_1584 = (board_mode == MODE_SUPMODEL);
  wire mode_oki_1056 = (board_mode == MODE_GALHUSTL) || (board_mode == MODE_ZIPZAP);
  wire mode_oki_pin7_high = mode_oki_1584 || mode_oki_1056;
  logic board_flip;
  // Galhustl/ZipZap bootlegs use a different sprite descriptor format from normal VU-002.
  wire mode_bootleg_spr = (board_mode == MODE_GALHUSTL) || (board_mode == MODE_ZIPZAP);
  // Sprite GFX region in MAME 0.289: 128 bytes per tile, 4k/8k/16k tiles.
  // Bootleg allocated 8k region (upper half not populated) is not a 4k mirror.
  wire spr_region_4k = (board_mode == MODE_COMAD_VIEW2) || (board_mode == MODE_COMAD_NOVIEW2)
                    || (board_mode == MODE_SUPMODEL) || (board_mode == MODE_SMISSW);
  wire spr_region_8k = (board_mode == MODE_FANTSIA2) || (board_mode == MODE_SUPMODL2)
                    || mode_bootleg_spr;
  wire [13:0] sprite_code_mask = {!(spr_region_4k || spr_region_8k), !spr_region_4k, 12'hfff};

  // ---------------- clock enables ----------------
  // 48MHz clk: phi enables every PHI_DIV ticks (T-state = 4 ticks = 12MHz CPU),
  // pixel every PIX_DIV ticks (5.333MHz); period TICK_PERIOD.
  logic [6:0] tick;
  assign debug_tick = tick;
  always_ff @(posedge clk) begin
    if (rst_raster) tick <= 0;
    else        tick <= (tick == TICK_PERIOD-1) ? 7'd0 : tick + 7'd1;
  end
  logic enPhi1, enPhi2;
  // The raster tick must keep running while paused, but the fx68k
  // phase schedule must not skip an odd number of enables. Freeze the
  // CPU-only four-tick divider until pause is released.
  logic [1:0] cpu12_tick;
  always_ff @(posedge clk) begin
    if (rst_cpu) cpu12_tick <= 2'd0;
    else if (!pause) cpu12_tick <= cpu12_tick + 2'd1;
  end
  wire enPhi1_12 = (cpu12_tick == 2'd0);
  wire enPhi2_12 = (cpu12_tick == 2'd2);
  // Later Comad `fantasia` machine config alone changes the 68000 to 10 MHz.
  // Five alternating phase enables per six 48-MHz clocks reproduces the
  // already smoke-tested Fantasy '95/New Fantasia timing without changing
  // the raster or SDRAM clock domains.
  // fx68k needs two alternating phase enables per emulated CPU clock.
  // 10 MHz therefore means 20 M phase-enables/s from clk_sys=48 MHz = 5/12.
  // A modulo-12 accumulator emits five pulses every twelve sysclks, with
  // 2/3-clock spacing (average 2.4), and alternates Phi1/Phi2 on each pulse.
  logic [3:0] cpu10_acc;
  logic       cpu10_phase;
  wire        cpu10_pulse = (cpu10_acc >= 4'd7);
  always_ff @(posedge clk) begin
    if (rst_cpu) begin cpu10_acc <= 4'd0; cpu10_phase <= 1'b0; end
    else if (!pause && cpu10_pulse) begin
      cpu10_acc <= cpu10_acc - 4'd7;
      cpu10_phase <= ~cpu10_phase;
    end else if (!pause) begin
      cpu10_acc <= cpu10_acc + 4'd5;
    end
  end
  wire enPhi1_10 = cpu10_pulse && !cpu10_phase;
  wire enPhi2_10 = cpu10_pulse &&  cpu10_phase;
  assign enPhi1 = mode_cpu_10 ? enPhi1_10 : enPhi1_12;
  assign enPhi2 = mode_cpu_10 ? enPhi2_10 : enPhi2_12;
  // 48 MHz * 341 / 3054. Each compatibility line has the same phase
  // and length, including vertical blank. Native timing remains /9.
  // Rephase only the inactive native pixel divider at the completed
  // compatibility frame boundary.  Keep debug tick independent.
  logic [3:0] native_pix_phase;
  wire terminal_pixel = hcount == 9'd340 && vcount == 9'd261;
  always_ff @(posedge clk) begin
    if (rst_raster) native_pix_phase <= 4'd0;
    else if (force_60hz)
      native_pix_phase <= (pix60_ce && terminal_pixel) ? 4'd1 : 4'd0;
    else native_pix_phase <= (native_pix_phase == 4'd8) ? 4'd0 : native_pix_phase+4'd1;
  end
  logic [11:0] pix60_acc;
  logic pix60_ce;
  always_ff @(posedge clk) begin
    if (rst_raster) begin
      pix60_acc <= 12'd0;
      pix60_ce <= 1'b0;
    end else if (!force_60hz) begin
      // Seed the inactive fractional generator at the completed native
      // frame so a compatibility transition begins with a legal 9-clock gap.
      pix60_acc <= (terminal_pixel && native_pix_phase==4'd0) ? 12'd341 : 12'd0;
      pix60_ce <= 1'b0;
    end else begin
      pix60_ce <= (pix60_acc >= 12'd2713);
      pix60_acc <= (pix60_acc >= 12'd2713) ? pix60_acc - 12'd2713 :
                                             pix60_acc + 12'd341;
    end
  end
  assign ce_pix = force_60hz ? pix60_ce : (native_pix_phase == 4'd0);

  // OKI master clock variants from MAME expro02.cpp. Base hardware is
  // 2.000 MHz pin7 LOW; Super Model uses 1.584 MHz pin7 HIGH; Gals Hustler
  // and Zip & Zap use 1.056 MHz pin7 HIGH. The fractional enables are exact
  // ratios of 48 MHz: 33/1000 and 22/1000 respectively.
  logic [4:0] oki_ctr;
  logic [10:0] oki_frac;
  logic ce_oki;
  wire ce_oki_2m = (oki_ctr == 5'd23);
  wire [10:0] oki_frac_inc = mode_oki_1584 ? 11'd33 : 11'd22;
  wire [11:0] oki_frac_sum = {1'b0,oki_frac} + {1'b0,oki_frac_inc};
  wire ce_oki_frac = (oki_frac_sum >= 12'd1000);
  always_ff @(posedge clk) begin
    if (rst_audio) begin oki_ctr <= 5'd0; oki_frac <= 11'd0; end
    // Freeze the master phase as well as the stream divider on pause.
    else if (!pause) begin
      if (ce_oki_2m) oki_ctr <= 5'd0; else oki_ctr <= oki_ctr + 1'b1;
      if (mode_oki_pin7_high)
        oki_frac <= ce_oki_frac ? (oki_frac_sum - 12'd1000) : oki_frac_sum[10:0];
      else
        oki_frac <= 11'd0;
    end
  end
  assign ce_oki = mode_oki_pin7_high ? ce_oki_frac : ce_oki_2m;

  // ---------------- CPU ----------------
  logic [23:1] eab;
  logic [15:0] oEdb, iEdb;
  logic ASn, eRWn, UDSn, LDSn, DTACKn;
  logic FC0, FC1, FC2;
  logic ipl0n, ipl1n, ipl2n;
  logic [22:0] cpu_mr_addr; logic cpu_mr_req, cpu_mr_wr, cpu_mr_ack;

  // EXPRO-02 watchdog. Gals Panic deliberately writes a RAM cookie then
  // spins forever on first boot; the PCB watchdog resets the 68000 and the
  // preserved work RAM cookie lets the second boot continue. MAME models
  // this with a ~3 s watchdog and kicks it on CALC1 register 0 reads.
`ifdef VERILATOR
  // Accelerated versus the PCB, but long enough for Gals Panic's legitimate
  // second-boot 32K-word WRAM clear before its first CALC1 watchdog service.
  localparam logic [27:0] EXPRO_WDOG_LIMIT = 28'd8000000;
`else
  localparam logic [27:0] EXPRO_WDOG_LIMIT = 28'd144000000;
`endif
  logic [27:0] expro_wdog_count;
  logic [7:0]  expro_wdog_reset_hold;
  wire expro_wdog_kick = (board_mode == MODE_EXPRO02) && !ASn && eRWn &&
                         (eab == 23'h700000); // byte address E00000, CALC1 reg 0
  wire expro_wdog_reset = |expro_wdog_reset_hold;
  wire cpu_domain_reset = rst_cpu | expro_wdog_reset;

  always_ff @(posedge clk) begin
    if (rst_cpu || rst_cpu_hold || (board_mode != MODE_EXPRO02)) begin
      expro_wdog_count      <= 28'd0;
      expro_wdog_reset_hold <= 8'd0;
    end else if (expro_wdog_reset_hold != 0) begin
      expro_wdog_count      <= 28'd0;
      expro_wdog_reset_hold <= expro_wdog_reset_hold - 1'b1;
    end else if (expro_wdog_kick) begin
      expro_wdog_count <= 28'd0;
    end else if (pause) begin
      // MiSTer pause stops the 68000 clock-enables; freeze the board watchdog
      // as well so a long user pause cannot cause a synthetic warm reset.
    end else if (expro_wdog_count == EXPRO_WDOG_LIMIT-1'b1) begin
      expro_wdog_count      <= 28'd0;
      expro_wdog_reset_hold <= 8'd96;
    end else begin
      expro_wdog_count <= expro_wdog_count + 1'b1;
    end
  end
  assign debug_cpu_req = cpu_mr_req;
  assign debug_cpu_addr = cpu_mr_addr;
  assign debug_cpu_ack = cpu_mr_ack;
  logic [1:0]  cpu_mr_be; logic [15:0] cpu_mr_dout, cpu_mr_q;
  // fx68k's documented reset contract requires pwrUp to be asserted only
  // while extReset is asserted.  Holding both throughout a cold/download or
  // warm reset is the supported simple-system usage; never pulse pwrUp after
  // reset release (the old long-reset rearm violated the core contract).
  wire cpu_extreset = cpu_domain_reset | rst_cpu_hold;
  wire cpu_pwrup = cpu_extreset;
  assign debug_cpu_extreset = cpu_extreset;
  assign debug_cpu_pwrup = cpu_pwrup;
`ifdef VERILATOR
  assign debug_cpu_tstate = cpu.tState;
`else
  assign debug_cpu_tstate = 3'd0;
`endif

  fx68k cpu (
      .clk(clk),
      .HALTn(1'b1),
      .extReset(cpu_extreset),
      .pwrUp(cpu_pwrup),
      .enPhi1(enPhi1 & ~pause), .enPhi2(enPhi2 & ~pause),
      .eRWn(eRWn), .ASn(ASn), .LDSn(LDSn), .UDSn(UDSn),
      .E(), .VMAn(),
      .FC0(FC0), .FC1(FC1), .FC2(FC2),
      .BGn(),
      .oRESETn(), .oHALTEDn(),
      .DTACKn(DTACKn), .VPAn(vpa_n), .BERRn(1'b1),
      .BRn(1'b1), .BGACKn(1'b1),
      .IPL0n(ipl0n), .IPL1n(ipl1n), .IPL2n(ipl2n),
      .iEdb(iEdb), .oEdb(oEdb),
      .eab(eab)
  );

  // ---------------- interrupts ----------------
  // scanline 0 -> IPL5, 112 -> IPL4, 224 -> IPL3.
  // MAME uses HOLD_LINE: the level stays asserted until the CPU's IACK cycle
  // COMPLETES (ASn rises) — clearing pending on the first IACK tick produces
  // spurious level-0 acknowledges, which the real board never does.
  logic irq3_pend, irq4_pend, irq5_pend;
  // IACK level rides eab[3:1] (= byte-address A2-A4 in fx68k's IACK cycle;
  // measured in sim: level 5 → eab[3:1]=101). A1-A3 per the 68000 datasheet
  // does NOT hold for fx68k — decoding A1-A3 leaves irq*_pend stuck high and
  // the CPU re-services level 5 at every unmask point (~134x/frame).
  wire [2:0] iack_lvl = {eab[3], eab[2], eab[1]};
  logic iack_d;
  logic [2:0] iack_lvl_r;

  always_ff @(posedge clk) begin
    if (cpu_domain_reset) begin
      irq3_pend <= 0; irq4_pend <= 0; irq5_pend <= 0;
      iack_d <= 0; iack_lvl_r <= 0;
    end else begin
      if (iack && !iack_d) iack_lvl_r <= iack_lvl;
      iack_d <= iack;
      if (iack_d && !iack) begin
        // IACK cycle finished
        case (iack_lvl_r)
          3'd3: irq3_pend <= 0;
          3'd4: irq4_pend <= 0;
          3'd5: irq5_pend <= 0;
          default: ;
        endcase
      end

      // A new raster interrupt wins over completion of an older IACK on the
      // same clock.  With nonblocking assignments, placing these assertions
      // after the clear logic prevents a coincident IRQ from being lost.
      if (!pause) begin
        if (vdc_irq5) irq5_pend <= 1;
        if (vdc_irq4) irq4_pend <= 1;
        if (vdc_irq3) irq3_pend <= 1;
      end
    end
  end

  logic [2:0] ipl;
  always_comb begin
    ipl = 3'd0;
    if (irq3_pend) ipl = 3'd3;
    if (irq4_pend) ipl = 3'd4;
    if (irq5_pend) ipl = 3'd5;
  end
  assign ipl0n = ~ipl[0];
  assign ipl1n = ~ipl[1];
  assign ipl2n = ~ipl[2];

  // ---------------- video timing ----------------
  logic vdc_irq3, vdc_irq4, vdc_irq5;
  vdc vdc (
      .clk(clk), .reset(rst_raster), .ce_pix(ce_pix),
      .hcount(hcount), .vcount(vcount),
      .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync),
      .ce_pix_out(),
      .irq5(vdc_irq5), .irq4(vdc_irq4), .irq3(vdc_irq3)
  );
  assign video_on = ~hblank & ~vblank;

  // Source transforms reverse the board-visible picture while physical raster
  // coordinates remain monotonic for MiSTer sync/crop/output.  The Comad
  // control latch's proven bit 6 is a native 180-degree cabinet flip.
  // Independent 180-degree transforms compose by parity; OSD Flip can undo a PCB flip.
  wire source_flip_request = video_rotate180 ^ video_flip ^ board_flip;
  logic source_flip180, source_flip_next;
  // Freeze render parity throughout the visible frame. Snapshot the next
  // frame at the VIEW2 first-row prefetch event; share that parity with
  // sprite startup and all vblank retries, even if inputs change afterward.
  always_ff @(posedge clk) begin
    if (rst_raster) begin
      source_flip180 <= source_flip_request;
      source_flip_next <= source_flip_request;
    end else if (ce_pix && hcount == 9'd0) begin
      if (vcount == 9'd223) source_flip_next <= source_flip_request;
      else if (vcount == 9'd224) source_flip180 <= source_flip_next;
    end
  end
  wire [8:0] render_x = source_flip180 ? (9'd255 - hcount) : hcount;
  wire [8:0] render_y = source_flip180 ? (9'd223 - vcount) : vcount;

  // ---------------- line preparation scheduling ----------------
  // Prepare line L ahead of its raster deadline; prepare line 0 at vblank entry.
  // Starting line 0 at scanline 261 leaves only one line time for the
  // sprite engine's frame-start work and causes stale sprite pixels at the
  // top of the next frame.  The real raster provides the full vblank window.
  logic        prep_go;
  assign bitmap_prefetch_valid=prep_go;
  assign bitmap_prefetch_y=prep_line[7:0];
  logic [8:0]  prep_line;
  logic        prep_go_sp;
  always_ff @(posedge clk) begin
    if (rst_raster) begin
      prep_go <= 0; prep_go_sp <= 0; prep_line <= 0;
    end else begin
      prep_go <= 0;
      prep_go_sp <= 0;
      if (ce_pix && hcount == 9'd0) begin
        if (vcount < 9'd224) begin
          // Keep the previously verified one-line-ahead schedule.  Preparing
          // two lines ahead races the line-buffer ownership and increases
          // missed framebuffer deadlines on the single-word SDRAM path.
          prep_line <= (vcount == 9'd223)
                     ? (source_flip_request ? 9'd223 : 9'd0)
                     : (source_flip180 ? (9'd222 - vcount) : (vcount + 9'd1));
          prep_go   <= 1;
        end else if (board_mode != MODE_COMAD_VIEW2) begin
          // Retain proven legacy vblank retry timing for all board profiles
          // except Fantasia/Comad-VIEW2 (mode 1). In Mode 5, suppressing
          // these retries prevents title sprites appearing in the full-ROM
          // A/B test and eventually diverges at CPU startup. Preserve
          // all historical gameplay-sensitive scheduling in modes 0,2..8.
          prep_line <= source_flip_next ? 9'd223 : 9'd0;
          prep_go   <= 1;
        end
        // Mode 1 alone uses the reduced-bandwidth single line-0 request.
        // Sprite frame parse/start remains once at vblank entry in all modes.
        if (vcount == 9'd224) prep_go_sp <= 1;
      end
    end
  end

  // ---------------- subsystems ----------------
  // VIEW2 tilemap device used by the comad machine configuration.
  logic [22:0] v2_mr_addr, v2_mr_addr_raw; logic v2_mr_req, v2_mr_req_raw, v2_mr_ack; logic [15:0] v2_mr_q;
  logic [12:0] v2_addr; logic v2_wr; logic [15:0] v2_dout; logic [1:0] v2_be;
  logic [15:0] v2_din;
  logic [4:0]  v2r_addr; logic v2r_wr; logic [15:0] v2r_dout; logic [1:0] v2r_be;
  logic [15:0] v2r_din;
  logic tb1_wr, tb0_wr; logic [7:0] tb_dout;
  logic [13:0] lb0, lb1, lb0_raw, lb1_raw;
  logic v2_busy;
  logic [63:0] v2_debug_bus_raw;

  view2 view2 (
      .clk(clk), .reset(rst_view2), .board_mode(board_mode),
      .cpu_addr(v2_addr), .cpu_wr(v2_wr_safe), .cpu_dout(v2_dout), .cpu_be(v2_be),
      .cpu_din(v2_din),
      .r_addr(v2r_addr), .r_wr(v2r_wr_safe), .r_dout(v2r_dout), .r_be(v2r_be),
      .r_din(v2r_din),
      .tb1_wr(tb1_wr_safe), .tb0_wr(tb0_wr_safe), .tb_dout(tb_dout),
      .mr_addr(v2_mr_addr_raw), .mr_req(v2_mr_req_raw), .mr_ack(v2_mr_ack), .mr_q(v2_mr_q),
      .prep_go(mode_view2 ? prep_go : 1'b0),
      .prep_epoch_start(mode_view2 && prep_go && (vcount == 9'd223)), .prep_line(prep_line), .prep_busy(v2_busy),
      .ce_pix(ce_pix), .disp_x(render_x[7:0]), .disp_y(render_y),
      .disp_start(hcount == 9'd0),
      .lb0_q(lb0_raw), .lb1_q(lb1_raw), .debug_bus(v2_debug_bus_raw)
  );
  assign v2_mr_addr = v2_mr_addr_raw;
  assign v2_mr_req  = mode_view2 && v2_mr_req_raw;
  assign lb0 = mode_view2 ? lb0_raw : 14'd0;
  assign lb1 = mode_view2 ? lb1_raw : 14'd0;
  assign debug_view2_bus = mode_view2 ? v2_debug_bus_raw : 64'd0;

  // sprites
  logic [22:0] sp_mr_addr; logic sp_mr_req, sp_mr_ack; logic [15:0] sp_mr_q;
  logic [10:0] spr_addr; logic spr_wr; logic [15:0] spr_dout; logic [1:0] spr_be;
  logic [15:0] spr_din;
  logic [4:0]  sr_addr; logic sr_wr; logic [15:0] sr_dout; logic [1:0] sr_be;
  logic [15:0] sr_din;
  logic [10:0] slb;
  logic sp_busy;
  logic sp_mem_reserve;
  logic sp_prep_go;
  logic [8:0] sp_prep_line;

  // At vblank entry, parse/latch the sprite list and render the first source line. During
  // the active frame, render every following scanline from that frozen list.
  // Do not pass the repeated vblank line-0 retries to SPR, or it would parse
  // the list more than once per frame.
  assign sp_prep_go   = prep_go_sp | (prep_go && vcount < 9'd224);
  assign sp_prep_line = prep_go_sp ? (source_flip_next ? 9'd223 : 9'd0) : prep_line;
  wire sp_prep_frame_start = prep_go_sp;

  spr spr (
      .clk(clk), .reset(rst_sprite), .bootleg_mode(mode_bootleg_spr),
      .sprite_code_mask(sprite_code_mask),
      .cpu_addr(spr_addr), .cpu_wr(spr_cpu_wr), .cpu_dout(spr_dout),
      .cpu_be(spr_be), .cpu_din(spr_din),
      .r_addr(sr_addr), .r_wr(spr_reg_wr), .r_dout(sr_dout), .r_be(sr_be),
      .r_din(sr_din),
      .mr_addr(sp_mr_addr), .mr_req(sp_mr_req), .mr_ack(sp_mr_ack), .mr_q(sp_mr_q),
      .prep_go(sp_prep_go), .prep_line(sp_prep_line), .prep_frame_start(sp_prep_frame_start), .prep_busy(sp_busy), .mem_reserve(sp_mem_reserve),
      .row_addr(spr_b_addr), .row_req(spr_b_req), .row_busy(spr_b_busy),
      .row_valid(spr_b_valid), .row_q(spr_b_q), .row_done(spr_b_done),
      .ce_pix(ce_pix), .disp_x(render_x[7:0]), .disp_y(render_y),
      .disp_start(hcount == 9'd0),
      .hist_mem_rd(hist_mem_rd),.hist_mem_wr(hist_mem_wr),
      .hist_mem_addr(hist_mem_addr),.hist_mem_count(hist_mem_count),.hist_mem_wdata(hist_mem_wdata),
      .hist_mem_busy(hist_mem_busy),.hist_mem_rvalid(hist_mem_rvalid),.hist_mem_rdata(hist_mem_rdata),
      .slb_q(slb), .debug_bus(debug_sprite_bus)
  );

  // palette + framebuffers + compositor
  logic [22:0] fb_mr_addr; logic fb_mr_req, fb_mr_ack; logic [15:0] fb_mr_q;
  logic [10:0] pal_addr; logic pal_wr; logic [15:0] pal_dout; logic [1:0] pal_be;
  logic [15:0] pal_din;
  logic fb_busy;

  fb_layers fbl (
      .clk(clk), .reset(rst_fb),
      .pal_addr(pal_addr), .pal_wr(pal_wr_safe), .pal_dout(pal_dout),
      .pal_be(pal_be), .pal_din(pal_din),
      .mr_addr(fb_mr_addr), .mr_req(fb_mr_req), .mr_ack(fb_mr_ack), .mr_q(fb_mr_q),
      .br_addr(fb_b_addr), .br_req(fb_b_req), .br_busy(fb_b_busy),
      .br_valid(fb_b_valid), .br_q(fb_b_q), .br_done(fb_b_done),
      .prep_go(prep_go), .prep_line(prep_line), .prep_busy(fb_busy),
      .ce_pix(ce_pix), .hcount(hcount), .vcount(vcount),
      .source_x(render_x), .source_y(render_y), .video_on(video_on),
      .disp_start(hcount == 9'd0),
      .lb0(lb0), .lb1(lb1), .slb(slb), .debug_view(video_diag_view),
      .out_ce(out_ce), .out_x(out_x), .out_y(out_y), .out_on(out_on),
      .out_pen(pen_out), .out_rgb(rgb_out),
      .debug_line_miss(debug_fb_line_miss), .debug_bus(debug_fb_bus)
  );

  // Two 64-KiB local work-RAM banks cover the later Comad C00000/C80000 pair.
  // Zip & Zap's upper auxiliary work RAM uses the external backend instead. The bus selects the bank
  // per board mode; the MRA-selected high-score profile can safely access either physical bank.
  logic [14:0] wram_addr; logic wram_bank; logic wram_wr; logic [15:0] wram_dout, wram_din;
  logic [1:0]  wram_be;
  logic        wram_busy;
  logic [7:0]  wram0_hi [0:32767], wram0_lo [0:32767];
  logic [7:0]  wram1_hi [0:32767], wram1_lo [0:32767];
  logic [15:0] wram0_q, wram1_q;
  logic hs_ram_req, hs_ram_grant, hs_ram_wr, hs_ram_bank;
  logic [14:0] hs_ram_addr;
  logic [15:0] hs_ram_wdata, hs_ram_rdata;
  logic [1:0] hs_ram_be;
  wire hs_mode = (hs_profile != 4'd0);
  wire hs_ram_own = hs_mode && hs_ram_req && !wram_busy && !wram_wr && !rst_storage && !guest_retained_cancel && !guest_hard_reset;
  wire hs_ram0_own = hs_ram_own && !hs_ram_bank;
  wire hs_ram1_own = hs_ram_own &&  hs_ram_bank;
  wire [14:0] ram0_addr = hs_ram0_own ? hs_ram_addr : wram_addr;
  wire [14:0] ram1_addr = hs_ram1_own ? hs_ram_addr : wram_addr;
  wire ram0_wr = hs_ram0_own ? hs_ram_wr : (wram_wr_safe && !wram_bank);
  wire ram1_wr = hs_ram1_own ? hs_ram_wr : (wram_wr_safe &&  wram_bank);
  wire [15:0] ram0_wdata = hs_ram0_own ? hs_ram_wdata : wram_dout;
  wire [15:0] ram1_wdata = hs_ram1_own ? hs_ram_wdata : wram_dout;
  wire [1:0] ram0_be = hs_ram0_own ? hs_ram_be : wram_be;
  wire [1:0] ram1_be = hs_ram1_own ? hs_ram_be : wram_be;
  assign hs_ram_grant = hs_ram_own;
  assign hs_ram_rdata = hs_ram_bank ? wram1_q : wram0_q;
  assign wram_din = wram_bank ? wram1_q : wram0_q;
  always_ff @(posedge clk) begin
    if (ram0_wr && ram0_be[1]) wram0_hi[ram0_addr] <= ram0_wdata[15:8];
    if (ram0_wr && ram0_be[0]) wram0_lo[ram0_addr] <= ram0_wdata[7:0];
    wram0_q <= {wram0_hi[ram0_addr], wram0_lo[ram0_addr]};
    if (ram1_wr && ram1_be[1]) wram1_hi[ram1_addr] <= ram1_wdata[15:8];
    if (ram1_wr && ram1_be[0]) wram1_lo[ram1_addr] <= ram1_wdata[7:0];
    wram1_q <= {wram1_hi[ram1_addr], wram1_lo[ram1_addr]};
  end

  fantasia_hiscore hiscore (
    .clk(clk), .reset(rst_storage | !hs_mode), .profile(hs_profile),
    .save_req(hs_save_req && hs_mode), .clear_req(hs_clear_req && hs_mode),
    .ioctl_download(ioctl_download), .ioctl_upload(ioctl_upload), .ioctl_wr(ioctl_wr),
    .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_index(ioctl_index),
    .ioctl_din(hs_ioctl_din), .ioctl_upload_req(hs_upload_req),
    .ram_req(hs_ram_req), .ram_grant(hs_ram_grant), .ram_addr(hs_ram_addr),
    .ram_bank(hs_ram_bank), .ram_wr(hs_ram_wr), .ram_wdata(hs_ram_wdata), .ram_be(hs_ram_be), .ram_rdata(hs_ram_rdata),
    .busy_load(), .busy_save(hs_busy_save), .save_done(hs_save_done),
    .save_refused(hs_save_refused), .clear_done(hs_clear_done),
    .restored(hs_restored), .no_file(hs_no_file)
  );

  // OKI M6295
  logic [22:0] oki_mr_addr; logic oki_mr_req, oki_mr_ack; logic [15:0] oki_mr_q;
  logic oki_wr, oki_bank_wr; logic [7:0] oki_dout, oki_status; logic [3:0] oki_bank;

  oki_m6295 oki (
      .clk(clk), .reset(rst_audio),
      .ce_oki(ce_oki & ~pause),
      .pin7_high(mode_oki_pin7_high),
      .cpu_wr(oki_wr), .cpu_din(oki_dout), .cpu_dout(oki_status),
      .bank(oki_bank),
      .mr_addr(oki_mr_addr), .mr_req(oki_mr_req), .mr_ack(oki_mr_ack),
      .mr_q(oki_mr_q),
      .pcm_out(pcm_out), .ce_sample(ce_sample)
  );

  // ---------------- bus ----------------
  // IACK cycle indication (FC=111 while ASn asserted); bus68k drives VPAn.
  logic vpa_n;
  logic cpu_wq_ready;
  assign iack = ~vpa_n;

  bus68k bus (
      .clk(clk), .reset(cpu_domain_reset), .board_mode(board_mode),
      .eab(eab), .oEdb(oEdb), .iEdb(iEdb),
      .ASn(ASn), .eRWn(eRWn), .UDSn(UDSn), .LDSn(LDSn),
      .DTACKn(DTACKn), .FC0(FC0), .FC1(FC1), .FC2(FC2),
      .VPAn(vpa_n),
      .mr_addr(cpu_mr_addr), .mr_req(cpu_mr_req), .mr_wr(cpu_mr_wr),
      .mr_be(cpu_mr_be), .mr_dout(cpu_mr_dout),
      .mr_ack(cpu_mr_ack), .mr_q(cpu_mr_q), .mr_wr_ready(cpu_wq_ready),
      .v2_addr(v2_addr), .v2_wr(v2_wr), .v2_dout(v2_dout), .v2_be(v2_be),
      .v2_din(v2_din),
      .v2r_addr(v2r_addr), .v2r_wr(v2r_wr), .v2r_dout(v2r_dout),
      .v2r_be(v2r_be), .v2r_din(v2r_din),
      .pal_addr(pal_addr), .pal_wr(pal_wr), .pal_dout(pal_dout),
      .pal_be(pal_be), .pal_din(pal_din),
      .spr_addr(spr_addr), .spr_wr(spr_wr), .spr_dout(spr_dout),
      .spr_be(spr_be), .spr_din(spr_din),
      .sr_addr(sr_addr), .sr_wr(sr_wr), .sr_dout(sr_dout),
      .sr_be(sr_be), .sr_din(sr_din),
      .wram_addr(wram_addr), .wram_bank(wram_bank), .wram_wr(wram_wr), .wram_dout(wram_dout),
      .wram_be(wram_be), .wram_busy(wram_busy), .wram_din(wram_din),
      .tb1_wr(tb1_wr), .tb0_wr(tb0_wr), .tb_dout(tb_dout),
      .dsw1(dsw1), .dsw2(dsw2), .system_in(system_in),
      .vpos(vcount),
      .oki_wr(oki_wr), .oki_dout(oki_dout), .oki_status(oki_status),
      .oki_bank_wr(oki_bank_wr), .oki_bank(oki_bank), .board_flip(board_flip)
  );

  // ---------------- backend arbiter ----------------
  // Sprite and VIEW2 line fetches feed a live raster deadline; the CPU and
  // OKI accesses can legally wait for SDRAM completion.  Give a pending
  // real-time graphics request the bus first, then arbitrate CPU/framebuffer
  // traffic fairly as before.
  typedef enum logic [2:0] { AR_CPU, AR_OKI, AR_FB, AR_V2, AR_SP, AR_NONE, AR_SEQ } ar_t;
  ar_t grant;
  ar_t grant_r;
  logic grant_busy;
  logic arb_turn_fb;
  // CPU framebuffer writes are posted by bus68k after its early DTACK.
  // Queue them at the shared arbiter; the old direct pulse could be lost
  // whenever VIEW2/framebuffer traffic occupied the SDRAM port.
  // A bitmap clear/fill can generate a long run of posted writes while the
  // raster fetchers own SDRAM.  Thirty-two entries was lossy: bus68k had
  // already received DTACK, but writes arriving while the queue was full
  // were silently discarded.  The PCB has no such finite software-visible
  // FIFO, so retain enough entries to cover a complete graphics burst.
  // FG/BG bitmap writes and Zip & Zap auxiliary WRAM occupy 0x580000..0x5A7FFF.
  // Upper five address bits are constant; offset bits 17:0 encode all three.
  // Synchronous read-ahead presents the
  // prospective head on the very edge that changes count/read pointer.
  (* ramstyle = "M10K" *) logic [35:0] cpu_wq_mem [0:255];
  logic [35:0] cpu_wq_q, cpu_wq_bypass_data;
  logic cpu_wq_bypass;
  wire [35:0] cpu_wq_head = cpu_wq_bypass ? cpu_wq_bypass_data : cpu_wq_q;
  logic [7:0]  cpu_wq_wp, cpu_wq_rp;
  logic [8:0]  cpu_wq_count;
  logic [31:0] dbg_wq_pushes, dbg_wq_pops;
  wire cpu_wq_push = cpu_mr_req && cpu_mr_wr;
  // Mode 5 repeatedly reads a short interrupt loop while raster fetches
  // compete for SDRAM. Cache immutable ROM only. Full tags disambiguate
  // all banks. Download ownership and CPU reset invalidate every line.
  wire mode5_cache = (board_mode == MODE_FANTSIA2) || (board_mode == MODE_COMAD_NOVIEW2) || (board_mode == MODE_COMAD_VIEW2);
  logic cpu_grant_write_r;
  logic [22:0] cpu_grant_read_addr_r;
  always_ff @(posedge clk) begin
    if (rst_arb) begin
      cpu_grant_write_r <= 0;
      cpu_grant_read_addr_r <= 0;
    end else if (!grant_busy && grant == AR_CPU) begin
      cpu_grant_write_r <= cpu_wq_count != 0;
      cpu_grant_read_addr_r <= cpu_mr_addr;
    end
  end
  wire cpu_grant_write = grant_busy ? cpu_grant_write_r : (cpu_wq_count != 0);
  logic [127:0] cpu_rom_valid;
  logic [15:0] cpu_rom_cache_data [0:127];
  logic [15:0] cpu_rom_cache_tag [0:127];
  wire [6:0] cpu_rom_index = cpu_mr_addr[6:0];
  wire cpu_rom_rd = cpu_mr_req && !cpu_mr_wr && (cpu_mr_addr < MR_SPR);
  wire cpu_rom_hit_raw = cpu_rom_valid[cpu_rom_index] &&
                          cpu_rom_cache_tag[cpu_rom_index] == cpu_mr_addr[22:7];
  // Sequential ROM data stream. Never speculate into writable memory.
  // A private eight-entry buffer avoids evicting the instruction loop.
  logic [15:0] seq_valid;
  logic [18:0] seq_tag [0:15];
  logic [15:0] seq_data [0:15];
  logic [22:0] seq_last, seq_next, seq_held;
  logic seq_seen, seq_active, seq_pending;
  wire [3:0] seq_index = cpu_mr_addr[3:0];
  wire seq_hit = seq_valid[seq_index] && seq_tag[seq_index] == cpu_mr_addr[22:4];
  wire seq_start = mode5_cache && !pause && !cpu_domain_reset && !rst_cpu_hold && seq_active &&
                   seq_next < MR_SPR && seq_next > seq_last && seq_next-seq_last <= 23'd8;
  wire seq_take = !grant_busy && grant == AR_SEQ;
  wire seq_return = grant_busy && grant_r == AR_SEQ && mr_ack;
  wire seq_observe = cpu_rom_rd && cpu_mr_ack && FC0 && !FC1;
  // Keep the physical request address until the bus grant retires.
  always_ff @(posedge clk) begin
    if (rst_arb) seq_held <= 0;
    else if (seq_take) seq_held <= seq_next;
  end
  always_ff @(posedge clk) begin
    if (cpu_domain_reset || rst_cpu_hold || !mode5_cache) begin
      seq_valid <= 0;
      seq_seen <= 0;
      seq_active <= 0;
      seq_last <= 0;
      seq_next <= 0;
      seq_pending <= 0;
    end else begin
      if (seq_take) begin
        seq_pending <= 1;
        seq_next <= seq_next + 23'd1;
      end
      if (seq_return) seq_pending <= 0;
      if (seq_return && seq_pending) begin
        seq_tag[seq_held[3:0]] <= seq_held[22:4];
        seq_data[seq_held[3:0]] <= mr_q;
        seq_valid[seq_held[3:0]] <= 1'b1;
      end
      // A direct hit can remain asserted for more than one clock.
      if (seq_observe && (!seq_seen || cpu_mr_addr != seq_last)) begin
        seq_seen <= 1;
        seq_last <= cpu_mr_addr;
        seq_active <= seq_seen && cpu_mr_addr == seq_last + 23'd1;
        if (!seq_active || cpu_mr_addr != seq_last + 23'd1 || seq_next <= cpu_mr_addr)
          seq_next <= cpu_mr_addr + 23'd1;
      end
    end
  end


  wire cpu_rom_direct_hit = mode5_cache && cpu_rom_rd && (cpu_rom_hit_raw || seq_hit) &&
                           !(grant_busy && grant_r == AR_CPU && !cpu_grant_write_r);
  always_ff @(posedge clk) begin
    if (cpu_domain_reset || rst_cpu_hold || !mode5_cache) cpu_rom_valid <= '0;
    else if (grant_busy && grant_r == AR_CPU && !cpu_grant_write_r &&
             mr_ack && (cpu_grant_read_addr_r < MR_SPR)) begin
      cpu_rom_cache_data[cpu_grant_read_addr_r[6:0]] <= mr_q;
      cpu_rom_cache_tag[cpu_grant_read_addr_r[6:0]] <= cpu_grant_read_addr_r[22:7];
      cpu_rom_valid[cpu_grant_read_addr_r[6:0]] <= 1'b1;
    end
  end

  wire cpu_wq_pop  = grant_busy && (grant_r == AR_CPU) && mr_ack && cpu_grant_write;
  assign cpu_wq_ready = (cpu_wq_count < 9'd256);
  // Use all 256 slots.  A full FIFO may still accept a write on the same edge
  // that the acknowledged head is popped; SDRAM has already consumed the old
  // head fields before the vacated array slot is rewritten.
  wire cpu_wq_push_ok = cpu_wq_push && ((cpu_wq_count < 9'd256) || cpu_wq_pop);
  wire [7:0] cpu_wq_rd_addr = cpu_wq_rp + {7'd0,cpu_wq_pop};
  wire [35:0] cpu_wq_new = {cpu_mr_addr[17:0],cpu_mr_dout,cpu_mr_be};
  always_ff @(posedge clk) begin
    if (!rst_wq && cpu_wq_push_ok)
      cpu_wq_mem[cpu_wq_wp] <= cpu_wq_new;
    cpu_wq_q <= cpu_wq_mem[cpu_wq_rd_addr];
    cpu_wq_bypass <= !rst_wq && cpu_wq_push_ok && cpu_wq_wp == cpu_wq_rd_addr;
    cpu_wq_bypass_data <= cpu_wq_new;
  end

  always_ff @(posedge clk) begin
    if (rst_wq) begin
      cpu_wq_wp <= 0; cpu_wq_rp <= 0; cpu_wq_count <= 0;
      dbg_wq_pushes <= 0; dbg_wq_pops <= 0;
    end else begin
      if (cpu_wq_push_ok) begin
        dbg_wq_pushes <= dbg_wq_pushes + 1'b1;
        cpu_wq_wp <= cpu_wq_wp + 1'b1;
      end
      if (cpu_wq_pop) begin cpu_wq_rp <= cpu_wq_rp + 1'b1; dbg_wq_pops <= dbg_wq_pops + 1'b1; end
      case ({cpu_wq_push_ok, cpu_wq_pop})
        2'b10: cpu_wq_count <= cpu_wq_count + 9'd1;
        2'b01: cpu_wq_count <= cpu_wq_count - 9'd1;
        default: ;
      endcase
    end
  end
  always_ff @(posedge clk) begin
    if (rst_arb) arb_turn_fb <= 1'b0;
    else if (grant_busy && mr_ack) begin
      // Alternate only after a transaction completes.  VIEW2 and the
      // framebuffer both issue sustained reads; fixed VIEW2 priority can
      // starve framebuffer lines and expose partially prepared pixels.
      if ((grant_r == AR_V2) && fb_mr_req)
        arb_turn_fb <= 1'b1;
      else if ((grant_r == AR_FB) && v2_mr_req)
        arb_turn_fb <= 1'b0;
      else if ((grant_r == AR_CPU) && fb_mr_req)
        arb_turn_fb <= 1'b1;
      else if ((grant_r == AR_FB) && cpu_mr_req)
        arb_turn_fb <= 1'b0;
    end
  end
  always_comb begin
    if (grant_busy) grant = grant_r;
    // Raster fetches retain the previously verified priority ordering.
    // Transaction identity is exported explicitly through mr_new; do not infer
    // it later from changing address/data values on a held request.
    else if (sp_mr_req) grant = AR_SP;
    // A VU-002 row fetch is the only Port-A client with a hard per-line
    // deadline. Near its next fetch, leave the port idle rather than start a
    // CPU/VIEW2/OKI access that would still be in flight at that deadline.
    else if (sp_mem_reserve) grant = AR_NONE;
    else if (v2_mr_req && fb_mr_req)
      grant = arb_turn_fb ? AR_FB : AR_V2;
    else if (v2_mr_req) grant = AR_V2;
    else if (fb_mr_req) grant = AR_FB;
    else if (cpu_wq_count != 0) grant = AR_CPU;
    else if (cpu_mr_req && !cpu_mr_wr && !cpu_rom_direct_hit) grant = AR_CPU;
    else if (oki_mr_req) grant = AR_OKI;
    else if (seq_start) grant = AR_SEQ;
    else grant = AR_NONE;
  end

  always_ff @(posedge clk) begin
    if (rst_arb) begin
      grant_r <= AR_NONE;
      grant_busy <= 1'b0;
    end else if (grant_busy) begin
      if (mr_ack) begin
        grant_busy <= 1'b0;
      end
    end else if (grant != AR_NONE) begin
      grant_r <= grant;
      grant_busy <= 1'b1;
    end
  end

  // The arbiter is the authoritative transaction boundary. This pulse is high
  // for the first cycle of every new grant, including same-client back-to-back
  // accesses where mr_req never has to fall between completed transactions.
  assign mr_new = !rst_arb && !grant_busy && (grant != AR_NONE);

  // Once a requester is granted, hold that owner and its bus request fields
  // stable until the SDRAM adapter acknowledges the transaction.  Selecting
  // the live request-derived grant here would drop a one-cycle request before
  // SDRAM responds, leaving the CPU permanently stalled on real hardware.
  wire [2:0] active_grant = grant_busy ? grant_r : grant;

  always_comb begin
    unique case (active_grant)
      AR_CPU: begin
                    if (cpu_grant_write) begin
                      mr_addr = {5'h16,cpu_wq_head[35:18]}; mr_req = 1'b1; mr_wr = 1'b1;
                      mr_be = cpu_wq_head[1:0]; mr_dout = cpu_wq_head[17:2];
                    end else begin
                      mr_addr = grant_busy ? cpu_grant_read_addr_r : cpu_mr_addr;
                      mr_req = grant_busy || cpu_mr_req; mr_wr = 1'b0;
                      mr_be = cpu_mr_be; mr_dout = cpu_mr_dout;
                    end
                  end
      AR_SEQ: begin mr_addr = grant_busy ? seq_held : seq_next;
                    mr_req = 1'b1; mr_wr = 1'b0; mr_be = 2'b11; mr_dout = 16'h0000; end
      AR_OKI: begin mr_addr = oki_mr_addr; mr_req = oki_mr_req; mr_wr = 1'b0;
                    mr_be = 2'b11; mr_dout = 16'h0000; end
      AR_FB:  begin mr_addr = fb_mr_addr; mr_req = fb_mr_req; mr_wr = 1'b0;
                    mr_be = 2'b11; mr_dout = 16'h0000; end
      AR_V2:  begin mr_addr = v2_mr_addr; mr_req = v2_mr_req; mr_wr = 1'b0;
                    mr_be = 2'b11; mr_dout = 16'h0000; end
      AR_SP:  begin mr_addr = sp_mr_addr; mr_req = sp_mr_req; mr_wr = 1'b0;
                    mr_be = 2'b11; mr_dout = 16'h0000; end
      default: begin mr_addr = 23'h000000; mr_req = 1'b0; mr_wr = 1'b0;
                     mr_be = 2'b11; mr_dout = 16'h0000; end
    endcase
  end

  assign cpu_mr_ack = cpu_rom_direct_hit || ((active_grant == AR_CPU) && mr_ack && !cpu_grant_write);
  // B4 hardware observability: distinguish arbitration failure from a lost
  // SDRAM ACK or a bus68k/DTACK return-path failure.
  assign debug_cpu_grant   = cpu_rom_direct_hit || ((active_grant == AR_CPU) && cpu_mr_req && !cpu_grant_write);
  assign debug_cpu_raw_ack = (active_grant == AR_CPU) && mr_ack;
  assign debug_cpu_dtack   = ~DTACKn;
  assign oki_mr_ack = (active_grant == AR_OKI) && mr_ack;
  assign fb_mr_ack  = (active_grant == AR_FB)  && mr_ack;
  assign v2_mr_ack  = (active_grant == AR_V2)  && mr_ack;
  assign sp_mr_ack  = (active_grant == AR_SP)  && mr_ack;

  // BAZSET beta diagnostics: lightweight real activity taps built into the core.
  // These are observed/latching inputs for the full-screen diagnostic page.
  assign debug_tile_activity      = v2_mr_req | v2_mr_ack;
  assign debug_sprite_activity    = sp_mr_req | sp_mr_ack | spr_b_req | spr_b_busy | spr_b_valid | spr_b_done;
  assign debug_video_mem_activity = v2_mr_req | sp_mr_req | fb_mr_req | fb_b_req | fb_b_valid | spr_b_req | spr_b_valid;
  assign debug_oki_activity       = oki_wr | oki_mr_req | oki_mr_ack | ce_sample;
  assign cpu_mr_q   = cpu_rom_direct_hit ? (seq_hit ? seq_data[seq_index] : cpu_rom_cache_data[cpu_rom_index]) : mr_q;
  assign oki_mr_q   = mr_q;
  assign fb_mr_q    = mr_q;
  assign v2_mr_q    = mr_q;
  assign sp_mr_q    = mr_q;


  expro02_guest_reset_groups local_reset_groups (
    .clk(clk),.intent(reset),.cpu_hold_intent(cpu_hold_reset),.write_cancel(guest_write_cancel),
    .retained_cancel(guest_retained_cancel),.hard_reset(guest_hard_reset),
    .sprite_wr({spr_wr,sr_wr}),.retained_wr({wram_wr,pal_wr,v2_wr,v2r_wr,tb1_wr,tb0_wr}),
    .rst_cpu(rst_cpu),.rst_cpu_hold(rst_cpu_hold),.rst_raster(rst_raster),
    .rst_view2(rst_view2),.rst_sprite(rst_sprite),.rst_fb(rst_fb),
    .rst_audio(rst_audio),.rst_storage(rst_storage),.rst_wq(rst_wq),.rst_arb(rst_arb),
    .guest_reset_active(guest_reset_active),
    .guarded_sprite_wr(guarded_sprite_wr),.guarded_retained_wr(guarded_retained_wr)
  );
endmodule

// Local SYS reset distribution: no raw readiness/reset fanout.
// B96 SPR retains its architectural regs and RAM and originally gated writes
// on the reset assertion edge. Preserve that edge with two raw admission nets.
// VIEW2/TILEBANK/PAL/WRAM originally accepted already-issued strobes at that
// edge during normal SYS stop/fault; delayed local cancellation suppresses only
// the additional bus tail. On hard board reset, immediately abort even a
// previously issued retained write (fail-closed because config/PLL may be lost).
// Never sample raw APF run_enable's HOST POR/PLL qualification into a SYS D.
module expro02_guest_reset_groups (
    input logic clk, intent, cpu_hold_intent, write_cancel,
    input logic retained_cancel, hard_reset,
    input logic [1:0] sprite_wr, input logic [5:0] retained_wr,
    output logic rst_cpu, rst_cpu_hold, rst_raster, rst_view2, rst_sprite,
    output logic rst_fb, rst_audio, rst_storage, rst_wq, rst_arb,
    output logic guest_reset_active,
    output logic [1:0] guarded_sprite_wr, output logic [5:0] guarded_retained_wr
);
    // Verify preservation, non-merging and per-group native fanout/timing.
    (* preserve, dont_merge *) logic cpu_q = 1'b1;
    (* preserve, dont_merge *) logic cpu_hold_q = 1'b1;
    (* preserve, dont_merge *) logic raster_q = 1'b1;
    (* preserve, dont_merge *) logic view2_q = 1'b1;
    (* preserve, dont_merge *) logic sprite_q = 1'b1;
    (* preserve, dont_merge *) logic fb_q = 1'b1;
    (* preserve, dont_merge *) logic audio_q = 1'b1;
    (* preserve, dont_merge *) logic storage_q = 1'b1;
    (* preserve, dont_merge *) logic wq_q = 1'b1;
    (* preserve, dont_merge *) logic arb_q = 1'b1;
    (* preserve *) logic write_cancel_delayed = 1'b1;
    always_ff @(posedge clk) begin
        cpu_q <= intent;
        cpu_hold_q <= cpu_hold_intent;
        raster_q <= intent;
        view2_q <= intent;
        sprite_q <= intent;
        fb_q <= intent;
        audio_q <= intent;
        storage_q <= intent;
        wq_q <= intent;
        arb_q <= intent;
    end
    // Ordinary lifecycle cancellation is SYS-local and sampled on the old
    // reset edge; the pre-edge retained strobe is still accepted. Hard reset
    // asserts independently of a SYS edge and clears this permission at once.
    // The existing board reset pipeline stretches asynchronous config/PLL
    // assertion and qualifies release with SYS. No raw run_enable D input.
    always_ff @(posedge clk or posedge hard_reset) begin
        if (hard_reset) write_cancel_delayed <= 1'b1;
        else            write_cancel_delayed <= retained_cancel;
    end
    assign rst_cpu=cpu_q;
    assign rst_cpu_hold=cpu_hold_q;
    assign rst_raster=raster_q;
    assign rst_view2=view2_q;
    assign rst_sprite=sprite_q;
    assign rst_fb=fb_q;
    assign rst_audio=audio_q;
    assign rst_storage=storage_q;
    assign rst_wq=wq_q;
    assign rst_arb=arb_q;
    // All non-CPU-hold groups sample one intent on one edge; the representative
    // register is the epoch acknowledgement, not a combinatorial raw guard.
    assign guest_reset_active=raster_q;
    (* keep *) wire [1:0] sprite_admit = sprite_wr & {2{!write_cancel}};
    assign guarded_sprite_wr=sprite_admit;
    assign guarded_retained_wr=retained_wr & {6{!write_cancel_delayed}};
endmodule
