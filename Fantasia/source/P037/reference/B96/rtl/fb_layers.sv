// fb_layers.sv — bitmap layers + palette + final compositor.
//
// Composition (MAME screen_update_backgrounds / screen_update):
//   bg pen = 2048 + ((word & 0xFFFE) >> 1)                      (always opaque)
//   fg pen = word & 0x7FF, visible iff !(palette[pen] & 1)
//   tiles: winner = layer1 if (l1v && (!l0v || cat1 >= cat0)) else layer0;
//          pen = 0x400 + color*16 + pen   (pen 0 never stored => invalid)
//   sprites on top: pen = 0x100 + color*16 + pen
//
// Pipeline (ce_pix at T0): T1 line buffers + palette read of fg pen,
// T2 fg transparency + tile winner, T3 sprite/tile select,
// T4 palette read of final pen, T5 RGB expansion + output strobe.
module fb_layers
  import fantasia_pkg::*;
(
    input  logic clk,
    input  logic reset,

    input  logic [10:0] pal_addr,
    input  logic        pal_wr,
    input  logic [15:0] pal_dout,
    input  logic [1:0]  pal_be,
    output logic [15:0] pal_din,

    output logic [22:0] mr_addr,
    output logic        mr_req,
    input  logic        mr_ack,
    input  logic [15:0] mr_q,

    output logic [22:0] br_addr,
    output logic        br_req,
    input  logic        br_busy,
    input  logic        br_valid,
    input  logic [31:0] br_q,
    input  logic        br_done,


    input  logic        prep_go,
    input  logic [8:0]  prep_line,
    output logic        prep_busy,
    input  logic        ce_pix,
    // Physical raster coordinates remain monotonic for MiSTer sync/output.
    input  logic [8:0]  hcount,
    input  logic [8:0]  vcount,
    // Source coordinates may be flipped by the board's native control latch.
    input  logic [8:0]  source_x,
    input  logic [8:0]  source_y,
    input  logic        video_on,
    input  logic        disp_start,

    input  logic [13:0] lb0,   // {valid, cat[2:0], color[5:0], pen[3:0]}
    input  logic [13:0] lb1,
    input  logic [10:0] slb,   // {valid, color[5:0], pen[3:0]}
    input  logic [2:0]  debug_view,

    output logic        out_ce,
    output logic [8:0]  out_x,
    output logic [8:0]  out_y,
    output logic        out_on,
    output logic [15:0] out_pen,
    output logic [23:0] out_rgb,
    output logic        debug_line_miss,
    output logic [63:0] debug_bus
);

  // The compositor now fetches bitmap lines exclusively through the burst
  // port below. Keep the legacy single-word port quiescent and fully driven
  // so Quartus cannot infer an unknown address on an interface that never requests.
  assign mr_addr = 23'd0;

  // Palette: one logical copy of every bit, split into RGB high byte,
  // RGB low seven bits, and foreground transparency. Video reads from
  // the bit bank and color banks independently, including during a
  // native/compatibility refresh transition when T1 and T4 can coincide.
  logic [7:0] pal_cpu_high, pal_video_high;
  logic [6:0] pal_cpu_low, pal_video_low;
  logic pal_cpu_trans, pal_video_trans;
  assign pal_din = {pal_cpu_high,pal_cpu_low,pal_cpu_trans};
  baz_palette_collision_free_lane #(.WIDTH(8)) ph(
    .clk(clk),.cpu_rd(!pal_wr),.cpu_wr(pal_wr && pal_be[1]),
    .cpu_addr(pal_addr),.cpu_d(pal_dout[15:8]),.cpu_q(pal_cpu_high),
    .video_rd(ce_d4),.video_addr(pen3[10:0]),.video_q(pal_video_high));
  baz_palette_collision_free_lane #(.WIDTH(7)) pl(
    .clk(clk),.cpu_rd(!pal_wr),.cpu_wr(pal_wr && pal_be[0]),
    .cpu_addr(pal_addr),.cpu_d(pal_dout[7:1]),.cpu_q(pal_cpu_low),
    .video_rd(ce_d4),.video_addr(pen3[10:0]),.video_q(pal_video_low));
  baz_palette_collision_free_lane #(.WIDTH(1)) pt(
    .clk(clk),.cpu_rd(!pal_wr),.cpu_wr(pal_wr && pal_be[0]),
    .cpu_addr(pal_addr),.cpu_d(pal_dout[0]),.cpu_q(pal_cpu_trans),
    .video_rd(ce_d1),.video_addr(fg_q[10:0]),.video_q(pal_video_trans));

  // Local VRAM is the authoritative bitmap. Both planes are read at the
  // same source pixel; no burst groups, scanline prefetch, or stale bank tags.
  assign mr_req=1'b0;
  assign br_req=1'b0;
  assign prep_busy=1'b0;
  assign debug_line_miss=1'b0;
  assign br_addr={7'd0,source_y[7:0],(source_x==9'd256 ? 8'd255 : source_x[7:0])};

  // ---------------- compositor pipeline ----------------
  logic ce_d1, ce_d2, ce_d3, ce_d4, ce_d5;
  always_ff @(posedge clk) begin
    ce_d1 <= ce_pix; ce_d2 <= ce_d1; ce_d3 <= ce_d2; ce_d4 <= ce_d3; ce_d5 <= ce_d4;
    if (reset) begin ce_d1 <= 0; ce_d2 <= 0; ce_d3 <= 0; ce_d4 <= 0; ce_d5 <= 0; end
  end

  // The renderer's source coordinate is stable for >=8 system cycles.
  // The local dual-port RAM returns both 16-bit words ahead of the CE edge.
  logic [15:0] bg_q,fg_q;
  logic bitmap_match_q,bitmap_match1;
  always_ff @(posedge clk)if(ce_pix)begin
    bg_q<=br_q[31:16];fg_q<=br_q[15:0];bitmap_match_q<=br_valid;
  end

  // palette read #1: fg pen transparency test
  wire [0:0] pal_q = pal_video_trans;

  // T1: capture layer inputs
  logic [15:0] bg1, fg1;
  logic [13:0] l01, l11;
  logic [10:0] s1;
  logic [8:0]  x1, y1;
  logic        on1;
  always_ff @(posedge clk) if (ce_d1) begin
    bg1 <= bg_q; fg1 <= fg_q;
    bitmap_match1 <= bitmap_match_q;
    l01 <= lb0;  l11 <= lb1; s1 <= slb;
    x1  <= hcount; y1 <= vcount;
    // Align DE with the source pixel read at T0. At T1 the raw raster has already advanced one pixel.
    // Valid source pixels therefore appear as hcount 1..256; hcount 0 is the previous line's blank pixel.
    on1 <= (hcount >= 9'd1) && (hcount <= 9'd256) && (vcount < 9'd224);
  end

  // T2: fg transparency + tile winner
  logic [15:0] pen2;
  logic [15:0] fgpen2, bgpen2;
  logic        fgv2;
  logic        tany2;
  logic        l1v2;   // Fantasia VIEW2 layer 1 blocks sprites where valid
  logic [13:0] tw2;
  logic [10:0] s2;
  logic [8:0]  x2, y2;
  logic        on2;
  always_ff @(posedge clk) if (ce_d2) begin
    pen2   <= !bitmap_match1 ? 16'd2048 :
               !(pal_q[0]) ? {5'd0, fg1[10:0]}
                            : (16'd2048 + {8'd0, bg1[15:1]});
    fgpen2 <= {5'd0, fg1[10:0]};
    bgpen2 <= bitmap_match1 ? (16'd2048 + {8'd0, bg1[15:1]}) : 16'd2048;
    fgv2   <= bitmap_match1 && !(pal_q[0]);
    tany2 <= l01[13] | l11[13];
    l1v2  <= l11[13];
    tw2   <= (l11[13] && (!l01[13] || l11[12:10] >= l01[12:10])) ? l11 : l01;
    s2    <= s1;
    x2 <= x1; y2 <= y1; on2 <= on1;
  end

  // T3: sprite / tile / bitmap select
  logic [15:0] pen3;
  logic [8:0]  x3, y3;
  logic        on3, probe_blank3;
  always_ff @(posedge clk) if (ce_d3) begin
    // Non-invasive source discriminator. Mode 0 is bit-for-bit the normal
    // compositor; the other modes only alter the final mux so hardware can
    // identify whether corruption originates in FG/BG, VU-002, or VIEW2.
    probe_blank3 <= 1'b0;
    unique case (debug_view)
      3'd1: begin // foreground bitmap only
        if (fgv2) pen3 <= fgpen2;
        else begin pen3 <= 16'd0; probe_blank3 <= 1'b1; end
      end
      3'd2: begin // sprites only
        if (s2[10]) pen3 <= 16'h100 + {8'd0, s2[9:4], 4'd0} + {12'd0, s2[3:0]};
        else begin pen3 <= 16'd0; probe_blank3 <= 1'b1; end
      end
      3'd3: begin // VIEW2 only
        if (tany2) pen3 <= 16'h400 + {8'd0, tw2[9:4], 4'd0} + {12'd0, tw2[3:0]};
        else begin pen3 <= 16'd0; probe_blank3 <= 1'b1; end
      end
      3'd4: pen3 <= bgpen2; // background bitmap only
      3'd5: begin // no foreground bitmap
        if (l1v2) pen3 <= 16'h400 + {8'd0, tw2[9:4], 4'd0} + {12'd0, tw2[3:0]};
        else if (s2[10]) pen3 <= 16'h100 + {8'd0, s2[9:4], 4'd0} + {12'd0, s2[3:0]};
        else if (tany2) pen3 <= 16'h400 + {8'd0, tw2[9:4], 4'd0} + {12'd0, tw2[3:0]};
        else pen3 <= bgpen2;
      end
      3'd6: begin // no sprites
        if (l1v2) pen3 <= 16'h400 + {8'd0, tw2[9:4], 4'd0} + {12'd0, tw2[3:0]};
        else if (tany2) pen3 <= 16'h400 + {8'd0, tw2[9:4], 4'd0} + {12'd0, tw2[3:0]};
        else pen3 <= pen2;
      end
      3'd7: begin // no VIEW2
        if (s2[10]) pen3 <= 16'h100 + {8'd0, s2[9:4], 4'd0} + {12'd0, s2[3:0]};
        else pen3 <= pen2;
      end
      default: begin
        // Fantasia's VIEW2 layer 1 has priority over VU-002 sprites on the
        // continue/high-score presentation; layer 0 remains below sprites.
        if (l1v2) pen3 <= 16'h400 + {8'd0, tw2[9:4], 4'd0} + {12'd0, tw2[3:0]};
        else if (s2[10]) pen3 <= 16'h100 + {8'd0, s2[9:4], 4'd0} + {12'd0, s2[3:0]};
        else if (tany2) pen3 <= 16'h400 + {8'd0, tw2[9:4], 4'd0} + {12'd0, tw2[3:0]};
        else pen3 <= pen2;
      end
    endcase
    x3 <= x2; y3 <= y2; on3 <= on2;
  end

  // T4: palette read #2 for the final pen
  logic [15:0] pen4;
  logic [8:0]  x4, y4;
  logic        on4, probe_blank4;
  wire [15:1] pal_q2 = {pal_video_high,pal_video_low};
  always_ff @(posedge clk) begin
    if (ce_d4) begin
      pen4 <= pen3;
      probe_blank4 <= probe_blank3;
      x4 <= x3; y4 <= y3; on4 <= on3;
    end
  end

  // T5: RGB expansion
  function automatic logic [7:0] pal5(input logic [4:0] v);
    pal5 = {v, v[4:2]};   // (v<<3)|(v>>2)
  endfunction

  // pal5bit channel order per MAME expro02_palette: the fixed 2048+ lookup is
  // set_pen_color(2048+i, i[9:5], i[14:10], i[4:0]) with i = bg word[15:1].
  // pen4 carries the +2048, so the index must be recovered before the split —
  // bit 11 of the additive constant would otherwise pollute the green field.
  logic [14:0] bg_i;
  assign bg_i = pen4[14:0] - 15'd2048;

  logic [4:0] dr, dg, db;
  assign dr = bg_i[9:5];
  assign dg = bg_i[14:10];
  assign db = bg_i[4:0];

  always_ff @(posedge clk) if (ce_d5) begin
    out_pen <= pen4;
    // Pixel data emerges one X count late and one raster line early relative
    // to the coordinate tags carried through the pipeline.  Re-phase the
    // tags so simulation capture and the MiSTer output describe the same
    // source pixel.
    out_x   <= x4 - 9'd1;
    // y4 is already aligned with the raster line that consumed this pixel.
    // The extra line here shifted the title CREDIT glyph one row downward.
    out_y   <= y4;
    out_on  <= on4;
    if (probe_blank4)
      out_rgb <= 24'h000000;
    else if (pen4 >= 16'd2048)
      out_rgb <= {pal5(dr), pal5(dg), pal5(db)};
    else
      // palette RAM is GRBx_555 (G high): pen is R=w[10:6], G=w[15:11], B=w[5:1]
      out_rgb <= {pal5(pal_q2[10:6]), pal5(pal_q2[15:11]), pal5(pal_q2[5:1])};
  end
  assign out_ce = ce_d5;
  assign debug_bus=64'd0;

endmodule


// One pending write encodes the only value not yet in this bank. It
// is architecturally visible via forwarding after its acceptance edge.
// A CPU write commits the previous pending write and captures the new
// one; otherwise the video port retires it whenever that port is idle.
// No reset clears pal RAM or the pending architectural value: the B47
// baseline retains palette writes across CPU/reset and initializes only
// at configuration. Physical ports never access the same location when
// either is writing. Therefore old/new/unknown mixed-port RDW behavior
// cannot affect the image; no double-write case exists at any address.
module baz_palette_collision_free_lane #(parameter WIDTH=8)
(
  input logic clk,
  input logic cpu_rd, cpu_wr,
  input logic [10:0] cpu_addr,
  input logic [WIDTH-1:0] cpu_d,
  output wire [WIDTH-1:0] cpu_q,
  input logic video_rd,
  input logic [10:0] video_addr,
  output wire [WIDTH-1:0] video_q
);
  logic pending=1'b0;
  logic [10:0] p_addr='0;
  logic [WIDTH-1:0] p_data='0;
  wire a_wr = cpu_wr && pending;
  wire b_wr = !cpu_wr && pending && !video_rd;
  wire cpu_hit = pending && cpu_addr==p_addr;
  wire vid_hit = pending && video_addr==p_addr;
  wire a_rd = cpu_rd && !cpu_hit;
  wire b_rd = video_rd && !vid_hit;
  wire [10:0] a_addr = a_wr ? p_addr : cpu_addr;
  wire [10:0] b_addr = b_wr ? p_addr : video_addr;
  logic [WIDTH-1:0] a_q,b_q,a_forward,b_forward;
  logic a_hit_q,b_hit_q;
  // Explicit Cyclone V RAM configuration mirrors the existing bitmap
  // primitive's clock and data registration. User reads/writes are always
  // exclusive at the physical ports; no RDW behavior is relied upon.
`ifdef SYNTHESIS
  altsyncram #(
    .operation_mode("BIDIR_DUAL_PORT"), .intended_device_family("Cyclone V"),
    .ram_block_type("M10K"), .width_a(WIDTH), .widthad_a(11), .numwords_a(2048),
    .width_b(WIDTH), .widthad_b(11), .numwords_b(2048),
    .width_byteena_a(1), .width_byteena_b(1),
    .address_reg_b("CLOCK0"), .rdcontrol_reg_b("CLOCK0"),
    .indata_reg_b("CLOCK0"), .wrcontrol_wraddress_reg_b("CLOCK0"), .byteena_reg_b("CLOCK0"),
    .outdata_reg_a("UNREGISTERED"), .outdata_reg_b("UNREGISTERED"),
    .clock_enable_input_a("BYPASS"), .clock_enable_input_b("BYPASS"),
    .clock_enable_output_a("BYPASS"), .clock_enable_output_b("BYPASS"),
    .read_during_write_mode_port_a("NEW_DATA_NO_NBE_READ"),
    .read_during_write_mode_port_b("NEW_DATA_NO_NBE_READ"),
    .read_during_write_mode_mixed_ports("DONT_CARE"), .power_up_uninitialized("FALSE")
  ) ram(
    .clock0(clk),.clock1(1'b1),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),
    .aclr0(1'b0),.aclr1(1'b0),.address_a(a_addr),.address_b(b_addr),.data_a(p_data),.data_b(p_data),
    .wren_a(a_wr),.wren_b(b_wr),.rden_a(a_rd),.rden_b(b_rd),
    .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),
    .q_a(a_q),.q_b(b_q),.eccstatus()
  );
`else
  // One behavioral storage object, separate port processes (plain always
  // rather than always_ff because two independent processes write mem).
  (* ramstyle = "M10K, no_rw_check" *) logic [WIDTH-1:0] mem [0:2047];
  initial begin
    for (int i=0;i<2048;i=i+1) mem[i]='0;
  end
  always @(posedge clk) begin
    if (a_wr) mem[a_addr] <= p_data;
    else if (a_rd) a_q <= mem[a_addr];
  end
  always @(posedge clk) begin
    if (b_wr) mem[b_addr] <= p_data;
    else if (b_rd) b_q <= mem[b_addr];
  end
`endif
  always_ff @(posedge clk) begin
    if (cpu_rd) begin
      a_hit_q <= cpu_hit;
      if (cpu_hit) a_forward <= p_data;
    end
    if (video_rd) begin
      b_hit_q <= vid_hit;
      if (vid_hit) b_forward <= p_data;
    end
    if (cpu_wr) begin pending <= 1'b1; p_addr <= cpu_addr; p_data <= cpu_d; end
    else if (b_wr) pending <= 1'b0;
  end
  assign cpu_q = a_hit_q ? a_forward : a_q;
  assign video_q = b_hit_q ? b_forward : b_q;
`ifdef PALETTE_COLLISION_ASSERTS
  always @(posedge clk) begin
    if ((cpu_rd && cpu_wr) || (a_wr && a_rd) || (b_wr && b_rd) ||
        (a_wr && b_wr) || (a_wr && b_rd && a_addr==b_addr) ||
        (b_wr && a_rd && b_addr==a_addr))
      $fatal(1,"palette physical RAM collision or illegal CPU command");
  end
`endif
endmodule
