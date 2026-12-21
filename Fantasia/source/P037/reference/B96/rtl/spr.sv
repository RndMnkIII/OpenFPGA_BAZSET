// spr.sv — Kaneko VU-002 sprite system (kaneko_spr.cpp), Fantasia config:
//   512 sprites, 16x16x4bpp, colbase 0x100, offsets (0,-0x40), all sprite
//   priorities above tiles; sprite-vs-sprite: last-in-RAM on top.
// See header comment of previous revision for the MAME math; this file is the
// cleaned implementation.
module spr
  import fantasia_pkg::*;
(
    input  logic clk,
    input  logic reset,
    input  logic bootleg_mode,
    input  logic [13:0] sprite_code_mask,

    input  logic [10:0] cpu_addr,
    input  logic        cpu_wr,
    input  logic [15:0] cpu_dout,
    input  logic [1:0]  cpu_be,
    output logic [15:0] cpu_din,

    input  logic [4:0]  r_addr,
    input  logic        r_wr,
    input  logic [15:0] r_dout,
    input  logic [1:0]  r_be,
    output logic [15:0] r_din,

    output logic [22:0] mr_addr,
    output logic        mr_req,
    input  logic        mr_ack,
    input  logic [15:0] mr_q,

    input  logic        prep_go,
    input  logic [8:0]  prep_line,
    input  logic        prep_frame_start,
    output logic        prep_busy,
    // Assert shortly before the next sprite-ROM fetch so the shared SDRAM
    // arbiter does not launch a lower-priority transaction that cannot retire
    // before the raster deadline. Existing in-flight transactions are never
    // preempted; this is only a guard on starting new work.
    output logic        mem_reserve,
    output logic [22:0] row_addr,
    output logic        row_req,
    input  logic        row_busy,
    input  logic        row_valid,
    input  logic [15:0] row_q,
    input  logic        row_done,
    input  logic        ce_pix,
    input  logic [7:0]  disp_x,
    input  logic [8:0]  disp_y,
    input  logic        disp_start,
    output logic [10:0] slb_q,         // {valid, color[5:0], pen[3:0]}
    output logic hist_mem_rd,hist_mem_wr,
    output logic [28:0] hist_mem_addr,
    output logic [7:0] hist_mem_count,
    output logic [63:0] hist_mem_wdata,
    input logic hist_mem_busy,hist_mem_rvalid,
    input logic [63:0] hist_mem_rdata,
    output logic [63:0] debug_bus
);

  // ---------------- storage ----------------
  // byte-lane split for block-RAM inference (part-select writes on word
  // arrays synthesize to registers); suffix h/l = high/low byte
  logic [7:0] bank0h [0:511], bank0l [0:511], bank1h [0:511], bank1l [0:511];
  logic [7:0] bank2h [0:511], bank2l [0:511], bank3h [0:511], bank3l [0:511];
  logic [15:0] regs  [0:15];
  logic        g_flipx, g_flipy, keep_sprites;
  initial begin
    for (int i = 0; i < 512; i++) begin
      bank0h[i] = 0; bank0l[i] = 0; bank1h[i] = 0; bank1l[i] = 0;
      bank2h[i] = 0; bank2l[i] = 0; bank3h[i] = 0; bank3l[i] = 0;
    end
    for (int i = 0; i < 16; i++) regs[i] = 0;
  end

  always_ff @(posedge clk) begin
    if (reset) begin
      g_flipx      <= 1'b0;
      g_flipy      <= 1'b0;
      keep_sprites <= 1'b0;
    end else begin
    if (cpu_wr) begin
      unique case (cpu_addr[1:0])
        2'd0: begin
          if (cpu_be[1]) bank0h[cpu_addr[10:2]] <= cpu_dout[15:8];
          if (cpu_be[0]) bank0l[cpu_addr[10:2]] <= cpu_dout[7:0];
        end
        2'd1: begin
          if (cpu_be[1]) bank1h[cpu_addr[10:2]] <= cpu_dout[15:8];
          if (cpu_be[0]) bank1l[cpu_addr[10:2]] <= cpu_dout[7:0];
        end
        2'd2: begin
          if (cpu_be[1]) bank2h[cpu_addr[10:2]] <= cpu_dout[15:8];
          if (cpu_be[0]) bank2l[cpu_addr[10:2]] <= cpu_dout[7:0];
        end
        default: begin
          if (cpu_be[1]) bank3h[cpu_addr[10:2]] <= cpu_dout[15:8];
          if (cpu_be[0]) bank3l[cpu_addr[10:2]] <= cpu_dout[7:0];
        end
      endcase
    end
    if (r_wr) begin
      if (r_be[1]) regs[r_addr[3:0]][15:8] <= r_dout[15:8];
      if (r_be[0]) regs[r_addr[3:0]][7:0]  <= r_dout[7:0];
      if (r_addr == 5'd0 && r_be[0]) begin
        g_flipy      <=  r_dout[0];
        g_flipx      <=  r_dout[1];
        keep_sprites <= ~r_dout[2];
      end
    end
    end
  end

  logic [15:0] rb0, rb1, rb2, rb3;
  always_ff @(posedge clk) begin
    rb0 <= {bank0h[cpu_addr[10:2]], bank0l[cpu_addr[10:2]]};
    rb1 <= {bank1h[cpu_addr[10:2]], bank1l[cpu_addr[10:2]]};
    rb2 <= {bank2h[cpu_addr[10:2]], bank2l[cpu_addr[10:2]]};
    rb3 <= {bank3h[cpu_addr[10:2]], bank3l[cpu_addr[10:2]]};
  end
  always_comb begin
    unique case (cpu_addr[1:0])
      2'd0:    cpu_din = rb0;
      2'd1:    cpu_din = rb1;
      2'd2:    cpu_din = rb2;
      default: cpu_din = rb3;
    endcase
  end
  assign r_din = regs[r_addr[3:0]];

  // ---------------- effective sprite list ----------------
  typedef struct packed {
    logic [9:0] sx, sy;    // MAME final positions are -512..511; store as 10-bit
    logic [13:0] code;
    logic [5:0]  color;
    logic        fx, fy;
  } eff_t;
  (* ramstyle = "M10K" *) eff_t list [0:511];
  eff_t scan_item;
  localparam int LINE_MAX = 512;
  // Once-per-frame active-object index, avoiding a 512-entry walk per line.
  // Single synchronous head/count RAM, with per-line epoch-valid bits.
  // [18:9] is the exact accepted count (0..512); [8:0] is last slot.
  (* ramstyle = "M10K, no_rw_check" *) logic [18:0] line_meta_ram [0:255];
  logic [223:0] line_meta_valid;
  logic [7:0] line_meta_rd_addr;
  logic [18:0] line_meta_rd_q, line_meta_bypass_q;
  logic line_meta_valid_q, line_meta_bypass;
  logic [18:0] line_meta_effective;
  wire [9:0] line_meta_count = line_meta_valid_q ? line_meta_effective[18:9] : 10'd0;
  wire [8:0] line_meta_head = line_meta_effective[8:0];
  logic line_meta_write, line_meta_clear;
  logic [18:0] line_meta_write_data;
  assign line_meta_effective = line_meta_bypass ? line_meta_bypass_q : line_meta_rd_q;
  // Legacy observation port only. No renderer logic reads this array.
  `ifndef SYNTHESIS
    wire [9:0] line_count [0:223];
    genvar ml;
    generate
    for (ml=0; ml<224; ml=ml+1) begin : sim_line_count
      assign line_count[ml] = line_meta_valid[ml] ? line_meta_ram[ml][18:9] : 10'd0;
    end
    endgenerate
  `endif
  // One node for each descriptor row; a line head identifies the newest
  // accepted descriptor. Each node stores only the preceding descriptor slot.
  // The row nibble is recovered from line_r - descriptor.sy at S_SCAN2.
  // line_count is the exact accepted count of up to 512 entries and guards the chain tail.
  (* ramstyle = "M10K" *) logic [8:0] line_list [0:8191];

  logic first_node;
  logic [8:0] next_slot_r;
  // Registered line-index RAM write port. Keeping the computed address and
  // write-enable local to this port prevents the index arithmetic from
  // becoming a long RAM control-to-address timing path.
  logic [12:0] line_list_wr_addr;
  logic [8:0]  line_list_wr_data;
  logic        line_list_wr_en;
  logic [8:0] scan_limit;
  // 10 bits are required so the count can represent all 512 VU-002 entries
  // without wrapping when the sprite table is completely populated.
  logic [9:0] list_count;
  initial begin
    for (int i = 0; i < 512; i++) list[i] = '0;
  end

  // double-buffered scanline buffer: display reads disp_bank, prep (for the
  // NEXT line) writes ~disp_bank; swap at each display line start.
  (* ramstyle = "M10K, no_rw_check" *) logic [10:0] slb0 [0:255], slb1 [0:255];
  // Per-bank occupancy masks let a fresh line start in one clock instead of
  // spending 256 clocks physically clearing stale line-buffer words.
  logic [255:0] slb_valid0, slb_valid1;
  // Preserve MAME's alternating frame histories in DDR.
  logic frame_bank,keep_frame;
  logic [223:0] hist_valid0,hist_valid1;
  logic [255:0] draw_mask;
  logic [15:0] hist_rd_addr;
  logic [9:0] hist_rd_q;
  logic hist_pixel_valid,history_ready,history_committed,history_committed_valid;
  logic line_has_history,hist_load_valid;
  logic [7:0] hist_out_idx;
  function automatic logic history_valid(input logic bank, input logic [8:0] line, input logic [223:0] valid0, input logic [223:0] valid1);
    history_valid = (line < 9'd224) && (bank ? valid1[line[7:0]] : valid0[line[7:0]]);
  endfunction
  // Simulation-visible ownership tags: these do not affect video data, but
  // make the line-buffer phase measurable when comparing against the raster.
  logic [8:0] slb_tag0, slb_tag1;
  logic last_completed_bank;
  // Sticky epoch marks: no modulo wrap can revive a job delayed across
  // multiple frame boundaries. Receipt, not FIFO service, starts an epoch.
  wire frame_event = prep_go && prep_frame_start;
  logic current_job_epoch, current_descriptor_epoch;
  // Physical history parity advances on incoming frame boundaries, not
  // queued parser starts: a dropped frame still consumes its bank turn.
  logic incoming_frame_bank, incoming_keep;
  wire request_bank_now = frame_event ? ~incoming_frame_bank : incoming_frame_bank;
  wire request_keep_now = frame_event ? keep_sprites : incoming_keep;
  wire history_job_current = current_job_epoch && current_descriptor_epoch && !frame_event;
  logic history_write_seen;
  wire match0 = !frame_event && (slb_tag0 == disp_y);
  wire match1 = !frame_event && (slb_tag1 == disp_y);
  wire line_matched = match0 || match1;
  wire bank_at_start = match1 && (!match0 || last_completed_bank);
  wire claim_display_bank = (ce_pix && disp_start && line_matched) ? bank_at_start : disp_bank;
  logic        disp_bank;
  // Ownership is latched at raster line start. A missed deadline must not
  // present the previous line's sprite pens, nor allow a mid-line switch
  // when the late fill completes. Advance only on a matching complete tag.
  logic        disp_line_owned;
  logic        fill_bank;
  integer      slb_probe_count;
  initial begin
    slb_probe_count = 0;
    for (int x = 0; x < 256; x++) begin
      slb0[x] = 11'h000;
      slb1[x] = 11'h000;
    end
  end

  // ---------------- FSM ----------------
  typedef enum logic [3:0] {
    S_IDLE, S_PARSE_RD, S_PARSE_WR, S_INDEX, S_LINE_SETUP, S_CLR,
    S_SCAN, S_SCAN2, S_FETCH, S_FETCHW, S_EMIT, S_DONE, S_SCAN_MEM, S_HISTORY_READY, S_HISTORY_COMMIT
  } sstate_t;
  logic [3:0] index_line;
  logic [9:0] index_y;
  logic [8:0] index_slot;
  logic signed [10:0] index_abs_y;
  logic [7:0] index_abs_y8;
  always_comb begin
    index_abs_y  = $signed(index_y) + $signed({7'd0, index_line});
    index_abs_y8 = index_abs_y[7:0];
  end
  // The line_list write is committed through registered addr/data/en (see
  // S_INDEX + the standalone write block): the line_count RAM-Q -> add cone
  // ends at registers (which synthesize/duplicate freely) and the
  // register -> M10K address fanout is a short path.  History: a stronger
  // prefetch variant (registered line_count read a cycle ahead, idx_* regs)
  // was sim-proven bit-exact but failed to route at 80% ALM (congestion);
  // this commit-register form closed the -4.947ns violation and routed
  // (2026-09-10 build: clk_sys setup +0.318ns, hold +0.243ns, TNS 0).
  sstate_t ss;
  logic busy_r;
  // Prefetch on the predecessor state: first indexed row, successive row,
  // or first displayed line. Final index writes can coincide with that first
  // displayed line address, so explicit bypass avoids RAM collision semantics.
  always_comb begin
    line_meta_rd_addr = line_r[7:0];
    case (ss)
      S_IDLE: begin
        if (prep_q_count != 0) line_meta_rd_addr = prep_q[prep_q_rd][7:0];
        else if (prep_go) line_meta_rd_addr = prep_line[7:0];
      end
      S_PARSE_WR: if (eff_active) line_meta_rd_addr = eff_sy[7:0];
      S_INDEX: if (index_line != 4'd15) line_meta_rd_addr = index_abs_y8 + 8'd1;
      default: ;
    endcase
  end
  always_comb begin
    line_meta_clear = reset || ((ss == S_IDLE) &&
                     ((prep_q_count != 0) ? prep_q_frame[prep_q_rd] :
                                                 (prep_go && prep_frame_start)));
    line_meta_write = !reset && (ss == S_INDEX) &&
                      (index_abs_y >= 0) && (index_abs_y < 11'sd224) &&
                      line_meta_count < 10'd512;
    line_meta_write_data = {line_meta_count + 10'd1, index_slot};
  end
  always_ff @(posedge clk) begin
    // Separate synchronous RAM read and forwarding register ensures a real
    // registered memory read, with deterministic write/read same address.
    line_meta_rd_q <= line_meta_ram[line_meta_rd_addr];
    line_meta_bypass <= line_meta_write && (line_meta_rd_addr == index_abs_y8);
    if (line_meta_write) begin
      line_meta_ram[index_abs_y8] <= line_meta_write_data;
      line_meta_bypass_q <= line_meta_write_data;
    end
    if (line_meta_clear) begin
      line_meta_valid <= '0;
      line_meta_valid_q <= 1'b0;
    end else begin
      if (line_meta_write) line_meta_valid[index_abs_y8] <= 1'b1;
      line_meta_valid_q <= ((line_meta_rd_addr < 8'd224) &&
                            line_meta_valid[line_meta_rd_addr]) ||
                            (line_meta_write && line_meta_rd_addr == index_abs_y8);
    end
  end
  // Raster preparation requests can arrive while a previous line is being
  // rendered.  A single pending register silently replaced older requests;
  // retain a small ordered queue instead.
  localparam int PREP_Q_DEPTH = 16;
  logic [8:0] prep_q [0:PREP_Q_DEPTH-1];
  logic       prep_q_frame [0:PREP_Q_DEPTH-1];
  logic [3:0] prep_q_wr, prep_q_rd;
  logic [4:0] prep_q_count;
  logic [PREP_Q_DEPTH-1:0] prep_q_current_epoch;
  logic [PREP_Q_DEPTH-1:0] prep_q_history_bank, prep_q_history_keep;
  wire prep_q_pop = (ss == S_IDLE) && (prep_q_count != 0);
  wire prep_q_direct = (ss == S_IDLE) && (prep_q_count == 0) && prep_go;
  wire prep_q_push_req = prep_go && !prep_q_direct;
  wire prep_q_push_ok = prep_q_push_req && ((prep_q_count < PREP_Q_DEPTH) || prep_q_pop);
  wire prep_q_drop = prep_q_push_req && !prep_q_push_ok;

  logic [9:0]  i_scan;
  logic [8:0]  clr_cnt;
  logic [8:0]  i_parse;
  logic [8:0]  line_r;

  logic [15:0] p_attr, p_code, p_x, p_y;
  logic [15:0] lat_x, lat_y, lat_code, lat_xoffs, lat_yoffs;
  logic [5:0]  lat_color;
  logic        lat_fx, lat_fy;
  logic [9:0]  bl_x_acc, bl_y_acc;

  // ---- parse combinational block ----
  logic [1:0]  pxoi;
  logic [15:0] p_xtab, p_ytab, p_yoffs_adj;
  logic        p_fxy, p_fcol, p_fcode;
  logic [15:0] pv_code, pv_x, pv_y, pv_xo, pv_yo;
  logic [5:0]  pv_col;
  logic        pv_fx, pv_fy;
  logic signed [16:0] p_fx17, p_fy17;
  logic [9:0]  p_sx, p_sy;
  logic        bl_link, eff_active;
  logic [9:0]  bl_sx, bl_sy, eff_sx, eff_sy;
  logic [13:0] eff_code;
  logic [5:0]  eff_color;
  logic        eff_fx, eff_fy;

  always_comb begin
    pxoi      = p_attr[12:11];
    p_xtab    = regs[8 + {pxoi, 1'b0}];
    p_ytab    = regs[9 + {pxoi, 1'b0}];
    p_yoffs_adj = p_ytab - regs[1];
    p_fxy     = p_attr[13];
    p_fcol    = p_attr[14];
    p_fcode   = p_attr[15];

    pv_code = p_fcode ? (lat_code + 16'd1) : p_code;

    if (p_fcol) begin
      pv_col = lat_color; pv_xo = lat_xoffs; pv_yo = lat_yoffs;
      pv_fx = lat_fx; pv_fy = lat_fy;
    end else begin
      pv_col = p_attr[7:2]; pv_xo = p_xtab; pv_yo = p_yoffs_adj;
      pv_fx = p_attr[1];    pv_fy = p_attr[0];
    end

    pv_x = p_fxy ? (p_x + lat_x) : p_x;
    pv_y = p_fxy ? (p_y + lat_y) : p_y;

    p_fx17 = $signed({1'b0, pv_xo}) + $signed({1'b0, pv_x});
    p_fy17 = $signed({1'b0, pv_yo}) + $signed({1'b0, pv_y}) - 17'sd64;
    // MAME uses max=(0x200<<6) because Fantasia's total raster width is 341.
    // Global flip therefore wraps the 512-coordinate sprite space, not 256.
    if (g_flipx) p_fx17 = 17'sd32768 - p_fx17 - 17'sd1024;
    if (g_flipy) p_fy17 = 17'sd32768 - p_fy17 - 17'sd1024;
    pv_fx = g_flipx ? ~pv_fx : pv_fx;
    pv_fy = g_flipy ? ~pv_fy : pv_fy;

    // ((v & 0x7fc0) - (v & 0x8000)) >> 6, range -512..511
    p_sx = p_fx17[15:6];
    p_sy = p_fy17[15:6];
    bl_link = (p_attr[14:13] == 2'b11);
    bl_sx = bl_link ? (bl_x_acc + p_x[15:6]) : p_x[15:6];
    bl_sy = bl_link ? (bl_y_acc + p_y[15:6]) : p_y[15:6];
    // MAME wraps the code by the exact per-board GFX region element count.
    eff_code = (bootleg_mode ? {1'b0,p_code[12:0]} : pv_code[13:0]) & sprite_code_mask;
    eff_color = bootleg_mode ? {2'b00,p_attr[5:2]} : pv_col;
    eff_fx = bootleg_mode ? p_attr[1] : pv_fx;
    eff_fy = bootleg_mode ? p_attr[0] : pv_fy;
    eff_sx = bootleg_mode ? bl_sx : p_sx;
    eff_sy = bootleg_mode ? bl_sy : p_sy;
    eff_active = bootleg_mode ? ((p_attr|p_code|p_x|p_y) != 16'h0000) : (pv_code != 0 || pv_col != 0 || pv_x != 0 || pv_y != 0);
  end

  always_ff @(posedge clk) begin
    if (!reset && line_list_wr_en)
      line_list[line_list_wr_addr] <= line_list_wr_data;
  end

  // ---- scan/emit combinational ----
  logic [8:0] i_scan_idx;
  logic [8:0] i_scan_idx_r;
  // S_SCAN captures the line-list index; use a separate registered descriptor
  // read so the two inferred M10K memories never form an async chain.
  // After a row has finished its last read (or during its emit), the
  // immutable registered next_slot_r can synchronously prefetch the next
  // descriptor. The current row's X/flip/color/code were already latched.
  // This avoids redoing S_SCAN/S_SCAN_MEM after every rendered row.
  wire next_descriptor_prefetch = (i_scan != 0) &&
       ((ss == S_EMIT) || (ss == S_FETCHW && row_done));
  // One explicit synchronous read port: choose address and enable before
  // RAM access. Preserve S_SCAN_MEM priority and held-output behavior.
  logic descriptor_read_en;
  logic [8:0] descriptor_read_addr;
  always_comb begin
    descriptor_read_en = 1'b0;
    descriptor_read_addr = i_scan_idx_r;
    if (ss == S_SCAN_MEM) begin
      descriptor_read_en = 1'b1;
    end else if (next_descriptor_prefetch) begin
      descriptor_read_en = 1'b1;
      descriptor_read_addr = next_slot_r;
    end
  end
  always_ff @(posedge clk) begin
    if (descriptor_read_en) scan_item <= list[descriptor_read_addr];
  end
  // Explicitly size both terms to the 15-bit line-list address.
  // This is functionally identical to the previous expression but removes
  // tool-dependent integer widening from the RAM address path.
  assign i_scan_idx = first_node ? line_meta_head : next_slot_r;

  logic signed [9:0] l_sx, l_sy;
  logic signed [9:0] l_sx_cur;
  logic [13:0] sc_code;
  logic [5:0]  sc_color;
  logic        sc_fx, sc_fy;
  logic        sc_online;
  logic [3:0]  sc_row;
  logic [22:0] sc_fetch_addr;
  logic [4:0]  e_px;
  // A physical Port-A read is 12 clk_sys cycles. During the 16-pixel emit
  // window one lower-priority access may overlap safely, but a second late
  // launch can run into the following sprite fetch. Reserve from pixel 7
  // through scan/setup; S_FETCHW itself has mr_req asserted and wins normally.
  assign mem_reserve = prep_busy &&
                       (((ss == S_EMIT) && ((e_px >= 5'd7) || !emit_all_opaque)) ||
                        (ss == S_SCAN) || (ss == S_SCAN_MEM) || (ss == S_SCAN2) || (ss == S_FETCH));
  logic [3:0]  e_eff;
  logic [15:0] e_w;
  logic [3:0]  e_pen;
  logic signed [10:0] e_xx;
  logic [15:0] sgword [0:3];     // 4 words = one 16-px row (2 words per 8-px half)
  logic [1:0]  sg_cnt;           // {cell_x (right half), word within cell row}
  logic [2:0]  row_beat_count;   // count delivered words, saturate at 5
  logic [15:0] row_bad_count;    // incomplete or overfull sprite rows
  logic [1:0]  sg_next;
  logic [22:0] sc_fetch_addr_next;
  logic [22:0] sc_row_base;
  logic [3:0] scan_row;
  logic row_cache_valid;
  logic row_any_nonzero;
  logic [13:0] row_cache_code;
  logic [3:0] row_cache_row;

  assign l_sx = $signed(scan_item.sx);
  assign l_sy = $signed(scan_item.sy);

  logic [3:0] sc_d10;
  assign sc_d10 = line_r[3:0] - l_sy[3:0];
  // Simple dual-port BRAM: isolate the registered read from the FSM/reset
  // mux. The first-node selector ignores this register before its first read.
  always_ff @(posedge clk) begin
    if (!reset && ss == S_SCAN2)
      next_slot_r <= line_list[{i_scan_idx_r,sc_d10}];
  end

  // Conservative occlusion cull: the newest/highest-priority descriptors
  // already rendered into draw_mask. A sprite can be omitted before any
  // SDRAM traffic only if all of its visible pixels are certainly occupied
  // by newer sprites. Coarse 16-pen groups avoid a wide barrel-shift network.
  genvar g, n;
  wire [15:0] covered_groups;
  generate
    for (g=0;g<16;g=g+1)begin : covered_groups_gen
      assign covered_groups[g] = &draw_mask[g*16+:16];
    end
  endgenerate
  // Registered reduction, deliberately preserve original descriptor RAM
  // pipeline. If this arrives one tick late, only the opportunity to skip
  // work is delayed; no sprite can be omitted before all pixels are written.
  logic line_fully_covered;
  always_ff @(posedge clk) begin
    if (reset || ss==S_LINE_SETUP) line_fully_covered <= 1'b0;
    else line_fully_covered <= &covered_groups;
  end
  // Exact 16-pixel visible interval coverage, with clipped offscreen pixels
  // treated as already covered. Preserve reverse descriptor priority.
  // Only fetch data if at least one visible output position can still change.
  // Fixed adjacent group windows and a threshold decoder eliminate the
  // wide barrel shift on the draw-mask-to-scan-state path.
  logic occluded_or_offscreen;
  logic [15:0] occlusion_left, occlusion_right;
  wire [31:0] mask_pairs [0:15];
  wire [31:0] selected_pair = mask_pairs[l_sx[7:4]];
  wire [15:0] require_left;
  generate
    for (g=0;g<16;g=g+1) begin : occlusion_pairs
      if (g==15) assign mask_pairs[g] = {16'hffff,draw_mask[g*16+:16]};
      else assign mask_pairs[g] = {draw_mask[(g+1)*16+:16],draw_mask[g*16+:16]};
      assign require_left[g] = l_sx[3:0] <= 4'(g);
    end
  endgenerate
  always_comb begin
    {occlusion_right,occlusion_left} = selected_pair;
    if(l_sx<0) begin
      occlusion_left=16'hffff;
      occlusion_right=draw_mask[15:0];
    end
    occluded_or_offscreen = (l_sx <= -10'sd16 || l_sx >= 10'sd256)
      || ((&(occlusion_left | ~require_left)) && (&(occlusion_right | require_left)));
  end

  assign sc_online = (scan_item.code != 14'd0 ||
                      scan_item.color != 6'd0 ||
                      scan_item.sx != 10'd0 ||
                      scan_item.sy != 10'd0) &&
                     (l_sy <= $signed({1'b0, line_r})) &&
                     ($signed({1'b0, line_r})) < l_sy + 10'sd16;
  assign sc_row = sc_fy ? (4'd15 - sc_d10) : sc_d10;
  // gfx_8x8x4_row_2x2_group_packed_msb: cells TL/TR/BL/BR at word offsets
  // 0/16/32/48; cell row = 2 words; sg_cnt = {right half, word}.
  assign sc_fetch_addr = MR_SPR + {3'd0, sc_code, 6'd0}
                        + (sc_row[3]   ? 23'd32 : 23'd0)
                        + (sg_cnt[1]   ? 23'd16 : 23'd0)
                        + {18'd0, sc_row[2:0], 1'b0}
                        + {22'd0, sg_cnt[0]};
  assign sg_next = sg_cnt + 2'd1;
  assign sc_fetch_addr_next = MR_SPR + {3'd0, sc_code, 6'd0}
                             + (sc_row[3]   ? 23'd32 : 23'd0)
                             + (sg_next[1]  ? 23'd16 : 23'd0)
                             + {18'd0, sc_row[2:0], 1'b0}
                             + {22'd0, sg_next[0]};
  assign scan_row = scan_item.fy ? (4'd15 - sc_d10) : sc_d10;
  assign sc_row_base = MR_SPR + {3'd0, sc_code, 6'd0}
                       + (sc_row[3] ? 23'd32 : 23'd0)
                       + {18'd0, sc_row[2:0], 1'b0};

  assign e_eff = sc_fx ? (4'd15 - e_px[3:0]) : e_px[3:0];
  // Four words form one 16-pixel row: vertical half selects the upper/lower
  // cell row and e_eff[2] selects the left/right 8-pixel cell.
  assign e_w   = sgword[{e_eff[3], e_eff[2]}];
  // MSB-first packed nibbles: px0 = bits15:12 of word 0, px1 = 11:8, px2 = 7:4, px3 = 3:0
  always_comb begin
    unique case (e_eff[1:0])
      2'd0:    e_pen = e_w[15:12];
      2'd1:    e_pen = e_w[11:8];
      2'd2:    e_pen = e_w[7:4];
      default: e_pen = e_w[3:0];
    endcase
  end
  assign e_xx  = l_sx_cur + $signed({6'd0, e_px[3:0]});
  // The row data is stable throughout emit, including the fourth beat
  // delivered concurrently with row_done. Zero pens cannot alter either
  // the line buffer, occupancy mask, or history. Jump over them instead
  // of spending one cycle per transparent pixel. Preserve increasing X.
  logic [15:0] emit_opacity;
  logic [15:0] emit_future;
  logic [3:0] emit_next;
  wire emit_all_opaque = &emit_opacity;
  generate
    for (n=0; n<16; n=n+1) begin : emit_sparse_bits
      localparam integer W = n/4;
      localparam integer H = 15-4*(n%4);
      localparam integer RW = (15-n)/4;
      localparam integer RH = 15-4*((15-n)%4);
      assign emit_opacity[n] = sc_fx ?
         (|sgword[RW][RH -: 4]) : (|sgword[W][H -: 4]);
      if (n==0) assign emit_future[n] = 1'b0;
      else assign emit_future[n] = emit_opacity[n] && (e_px < 5'(n));
    end
  endgenerate
  always_comb begin
    emit_next = 4'd0;
    for (int n=15;n>=0;n=n-1)
      if (emit_future[n]) emit_next = n[3:0];
  end


  baz_history_line_sparse history(
    .clk(clk),.reset(reset),
    .begin_line(ss==S_LINE_SETUP && line_r<9'd224),
    .begin_bank(frame_bank),.begin_keep(history_job_current && keep_frame && history_valid(frame_bank,line_r,hist_valid0,hist_valid1)),
    .begin_y(line_r[7:0]),.ready(history_ready),.committed(history_committed),.committed_valid(history_committed_valid),
    .pix_we(history_job_current && ss==S_EMIT && line_r<9'd224 && e_pen!=0 && e_xx>=11'sd0 && e_xx<11'sd256 && !draw_mask[e_xx[7:0]]),
    .pix_wx(e_xx[7:0]),.pix_wdata({sc_color,e_pen}),
    .pix_rx(hist_rd_addr[7:0]),.pix_rdata(hist_rd_q),.pix_rvalid(hist_pixel_valid),
    .commit(ss==S_DONE && line_r<9'd224),.cancel_commit(!history_job_current),
    .mem_rd(hist_mem_rd),.mem_wr(hist_mem_wr),.mem_addr(hist_mem_addr),
    .mem_count(hist_mem_count),.mem_wdata(hist_mem_wdata),
    .mem_busy(hist_mem_busy),.mem_rvalid(hist_mem_rvalid),.mem_rdata(hist_mem_rdata)
  );

  always_ff @(posedge clk) begin
    if (reset) begin
      ss <= S_IDLE; busy_r <= 0; mr_req <= 0; row_req <= 0;
      row_cache_valid <= 1'b0; row_cache_code <= 0; row_cache_row <= 0; row_any_nonzero <= 1'b0;
      row_beat_count <= 3'd0; row_bad_count <= 16'd0;
      prep_q_wr <= 0; prep_q_rd <= 0; prep_q_count <= 0;
      prep_q_current_epoch <= '0;
      current_job_epoch <= 1'b0;
      prep_q_history_bank <= '0;
      prep_q_history_keep <= '0;
      incoming_frame_bank <= 1'b0;
      incoming_keep <= 1'b0;
      history_write_seen <= 1'b0;
      // Empty reset sprite list is a legitimate initial descriptor context.
      current_descriptor_epoch <= 1'b1;
      i_parse <= 0; i_scan <= 0; i_scan_idx_r <= 0; clr_cnt <= 0; line_r <= 0;
      scan_limit <= 0;
      list_count <= 0;
      line_list_wr_addr <= 0;
      line_list_wr_data <= 0;
      line_list_wr_en <= 0;
      first_node <= 1'b1;

      slb_tag0 <= 9'h1ff;
      slb_tag1 <= 9'h1ff;
      last_completed_bank <= 1'b0;
      slb_valid0 <= '0;
      slb_valid1 <= '0;
      frame_bank <= 1'b0;
      keep_frame <= 1'b0;
      hist_valid0 <= '0;
      hist_valid1 <= '0;
      draw_mask <= '0;
      hist_rd_addr <= 16'd0;
      line_has_history <= 1'b0;
      hist_load_valid <= 1'b0;
      hist_out_idx <= 8'd0;
      // line_meta_clear invalidates the per-line metadata in one clock.
      lat_x <= 0; lat_y <= 0; lat_code <= 0; lat_color <= 0;
      lat_xoffs <= 0; lat_yoffs <= 0; lat_fx <= 0; lat_fy <= 0;
      bl_x_acc <= 0; bl_y_acc <= 0;
    end else begin
      mr_req <= 0;
      line_list_wr_en <= 1'b0;
      if (next_descriptor_prefetch) i_scan_idx_r <= next_slot_r;
      // Preserve raster-job order even if a new request arrives on the same
      // clock that an older queued line is starting. The old S_IDLE priority
      // let the new request jump ahead of the queue, while a full 4-entry FIFO
      // silently discarded further lines. Sixteen entries plus pop/push on the
      // same edge makes transient SDRAM stalls lossless for the measured load.
      // y224 incoming frame_start establishes the display epoch even if
      // the FIFO is full and drops the frame-parse job itself. Existing
      // queued/in-flight jobs may finish for historical ordering, but
      // cannot advertise a fresh display-line tag in the new epoch.
      // Track accepted physical DDR writes even if an epoch change occurs
      // while the line cache is already draining writes.
      if (hist_mem_wr && !hist_mem_busy) history_write_seen <= 1'b1;
      if (frame_event) begin
        incoming_frame_bank <= request_bank_now;
        incoming_keep <= request_keep_now;
        // Hardware clear applies to every row of this frame's bank,
        // including rows whose rendering request is late or lost.
        if (!request_keep_now) begin
          if (request_bank_now) hist_valid1 <= '0;
          else hist_valid0 <= '0;
        end
        prep_q_current_epoch <= '0;
        current_job_epoch <= 1'b0;
        current_descriptor_epoch <= 1'b0;
        slb_tag0 <= 9'h1ff;
        slb_tag1 <= 9'h1ff;
      end
      if (prep_q_push_ok) begin
        prep_q_current_epoch[prep_q_wr] <= 1'b1;
        prep_q_history_bank[prep_q_wr] <= request_bank_now;
        prep_q_history_keep[prep_q_wr] <= request_keep_now;
        prep_q[prep_q_wr] <= prep_line;
        prep_q_frame[prep_q_wr] <= prep_frame_start;
        prep_q_wr <= prep_q_wr + 4'd1;
      end
      if (prep_q_pop) prep_q_rd <= prep_q_rd + 4'd1;
      unique case ({prep_q_push_ok, prep_q_pop})
        2'b10: prep_q_count <= prep_q_count + 5'd1;
        2'b01: prep_q_count <= prep_q_count - 5'd1;
        default: ;
      endcase
      unique case (ss)
        S_IDLE: if (prep_q_count != 0) begin
          busy_r <= 1'b1;
          line_r <= prep_q[prep_q_rd];
          frame_bank <= prep_q_history_bank[prep_q_rd];
          keep_frame <= prep_q_history_keep[prep_q_rd];
          history_write_seen <= 1'b0;
          current_job_epoch <= (!frame_event && prep_q_current_epoch[prep_q_rd]);
          if (prep_q_frame[prep_q_rd])
            current_descriptor_epoch <= (!frame_event && prep_q_current_epoch[prep_q_rd]);
          fill_bank <= ~claim_display_bank;
          if (claim_display_bank) slb_tag0 <= 9'h1ff;
          else slb_tag1 <= 9'h1ff;
          if (prep_q_frame[prep_q_rd]) begin
                        i_parse <= 0; scan_limit <= 0; list_count <= 0;
            // line_meta_clear invalidates the per-line metadata in one clock.
            lat_x <= 0; lat_y <= 0; lat_code <= 0; lat_color <= 0;
            lat_xoffs <= 0; lat_yoffs <= 0; lat_fx <= 0; lat_fy <= 0;
            bl_x_acc <= 0; bl_y_acc <= 0;
            ss <= S_PARSE_RD;
          end else begin
            // S_LINE_SETUP consumes the synchronous prefetch; i_scan is
            // always initialized there before any rendering scan.
            clr_cnt <= 9'd0;
            ss <= S_LINE_SETUP;
          end
        end else if (prep_go) begin
          busy_r <= 1'b1;
          line_r <= prep_line;
          frame_bank <= request_bank_now;
          keep_frame <= request_keep_now;
          history_write_seen <= 1'b0;
          current_job_epoch <= 1'b1;
          if (prep_frame_start) current_descriptor_epoch <= 1'b1;
          fill_bank <= ~claim_display_bank;
          if (claim_display_bank) slb_tag0 <= 9'h1ff;
          else slb_tag1 <= 9'h1ff;
          if (prep_frame_start) begin
                        // once per frame (vblank): rebuild the effective sprite list
            i_parse <= 0;
            scan_limit <= 0;
            list_count <= 0;
            // line_meta_clear invalidates the per-line metadata in one clock.
            lat_x <= 0; lat_y <= 0; lat_code <= 0; lat_color <= 0;
            lat_xoffs <= 0; lat_yoffs <= 0; lat_fx <= 0; lat_fy <= 0;
            bl_x_acc <= 0; bl_y_acc <= 0;
            ss <= S_PARSE_RD;
          end else begin
            clr_cnt <= 9'd0;
            ss <= S_LINE_SETUP;
          end
        end

        S_PARSE_RD: begin
          p_attr <= {bank0h[i_parse[8:0]], bank0l[i_parse[8:0]]};
          p_code <= {bank1h[i_parse[8:0]], bank1l[i_parse[8:0]]};
          p_x    <= {bank2h[i_parse[8:0]], bank2l[i_parse[8:0]]};
          p_y    <= {bank3h[i_parse[8:0]], bank3l[i_parse[8:0]]};
          ss     <= S_PARSE_WR;
        end

        S_PARSE_WR: begin
          if (bootleg_mode) begin
            bl_x_acc <= bl_sx; bl_y_acc <= bl_sy;
          end else begin
            lat_code <= pv_code; lat_color <= p_fcol ? lat_color : p_attr[7:2];
            lat_xoffs <= p_fcol ? lat_xoffs : p_xtab; lat_yoffs <= p_fcol ? lat_yoffs : p_yoffs_adj;
            lat_fx <= p_fcol ? lat_fx : p_attr[1]; lat_fy <= p_fcol ? lat_fy : p_attr[0];
            lat_x <= pv_x; lat_y <= pv_y;
          end
          if (eff_active) begin
            list[list_count[8:0]] <= {eff_sx, eff_sy, eff_code, eff_color, eff_fx, eff_fy};
            index_line <= 0; index_y <= eff_sy; index_slot <= list_count[8:0];
            list_count <= list_count + 10'd1; ss <= S_INDEX;
          end
          if (i_parse == 9'd511 && !eff_active) begin
            clr_cnt <= 0;
            ss <= S_LINE_SETUP;
          end else if (!eff_active) begin i_parse <= i_parse + 9'd1; ss <= S_PARSE_RD; end
        end

        S_INDEX: begin
          if ((index_abs_y >= 0) && (index_abs_y < 11'sd224) &&
              (line_meta_count < 10'd512)) begin
            line_list_wr_addr <= {index_slot,index_line};
            line_list_wr_data <= line_meta_head;
            line_list_wr_en <= 1'b1;

          end
          if (index_line == 4'd15) begin
            if (i_parse == 9'd511) begin
              clr_cnt <= 0;
              ss <= S_LINE_SETUP;
            end else begin
              i_parse <= i_parse + 9'd1;
              ss <= S_PARSE_RD;
            end
          end else begin
            index_line <= index_line + 4'd1;
          end
        end

        S_LINE_SETUP: begin
          first_node <= 1'b1;
          draw_mask <= '0;
          hist_out_idx <= 8'd0;
          hist_load_valid <= 1'b0;
          line_has_history <= history_job_current && keep_frame && history_valid(frame_bank,line_r,hist_valid0,hist_valid1);
          hist_rd_addr <= {line_r[7:0],8'd0};
          clr_cnt <= 9'd1;
          // The DDR history cache is available immediately for a clear line;
          // a kept line waits for the 64-word qualified DDR response.
          ss <= S_HISTORY_READY;
        end
        S_HISTORY_READY: if(line_r>=9'd224 || history_ready) begin
          if(line_has_history) ss<=S_CLR;
          else begin
            if(fill_bank)slb_valid1<='0;else slb_valid0<='0;
            if(line_meta_count!=0)begin i_scan<=line_meta_count-10'd1;ss<=S_SCAN;end
            else begin i_scan<=10'd0;ss<=S_DONE;end
          end
        end

        S_CLR: begin
          if (line_has_history) begin
            if (hist_load_valid) begin
              if (fill_bank) begin

                slb_valid1[hist_out_idx] <= hist_pixel_valid;
              end else begin

                slb_valid0[hist_out_idx] <= hist_pixel_valid;
              end
              if (hist_out_idx == 8'd255) begin
                hist_load_valid <= 1'b0;
                if (line_meta_count != 0) begin
                  i_scan <= line_meta_count - 10'd1;
                  ss <= S_SCAN;
                end else begin
                  i_scan <= 10'd0;
                  ss <= S_DONE;
                end
              end else hist_out_idx <= hist_out_idx + 8'd1;
            end
            if (clr_cnt <= 9'd255) begin
              hist_rd_addr <= {line_r[7:0], clr_cnt[7:0]};
              clr_cnt <= clr_cnt + 9'd1;
              hist_load_valid <= 1'b1;
            end
          end else begin


            if (clr_cnt == 9'd255) begin
              if (line_meta_count != 0) begin
                i_scan <= line_meta_count - 10'd1;
                ss <= S_SCAN;
              end else begin
                i_scan <= 10'd0;
                ss <= S_DONE;
              end
            end else clr_cnt <= clr_cnt + 9'd1;
          end
        end

        // Pipeline the line-list lookup.  The inferred M10K read/bypass mux
        // must terminate at a register; otherwise sprite visibility/decrement
        // logic feeds i_scan back into the same RAM address in one 48 MHz cycle.
        S_SCAN: begin
          i_scan_idx_r <= i_scan_idx;
          first_node <= 1'b0;
          ss <= S_SCAN_MEM;
        end

        S_SCAN_MEM: begin
          ss <= S_SCAN2;
        end

        S_SCAN2: begin
          // A fully covered line cannot be modified by any older sprite.
          // This uses the existing group reductions and adds no row storage.
          if (line_fully_covered) begin
            i_scan <= 10'd0;
            ss <= S_DONE;
          end else begin
          sc_code  <= scan_item.code;
          sc_color <= scan_item.color;
          sc_fx    <= scan_item.fx;
          sc_fy    <= scan_item.fy;
          l_sx_cur <= l_sx;
          // Evaluate the registered line-list index in this second scan stage.
          // This costs one 48 MHz tick per candidate but removes the RAM-read
          // to RAM-address combinational feedback path.
          if (sc_online && !occluded_or_offscreen) begin
            sg_cnt <= 0;
            if (row_cache_valid && row_cache_code == scan_item.code &&
                row_cache_row == scan_row) begin
              if (!row_any_nonzero) begin
                // Cached row proved transparent by all four qualified reads.
                if (i_scan == 0) ss <= S_DONE;
                else begin i_scan <= i_scan - 10'd1; ss <= S_SCAN; end
              end else begin
                e_px <= 0;
                ss <= S_EMIT;
              end
            end else ss <= S_FETCH;
          end else begin
            if (i_scan == 0) ss <= S_DONE;
            else begin i_scan <= i_scan - 10'd1; ss <= S_SCAN; end
          end
          end
        end

        S_FETCH: begin
          row_addr <= sc_row_base;
          row_req  <= 1'b1;
          sg_cnt   <= 2'd0;
          row_beat_count <= 3'd0;
          row_any_nonzero <= 1'b0;
          ss       <= S_FETCHW;
        end
        S_FETCHW: begin
          if (row_busy) row_req <= 1'b0;
          else if (!row_done) row_req <= 1'b1;
          if (row_valid) begin
            if (row_beat_count < 3'd4) begin
              sgword[sg_cnt] <= row_q;
              if (row_q != 16'd0) row_any_nonzero <= 1'b1;
              if (sg_cnt != 2'd3) sg_cnt <= sg_cnt + 2'd1;
            end
            if (row_beat_count < 3'd5) row_beat_count <= row_beat_count + 3'd1;
          end
          if (row_done) begin
            row_req <= 1'b0;
            // DONE can coincide with the fourth VALID. Reject short/extra rows.
            if ((row_beat_count == 3'd4 && !row_valid) ||
                (row_beat_count == 3'd3 && row_valid)) begin
              row_cache_valid <= 1'b1;
              row_cache_code <= sc_code;
              row_cache_row <= sc_row;
              // Include a final beat arriving concurrently with DONE.
              // This optimization never trusts incomplete or overfull rows.
              if (!row_any_nonzero && !(row_valid && row_q != 16'd0)) begin
                if (i_scan == 0) ss <= S_DONE;
                else begin i_scan <= i_scan - 10'd1; ss <= S_SCAN2; end
              end else begin
                e_px <= 0;
                ss <= S_EMIT;
              end
            end else begin
              row_cache_valid <= 1'b0;
              if (row_bad_count != 16'hffff) row_bad_count <= row_bad_count + 16'd1;
              if (i_scan == 0) ss <= S_DONE;
              else begin i_scan <= i_scan - 10'd1; ss <= S_SCAN2; end
            end
          end
        end

        S_EMIT: begin
          if (e_pen != 4'd0 && e_xx >= 11'sd0 && e_xx < 11'sd256 && !draw_mask[e_xx[7:0]]) begin
            if (fill_bank) begin slb_valid1[e_xx[7:0]] <= 1'b1; end
            else begin slb_valid0[e_xx[7:0]] <= 1'b1; end
            draw_mask[e_xx[7:0]] <= 1'b1;
          end
          if (emit_future == 16'd0) begin
            if (i_scan == 0) ss <= S_DONE;
            else begin i_scan <= i_scan - 10'd1; ss <= S_SCAN2; end
          end else e_px <= {1'b0,emit_next};
        end

        S_DONE: begin
          if (!frame_event && current_job_epoch && current_descriptor_epoch) begin
            last_completed_bank <= fill_bank;
            if(fill_bank)slb_tag1<=line_r;else slb_tag0<=line_r;
          end
          if(line_r<9'd224)ss<=S_HISTORY_COMMIT;
          else begin ss<=S_IDLE;busy_r<=0;end
        end
        S_HISTORY_COMMIT: if(history_committed) begin
          if (history_job_current) begin
            if(frame_bank)hist_valid1[line_r[7:0]]<=history_committed_valid;
            else hist_valid0[line_r[7:0]]<=history_committed_valid;
          end else if (history_write_seen || (hist_mem_wr && !hist_mem_busy)) begin
            // An obsolete write already accepted by DDR cannot be undone.
            // Do not make partially/incorrectly updated history visible.
            if(frame_bank)hist_valid1[line_r[7:0]]<=1'b0;
            else hist_valid0[line_r[7:0]]<=1'b0;
          end
          ss<=S_IDLE;busy_r<=0;
        end

        default: ss <= S_IDLE;
      endcase
    end
  end


  // One write port per physical line RAM; the line FSM still owns all masks.
  logic slb_wr_en;
  logic [7:0] slb_wr_addr, slb_rd_addr;
  logic [10:0] slb_wr_data, slb_rd0, slb_rd1;
  logic slb_rvalid0, slb_rvalid1;
  always_comb begin
    slb_wr_en=1'b0;
    slb_wr_addr=8'd0;
    slb_wr_data=11'd0;
    if (ss == S_CLR) begin
      if (line_has_history) begin
        if (hist_load_valid) begin
          slb_wr_en=1'b1;
          slb_wr_addr=hist_out_idx;
          slb_wr_data=hist_pixel_valid ?
                     {1'b1,hist_rd_q} : 11'd0;
        end
      end else begin
        slb_wr_en=1'b1;
        slb_wr_addr=clr_cnt[7:0];
      end
    end else if (ss == S_EMIT && e_pen != 4'd0 &&
                 e_xx >= 11'sd0 && e_xx < 11'sd256 && !draw_mask[e_xx[7:0]]) begin
      slb_wr_en=1'b1;
      slb_wr_addr=e_xx[7:0];
      slb_wr_data={1'b1,sc_color,e_pen};
    end
  end
  // Raster X is stable for >=8 sys clocks per pixel at all supported rates.
  // Address, RAM data and validity are independently registered before CE.
  always_ff @(posedge clk) begin
    slb_rd_addr <= disp_x;
    if (!reset && slb_wr_en && !fill_bank) slb0[slb_wr_addr] <= slb_wr_data;
    if (!reset && slb_wr_en &&  fill_bank) slb1[slb_wr_addr] <= slb_wr_data;
    slb_rd0 <= slb0[slb_rd_addr];
    slb_rd1 <= slb1[slb_rd_addr];
    slb_rvalid0 <= slb_valid0[slb_rd_addr];
    slb_rvalid1 <= slb_valid1[slb_rd_addr];
  end
  // display read port.  A line is displayed from the bank whose completion
  // tag matches the requested raster line.  The old implementation toggled
  // on the 8-bit x coordinate; because the raster is wider than 256 pixels,
  // that toggled twice per line and could select the bank opposite the one
  // that had just completed.
  always_ff @(posedge clk) begin
    if (reset) begin
      disp_bank <= 1'b0;
      disp_line_owned <= 1'b0;
      slb_q <= 11'h000;
    end else begin
      if (frame_event) disp_line_owned <= 1'b0;
      else if (ce_pix && disp_start) begin
        disp_line_owned <= line_matched;
        if (line_matched) disp_bank <= bank_at_start;
      end
      if (ce_pix) begin
        // fb_layers publishes this registered sample on its following
        // compositor stage, so select the ownership of the source line.
        // At the first pixel, use the bank selected by the line-start tag
        // lookup immediately; non-first pixels use the latched bank.
        if (disp_start) begin
          if (line_matched)
            slb_q <= bank_at_start
                   ? (slb_rvalid1 ? slb_rd1 : 11'h000)
                   : (slb_rvalid0 ? slb_rd0 : 11'h000);
          else
            slb_q <= 11'h000;
        end else if (!disp_line_owned || frame_event)
          slb_q <= 11'h000;
        else if (disp_bank)
          slb_q <= slb_rvalid1 ? slb_rd1 : 11'h000;
        else
          slb_q <= slb_rvalid0 ? slb_rd0 : 11'h000;
      end
    end
  end

  assign prep_busy = busy_r;
  wire debug_tag_miss = ce_pix && disp_start && (disp_y < 9'd224) && !line_matched;
  // P032 Pocket diag: bit 60 = sprite row rejected (short/overfull SDRAM row).
  logic [15:0] row_bad_q; always_ff @(posedge clk) row_bad_q <= row_bad_count;
  wire row_bad_evt = (row_bad_q != row_bad_count);
  assign debug_bus = {debug_tag_miss, prep_q_drop, busy_r, row_bad_evt,
                      ss, line_r, slb_tag0, slb_tag1, prep_q_count,
                      list_count, lat_color, e_pen, keep_frame,
                      bootleg_mode, fill_bank, disp_bank};

endmodule
