/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    M1 video: timing, palette RAM and the SS text layer (the BIOS boot screen
    draws on it). Sprites/tilemaps arrive in M2.
    Reference: MAME cps3.cpp draw_fg_layer (1058-1089), cps3_tiles8x8_layout
    (928-937), set_mame_colours (950-972).

    SS RAM byte stream (32kB): 0x0000 tilemap 64x64 x16 bits (little endian),
    0x2000 rowscroll, 0x4000 charset 8x8 4bpp (32B/tile, low nibble first).
    Palette entry: RGB555, r=bits 4:0, g=9:5, b=14:10.

    Rendering uses a ping-pong LINE BUFFER: while line N is displayed from one
    half, the fetch FSM fills the other half with line N+1 at full clock rate
    (each SS/palette BRAM read has 2 clocks of settle margin). The pixel output
    is then a single registered line-buffer read, so it is insensitive to the
    fractional pixel-clock jitter and to real BRAM latency on hardware.
*/

module jtcps3_video(
    input tri0        pcb_zoom_origin, // isolated Red Earth board-origin experiment
    input             rst,
    input             clk,        // 96 MHz
    input             pxl_cen,    // 8.59 MHz normal, 10.74 MHz wide
    input             wide_mode,  // latched CRTC mode: 0=384, 1=496

    // CPU ports (16-bit CS2 beats: palette entry / SS byte per beat)
    input      [16:0] pal_cpu_addr,
    input      [ 1:0] pal_cpu_we,
    input      [15:0] pal_cpu_din,
    output     [15:0] pal_cpu_dout,
    input             pal_cold_reset,pal_allow,pal_src_valid,pal_src_write,pxl_pre,
    output            pal_src_ready,pal_src_done,pal_src_fault,pal_terminal,pal_initialized,
    output            pal_video_ce,
    output reg        pal_video_lhbl,pal_video_lvbl,pal_video_hs,pal_video_vs,
    output     [16:0] sram_a,
    input wire [15:0] sram_dq_in,
    output wire [15:0] sram_dq_out,
    output wire sram_dq_oe,
    output            sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
    input      [14:0] ss_cpu_addr,
    input             ss_cpu_we,
    input      [ 7:0] ss_cpu_din,
    output     [ 7:0] ss_cpu_dout,
    input      [15:0] ss_hscroll,  // unused by MAME's renderer; kept for later
    input      [15:0] ss_vscroll,
    input      [ 7:0] ss_palbase,

    input      [ 3:0] gfx_en,

    // M2 renderbuffer: rbwalk (in game.v) composes line rb_line into the index
    // line buffer while the previous line scans out. rb_start fires at the LHBL
    // falling edge (the obj_buffer half toggle), so the whole composition window
    // (546 px) writes a single buffer half.
    output reg        rb_start,
    output            rb_abort,
    output            diag_line,diag_frame,diag_miss,
    output     [ 9:0] rb_line,
    output     [ 9:0] rb_clipw,
    input             rb_busy,
    input tri0        rb_finishing,
    input             rb_prescan,
    input             rb_snapshot,
    input             rb_prescan_only,
    input tri0        snap_reserve_req,
    input tri0        snap_reserve_release,
    output reg        rb_prime_held,
    input      [ 9:0] rb_x,
    input             rb_we,
    input      [16:0] rb_index,
    input             rb_alpha,
    input      [ 9:0] rb_x2,
    input             rb_we2,
    input      [16:0] rb_index2,
    input             rb_alpha2,
    input      [ 9:0] rb_x3,
    input             rb_we3,
    input      [16:0] rb_index3,
    input             rb_alpha3,
    input      [ 9:0] rb_x4,
    input             rb_we4,
    input      [16:0] rb_index4,
    input             rb_alpha4,
    output            rb_ready,
    input             rb_prescan_overflow,
    input      [ 9:0] rb_live_line,
    input      [ 5:0] rb_live_st,
    input      [ 1:0] rb_live_cst,
    input      [15:0] rb_live_walk,
    input      [15:0] rb_live_wait,
    input      [15:0] rb_live_emit,
    input      [ 4:0] rb_live_qcount,
    input      [ 5:0] m2diag,      // {yhit,div,sub,rec,found,valid} from game.v
    input      [ 7:0] zoomx_b,     // active fullscreen zoom X (0x40 = 1:1)
    input      [ 7:0] zoomy_b,     // active fullscreen zoom Y
    input tri0        zoomy_preclamped, // default legacy raw zoom input
    input      [ 7:0] zoomx_candidate, // unpublished zoom used only by prescan
    input      [19:0] gs0_dbg,     // {gscrollx[9:0], gscrolly[9:0]} of gscroll_flat[0]
    input      [31:0] w0_dbg,      // first shadow record w0 (walker view)
    input      [31:0] v3_dbg,      // v3 of first sub-record (walker view)
    input      [31:0] tile_dbg,    // first tile word of a raster
    input      [31:0] tmap_dbg,    // {tm_en[3:0], tm0_reg1[15:0], tm0_mapbase[6:0], 5'b0}
    input      [31:0] tmmap_dbg,   // tilemap module: map word (col 0)
    input      [31:0] tmrow_dbg,   // tilemap module: tile row word
    input tri0 [31:0] snd_diag,    // PCM publication/cache liveness diagnostics
    input tri0 [31:0] snap_diag,   // freeze/retry/generation-gap diagnostics

    output     [ 9:0] hdump,
    output     [ 9:0] vdump,
    output            LHBL,
    output            LVBL,
    output            HS,
    output            VS,
    output reg [ 4:0] red,
    output reg [ 4:0] green,
    output reg [ 4:0] blue,
    input tri0 [3:0] rb_raw_we,
    input tri0       rb_raw_valid,
    input tri0       rb_kill
);

// Pull an omitted wide_mode port low for legacy standalone video benches.
tri0 wide_mode_i;
assign wide_mode_i = wide_mode;

wire [9:0] active_width = wide_mode_i ? 10'd496 : 10'd384;
wire [9:0] active_last  = active_width - 10'd1;
// The clean integer pixel enables compensate their DAC-rate error entirely in
// horizontal blanking.  This must mirror jtcps3_vtimer's effective total: the
// final two slots prime renderbuffer columns 0/1 for the following scanline.
`ifdef CPS3_CLEAN_PXL
wire [9:0] line_total   = wide_mode_i ? 10'd678 : 10'd555;
`else
wire [9:0] line_total   = wide_mode_i ? 10'd683 : 10'd546;
`endif
wire [9:0] line_last    = line_total - 10'd1;

jtcps3_vtimer u_vtimer(
    .rst        ( rst       ),
    .clk        ( clk       ),
    .pxl_cen    ( pxl_cen   ),
    .wide_mode  ( wide_mode_i ),
    .hdump      ( hdump     ),
    .vdump      ( vdump     ),
    .LHBL       ( LHBL      ),
    .LVBL       ( LVBL      ),
    .HS         ( HS        ),
    .VS         ( VS        )
);

// ------------------------------------------------------------ palette RAM
// 128K entries x 16 bits (2 Mbit). The video port is read by the unified
// SCANOUT (one lookup per pixel: SS index if opaque, else renderbuffer index).
// The SS fetch no longer reads the palette: it stores INDICES in its buffer.
reg  [16:0] pal_vidx;
reg  [16:0] scan_idx;
wire [15:0] pal_vq;

wire ep_valid,ep_idle,req_valid,req_write,req_ready,mem_done,sram_busy,sram_halted;
wire [16:0] req_addr;
wire [15:0] req_data,mem_rdata;
wire [1:0] req_be;
wire [5:0] ep_ctrl;
wire next_lhbl=hdump==line_last ? 1'b1 : hdump==active_last ? 1'b0 : LHBL;
wire next_lvbl=hdump==line_last ? (vdump==10'd263 ? 1'b1 : vdump==10'd223 ? 1'b0 : LVBL) : LVBL;
wire [9:0] hs_start=wide_mode_i?10'd540:10'd422;
wire [9:0] hs_end=wide_mode_i?10'd585:10'd458;
wire next_hs=hdump==line_last ? HS : hdump==hs_start-10'd1 ? 1'b1 : hdump==hs_end-10'd1 ? 1'b0 : HS;
wire next_vs=hdump==line_last ? (vdump==10'd239 ? 1'b1 : vdump==10'd243 ? 1'b0 : VS) : VS;
wire color_needed=next_lhbl&&next_lvbl&&((LHBL&&LVBL)||(hdump==line_last&&(LVBL||vdump==10'd263)));
p015_epoch_build u_palette(.clk(clk),.rst(pal_cold_reset),
 .src_valid(pal_src_valid),.src_write(pal_src_write),.src_addr(pal_cpu_addr),
 .src_data(pal_cpu_din),.src_mask(pal_cpu_we),.src_ready(pal_src_ready),
 .src_done(pal_src_done),.src_fault(pal_src_fault),.src_result(pal_cpu_dout),
 .video_sample(pxl_pre&&pal_allow&&!rst),.video_addr(scan_idx),
 .video_ctrl({color_needed,1'b0,next_lhbl,next_lvbl,next_hs,next_vs}),
 .video_valid(ep_valid),.video_data(pal_vq),.delayed_ctrl(ep_ctrl),
 .terminal_fault(pal_terminal),.initialized(pal_initialized),.mem_idle(ep_idle),
 .req_valid(req_valid),.req_write(req_write),.req_ready(req_ready),.req_addr(req_addr),.req_data(req_data),.req_be(req_be),.mem_done(mem_done),
 .mem_fault(1'b0),.mem_rdata(mem_rdata));
p013_sram_ctrl u_palette_sram(.clk(clk),.cold_reset(pal_cold_reset),.halt(1'b0),
 .req_valid(req_valid),.req_write(req_write),.req_addr(req_addr),.req_wdata(req_data),.req_be(req_be),.req_ready(req_ready),
 .busy(sram_busy),.halted(sram_halted),.done(mem_done),.rdata(mem_rdata),
 .sram_a(sram_a),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),.dq_in(sram_dq_in),.dq_out(sram_dq_out),.dq_oe(sram_dq_oe));
assign pal_video_ce=ep_valid;
always @(posedge clk)begin
 if(pal_cold_reset)begin
  {blue,green,red}<=0;
  {pal_video_lhbl,pal_video_lvbl,pal_video_hs,pal_video_vs}<=0;
 end else if(ep_valid)begin
  {blue,green,red}<=pal_vq[14:0];
  {pal_video_lhbl,pal_video_lvbl,pal_video_hs,pal_video_vs}<=ep_ctrl[3:0];
 end
end

// ---------------------------------------------------------------- SS RAM
reg  [14:0] ss_vaddr;
wire [ 7:0] ss_vq;
// Independent address and return stages isolate RAM port B from the
// fetch sequencer and all text compositor next-state logic.
(* preserve, altera_attribute = "-name ADV_NETLIST_OPT_ALLOWED NEVER_ALLOW; -name PRESERVE_REGISTER ON" *)
reg [14:0] ss_ram_addr;
(* preserve, altera_attribute = "-name ADV_NETLIST_OPT_ALLOWED NEVER_ALLOW; -name PRESERVE_REGISTER ON" *)
reg [7:0] ss_vq_stage;
always @(posedge clk) begin
    ss_ram_addr <= ss_vaddr;
    ss_vq_stage <= ss_vq;
end
wire        ss_collision;

// RDW-safe SS RAM: the CPU rewrites the text tilemap while video reads it.
// jtcps3_ssram uses one no_rw_check M10K image plus a registered NEW_DATA
// bypass, so every exact mixed-port collision is deterministic for video.
jtcps3_ssram u_ssram(
    .clk    ( clk           ),
    .data0  ( ss_cpu_din    ),
    .addr0  ( ss_cpu_addr   ),
    .we0    ( ss_cpu_we     ),
    .q0     ( ss_cpu_dout   ),
    .addr1  ( ss_ram_addr   ),
    .q1     ( ss_vq         ),
    .collision1( ss_collision )
);

// ---------------------------------------------------------- SS line buffer
// 2 lines x 512 pixels x 18 bits: {opaque, palette index[16:0]}. Written by
// the fetch FSM (port 0), read by the scanout (port 1). Parity picks the half.
reg  [ 9:0] lb_waddr;
reg  [17:0] lb_wdata;
reg         lb_we;
wire [17:0] lb_q;
wire [ 8:0] lb_rcol =
    hdump==line_last    ? 9'd0 :
    hdump<active_last   ? hdump[8:0]+9'd1 : active_last[8:0];
wire        lb_rpar = hdump==line_last ? ~vdump[0] : vdump[0];

jtframe_dual_ram #(.DW(18),.AW(10)) u_linebuf(
    .clk0   ( clk           ),
    .data0  ( lb_wdata      ),
    .addr0  ( lb_waddr      ),
    .we0    ( lb_we         ),
    .q0     (               ),
    .clk1   ( clk           ),
    .data1  ( 18'd0         ),
    // Read one column ahead. Hold the last active column through HBLANK and
    // prime column zero on the final line slot for either horizontal mode.
    .addr1  ( { lb_rpar, lb_rcol } ),
    .we1    ( 1'b0          ),
    .q1     ( lb_q          )
);

// ------------------------------------------------- M2 renderbuffer line
// 17-bit palette-index ring buffer, explicitly cleared before each composition.
// Pen 0 is transparent on write and the cleared backdrop is palette[0], as MAME
// fills its renderbuffer with 0.
reg  [ 9:0] rb_rdaddr;
reg         rb_rd;
reg  [ 9:0] srcx_last;   // last renderbuffer source column requested
wire [16:0] rb_q;
// Zoomed scanout: the registered rbuf request plus RAM/palette path needs one
// complete pixel interval. Request the source two display positions ahead so
// it reaches RGB together with the combinational line-buffer read.
//  - active: request hdump+2, clamped at the final active pixel
//  - HBLANK: hold at the final active source (== srcx_last -> no extra request),
//    so we do not run past clipw or wrap srcx before the next line.
//  - penultimate HBLANK slot: request pixel 0 while the following line's slot
//    is already selected; final slot requests pixel 1. This gives both reads
//    the same lead time as active pixels and removes the previous-line seam.
wire [ 9:0] preprime_h = line_last - 10'd1;
wire [9:0] rd_dispx;
// P733: register both possible next-counter clamp/prime results.
// Current mode selects its already prepared geometry, including mode flips.
p733_scanout_lookahead u_scan_x(.clk(clk),.rst(rst),.pxl_cen(pxl_cen),.wide_mode(wide_mode_i),
    .hdump(hdump),.rd_dispx(rd_dispx));
wire [27:0] sx_mul   = {18'd0, rd_dispx} * fszx;
wire [ 9:0] srcx_pre = sx_mul[25:16];

// The hardware renderer may coalesce software list generations.  Keep normal
// rendering and scanout on the atomically published zoom; prescan alone sees
// the sealed unpublished value.  Thus a failed prescan cannot donate its zoom
// to the active frame, while a successful flip advances list/gscroll/zoom as
// one generation.
`ifdef CPS3_NOZOOM
wire [ 7:0] zx_cl = 8'h40;
wire [ 7:0] zy_cl = 8'h40;
wire [ 7:0] zxc_cl = 8'h40;
`else
wire [ 7:0] zx_cl = zoomx_b > 8'h80 ? 8'h80 : zoomx_b;
wire [ 7:0] zy_cl = zoomy_preclamped ? zoomy_b : (zoomy_b > 8'h80 ? 8'h80 : zoomy_b);
wire [ 7:0] zxc_cl = zoomx_candidate > 8'h80 ? 8'h80 : zoomx_candidate;
`endif
wire [17:0] fszx  = {zx_cl, 10'd0};
wire [17:0] fszy  = {zy_cl, 10'd0};
// P780X1: exact fixed-width clip scale; clamp limits zoom to 128.
function [9:0] clip_width_fixed(input [7:0] z, input wide);
    reg [10:0] zx, narrow_clip, wide_clip;
    begin
        zx={3'd0,z};
        // 384/64=6; 496/64=31/4, rounded ties upward.
        narrow_clip = (zx<<2)+(zx<<1);
        wide_clip = (zx<<3)-((zx+11'd1)>>2);
        clip_width_fixed = wide ? wide_clip[9:0] : narrow_clip[9:0];
    end
endfunction
wire [9:0] calc_clipw = clip_width_fixed(zx_cl,wide_mode_i);
wire [9:0] candidate_clipw = clip_width_fixed(zxc_cl,wide_mode_i);
// Both zoom values are atomically published/sealed long before their consumer
// starts. Register the derived clip widths so neither DSP multiplier feeds a
// scheduler or walker state transition combinationally at 96 MHz. The active
// register may lag a new publication by one clock; snapshot reservation keeps
// the producer idle across that boundary.
reg  [9:0] active_clipw_q;
reg  [9:0] candidate_clipw_q;
reg  [9:0] job_clipw;
// During prescan expose only the unpublished generation.  Normal clear, walk,
// copy and scanout retain the active immutable per-job clip.
assign rb_clipw = rb_prescan ? candidate_clipw_q : job_clipw;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        active_clipw_q    <= 10'd0;
        candidate_clipw_q <= 10'd0;
    end else begin
        active_clipw_q <= calc_clipw;
        if( !rb_prescan ) candidate_clipw_q <= candidate_clipw;
    end
end
// Sixteen independently addressed line slots let the producer work ahead. Now
// that Character reads have their own priority lane, the sustained renderer
// throughput fits within one scanline and this deeper ring absorbs the measured
// exceptional 6105..7360-clock walks without publishing a partial line.
// comp_line is a DISPLAY target; rb_line is its zoomed source Y.
localparam RBSLOTS=16, RBSW=4;
localparam signed [10:0] RBSLOTS_S = RBSLOTS;
reg  [ 9:0] comp_line;
// The board counts from the raster origin, 19 lines before visible Y=0.
 // Preserve the historic zero-factor behavior and the 1:1 identity.
 wire zoom_origin_active = pcb_zoom_origin && zy_cl!=0;
 wire [10:0] zoom_raster_y = {1'b0,comp_line} + (zoom_origin_active ? 11'd19 : 11'd0);
 wire [28:0] rl_mul = {18'd0,zoom_raster_y} * fszy;
 wire [9:0] calc_line = rl_mul[25:16] - (zoom_origin_active ? 10'd19 : 10'd0);
// Register both the zoomed source line and the display-line tag.  A new
// comp_line therefore spends one harmless scheduler clock in C_IDLE while the
// DSP result is sealed.  This keeps the fullscreen-zoom multiplier out of the
// C_START/copy decision without ever pairing a result with the wrong line.
reg  [9:0] calc_line_q, calc_line_tag;
wire       calc_line_ready = calc_line_tag==comp_line;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        calc_line_q   <= 0;
        calc_line_tag <= 0;
    end else begin
        calc_line_q   <= calc_line;
        calc_line_tag <= comp_line;
    end
end
reg  [9:0] job_line;
assign rb_line = job_line;

// Do not derive the frame-wrap slot by truncating vdump+1: 264 is divisible
// by eight but not by sixteen.  The final HBLANK slot always primes display
// line zero explicitly, while ordinary line boundaries prime vdump+1.
wire [RBSW-1:0] rd_slot =
    hdump==line_last ? (vdump==10'd263 ? {RBSW{1'b0}}
                                        : vdump[RBSW-1:0]+1'b1)
                     : vdump[RBSW-1:0];
localparam [2:0] C_IDLE=0, C_CLEAR=1, C_START=2, C_RUN=3, C_COPY=4;
reg  [2:0] cst;
reg  [RBSW-1:0] wr_slot;
reg  [8:0] rb_clr_pair;
reg  [RBSLOTS-1:0] slot_valid;
// Slot index already encodes display-line bits [RBSW-1:0].
// Preserve the high tag, including frame-wrap generation; never shorten the ring.
reg  [9:RBSW] slot_line_hi[0:RBSLOTS-1];
reg  [9:0] slot_src_line[0:RBSLOTS-1];
reg  [9:0] slot_clipw[0:RBSLOTS-1];
reg        drop_line;
// A target becomes immutable as soon as scanout starts priming its slot.  A
// late walker is allowed to drain (so all memory owners/ACKs make progress),
// but its pixels are discarded and the incomplete slot is never published.
// P1242 Red Earth only: allow the producer one additional scanline of
// drain time before declaring a line stale.  This targets the observed
// intermittent black-line drops without changing the other title profiles.
wire line_is_late = LVBL && ({comp_line,pcb_zoom_origin} <= {vdump,1'b0});
wire deadline_now =
    (LVBL && comp_line==vdump+10'd1 && hdump==line_last) ||
    (!LVBL && vdump==10'd263 && comp_line==0 && hdump==line_last);
// Physical slot ownership is the final guard, including frame wrap or an
// unexpectedly old walker whose comp_line tag no longer describes its slot.
wire scan_claim = LVBL && wr_slot==rd_slot;
wire frame0_claim =
    !LVBL && vdump==10'd263 && hdump==line_last && wr_slot==0;
wire target_expired =
    line_is_late || deadline_now || scan_claim || frame0_claim;
wire compose_accept = !drop_line && !target_expired;
wire producer_epoch = cst==C_START || cst==C_RUN;
wire producer_owned = producer_epoch || cst==C_COPY;
// Keep the physical renderbuffer controls behind registered guards.  The raw
// raster comparisons in target_expired have enough fanout in the scheduler;
// letting them also reach all four RAM write enables misses 96-MHz timing on
// MiSTer.  late_render_q is cycle-exact with the old
// LVBL || (!LVBL && vdump>=250) producer window: the counter transitions are
// sampled on the same pixel edge which changes 223->224 and 249->250.
reg late_render_q, job_expired_q, job_abort_sent_q;
wire [RBSW-1:0] preclaim_slot =
    vdump==10'd263 ? {RBSW{1'b0}} : vdump[RBSW-1:0]+1'b1;
// Predict the ownership transition on the very edge which advances hdump to
// line_last.  job_expired_q is therefore high for the first RAM edge at which
// target_expired is high, preserving the former zero-write clear/copy guard
// without a combinational raster-to-RAM path.
wire deadline_pre = pxl_cen && hdump==line_last-10'd1 &&
    ((LVBL && comp_line==vdump+10'd1) ||
     (!LVBL && vdump==10'd263 && comp_line==0));
// wr_slot describes the preceding job while IDLE.  Only an owned physical
// transaction may use it for predictive collision; deadline_pre deliberately
// remains active in IDLE so a too-late admission starts blocked.
wire claim_pre = pxl_cen && hdump==line_last-10'd1 && cst!=C_IDLE &&
    ((LVBL && wr_slot==preclaim_slot) ||
     (!LVBL && vdump==10'd263 && wr_slot==0));
wire target_expired_pre = deadline_pre || claim_pre;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        late_render_q <= 0;
        job_expired_q <= 0;
        job_abort_sent_q <= 0;
    end else begin
        if( pxl_cen && hdump==line_last ) begin
            if( LVBL && vdump==10'd223 )
                late_render_q <= 0;
            else if( !LVBL && vdump==10'd249 )
                late_render_q <= 1;
        end

        // target_expired_pre has priority over IDLE: a job admitted in the
        // final available clock must start blocked and be rejected cleanly.
        // Otherwise clear in IDLE so the next useful job never inherits the
        // old guard.  target_expired is a sticky fallback for stale states;
        // all normal scan ownership transitions are caught one edge earlier.
        if( target_expired_pre )
            job_expired_q <= 1;
        else if( cst==C_IDLE )
            job_expired_q <= 0;
        else if( target_expired )
            job_expired_q <= 1;

        if( cst==C_IDLE )
            job_abort_sent_q <= 0;
        else if( rb_abort )
            job_abort_sent_q <= 1;
    end
end

// Deadline expiry still invalidates the destination slot and blocks
// publication combinationally in the owner FSM below.  It is deliberately
// kept out of the physical RAM controls.
wire producer_cancel =
    rb_prescan || drop_line || job_expired_q || !producer_owned ||
    !late_render_q;
// Once scanout owns a target, finishing the rejected walk only delays every
// following line. rbwalk handles this pulse through the same map/tile-owner
// cancellation boundary used by a clean restart, so stale acknowledgements
// still drain but can never reach the next raster.
// C_START can overlap the ownership edge for one clock after rbwalk raises
// busy.  Abort that live transaction too; otherwise the scheduler marks it
// dropped before entering C_RUN and the now-useless walk drains to completion.
assign rb_abort = (cst==C_START || cst==C_RUN) && rb_busy &&
                  job_expired_q && !job_abort_sent_q;
wire rb_clr = cst==C_CLEAR && !drop_line && !job_expired_q;
wire [9:0] rd_target_line =
    hdump==line_last ? (vdump==10'd263 ? 10'd0 : vdump+10'd1) : vdump;
wire rb_slot_valid = slot_valid[rd_slot] &&
                     slot_line_hi[rd_slot]==rd_target_line[9:RBSW];
 // Diagnostic-only event phase: update on the exact edge which updates
 // vtimer's coordinates, not one clock after the event. No runtime consumer
 // sees a delayed event or a stale slot/context. Keep the existing current
 // pxl_cen gate. The 1023 cases retain modulo-counter behavior even if an
 // unusual mode change causes a counter to pass its normal total.
 reg diag_line_phase,diag_frame_phase;
 always @(posedge clk or posedge rst) begin
   if(rst)begin diag_line_phase<=0;diag_frame_phase<=0;end
   else if(pxl_cen)begin
     if(hdump==line_last)begin
       diag_line_phase<=(vdump==10'd263)||(LVBL&&(vdump<10'd223||vdump==10'd1023));
       diag_frame_phase<=(vdump==10'd263)||(LVBL&&vdump==10'd1023);
     end else begin
       diag_line_phase<=(hdump==10'd1023)&&LVBL&&vdump<10'd224;
       diag_frame_phase<=(hdump==10'd1023)&&LVBL&&vdump==0;
     end
   end
 end
 assign diag_line=pxl_cen&&diag_line_phase;
 assign diag_frame=pxl_cen&&diag_frame_phase;
 // Observation is always at hdump==0, never the scanout preclaim edge.
 // Preserve the CURRENT slot read including a same-edge producer update.
 wire [RBSW-1:0] diag_slot=vdump[RBSW-1:0];
 wire diag_slot_valid=slot_valid[diag_slot]&&slot_line_hi[diag_slot]==vdump[9:RBSW];
 assign diag_miss=diag_line&&!diag_slot_valid;
// Last four-pixel clear group for either CRTC width and every fullscreen zoom.
wire [9:0] rb_clr_pairs = (job_clipw + 10'd3) >> 2;
wire [8:0] rb_clr_last = job_clipw==0 ? 9'd0 :
                         rb_clr_pairs[8:0] - 9'd1;
wire [9:0] calc_clr_pairs = (active_clipw_q + 10'd3) >> 2;
wire [8:0] calc_clr_last = active_clipw_q==0 ? 9'd0 :
                           calc_clr_pairs[8:0] - 9'd1;
wire [9:0] rb_bg_next_line = comp_line + 10'd1;
wire [RBSW-1:0] rb_bg_next_slot = rb_bg_next_line[RBSW-1:0];
wire rb_bg_busy, rb_bg_done;
// During vblank only targets 0..15 belong to the frame being primed.  Do not
// let the line-15 job speculatively wrap 16 onto physical slot zero: that slot
// already contains the published line zero and scanout is not active to
// protect it.  In active video the modulo wrap is intentional; rd_slot pauses
// a colliding clear until the currently displayed line releases the slot.
wire rb_bg_start = rb_start && !rb_bg_busy && rb_bg_next_line<10'd224 &&
                   (LVBL || rb_bg_next_line<RBSLOTS);
wire rb_bg_cancel;
// Producer window: in late vblank prime lines 0..15; in active video remain
// strictly ahead of scanout and within the sixteen physical slots.
reg signed [10:0] cur;
always @* cur = LVBL ? $signed({1'b0,vdump}) : -11'sd1;
// P1042: separate high group and low nibble compares; preserve exact 16-slot window.
wire comp_same_group = comp_line[9:4] == vdump[9:4];
wire comp_next_group = {1'b0,comp_line[9:4]} == ({1'b0,vdump[9:4]} + 7'd1);
wire comp_ahead_in_window =
    (comp_same_group && comp_line[3:0] > vdump[3:0]) ||
    (comp_next_group && comp_line[3:0] < vdump[3:0]);
wire can_compose = comp_line < 10'd224 &&
    !deadline_now &&
    (!LVBL ? (comp_line < RBSLOTS && vdump>=10'd250) : comp_ahead_in_window);
wire [9:0] prev_target_line = comp_line - 10'd1;
wire [RBSW-1:0] prev_slot = prev_target_line[RBSW-1:0];
// Fullscreen zoom Y can map several consecutive display lines to the same
// renderer source line.  Reuse the immediately preceding published display
// slot instead of replaying a finite log of writes.  Matching clip width keeps
// every copied pair within the source slot's defined region if zoom X changes.
wire copy_eligible = comp_line!=0 &&
                     slot_valid[prev_slot] &&
                     slot_line_hi[prev_slot]==prev_target_line[9:RBSW] &&
                     slot_src_line[prev_slot]==calc_line_q &&
                     slot_clipw[prev_slot]==active_clipw_q;
// Seal the reuse decision only after calc_line's DSP result is tagged for this
// display line.  The extra scheduler clock is 10.4 ns per line job and removes
// the slot-array comparisons from the rbuf copy-start register path at 96 MHz.
reg        copy_eligible_q;
reg  [9:0] copy_eligible_line_tag, copy_eligible_src_tag;
reg  [9:0] copy_eligible_clipw_tag;
wire copy_eligible_ready = copy_eligible_line_tag==comp_line &&
                           copy_eligible_src_tag==calc_line_q &&
                           copy_eligible_clipw_tag==active_clipw_q;
wire copy_eligible_sealed = copy_eligible_q && copy_eligible_ready;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        copy_eligible_q         <= 0;
        copy_eligible_line_tag  <= 0;
        copy_eligible_src_tag   <= 0;
        copy_eligible_clipw_tag <= 0;
    end else if( calc_line_ready ) begin
        copy_eligible_q         <= copy_eligible;
        copy_eligible_line_tag  <= comp_line;
        copy_eligible_src_tag   <= calc_line_q;
        copy_eligible_clipw_tag <= active_clipw_q;
    end
end
wire rb_copy_start = cst==C_IDLE && !rb_busy && rb_ready && !rb_prescan &&
                     can_compose && calc_line_ready &&
                     !(rb_prime_held || reserve_take) &&
                     copy_eligible_sealed;
wire rb_copy_busy, rb_copy_done;
`ifdef CPS3_KILLDIAG
wire target_expired_evt = target_expired &&
    (cst==C_CLEAR || cst==C_START || cst==C_RUN || cst==C_COPY);
wire done_late_evt =
    (cst==C_IDLE && !rb_busy && rb_ready && !rb_prescan &&
     LVBL && comp_line <= vdump) ||
    (cst==C_RUN && !rb_busy && rb_ready &&
     (drop_line || target_expired)) ||
    (cst==C_COPY && !rb_copy_busy &&
     (drop_line || target_expired || !rb_copy_done));
// Count each failed render transaction once. target_expired_evt can remain
// asserted while a late C_RUN drains; drop_line is clear only on the first
// missed-deadline cycle of the current comp_line job. 32 bits avoid the boot
// saturation seen with the first byte-wide implementation. The same edge
// snapshots the scheduler and live walker context, so a later screenshot
// describes the transaction which actually missed rather than a nearby line.
wire       target_expired_txn = target_expired_evt && !drop_line;
reg [31:0] target_expired_count;
reg [15:0] expired_ctx0, expired_ctx1, expired_ctx2;
reg [15:0] expired_walk, expired_wait, expired_emit, expired_ctx6;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        target_expired_count <= 0;
        expired_ctx0 <= 0;
        expired_ctx1 <= 0;
        expired_ctx2 <= 0;
        expired_walk <= 0;
        expired_wait <= 0;
        expired_emit <= 0;
        expired_ctx6 <= 0;
    end else if( target_expired_txn ) begin
        if( !(&target_expired_count) )
            target_expired_count <= target_expired_count + 1'b1;
        expired_ctx0 <= {2'b0,comp_line,cst,rb_busy};
        expired_ctx1 <= {2'b0,job_line,
                         line_is_late,deadline_now,scan_claim,frame0_claim};
        expired_ctx2 <= {rb_live_line,rb_live_st};
        expired_walk <= rb_live_walk;
        expired_wait <= rb_live_wait;
        expired_emit <= rb_live_emit;
        expired_ctx6 <= {6'b0,rb_live_qcount,rb_live_cst,
                         rb_prescan,rb_ready,&start_wait};
    end
end
wire sticky_frame_tick = pxl_cen && hdump==0 && vdump==0;
wire [3:0] renderer_sticky;
jtcps3_renderer_sticky u_renderer_sticky(
    .rst       ( rst                 ),
    .clk       ( clk                 ),
    .frame_tick( sticky_frame_tick   ),
    .clear     ( 1'b0                ),
    .event_i   ( {rb_prescan_overflow, rb_copy_start,
                  done_late_evt, target_expired_evt} ),
    .sticky    ( renderer_sticky     )
);
// Freeze the complete multi-row publication immediately before scanout reaches
// it. Without this shadow, an event between rows 202 and 210 could combine the
// high/low count or context words from different transactions. A later event
// simply becomes visible in the next frame.
wire deadline_view_tick = pxl_cen && hdump==0 && vdump==10'd201;
reg [31:0] target_expired_count_view;
reg [15:0] expired_ctx0_view, expired_ctx1_view, expired_ctx2_view;
reg [15:0] expired_walk_view, expired_wait_view, expired_emit_view;
reg [15:0] expired_ctx6_view;
reg [ 3:0] renderer_sticky_view;
reg [31:0] snd_diag_view;
reg [31:0] snap_diag_view;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        target_expired_count_view <= 0;
        expired_ctx0_view <= 0;
        expired_ctx1_view <= 0;
        expired_ctx2_view <= 0;
        expired_walk_view <= 0;
        expired_wait_view <= 0;
        expired_emit_view <= 0;
        expired_ctx6_view <= 0;
        renderer_sticky_view <= 0;
        snd_diag_view <= 0;
        snap_diag_view <= 0;
    end else if( deadline_view_tick ) begin
        target_expired_count_view <= target_expired_count;
        expired_ctx0_view <= expired_ctx0;
        expired_ctx1_view <= expired_ctx1;
        expired_ctx2_view <= expired_ctx2;
        expired_walk_view <= expired_walk;
        expired_wait_view <= expired_wait;
        expired_emit_view <= expired_emit;
        expired_ctx6_view <= expired_ctx6;
        renderer_sticky_view <= renderer_sticky;
        snd_diag_view <= snd_diag;
        snap_diag_view <= snap_diag;
    end
end
reg [15:0] deadline_diag_word;
always @* begin
    case( vdump )
        10'd198: deadline_diag_word = snd_diag_view[31:16];
        10'd199: deadline_diag_word = snd_diag_view[15: 0];
        10'd200: deadline_diag_word = snap_diag_view[31:16];
        10'd201: deadline_diag_word = snap_diag_view[15: 0];
        10'd202: deadline_diag_word = target_expired_count_view[31:16];
        10'd203: deadline_diag_word = target_expired_count_view[15: 0];
        10'd204: deadline_diag_word = expired_ctx0_view;
        10'd205: deadline_diag_word = expired_ctx1_view;
        10'd206: deadline_diag_word = expired_ctx2_view;
        10'd207: deadline_diag_word = expired_walk_view;
        10'd208: deadline_diag_word = expired_wait_view;
        10'd209: deadline_diag_word = expired_emit_view;
        10'd210: deadline_diag_word = expired_ctx6_view;
        default: deadline_diag_word = 0;
    endcase
end
`endif
// Review: only the bank write/alpha accept control sees the late walker kill.
// Legacy callers retain effective WEs. Producer epoch remains unchanged.
wire [3:0] rb_route_we = rb_raw_valid ? rb_raw_we : {rb_we4,rb_we3,rb_we2,rb_we};
jtcps3_rbuf4 #(.DW(17),.AW(10),.SLOTS(RBSLOTS),.SW(RBSW),.BLANK_DLY(2)) u_rbuf(
    .rst(rst), .clk(clk),
    .wr_slot(wr_slot), .wr_addr(rb_x), .wr_data(rb_index),
    .we(rb_route_we[0] && producer_epoch),
    .suppress_tuple(rb_raw_valid && rb_kill),
    .alpha(rb_alpha),
    .wr_addr2(rb_x2), .wr_data2(rb_index2),
    .we2(rb_route_we[1] && producer_epoch),
    .alpha2(rb_alpha2),
    .wr_addr3(rb_x3), .wr_data3(rb_index3),
    .we3(rb_route_we[2] && producer_epoch),
    .alpha3(rb_alpha3),
    .wr_addr4(rb_x4), .wr_data4(rb_index4),
    .we4(rb_route_we[3] && producer_epoch),
    .alpha4(rb_alpha4),
    // cancel is the ownership/drain guard: inside rbuf4 it gates direct writes
    // plus acceptance/commit of deferred alpha RMW. Deadline expiry is kept
    // out of this datapath because the destination slot is already invalid and
    // cannot be published. Its hidden payload may sample a cancelled tuple,
    // but busy/saved_we remain clear. rbwalk holds its registered tuple while
    // rbuf reports !ready.
    .cancel(producer_cancel),
    .ready(rb_ready),
    .clr_slot(wr_slot), .clr_quad(rb_clr_pair[7:0]), .clr(rb_clr),
    .copy_start(rb_copy_start),
    .copy_src_slot(prev_slot), .copy_dst_slot(comp_line[RBSW-1:0]),
    // The rbuf samples this in the C_IDLE launch edge, before job_clipw's NBA.
    .copy_last_quad(calc_clr_last[7:0]),
    .copy_busy(rb_copy_busy), .copy_done(rb_copy_done),
    .bg_start(rb_bg_start), .bg_cancel(rb_bg_cancel),
    .bg_slot(rb_bg_next_slot), .bg_last_quad(calc_clr_last[7:0]),
    .bg_busy(rb_bg_busy), .bg_done(rb_bg_done),
    .rd_slot(rd_slot), .rd_addr(rb_rdaddr), .rd(rb_rd),
    .rd_valid(rb_slot_valid), .rd_data(rb_q)
);

// Producer scheduler. During late vblank it primes lines 0..15. In active video
// it may use slots cur+1 through cur+15. cur+1 remains writable during the
// current scanline: scanout does not prime it until the final horizontal slot
// (545 normal, 682 wide). Treating cur+1 as already late threw away a complete
// line budget.
reg       lvbl_l1;
reg [7:0] skip_cnt;
reg [7:0] watchdog_skips, done_late;
reg [5:0] start_wait;
reg [13:0] watchdog;
reg        recovery_late;
// P1042: compare in parallel with candidate target arithmetic rather than adding after the mux.
wire [9:0] recover_comp_line = comp_line + {8'd0,1'b1,recovery_late};
wire [9:0] recover_scan_line = vdump + {8'd0,1'b1,recovery_late};
wire [9:0] recover_line = (!LVBL || comp_line>vdump) ? recover_comp_line : recover_scan_line;
reg        preclr_valid;
reg [ 9:0] preclr_line, preclr_clipw;
reg [ 9:0] bg_pending_line, bg_pending_clipw;
wire rb_frame_open = lvbl_l1 && !LVBL;
assign rb_bg_cancel = rb_frame_open || rb_prescan ||
    cst==C_CLEAR || cst==C_COPY || job_expired_q || !late_render_q;
wire preclr_hit = preclr_valid && preclr_line==comp_line &&
                  preclr_clipw==active_clipw_q;
wire preclr_done_hit = rb_bg_done && bg_pending_line==comp_line &&
                       bg_pending_clipw==active_clipw_q;
wire preclr_ready = preclr_hit || preclr_done_hit;
wire snap_reserve_req_i = snap_reserve_req;
wire snap_reserve_release_i = snap_reserve_release;
// The readiness request comes from the Character-DMA/snapshot scheduler and
// contains a wide queue/quiet-time cone.  Sample it at the video boundary so
// none of that cone reaches the atomic slot_valid update below.  Main still
// requires its live request together with rb_prime_held before freezing, so a
// stale sample can reserve the renderer but can never publish stale state.
reg snap_reserve_req_q;
always @(posedge clk, posedge rst) begin
    if( rst )
        snap_reserve_req_q <= 0;
    else if( snap_reserve_release_i )
        snap_reserve_req_q <= 0;
    else
        snap_reserve_req_q <= snap_reserve_req_i;
end
// Acquire on a pristine blank or atomically with comp_line/cst reset at the
// next frame boundary.  reserve_take also gates C_CLEAR on this very edge;
// rb_prime_held itself is registered and would otherwise arrive one NBA late.
wire reserve_take = snap_reserve_req_q &&
    (rb_frame_open ||
     (!LVBL && vdump<=10'd250 && comp_line==0 && cst==C_IDLE &&
      !rb_busy && !rb_prescan));

// This counter is meaningful only while C_START waits for the registered
// rbwalk busy response.  Isolating it from the large scheduler state mux keeps
// snapshot reservation and SH-2 decode signals out of all six counter bits.
// The behaviour is identical to the former assignments in the case branches:
// reset outside C_START, increment while idle, and hold when busy or saturated.
always @(posedge clk, posedge rst) begin
    if( rst )
        start_wait <= 0;
    else if( cst!=C_START || rb_prescan )
        start_wait <= 0;
    else if( !rb_busy && !(&start_wait) )
        start_wait <= start_wait + 1'b1;
end

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        rb_start<=0; comp_line<=0; wr_slot<=0; rb_clr_pair<=0; cst<=C_IDLE;
        job_line<=0; job_clipw<=0;
        slot_valid<=0;
        drop_line<=0;
        recovery_late<=0;
        preclr_valid<=0; preclr_line<=0; preclr_clipw<=0;
        bg_pending_line<=0; bg_pending_clipw<=0;
        lvbl_l1<=0; skip_cnt<=0; watchdog_skips<=0; done_late<=0;
        watchdog<=0;
        rb_prime_held<=0;
    end else begin
        rb_start <= 0;
        lvbl_l1  <= LVBL;
        if( snap_reserve_release_i )
            rb_prime_held <= 0;
        else if( reserve_take )
            rb_prime_held <= 1;
        if( lvbl_l1 && !LVBL ) begin
            comp_line <= 0;
            cst <= C_IDLE;
            slot_valid <= 0;
            drop_line <= 0;
            recovery_late <= 0;
            preclr_valid <= 0;
            skip_cnt <= 0;
            watchdog_skips <= 0;
            done_late <= 0;
            watchdog <= 0;
        end else begin
        if( rb_bg_start ) begin
            bg_pending_line <= rb_bg_next_line;
            bg_pending_clipw <= active_clipw_q;
        end
        if( rb_bg_done ) begin
            preclr_valid <= 1;
            preclr_line <= bg_pending_line;
            preclr_clipw <= bg_pending_clipw;
        end
        // Snapshot/prescan owns the walker.  It can begin while C_RUN still
        // refers to the last render of the preceding frame; rb_busy then stays
        // asserted for the whole extent-table pass.  Treating that interval as
        // a render walk made the watchdog fire every 16384 clocks, advancing
        // comp_line and reporting 20-50 bogus skips.  Drop only the scheduler
        // transaction and retry the same target after preparation completes.
        if( rb_prescan ) begin
            if( cst!=C_IDLE ) slot_valid[wr_slot] <= 0;
            cst       <= C_IDLE;
            watchdog  <= 0;
        end else case(cst)
        C_IDLE: if( !rb_busy && rb_ready && !rb_prescan ) begin
            if( LVBL && comp_line <= vdump ) begin
                comp_line <= cur[9:0]+10'd1;
                if( ~&skip_cnt ) skip_cnt <= skip_cnt+1'b1;
                if( ~&done_late ) done_late <= done_late+1'b1;
            end else if( can_compose && calc_line_ready &&
                         copy_eligible_ready &&
                         !(rb_prime_held || reserve_take) ) begin
                wr_slot <= comp_line[RBSW-1:0];
                slot_valid[comp_line[RBSW-1:0]] <= 0;
                drop_line <= 0;
                rb_clr_pair <= 0;
                job_line <= calc_line_q;
                job_clipw <= active_clipw_q;
                if( copy_eligible_sealed ) begin
                    cst <= C_COPY;
                    if( preclr_ready ) preclr_valid <= 0;
                end else if( preclr_ready ) begin
                    // Port 1 cleared this exact display target while the
                    // preceding ordered job used port 0. Launch immediately;
                    // no foreground clear remains on the critical path.
                    rb_start <= 1;
                    preclr_valid <= 0;
                    cst <= C_START;
                end else cst <= C_CLEAR;
            end
        end
        // MAME clears the complete current render clip before drawing.  Sweep
        // four columns per clock (one per modulo-4 BRAM), so 1:1 costs only 96
        // clocks and even the maximum 2x clip costs 192 clocks.
        C_CLEAR: if( !compose_accept ) begin
            slot_valid[wr_slot] <= 0;
            drop_line <= 1;
            cst <= C_IDLE;
        end else if( rb_clr_pair >= rb_clr_last ) begin
            rb_start <= 1;
            cst <= C_START;
        end else rb_clr_pair <= rb_clr_pair+1'b1;
        C_START: if( target_expired ) begin
            slot_valid[wr_slot] <= 0;
            drop_line <= 1;
            if( rb_busy ) begin
                watchdog <= 0;
                cst <= C_RUN;
            end else if( &start_wait ) begin
                cst <= C_IDLE;
            end
        end else if( rb_busy ) begin
            watchdog <= 0;
            cst <= C_RUN;
        end else if( &start_wait ) begin
            cst <= C_IDLE;
        end
        // rb_finishing is the pre-NBA edge which retires the sole ordered EOL
        // token.  Publishing here is one clock earlier than observing busy=0
        // and is required when pixel-zero scanout is primed on that same edge.
        // A deferred final alpha commit also lands on this edge, so finishing
        // deliberately does not wait for rb_ready.  target_expired below still
        // forbids any grace after ownership has passed to scanout.
        C_RUN: if( rb_finishing || (!rb_busy && rb_ready) ) begin
            watchdog <= 0;
            if( drop_line || target_expired ) begin
                slot_valid[wr_slot] <= 0;
                if( ~&done_late ) done_late <= done_late+1'b1;
                recovery_late <= 1;
            end else begin
                slot_line_hi[wr_slot] <= comp_line[9:RBSW];
                slot_src_line[wr_slot] <= job_line;
                slot_clipw[wr_slot] <= job_clipw;
                slot_valid[wr_slot] <= 1;
                recovery_late <= 0;
            end
            if( LVBL && (drop_line || target_expired) ) begin
                // At deadline_now the rejected target is still cur+1, whereas
                // line_is_late can close with it at/below cur. Recover from the
                // later of those two positions. Skipping one target gives the
                // first retry almost two lines; a consecutive miss gets three.
                // This includes the clear sweep in the measured budget, unlike
                // retrying cur+1 which repeatedly missed by only a few clocks.
                comp_line <=
                    recover_line;
                if( ~&skip_cnt ) skip_cnt <= skip_cnt+1'b1;
            end else if( LVBL && comp_line <= vdump ) begin
                comp_line <= cur[9:0]+10'd1;
                if( ~&skip_cnt ) skip_cnt <= skip_cnt+1'b1;
            end else comp_line <= comp_line+1'b1;
            cst <= C_IDLE;
        end else begin
            if( target_expired ) begin
                slot_valid[wr_slot] <= 0;
                drop_line <= 1;
            end
            // Do not restart or advance a live walker based on elapsed time.
            // Long but progressing lines are exactly why the ring exists, and
            // jumping directly to C_CLEAR while rb_busy is high can overlap an
            // alpha commit or publish an empty tag.  Saturation is diagnostic;
            // the walker drains all memory owners and C_RUN closes normally.
            if( ~&watchdog ) begin
                watchdog <= watchdog+1'b1;
                if( watchdog==14'h3ffe && ~&watchdog_skips )
                    watchdog_skips <= watchdog_skips+1'b1;
            end
            end
        C_COPY: if( !rb_copy_busy ) begin
            if( drop_line || target_expired || !rb_copy_done ) begin
                slot_valid[wr_slot] <= 0;
                if( ~&done_late ) done_late <= done_late+1'b1;
                recovery_late <= 1;
                if( LVBL ) begin
                    comp_line <=
                        recover_line;
                    if( ~&skip_cnt ) skip_cnt <= skip_cnt+1'b1;
                end else comp_line <= comp_line+1'b1;
            end else begin
                slot_line_hi[wr_slot] <= comp_line[9:RBSW];
                slot_src_line[wr_slot] <= job_line;
                slot_clipw[wr_slot] <= job_clipw;
                slot_valid[wr_slot] <= 1;
                recovery_late <= 0;
                comp_line <= comp_line+1'b1;
            end
            cst <= C_IDLE;
        end else if( target_expired ) begin
            slot_valid[wr_slot] <= 0;
            drop_line <= 1;
        end
        endcase
        end
    end
end

// ------------------------------------------------------- fetch FSM
// Fetches line (vdump+1) into the buffer half of parity (vdump+1)[0], while
// the output reads line vdump from the opposite half. Kicks off at each new
// line and finishes long before the buffer is needed.
// fetch the next display line (wrapping at the frame end so the top line
// gets its own data)
wire [ 9:0] fetch_line = (vdump==10'd263) ? 10'd0 : vdump + 10'd1;
wire        fetch_par  = fetch_line[0];
// MAME draw_fg_layer scroll: line + ((-vscroll) & 0x100)
wire [15:0] negv    = 16'd0 - ss_vscroll;
wire [ 9:0] liney   = fetch_line + { 1'b0, negv[8], 8'd0 };
wire [ 8:0] rsidx   = liney[8:0] - 9'd1;

reg  [ 8:0] col;         // 0..383 or 0..495 column being fetched
reg  [ 3:0] fst;         // per-column fetch state
reg         busy, getrs; // getrs: rowscroll fetch phase before the columns
reg  [ 7:0] rowscroll;
reg  [ 7:0] entry_lo;
reg  [15:0] entry;

wire        line_start = pxl_cen && hdump==10'd0;  // first pixel of a line

wire [ 8:0] tx      = col + { 1'b0, rowscroll };
wire        flipx   = entry[15];
wire        flipy   = entry[14];
wire [ 2:0] chry    = liney[2:0] ^ {3{flipy}};
wire [ 1:0] chrbyte = tx[2:1]    ^ {2{flipx}};
wire [14:0] mapaddr = { 2'd0, liney[8:3], tx[8:3], 1'b0 };
// Next pixel's low descriptor byte is prefetched on the current emit edge.
// Wrap the tile column separately; never carry into tilemap row at col63.
wire [5:0] next_mapcol = tx[8:3] + {5'd0, (&tx[2:0])};
wire [14:0] next_mapaddr = {2'd0, liney[8:3], next_mapcol, 1'b0};
wire [14:0] chraddr = 15'h4000 + { entry[8:0], 5'd0 } + { 10'd0, chry, chrbyte };
// MAME's cps3_tiles8x8_layout counts bit offsets from the MSB (xoffset {4,0,..}
// -> pixel 0 lands in byte bits 3:0 = the LOW nibble). So the even pixel of each
// byte pair uses the LOW nibble, the odd pixel the HIGH nibble.
wire [ 3:0] nibble  = (tx[0]^flipx) ? ss_vq_stage[7:4] : ss_vq_stage[3:0];
wire [12:0] palrow  = { ss_palbase, 5'd0 } + { 8'd0, entry[13:9] };
reg         entry_collision;
wire map_write_collision = ss_cpu_we && ss_cpu_addr[14:1]==ss_vaddr[14:1];

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        busy <= 0; getrs <= 0; fst <= 0; col <= 0; lb_we <= 0;
        rowscroll <= 0; entry_lo <= 0; entry <= 0;
        entry_collision <= 0;
        ss_vaddr <= 0; pal_vidx <= 0; lb_waddr <= 0; lb_wdata <= 0;
    end else begin
        lb_we <= 0;
        if( line_start ) begin
            // grab the line rowscroll byte before walking the columns
            getrs    <= 1;
            busy     <= 0;
            fst      <= 0;
            ss_vaddr <= { 2'b01, 3'd0, rsidx, 1'b0 }; // 0x2000 + rsidx*2
        end else if( getrs ) begin
            fst <= fst + 4'd1;
            if( fst==4'd4 ) begin
                rowscroll <= ss_vq_stage;
                col <= 0;
            end else if( fst==4'd5 ) begin
                // Prefetch pixel zero's low byte after rowscroll is stable.
                ss_vaddr <= mapaddr;
                getrs <= 0;
                busy  <= 1;
                fst   <= 4'd0;
            end
        end else if( busy ) begin
            fst <= fst + 4'd1;
            case( fst )
                4'd0: begin
                    // Low byte was issued on preceding edge. High follows
                    // immediately; both physical RAM samples are pipelined.
                    ss_vaddr <= ss_vaddr | 15'h1;
                    entry_collision <= map_write_collision;
                end
                4'd3: entry_lo <= ss_vq_stage;
                4'd4: begin
                    if( entry_collision | map_write_collision ) begin
                        ss_vaddr <= mapaddr;               // retry low prefetch
                        fst <= 4'd0;
                    end else
                        entry <= { ss_vq_stage, entry_lo };
                end
                4'd5: ss_vaddr <= chraddr;
                4'd9: begin
                    // Both opacity and palette pen come from the one
                    // registered RAM return sampled at fst8.
                    pal_vidx <= { palrow, nibble };
                    lb_waddr <= { fetch_par, col };
                    lb_wdata <= { nibble!=4'd0, palrow, nibble };
                    lb_we    <= 1;
                    if( col==active_last[8:0] ) begin
                        busy <= 0;
                    end else begin
                        col <= col + 9'd1;
                        ss_vaddr <= next_mapaddr;
                        fst <= 4'd0;                      // next column
                    end
                end
                default:;
            endcase
            if( fst!=4'd0 && fst<=4'd4 && map_write_collision )
                entry_collision <= 1;
        end
    end
end

// P234: experimental retained origin for simultaneous zero fullscreen zoom.
wire [16:0] rb_selected;
wire p234_capture=rb_rd && rb_slot_valid && rd_target_line==0 &&
                  rb_rdaddr==0 && zx_cl!=0 && zy_cl!=0;
p234_zero_zoom_origin u_p234_origin(.clk(clk),.rst(rst),.capture_origin(p234_capture),
 .both_zero(zx_cl==0 && zy_cl==0),.rb_q(rb_q),.selected_index(rb_selected));

// P042: restore renderbuffer read and palette index selection stripped by P015.
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        rb_rdaddr <= 0;
        rb_rd     <= 0;
        scan_idx  <= 0;
        srcx_last <= 10'h3ff;
    end else begin
        rb_rd <= 1'b0;
        // Avoid unnecessary slot reads while the producer primes in vblank.
        // At preprime_h the registered pulse is consumed one clk later, when
        // rd_slot already selects the following line; force that column-zero
        // request even when zoom X repeats it. The frame boundary additionally
        // permits the pixel-one request in line_last while LVBL is still low.
        if( pxl_cen && (srcx_pre != srcx_last || hdump==preprime_h) &&
            (LVBL || (vdump==10'd263 &&
                      (hdump==preprime_h || hdump==line_last))) ) begin
            rb_rd     <= 1'b1;                   // fresh source column
            rb_rdaddr <= srcx_pre;
            srcx_last <= srcx_pre;
        end
        scan_idx <= (lb_q[17] && gfx_en[0]) ? lb_q[16:0] :
                    gfx_en[1] ? rb_selected : 17'd0;
    end
end

`ifdef SIMULATION
// Count opaque SS pixels written to the line buffer per frame. If the CPU wrote SS
// text (main.v ss_text>0) but this stays 0, the SS RENDER is not turning it into
// pixels (render bug). If >0, the render works and any HW blank is elsewhere.
reg [15:0] lb_op_cnt = 0;
reg [15:0] rb_px_cnt = 0;
reg [15:0] rb_copy_cnt = 0;
reg        lvbl_dd = 0;
reg [15:0] frame_dbg = 0;
always @(posedge clk) begin
    lvbl_dd <= LVBL;
    if( lb_we && lb_wdata[17] ) lb_op_cnt <= lb_op_cnt + 16'd1;
    if( (rb_we || rb_we2 || rb_we3 || rb_we4) && rb_ready )
        rb_px_cnt <= rb_px_cnt + rb_we + rb_we2 + rb_we3 + rb_we4;
    if( rb_copy_start ) rb_copy_cnt <= rb_copy_cnt + 16'd1;
    // dump opaque SS pixels (palette index) of late frames for reconstruction
    if( lb_we && lb_wdata[17] && frame_dbg>=16'd140 )
        $display("[SSPIX] f=%0d y=%0d x=%0d i=%05x", frame_dbg, fetch_line, lb_waddr[8:0], lb_wdata[16:0]);
    // dump renderbuffer writes (sprites/tilemaps) of late frames
    if( rb_we && rb_ready && frame_dbg>=16'd140 )
        $display("[RBPIX] f=%0d y=%0d x=%0d i=%05x", frame_dbg, rb_line, rb_x, rb_index);
    if( rb_we2 && rb_ready && frame_dbg>=16'd140 )
        $display("[RBPIX] f=%0d y=%0d x=%0d i=%05x", frame_dbg, rb_line, rb_x2, rb_index2);
    if( rb_we3 && rb_ready && frame_dbg>=16'd140 )
        $display("[RBPIX] f=%0d y=%0d x=%0d i=%05x", frame_dbg, rb_line, rb_x3, rb_index3);
    if( rb_we4 && rb_ready && frame_dbg>=16'd140 )
        $display("[RBPIX] f=%0d y=%0d x=%0d i=%05x", frame_dbg, rb_line, rb_x4, rb_index4);
    // scanout probe: one display line per frame (y=100) with the selected index
    // and palette output -> diagnoses backdrop colour and layer priority
    if( pxl_cen && LVBL && LHBL && vdump==10'd100 && frame_dbg>=16'd140 && hdump[2:0]==3'd0 )
        $display("[SCAN] f=%0d x=%0d idx=%05x rgb=%04x", frame_dbg, hdump, scan_idx, pal_vq);
    if( lvbl_dd && !LVBL ) begin
        $display("[LBOP] frame=%0d ss_opaque=%0d rb_writes=%0d", frame_dbg, lb_op_cnt, rb_px_cnt);
        $display("[RBCOPY] frame=%0d copies=%0d", frame_dbg, rb_copy_cnt);
        lb_op_cnt <= 16'd0;
        rb_px_cnt <= 16'd0;
        rb_copy_cnt <= 16'd0;
        frame_dbg <= frame_dbg + 16'd1;
    end
end
`endif

endmodule

`ifdef CPS3_KILLDIAG
// Observation-only retention. Nothing here feeds renderer scheduling.
module jtcps3_renderer_sticky(
    input            rst,
    input            clk,
    input            frame_tick,
    input            clear,
    input      [3:0] event_i,
    output     [3:0] sticky
);

reg [8:0] ttl0,ttl1,ttl2,ttl3;
assign sticky = {ttl3!=0,ttl2!=0,ttl1!=0,ttl0!=0};

always @(posedge clk, posedge rst) begin
    if(rst) begin
        ttl0<=0; ttl1<=0; ttl2<=0; ttl3<=0;
    end else if(clear) begin
        ttl0<=0; ttl1<=0; ttl2<=0; ttl3<=0;
    end else begin
        if(event_i[0]) ttl0<=9'd256;
        else if(frame_tick && ttl0!=0) ttl0<=ttl0-1'b1;
        if(event_i[1]) ttl1<=9'd256;
        else if(frame_tick && ttl1!=0) ttl1<=ttl1-1'b1;
        if(event_i[2]) ttl2<=9'd256;
        else if(frame_tick && ttl2!=0) ttl2<=ttl2-1'b1;
        if(event_i[3]) ttl3<=9'd256;
        else if(frame_tick && ttl3!=0) ttl3<=ttl3-1'b1;
    end
end

endmodule
`endif


// P733 predictive scanout geometry, paired with jtcps3_vtimer.
module p733_scanout_lookahead(
 input wire clk,rst,pxl_cen,wide_mode,input wire [9:0] hdump,
 output wire [9:0] rd_dispx
);
`ifdef CPS3_CLEAN_PXL
 localparam [9:0] N_LAST=10'd554,W_LAST=10'd677;
`else
 localparam [9:0] N_LAST=10'd545,W_LAST=10'd682;
`endif
 wire [9:0] current_last=wide_mode ? W_LAST:N_LAST;
 wire wrap_next=(hdump==current_last)||(hdump==10'h3ff);
 wire [9:0] plus3=hdump+10'd3;
 reg [9:0] n_x,w_x;
 always @(posedge clk or posedge rst) begin
  if(rst)begin n_x<=10'd2;w_x<=10'd2;end
  else if(pxl_cen)begin
   n_x<=wrap_next ? 10'd2:
        hdump==N_LAST-10'd2 ? 10'd0:
        hdump==N_LAST-10'd1 ? 10'd1:
        hdump<10'd381 ? plus3:10'd383;
   w_x<=wrap_next ? 10'd2:
        hdump==W_LAST-10'd2 ? 10'd0:
        hdump==W_LAST-10'd1 ? 10'd1:
        hdump<10'd493 ? plus3:10'd495;
  end
 end
 assign rd_dispx=wide_mode ? w_x:n_x;
endmodule
