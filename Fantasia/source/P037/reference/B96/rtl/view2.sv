// view2.sv — Kaneko VIEW2 tilemap chip (2 layers), Fantasia configuration.
// Faithful transcription of kaneko_tmap.cpp + tilemap.cpp scroll math with the
// `comad` machine tweaks: invert_flip=1, dx layer0 256/-1 layer1 258/1,
// dy 216/7, screen 256x224, 512x512 map of 32x32 16x16x4bpp tiles, colbase 0x400.
//
// Per line (screen y):
//   rs_y = regs[L?1:3] >> 6
//   vy   = flipY ? (-288 - (7 - rs_y)) : (216 - rs_y)
//   ty   = (y - vy) mod 512 ; row = flipY ? 511-ty : ty ; sy = flipY ? 511-ty : ty
//   lsw  = ls_en ? scrollram[L][row] : 0 ; rs = ((regs[L?0:2] + lsw) >> 6) & 0x7FF
//   vx   = flipX ? (-256 - (dx1 - rs)) : (dx0 - rs)
//   per pixel x: sx = flipX ? 511-((x-vx) mod 512) : ((x-vx) mod 512)
//   tile = (sx>>4, sy>>4); code' = (code + tilebank[L]<<8) & 0x3FFF
//   gfx: LSB-packed nibbles (even px = LOW nibble of its byte), cells
//        {TL,TR,BL,BR} at byte offsets 0/32/64/96.  In the 16-bit SDRAM
//        image that is word offsets 0/16/32/48; each 8-pixel cell row is
//        two words. Pen 0 is transparent.
//   stored: {valid, cat=attr[10:8], color=attr[7:2], pen}
module view2
  import fantasia_pkg::*;
(
    input  logic clk,
    input  logic reset,
    input  logic [3:0] board_mode,

    // CPU port
    input  logic [12:0] cpu_addr,
    input  logic        cpu_wr,
    input  logic [15:0] cpu_dout,
    input  logic [1:0]  cpu_be,
    output logic [15:0] cpu_din,
    input  logic [4:0]  r_addr,
    input  logic        r_wr,
    input  logic [15:0] r_dout,
    input  logic [1:0]  r_be,
    output logic [15:0] r_din,
    input  logic        tb1_wr, tb0_wr,
    input  logic [7:0]  tb_dout,

    // gfx ROM (raw, encrypted) via memory backend
    output logic [22:0] mr_addr,
    output logic        mr_req,
    input  logic        mr_ack,
    input  logic [15:0] mr_q,

    // display side
    input  logic        prep_go,
    input  logic        prep_epoch_start, // asserted with y223 next-frame prefetch
    input  logic [8:0]  prep_line,      // 0..223
    output logic        prep_busy,
    input  logic        ce_pix,
    input  logic [7:0]  disp_x,
    input  logic [8:0]  disp_y,
    input  logic        disp_start,
    output logic [13:0] lb0_q,          // {valid,cat[2:0],color[5:0],pen[3:0]}
    output logic [13:0] lb1_q,
    output logic [63:0] debug_bus
);

  // ------------- storage (CPU R/W + GPU R shared dual ports) ---------------
  // Byte-lane split arrays so Quartus infers M10K (part-select writes on a
  // word array synthesize to registers). Suffix h/l = high/low byte.
  (* ramstyle = "M10K" *) logic [7:0] vattr_ch [0:2047], vattr_cl [0:2047];
  (* ramstyle = "M10K" *) logic [7:0] vcode_ch [0:2047], vcode_cl [0:2047];
  // CPU sees all 2048 words per scroll page; GPU only addresses 512 per layer.
  (* ramstyle = "M10K" *) logic [7:0] vscr_ch [0:4095], vscr_cl [0:4095];
  logic [15:0] regs [0:15];
  logic [7:0]  tilebank [0:1];

  initial begin
    for (int i = 0; i < 2048; i++) begin
      vattr_ch[i] = 0; vattr_cl[i] = 0;
      vcode_ch[i] = 0; vcode_cl[i] = 0;
    end
    // Preserve B26 scroll-RAM initialization semantics (Cyclone V power-up zero).
    for (int i = 0; i < 16; i++) regs[i] = 0;
    tilebank[0] = 0; tilebank[1] = 0;
  end

  // The CPU presents a word address.  The VIEW2 device is a 16 KiB
  // byte-addressed window, therefore each 0x1000-byte device page is 0x800
  // CPU words.  MAME maps: vram_1, vram_0, scroll_1, scroll_0.
  wire [1:0]  page    = cpu_addr[12:11];
  wire        v_sel   = (page == 2'b00) || (page == 2'b01);
  wire        s_sel   = (page == 2'b10) || (page == 2'b11);
  // MAME VIEW2 vram_map ordering is deliberately counter-intuitive:
  // page 0/2 feed layer 1, page 1/3 feed layer 0.  The renderer below uses
  // array index 0=layer0 and 1=layer1, so decode the CPU pages accordingly.
  wire        v_layer = (page == 2'b00); // page 0 = layer 1, page 1 = layer 0
  wire [9:0]  v_tidx  = cpu_addr[10:1];
  wire        s_layer = (page == 2'b10); // page 2 = layer 1, page 3 = layer 0
  wire [10:0] s_idx   = cpu_addr[10:0];
  wire [10:0] wr_vi   = {v_layer, v_tidx};
  wire [11:0] wr_si   = {s_layer, s_idx};

  // CPU readback port (registered)
  logic [15:0] attr_cq, code_cq, scr_cq;
  always_comb begin
    if (v_sel)      cpu_din = cpu_addr[0] ? code_cq : attr_cq;
    else if (s_sel) cpu_din = scr_cq;
    else            cpu_din = 16'hFFFF;
  end
  assign r_din = regs[r_addr];

  // Shared old-data dual-port memory: read both ports from pre-write data.
  always_ff @(posedge clk) begin
    attr_cq <= {vattr_ch[wr_vi], vattr_cl[wr_vi]};
    code_cq <= {vcode_ch[wr_vi], vcode_cl[wr_vi]};
    scr_cq  <= {vscr_ch[wr_si],  vscr_cl[wr_si]};
    if (cpu_wr) begin
      if (v_sel) begin
        if (cpu_addr[0]) begin // code
          if (cpu_be[1]) begin vcode_ch[wr_vi] <= cpu_dout[15:8]; end
          if (cpu_be[0]) begin vcode_cl[wr_vi] <= cpu_dout[7:0];  end
        end else begin         // attr
          if (cpu_be[1]) begin vattr_ch[wr_vi] <= cpu_dout[15:8]; end
          if (cpu_be[0]) begin vattr_cl[wr_vi] <= cpu_dout[7:0];  end
        end
      end else if (s_sel) begin
        if (cpu_be[1]) begin
           vscr_ch[wr_si] <= cpu_dout[15:8];
         end
        if (cpu_be[0]) begin
           vscr_cl[wr_si] <= cpu_dout[7:0];
         end
      end
    end
    if (r_wr) begin
      if (r_be[1]) regs[r_addr][15:8] <= r_dout[15:8];
      if (r_be[0]) regs[r_addr][7:0]  <= r_dout[7:0];
    end
    if (tb1_wr) tilebank[1] <= tb_dout;
    if (tb0_wr) tilebank[0] <= tb_dout;
  end

  // ------------- decryption (init_expro02) ----------------------------------
  function automatic logic [18:0] decrypt_dword(input logic [18:0] x);
    logic [23:0] s1, s2, o;
    // MAME iterates exactly 0x80000 32-bit VIEW2 dwords, so x is 19 bits.
    // The upper five bits of its 24-bit bitswap input are therefore always 0.
    s1[23:19] = 5'b00000;
    s1[18]=x[18];
    s1[17]=x[15]; s1[16]=x[9];  s1[15]=x[10]; s1[14]=x[8];  s1[13]=x[7];  s1[12]=x[12];
    s1[11]=x[13]; s1[10]=x[16]; s1[9]=x[17];  s1[8]=x[6];   s1[7]=x[5];   s1[6]=x[4];
    s1[5]=x[3];   s1[4]=x[14];  s1[3]=x[11];  s1[2]=x[2];   s1[1]=x[1];   s1[0]=x[0];
    o = s1 ^ 24'h0528F;
    o = (o & ~24'h001FF) | ((o + 24'h00043) & 24'h001FF);
    o = (o & ~24'h1FE00) | ((o - 24'h09600) & 24'h1FE00);
    s2[23]=o[23]; s2[22]=o[22]; s2[21]=o[21]; s2[20]=o[20]; s2[19]=o[19]; s2[18]=o[18];
    s2[17]=o[9];  s2[16]=o[10]; s2[15]=o[17]; s2[14]=o[4];  s2[13]=o[11]; s2[12]=o[12];
    s2[11]=o[3];  s2[10]=o[15]; s2[9]=o[16];  s2[8]=o[14];  s2[7]=o[13];  s2[6]=o[8];
    s2[5]=o[7];   s2[4]=o[6];   s2[3]=o[5];   s2[2]=o[2];   s2[1]=o[1];   s2[0]=o[0];
    return s2[18:0];
  endfunction

  function automatic logic [22:0] gfx_word_addr(input logic [19:0] w);
    // MAME decrypts 32-bit dword index x (0..0x7ffff).  SDRAM is 16-bit,
    // so logical word w belongs to dword w>>1 and w[0] selects its halfword.
    // The previous w>>2 mapping aliased logical words 0/2 and 1/3.
    gfx_word_addr = MR_GFX + {3'd0, decrypt_dword(w[19:1]), w[0]};
  endfunction

  // Four 16-bit words make one 16-pixel row. Each 8-pixel sub-tile row is
  // four bytes = two SDRAM words; g[1] chooses left/right cell, g[0] the word.
  function automatic logic [19:0] gfx_off(input logic [1:0] g, input logic [3:0] py);
    gfx_off = (py[3] ? 20'd32 : 20'd0) + (g[1] ? 20'd16 : 20'd0)
            + {16'd0, py[2:0], 1'b0} + {19'd0, g[0]};
  endfunction

  // ------------- render FSM --------------------------------------------------
  typedef enum logic [3:0] {
    V_IDLE, V_SETUP, V_LS1, V_LS2, V_PX, V_TILE, V_TILE_WAIT, V_GFX, V_GFXW,
    V_EMIT, V_CLEAR, V_NEXT
  } vstate_t;
  vstate_t vs;
  logic        busy_r;
  localparam int PREP_Q_DEPTH = 16;
  logic [8:0] prep_q [0:PREP_Q_DEPTH-1];
  logic [3:0] prep_q_wr, prep_q_rd;
  logic [4:0] prep_q_count;
  logic [PREP_Q_DEPTH-1:0] prep_q_current_epoch;
  logic current_job_epoch;
  wire prep_q_pop = (vs == V_IDLE) && (prep_q_count != 0);
  wire prep_q_direct = (vs == V_IDLE) && (prep_q_count == 0) && prep_go;
  wire prep_dup_active = !prep_epoch_start && current_job_epoch && busy_r && (prep_line == line_r);
  wire [3:0] prep_q_last = prep_q_wr - 4'd1;
  wire prep_dup_tail = !prep_epoch_start && (prep_q_count != 0) && prep_q_current_epoch[prep_q_last] && (prep_q[prep_q_last] == prep_line);
  wire prep_q_push_req = prep_go && !prep_q_direct && !prep_dup_active && !prep_dup_tail;
  wire prep_q_push_ok = prep_q_push_req && ((prep_q_count < PREP_Q_DEPTH) || prep_q_pop);
  wire prep_q_drop = prep_q_push_req && !prep_q_push_ok;

  // Keep each bank/layer as an explicit simple-dual-port RAM.  Quartus 17
  // otherwise expands these variable-indexed arrays into LUT fabric because
  // the raster write and display read occur in different branches.
  logic [13:0] lb00_r, lb01_r, lb10_r, lb11_r;
  logic [13:0] lb00_w, lb01_w, lb10_w, lb11_w;
  logic        lb00_we, lb01_we, lb10_we, lb11_we;
  logic [7:0]  lb00_wa, lb01_wa, lb10_wa, lb11_wa;
  logic [7:0]  lb00_ra, lb01_ra, lb10_ra, lb11_ra;

  view2_linebuf lb00_mem(.clk(clk), .we(lb00_we), .waddr(lb00_wa), .wdata(lb00_w), .raddr(lb00_ra), .rdata(lb00_r));
  view2_linebuf lb01_mem(.clk(clk), .we(lb01_we), .waddr(lb01_wa), .wdata(lb01_w), .raddr(lb01_ra), .rdata(lb01_r));
  view2_linebuf lb10_mem(.clk(clk), .we(lb10_we), .waddr(lb10_wa), .wdata(lb10_w), .raddr(lb10_ra), .rdata(lb10_r));
  view2_linebuf lb11_mem(.clk(clk), .we(lb11_we), .waddr(lb11_wa), .wdata(lb11_w), .raddr(lb11_ra), .rdata(lb11_r));

  always_comb begin
    lb00_we = 1'b0; lb01_we = 1'b0; lb10_we = 1'b0; lb11_we = 1'b0;
    lb00_wa = 0; lb01_wa = 0; lb10_wa = 0; lb11_wa = 0;
    lb00_w = 0; lb01_w = 0; lb10_w = 0; lb11_w = 0;
    lb00_ra = disp_x; lb01_ra = disp_x; lb10_ra = disp_x; lb11_ra = disp_x;
    if (vs == V_EMIT) begin
      if (fill_bank && layer_r[0]) begin lb11_we=1; lb11_wa=px[7:0]; lb11_w=(pe_pen!=0)?{1'b1,t_attr[10:8],t_attr[7:2],pe_pen}:14'h000; end
      else if (fill_bank) begin lb10_we=1; lb10_wa=px[7:0]; lb10_w=(pe_pen!=0)?{1'b1,t_attr[10:8],t_attr[7:2],pe_pen}:14'h000; end
      else if (layer_r[0]) begin lb01_we=1; lb01_wa=px[7:0]; lb01_w=(pe_pen!=0)?{1'b1,t_attr[10:8],t_attr[7:2],pe_pen}:14'h000; end
      else begin lb00_we=1; lb00_wa=px[7:0]; lb00_w=(pe_pen!=0)?{1'b1,t_attr[10:8],t_attr[7:2],pe_pen}:14'h000; end
    end else if (vs == V_CLEAR) begin
      if (fill_bank && layer_r[0]) begin lb11_we=1; lb11_wa=clr_cnt[7:0]; end
      else if (fill_bank) begin lb10_we=1; lb10_wa=clr_cnt[7:0]; end
      else if (layer_r[0]) begin lb01_we=1; lb01_wa=clr_cnt[7:0]; end
      else begin lb00_we=1; lb00_wa=clr_cnt[7:0]; end
    end
  end
  logic        fill_bank, disp_bank;
  logic [8:0]  lb_tag0, lb_tag1;
  logic disp_line_owned, last_completed_bank;
  initial begin
    fill_bank = 0; disp_bank = 0; lb_tag0 = 9'h1ff; lb_tag1 = 9'h1ff;
  end

  logic [8:0]  layer_r;         // 0 or 1
  logic [8:0]  line_r;          // scanline latched when prep_go is accepted
  logic [8:0]  sy_s;            // sampled tilemap row for the line
  logic [9:0]  rs_row;          // scroll lookup row
  logic signed [11:0] vx_s;     // per-line X scroll (signed)
  logic [8:0]  px;              // screen x cursor
  logic [5:0]  cur_col;         // cached tile column (6'h3F = none)
  logic [8:0]  clr_cnt;

  logic [15:0] t_attr, t_code;
  logic [7:0]  t_bank;
  logic [3:0]  t_py;
  logic [19:0] t_wbase;
  logic [15:0] gword [0:3];
  logic [2:0]  g_cnt;
  logic [3:0]  row_cache_valid;
  logic [15:0] row_cache_code [0:3];
  logic [7:0]  row_cache_bank [0:3];
  logic [3:0]  row_cache_py [0:3];
  logic [15:0] row_cache_word [0:3][0:3];
  logic [1:0]  row_cache_wr;
  integer row_cache_hits, row_cache_misses;
  logic        row_cache_hit;
  logic [1:0]  row_cache_hit_idx;
  always_comb begin
    row_cache_hit = 1'b0;
    row_cache_hit_idx = 2'd0;
    for (int ci = 0; ci < 4; ci++) begin
      if (row_cache_valid[ci] && row_cache_code[ci] == code_gq &&
          row_cache_bank[ci] == tilebank[layer_r[0]] &&
          row_cache_py[ci] == (attr_gq[0] ? (sy_s[3:0] ^ 4'd15) : sy_s[3:0])) begin
        row_cache_hit = 1'b1;
        row_cache_hit_idx = ci[1:0];
      end
    end
  end

  wire [15:0] ctl = regs[4];
  wire en0 = ~ctl[12], en1 = ~ctl[4];
  // Original EXPRO-02 uses normal VIEW2 flip polarity; Comad inverts it.
  wire mode_expro02 = (board_mode == MODE_EXPRO02);
  wire g_flipx = mode_expro02 ? ctl[9] : ~ctl[9];
  wire g_flipy = mode_expro02 ? ctl[8] : ~ctl[8];

  // renderer-side registered reads
  logic [10:0] rd_ti;           // {layer, row[4:0], col[4:0]}
  logic [9:0] rd_si;
  logic [15:0] attr_gq, code_gq, scr_gq;
  always_ff @(posedge clk) begin
    attr_gq <= {vattr_ch[rd_ti], vattr_cl[rd_ti]};
    code_gq <= {vcode_ch[rd_ti], vcode_cl[rd_ti]};
    scr_gq  <= {vscr_ch[{rd_si[9],2'b00,rd_si[8:0]}], vscr_cl[{rd_si[9],2'b00,rd_si[8:0]}]};
  end

  function automatic logic [8:0] mod512f(input logic signed [11:0] v);
    logic signed [11:0] r;
    r = v;
    if (r < 0) r = r + 512;
    if (r < 0) r = r + 512;
    if (r >= 512) r = r - 512;
    return r[8:0];
  endfunction

  function automatic logic [8:0] samp_sx(input logic [8:0] x);
    logic [8:0] t;
    t = mod512f($signed({2'b00, x}) - vx_s);
    return g_flipx ? (9'd511 - t) : t;
  endfunction

  // combinational values for the current pixel / setup
  logic [8:0] sx_now;
  assign sx_now = samp_sx(px);

  logic [9:0]  rs_y_now;
  logic signed [11:0] vy_now;
  logic [8:0]  ty_now;
  assign rs_y_now = (layer_r[0] == 0 ? regs[3] : regs[1]) >> 6;   // 10 bits
  always_comb begin
    if (mode_expro02) begin
      // MAME set_offset(0x5b,0x08,256,224): normal dy=-8, flipped dy=231.
      vy_now = g_flipy ? (-12'sd288 - 12'sd231 + $signed({2'b00, rs_y_now}))
                       : (-12'sd8 - $signed({2'b00, rs_y_now}));
    end else begin
      // Comad set_offset(-256,-216,256,224): preserve previous 216/7 math.
      vy_now = g_flipy ? (-11'sd288 - 11'sd7 + $signed({2'b00, rs_y_now}))
                       : (11'sd216 - $signed({2'b00, rs_y_now}));
    end
    ty_now = mod512f($signed({1'b0, line_r}) - vy_now);
  end

  // horizontal setup scratch (line-scroll gated)
  logic [16:0] sxw_ls, sxw_nols;
  logic [10:0] rs_ls, rs_nols;
  logic signed [11:0] vx_now_with_ls, vx_now_nols;
  assign sxw_ls   = {1'b0, (layer_r[0] == 0 ? regs[2] : regs[0])} + {1'b0, scr_gq};
  assign sxw_nols = {1'b0, (layer_r[0] == 0 ? regs[2] : regs[0])};
  assign rs_ls    = sxw_ls[16:6] & 11'h7FF;
  assign rs_nols  = sxw_nols[16:6] & 11'h7FF;
  always_comb begin
    if (mode_expro02) begin
      // set_offset(0x5b,...): normal scrolldx=-91/-93; flipped=346/348.
      if (!g_flipx) begin
        vx_now_with_ls = $signed({layer_r[0] == 0 ? -12'sd91 : -12'sd93}) - $signed({1'b0, rs_ls});
        vx_now_nols    = $signed({layer_r[0] == 0 ? -12'sd91 : -12'sd93}) - $signed({1'b0, rs_nols});
      end else begin
        vx_now_with_ls = -12'sd256 - ($signed({layer_r[0] == 0 ? 12'sd346 : 12'sd348}) - $signed({1'b0, rs_ls}));
        vx_now_nols    = -12'sd256 - ($signed({layer_r[0] == 0 ? 12'sd346 : 12'sd348}) - $signed({1'b0, rs_nols}));
      end
    end else begin
      // Comad set_offset(-256,...): preserve the previous proven math.
      if (!g_flipx) begin
        vx_now_with_ls = $signed({layer_r[0] == 0 ? 11'sd256 : 11'sd254}) - $signed({1'b0, rs_ls});
        vx_now_nols    = $signed({layer_r[0] == 0 ? 11'sd256 : 11'sd254}) - $signed({1'b0, rs_nols});
      end else begin
        vx_now_with_ls = -11'sd256 - ($signed({layer_r[0] == 0 ? -11'sd1 : 11'sd1}) - $signed({1'b0, rs_ls}));
        vx_now_nols    = -11'sd256 - ($signed({layer_r[0] == 0 ? -11'sd1 : 11'sd1}) - $signed({1'b0, rs_nols}));
      end
    end
  end

  // emit scratch
  logic [3:0] pe_eff;
  logic [15:0] pe_w;
  logic [3:0] pe_pen;
  assign pe_eff = t_attr[1] ? (sx_now[3:0] ^ 4'd15) : sx_now[3:0];
  // One 16-bit SDRAM word contains four horizontal pixels (two packed bytes).
  assign pe_w   = gword[{pe_eff[3], pe_eff[2]}];
  // The downloader stores file byte 0 in [15:8] and byte 1 in [7:0].
  // packed_lsb means the even pixel takes the LOW nibble of its byte.
  always_comb begin
    unique case (pe_eff[1:0])
      2'd0:    pe_pen = pe_w[11:8];
      2'd1:    pe_pen = pe_w[15:12];
      2'd2:    pe_pen = pe_w[3:0];
      default: pe_pen = pe_w[7:4];
    endcase
  end

  assign rd_ti = {layer_r[0], sy_s[8:4], sx_now[8:4]};

  always_ff @(posedge clk) begin
    if (reset) begin
      vs <= V_IDLE; busy_r <= 0; mr_req <= 0;
      layer_r <= 0; line_r <= 0; cur_col <= 6'h3F; px <= 0; clr_cnt <= 0;
      row_cache_valid <= 4'b0000;
      row_cache_wr <= 2'd0;
      row_cache_hits <= 0;
      row_cache_misses <= 0;
      prep_q_wr <= 0; prep_q_rd <= 0; prep_q_count <= 0;
      prep_q_current_epoch <= '0;
      current_job_epoch <= 1'b0;
      fill_bank <= 0; lb_tag0 <= 9'h1ff; lb_tag1 <= 9'h1ff; last_completed_bank <= 0;
      // Scanline RAM is not reset element-by-element.  The line tags prevent
      // an unfilled bank from being selected after reset, and each accepted
      // line job clears or overwrites every required pixel before publishing.
    end else begin
      mr_req <= 0;
      // VIEW2 used to ignore every prep_go received while rendering. Retain
      // unique future scanlines in order; repeated vblank line-0 retries are
      // intentionally de-duplicated against the active job or FIFO tail.
      // y223 prefetch belongs to the next frame. Keep disp_line_owned
      // latched through the final visible row, but invalidate tags so
      // no previous-frame row can be newly selected after the boundary.
      if (prep_epoch_start) begin
        prep_q_current_epoch <= '0;
        current_job_epoch <= 1'b0;
        lb_tag0 <= 9'h1ff;
        lb_tag1 <= 9'h1ff;
      end
      if (prep_q_push_ok) begin
        prep_q_current_epoch[prep_q_wr] <= 1'b1;
        prep_q[prep_q_wr] <= prep_line;
        prep_q_wr <= prep_q_wr + 4'd1;
      end
      if (prep_q_pop) prep_q_rd <= prep_q_rd + 4'd1;
      unique case ({prep_q_push_ok, prep_q_pop})
        2'b10: prep_q_count <= prep_q_count + 5'd1;
        2'b01: prep_q_count <= prep_q_count - 5'd1;
        default: ;
      endcase
      unique case (vs)
        V_IDLE: if (prep_q_count != 0) begin
          layer_r <= 0;
          line_r  <= prep_q[prep_q_rd];
          current_job_epoch <= !prep_epoch_start && prep_q_current_epoch[prep_q_rd];
          fill_bank <= ~claim_display_bank;
           // Claim invalidates previous content before any pixel can be rewritten.
           if (claim_display_bank) lb_tag0 <= 9'h1ff; else lb_tag1 <= 9'h1ff;
          busy_r  <= 1;
          vs      <= V_SETUP;
        end else if (prep_go) begin
          layer_r <= 0;
          line_r  <= prep_line;
          current_job_epoch <= 1'b1;
          fill_bank <= ~claim_display_bank;
           // Claim invalidates previous content before any pixel can be rewritten.
           if (claim_display_bank) lb_tag0 <= 9'h1ff; else lb_tag1 <= 9'h1ff;
          busy_r  <= 1;
          vs      <= V_SETUP;
        end

        V_SETUP: begin
          if (layer_r[0] == 0 ? en0 : en1) begin
            sy_s   <= g_flipy ? (9'd511 - ty_now) : ty_now;
            rs_row <= g_flipy ? (9'd511 - ty_now) : ty_now;
            rd_si  <= {layer_r[0], g_flipy ? (9'd511 - ty_now) : ty_now};
            vs     <= V_LS1;
          end else begin
            clr_cnt <= 0;
            vs      <= V_CLEAR;
          end
        end

        V_LS1: vs <= V_LS2;    // scr_gq settles

        V_LS2: begin
          // line-scroll word already read (scr_gq); ls_en gates its use
          vx_s <= (layer_r[0] == 0 ? ctl[11] : ctl[3]) ? vx_now_with_ls : vx_now_nols;
          px <= 0;
          cur_col <= 6'h3F;
          vs <= V_PX;
        end

        V_PX: begin
          if (px == 9'd256) begin
            vs <= V_NEXT;
          end else if ({1'b0, sx_now[8:4]} != cur_col) begin
            cur_col <= {1'b0, sx_now[8:4]};
            vs      <= V_TILE;
          end else begin
            vs <= V_EMIT;
          end
        end

        V_TILE: begin
          // rd_ti addresses synchronous VRAM; consume the result next state.
          vs      <= V_TILE_WAIT;
        end

        V_TILE_WAIT: begin
          // attr_gq/code_gq now correspond to the tile selected by rd_ti.
          t_attr  <= attr_gq;
          t_code  <= code_gq;
          t_bank  <= tilebank[layer_r[0]];
          t_py    <= attr_gq[0] ? (sy_s[3:0] ^ 4'd15) : sy_s[3:0];
          t_wbase <= (({4'd0, code_gq} + {12'd0, tilebank[layer_r[0]], 8'd0}) & 20'h03FFF) * 20'd64;
          if (row_cache_hit) begin
            row_cache_hits <= row_cache_hits + 1;
            for (int cw = 0; cw < 4; cw++) gword[cw] <= row_cache_word[row_cache_hit_idx][cw];
            vs <= V_EMIT;
          end else begin
            row_cache_misses <= row_cache_misses + 1;
            g_cnt   <= 0;
            vs      <= V_GFX;
          end
        end

        V_GFX: begin
          mr_addr <= gfx_word_addr(t_wbase + gfx_off(g_cnt[1:0], t_py));
          mr_req  <= 1;
          vs      <= V_GFXW;
        end

        V_GFXW: if (mr_ack) begin
          gword[g_cnt] <= mr_q;
          row_cache_word[row_cache_wr][g_cnt] <= mr_q;
          if (g_cnt == 3'd3) begin
            row_cache_valid[row_cache_wr] <= 1'b1;
            row_cache_code[row_cache_wr] <= t_code;
            row_cache_bank[row_cache_wr] <= t_bank;
            row_cache_py[row_cache_wr] <= t_py;
            row_cache_wr <= row_cache_wr + 2'd1;
            vs <= V_EMIT;
          end else begin
            g_cnt <= g_cnt + 3'd1;
            vs    <= V_GFX;
          end
        end else begin
          // hold the request when the arbiter granted another client this tick
          mr_req <= 1;
        end

        V_EMIT: begin
          px <= px + 9'd1;
          vs <= V_PX;
        end

        V_CLEAR: begin
          if (clr_cnt == 9'd255) vs <= V_NEXT;
          else clr_cnt <= clr_cnt + 9'd1;
        end

        V_NEXT: begin
          if (layer_r[0] == 0) begin
            layer_r <= 1;
            vs <= V_SETUP;
          end else begin
            if (!prep_epoch_start && current_job_epoch) begin
              last_completed_bank <= fill_bank;
              if (fill_bank) lb_tag1 <= line_r;
              else lb_tag0 <= line_r;
            end
            vs <= V_IDLE;
            busy_r <= 0;
          end
        end

        default: vs <= V_IDLE;
      endcase
    end
  end

  // Only a completed matching bank may serve a raster line. Resolve duplicate
  // target tags (frame flips/retries) to the most recently completed bank.
  wire match0 = !prep_epoch_start && (lb_tag0 == disp_y);
  wire match1 = !prep_epoch_start && (lb_tag1 == disp_y);
  wire matched = match0 || match1;
  wire bank_at_start = match1 && (!match0 || last_completed_bank);
  wire line_valid_now = disp_start ? matched : disp_line_owned;
  // A queued job may claim a bank on the very display-start edge that
  // changes ownership. Choose the opposite of the bank being selected now.
  wire claim_display_bank = ce_pix && disp_start && matched ? bank_at_start : disp_bank;
  wire bank_now = disp_start ? bank_at_start : disp_bank;
  always_ff @(posedge clk) begin
    if (reset) begin
      disp_bank <= 1'b0;
      disp_line_owned <= 1'b0;
      lb0_q <= 0; lb1_q <= 0;
    end else if (ce_pix) begin
      if (disp_start) begin
        disp_line_owned <= matched;
        if (matched) disp_bank <= bank_at_start;
      end
      if (!line_valid_now) begin
        lb0_q <= 0; lb1_q <= 0;
      end else if (bank_now) begin
        lb0_q <= lb10_r; lb1_q <= lb11_r;
      end else begin
        lb0_q <= lb00_r; lb1_q <= lb01_r;
      end
    end
  end

  assign prep_busy = busy_r;
  wire debug_tag_miss = ce_pix && disp_start && (disp_y < 9'd224) && !matched;
  assign debug_bus = {debug_tag_miss, prep_q_drop, busy_r, mr_req,
                      vs, layer_r[0], line_r, lb_tag0, lb_tag1,
                      px, prep_q_count, row_cache_misses[13:0]};

endmodule

// One write port and one registered-address read port map directly to a
// Cyclone V M10K.  The behavioral branch keeps Verilator identical to the
// previous RTL model while synthesis uses the vendor RAM primitive.
module view2_linebuf(
  input  logic       clk,
  input  logic       we,
  input  logic [7:0] waddr,
  input  logic [13:0] wdata,
  input  logic [7:0] raddr,
  output logic [13:0] rdata
);
`ifdef SYNTHESIS
  altsyncram #(
    .operation_mode("DUAL_PORT"), .width_a(14), .widthad_a(8),
    .numwords_a(256), .width_b(14), .widthad_b(8), .numwords_b(256),
    .outdata_reg_b("UNREGISTERED"), .address_reg_b("CLOCK0"),
    .read_during_write_mode_mixed_ports("DONT_CARE"),
    .ram_block_type("M10K")
  ) ram (
    .clock0(clk), .wren_a(we), .address_a(waddr), .data_a(wdata),
    .address_b(raddr), .q_b(rdata)
  );
`else
  logic [13:0] mem [0:255];
  always_ff @(posedge clk) begin
    if (we) mem[waddr] <= wdata;
    rdata <= mem[raddr];
  end
`endif
endmodule
