// Based on MAME segas16b_v.cpp, segas16b.cpp, segaic16.cpp, sega16sp.cpp (Aaron Giles, Nicola Salmoria and others, BSD-3-Clause)
module s16b_video
#(
    parameter int TILE_CACHE = 1
)
(
    input  logic        clk,
    input  logic        rst,

    input  logic        vctl_flip,
    input  logic        vctl_disp_en,
    input  logic  [2:0] tile_bank0,
    input  logic  [2:0] tile_bank1,
    input  logic        tilemap_alt,
    input  logic [14:0] til_code_mask,
    input  logic  [4:0] spr_numbanks,
    input  logic        spr_bank_alt,
    input  logic        pal_philko,
    input  logic        bpp4,
    input  logic        bl_lat,
    input  logic [95:0] bl_regs,            // {BS12, BS8, BS4, BS0, BP3, BP1}
    input  logic        spr_256,
    input  logic        spr_org_boot,
    input  logic        crt_flip,
    input  logic  [3:0] h_adj,
    input  logic  [3:0] v_adj,

    output logic        ce_pix,
    output logic  [7:0] video_r,
    output logic  [7:0] video_g,
    output logic  [7:0] video_b,
    output logic        video_hs,
    output logic        video_vs,
    output logic        video_hblank,
    output logic        video_vblank,
    output logic        vid_overrun,

    output ram_pool_pkg::pram_i_t       p_tile_hi_i,
    input  ram_pool_pkg::pram_o_t       p_tile_hi_o,
    output ram_pool_pkg::pram_i_t       p_tile_lo_i,
    input  ram_pool_pkg::pram_o_t       p_tile_lo_o,
    output ram_pool_pkg::pram_i_t       p_text_hi_i,
    input  ram_pool_pkg::pram_o_t       p_text_hi_o,
    output ram_pool_pkg::pram_i_t       p_text_lo_i,
    input  ram_pool_pkg::pram_o_t       p_text_lo_o,
    output ram_pool_pkg::pram_i_t       p_pal_hi_i,
    input  ram_pool_pkg::pram_o_t       p_pal_hi_o,
    output ram_pool_pkg::pram_i_t       p_pal_lo_i,
    input  ram_pool_pkg::pram_o_t       p_pal_lo_o,
    output ram_pool_pkg::pram_i_t       p_spr_hi_i,
    input  ram_pool_pkg::pram_o_t       p_spr_hi_o,
    output ram_pool_pkg::pram_i_t       p_spr_lo_i,
    input  ram_pool_pkg::pram_o_t       p_spr_lo_o,
    output ram_pool_pkg::pram_i_t       p_slb_lo_i,
    input  ram_pool_pkg::pram_o_t       p_slb_lo_o,
    output ram_pool_pkg::pram_i_t       p_slb_hi_i,
    input  ram_pool_pkg::pram_o_t       p_slb_hi_o,
    output ram_pool_pkg::pram_i_t       p_tlb_lo_i,
    input  ram_pool_pkg::pram_o_t       p_tlb_lo_o,
    output ram_pool_pkg::pram_i_t       p_tlb_hi_i,
    input  ram_pool_pkg::pram_o_t       p_tlb_hi_o,
    output ram_pool_pkg::pram_i_t [7:0] p_tcl_i,
    input  ram_pool_pkg::pram_o_t [7:0] p_tcl_o,
    output ram_pool_pkg::pram_i_t       p_tct_lo_i,
    input  ram_pool_pkg::pram_o_t       p_tct_lo_o,
    output ram_pool_pkg::pram_i_t       p_tct_hi_i,
    input  ram_pool_pkg::pram_o_t       p_tct_hi_o,

    output logic        til_req,
    output logic [19:0] til_a,
    input  logic        til_take,
    input  logic        til_rdy,
    output logic        spr_req,
    output logic [20:0] spr_a,
    input  logic        spr_take,
    input  logic        spr_rdy,
    input  logic [63:0] drom_q
);

    localparam logic [8:0] HC_LAST = 9'd399;
    localparam logic [8:0] VC_LAST = 9'd261;
    localparam logic [8:0] HS_BEG  = 9'd336;
    localparam logic [8:0] VS_BEG  = 9'd232;
    wire  [8:0] hs_at = HS_BEG + {{5{h_adj[3]}}, h_adj};
    wire  [8:0] vs_at = VS_BEG + {{5{v_adj[3]}}, v_adj};

    logic  [2:0] ph;
    logic  [8:0] hc;
    logic  [8:0] vc;
    logic [10:0] init_cnt;
    wire         init_done = init_cnt[10];

    assign ce_pix = (ph == 3'd7);

    always_ff @(posedge clk) begin
        if (rst) begin
            ph <= 3'd0; hc <= 9'd0; vc <= VC_LAST; init_cnt <= 11'd0;
        end
        else if (!init_done) init_cnt <= init_cnt + 11'd1;
        else begin
            ph <= ph + 3'd1;
            if (ph == 3'd7) begin
                if (hc == HC_LAST) begin
                    hc <= 9'd0;
                    vc <= (vc == VC_LAST) ? 9'd0 : vc + 9'd1;
                end
                else hc <= hc + 9'd1;
            end
        end
    end

    logic        t_busy, s_busy;
    logic  [8:0] t_next, s_next;
    logic  [8:0] t_cur, s_cur;
    logic        t_over, s_over;
    wire         line_st  = init_done && ph == 3'd0 && hc == 9'd0;
    wire         t_lead   = (vc == VC_LAST) ? (t_next <= 9'd1) : ((vc < 9'd224) && (t_next <= vc + 9'd2));
    wire         s_lead   = (vc == VC_LAST) ? (s_next <= 9'd1) : (vc == 9'd260) ? (s_next == 9'd0) :
                            ((vc < 9'd224) && (s_next <= vc + 9'd2));
    wire         t_warm   = line_st && vc == 9'd260 && !t_busy;
    wire         t_go     = init_done && !t_busy && t_next < 9'd224 && t_lead && !line_st;
    wire         s_go     = init_done && !s_busy && s_next < 9'd224 && s_lead && !line_st;
    wire  [7:0]  t_src    = crt_flip ? (8'd223 - t_next[7:0]) : t_next[7:0];
    wire  [7:0]  s_src    = crt_flip ? (8'd223 - s_next[7:0]) : s_next[7:0];
    wire  [1:0]  t_slot   = 2'(t_next % 9'd3);
    wire  [1:0]  s_slot   = 2'(s_next % 9'd3);
    wire         t_late   = line_st && vc < 9'd224 && (t_next <= vc || (t_busy && t_cur == vc));
    wire         s_late   = line_st && vc < 9'd224 && (s_next <= vc || (s_busy && s_cur == vc));
    logic        t_warm_run;
    wire         t_abort  = (t_late && t_busy && t_cur == vc) || (line_st && vc == VC_LAST && t_busy && t_warm_run);
    wire         s_abort  = s_late && s_busy && s_cur == vc;

    always_ff @(posedge clk) begin
        if (rst) begin
            t_next <= 9'd224; t_cur <= 9'd0; t_over <= 1'b0; t_warm_run <= 1'b0;
            s_next <= 9'd0; s_cur <= 9'd0; s_over <= 1'b0;
        end
        else begin
            t_over <= t_late;
            s_over <= s_late;
            if (t_warm) t_warm_run <= 1'b1;
            else if (!t_busy || t_go) t_warm_run <= 1'b0;
            if (line_st && vc == VC_LAST) t_next <= 9'd0;
            else if (t_late) t_next <= vc + 9'd1;
            else if (t_go) begin t_cur <= t_next; t_next <= t_next + 9'd1; end
            if (line_st && vc == 9'd260) s_next <= 9'd0;
            else if (s_late) s_next <= vc + 9'd1;
            else if (s_go) begin s_cur <= s_next; s_next <= s_next + 9'd1; end
        end
    end

    assign vid_overrun = t_over | s_over;

    logic [14:0] tr_addr;
    logic [10:0] tx_addr;
    logic  [9:0] tlb_ra;
    logic [13:0] tlb_rq;
    ram_pool_pkg::pram_i_t [11:0] tp_i;
    ram_pool_pkg::pram_o_t [11:0] tp_o;

    always_comb begin
        tp_o[0] = p_tlb_lo_o;
        tp_o[1] = p_tlb_hi_o;
        for (int k = 0; k < 8; k++) tp_o[2 + k] = p_tcl_o[k];
        tp_o[10] = p_tct_lo_o;
        tp_o[11] = p_tct_hi_o;
    end

    s16b_vid_tile #(.TILE_CACHE(TILE_CACHE)) u_tile
    (
        .clk(clk), .rst(rst),
        .go(t_go | t_warm), .latch(t_warm || t_next == 9'd0), .warm(t_warm),
        .sy(t_warm ? (crt_flip ? 8'd223 : 8'd0) : t_src), .slot(t_slot), .abort_req(t_abort), .flip(vctl_flip),
        .alt_fmt(tilemap_alt), .bank0(tile_bank0), .bank1(tile_bank1), .code_mask(til_code_mask),
        .bpp4(bpp4), .bl_lat(bl_lat), .bl_regs(bl_regs),
        .busy(t_busy),
        .tr_addr(tr_addr), .tr_q({p_tile_hi_o.b_q, p_tile_lo_o.b_q}),
        .tx_addr(tx_addr), .tx_q({p_text_hi_o.b_q, p_text_lo_o.b_q}),
        .til_req(til_req), .til_a(til_a), .til_take(til_take), .til_rdy(til_rdy), .drom_q(drom_q),
        .lb_ra(tlb_ra), .lb_rq(tlb_rq),
        .tp_i(tp_i), .tp_o(tp_o)
    );

    logic [10:0] sp_addr;
    logic  [9:0] slb_a_addr;
    logic        slb_a_we;
    logic [11:0] slb_a_d;

    s16b_vid_spr u_spr
    (
        .clk(clk), .rst(rst),
        .go(s_go), .sy(s_src), .slot(s_slot), .abort_req(s_abort), .flip(vctl_flip), .numbanks(spr_numbanks),
        .bank_alt(spr_bank_alt), .spr_256(spr_256), .org_boot(spr_org_boot), .busy(s_busy),
        .sp_addr(sp_addr), .sp_q({p_spr_hi_o.b_q, p_spr_lo_o.b_q}),
        .spr_req(spr_req), .spr_a(spr_a), .spr_take(spr_take), .spr_rdy(spr_rdy), .drom_q(drom_q),
        .lb_addr(slb_a_addr), .lb_we(slb_a_we), .lb_d(slb_a_d)
    );

    wire        act    = (hc < 9'd320) && (vc < 9'd224);
    wire  [8:0] xr     = crt_flip ? (9'd319 - hc) : hc;
    wire  [1:0] d_slot = 2'(vc % 9'd3);
    wire  [9:0] d_base = {d_slot, 8'd0} + {2'd0, d_slot, 6'd0};

    logic  [9:0] slb_b_addr;
    logic        slb_b_we;
    logic [11:0] pal_addr;
    logic        eff_q;
    logic        den_q;
    logic  [7:0] rgb_r, rgb_g, rgb_b;

    wire  [11:0] sq      = {p_slb_hi_o.b_q[3:0], p_slb_lo_o.b_q};
    wire   [2:0] t_thr   = tlb_rq[13:11];
    wire  [10:0] t_pen   = tlb_rq[10:0];
    wire         sp_vis  = (sq[3:0] != 4'd0) && ({1'b0, sq[11:10]} >= t_thr);
    wire         sp_shd  = sp_vis && (sq[9:4] == 6'h3f);

    wire  [15:0] pal_q   = {p_pal_hi_o.b_q, p_pal_lo_o.b_q};
    wire  [15:0] pal_w   = pal_philko ? {pal_q[15], pal_q[0], pal_q[5], pal_q[10], pal_q[4:1], pal_q[9:6], pal_q[14:11]}
                                      : pal_q;
    logic  [7:0] pw_r, pw_g, pw_b;

    s16a_vid_pal u_pal (.w(pal_w), .effect(eff_q), .r(pw_r), .g(pw_g), .b(pw_b));

    always_ff @(posedge clk) begin
        if (rst || !init_done) begin
            slb_b_addr <= init_cnt[9:0];
            slb_b_we   <= !rst;
        end
        else begin
            case (ph)
                3'd0: begin
                    tlb_ra     <= d_base + {1'b0, xr};
                    slb_b_addr <= d_base + {1'b0, xr};
                    slb_b_we   <= 1'b0;
                end
                3'd2: begin
                    if (sp_vis && !sp_shd) pal_addr <= {bpp4, !bpp4, sq[9:0]};
                    else                   pal_addr <= {1'b0, t_pen};
                    eff_q    <= sp_shd;
                    den_q    <= vctl_disp_en;
                    slb_b_we <= act;
                end
                3'd3: slb_b_we <= 1'b0;
                3'd4: begin
                    rgb_r <= pw_r; rgb_g <= pw_g; rgb_b <= pw_b;
                end
                default: ;
            endcase
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            video_r <= 8'd0; video_g <= 8'd0; video_b <= 8'd0;
            video_hs <= 1'b0; video_vs <= 1'b0; video_hblank <= 1'b1; video_vblank <= 1'b1;
        end
        else if (ph == 3'd7) begin
            video_hblank <= (hc >= 9'd320);
            video_vblank <= (vc >= 9'd224);
            video_hs     <= (hc >= hs_at) && (hc < hs_at + 9'd32);
            video_vs     <= (vc >= vs_at) && (vc < vs_at + 9'd3);
            if (act && den_q) begin
                video_r <= rgb_r; video_g <= rgb_g; video_b <= rgb_b;
            end
            else begin
                video_r <= 8'd0; video_g <= 8'd0; video_b <= 8'd0;
            end
        end
    end

    always_comb begin
        p_tile_hi_i = '0; p_tile_lo_i = '0; p_text_hi_i = '0; p_text_lo_i = '0;
        p_pal_hi_i  = '0; p_pal_lo_i  = '0; p_spr_hi_i  = '0; p_spr_lo_i  = '0;
        p_slb_lo_i  = '0; p_slb_hi_i  = '0;
        p_tile_hi_i.b_addr = {1'b0, tr_addr};
        p_tile_lo_i.b_addr = {1'b0, tr_addr};
        p_text_hi_i.b_addr = {5'd0, tx_addr};
        p_text_lo_i.b_addr = {5'd0, tx_addr};
        p_pal_hi_i.b_addr  = {4'd0, pal_addr};
        p_pal_lo_i.b_addr  = {4'd0, pal_addr};
        p_spr_hi_i.b_addr  = {5'd0, sp_addr};
        p_spr_lo_i.b_addr  = {5'd0, sp_addr};
        p_slb_lo_i.a_addr  = {6'd0, slb_a_addr};
        p_slb_lo_i.a_d     = slb_a_d[7:0];
        p_slb_lo_i.a_we    = slb_a_we;
        p_slb_hi_i.a_addr  = {6'd0, slb_a_addr};
        p_slb_hi_i.a_d     = {4'd0, slb_a_d[11:8]};
        p_slb_hi_i.a_we    = slb_a_we;
        p_slb_lo_i.b_addr  = {6'd0, slb_b_addr};
        p_slb_hi_i.b_addr  = {6'd0, slb_b_addr};
        p_slb_lo_i.b_we    = slb_b_we;
        p_slb_hi_i.b_we    = slb_b_we;
        p_tlb_lo_i = tp_i[0];
        p_tlb_hi_i = tp_i[1];
        for (int k = 0; k < 8; k++) p_tcl_i[k] = tp_i[2 + k];
        p_tct_lo_i = tp_i[10];
        p_tct_hi_i = tp_i[11];
    end

    wire unused_ok = &{1'b0, t_busy, s_busy, p_tile_hi_o.a_q, p_tile_lo_o.a_q, p_text_hi_o.a_q, p_text_lo_o.a_q,
                       p_pal_hi_o.a_q, p_pal_lo_o.a_q, p_spr_hi_o.a_q, p_spr_lo_o.a_q, p_slb_lo_o.a_q, p_slb_hi_o.a_q,
                       p_slb_hi_o.b_q[7:4]};

endmodule
