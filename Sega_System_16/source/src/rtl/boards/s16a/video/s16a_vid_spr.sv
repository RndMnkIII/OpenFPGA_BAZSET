// Based on MAME sega16sp.cpp (Aaron Giles, Nicola Salmoria and others, BSD-3-Clause)
module s16a_vid_spr
(
    input  logic        clk,
    input  logic        rst,

    input  logic        go,
    input  logic  [7:0] sy,
    input  logic        bank,
    input  logic        flip,
    input  logic  [3:0] numbanks,     // sprite ROM size / 64 KB (0 = no clamp)
    output logic        busy,
    output logic        overrun,

    output logic  [9:0] sp_addr,
    input  logic [15:0] sp_q,

    output logic        spr_req,
    output logic [18:0] spr_a,
    input  logic        spr_take,
    input  logic        spr_rdy,
    input  logic [63:0] drom_q,

    output logic  [9:0] lb_addr,
    output logic        lb_we,
    output logic [11:0] lb_d
);

    function automatic logic [2:0] bank_mod(input logic [2:0] b, input logic [3:0] nb);
        logic [5:0] r;
        logic [5:0] n6;
        begin
            r  = {3'd0, b};
            n6 = {2'd0, nb};
            if (nb != 4'd0) begin
                if (r >= {n6[3:0], 2'b00}) r = r - {n6[3:0], 2'b00};
                if (r >= {n6[4:0], 1'b0})  r = r - {n6[4:0], 1'b0};
                if (r >= n6)               r = r - n6;
            end
            bank_mod = r[2:0];
        end
    endfunction

    localparam logic [2:0] S_IDLE = 3'd0, S_DRAIN = 3'd1, S_W0 = 3'd2, S_PR = 3'd3, S_JOB = 3'd5;

    logic  [2:0] st;
    logic  [2:0] sub;
    logic  [6:0] e;
    logic        a_bank, a_flip;
    logic  [3:0] a_nb;
    logic  [7:0] n_sy;
    logic        n_bank, n_flip;
    logic  [3:0] n_nb;
    logic        pend_go, abort;

    logic  [7:0] n_sy_a;
    wire signed [10:0] ly = $signed({3'd0, n_sy_a}) - 11'sd1;

    logic  [8:0] w1;
    logic [15:0] w2, w3, w4;
    logic  [7:0] kk;
    logic [15:0] prod;
    wire  [23:0] prod_full = kk * w2;
    wire  [15:0] ay = w3 + prod;
    wire         unused_w = &{1'b0, prod_full[23:16], w4[15:14], w4[7], w4[3:2]};

    logic signed [10:0] j_sx   [0:3];
    logic        j_sdir [0:3];
    logic        j_wdir [0:3];
    logic [14:0] j_w0   [0:3];
    logic  [2:0] j_bank [0:3];
    logic  [1:0] j_pri  [0:3];
    logic  [5:0] j_col  [0:3];
    logic [63:0] j_hi   [0:3];
    logic [63:0] j_lo   [0:3];
    logic  [3:0] j_rdy;
    logic  [2:0] jp, dp;

    logic        s_req_valid;
    logic  [1:0] s_req_slot;
    logic [17:0] s_req_a;

    logic        iu_busy, iu_own, iu_pl;
    logic  [1:0] iu_slot;
    logic [17:0] iu_a;
    logic        d_req_valid;
    logic [17:0] d_req_a;
    logic        d_grp_valid;
    logic [63:0] d_hi, d_lo;

    logic        t_own  [0:7];
    logic  [1:0] t_slot [0:7];
    logic        t_pl   [0:7];
    logic  [3:0] tw, tr;

    assign spr_req = iu_busy && !abort && st != S_DRAIN;
    assign spr_a   = {iu_pl, iu_a};

    localparam logic [1:0] D_IDLE = 2'd0, D_CHK = 2'd1, D_WG = 2'd2, D_PIX = 2'd3;
    logic  [1:0] dst;
    logic signed [10:0] c_sx;
    logic        c_sdir, c_wdir;
    logic [14:0] c_w0;
    logic  [7:0] c_n;
    logic  [2:0] c_bank;
    logic  [1:0] c_pri;
    logic  [5:0] c_col;
    logic [11:0] c_gid;
    logic [63:0] g_hi, g_lo;
    logic [15:0] c_word;
    logic  [1:0] pj;

    wire  [14:0] c_wi   = c_wdir ? (c_w0 - {7'd0, c_n}) : (c_w0 + {7'd0, c_n});
    wire   [3:0] pix_n  = c_word[{(c_wdir ? pj : ~pj), 2'b00} +: 4];
    wire         in_scr = (c_sx >= 11'sd0) && (c_sx <= 11'sd319);
    wire         exit_c = (c_n == 8'd128) || (!c_sdir && c_sx >= 11'sd320) || (c_sdir && c_sx < 11'sd0);

    assign lb_we   = (dst == D_PIX) && in_scr && pix_n != 4'd0 && pix_n != 4'd15;
    assign lb_addr = {a_bank, c_sx[8:0]};
    assign lb_d    = {c_pri, c_col, pix_n};

    assign busy = (st != S_IDLE) || pend_go || (dst != D_IDLE) || (jp != dp) || (tw != tr) || iu_busy || s_req_valid || d_req_valid;

    wire  [7:0] bot_f  = sp_q[15:8];
    wire  [7:0] top_f  = sp_q[7:0];
    wire signed [10:0] tt_c = a_flip ? (11'sd224 - $signed({3'd0, bot_f})) : $signed({3'd0, top_f});
    wire signed [10:0] bb_c = a_flip ? (11'sd224 - $signed({3'd0, top_f})) : $signed({3'd0, bot_f});
    wire        act_c  = (top_f < bot_f) && (ly >= tt_c) && (ly < bb_c);
    wire [10:0] kk_full = ly - tt_c + 11'sd1;
    wire  [7:0] kk_c   = kk_full[7:0];
    wire        unused_k = &{1'b0, kk_full[10:8]};

    wire [2:0]  bk_c   = bank_mod(w4[6:4], a_nb);
    wire signed [10:0] sx0_c = a_flip ? (11'sd509 - $signed({2'd0, w1})) : ($signed({2'd0, w1}) - 11'sd189);
    wire        slot_free = (jp - dp) != 3'd4;

    always_ff @(posedge clk) begin
        overrun <= 1'b0;
        if (rst) begin
            st <= S_IDLE; sub <= 3'd0; e <= 7'd0; pend_go <= 1'b0; abort <= 1'b0;
            jp <= 3'd0; dp <= 3'd0; j_rdy <= 4'd0; s_req_valid <= 1'b0;
            iu_busy <= 1'b0; d_req_valid <= 1'b0; d_grp_valid <= 1'b0; tw <= 4'd0; tr <= 4'd0;
            dst <= D_IDLE; sp_addr <= 10'd0;
            iu_own <= 1'b0; iu_pl <= 1'b0; iu_slot <= 2'd0; iu_a <= 18'd0;
        end
        else begin
            if (go) begin
                if (busy) begin abort <= 1'b1; overrun <= 1'b1; end
                pend_go <= 1'b1;
                n_sy <= sy; n_bank <= bank; n_flip <= flip; n_nb <= numbanks;
            end

            if (!iu_busy && !abort && st != S_DRAIN) begin
                if (d_req_valid) begin
                    iu_busy <= 1'b1; iu_own <= 1'b1; iu_a <= d_req_a; iu_pl <= 1'b0; d_req_valid <= 1'b0;
                end
                else if (s_req_valid) begin
                    iu_busy <= 1'b1; iu_own <= 1'b0; iu_a <= s_req_a; iu_slot <= s_req_slot; iu_pl <= 1'b0; s_req_valid <= 1'b0;
                end
            end
            if (spr_req && spr_take) begin
                t_own[tw[2:0]] <= iu_own; t_slot[tw[2:0]] <= iu_slot; t_pl[tw[2:0]] <= iu_pl;
                tw <= tw + 4'd1;
                if (iu_pl) iu_busy <= 1'b0;
                iu_pl <= 1'b1;
            end
            if (spr_rdy) begin
                tr <= tr + 4'd1;
                if (!abort && st != S_DRAIN) begin
                    if (!t_own[tr[2:0]]) begin
                        if (!t_pl[tr[2:0]]) j_hi[t_slot[tr[2:0]]] <= drom_q;
                        else begin j_lo[t_slot[tr[2:0]]] <= drom_q; j_rdy[t_slot[tr[2:0]]] <= 1'b1; end
                    end
                    else begin
                        if (!t_pl[tr[2:0]]) d_hi <= drom_q;
                        else begin d_lo <= drom_q; d_grp_valid <= 1'b1; end
                    end
                end
            end

            case (st)
                S_IDLE: begin
                    if (pend_go && !abort) begin
                        pend_go <= 1'b0;
                        n_sy_a <= n_sy; a_bank <= n_bank; a_flip <= n_flip; a_nb <= n_nb;
                        e <= 7'd0; sub <= 3'd0;
                        st <= S_W0;
                    end
                end

                S_DRAIN: begin
                    if (tw == tr) begin
                        jp <= 3'd0; dp <= 3'd0; j_rdy <= 4'd0; s_req_valid <= 1'b0; d_req_valid <= 1'b0; d_grp_valid <= 1'b0;
                        iu_busy <= 1'b0; dst <= D_IDLE;
                        abort <= 1'b0;
                        st <= S_IDLE;
                    end
                end

                S_W0: begin
                    case (sub)
                        3'd0: begin sp_addr <= {e, 3'd0}; sub <= 3'd1; end
                        3'd1: sub <= 3'd2;
                        default: begin
                            sub <= 3'd0;
                            if (bot_f > 8'hf0) st <= S_IDLE;
                            else if (act_c) begin
                                kk <= kk_c; st <= S_PR;
                            end
                            else if (e == 7'd127) st <= S_IDLE;
                            else e <= e + 7'd1;
                        end
                    endcase
                end

                S_PR: begin
                    case (sub)
                        3'd0: begin sp_addr <= {e, 3'd1}; sub <= 3'd1; end
                        3'd1: begin sp_addr <= {e, 3'd2}; sub <= 3'd2; end
                        3'd2: begin sp_addr <= {e, 3'd3}; w1 <= sp_q[8:0]; sub <= 3'd3; end
                        3'd3: begin sp_addr <= {e, 3'd4}; w2 <= sp_q; sub <= 3'd4; end
                        3'd4: begin w3 <= sp_q; prod <= prod_full[15:0]; sub <= 3'd5; end
                        default: begin
                            w4 <= sp_q; sub <= 3'd0;
                            st <= S_JOB;
                        end
                    endcase
                end

                S_JOB: begin
                    if (slot_free && !s_req_valid) begin
                        j_sx[jp[1:0]]   <= sx0_c;
                        j_sdir[jp[1:0]] <= a_flip;
                        j_wdir[jp[1:0]] <= ay[15];
                        j_w0[jp[1:0]]   <= ay[14:0];
                        j_bank[jp[1:0]] <= bk_c;
                        j_pri[jp[1:0]]  <= w4[1:0];
                        j_col[jp[1:0]]  <= w4[13:8];
                        j_rdy[jp[1:0]]  <= 1'b0;
                        s_req_valid <= 1'b1; s_req_slot <= jp[1:0]; s_req_a <= {bk_c, ay[14:3], 3'b000};
                        jp <= jp + 3'd1;
                        if (e == 7'd127) st <= S_IDLE;
                        else begin e <= e + 7'd1; st <= S_W0; end
                    end
                end

                default: st <= S_IDLE;
            endcase

            case (dst)
                D_IDLE: begin
                    if (jp != dp && j_rdy[dp[1:0]] && !abort && st != S_DRAIN) begin
                        c_sx <= j_sx[dp[1:0]]; c_sdir <= j_sdir[dp[1:0]]; c_wdir <= j_wdir[dp[1:0]];
                        c_w0 <= j_w0[dp[1:0]]; c_bank <= j_bank[dp[1:0]]; c_pri <= j_pri[dp[1:0]]; c_col <= j_col[dp[1:0]];
                        g_hi <= j_hi[dp[1:0]]; g_lo <= j_lo[dp[1:0]];
                        c_gid <= j_w0[dp[1:0]][14:3]; c_n <= 8'd0;
                        j_rdy[dp[1:0]] <= 1'b0;
                        dp <= dp + 3'd1;
                        dst <= D_CHK;
                    end
                end

                D_CHK: begin
                    if (exit_c) dst <= D_IDLE;
                    else if (c_wi[14:3] != c_gid) begin
                        d_req_valid <= 1'b1; d_req_a <= {c_bank, c_wi[14:3], 3'b000}; d_grp_valid <= 1'b0;
                        dst <= D_WG;
                    end
                    else begin
                        c_word <= {g_hi[{c_wi[2:0], 3'b000} +: 8], g_lo[{c_wi[2:0], 3'b000} +: 8]};
                        pj <= 2'd0; dst <= D_PIX;
                    end
                end

                D_WG: begin
                    if (d_grp_valid) begin
                        g_hi <= d_hi; g_lo <= d_lo; c_gid <= c_wi[14:3]; d_grp_valid <= 1'b0;
                        dst <= D_CHK;
                    end
                end

                default: begin
                    c_sx <= c_sdir ? (c_sx - 11'sd1) : (c_sx + 11'sd1);
                    pj <= pj + 2'd1;
                    if (pj == 2'd3) begin
                        if (pix_n == 4'd15) dst <= D_IDLE;
                        else begin c_n <= c_n + 8'd1; dst <= D_CHK; end
                    end
                end
            endcase

            if (abort && st != S_DRAIN) begin
                st <= S_DRAIN; sub <= 3'd0; dst <= D_IDLE; iu_busy <= 1'b0;
            end
        end
    end

endmodule
