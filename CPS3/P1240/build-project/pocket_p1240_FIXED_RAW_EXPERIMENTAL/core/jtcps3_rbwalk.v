/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    M2c+M2d: per-line display-list walker. Walks the CPS3 sprite list (spriteram,
    SDRAM bank6) once per display line and rasterises into the 17-bit index line
    buffer everything intersecting the line:
      - "draw tilemap" commands (xsize2==0) -> expanded into ordered row jobs
      - sprites (tile grids with 16.16 zoom)  -> internal row raster
    Faithful to MAME cps3.cpp screen_update (1128-1276), cps3_drawgfxzoom
    (614-806) and draw_tilemapsprite_line (1007-1056), including
    CPS3_TRANSPARENCY_PEN_INDEX_BLEND. Alpha commands emit an OR mask for the
    renderbuffer read/modify/write path.

    v0 reads the LIVE spriteram (MAME snapshots it in spritedma_w; tearing is
    acceptable until M2e adds the snapshot).

    Main list record (4 words, list is 0x2000 bytes = 512 records, ends when
    w0[31] is set):
      w0: [30:28] gscroll_sel  [24:16] length  [14:4] start
      w1: [25:16] xpos  [9:0] ypos
      w2: [30] whichbpp [29] whichpal [28] gxflip [27] gyflip [26] galpha
          [25] gbpp [24:16] gpal
    Sub record (4 words x length, at word offset start*64):
      v1: [31:17] tileno [12] flipx [11] flipy [10] alpha [9] bpp [8:0] pal
      v2: [25:16] xpos2  [9:0] ypos2
      v3: [30:24] ysizedraw2-1 [22:16] xsizedraw2-1 [5:4] tilemapnum
          [3:2] ysize2 [1:0] xsize2   (sizes through tilestable {8,1,2,4})
*/

module jtcps3_rbwalk #(
    parameter [26:0] SPR_BASE  = 27'h010_0000,  // live spriteram (tilemap maps)
    parameter [26:0] LIST_BASE = 27'h680_0000,  // display-list SNAPSHOT (jtcps3_dma_slist)
    parameter [26:0] CRAM_BASE = 27'h700_0000
)(
    input             rst,
    input             clk,

    input             start,      // 1-clk pulse at line start (ignored while busy)
    input tri0        abort,      // deadline: cancel old owners and return idle
    input tri0        pcb_zoom_origin, // signed source Y, only for opted-in title
    input      [ 9:0] line,       // renderbuffer SOURCE line to compose
    input      [ 9:0] clipw,      // renderbuffer clip width (384..512, fullscreen zoom)
    output reg        busy,
    output            finishing, // ordered EOL retires on the current edge

    input             prescan_go,   // 1-clk pulse after each snapshot copy: rebuild ytab
    input             prescan_abort,// blank ended before candidate table completed
    output reg        prescan_busy,
    output reg        prescan_done,
    output reg        prescan_overflow,
    output reg        prescan_aborted,
    input             active_bank,
    input             candidate_bank,

    input     [511:0] tmap_regs_flat,  // 16 x 32b atomic tilemap snapshot
    input     [255:0] gscroll_flat,    // 8 x 32b gscroll snapshot
    input      [10:0] lscroll_waddr,   // private-generation table writes
    input             lscroll_we,
    input      [39:0] lscroll_wdin,

    // BRAM snapshot of the main list (read port, 1-clk latency)
    output reg [12:0] snap_addr,
    output            snap_bank,
    input      [31:0] snap_q,
    input      [31:0] snap_word0, snap_word1, snap_word2,

    // spriteram read port (word address) - shared walker/tilemap
    output     [26:4] map_addr,
    output            map_rd,
    input     [127:0] map_data,
    input             map_ok,

    // char RAM read port: one complete 16-byte graphics row per access.
    output     [26:4] tile_addr,
    output            tile_rd,
    input     [127:0] tile_data,
    input             tile_ok,

    // line-buffer write (17-bit palette index)
    output     [ 9:0] lb_x,
    output            lb_we,
    output     [16:0] lb_index,
    output            lb_alpha,
    output     [ 9:0] lb_x2,
    output            lb_we2,
    output     [16:0] lb_index2,
    output            lb_alpha2,
    output     [ 9:0] lb_x3,
    output            lb_we3,
    output     [16:0] lb_index3,
    output            lb_alpha3,
    output     [ 9:0] lb_x4,
    output            lb_we4,
    output     [16:0] lb_index4,
    output            lb_alpha4,
    input             lb_ready,
    output reg        found_cmd,   // latch: any sprite row / tilemap dispatch ever
    output reg        saw_record,  // latch: any main record with length>0
    output reg        saw_sub,     // latch: sprite path entered (SDEC else)
    output reg        saw_div,     // latch: divider done, sizes nonzero (XL0)
    output reg        saw_yhit,    // latch: rl_in_row true ever
    output reg [31:0] dbg_w0,      // last w0 read for main record 0 (on-screen diag)
    output reg [31:0] dbg_v3,      // v3 of the first sub-record of record 0
    output reg [31:0] dbg_tile,    // first tile word fetched in a ROWF raster
    output     [31:0] dbg_tmmap,   // tilemap module: map word col 0
    output     [31:0] dbg_tmrow,   // tilemap module: tile row word
    output reg [15:0] dbg_kills,   // walks truncados por restart (overruns)
    output reg [15:0] dbg_maxclk,  // clks del walk más largo (saturado)
    output reg [15:0] dbg_maxwait, // de esos clks, cuántos PARADO esperando SDRAM
    output reg [15:0] dbg_maxemit, // de esos clks, cuántos ESCRIBIENDO píxeles
    output     [ 9:0] dbg_live_line, // contexto vivo para deadline KILLDIAG
    output     [ 5:0] dbg_live_st,
    output     [ 1:0] dbg_live_cst,
    output     [15:0] dbg_live_walk,
    output     [15:0] dbg_live_wait,
    output     [15:0] dbg_live_emit,
    output     [ 4:0] dbg_live_qcount,
    output     [15:0] dbg_tablen,  // entradas visibles en ytab tras el prescan
    input      [26:2] probe_addr,  // write-visibility: dir de la última escritura cram
    output reg [31:0] dbg_probe,    // lectura rdtile de probe_addr tras cada walk
    output [3:0]      lb_raw_we,   // review: unmasked tuple routing
    output            lb_kill      // review: late transaction suppression
);

// Tilemap registers used by the inline command expander below.
reg  [ 1:0] tm_num;
wire [ 3:0] tm_ridx = {tm_num, 2'd0};  // tmn*4
reg [511:0] tmap_regs_latched;
reg [255:0] gscroll_latched;
wire [31:0] tm_reg0 = tmap_regs_latched[ {tm_ridx,        5'd0} +: 32 ];
wire [31:0] tm_reg1 = tmap_regs_latched[ {tm_ridx+4'd1,   5'd0} +: 32 ];
wire [31:0] tm_reg2 = tmap_regs_latched[ {tm_ridx+4'd2,   5'd0} +: 32 ];

// Double-banked line-scroll snapshot. SoCKit has only one M10K left in the
// validated build, so force this 80-kbit coherence store into distributed
// MLABs. Four adjacent 10-bit entries share one 40-bit word, matching the
// 128-bit snapshot DMA.
(* ramstyle = "M10K, no_rw_check" *) reg [39:0] lscroll_mem [0:2047];
reg [39:0] lscroll_q;
reg [ 1:0] lscroll_sel;

function [9:0] lscroll_pick;
    input [39:0] q;
    input [1:0] n;
    begin
        case( n )
        2'd0: lscroll_pick = q[ 9: 0];
        2'd1: lscroll_pick = q[19:10];
        2'd2: lscroll_pick = q[29:20];
        default: lscroll_pick = q[39:30];
        endcase
    end
endfunction

// ---------------------------------------------------------------- state
reg  [ 9:0] rl;
reg  [ 8:0] mrec;            // main record 0..511
reg  [31:0] w0, w1, v1, v2, v3;
reg  [ 8:0] glen, jsub;
reg  [14:0] sstart;          // sub-list base in RECORD units (start*16)
reg  [ 9:0] xpos, ypos;
reg  [ 2:0] gsel;
reg         whichbpp, whichpal, gxf, gyf, galpha, gbpp;
reg  [ 8:0] gpal;
reg  [ 9:0] gscrollx, gscrolly;

wire [31:0] gs_sel = gscroll_latched[ {gsel,5'd0} +: 32 ];
wire [31:0] gs_w0  = gscroll_latched[ {w0[30:28],5'd0} +: 32 ];

reg  [14:0] tileno;
reg         flx, fly;
reg  [16:0] palbase;
reg         spr_bpp, spr_alpha;
reg  [ 9:0] xpos2, ypos2;
reg  [ 7:0] xsd2, ysd2;
reg  [ 3:0] xs2, ys2;        // tile counts - 1 (0,1,3,7)
reg  [23:0] xinc, yinc;
reg  signed [11:0] xp2adj, yp2adj;
reg  signed [12:0] xpos_adj_l, xpos_base_l;
reg  [20:0] xscale, yscale;
reg  [ 8:0] ssw, ssh;
reg  [20:0] dx, dy;
reg  [ 3:0] xx, yy;
reg  [23:0] xxacc, yyacc;
reg  [14:0] code_x, code;
reg  signed [11:0] cxp, cyp;
// P791: seal stable sprite bounds during the existing YL0 setup cycle.
// Keep clipw live in the later comparisons; no assumption about input stability.
reg signed [11:0] p791_xend;
reg [8:0] p791_ssh_minus_one;
reg  [ 8:0] rowin;
reg  [ 8:0] yrow_eff_l;
reg  [24:0] clipmul_l, xbase_f_l;
reg  [ 3:0] srow;
reg  [127:0] rowpx;
reg  [ 1:0] wsel;
reg  signed [11:0] sx, ex;
reg  [24:0] x_index;
reg  [24:0] xidx_start_l;
reg         xdir;
reg  [20:0] div_q;
reg  [29:0] div_rem;
reg  [ 4:0] div_cnt;
reg         div_dy;

wire [3:0] tt_x = v3[1:0]==2'd0 ? 4'd8 : v3[1:0]==2'd1 ? 4'd1 : v3[1:0]==2'd2 ? 4'd2 : 4'd4;
wire [3:0] tt_y = v3[3:2]==2'd0 ? 4'd8 : v3[3:2]==2'd1 ? 4'd1 : v3[3:2]==2'd2 ? 4'd2 : 4'd4;

// tilemap yy-match: cury = (yy - ypos2 - gscrolly - 19)&0x3ff == rl
//  -> yy = (rl + ypos2 + gscrolly + 19)&0x3ff ; draw when yy < ysizedraw2
wire [9:0] tm_yy = rl + v2[9:0] + gscrolly + 10'd19;

wire        tg_enable = tm_reg1[15];
wire        tg_linescroll = tm_reg1[14];
wire        tg_gflipx = tm_reg1[11];
wire        tg_gflipy = tm_reg1[10];
wire [16:0] tg_mapbase = {tm_reg2[22:16],10'd0};
wire [16:0] tg_linebase = {tm_reg2[30:24],10'd0};
wire [5:0]  tg_xfmask = tg_gflipx ? 6'd63 : 6'd0;
// P1069: seal the map row in TGEO, on the existing tg_ln edge.
// normal: ((rl+scroll+4)+16)[9:4]
// flipped: ((~(rl+scroll+4))+16)[9:4] == (~(rl+scroll-12))[9:4].
// Both addends are truncated to the same 10-bit raster wrap.
wire [9:0] tg_tileline_input = rl + (tm_reg0[9:0] +
                                                  (tg_gflipy ? 10'd1012 : 10'd20));
wire [5:0]  tg_tileline_next = tg_gflipy ? ~tg_tileline_input[9:4] : tg_tileline_input[9:4];
reg  [5:0]  tg_tileline;
wire [3:0]  tg_subline = tg_ln[3:0];
wire [5:0]  tg_lastcol = (clipw + 10'd15) >> 4;
// Seal the unflipped map column on existing geometry/advance edges.
 // This moves the column adder off the descriptor select/address path.
 reg [5:0] tg_cellx_unflipped;
 wire [15:0] tg_scrollx_next = tm_reg0[31:16] + {6'd0,lscroll_pick(lscroll_q,lscroll_sel)};
 wire [5:0] tg_cellx = tg_cellx_unflipped ^ tg_xfmask;
wire [16:0] tg_map_woff = tg_mapbase + {4'd0,tg_tileline,6'd0}
                         + {11'd0,tg_cellx};
wire [16:0] tg_line_woff = tg_linebase
                          + {7'd0,((tg_ln+10'd16)&10'h3ff)};
wire [26:4] tg_cur_map_addr = (SPR_BASE[26:2] + {8'd0,tg_map_woff}) >> 2;
wire [10:0] tg_lscroll_addr = {active_bank,tm_num,tg_line_woff[9:2]};
wire [31:0] tg_rsp_raw = tg_map_sel==2'd0 ? map_data[31:0] :
                         tg_map_sel==2'd1 ? map_data[63:32] :
                         tg_map_sel==2'd2 ? map_data[95:64] : map_data[127:96];
wire [31:0] tg_rsp_word = {tg_rsp_raw[15:0],tg_rsp_raw[31:16]};
wire [31:0] tg_hit_raw = tg_map_woff[1:0]==2'd0 ? tg_mapq[31:0] :
                         tg_map_woff[1:0]==2'd1 ? tg_mapq[63:32] :
                         tg_map_woff[1:0]==2'd2 ? tg_mapq[95:64] : tg_mapq[127:96];
wire [31:0] tg_hit_word = {tg_hit_raw[15:0],tg_hit_raw[31:16]};
wire tg_visible = tg_xbase < $signed({2'd0,clipw}) &&
                  (tg_xbase + 12'sd16) > 12'sd0;

always @(posedge clk) begin
    if( lscroll_we ) lscroll_mem[lscroll_waddr] <= lscroll_wdin;
    lscroll_q <= lscroll_mem[tg_lscroll_addr];
end

// walker SDRAM request
reg  [26:4] wk_map_addr;
reg  [26:4] wk_tile_addr;
reg         wk_map_rd,   wk_tile_rd;
reg  [26:4] pf_addr;
reg [127:0] pf_data;
// P1056: same unpublished-payload principle for the speculative cache.
// The matching completion still sets pf_valid atomically; no speculative
// payload is consumed before then, and no new request overlaps a valid row.
always @(posedge clk) if(pf_pending) pf_data <= tile_data;
reg         pf_pending, pf_valid;
wire [14:0] next_col_code = code + {11'd0,ys2} + 15'd1;
wire [26:4] cur_tile_addr = CRAM_BASE[26:4] + {2'd0,code,srow};
wire [26:4] next_col_addr = CRAM_BASE[26:4] + {2'd0,next_col_code,srow};

// Keep the address of a physical map transaction immutable until response.
localparam [1:0] MO_NONE=2'd0, MO_WALK=2'd1;
reg  [1:0]  map_owner;
reg         map_bubble;
reg         map_cancel;
reg  [26:4] map_addr_l;
wire        map_backpressure;
wire        wk_map_ok = map_ok && map_owner==MO_WALK && !map_cancel &&
                        map_addr_l==wk_map_addr;
assign      map_addr  = map_addr_l;
assign      map_rd    = map_owner != MO_NONE;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        map_owner  <= MO_NONE;
        map_bubble <= 0;
        map_cancel <= 0;
        map_addr_l <= 0;
    end else if( map_owner != MO_NONE ) begin
        if( map_owner==MO_WALK && (start || abort || prescan_go) )
            map_cancel <= 1;
        if( map_ok ) begin
            map_owner  <= MO_NONE;
            map_bubble <= 1;
        end
    end else if( map_bubble ) begin
        map_bubble <= 0;
    end else if( wk_map_rd && !map_backpressure &&
                 !start && !abort && !prescan_go &&
                 !pend_start && !pend_prescan ) begin
        map_owner  <= MO_WALK;
        map_cancel <= 0;
        map_addr_l <= wk_map_addr;
    end
end

// The cache request interface is edge-triggered.  Latch the address until its
// response and insert a low bubble before granting the next request.
localparam [1:0] TO_NONE=2'd0, TO_WALK=2'd1;
reg  [1:0]  tile_owner;
reg         tile_bubble;
reg         tile_cancel;
reg  [26:4] tile_addr_l;
wire        wk_tile_ok = tile_ok && tile_owner==TO_WALK && !tile_cancel;
// During the mandatory low bubble, expose the already prepared successor as
// a metadata-only hint.  tile_rd remains low, so this is not a cache request;
// the COW must validate the hinted line against the later registered grant.
// An abort or line restart may leave one unused hint, but this is metadata
// only: the sequential owner logic below rejects its grant and COW prelaunch
// requires a later exact logical_rd plus address match.  Keeping the hint
// independent of start also prevents the scheduler/list-valid cone from
// reaching the physical Character-cache request.
// A cancelled low-phase hint cannot launch: real request grant below
// still rejects prescan_go, and COW validates the later exact logical address.
wire tile_hint = tile_bubble && wk_tile_rd &&
                 !pend_start && !pend_prescan;
assign      tile_addr  = tile_hint ? wk_tile_addr : tile_addr_l;
assign      tile_rd    = tile_owner != TO_NONE;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        tile_owner  <= TO_NONE;
        tile_bubble <= 0;
        tile_cancel <= 0;
        tile_addr_l <= 0;
    end else if( tile_owner != TO_NONE ) begin
        if( tile_owner==TO_WALK && (start || abort || prescan_go) )
            tile_cancel <= 1;
        if( tile_ok ) begin
            tile_owner  <= TO_NONE;
            tile_bubble <= 1;
        end
    end else if( tile_bubble ) begin
        tile_bubble <= 0;
        // The completed request has now been low for a complete clock.  Take
        // a successor which the consumer prepared on the response edge,
        // instead of spending another idle owner cycle.  The paired COW FSM
        // does not consume it until physical_ok from the old request is low.
        if( wk_tile_rd && !start && !abort && !prescan_go &&
            !pend_start && !pend_prescan ) begin
            tile_owner  <= TO_WALK;
            tile_cancel <= 0;
            tile_addr_l <= wk_tile_addr;
        end
    end else if( wk_tile_rd && !start && !abort && !prescan_go &&
                 !pend_start && !pend_prescan ) begin
        tile_owner  <= TO_WALK;
        tile_cancel <= 0;
        tile_addr_l <= wk_tile_addr;
    end
end

reg  [ 9:0] sp_lb_x;
reg         sp_lb_we;
reg  [16:0] sp_lb_index;
reg         sp_lb_alpha;
reg  [ 9:0] sp_lb_x2;
reg         sp_lb_we2;
reg  [16:0] sp_lb_index2;
reg         sp_lb_alpha2;
reg  [ 9:0] sp_lb_x3;
reg         sp_lb_we3;
reg  [16:0] sp_lb_index3;
reg         sp_lb_alpha3;
reg  [ 9:0] sp_lb_x4;
reg         sp_lb_we4;
reg  [16:0] sp_lb_index4;
reg         sp_lb_alpha4;
localparam [5:0] IDLE=0, M0=1, M1=2, M2=3, MDEC=4,
                 S0=5, S1=6, S2=7, SDEC=8,
                 TMCHK=9, TMRUN=10,
                 SPRE=11, DIVRUN=12, XL0=13, YL0=14, YCHK=15,
                 ROWF=16, TFETCH=17, PIX=18, NEXTX=19, NEXTS=20, FIN=21,
                 M0b=22, M0c=23, M1b=24, M1c=25, M2b=26, M2c=27,
                 S0b=28, S0c=29, S1b=30, S1c=31,
                 S2b=32, S2c=33, SCAN=34, SCANb=35, PXE1=36, PYE1=37,
                 PXW=38, PTMW=39, PRB=40, QROW=41, QTM=42,
                 TGEO=43, TLSA=44, TLSB=45, TMAPA=46, TMAPB=47,
                 TDEC=48, TQPUT=49, QEOL=50;
reg [5:0] st;

// Visible-line producer/consumer split.  The list/geometry FSM above remains
// the sole producer and records complete, already ordered render jobs.  A
// second FSM owns Character reads and the line-buffer output.  This lets list
// scanning and geometry run while the current row is stalled in COW/SDRAM.
localparam [1:0] C_IDLE=0, C_FETCH=1, C_PIX=2;
reg [1:0] cst;
reg       pend_start;
reg       pend_prescan;
localparam QAW=4, QDEPTH=16;
localparam QW=114;
reg [QAW-1:0] q_wr, q_rd;
reg [QAW:0]   q_count;
// {eol,alpha,bpp,pal,xdir,dx,xidx,ex,sx,logical Character-row address}
// Packing the descriptor into one shallow memory avoids eleven unrelated
// asynchronous pointer muxes and gives Quartus one clear MLAB candidate.
reg [QW-1:0] q_write_data;
wire [QW-1:0] q_head;
wire          qh_eol  = q_head[113];
wire          qh_alpha= q_head[112];
wire          qh_bpp  = q_head[111];
wire [16:0]   qh_pal  = q_head[110:94];
wire          qh_xdir = q_head[93];
wire [20:0]   qh_dx   = q_head[92:72];
wire [24:0]   qh_xidx = q_head[71:47];
wire signed [11:0] qh_ex = q_head[46:35];
wire signed [11:0] qh_sx = q_head[34:23];
wire [26:4]   qh_addr = q_head[22:0];
// busy is registered and therefore remains high throughout the cycle in which
// the ordered EOL token is retired.  Expose that exact, side-effect-free edge
// so the scheduler can publish before scanout samples the slot tag.  Requiring
// the sole FIFO entry and an idle producer excludes unfinished row work.
assign finishing = busy && !prescan_busy && st==IDLE && cst==C_IDLE &&
                   q_count==1 && qh_eol &&
                   !start && !abort && !prescan_go &&
                   !pend_start && !pend_prescan;

reg [26:4]    c_addr;
reg signed [11:0] c_sx, c_ex;
reg [24:0]    c_xidx;
reg [24:0]    c_delta; // direction-adjusted modulo-25 stride
reg [24:0]    c_delta3;
reg [16:0]    c_pal;
reg           c_bpp, c_alpha;
reg [127:0]   c_rowpx;

 // P628: row payload is invalid outside C_PIX. All transitions into C_PIX
 // require a matched tile or prefetch response in C_FETCH and therefore
 // overwrite this register on the same edge. On reset, deadline or
 // prescan/restart cancellation the payload may be speculatively captured,
 // but the unchanged consumer state and output gate prevent any use.
 // Do not distribute game/prescan reset and launch controls to 128 data FFs.
 // P1056: payload timing only; consumer state remains the validity guard.
 // A row can be overwritten speculatively during C_FETCH, but the only
 // transition into C_PIX is the matched ACK/hit edge. pf_pending and
 // pf_valid are mutually exclusive (on all launch, response, cancel and
 // reset branches), so the cached-data mux needs no asynchronous ACK.
 wire p1056_select_pf = pf_valid && pf_addr==c_addr;
 wire [127:0] p691_row=p1056_select_pf?pf_data:tile_data;
 always @(posedge clk) if(cst==C_FETCH)
   c_rowpx <= {p691_row[15:0],p691_row[31:16],p691_row[47:32],p691_row[63:48],
              p691_row[79:64],p691_row[95:80],p691_row[111:96],p691_row[127:112]};


// Tilemap command expander.  It reads four map descriptors at a time and
// converts every visible 16-pixel column into the same ordered row-job format
// used by sprites; Character fetch and PIX are therefore shared.
reg [9:0]     tg_ln;
reg [15:0]    tg_scrollx;
reg [5:0]     tg_col;
reg signed [11:0] tg_xbase;
reg [1:0]     tg_map_sel;
reg [127:0]   tg_mapq;
reg [26:4]    tg_map_line_addr;
reg           tg_map_line_valid;
reg [31:0]    tg_dat;
reg [14:0]    tg_tileno;
reg           tg_txf, tg_bpp, tg_alpha;
reg [16:0]    tg_palbase;
reg [3:0]     tg_srow;
assign dbg_tmmap = tg_dat;
assign dbg_tmrow = dbg_tile;

// P780X2: TMAPA xbase = 16*col-scroll[3:0]. In TQPUT the left
// clip is therefore the fine scroll nibble only for the negative first cell.
wire [3:0] tg_clip4 = tg_xbase[11] ? tg_scrollx[3:0] : 4'd0;

wire q_empty = q_count==0;
wire q_full  = q_count==QDEPTH;
// rdmap fills are 64 bytes and cannot be preempted by the deadline-critical
// 16-byte rdchar lane once SDRAM has granted them.  When eight ordered rows are
// already buffered, pause only NEW producer map grants and let the independent
// consumer drain.  Falling below the threshold automatically resumes the
// producer; outstanding owners are never cancelled or shortened.
assign map_backpressure = q_count >= 5'd8;
wire walk_launch = pend_start && lb_ready && !prescan_busy;
wire prescan_launch = pend_prescan && !prescan_busy && lb_ready;
wire q_push = !prescan_busy && !q_full &&
              (st==QROW || st==QEOL ||
               (st==TQPUT && tg_visible));
wire q_pop  = !prescan_busy && !q_empty && cst==C_IDLE &&
              !start && !prescan_go && !walk_launch && !prescan_launch;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        q_wr<=0; q_rd<=0; q_count<=0;
    end else if( abort || walk_launch || prescan_launch ) begin
        q_wr<=0; q_rd<=0; q_count<=0;
    end else begin
        case( {q_push,q_pop} )
        2'b10: begin q_wr<=q_wr+1'b1; q_count<=q_count+1'b1; end
        2'b01: begin q_rd<=q_rd+1'b1; q_count<=q_count-1'b1; end
        2'b11: begin q_wr<=q_wr+1'b1; q_rd<=q_rd+1'b1; end
        default: ;
        endcase
    end
end

always @* begin
    if( st==QEOL ) begin
        q_write_data = {1'b1,{(QW-1){1'b0}}};
    end else if( st==TQPUT ) begin
        q_write_data = {
            1'b0, tg_alpha, tg_bpp, tg_palbase, tg_txf, 21'h10000,
            tg_txf ? {5'd0,~tg_clip4,16'd0} : {5'd0,tg_clip4,16'd0},
            (tg_xbase+12'sd16)>$signed({2'd0,clipw})
                ? $signed({2'd0,clipw}) : tg_xbase+12'sd16,
            tg_xbase[11] ? 12'sd0 : tg_xbase,
            CRAM_BASE[26:4]+{4'd0,tg_tileno,tg_srow}
        };
    end else begin
        q_write_data = {
            1'b0, spr_alpha, spr_bpp, palbase, flx, dx, xidx_start_l,
            p791_xend>$signed({2'd0,clipw})
                ? $signed({2'd0,clipw}) : p791_xend,
            cxp[11] ? 12'sd0 : cxp,
            cur_tile_addr
        };
    end
end

// Read the pointer that will become visible after this clock. A collision
// receives the new written descriptor through explicit registered bypass.
wire [QAW-1:0] q_read_addr=(rst||abort||walk_launch||prescan_launch) ?
    {QAW{1'b0}} : q_rd+{{(QAW-1){1'b0}},q_pop};
p292_descriptor_ram #(.W(QW),.AW(QAW)) q_storage(
    .clk(clk),.wr(q_push),.wr_addr(q_wr),.rd_addr(q_read_addr),
    .data_in(q_write_data),.head(q_head));

wire [ 9:0] live_lb_x  = sp_lb_x;
wire        live_lb_we = sp_lb_we;
wire [16:0] live_lb_index = sp_lb_index;
wire        live_lb_alpha = sp_lb_alpha;
wire [ 9:0] live_lb_x2 = sp_lb_x2;
wire        live_lb_we2 = sp_lb_we2;
wire [16:0] live_lb_index2 = sp_lb_index2;
wire        live_lb_alpha2 = sp_lb_alpha2;
wire [ 9:0] live_lb_x3 = sp_lb_x3;
wire        live_lb_we3 = sp_lb_we3;
wire [16:0] live_lb_index3 = sp_lb_index3;
wire        live_lb_alpha3 = sp_lb_alpha3;
wire [ 9:0] live_lb_x4 = sp_lb_x4;
wire        live_lb_we4 = sp_lb_we4;
wire [16:0] live_lb_index4 = sp_lb_index4;
wire        live_lb_alpha4 = sp_lb_alpha4;
// A restart kills the old walk at the next accepted tuple boundary.  Suppress
// that boundary tuple itself (including the cycle start first becomes visible)
// so it cannot land in the newly cleared destination slot.  Deadline abort is
// deliberately absent: jtcps3_video rejects the registered tuple with its
// exact compose_accept/cancel boundary, while this block retires it on the
// same edge below.  Feeding that late raster predicate through every payload
// bit needlessly creates a 96-MHz path into both render and Character RAM.
wire        kill_output =
    (start || pend_start || prescan_go || pend_prescan) &&
    lb_ready && !prescan_busy;
assign lb_raw_we = {live_lb_we4,live_lb_we3,live_lb_we2,live_lb_we};
assign lb_kill   = kill_output;
assign lb_x      = live_lb_x;
assign lb_we     = kill_output ? 1'b0 : live_lb_we;
assign lb_index  = live_lb_index;
assign lb_alpha  = live_lb_alpha;
assign lb_x2     = live_lb_x2;
assign lb_we2    = kill_output ? 1'b0 : live_lb_we2;
assign lb_index2 = live_lb_index2;
assign lb_alpha2 = live_lb_alpha2;
assign lb_x3      = live_lb_x3;
assign lb_we3     = kill_output ? 1'b0 : live_lb_we3;
assign lb_index3  = live_lb_index3;
assign lb_alpha3  = live_lb_alpha3;
assign lb_x4      = live_lb_x4;
assign lb_we4     = kill_output ? 1'b0 : live_lb_we4;
assign lb_index4  = live_lb_index4;
assign lb_alpha4  = live_lb_alpha4;

// ---------------- combinational math
wire signed [11:0] rl10 = $signed({{2{pcb_zoom_origin && rl[9]}}, rl});
 // Translate signed Y to a nonnegative 9-bit prescan coordinate without
 // widening the packed table or using a second BRAM. Register with rl.
 reg [9:0] rl_scan;
 wire [9:0] scan_y_next = line + (pcb_zoom_origin ? 10'd19 : 10'd0);

// tt_x/tt_y are exactly 1/2/4/8; xs2/ys2 are therefore 0/1/3/7.
// xinc = size*65536/N, so high(xinc*N)=size and
// high(xinc*(N-1)) = size-ceil(size/N). No multiplier is needed.
// Evaluate at existing SPRE pre=0, one clock before adjusted positions.
reg [7:0] p713_xpre, p713_ypre;
function automatic [7:0] p713_pre_hi(input [7:0] size,input [3:0] nm1);
    case(nm1)
        4'd0: p713_pre_hi=0;
        4'd1: p713_pre_hi={1'b0,size[7:1]};
        4'd3: p713_pre_hi=size-{2'b0,size[7:2]}-{7'd0,|size[1:0]};
        default: p713_pre_hi=size-{3'b0,size[7:3]}-{7'd0,|size[2:0]};
    endcase
endfunction

// MAME 1224-1231: xpos2/ypos2 adjust
wire signed [11:0] xp2adj_calc =
    $signed({2'd0,xpos2})
    + ( !flx ? $signed({5'd0,xsd2[7:1]}) : -$signed({5'd0,xsd2[7:1]}) )
    + ( !flx ? -$signed({4'd0,xsd2}) : $signed({4'd0,p713_xpre}) );
wire signed [11:0] yp2adj_calc =
    $signed({2'd0,ypos2}) + $signed({5'd0,ysd2[7:1]})
    - ( fly ? $signed({4'd0,p713_ypre}) : 12'sd0 );

// screen x of tile column xx (MAME 1247-1253)
wire signed [12:0] cxp_raw = xpos_base_l
    + ( !flx ? $signed({5'd0,xxacc[23:16]}) : -$signed({5'd0,xxacc[23:16]}) );
wire [9:0] cxp_wrap = cxp_raw[9:0];
wire signed [11:0] xpix_calc = cxp_wrap[9] ? $signed({2'b11,cxp_wrap})
                                           : $signed({2'b00,cxp_wrap});
// screen y of tile row yy (MAME 1259-1267)
// P765: fold constant sprite Y terms into existing SPRE setup cycles.
// Original cyp_mid is truncated to 10 bits before the final subtraction.
reg [9:0] y_scroll_l, y_adj_l, y_base_l;
wire [9:0] cyp_wrap = fly ? y_base_l - {2'b0,yyacc[23:16]}
                         : y_base_l + {2'b0,yyacc[23:16]};
wire signed [11:0] ypix_calc = cyp_wrap[9] ? $signed({2'b11,cyp_wrap})
                                           : $signed({2'b00,cyp_wrap});
wire rl_in_row = (rl10 >= cyp) && (rl10 < (cyp + $signed({3'd0,ssh})));

// y_index = (fly ? ssh-1-rowin : rowin) * dy ; srow = min(y_index>>16, 15)
// Capture the effective row in YCHK, splitting the 9-bit subtract from the
// DSP multiply without adding a walker state.
wire [ 8:0] rowin_calc = rl10[8:0] - cyp[8:0];
wire [29:0] yidx_mul = {21'd0, yrow_eff_l} * {9'd0, dy};

// x source start with left clip (MAME drawgfxzoom flip + clip-left)
wire [11:0] lclip     = cxp[11] ? (~cxp[11:0] + 12'd1) : 12'd0;
 // A04: drive YCHK's DSP products from operands prepared in the existing YL0 cycle.
 // Retain complete 30-bit subtraction semantics, including width-zero underflow.
 reg [11:0] p793_lclip_q;
 reg [29:0] p793_sswm1_q;
wire [29:0] clipmul   = {18'd0, p793_lclip_q} * {9'd0, dx};
wire [29:0] xbase_f   = {9'd0,dx} * p793_sswm1_q;
wire [24:0] xidx_start = flx ? (xbase_f[24:0] - clipmul[24:0]) : clipmul[24:0];

wire [7:0] divisor = div_dy ? ssh[7:0] : ssw[7:0];

// ---------------- prescan Y/X-extent table
// One entry per potentially-visible sub-record, rebuilt after every snapshot.
// The per-line walk scans this table with one BRAM warm-up cycle and then one
// entry per clock instead of re-decoding the whole display list
// (parked/offscreen subs never reach the per-line walk).
// El prescan ya ha leído v1/v2/v3 para calcular los límites. Guardarlos junto a
// la entrada evita volver a gastar 9 ciclos BRAM por cada hit de cada scanline.
// Quartus poda automáticamente los bits no usados de las tres palabras.
// {valid,y0[8:0],y1[8:0],rec[8:0],jsub[8:0],v1[31:0],v2[31:0],v3[31:0]}
// P1123: every published entry below tab_len was written valid. The
// per-line path already cached v1/v2/v3 and never rereads its subrecord.
// Omit the constant valid bit and inactive original jsub from physical RAM.
// Unchanged 1024-entry banks and synchronous read/write schedule.
reg  [94:0] ytab [0:2047];
reg  [132:0] tabq;
reg  [10:0] tab_wr, tab_wa, scan_idx;
reg  [10:0] tab_len0, tab_len1;
reg         tab_we;
reg  [132:0] tab_din;
// P793: tab_din is only observed by the table on a registered tab_we.
// Capture the speculative descriptor by state alone; clip/overflow/abort
// continue to qualify tab_we in the original state machine.
// Address is an unpublished payload, like tab_din. Qualification is
// exclusively registered tab_we; speculative addresses on rejected/aborted
// descriptors do not write either table or min/max metadata.
always @(posedge clk) begin
    if (st==PTMW || st==PXW) tab_wa <= tab_wr;
end
always @(posedge clk) begin
    if (st==PTMW) tab_din <= {1'b1, tm_y0_l, tm_y1_l, mrec, jsub, v1, v2, v3};
    else if (st==PXW) tab_din <= {1'b1, y0c, y1c, mrec, jsub, v1, v2, v3};
end

wire [10:0] tab_len = active_bank ? tab_len1 : tab_len0;
// While SCANb evaluates entry N, present N+1 to the synchronous read port.
// Hits leave the scanner for the sprite/tilemap FSM, but the prefetched entry
// remains in tabq and NEXTS resumes directly in SCANb without another bubble.
// Conservative Y-envelope per four ordered prescan entries.
 // Same generation/bank and same read-address pipeline as ytab. A miss
 // excludes the complete group, never reorders a visible sprite. The original
 // 1024 entries per bank remain available; this is separate 512x18 metadata.
 (* ramstyle = "M10K" *) reg [17:0] group_bounds [0:511];
 reg [17:0] groupq;
 reg [8:0] group_min_l, group_max_l;
 wire group_first = tab_wa[1:0]==0;
 wire [8:0] group_min_next = (group_first || tab_din[131:123]<group_min_l) ? tab_din[131:123] : group_min_l;
 wire [8:0] group_max_next = (group_first || tab_din[122:114]>group_max_l) ? tab_din[122:114] : group_max_l;
 wire group_excluded = rl_scan < {1'b0,groupq[17:9]} || rl_scan >= {1'b0,groupq[8:0]};
 wire [10:0] next_group = {scan_idx[10:2]+9'd1,2'd0};
 wire [10:0] tab_ra = (st==SCANb && scan_idx < tab_len)
                   ? (group_excluded ? next_group : scan_idx + 11'd1) : scan_idx;
 always @(posedge clk) begin
     if(tab_we) begin
         group_min_l <= group_min_next;
         group_max_l <= group_max_next;
         group_bounds[{candidate_bank,tab_wa[9:2]}] <= {group_min_next,group_max_next};
     end
     groupq <= group_bounds[{active_bank,tab_ra[9:2]}];
 end
always @(posedge clk) begin
    if( tab_we ) ytab[{candidate_bank,tab_wa[9:0]}] <=
        {tab_din[131:105],tab_din[95:81],tab_din[76:64],
         tab_din[57:48],tab_din[41:32],
         tab_din[30:24],tab_din[22:16],tab_din[5:0]};
    tabq <= {1'b1,ytab[{active_bank,tab_ra[9:0]}][94:68],9'd0,
             ytab[{active_bank,tab_ra[9:0]}][67:53],4'b0,
             ytab[{active_bank,tab_ra[9:0]}][52:40],
             6'b0,ytab[{active_bank,tab_ra[9:0]}][39:30],6'b0,
             ytab[{active_bank,tab_ra[9:0]}][29:20],
             1'b0,ytab[{active_bank,tab_ra[9:0]}][19:13],1'b0,
             ytab[{active_bank,tab_ra[9:0]}][12:6],10'b0,
             ytab[{active_bank,tab_ra[9:0]}][5:0]};
end
assign dbg_tablen = {5'd0, tab_len};
assign snap_bank = prescan_busy ? candidate_bank : active_bank;

reg  signed [11:0] xmn, xmx, ymn, ymx;
reg         mld;             // main record loaded for the current scan hit
reg         scan_cached;     // v1/v2/v3 already came from ytab

// sprite extent -> clamped renderbuffer window [y0c, y1c) (0..448)
wire signed [12:0] yext_hi = {ymx[11],ymx} + $signed({4'd0,ssh});
// With board origin enabled, compose source Y=-19..465. Bias by 19:
 // packed range 0..485 (exclusive limit); still fits original nine bits.
 wire signed [12:0] yclip_bias = pcb_zoom_origin ? 13'sd19 : 13'sd0;
 wire signed [12:0] yclip_limit = pcb_zoom_origin ? 13'sd485 : 13'sd448;
 wire signed [12:0] ylo_bias = $signed({ymn[11],ymn}) + yclip_bias;
 wire signed [12:0] yhi_bias = yext_hi + yclip_bias;
 wire [8:0] y0c = ylo_bias[12] ? 9'd0 : ylo_bias[8:0];
 wire [8:0] y1c = (yhi_bias > yclip_limit) ? yclip_limit[8:0] : yhi_bias[8:0];
 // Test unclipped interval intersection directly. With ylo < upper and
 // yhi > lower, the clipped half-open range is nonempty iff yhi > ylo.
 // The bias and output clamps remain unchanged for the stored descriptor.
 wire signed [12:0] p1050_lo = pcb_zoom_origin ? -13'sd19 : 13'sd0;
 wire signed [12:0] p1050_hi = pcb_zoom_origin ? 13'sd466 : 13'sd448;
 wire signed [12:0] p1050_ymin = {ymn[11],ymn};
 wire yvis = (p1050_ymin < p1050_hi) && (yext_hi > p1050_lo) && (yext_hi > p1050_ymin);
wire               xvis = (xmn < $signed({2'd0,clipw})) && ((xmx + $signed({3'd0,ssw})) > 12'sd0);

// The extent accumulators are candidate-only payload.  Keep them outside the
// abort-wrapped walker control block so prescan_abort does not become a wide
// synchronous-enable input to four arithmetic registers.  If abort coincides
// with PXE1/PYE1 the discarded candidate may receive one final update; it is
// never published, and the next accepted sprite reinitialises all four values
// in the existing SPRE cycle.
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        xmn <= 0; xmx <= 0; ymn <= 0; ymx <= 0;
    end else if( st==SPRE && pre==2'd3 && ssw!=9'd0 && ssh!=9'd0 && prescan_busy ) begin
        xmn <= 12'sd2047; xmx <= -12'sd2048;
        ymn <= 12'sd2047; ymx <= -12'sd2048;
    end else if( st==PXE1 ) begin
        if( xpix_calc < xmn ) xmn <= xpix_calc;
        if( xpix_calc > xmx ) xmx <= xpix_calc;
    end else if( st==PYE1 ) begin
        if( ypix_calc < ymn ) ymn <= ypix_calc;
        if( ypix_calc > ymx ) ymx <= ypix_calc;
    end
end

// tilemap command line range: cury(yy) = yy - (ypos2+gscrolly+19)  (mod 1024, signed)
wire [9:0] tmc0_w   = 10'd0 - (v2[9:0] + gscrolly + 10'd19);
wire signed [11:0] tmc0 = tmc0_w[9] ? $signed({2'b11,tmc0_w}) : $signed({2'b00,tmc0_w});
wire [7:0] tm_ysd   = {1'b0, v3[30:24]} + 8'd1;
wire signed [12:0] tm_hi = {tmc0[11],tmc0} + $signed({5'd0,tm_ysd});
wire signed [12:0] tm_lo_bias = $signed({tmc0[11],tmc0}) + yclip_bias;
wire signed [12:0] tm_hi_bias = tm_hi + yclip_bias;
wire [8:0] tm_y0 = tm_lo_bias[12] ? 9'd0 : tm_lo_bias[8:0];
wire [8:0] tm_y1 = (tm_hi_bias > yclip_limit) ? yclip_limit[8:0] : tm_hi_bias[8:0];
wire tm_vis = (tm_lo_bias < yclip_limit) && (tm_hi_bias > 13'sd0) && ({3'd0,tm_y0} < {3'd0,tm_y1});
reg                tm_vis_l;
reg         [ 8:0] tm_y0_l, tm_y1_l;

// divider cache: dx/dy only depend on ssw/ssh; sprites in a list share tile sizes
reg  [ 8:0] c_ssw, c_ssh;
reg  [20:0] c_dx, c_dy;
reg         c_vld;

// Reciprocal LUT (reemplaza el divisor iterativo de 21 iteraciones ~42 clks/sprite).
// dx=1048576/ssw[7:0], dy=1048576/ssh[7:0]; el divisor efectivo es 8-bit (ssw/ssh[7:0]).
// recip[0]=0x1FFFFF replica el resultado del divisor iterativo con divisor=0.
// Verificado byte-exacto vs el divisor iterativo en scratchpad/tbwalk2 (fb.txt idéntico).
(* ramstyle = "M10K" *) reg [20:0] recip [0:255];
wire [8:0] recip_sw=(xscale + 21'h800) >> 12;
wire [8:0] recip_sh=(yscale + 21'h800) >> 12;
reg [20:0] recip_xq,recip_yq;
// SPRE pre=2 registers sizes and ROM responses on the same edge.
// SPRE pre=3 consumes the response, preserving the original state timing.
always @(posedge clk) begin
    recip_xq <= recip[recip_sw[7:0]];
    recip_yq <= recip[recip_sh[7:0]];
end
initial begin
    recip[0]=21'h1fffff; recip[1]=21'h100000; recip[2]=21'h80000; recip[3]=21'h55555; recip[4]=21'h40000; recip[5]=21'h33333; recip[6]=21'h2aaaa; recip[7]=21'h24924;
    recip[8]=21'h20000; recip[9]=21'h1c71c; recip[10]=21'h19999; recip[11]=21'h1745d; recip[12]=21'h15555; recip[13]=21'h13b13; recip[14]=21'h12492; recip[15]=21'h11111;
    recip[16]=21'h10000; recip[17]=21'h0f0f0; recip[18]=21'h0e38e; recip[19]=21'h0d794; recip[20]=21'h0cccc; recip[21]=21'h0c30c; recip[22]=21'h0ba2e; recip[23]=21'h0b216;
    recip[24]=21'h0aaaa; recip[25]=21'h0a3d7; recip[26]=21'h09d89; recip[27]=21'h097b4; recip[28]=21'h09249; recip[29]=21'h08d3d; recip[30]=21'h08888; recip[31]=21'h08421;
    recip[32]=21'h08000; recip[33]=21'h07c1f; recip[34]=21'h07878; recip[35]=21'h07507; recip[36]=21'h071c7; recip[37]=21'h06eb3; recip[38]=21'h06bca; recip[39]=21'h06906;
    recip[40]=21'h06666; recip[41]=21'h063e7; recip[42]=21'h06186; recip[43]=21'h05f41; recip[44]=21'h05d17; recip[45]=21'h05b05; recip[46]=21'h0590b; recip[47]=21'h05726;
    recip[48]=21'h05555; recip[49]=21'h05397; recip[50]=21'h051eb; recip[51]=21'h05050; recip[52]=21'h04ec4; recip[53]=21'h04d48; recip[54]=21'h04bda; recip[55]=21'h04a79;
    recip[56]=21'h04924; recip[57]=21'h047dc; recip[58]=21'h0469e; recip[59]=21'h0456c; recip[60]=21'h04444; recip[61]=21'h04325; recip[62]=21'h04210; recip[63]=21'h04104;
    recip[64]=21'h04000; recip[65]=21'h03f03; recip[66]=21'h03e0f; recip[67]=21'h03d22; recip[68]=21'h03c3c; recip[69]=21'h03b5c; recip[70]=21'h03a83; recip[71]=21'h039b0;
    recip[72]=21'h038e3; recip[73]=21'h0381c; recip[74]=21'h03759; recip[75]=21'h0369d; recip[76]=21'h035e5; recip[77]=21'h03531; recip[78]=21'h03483; recip[79]=21'h033d9;
    recip[80]=21'h03333; recip[81]=21'h03291; recip[82]=21'h031f3; recip[83]=21'h03159; recip[84]=21'h030c3; recip[85]=21'h03030; recip[86]=21'h02fa0; recip[87]=21'h02f14;
    recip[88]=21'h02e8b; recip[89]=21'h02e05; recip[90]=21'h02d82; recip[91]=21'h02d02; recip[92]=21'h02c85; recip[93]=21'h02c0b; recip[94]=21'h02b93; recip[95]=21'h02b1d;
    recip[96]=21'h02aaa; recip[97]=21'h02a3a; recip[98]=21'h029cb; recip[99]=21'h0295f; recip[100]=21'h028f5; recip[101]=21'h0288d; recip[102]=21'h02828; recip[103]=21'h027c4;
    recip[104]=21'h02762; recip[105]=21'h02702; recip[106]=21'h026a4; recip[107]=21'h02647; recip[108]=21'h025ed; recip[109]=21'h02593; recip[110]=21'h0253c; recip[111]=21'h024e6;
    recip[112]=21'h02492; recip[113]=21'h0243f; recip[114]=21'h023ee; recip[115]=21'h0239e; recip[116]=21'h0234f; recip[117]=21'h02302; recip[118]=21'h022b6; recip[119]=21'h0226b;
    recip[120]=21'h02222; recip[121]=21'h021d9; recip[122]=21'h02192; recip[123]=21'h0214d; recip[124]=21'h02108; recip[125]=21'h020c4; recip[126]=21'h02082; recip[127]=21'h02040;
    recip[128]=21'h02000; recip[129]=21'h01fc0; recip[130]=21'h01f81; recip[131]=21'h01f44; recip[132]=21'h01f07; recip[133]=21'h01ecc; recip[134]=21'h01e91; recip[135]=21'h01e57;
    recip[136]=21'h01e1e; recip[137]=21'h01de5; recip[138]=21'h01dae; recip[139]=21'h01d77; recip[140]=21'h01d41; recip[141]=21'h01d0c; recip[142]=21'h01cd8; recip[143]=21'h01ca4;
    recip[144]=21'h01c71; recip[145]=21'h01c3f; recip[146]=21'h01c0e; recip[147]=21'h01bdd; recip[148]=21'h01bac; recip[149]=21'h01b7d; recip[150]=21'h01b4e; recip[151]=21'h01b20;
    recip[152]=21'h01af2; recip[153]=21'h01ac5; recip[154]=21'h01a98; recip[155]=21'h01a6d; recip[156]=21'h01a41; recip[157]=21'h01a16; recip[158]=21'h019ec; recip[159]=21'h019c2;
    recip[160]=21'h01999; recip[161]=21'h01970; recip[162]=21'h01948; recip[163]=21'h01920; recip[164]=21'h018f9; recip[165]=21'h018d3; recip[166]=21'h018ac; recip[167]=21'h01886;
    recip[168]=21'h01861; recip[169]=21'h0183c; recip[170]=21'h01818; recip[171]=21'h017f4; recip[172]=21'h017d0; recip[173]=21'h017ad; recip[174]=21'h0178a; recip[175]=21'h01767;
    recip[176]=21'h01745; recip[177]=21'h01724; recip[178]=21'h01702; recip[179]=21'h016e1; recip[180]=21'h016c1; recip[181]=21'h016a1; recip[182]=21'h01681; recip[183]=21'h01661;
    recip[184]=21'h01642; recip[185]=21'h01623; recip[186]=21'h01605; recip[187]=21'h015e7; recip[188]=21'h015c9; recip[189]=21'h015ac; recip[190]=21'h0158e; recip[191]=21'h01571;
    recip[192]=21'h01555; recip[193]=21'h01539; recip[194]=21'h0151d; recip[195]=21'h01501; recip[196]=21'h014e5; recip[197]=21'h014ca; recip[198]=21'h014af; recip[199]=21'h01495;
    recip[200]=21'h0147a; recip[201]=21'h01460; recip[202]=21'h01446; recip[203]=21'h0142d; recip[204]=21'h01414; recip[205]=21'h013fb; recip[206]=21'h013e2; recip[207]=21'h013c9;
    recip[208]=21'h013b1; recip[209]=21'h01399; recip[210]=21'h01381; recip[211]=21'h01369; recip[212]=21'h01352; recip[213]=21'h0133a; recip[214]=21'h01323; recip[215]=21'h0130d;
    recip[216]=21'h012f6; recip[217]=21'h012e0; recip[218]=21'h012c9; recip[219]=21'h012b4; recip[220]=21'h0129e; recip[221]=21'h01288; recip[222]=21'h01273; recip[223]=21'h0125e;
    recip[224]=21'h01249; recip[225]=21'h01234; recip[226]=21'h0121f; recip[227]=21'h0120b; recip[228]=21'h011f7; recip[229]=21'h011e2; recip[230]=21'h011cf; recip[231]=21'h011bb;
    recip[232]=21'h011a7; recip[233]=21'h01194; recip[234]=21'h01181; recip[235]=21'h0116e; recip[236]=21'h0115b; recip[237]=21'h01148; recip[238]=21'h01135; recip[239]=21'h01123;
    recip[240]=21'h01111; recip[241]=21'h010fe; recip[242]=21'h010ec; recip[243]=21'h010db; recip[244]=21'h010c9; recip[245]=21'h010b7; recip[246]=21'h010a6; recip[247]=21'h01095;
    recip[248]=21'h01084; recip[249]=21'h01073; recip[250]=21'h01062; recip[251]=21'h01051; recip[252]=21'h01041; recip[253]=21'h01030; recip[254]=21'h01020; recip[255]=21'h01010;
end

wire [3:0] psel = x_index[19:16];
wire [7:0] pix  = rowpx[ {4'hf-psel, 3'd0} +: 8 ];
wire [24:0] x_index2 = xdir ? x_index - {4'd0,dx}
                             : x_index + {4'd0,dx};
wire [3:0] psel2 = x_index2[19:16];
wire [7:0] pix2  = rowpx[ {4'hf-psel2, 3'd0} +: 8 ];
wire signed [11:0] sx2 = sx + 12'sd1;

wire [3:0] c_psel = c_xidx[19:16];
wire [7:0] c_pix = c_rowpx[{4'hf-c_psel,3'd0} +: 8];
// Form the four source positions in parallel.  Basing lanes 2..4 directly on
// c_xidx avoids a four-adder carry chain on the 96 MHz output path.
wire [24:0] c_step1 = c_delta;
wire [24:0] c_step2 = {c_delta[23:0],1'b0};
wire [24:0] c_step4 = {c_delta[22:0],2'b0};
wire [24:0] c_xidx2 = c_xidx+c_step1;
wire [3:0] c_psel2 = c_xidx2[19:16];
wire [7:0] c_pix2 = c_rowpx[{4'hf-c_psel2,3'd0} +: 8];
wire signed [11:0] c_sx2 = c_sx + 12'sd1;
wire [24:0] c_xidx3 = c_xidx+c_step2;
wire [3:0] c_psel3 = c_xidx3[19:16];
wire [7:0] c_pix3 = c_rowpx[{4'hf-c_psel3,3'd0} +: 8];
wire signed [11:0] c_sx3 = c_sx + 12'sd2;
wire [24:0] c_xidx4 = c_xidx+c_delta3;
wire [3:0] c_psel4 = c_xidx4[19:16];
wire [7:0] c_pix4 = c_rowpx[{4'hf-c_psel4,3'd0} +: 8];
wire signed [11:0] c_sx4 = c_sx + 12'sd3;
wire [24:0] c_xidx_next4 = c_xidx+c_step4;

reg [1:0] pre;   // SPRE sub-step
reg [15:0] walk_len;
// DIAG: reparto del coste de la linea entre espera de memoria y escritura de pixeles
reg [15:0] wait_len, emit_len;
assign dbg_live_line   = rl;
assign dbg_live_st     = st;
assign dbg_live_cst    = cst;
assign dbg_live_walk   = walk_len;
assign dbg_live_wait   = wait_len;
assign dbg_live_emit   = emit_len;
assign dbg_live_qcount = q_count;
// A speculative tile request overlaps PIX and is not a stalled cycle.  Count
// only requests which currently stop forward progress.
wire       mem_wait = (map_rd & ~map_ok) |
                      (tile_rd & ~tile_ok & cst==C_FETCH);

`ifdef SIMULATION
reg [15:0] dbg_spr, dbg_tm;
reg [15:0] dbg_m0 = 0;
reg [15:0] dbg_tf = 0;
reg [15:0] dbg_st = 0;
reg [4:0]  st_l;
always @(posedge clk) begin
    st_l <= st;
    if( st != st_l && (st==ROWF || st_l==ROWF || st_l==TFETCH || (st_l==PIX && st!=PIX)) && dbg_st < 16'd2000 ) begin
        dbg_st <= dbg_st + 16'd1;
        $display("[ST] %0d->%0d code=%0d rowin=%0d dy=%0d ssw=%0d cxp=%0d", st_l, st, code, rowin, dy, ssw, cxp);
    end
end
reg [23:0] walk_clks = 0;
always @(posedge clk) begin
    if( st!=IDLE ) walk_clks <= walk_clks + 24'd1;
    if( st==FIN ) begin
        if( walk_clks > 24'd6105 )
            $display("[WKSLOW] line=%0d clks=%0d (budget 6105)", rl, walk_clks);
        walk_clks <= 0;
    end
end
`endif


// P1237: request/prefetch addresses are unpublished payload until their
// unchanged registered request/pending/valid bits publish them. Do not
// distribute the global asynchronous reset to these 46 address payload FFs.
// All original non-reset state predicates and last-write priority remain.
always @(posedge clk) begin
    if( !(prescan_abort && prescan_busy) && !(abort && !prescan_busy) ) begin
        if( !prescan_busy && !start && !prescan_go &&
            !walk_launch && !prescan_launch ) case( cst )
        C_FETCH: begin
            wk_tile_addr <= c_addr;
            if( pf_pending && pf_addr==c_addr &&
                wk_tile_ok && wk_tile_rd && tile_addr_l==pf_addr ) begin
                if( !q_empty && !qh_eol ) begin
                    pf_addr <= qh_addr; wk_tile_addr <= qh_addr;
                end
            end else if( pf_valid && pf_addr==c_addr ) begin
                if( !q_empty && !qh_eol && !wk_tile_rd && !pf_pending ) begin
                    pf_addr <= qh_addr; wk_tile_addr <= qh_addr;
                end
            end
            if( !pf_pending && !(pf_valid && pf_addr==c_addr) &&
                wk_tile_ok && wk_tile_rd && tile_addr_l==c_addr ) begin
                if( !q_empty && !qh_eol ) begin
                    pf_addr <= qh_addr; wk_tile_addr <= qh_addr;
                end
            end
        end
        C_PIX: if( !q_empty && !qh_eol && !pf_pending && !pf_valid &&
                   !wk_tile_rd ) begin
            pf_addr <= qh_addr; wk_tile_addr <= qh_addr;
        end
        default: ;
        endcase
        // Legacy walker payload writes remain later in the priority order.
        if( !(pend_prescan && !prescan_busy && lb_ready) &&
            !(pend_start && prescan_busy) && !(pend_start && lb_ready) ) case( st )
        TFETCH: wk_tile_addr <= cur_tile_addr;
        PIX: if( xx < xs2 && !pf_pending && !pf_valid && !wk_tile_rd ) begin
            pf_addr <= next_col_addr; wk_tile_addr <= next_col_addr;
        end
        PRB: wk_tile_addr <= probe_addr;
        default: ;
        endcase
    end
end

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        st <= IDLE; cst <= C_IDLE; busy <= 0;
        wk_map_rd <= 0; wk_tile_rd <= 0;
        sp_lb_we <= 0; sp_lb_we2 <= 0; sp_lb_we3 <= 0; sp_lb_we4 <= 0;
        sp_lb_alpha <= 0; sp_lb_alpha2 <= 0;
        sp_lb_alpha3 <= 0; sp_lb_alpha4 <= 0;
        pf_pending <= 0; pf_valid <= 0;
        rl<=0; rl_scan<=0; mrec<=0; glen<=0; jsub<=0; sstart<=0; pre<=0;
        xp2adj<=0; yp2adj<=0; xpos_adj_l<=0; xpos_base_l<=0; y_scroll_l<=0; y_adj_l<=0; y_base_l<=0;
        pend_start <= 0;
        c_addr<=0; c_sx<=0; c_ex<=0; c_xidx<=0; c_delta<=0; c_delta3<=0;
        c_pal<=0; c_bpp<=0; c_alpha<=0;
        tg_ln<=0; tg_tileline<=6'd1; tg_scrollx<=0; tg_col<=0; tg_cellx_unflipped<=0; tg_xbase<=0; tg_map_sel<=0;
        lscroll_sel<=0;
        tg_mapq<=0; tg_map_line_addr<=0; tg_map_line_valid<=0; tg_dat<=0;
        tg_tileno<=0; tg_txf<=0; tg_bpp<=0; tg_alpha<=0;
        tg_palbase<=0; tg_srow<=0;
        walk_len <= 0; dbg_kills <= 0; dbg_maxclk <= 0;
        wait_len <= 0; emit_len <= 0; dbg_maxwait <= 0; dbg_maxemit <= 0;
        found_cmd <= 0; saw_record <= 0; saw_sub <= 0;
        saw_div <= 0; saw_yhit <= 0;
        prescan_busy <= 0; prescan_done <= 0; prescan_overflow <= 0;
        prescan_aborted <= 0;
        pend_prescan <= 0; tab_we <= 0;
        tab_wr <= 0; tab_len0 <= 0; tab_len1 <= 0; scan_idx <= 0; mld <= 0;
        scan_cached <= 0; c_vld <= 0;
    end else begin
        // Cut the wide bank-select mux out of every raster datapath.  Inputs
        // already point at the candidate generation on prescan_go and at the
        // active generation on a visible-line start, and stay immutable for
        // the whole operation.
        if( prescan_go || start ) begin
            tmap_regs_latched <= tmap_regs_flat;
            gscroll_latched   <= gscroll_flat;
        end
        if( st==MDEC && w0[24:16]!=9'd0 && !w0[31] ) saw_record <= 1;
        if( st==SDEC && v3[3:2]!=2'd0 && v3[1:0]!=2'd0 ) saw_sub <= 1;  // sprite path
        if( st==XL0 ) saw_div <= 1;                                     // sizes+div ok
        if( st==YCHK && rl_in_row ) saw_yhit <= 1;                      // y intersect
`ifdef SIMULATION
        if( st==YCHK && rl_in_row && !(cxp < $signed({2'd0,clipw}) && p791_xend > 12'sd0) && dbg_m0<16'd40 ) begin
            dbg_m0 <= dbg_m0 + 16'd1;
            $display("[XMISS] line=%0d cxp=%0d ssw=%0d xpos=%0d xpos2=%0d gscrollx=%0d xxacc=%0d xsd2=%0d flx=%b",
                     rl, cxp, ssw, xpos, xpos2, gscrollx, xxacc[23:16], xsd2, flx);
        end
`endif
        if( st==ROWF || (st==TMCHK && tm_yy[9:8]==2'd0
            && {2'd0,tm_yy[7:0]} < ({2'd0,v3[30:24]}+10'd1)) ) found_cmd <= 1;
        prescan_done <= 0;
        // Hold registered valid/data while the renderbuffer performs the
        // second half of an alpha read/modify/write.
        if( lb_ready ) begin
            sp_lb_we <= 0;
            sp_lb_we2 <= 0;
            sp_lb_we3 <= 0;
            sp_lb_we4 <= 0;
        end
        tab_we   <= 0;
        if( pf_pending && wk_tile_ok && wk_tile_rd &&
            tile_addr_l == pf_addr ) begin
            pf_pending <= 0;
            pf_valid   <= 1;
            wk_tile_rd <= 0;
        end
        // restart-per-line: a new start ALWAYS relaunches the walk (bounded to one
        // line); stalled walks must not spill writes into later lines' buffer half.
        if( start ) pend_start <= 1;
        if( prescan_go ) pend_prescan <= 1;
        if( prescan_abort && prescan_busy ) begin
            prescan_busy <= 0;
            prescan_aborted <= 1;
            prescan_done <= 1;
            busy <= 0;
            pend_prescan <= 0;
            st <= IDLE;
            wk_map_rd <= 0;
            wk_tile_rd <= 0;
        end else if( abort && !prescan_busy ) begin
            // A deadline makes the complete raster unpublishable. Stop at the
            // registered tuple boundary; the owner FSMs above retain and drain
            // any outstanding ACK with cancel set, exactly like a restart.
            busy <= 0;
            pend_start <= 0;
            st <= IDLE;
            cst <= C_IDLE;
            wk_map_rd <= 0;
            wk_tile_rd <= 0;
            pf_pending <= 0;
            pf_valid <= 0;
            sp_lb_we <= 0;
            sp_lb_we2 <= 0;
            sp_lb_we3 <= 0;
            sp_lb_we4 <= 0;
        end else begin
        // Ordered renderer consumer.  The FIFO head is the only job allowed to
        // affect the line buffer, so sprite overwrite/alpha and tilemap
        // barriers retain exactly the original display-list order.
        if( !prescan_busy && !start && !prescan_go &&
            !walk_launch && !prescan_launch ) case( cst )
        C_IDLE: if( !q_empty ) begin
            if( qh_eol ) begin
                busy <= 0;
            end else begin
                c_addr  <= qh_addr;
                c_sx    <= qh_sx;
                c_ex    <= qh_ex;
                c_xidx  <= qh_xidx;
                c_delta <= qh_xdir ? (25'd0 - {4'd0,qh_dx}) : {4'd0,qh_dx};
                c_pal   <= qh_pal;
                c_bpp   <= qh_bpp;
                c_alpha <= qh_alpha;
                cst     <= C_FETCH;
            end
        end
        C_FETCH: begin
            // At least one existing C_FETCH edge precedes C_PIX.
            // Compute signed triple independently of the pixel output path.
            c_delta3 <= c_delta + {c_delta[23:0],1'b0};

            // Consume a matching speculative response on its completion
            // cycle, without waiting one extra cycle for pf_valid.
            if( pf_pending && pf_addr==c_addr &&
                wk_tile_ok && wk_tile_rd && tile_addr_l==pf_addr ) begin
                pf_valid <= 0;

                dbg_tile <= {tile_data[15:0],tile_data[31:16]};
                cst <= C_PIX;
                if( !q_empty && !qh_eol ) begin


                    wk_tile_rd   <= 1;
                    pf_pending   <= 1;
                    pf_valid     <= 0;
                end
            end else if( pf_valid && pf_addr==c_addr ) begin
                pf_valid <= 0;

                dbg_tile <= {pf_data[15:0],pf_data[31:16]};
                cst <= C_PIX;
                if( !q_empty && !qh_eol && !wk_tile_rd && !pf_pending ) begin


                    wk_tile_rd   <= 1;
                    pf_pending   <= 1;
                end
            end else if( !pf_pending ) begin
                if( pf_valid ) pf_valid <= 0;
                wk_tile_rd <= 1;
            end
            if( !pf_pending && !(pf_valid && pf_addr==c_addr) &&
                wk_tile_ok && wk_tile_rd && tile_addr_l==c_addr ) begin
                wk_tile_rd <= 0;

                dbg_tile <= {tile_data[15:0],tile_data[31:16]};
                cst <= C_PIX;
                if( !q_empty && !qh_eol ) begin


                    wk_tile_rd   <= 1;
                    pf_pending   <= 1;
                    pf_valid     <= 0;
                end
            end
        end
        C_PIX: begin
            // Prefetch the next ordered Character row, including rows from a
            // later sprite or expanded tilemap command.
            if( !q_empty && !qh_eol && !pf_pending && !pf_valid &&
                !wk_tile_rd ) begin


                wk_tile_rd   <= 1;
                pf_pending   <= 1;
            end
            if( !lb_ready ) begin
                // Hold the complete registered tuple until alpha RMW accepts.
            end else if( c_sx >= c_ex ) begin
                cst <= C_IDLE;
            end else begin
                // P1068: invisible tuple payload can advance even on a
                // transparent or clipped lane.  Only the original sp_lb_we
                // qualifiers publish it; lb_ready and abort guards are unchanged.
                sp_lb_x <= c_sx[9:0];
                sp_lb_alpha <= c_alpha;
                sp_lb_index <= c_alpha ?
                    (c_bpp ? {c_pix[3:0],13'd0}
                           : {c_pal[8],c_pix[0],15'd0}) :
                    ({9'd0,c_pix} | c_pal);
                if( c_pix != 8'd0 ) sp_lb_we <= 1;
                sp_lb_x2 <= c_sx2[9:0];
                sp_lb_alpha2 <= c_alpha;
                sp_lb_index2 <= c_alpha ?
                    (c_bpp ? {c_pix2[3:0],13'd0}
                           : {c_pal[8],c_pix2[0],15'd0}) :
                    ({9'd0,c_pix2} | c_pal);
                if( c_sx2 < c_ex && c_pix2 != 8'd0 ) sp_lb_we2 <= 1;
                sp_lb_x3 <= c_sx3[9:0];
                sp_lb_alpha3 <= c_alpha;
                sp_lb_index3 <= c_alpha ?
                    (c_bpp ? {c_pix3[3:0],13'd0}
                           : {c_pal[8],c_pix3[0],15'd0}) :
                    ({9'd0,c_pix3} | c_pal);
                if( c_sx3 < c_ex && c_pix3 != 8'd0 ) sp_lb_we3 <= 1;
                sp_lb_x4 <= c_sx4[9:0];
                sp_lb_alpha4 <= c_alpha;
                sp_lb_index4 <= c_alpha ?
                    (c_bpp ? {c_pix4[3:0],13'd0}
                           : {c_pal[8],c_pix4[0],15'd0}) :
                    ({9'd0,c_pix4} | c_pal);
                if( c_sx4 < c_ex && c_pix4 != 8'd0 ) sp_lb_we4 <= 1;
                c_xidx <= c_xidx_next4;
                c_sx <= c_sx + 12'sd4;
            end
        end
        default: cst <= C_IDLE;
        endcase

        if( busy ) walk_len <= walk_len + 16'd1;
        // DIAG (KILLDIAG): dbg_maxclk = MAX clks de un walk por-linea visible por frame.
        // Con truncado activo satura ~=budget(6105) si alguna linea desborda.
        if( busy && !prescan_busy && walk_len > dbg_maxclk ) dbg_maxclk <= walk_len;
        // DIAG: descomposicion del coste de la linea. maxclk dice QUE nos pasamos,
        // pero no EN QUE. Estos dos contadores parten el walk en sus dos mitades:
        //   wait_len = ciclos PARADO esperando a la SDRAM (arreglo = memoria)
        //   emit_len = ciclos con al menos una escritura en el line buffer.
        //              Sprite y tilemap pueden emitir cuatro píxeles adyacentes
        //              por ciclo usando cuatro bancos independientes.
        // Lo que domine decide la siguiente optimizacion.
        if( busy ) begin
            if( mem_wait ) wait_len <= wait_len + 16'd1;
            if( (lb_we || lb_we2 || lb_we3 || lb_we4) && lb_ready )
                emit_len <= emit_len + 16'd1;
        end
        if( busy && !prescan_busy ) begin
            if( wait_len > dbg_maxwait ) dbg_maxwait <= wait_len;
            if( emit_len > dbg_maxemit ) dbg_maxemit <= emit_len;
        end
        // DIAG previo (desactivado): contaba lecturas char NO-CERO por frame
        // -> char RAM tiene datos (bug de decode/dirección). Se incrementa en TFETCH.
        if( pend_prescan && !prescan_busy && lb_ready ) begin
            // new snapshot: rebuild the extent table (full list walk, no draw).
            // Runs right after the vblank copy, before any visible line start.
            dbg_kills  <= 0;   // kills POR FRAME (reset al empezar el prescan de cada frame)
            dbg_maxclk <= 0;   // maxclk por-línea POR FRAME
            dbg_maxwait<= 0;   // idem para el reparto espera/escritura
            dbg_maxemit<= 0;
            pend_prescan <= 0;
            pend_start <= 0;             // drop a stale line start (vblank lines)
            walk_len <= 0; wait_len <= 0; emit_len <= 0;
            prescan_busy <= 1;
            tab_wr <= 0;
            prescan_overflow <= 0;
            prescan_aborted <= 0;
            mrec <= 0;
            busy <= 1;
            wk_map_rd <= 0; wk_tile_rd <= 0;
            pf_pending <= 0; pf_valid <= 0;
            cst <= C_IDLE;
            st   <= M0;
        end else if( pend_start && prescan_busy ) begin
            pend_start <= 0;             // never kill the prescan (vblank only)
            // NOTE: no cuenta como kill; drops de prescan se miden aparte (game.v slk)
        end else if( pend_start && lb_ready ) begin
            if( busy ) dbg_kills <= dbg_kills + 16'd1;   // truncated walk (overrun)
            pend_start <= 0;
            walk_len <= 0; wait_len <= 0; emit_len <= 0;
            rl   <= line;
            rl_scan <= scan_y_next;
            scan_idx <= 0;
            mld  <= 0;
            scan_cached <= 0;
            busy <= 1;
            wk_map_rd <= 0; wk_tile_rd <= 0;
            pf_pending <= 0; pf_valid <= 0;
            cst <= C_IDLE;
            st <= SCAN;
`ifdef SIMULATION
            dbg_spr <= 0; dbg_tm <= 0;
`endif
        end else
        case( st )
        IDLE: ;
        // ---------------- main record (BRAM snapshot, 3 parallel lanes on one record address)
        M0: begin
            snap_addr <= { mrec, 2'd0 };
            st <= M0b;
        end
        M0b: st <= M0c;
        M0c: begin
            w0 <= snap_word0;
            if( mrec==9'd0 ) dbg_w0 <= snap_word0;
            if( snap_word0[31] ) st <= FIN;
            else begin
                w1       <= snap_word1;
                whichbpp <= snap_word2[30];
                whichpal <= snap_word2[29];
                gxf      <= snap_word2[28];
                gyf      <= snap_word2[27];
                galpha   <= snap_word2[26];
                gbpp     <= snap_word2[25];
                gpal     <= snap_word2[24:16];
                st <= MDEC;
            end
`ifdef SIMULATION
            if( dbg_m0 < 16'd40 && mrec==9'd0 ) begin
                dbg_m0 <= dbg_m0 + 16'd1;
                $display("[WKM0] line=%0d w0=%08x", rl, snap_word0);
            end
`endif
        end
        MDEC: begin
            gsel   <= w0[30:28];
            glen   <= w0[24:16];
            sstart <= { 4'd0, w0[14:4] };  // ARENA record index (rewritten by the copy)
            xpos   <= w1[25:16];
            ypos   <= w1[9:0];
            if( prescan_busy ) begin
                jsub <= 0;
                st   <= (w0[24:16]==9'd0) ? NEXTS : S0;
            end else begin
                // The only non-prescan path to MDEC is a SCANb hit which
                // loaded the full descriptor into v1/v2/v3 and scan_cached.
                mld <= 1;
                gscrollx <= gs_w0[25:16];
                gscrolly <= gs_w0[9:0];
                scan_cached <= 0;
                st <= SDEC;
            end
        end
        // ---------------- per-line scan of the prescan table
        SCAN: st <= SCANb;                 // initial 1-clk BRAM warm-up
        SCANb: begin
            if( scan_idx >= tab_len ) st <= FIN;
            else begin
                scan_idx <= tab_ra;
                if( !group_excluded && tabq[132] && {1'd0,tabq[131:123]} <= rl_scan && rl_scan < {1'd0,tabq[122:114]} ) begin
                    v1 <= tabq[95:64];
                    v2 <= tabq[63:32];
                    v3 <= tabq[31:0];
                    if( mld && mrec == tabq[113:105] ) begin
                        st   <= SDEC;      // record context and descriptor cached
                    end else begin
                        mrec <= tabq[113:105];
                        scan_cached <= 1;
                        st   <= M0;
                    end
                end
                // On a miss, remain in SCANb: tabq already receives the next
                // entry at this edge. A hit resumes here through NEXTS.
            end
        end
        // ---------------- sub record
        // Sub-records live in the bank-local coherent BRAM arena.  The copy
        // packs it downward from word 0x1000 and rewrites sstart; the separate
        // bank bit is added by jtcps3_game.
        S0: begin
            gscrollx <= gs_sel[25:16];
            gscrolly <= gs_sel[9:0];
            snap_addr <= { sstart[10:0]+{2'd0,jsub}, 2'd0 };
            st <= S0b;
        end
        S0b: st <= S0c;
        S0c: begin
            v1 <= snap_word0;
            v2 <= snap_word1;
            v3 <= snap_word2;
            if( mrec==9'd0 && jsub==9'd0 ) dbg_v3 <= snap_word2;
            st <= SDEC;
`ifdef SIMULATION
            if( dbg_m0 < 16'd40 ) $display("[WKS2] line=%0d jsub=%0d v3=%08x", rl, jsub, snap_word2);
`endif
        end
        SDEC: begin
            if( v3[3:2]==2'd0 ) st <= NEXTS;              // ysize2==0: skip
            else if( v3[1:0]==2'd0 ) st <= TMCHK;         // tilemap command
            else begin                                    // sprite
                tileno  <= v1[31:17];
                flx     <= v1[12] ^ gxf;
                fly     <= v1[11] ^ gyf;
                palbase <= (whichbpp ? gbpp : v1[9]) ?
                           { 2'd0, (whichpal ? gpal : v1[8:0]), 6'd0 } :
                           {       (whichpal ? gpal : v1[8:0]), 8'd0 };
                spr_bpp   <= whichbpp ? gbpp : v1[9];
                spr_alpha <= galpha | v1[10];
                xpos2   <= v2[25:16];
                ypos2   <= v2[9:0];
                xsd2    <= {1'b0,v3[22:16]} + 8'd1;
                ysd2    <= {1'b0,v3[30:24]} + 8'd1;
                xs2     <= tt_x - 4'd1;
                ys2     <= tt_y - 4'd1;
                pre     <= 0;
                st      <= SPRE;
            end
        end
        // ---------------- tilemap command
        TMCHK: begin
            if( prescan_busy ) begin
                // Seal the computed range before PTMW.  This removes the
                // range arithmetic from the table write-enable cone while
                // retaining the existing one-state-per-cycle schedule.
                tm_vis_l <= tm_vis;
                tm_y0_l  <= tm_y0;
                tm_y1_l  <= tm_y1;
                st <= PTMW;
            end
`ifdef CPS3_NOTMAP
            else if( 1'b0 ) begin
`else
            else if( tm_yy[9:8]==2'd0 && {2'd0,tm_yy[7:0]} < ({2'd0,v3[30:24]}+10'd1) ) begin
`endif
                tm_num  <= v3[5:4];
                st      <= TGEO;
`ifdef SIMULATION
                dbg_tm <= dbg_tm + 16'd1;
`endif
            end else begin
                st <= NEXTS;
            end
        end
        PTMW: begin
            if( tm_vis_l && tab_wr != 11'h3ff ) begin
                tab_we  <= 1;
                tab_wr  <= tab_wr + 11'd1;
            end else if( tm_vis_l ) prescan_overflow <= 1;
            st <= NEXTS;
        end
        // ---------------- prescan sprite extent (columns then rows)
        PXE1: begin
            if( xx == xs2[3:0] ) st <= PYE1;
            else begin
                xx    <= xx + 4'd1;
                xxacc <= xxacc + xinc;
            end
        end
        PYE1: begin
            if( yy == ys2[3:0] ) st <= PXW;
            else begin
                yy    <= yy + 4'd1;
                yyacc <= yyacc + yinc;
            end
        end
        PXW: begin
            if( xvis && yvis && tab_wr != 11'h3ff ) begin
                tab_we  <= 1;
                tab_wr  <= tab_wr + 11'd1;
            end else if( xvis && yvis ) prescan_overflow <= 1;
            st <= NEXTS;
        end
        QEOL: if( !q_full ) st <= IDLE;
        // Expand a tilemap command into ordinary ordered row jobs.  Map
        // descriptors are fetched four at a time; the common consumer owns
        // Character fetch, alpha and pixel emission.
        TGEO: begin
            if( !tg_enable ) st <= NEXTS;
            else begin
                tg_ln <= tg_gflipy
                       ? (~((rl+(tm_reg0[15:0]+16'd4))&10'h3ff))&10'h3ff
                       :  ((rl+(tm_reg0[15:0]+16'd4))&10'h3ff);
                tg_tileline <= tg_tileline_next;
                tg_scrollx <= tm_reg0[31:16];
                tg_cellx_unflipped <= tm_reg0[25:20];
                tg_col <= 0;
                tg_map_line_valid <= 0;
                st <= tg_linescroll ? TLSA : TMAPA;
            end
        end
        TLSA: begin
            lscroll_sel <= tg_line_woff[1:0];
            st <= TLSB;
        end
        TLSB: begin
            tg_scrollx <= tg_scrollx_next;
            tg_cellx_unflipped <= tg_scrollx_next[9:4];
            st <= TMAPA;
        end
        TMAPA: begin
            tg_xbase <= $signed({1'b0,tg_col,4'd0})
                       - $signed({8'd0,tg_scrollx[3:0]});
            tg_map_sel <= tg_map_woff[1:0];
            if( tg_map_line_valid && tg_map_line_addr==tg_cur_map_addr ) begin
                tg_dat <= tg_hit_word;
                st <= TDEC;
            end else begin
                wk_map_addr <= tg_cur_map_addr;
                wk_map_rd <= 1;
                st <= TMAPB;
            end
        end
        TMAPB: if( wk_map_ok ) begin
            wk_map_rd <= 0;
            tg_mapq <= map_data;
            tg_map_line_addr <= wk_map_addr;
            tg_map_line_valid <= 1;
            tg_dat <= tg_rsp_word;
            st <= TDEC;
        end
        TDEC: begin
            tg_tileno <= tg_dat[31:17];
            tg_txf <= tg_dat[12] ^ tg_xfmask[0];
            tg_bpp <= tg_dat[9];
            tg_alpha <= tg_dat[10];
            tg_palbase <= tg_dat[9] ? {2'd0,tg_dat[8:0],6'd0}
                                      : {tg_dat[8:0],8'd0};
            tg_srow <= tg_dat[11] ? ~tg_subline : tg_subline;
            st <= TQPUT;
        end
        TQPUT: if( !tg_visible || !q_full ) begin
            if( tg_col==tg_lastcol ) st <= NEXTS;
            else begin
                tg_col <= tg_col + 6'd1;
                tg_cellx_unflipped <= tg_cellx_unflipped + 6'd1;
                st <= TMAPA;
            end
        end
        // ---------------- sprite: derived sizes then divider
        SPRE: begin
            pre <= pre + 2'd1;
            case( pre )
            2'd0: begin
                y_scroll_l <= 10'd1006 - gscrolly;
                p713_xpre <= p713_pre_hi(xsd2,xs2);
                p713_ypre <= p713_pre_hi(ysd2,ys2);
                xinc <= xs2==4'd0 ? {xsd2,16'd0}      :
                        xs2==4'd1 ? {1'b0,xsd2,15'd0} :
                        xs2==4'd3 ? {2'd0,xsd2,14'd0} : {3'd0,xsd2,13'd0};
                yinc <= ys2==4'd0 ? {ysd2,16'd0}      :
                        ys2==4'd1 ? {1'b0,ysd2,15'd0} :
                        ys2==4'd3 ? {2'd0,ysd2,14'd0} : {3'd0,ysd2,13'd0};
            end
            2'd1: begin
                // xscale = xinc/16, round up to avoid holes when fractional
                // MAME: if (xscale & 0xffff) xscale += 65536/16 -> check xinc[19:4]
                xscale <= |xinc[19:4] ? xinc[23:4] + 21'd4096 : xinc[23:4];
                yscale <= |yinc[19:4] ? yinc[23:4] + 21'd4096 : yinc[23:4];
                // Split the former xs2/ys2 -> multiplier -> position-adder
                // path at an existing SPRE cycle.  XL0/PXE1/PYE1 do not use
                // these values until two cycles later, so this is latency-free.
                xp2adj <= xp2adj_calc;
                yp2adj <= yp2adj_calc;
            end
            2'd2: begin
                ssw <= (xscale + 21'h800) >> 12;
                ssh <= (yscale + 21'h800) >> 12;
                y_adj_l <= ypos + yp2adj[9:0];
                xpos_adj_l <= $signed({3'd0,xpos})
                            + $signed({xp2adj[11],xp2adj});
            end
            2'd3: begin
                // xpos/xp2adj/gscroll are immutable for the complete tile
                // grid.  Fold their shared sum over the existing pre=2/3
                // setup cycles, leaving XL0 only the per-column xxacc add.
                // Addition remains exact modulo the 13-bit coordinate domain.
                y_base_l <= y_scroll_l - y_adj_l;
                xpos_base_l <= xpos_adj_l
                             + $signed({3'd0,gscrollx}) + 13'sd1;
                if( ssw==9'd0 || ssh==9'd0 ) st <= NEXTS;
                else if( prescan_busy ) begin
                    // extent pass only: no divider, no draw
                    xx <= 0; xxacc <= 0; yy <= 0; yyacc <= 0;
                    st <= PXE1;
                end else begin
                    // LUT del divisor: dx=1048576/ssw[7:0], dy=1048576/ssh[7:0]
                    // (reemplaza los ~42 clks del divisor iterativo por lookup).
                    dx <= recip_xq; dy <= recip_yq;
                    xx <= 0; xxacc <= 0; code_x <= tileno;
                    st <= XL0;
                end
            end
            endcase
        end
        DIVRUN: begin
            if( div_cnt==5'd0 ) begin
                if( div_dy ) begin
                    dy <= div_q;
                    div_q <= 0; div_rem <= 30'd1048576;
                    div_dy <= 0;
                    div_cnt <= 5'd21;
                end else begin
                    dx <= div_q;
                    xx <= 0; xxacc <= 0; code_x <= tileno;
                    c_ssw <= ssw; c_ssh <= ssh;
                    c_dx  <= div_q; c_dy <= dy;
                    c_vld <= 1;
                    st <= XL0;
                end
            end else begin
                div_cnt <= div_cnt - 5'd1;
                if( div_rem >= ({22'd0,divisor} << (div_cnt-5'd1)) ) begin
                    div_rem <= div_rem - ({22'd0,divisor} << (div_cnt-5'd1));
                    div_q   <= div_q | (21'd1 << (div_cnt-5'd1));
                end
            end
        end
        // ---------------- sprite tile-grid loops
        XL0: begin
            cxp   <= xpix_calc;
            yy    <= 0; yyacc <= 0; code <= code_x;
            st    <= YL0;
        end
        YL0: begin
            cyp <= ypix_calc;
            p793_lclip_q <= lclip;
            p793_sswm1_q <= {21'd0,ssw} - 30'd1;
            p791_xend <= cxp + $signed({3'd0,ssw});
            p791_ssh_minus_one <= ssh - 9'd1;
            st  <= YCHK;
        end
        YCHK: begin
            // The sprite geometry is stable for the complete YCHK/ROWF/QROW
            // sequence.  Capture both DSP products here so ROWF only contains
            // the final 25-bit add/subtract before sealing the queued job.
            // Capture on every YCHK visit to keep the multiplier registers'
            // clock enables independent from the wide visibility predicate.
            clipmul_l <= clipmul[24:0];
            xbase_f_l <= xbase_f[24:0];
            if( rl_in_row && cxp < $signed({2'd0,clipw}) && p791_xend > 12'sd0 ) begin
                rowin       <= rowin_calc;
                yrow_eff_l  <= fly ? (p791_ssh_minus_one - rowin_calc) : rowin_calc;
                st    <= ROWF;
`ifdef SIMULATION
                dbg_spr <= dbg_spr + 16'd1;
`endif
            end else if( yy == ys2[3:0] ) st <= NEXTX;
            else begin
                yy    <= yy + 4'd1;
                yyacc <= yyacc + yinc;
                code  <= code + 15'd1;
                st    <= YL0;
            end
        end
        ROWF: begin
            srow <= yidx_mul[24:16] > 9'd15 ? 4'd15 : yidx_mul[19:16];
            // Consume the products sealed in YCHK.  Truncating both operands
            // before this subtraction preserves the original modulo-2^25
            // result exactly, while removing both DSPs from this path.
            xidx_start_l <= flx ? (xbase_f_l - clipmul_l) : clipmul_l;
            st   <= QROW;
        end
        QROW: if( !q_full ) begin
            if( yy == ys2[3:0] ) st <= NEXTX;
            else begin
                yy    <= yy + 4'd1;
                yyacc <= yyacc + yinc;
                code  <= code + 15'd1;
                st    <= YL0;
            end
        end
        TFETCH: begin

            if( pf_valid && pf_addr == cur_tile_addr ) begin
                pf_valid <= 0;
                rowpx <= {
                    pf_data[ 15:  0], pf_data[ 31: 16],
                    pf_data[ 47: 32], pf_data[ 63: 48],
                    pf_data[ 79: 64], pf_data[ 95: 80],
                    pf_data[111: 96], pf_data[127:112]
                };
                dbg_tile <= {pf_data[15:0],pf_data[31:16]};
                sx      <= cxp[11] ? 12'sd0 : cxp;
                ex      <= p791_xend > $signed({2'd0,clipw}) ? $signed({2'd0,clipw})
                         : p791_xend;
                x_index <= xidx_start;
                xdir    <= flx;
                st      <= PIX;
            end else if( !pf_pending ) begin
                if( pf_valid ) pf_valid <= 0;
                wk_tile_rd <= 1;
            end
            if( !pf_pending && !(pf_valid &&
                pf_addr == cur_tile_addr) &&
                wk_tile_ok && wk_tile_rd &&
                tile_addr_l == cur_tile_addr ) begin
                wk_tile_rd <= 0;
                // The wide lane stores each pair of SDRAM halfwords in arrival
                // order ({second,first}); the old 32-bit ENDIAN path exposed
                // {first,second}. Swap halfwords (not bytes) and keep word 0 MSB.
                rowpx <= {
                    tile_data[ 15:  0], tile_data[ 31: 16],
                    tile_data[ 47: 32], tile_data[ 63: 48],
                    tile_data[ 79: 64], tile_data[ 95: 80],
                    tile_data[111: 96], tile_data[127:112]
                };
                dbg_tile <= {tile_data[15:0],tile_data[31:16]};
                sx      <= cxp[11] ? 12'sd0 : cxp;
                ex      <= p791_xend > $signed({2'd0,clipw}) ? $signed({2'd0,clipw})
                         : p791_xend;
                x_index <= xidx_start;
                xdir    <= flx;
                st      <= PIX;
`ifdef SIMULATION
                if( dbg_tf<16'd40 ) begin
                    dbg_tf <= dbg_tf + 16'd1;
                    $display("[TFET128] code=%0d srow=%0d addr=%07x", code, srow, {wk_tile_addr,4'b0});
                end
`endif
            end
        end
        PIX: begin
            // The next horizontal tile uses the same source row and its code
            // is exactly one complete column (ys2+1 tiles) after this one.
            // Fetch it while the two-pixel raster loop is using rowpx.
            if( xx < xs2 && !pf_pending && !pf_valid && !wk_tile_rd ) begin


                wk_tile_rd  <= 1;
                pf_pending  <= 1;
            end
`ifdef SIMULATION
            if( dbg_tf<16'd80 && sx < ex ) begin
                dbg_tf <= dbg_tf + 16'd1;
                $display("[PIXD] sx=%0d ex=%0d psel=%0d pix=%02x xidx=%0d xdir=%b rowpx_hi=%08x", sx, ex, psel, pix, x_index[24:16], xdir, rowpx[127:96]);
            end
`endif
            if( !lb_ready ) begin
                // Keep the complete registered pair and all raster indices
                // stable until the renderbuffer accepts it.
            end else if( sx >= ex ) begin
                if( yy == ys2[3:0] ) st <= NEXTX;
                else begin
                    yy    <= yy + 4'd1;
                    yyacc <= yyacc + yinc;
                    code  <= code + 15'd1;
                    st    <= YL0;
                end
            end else begin
                if( pix != 8'd0 ) begin
                    sp_lb_x     <= sx[9:0];
                    sp_lb_we    <= 1;
                    sp_lb_alpha <= spr_alpha;
                    sp_lb_index <= spr_alpha ?
                        (spr_bpp ? {pix[3:0],13'd0}
                                 : {palbase[8],pix[0],15'd0}) :
                        ({9'd0,pix} | palbase);
                end
                if( sx2 < ex ) begin
                    if( pix2 != 8'd0 ) begin
                        sp_lb_x2     <= sx2[9:0];
                        sp_lb_we2    <= 1;
                        sp_lb_alpha2 <= spr_alpha;
                        sp_lb_index2 <= spr_alpha ?
                            (spr_bpp ? {pix2[3:0],13'd0}
                                     : {palbase[8],pix2[0],15'd0}) :
                            ({9'd0,pix2} | palbase);
                    end
                    x_index <= xdir ? x_index2 - {4'd0,dx}
                                    : x_index2 + {4'd0,dx};
                    sx <= sx + 12'sd2;
                end else begin
                    x_index <= x_index2;
                    sx <= sx2;
                end
            end
        end
        NEXTX: begin
            if( xx == xs2[3:0] ) st <= NEXTS;
            else begin
                xx    <= xx + 4'd1;
                xxacc <= xxacc + xinc;
                code_x<= code_x + {11'd0,ys2} + 15'd1;
                st    <= XL0;
            end
        end
        NEXTS: begin
            if( !prescan_busy ) st <= SCANb;   // next ytab entry was prefetched
            else if( glen==9'd0 || jsub + 9'd1 >= glen ) begin
                mrec <= mrec + 9'd1;
                st   <= (mrec == 9'd511) ? FIN : M0;
            end else begin
                jsub <= jsub + 9'd1;
                st   <= S0;
            end
        end
        FIN: begin
            if( prescan_busy ) begin
                prescan_busy <= 0;
                if( candidate_bank ) tab_len1 <= tab_wr;
                else                 tab_len0 <= tab_wr;
                prescan_done <= 1;
                busy <= 0;
                st <= IDLE;
`ifdef SIMULATION
                $display("[PRESCAN] entradas=%0d", tab_wr);
`endif
            end else begin
                // Completion is ordered with the pixel jobs.  The consumer
                // drops busy only when it retires this explicit end token.
                st <= QEOL;
            end
`ifdef SIMULATION
            if( dbg_spr!=0 || dbg_tm!=0 )
                $display("[RBW] line=%0d sprite_rows=%0d tilemap_lines=%0d", rl, dbg_spr, dbg_tm);
`endif
        end
        PRB: begin

            wk_tile_rd   <= 1;
            if( wk_tile_ok && wk_tile_rd ) begin
                wk_tile_rd <= 0;
                dbg_probe  <= tile_data;
                busy <= 0;
                st   <= IDLE;
            end
        end
        default: st <= IDLE;
        endcase
        end
    end
end

endmodule

module p292_descriptor_ram #(parameter W=114, AW=4)(
 input wire clk,wr,input wire [AW-1:0] wr_addr,rd_addr,
 input wire [W-1:0] data_in,output wire [W-1:0] head
);
 (* ramstyle="M10K, no_rw_check" *) reg [W-1:0] mem[0:(1<<AW)-1];
 reg [W-1:0] mem_q,bypass_q;
 reg bypass;
 always @(posedge clk) begin
  if(wr)mem[wr_addr]<=data_in;
  mem_q<=mem[rd_addr];
  bypass<=wr&&wr_addr==rd_addr;
  // P740: only the registered collision bit qualifies this captured payload.
  // Avoid routing the late write/flush/address predicate to every payload FF.
  bypass_q<=data_in;
 end
 assign head=bypass?bypass_q:mem_q;
endmodule
