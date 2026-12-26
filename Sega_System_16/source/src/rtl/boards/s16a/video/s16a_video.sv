// Based on MAME segas16a.cpp, segaic16.cpp, sega16sp.cpp (Aaron Giles, Nicola Salmoria and others, BSD-3-Clause)
module s16a_video
#(
    parameter int TILE_CACHE = 1      // tile row cache in s16a_vid_tile (1 = on)
)
(
    input  logic        clk,
    input  logic        rst,

    input  logic        ppi_flip,
    input  logic        ppi_disp_en,
    input  logic        ppi_pc1,
    input  logic        ppi_pc2,
    input  logic        crt_flip,
    input  logic  [3:0] spr_numbanks,
    input  logic [12:0] gfx_code_mask,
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

    output ram_pool_pkg::pram_i_t [27:0] pr_i,
    input  ram_pool_pkg::pram_o_t [27:0] pr_o,

    output logic        til_req,
    output logic [17:0] til_a,
    input  logic        til_take,
    input  logic        til_rdy,
    output logic        spr_req,
    output logic [18:0] spr_a,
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

    wire [8:0] p_line   = (vc == VC_LAST) ? 9'd0 : vc + 9'd1;
    wire       prep_go  = init_done && ph == 3'd0 && hc == 9'd0 && p_line < 9'd224;
    wire [7:0] p_src    = crt_flip ? (8'd223 - p_line[7:0]) : p_line[7:0];
    wire       p_bank   = p_line[0];

    logic        t_busy, t_over, s_busy, s_over;
    assign vid_overrun = t_over | s_over;

    logic [13:0] tr_addr;
    logic [10:0] tx_addr;
    logic  [9:0] tlb_ra;
    logic [12:0] tlb_rq;
    ram_pool_pkg::pram_i_t [11:0] tp_i;

    s16a_vid_tile #(.TILE_CACHE(TILE_CACHE)) u_tile
    (
        .clk(clk), .rst(rst),
        .go(prep_go), .sy(p_src), .bank(p_bank), .flip(ppi_flip),
        .colscroll(~ppi_pc2), .rowscroll(~ppi_pc1), .code_mask(gfx_code_mask),
        .busy(t_busy), .overrun(t_over),
        .tr_addr(tr_addr), .tr_q({pr_o[2].b_q, pr_o[3].b_q}),
        .tx_addr(tx_addr), .tx_q({pr_o[4].b_q, pr_o[5].b_q}),
        .til_req(til_req), .til_a(til_a), .til_take(til_take), .til_rdy(til_rdy), .drom_q(drom_q),
        .lb_ra(tlb_ra), .lb_rq(tlb_rq),
        .tp_i(tp_i), .tp_o(pr_o[27:16])
    );

    logic  [9:0] sp_addr;
    logic  [9:0] slb_a_addr;
    logic        slb_a_we;
    logic [11:0] slb_a_d;

    s16a_vid_spr u_spr
    (
        .clk(clk), .rst(rst),
        .go(prep_go), .sy(p_src), .bank(p_bank), .flip(ppi_flip), .numbanks(spr_numbanks),
        .busy(s_busy), .overrun(s_over),
        .sp_addr(sp_addr), .sp_q({pr_o[8].b_q, pr_o[9].b_q}),
        .spr_req(spr_req), .spr_a(spr_a), .spr_take(spr_take), .spr_rdy(spr_rdy), .drom_q(drom_q),
        .lb_addr(slb_a_addr), .lb_we(slb_a_we), .lb_d(slb_a_d)
    );

    wire        act    = (hc < 9'd320) && (vc < 9'd224);
    wire  [8:0] xr     = crt_flip ? (9'd319 - hc) : hc;

    logic  [9:0] slb_b_addr;
    logic        slb_b_we;
    logic [10:0] pal_addr;
    logic        eff_q;
    logic        den_q;
    logic  [7:0] rgb_r, rgb_g, rgb_b;

    wire  [11:0] sq      = {pr_o[12].b_q[3:0], pr_o[11].b_q};
    wire   [2:0] t_thr   = tlb_rq[12:10];
    wire   [9:0] t_pen   = tlb_rq[9:0];
    wire         sp_vis  = (sq[3:0] != 4'd0) && ({1'b0, sq[11:10]} >= t_thr);
    wire         sp_shd  = sp_vis && (sq[9:4] == 6'h3f);

    wire  [15:0] pal_w   = {pr_o[6].b_q, pr_o[7].b_q};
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
                    tlb_ra     <= {vc[0], xr};
                    slb_b_addr <= {vc[0], xr};
                    slb_b_we   <= 1'b0;
                end
                3'd2: begin
                    if (sp_vis && !sp_shd) pal_addr <= {1'b1, sq[9:0]};
                    else                   pal_addr <= {1'b0, t_pen};
                    eff_q    <= sp_shd;
                    den_q    <= ppi_disp_en;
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
        pr_i = '0;
        pr_i[2].b_addr  = {2'd0, tr_addr};
        pr_i[3].b_addr  = {2'd0, tr_addr};
        pr_i[4].b_addr  = {5'd0, tx_addr};
        pr_i[5].b_addr  = {5'd0, tx_addr};
        pr_i[6].b_addr  = {5'd0, pal_addr};
        pr_i[7].b_addr  = {5'd0, pal_addr};
        pr_i[8].b_addr  = {6'd0, sp_addr};
        pr_i[9].b_addr  = {6'd0, sp_addr};
        pr_i[11].a_addr = {6'd0, slb_a_addr};
        pr_i[11].a_d    = slb_a_d[7:0];
        pr_i[11].a_we   = slb_a_we;
        pr_i[12].a_addr = {6'd0, slb_a_addr};
        pr_i[12].a_d    = {4'd0, slb_a_d[11:8]};
        pr_i[12].a_we   = slb_a_we;
        pr_i[11].b_addr = {6'd0, slb_b_addr};
        pr_i[12].b_addr = {6'd0, slb_b_addr};
        pr_i[11].b_d    = 8'd0;
        pr_i[12].b_d    = 8'd0;
        pr_i[11].b_we   = slb_b_we;
        pr_i[12].b_we   = slb_b_we;
        for (int k = 0; k < 12; k++) pr_i[16 + k] = tp_i[k];
    end

    wire unused_ok = &{1'b0, t_busy, s_busy, pr_o[0], pr_o[1], pr_o[10], pr_o[15:13]};

endmodule
