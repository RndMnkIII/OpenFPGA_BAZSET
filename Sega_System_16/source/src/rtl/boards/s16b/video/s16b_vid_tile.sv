// Based on MAME segaic16.cpp (Aaron Giles, Nicola Salmoria and others, BSD-3-Clause)
module s16b_vid_tile
#(
    parameter int TILE_CACHE = 1
)
(
    input  logic        clk,
    input  logic        rst,

    input  logic        go,
    input  logic        latch,
    input  logic        warm,
    input  logic  [7:0] sy,
    input  logic  [1:0] slot,
    input  logic        abort_req,
    input  logic        flip,
    input  logic        alt_fmt,
    input  logic  [2:0] bank0,
    input  logic  [2:0] bank1,
    input  logic [14:0] code_mask,
    input  logic        bpp4,
    input  logic        bl_lat,
    input  logic [95:0] bl_regs,      // {BS12, BS8, BS4, BS0, BP3, BP1}
    output logic        busy,

    output logic [14:0] tr_addr,
    input  logic [15:0] tr_q,
    output logic [10:0] tx_addr,
    input  logic [15:0] tx_q,

    output logic        til_req,
    output logic [19:0] til_a,
    input  logic        til_take,
    input  logic        til_rdy,
    input  logic [63:0] drom_q,

    input  logic  [9:0] lb_ra,
    output logic [13:0] lb_rq,

    output ram_pool_pkg::pram_i_t [11:0] tp_i,
    input  ram_pool_pkg::pram_o_t [11:0] tp_o
);

    logic        lb_we;
    logic  [9:0] lb_wa;
    logic [13:0] lb_wd;

    assign lb_rq = {tp_o[1].b_q[5:0], tp_o[0].b_q};

    logic [255:0] cvalid;
    logic  [7:0] c_ra;
    logic  [2:0] c_lane;
    logic        c_vq;
    logic [14:0] c_tq;
    logic  [7:0] c_wa;
    logic        c_we;
    logic        c_twe;
    logic [14:0] c_twd;

    always_ff @(posedge clk) c_vq <= cvalid[c_ra];

    assign c_tq = {tp_o[11].a_q[6:0], tp_o[10].a_q};

    localparam logic [3:0] G_IDLE = 4'd0, G_DRAIN = 4'd1, G_LAT = 4'd2, G_RS = 4'd3, G_SEGY = 4'd4, G_ADDR = 4'd5,
                           G_WAIT = 4'd6, G_CAP = 4'd7, G_TAG = 4'd8, G_PUSH = 4'd9;

    logic  [3:0] gst;
    logic  [3:0] sub;
    logic  [1:0] lay;
    wire         which = (lay == 2'd0);

    logic  [7:0] a_sy, y_u;
    logic  [1:0] a_slot;
    logic        a_flip, a_alt;
    logic  [2:0] a_bank0, a_bank1;
    logic [14:0] a_mask;
    logic  [7:0] n_sy;
    logic  [1:0] n_slot;
    logic        n_flip, n_alt, n_latch, n_warm, a_warm;
    logic  [2:0] n_bank0, n_bank1;
    logic [14:0] n_mask;
    logic        pend_go, abort;

    (* ramstyle = "logic" *) logic [15:0] lat [0:11];

    logic  [9:0] scr_x;
    logic  [8:0] scr_y;
    logic [15:0] pg_sel;
    logic        col_en;
    logic  [8:0] x;

    logic  [8:0] s_x;
    logic  [3:0] s_n;
    logic  [2:0] s_ox;
    logic  [2:0] s_gy;

    (* ramstyle = "logic" *) logic  [8:0] f_x    [0:7];
    (* ramstyle = "logic" *) logic  [3:0] f_n    [0:7];
    (* ramstyle = "logic" *) logic  [2:0] f_ox   [0:7];
    (* ramstyle = "logic" *) logic  [2:0] f_gy   [0:7];
    (* ramstyle = "logic" *) logic [14:0] f_code [0:7];
    (* ramstyle = "logic" *) logic  [6:0] f_col  [0:7];
    (* ramstyle = "logic" *) logic        f_cat  [0:7];
    (* ramstyle = "logic" *) logic  [1:0] f_lay  [0:7];
    (* ramstyle = "logic" *) logic  [7:0] f_p0   [0:7];
    (* ramstyle = "logic" *) logic  [7:0] f_p1   [0:7];
    (* ramstyle = "logic" *) logic  [7:0] f_p2   [0:7];
    (* ramstyle = "logic" *) logic  [7:0] f_p3   [0:7];
    (* ramstyle = "logic" *) logic        f_flip [0:7];
    (* ramstyle = "logic" *) logic  [7:0] f_cidx [0:7];
    (* ramstyle = "logic" *) logic  [2:0] mq     [0:7];
    logic  [7:0] f_rdy;
    logic  [5:0] sidx;
    logic [14:0] p_code;
    logic  [6:0] p_col;
    logic        p_cat;

    logic  [3:0] wp, rp;
    logic  [3:0] mw, mi, ma;
    logic  [1:0] ipl, apl;
    logic  [3:0] outst;
    wire   [1:0] pl_last = bpp4 ? 2'd3 : 2'd2;

    wire         fifo_full = (wp - rp) == 4'd8;
    wire   [2:0] slot_i = mq[mi[2:0]];
    wire   [2:0] slot_a = mq[ma[2:0]];
    wire         can_issue = (mi != mw) && !abort && gst != G_DRAIN;

    assign til_req = can_issue;
    assign til_a   = {ipl, f_code[slot_i], f_gy[slot_i]};

    wire  [4:0] rs_idx  = a_flip ? (5'd27 - a_sy[7:3]) : a_sy[7:3];
    wire [10:0] rs_addr = 11'h7c0 + {5'd0, which, 5'd0} + {6'd0, rs_idx};
    wire  [4:0] col_c   = 5'((x + 9'd8) >> 4);
    wire [10:0] cs_addr = 11'h78b + {5'd0, which, 5'd0} + {6'd0, col_c};
    wire        col_edge = (x == 9'd0) || (x[3:0] == 4'd8);

    wire        rs_alt  = tx_q[15];
    wire [15:0] lx_main = which ? lat[9]  : lat[8];
    wire [15:0] lx_alt  = which ? lat[11] : lat[10];
    wire [15:0] ly_main = which ? lat[5]  : lat[4];
    wire [15:0] ly_alt  = which ? lat[7]  : lat[6];
    wire [15:0] lp_main = which ? lat[1]  : lat[0];
    wire [15:0] lp_alt  = which ? lat[3]  : lat[2];
    wire [15:0] x_sel   = rs_alt ? lx_alt : (lx_main[15] ? tx_q : lx_main);
    wire        unused_x = &{1'b0, x_sel[15:10], a_sy[2:0], ly_main[14:9], ly_alt[15:9]};

    wire  [8:0] xu      = a_flip ? (9'd319 - x) : x;
    wire  [9:0] vxsum   = {1'b0, xu} + scr_x;
    wire  [9:0] vx      = (lay == 2'd2) ? {1'b0, vxsum[8:0]} : vxsum;
    wire  [8:0] vysum   = {1'b0, y_u} + scr_y;
    wire  [8:0] vy      = (lay == 2'd2) ? {1'b0, y_u} : vysum;
    wire  [2:0] ox_c    = vx[2:0];
    wire  [3:0] t_left  = a_flip ? ({1'b0, ox_c} + 4'd1) : (4'd8 - {1'b0, ox_c});
    wire  [3:0] x_ph    = x[3:0] + 4'd8;
    wire  [4:0] c_left  = (col_en && lay != 2'd2) ? (5'd16 - {1'b0, x_ph}) : 5'd16;
    wire  [8:0] r_left  = 9'd320 - x;
    logic [3:0] n_c;
    always_comb begin
        n_c = t_left;
        if (c_left < {1'b0, n_c}) n_c = c_left[3:0];
        if (r_left < {5'd0, n_c}) n_c = r_left[3:0];
    end
    logic [3:0] page_c;
    always_comb begin
        case ({vy[8], vx[9]})
            2'd0:    page_c = pg_sel[3:0];
            2'd1:    page_c = pg_sel[7:4];
            2'd2:    page_c = pg_sel[11:8];
            default: page_c = pg_sel[15:12];
        endcase
    end

    wire  [2:0] bk_t     = tr_q[12] ? a_bank1 : a_bank0;
    wire [14:0] code_t   = {bk_t, tr_q[11:0]};
    wire  [6:0] col_t    = a_alt ? tr_q[11:5] : tr_q[12:6];
    wire [14:0] code_x   = a_alt ? {a_bank0, 4'd0, tx_q[7:0]} : {a_bank0, 3'd0, tx_q[8:0]};
    wire  [6:0] col_x    = a_alt ? {4'd0, tx_q[10:8]} : {4'd0, tx_q[11:9]};
    wire [14:0] cap_code = ((lay == 2'd2) ? code_x : code_t) & a_mask;
    wire  [6:0] cap_col  = (lay == 2'd2) ? col_x : col_t;
    wire        cap_cat  = (lay == 2'd2) ? tx_q[15] : tr_q[15];
    wire        unused_q = &{1'b0, tr_q[14:13], tx_q[14:12]};

    logic        w_act;
    logic  [3:0] w_i;
    wire   [2:0] rp2   = rp[2:0];
    wire   [2:0] w_gx  = f_flip[rp2] ? (f_ox[rp2] - w_i[2:0]) : (f_ox[rp2] + w_i[2:0]);
    wire   [2:0] w_bit = ~w_gx;
    wire   [3:0] w_pen = {bpp4 & f_p3[rp2][w_bit], f_p2[rp2][w_bit], f_p1[rp2][w_bit], f_p0[rp2][w_bit]};
    wire   [8:0] w_xx  = f_x[rp2] + {5'd0, w_i};
    logic  [2:0] w_thr;
    always_comb begin
        case (f_lay[rp2])
            2'd0:    w_thr = (w_pen == 4'd0) ? 3'd0 : (f_cat[rp2] ? 3'd2 : 3'd1);
            2'd1:    w_thr = f_cat[rp2] ? 3'd3 : 3'd2;
            default: w_thr = f_cat[rp2] ? 3'd4 : 3'd3;
        endcase
    end

    wire   [9:0] slot_base = {a_slot, 8'd0} + {2'd0, a_slot, 6'd0};
    assign lb_we = w_act && !a_warm && (f_lay[rp2] == 2'd0 || w_pen != 4'd0);
    assign lb_wa = slot_base + {1'b0, w_xx};
    assign lb_wd = bpp4 ? {w_thr, f_col[rp2], w_pen} : {w_thr, 1'b0, f_col[rp2], w_pen[2:0]};

    assign busy = (gst != G_IDLE) || pend_go || (rp != wp) || w_act || (outst != 4'd0);

    wire   ans_ok = til_rdy && gst != G_DRAIN && !abort;
    assign c_wa  = f_cidx[slot_a];
    assign c_we  = TILE_CACHE != 0 && ans_ok;
    assign c_twd = p_code;
    assign c_twe = TILE_CACHE != 0 && gst == G_PUSH && !fifo_full && !(c_vq && c_tq == p_code);
    assign c_lane = s_gy;

    wire  [2:0] ln0 = c_lane;
    wire  [2:0] ln1 = c_lane + 3'd3;
    wire  [2:0] ln2 = c_lane + 3'd6;
    wire  [2:0] ln3 = c_lane + 3'd1;
    logic [7:0] c_b0, c_b1, c_b2, c_b3;
    always_comb begin
        c_b0 = 8'd0; c_b1 = 8'd0; c_b2 = 8'd0; c_b3 = 8'd0;
        for (int k = 0; k < 8; k++) begin
            if (ln0 == 3'(k)) c_b0 = tp_o[2 + k].a_q;
            if (ln1 == 3'(k)) c_b1 = tp_o[2 + k].a_q;
            if (ln2 == 3'(k)) c_b2 = tp_o[2 + k].a_q;
            if (ln3 == 3'(k)) c_b3 = tp_o[2 + k].a_q;
        end
    end

    always_comb begin
        tp_i = '0;
        tp_i[0].a_addr = {6'd0, lb_wa};
        tp_i[0].a_d    = lb_wd[7:0];
        tp_i[0].a_we   = lb_we;
        tp_i[1].a_addr = {6'd0, lb_wa};
        tp_i[1].a_d    = {2'd0, lb_wd[13:8]};
        tp_i[1].a_we   = lb_we;
        tp_i[0].b_addr = {6'd0, lb_ra};
        tp_i[1].b_addr = {6'd0, lb_ra};
        for (int k = 0; k < 8; k++) begin
            if (ln1 == 3'(k))      tp_i[2 + k].a_addr = {6'd0, 2'd1, c_ra};
            else if (ln2 == 3'(k)) tp_i[2 + k].a_addr = {6'd0, 2'd2, c_ra};
            else if (ln3 == 3'(k)) tp_i[2 + k].a_addr = {6'd0, 2'd3, c_ra};
            else                   tp_i[2 + k].a_addr = {6'd0, 2'd0, c_ra};
            tp_i[2 + k].b_addr = {6'd0, apl, c_wa};
            case (apl)
                2'd0:    tp_i[2 + k].b_d = drom_q[8 * k +: 8];
                2'd1:    tp_i[2 + k].b_d = drom_q[8 * ((k + 5) % 8) +: 8];
                2'd2:    tp_i[2 + k].b_d = drom_q[8 * ((k + 2) % 8) +: 8];
                default: tp_i[2 + k].b_d = drom_q[8 * ((k + 7) % 8) +: 8];
            endcase
            tp_i[2 + k].b_we = c_we;
        end
        tp_i[10].a_addr = {8'd0, c_ra};
        tp_i[11].a_addr = {8'd0, c_ra};
        tp_i[10].b_addr = {8'd0, c_ra};
        tp_i[10].b_d    = c_twd[7:0];
        tp_i[10].b_we   = c_twe;
        tp_i[11].b_addr = {8'd0, c_ra};
        tp_i[11].b_d    = {1'b0, c_twd[14:8]};
        tp_i[11].b_we   = c_twe;
    end

    wire [10:0] lat_addr = (sub < 4'd4) ? (11'h740 + {7'd0, sub}) : (11'h744 + {7'd0, sub});

    wire  [3:0] lat_i = sub - 4'd2;
    logic [15:0] bl_v;
    always_comb begin
        case (lat_i)
            4'd0:    bl_v = bl_regs[15:0];
            4'd1:    bl_v = {bl_regs[19:16], bl_regs[23:20], bl_regs[27:24], bl_regs[31:28]};
            4'd4:    bl_v = bl_regs[47:32];
            4'd5:    bl_v = bl_regs[79:64] + 16'd2;
            4'd8:    bl_v = ~bl_regs[63:48];
            4'd9:    bl_v = ~bl_regs[95:80];
            default: bl_v = 16'd0;
        endcase
    end

    wire  [3:0] m_pend = mw - ma;

    always_ff @(posedge clk) begin
        if (rst) begin
            gst <= G_IDLE; sub <= 4'd0; pend_go <= 1'b0; abort <= 1'b0; n_latch <= 1'b0; a_warm <= 1'b0;
            wp <= 4'd0; mw <= 4'd0; mi <= 4'd0; ma <= 4'd0; rp <= 4'd0; ipl <= 2'd0; apl <= 2'd0; outst <= 4'd0;
            f_rdy <= 8'd0; w_act <= 1'b0; w_i <= 4'd0; cvalid <= 256'd0; sidx <= 6'd0; c_ra <= 8'd0;
            tr_addr <= 15'd0; tx_addr <= 11'd0; lay <= 2'd0; x <= 9'd0; col_en <= 1'b0;
            for (int k = 0; k < 12; k++) lat[k] <= 16'd0;
        end
        else begin
            if (abort_req && busy) abort <= 1'b1;
            if (go) begin
                pend_go <= 1'b1;
                n_sy <= sy; n_slot <= slot; n_warm <= warm; n_flip <= flip; n_alt <= alt_fmt; n_bank0 <= bank0; n_bank1 <= bank1;
                n_mask <= code_mask;
                if (latch) n_latch <= 1'b1;
            end

            if (til_req && til_take) begin
                if (ipl == pl_last) begin ipl <= 2'd0; mi <= mi + 4'd1; end
                else ipl <= ipl + 2'd1;
            end
            if (til_rdy && gst != G_DRAIN && !abort) begin
                case (apl)
                    2'd0:    f_p0[slot_a] <= drom_q[{f_gy[slot_a], 3'b000} +: 8];
                    2'd1:    f_p1[slot_a] <= drom_q[{f_gy[slot_a], 3'b000} +: 8];
                    2'd2:    f_p2[slot_a] <= drom_q[{f_gy[slot_a], 3'b000} +: 8];
                    default: f_p3[slot_a] <= drom_q[{f_gy[slot_a], 3'b000} +: 8];
                endcase
                if (apl == pl_last) begin f_rdy[slot_a] <= 1'b1; ma <= ma + 4'd1; apl <= 2'd0; end
                else apl <= apl + 2'd1;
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
                        a_sy <= n_sy; y_u <= n_flip ? (8'd223 - n_sy) : n_sy;
                        a_slot <= n_slot; a_warm <= n_warm; a_flip <= n_flip; a_alt <= n_alt; a_bank0 <= n_bank0; a_bank1 <= n_bank1;
                        a_mask <= n_mask;
                        lay <= 2'd0; sub <= 4'd0; x <= 9'd0; sidx <= 6'd0;
                        gst <= n_latch ? G_LAT : G_RS;
                    end
                end

                G_DRAIN: begin
                    if (outst == 4'd0) begin
                        for (int j = 0; j < 8; j++)
                            if (4'(j) < m_pend) cvalid[f_cidx[mq[3'(ma[2:0] + 3'(j))]]] <= 1'b0;
                        wp <= 4'd0; mw <= 4'd0; mi <= 4'd0; ma <= 4'd0; rp <= 4'd0; ipl <= 2'd0; apl <= 2'd0;
                        f_rdy <= 8'd0; w_act <= 1'b0; w_i <= 4'd0;
                        pend_go <= 1'b0;
                        abort <= 1'b0;
                        gst <= G_IDLE;
                    end
                end

                G_LAT: begin
                    if (sub < 4'd12) tx_addr <= lat_addr;
                    if (sub >= 4'd2) lat[lat_i] <= bl_lat ? bl_v : tx_q;
                    if (sub == 4'd13) begin
                        n_latch <= 1'b0;
                        sub <= 4'd0; gst <= G_RS;
                    end
                    else sub <= sub + 4'd1;
                end

                G_RS: begin
                    case (sub)
                        4'd0: begin tx_addr <= rs_addr; sub <= 4'd1; end
                        4'd1: sub <= 4'd2;
                        default: begin
                            scr_x  <= 10'h0c0 - x_sel[9:0];
                            scr_y  <= rs_alt ? ly_alt[8:0] : ly_main[8:0];
                            pg_sel <= rs_alt ? lp_alt : lp_main;
                            col_en <= !rs_alt && ly_main[15];
                            sub <= 4'd0;
                            gst <= (!rs_alt && ly_main[15]) ? G_SEGY : G_ADDR;
                        end
                    endcase
                end

                G_SEGY: begin
                    if (!col_edge) gst <= G_ADDR;
                    else begin
                        case (sub)
                            4'd0: begin tx_addr <= cs_addr; sub <= 4'd1; end
                            4'd1: sub <= 4'd2;
                            default: begin
                                scr_y <= tx_q[8:0];
                                sub <= 4'd0; gst <= G_ADDR;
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
                    p_code <= cap_code; p_col <= cap_col; p_cat <= cap_cat;
                    c_ra <= {lay, sidx};
                    gst <= G_TAG;
                end

                G_TAG: gst <= G_PUSH;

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
                            f_p3[wp[2:0]] <= c_b3;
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
                            x <= 9'd0; sub <= 4'd0; sidx <= 6'd0;
                            if (lay == 2'd0) begin lay <= 2'd1; gst <= G_RS; end
                            else if (lay == 2'd1) begin
                                lay <= 2'd2; scr_x <= 10'd192; scr_y <= 9'd0; col_en <= 1'b0; gst <= G_ADDR;
                            end
                            else gst <= G_IDLE;
                        end
                        else gst <= (col_en && lay != 2'd2) ? G_SEGY : G_ADDR;
                    end
                end

                default: gst <= G_IDLE;
            endcase

            if (abort && gst != G_DRAIN) begin
                gst <= G_DRAIN; sub <= 4'd0; w_act <= 1'b0;
            end
        end
    end

endmodule
