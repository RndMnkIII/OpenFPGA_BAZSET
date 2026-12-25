// Based on MAME segaic16.cpp (Aaron Giles, Nicola Salmoria and others, BSD-3-Clause)
module s16a_vid_tile
#(
    parameter int TILE_CACHE = 1
)
(
    input  logic        clk,
    input  logic        rst,

    input  logic        go,
    input  logic  [7:0] sy,
    input  logic        bank,
    input  logic        flip,
    input  logic        colscroll,
    input  logic        rowscroll,
    input  logic [12:0] code_mask,
    output logic        busy,
    output logic        overrun,

    output logic [13:0] tr_addr,
    input  logic [15:0] tr_q,
    output logic [10:0] tx_addr,
    input  logic [15:0] tx_q,

    output logic        til_req,
    output logic [17:0] til_a,
    input  logic        til_take,
    input  logic        til_rdy,
    input  logic [63:0] drom_q,

    input  logic  [9:0] lb_ra,
    output logic [12:0] lb_rq,

    output ram_pool_pkg::pram_i_t [11:0] tp_i,
    input  ram_pool_pkg::pram_o_t [11:0] tp_o
);

    logic        lb_we;
    logic  [9:0] lb_wa;
    logic [12:0] lb_wd;

    assign lb_rq = {tp_o[1].b_q[4:0], tp_o[0].b_q};

    logic [255:0] cvalid;
    logic  [7:0] c_ra;
    logic  [1:0] c_rpl;
    logic  [2:0] c_lane;
    logic  [7:0] c_b0, c_b1;
    logic  [7:0] c_b2;
    logic [12:0] c_tq;
    logic        c_vq;
    logic        c_we;
    logic  [7:0] c_wa;
    logic        c_twe;
    logic [12:0] c_twd;
    logic  [7:0] c_twa;

    always_ff @(posedge clk) c_vq <= cvalid[c_ra];

    assign c_tq   = {tp_o[11].a_q[4:0], tp_o[10].a_q};

    localparam logic [3:0] G_IDLE = 4'd0, G_DRAIN = 4'd1, G_PAGE = 4'd2, G_XS = 4'd3, G_YS = 4'd4, G_SEGY = 4'd5,
                           G_ADDR = 4'd6, G_WAIT = 4'd7, G_CAP = 4'd8, G_TAG = 4'd9, G_PUSH = 4'd10, G_TAG2 = 4'd11,
                           G_TAG3 = 4'd12;

    logic  [3:0] gst;
    logic  [1:0] sub;
    logic  [1:0] lay;
    logic        which;

    logic  [7:0] y_u;
    logic        a_bank, a_flip, a_col, a_row;
    logic [12:0] a_mask;
    logic  [7:0] n_sy;
    logic        n_bank, n_flip, n_col, n_row;
    logic [12:0] n_mask;
    logic        pend_go, abort;

    logic  [9:0] scr_x;
    logic  [7:0] scr_y;
    logic [11:0] pg_sel;
    logic  [8:0] x;

    logic  [8:0] s_x;
    logic  [3:0] s_n;
    logic  [2:0] s_ox;
    logic  [2:0] s_gy;

    logic  [8:0] f_x    [0:7];
    logic  [3:0] f_n    [0:7];
    logic  [2:0] f_ox   [0:7];
    logic  [2:0] f_gy   [0:7];
    logic [12:0] f_code [0:7];
    logic  [6:0] f_col  [0:7];
    logic        f_cat  [0:7];
    logic  [1:0] f_lay  [0:7];
    logic  [7:0] f_p0   [0:7];
    logic  [7:0] f_p1   [0:7];
    logic  [7:0] f_p2   [0:7];
    logic  [7:0] f_rdy;
    logic        f_flip [0:7];
    logic  [7:0] f_cidx [0:7];
    logic  [5:0] sidx;
    logic [12:0] p_code;
    logic  [6:0] p_col;
    logic        p_cat;

    logic  [3:0] wp, rp;
    logic  [2:0] mq [0:7];
    logic  [3:0] mw, mi, ma;
    logic  [1:0] ipl, apl;
    logic  [3:0] outst;

    wire         fifo_full = (wp - rp) == 4'd8;
    wire   [2:0] slot_i = mq[mi[2:0]];
    wire   [2:0] slot_a = mq[ma[2:0]];
    wire         can_issue = (mi != mw) && !abort && gst != G_DRAIN;

    assign til_req = can_issue;
    assign til_a   = {ipl, f_code[slot_i], f_gy[slot_i]};

    wire [10:0] pages_idx = (a_flip ? 11'h747 : 11'h74f) - {10'd0, which};
    wire [10:0] xs_idx    = a_row ? (11'h7c0 + {5'd0, y_u[7:3], 1'b0} + {10'd0, which}) : (11'h7fc + {10'd0, which});
    wire [10:0] ys_idx    = 11'h792 + {10'd0, which};
    wire [10:0] ysc_idx   = 11'h798 + {5'd0, x[8:4], 1'b0} + {10'd0, which};

    wire  [9:0] xs_adj   = {1'b0, tx_q[8:0]} + (a_flip ? 10'd17 : 10'd0);
    wire  [9:0] x_calc   = 10'hc8 - xs_adj;

    wire  [8:0] xu       = a_flip ? (9'd319 - x) : x;
    wire  [9:0] vxsum    = {1'b0, xu} + scr_x;
    wire  [9:0] vx       = (lay == 2'd2) ? {1'b0, vxsum[8:0]} : vxsum;
    wire  [8:0] vy_full  = {1'b0, y_u} + {1'b0, scr_y};
    wire  [8:0] vy       = (lay == 2'd2) ? {1'b0, y_u} : vy_full;
    wire  [2:0] ox_c     = vx[2:0];
    wire  [3:0] t_left   = a_flip ? ({1'b0, ox_c} + 4'd1) : (4'd8 - {1'b0, ox_c});
    wire  [4:0] c_left   = a_col && lay != 2'd2 ? (5'd16 - {1'b0, x[3:0]}) : 5'd16;
    wire  [8:0] r_left   = 9'd320 - x;
    logic [3:0] n_c;
    always_comb begin
        n_c = t_left;
        if (c_left < {1'b0, n_c}) n_c = c_left[3:0];
        if (r_left < {5'd0, n_c}) n_c = r_left[3:0];
    end
    logic [2:0] page_c;
    always_comb begin
        case ({vy[8], vx[9]})
            2'd0:    page_c = pg_sel[2:0];
            2'd1:    page_c = pg_sel[5:3];
            2'd2:    page_c = pg_sel[8:6];
            default: page_c = pg_sel[11:9];
        endcase
    end

    logic        w_act;
    logic  [3:0] w_i;
    wire   [2:0] rp2 = rp[2:0];
    wire   [2:0] w_gx  = f_flip[rp2] ? (f_ox[rp2] - w_i[2:0]) : (f_ox[rp2] + w_i[2:0]);
    wire   [2:0] w_bit = ~w_gx;
    wire   [2:0] w_pen = {f_p2[rp2][w_bit], f_p1[rp2][w_bit], f_p0[rp2][w_bit]};
    wire   [8:0] w_xx  = f_x[rp2] + {5'd0, w_i};
    logic  [2:0] w_thr;
    always_comb begin
        case (f_lay[rp2])
            2'd0:    w_thr = (w_pen == 3'd0) ? 3'd0 : (f_cat[rp2] ? 3'd2 : 3'd1);
            2'd1:    w_thr = f_cat[rp2] ? 3'd3 : 3'd2;
            default: w_thr = f_cat[rp2] ? 3'd4 : 3'd3;
        endcase
    end

    assign lb_we = w_act && (f_lay[rp2] == 2'd0 || w_pen != 3'd0);
    assign lb_wa = {a_bank, w_xx};
    assign lb_wd = {w_thr, f_col[rp2], w_pen};

    assign busy = (gst != G_IDLE) || pend_go || (rp != wp) || w_act || (outst != 4'd0);

    wire   ans_ok = til_rdy && gst != G_DRAIN && !abort;
    assign c_wa  = f_cidx[slot_a];
    assign c_we  = TILE_CACHE != 0 && ans_ok;
    assign c_twa = c_ra;
    assign c_twd = p_code;
    assign c_twe = TILE_CACHE != 0 && gst == G_PUSH && !fifo_full && !(c_vq && c_tq == p_code);

    assign c_lane = s_gy;

    always_comb begin
        case (gst)
            G_TAG:   c_rpl = 2'd0;
            G_TAG2:  c_rpl = 2'd1;
            default: c_rpl = 2'd2;
        endcase
    end

    logic [7:0] lane_q;
    always_comb begin
        lane_q = 8'd0;
        for (int k = 0; k < 8; k++) if (c_lane == 3'(k)) lane_q = tp_o[2 + k].a_q;
    end
    assign c_b2 = lane_q;

    always_comb begin
        tp_i = '0;
        tp_i[0].a_addr = {6'd0, lb_wa};
        tp_i[0].a_d    = lb_wd[7:0];
        tp_i[0].a_we   = lb_we;
        tp_i[1].a_addr = {6'd0, lb_wa};
        tp_i[1].a_d    = {3'd0, lb_wd[12:8]};
        tp_i[1].a_we   = lb_we;
        tp_i[0].b_addr = {6'd0, lb_ra};
        tp_i[1].b_addr = {6'd0, lb_ra};
        for (int k = 0; k < 8; k++) begin
            tp_i[2 + k].a_addr = {6'd0, c_rpl, c_ra};
            tp_i[2 + k].b_addr = {6'd0, apl, c_wa};
            tp_i[2 + k].b_d    = drom_q[8 * k +: 8];
            tp_i[2 + k].b_we   = c_we;
        end
        tp_i[10].a_addr = {8'd0, c_ra};
        tp_i[11].a_addr = {8'd0, c_ra};
        tp_i[10].b_addr = {8'd0, c_twa};
        tp_i[10].b_d    = c_twd[7:0];
        tp_i[10].b_we   = c_twe;
        tp_i[11].b_addr = {8'd0, c_twa};
        tp_i[11].b_d    = {3'd0, c_twd[12:8]};
        tp_i[11].b_we   = c_twe;
    end

    wire [13:0] cap_word = (lay == 2'd2) ? tx_q[13:0] : tr_q[13:0];
    wire        unused_q = &{1'b0, tr_q[15:14], tx_q[15:14]};
    wire [12:0] cap_code = (lay == 2'd2) ? {5'd0, cap_word[7:0]} : {cap_word[13], cap_word[11:0]};
    wire  [6:0] cap_col  = (lay == 2'd2) ? {4'd0, cap_word[10:8]} : cap_word[11:5];
    wire        cap_cat  = (lay == 2'd2) ? cap_word[11] : cap_word[12];

    always_ff @(posedge clk) begin
        overrun <= 1'b0;
        if (rst) begin
            gst <= G_IDLE; sub <= 2'd0; pend_go <= 1'b0; abort <= 1'b0;
            wp <= 4'd0; mw <= 4'd0; mi <= 4'd0; ma <= 4'd0; rp <= 4'd0; ipl <= 2'd0; apl <= 2'd0; outst <= 4'd0;
            f_rdy <= 8'd0; w_act <= 1'b0; w_i <= 4'd0; cvalid <= 256'd0; sidx <= 6'd0; c_ra <= 8'd0;
            tr_addr <= 14'd0; tx_addr <= 11'd0;
            lay <= 2'd0; which <= 1'b0; x <= 9'd0;
        end
        else begin
            if (go) begin
                if (busy) begin abort <= 1'b1; overrun <= 1'b1; end
                pend_go <= 1'b1;
                n_sy <= sy; n_bank <= bank; n_flip <= flip; n_col <= colscroll; n_row <= rowscroll; n_mask <= code_mask;
            end

            if (til_req && til_take) begin
                if (ipl == 2'd2) begin ipl <= 2'd0; mi <= mi + 4'd1; end
                else ipl <= ipl + 2'd1;
            end
            if (til_rdy) begin
                if (!(gst == G_DRAIN) && !abort) begin
                    case (apl)
                        2'd0: f_p0[slot_a] <= drom_q[{f_gy[slot_a], 3'b000} +: 8];
                        2'd1: f_p1[slot_a] <= drom_q[{f_gy[slot_a], 3'b000} +: 8];
                        default: f_p2[slot_a] <= drom_q[{f_gy[slot_a], 3'b000} +: 8];
                    endcase
                    if (apl == 2'd2) begin f_rdy[slot_a] <= 1'b1; ma <= ma + 4'd1; apl <= 2'd0; end
                    else apl <= apl + 2'd1;
                end
            end
            outst <= outst + {3'd0, (til_req && til_take)} - {3'd0, til_rdy};

            if (w_act) begin
                if (w_i + 4'd1 >= f_n[rp2]) begin
                    w_act <= 1'b0; w_i <= 4'd0;
                    f_rdy[rp2] <= 1'b0;
                    rp <= rp + 4'd1;
                end
                else w_i <= w_i + 4'd1;
            end
            else if (rp != wp && f_rdy[rp2] && !abort && gst != G_DRAIN) begin
                w_act <= 1'b1; w_i <= 4'd0;
            end

            case (gst)
                G_IDLE: begin
                    if (pend_go && !abort) begin
                        pend_go <= 1'b0;
                        y_u <= n_flip ? (8'd223 - n_sy) : n_sy;
                        a_bank <= n_bank; a_flip <= n_flip; a_col <= n_col; a_row <= n_row; a_mask <= n_mask;
                        lay <= 2'd0; which <= 1'b1; sub <= 2'd0; x <= 9'd0; sidx <= 6'd0;
                        gst <= G_PAGE;
                    end
                end

                G_DRAIN: begin
                    if (outst == 4'd0) begin
                        wp <= 4'd0; mw <= 4'd0; mi <= 4'd0; ma <= 4'd0; rp <= 4'd0; ipl <= 2'd0; apl <= 2'd0;
                        f_rdy <= 8'd0; w_act <= 1'b0; w_i <= 4'd0; cvalid <= 256'd0;
                        abort <= 1'b0;
                        gst <= G_IDLE;
                    end
                end

                G_PAGE: begin
                    case (sub)
                        2'd0: begin tx_addr <= pages_idx; sub <= 2'd1; end
                        2'd1: sub <= 2'd2;
                        default: begin
                            pg_sel <= {tx_q[10:8], tx_q[14:12], tx_q[2:0], tx_q[6:4]} ;
                            sub <= 2'd0; gst <= G_XS;
                        end
                    endcase
                end

                G_XS: begin
                    case (sub)
                        2'd0: begin tx_addr <= xs_idx; sub <= 2'd1; end
                        2'd1: sub <= 2'd2;
                        default: begin
                            scr_x <= x_calc;
                            sub <= 2'd0;
                            gst <= a_col ? G_SEGY : G_YS;
                        end
                    endcase
                end

                G_YS: begin
                    case (sub)
                        2'd0: begin tx_addr <= ys_idx; sub <= 2'd1; end
                        2'd1: sub <= 2'd2;
                        default: begin
                            scr_y <= tx_q[7:0];
                            sub <= 2'd0; gst <= G_ADDR;
                        end
                    endcase
                end

                G_SEGY: begin
                    if (x[3:0] != 4'd0) gst <= G_ADDR;
                    else begin
                        case (sub)
                            2'd0: begin tx_addr <= ysc_idx; sub <= 2'd1; end
                            2'd1: sub <= 2'd2;
                            default: begin
                                scr_y <= tx_q[7:0];
                                sub <= 2'd0; gst <= G_ADDR;
                            end
                        endcase
                    end
                end

                G_ADDR: begin
                    s_x <= x; s_n <= n_c; s_ox <= ox_c; s_gy <= vy[2:0];
                    if (lay == 2'd2) tx_addr <= {vy[7:3], vx[8:3]};
                    else tr_addr <= {page_c, vy[7:3], vx[8:3]};
                    gst <= G_WAIT;
                end

                G_WAIT: gst <= G_CAP;

                G_CAP: begin
                    p_code <= cap_code & a_mask; p_col <= cap_col; p_cat <= cap_cat;
                    c_ra <= {lay, sidx[5:0]};
                    gst <= (TILE_CACHE != 0) ? G_TAG : G_PUSH;
                end

                G_TAG:  gst <= G_TAG2;
                G_TAG2: begin c_b0 <= lane_q; gst <= G_TAG3; end
                G_TAG3: begin c_b1 <= lane_q; gst <= G_PUSH; end

                G_PUSH: begin
                    if (!fifo_full) begin
                        f_x[wp[2:0]] <= s_x; f_n[wp[2:0]] <= s_n; f_ox[wp[2:0]] <= s_ox; f_gy[wp[2:0]] <= s_gy;
                        f_code[wp[2:0]] <= p_code; f_col[wp[2:0]] <= p_col; f_cat[wp[2:0]] <= p_cat;
                        f_lay[wp[2:0]] <= lay; f_flip[wp[2:0]] <= a_flip;
                        f_cidx[wp[2:0]] <= c_ra;
                        if (TILE_CACHE != 0 && c_vq && c_tq == p_code) begin
                            f_rdy[wp[2:0]] <= 1'b1;
                            f_p0[wp[2:0]] <= c_b0;
                            f_p1[wp[2:0]] <= c_b1;
                            f_p2[wp[2:0]] <= c_b2;
                        end
                        else begin
                            f_rdy[wp[2:0]] <= 1'b0;
                            mq[mw[2:0]] <= wp[2:0];
                            mw <= mw + 4'd1;
                            cvalid[c_ra] <= 1'b1;
                        end
                        wp <= wp + 4'd1;
                        sidx <= sidx + 6'd1;
                        x <= x + {5'd0, s_n};
                        if (x + {5'd0, s_n} >= 9'd320) begin
                            x <= 9'd0; sub <= 2'd0; sidx <= 6'd0;
                            if (lay == 2'd0) begin lay <= 2'd1; which <= 1'b0; gst <= G_PAGE; end
                            else if (lay == 2'd1) begin
                                lay <= 2'd2; scr_x <= 10'd192; scr_y <= 8'd0; gst <= G_ADDR;
                            end
                            else gst <= G_IDLE;
                        end
                        else gst <= a_col && lay != 2'd2 ? G_SEGY : G_ADDR;
                    end
                end

                default: gst <= G_IDLE;
            endcase

            if (abort && gst != G_DRAIN) begin
                gst <= G_DRAIN; sub <= 2'd0; w_act <= 1'b0;
            end
        end
    end

endmodule
