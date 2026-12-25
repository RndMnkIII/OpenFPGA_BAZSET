// Based on MAME sega16sp.cpp (Aaron Giles, Nicola Salmoria and others, BSD-3-Clause)
module s16b_vid_spr
(
    input  logic        clk,
    input  logic        rst,

    input  logic        go,
    input  logic  [7:0] sy,
    input  logic  [1:0] slot,
    input  logic        abort_req,
    input  logic        flip,
    input  logic  [4:0] numbanks,     // sprite region / 128 KB (0 = no clamp)
    input  logic        bank_alt,
    input  logic        spr_256,
    input  logic        org_boot,
    output logic        busy,

    output logic [10:0] sp_addr,
    input  logic [15:0] sp_q,

    output logic        spr_req,
    output logic [20:0] spr_a,
    input  logic        spr_take,
    input  logic        spr_rdy,
    input  logic [63:0] drom_q,

    output logic  [9:0] lb_addr,
    output logic        lb_we,
    output logic [11:0] lb_d
);

    function automatic logic [4:0] bank_map(input logic [3:0] i, input logic alt);
        logic [4:0] r;
        begin
            r = {1'b1, i};
            if (alt) begin
                case (i)
                    4'd0:    r = {1'b1, 4'd0};
                    4'd7:    r = {1'b1, 4'd3};
                    4'd11:   r = {1'b1, 4'd2};
                    4'd13:   r = {1'b1, 4'd1};
                    4'd14:   r = {1'b1, 4'd0};
                    default: r = {1'b0, 4'd0};
                endcase
            end
            bank_map = r;
        end
    endfunction

    function automatic logic [3:0] bank_mod(input logic [3:0] b, input logic [4:0] nb);
        logic [7:0] r;
        logic [7:0] n8;
        begin
            r  = {4'd0, b};
            n8 = {3'd0, nb};
            if (nb != 5'd0) begin
                if (r >= {n8[4:0], 3'b000}) r = r - {n8[4:0], 3'b000};
                if (r >= {n8[5:0], 2'b00})  r = r - {n8[5:0], 2'b00};
                if (r >= {n8[6:0], 1'b0})   r = r - {n8[6:0], 1'b0};
                if (r >= n8)                r = r - n8;
            end
            bank_mod = r[3:0];
        end
    endfunction

    function automatic logic grp_term(input logic [63:0] hi, input logic [63:0] lo, input logic bwd, input logic [7:0] mask);
        logic t;
        begin
            t = 1'b0;
            for (int i = 0; i < 8; i++)
                if (mask[i] && (bwd ? (hi[8 * i + 4 +: 4] == 4'hf) : (lo[8 * i +: 4] == 4'hf))) t = 1'b1;
            grp_term = t;
        end
    endfunction

    localparam logic [1:0] S_IDLE = 2'd0, S_DRAIN = 2'd1, S_E = 2'd2, S_JOB = 2'd3;

    logic  [1:0] st;
    logic  [3:0] sub;
    logic  [7:0] e;
    wire   [7:0] e_last = spr_256 ? 8'd255 : 8'd127;
    logic  [7:0] a_sy;
    logic  [1:0] l_slot;
    logic        a_flip, a_alt;
    logic  [4:0] a_nb;
    logic  [7:0] n_sy;
    logic  [1:0] n_slot;
    logic        n_flip, n_alt;
    logic  [4:0] n_nb;
    logic        pend_go, abort;

    logic [15:0] w2, w3, w4, w5;
    logic  [8:0] w1;
    logic  [7:0] kk;
    logic [12:0] m1;
    logic  [8:0] rows;
    logic [16:0] m2;
    wire  [12:0] m1_c   = kk * w5[9:5];
    wire  [8:0]  rows_c = {1'b0, kk} + {1'b0, m1[12:5]};
    wire signed [17:0] m2_c = $signed({1'b0, rows}) * $signed(w2[7:0]);
    wire  [15:0] ay     = w3 + m2[15:0];
    wire         unused_w = &{1'b0, w2[15], w2[13:9], w4[15:12], w5[15:10], m1[4:0], m2[16], m2_c[17]};

    (* ramstyle = "logic" *) logic signed [10:0] j_sx [0:3];
    (* ramstyle = "logic" *) logic        j_sfl  [0:3];
    (* ramstyle = "logic" *) logic [15:0] j_w    [0:3];
    (* ramstyle = "logic" *) logic  [3:0] j_bk   [0:3];
    (* ramstyle = "logic" *) logic  [7:0] j_cp   [0:3];
    (* ramstyle = "logic" *) logic  [4:0] j_hz   [0:3];
    (* ramstyle = "logic" *) logic [63:0] j_hi   [0:3];
    (* ramstyle = "logic" *) logic [63:0] j_lo   [0:3];
    (* ramstyle = "logic" *) logic [63:0] j_hi2  [0:3];
    (* ramstyle = "logic" *) logic [63:0] j_lo2  [0:3];
    (* ramstyle = "logic" *) logic  [1:0] j_s1   [0:3];
    logic  [3:0] j_t1;
    logic  [3:0] j_rdy;
    logic  [2:0] jp, dp, fq;

    (* ramstyle = "logic" *) logic [63:0] c_hi [0:1];
    (* ramstyle = "logic" *) logic [63:0] c_lo [0:1];
    logic  [1:0] c_cnt;
    logic        c_rd, c_wr;
    logic        c_out;
    logic        c_flush;
    logic        c_en;
    logic        c_armed;
    logic [12:0] c_gid;
    logic [63:0] c_tmp;

    logic        iu_busy, iu_pl;
    logic  [1:0] iu_kind;
    logic  [1:0] iu_slot;
    logic [16:0] iu_a;
    (* ramstyle = "logic" *) logic  [1:0] t_kind [0:7];
    (* ramstyle = "logic" *) logic  [1:0] t_slot [0:7];
    (* ramstyle = "logic" *) logic        t_pl   [0:7];
    logic  [3:0] tw, tr;

    localparam logic [1:0] D_IDLE = 2'd0, D_RUN = 2'd1, D_WAIT = 2'd2, D_WAIT1 = 2'd3;
    logic  [1:0] dst;
    logic signed [10:0] cx;
    logic        cdir, csfl;
    logic [15:0] cw;
    logic  [3:0] cbk;
    logic  [7:0] ccp;
    logic  [4:0] chz;
    logic  [6:0] xacc;
    logic [63:0] g_hi, g_lo;
    logic        gsel;
    logic  [3:0] pm;
    logic        wfirst;

    assign spr_req = iu_busy && !abort && st != S_DRAIN;
    assign spr_a   = {iu_pl, iu_a, 3'b000};

    wire  [2:0] wi   = cw[2:0];
    wire [15:0] wd   = {g_hi[8 * wi +: 8], g_lo[8 * wi +: 8]};
    logic [3:0] nib [0:3];
    logic [6:0] acc [0:4];
    logic [3:0] adv;
    logic signed [10:0] xk [0:4];
    logic [3:0] wmask;
    always_comb begin
        acc[0] = xacc;
        xk[0]  = cx;
        for (int k = 0; k < 4; k++) begin
            nib[k]     = csfl ? wd[4 * k +: 4] : wd[12 - 4 * k +: 4];
            acc[k + 1] = {1'b0, acc[k][5:0]} + {2'b00, chz};
            adv[k]     = (acc[k + 1] < 7'd64);
            xk[k + 1]  = adv[k] ? (cdir ? xk[k] - 11'sd1 : xk[k] + 11'sd1) : xk[k];
            wmask[k]   = adv[k] && (xk[k] >= 11'sd0) && (xk[k] <= 11'sd319) && nib[k] != 4'd0 && nib[k] != 4'hf;
        end
    end
    wire [3:0] eff  = wfirst ? wmask : pm;
    logic [1:0] ksel;
    always_comb begin
        ksel = 2'd0;
        if (eff[0])      ksel = 2'd0;
        else if (eff[1]) ksel = 2'd1;
        else if (eff[2]) ksel = 2'd2;
        else             ksel = 2'd3;
    end
    wire [3:0] rest    = eff & ~(4'd1 << ksel);
    wire       edge_x  = (!cdir && cx > 11'sd319) || (cdir && cx < 11'sd0);
    wire       wend    = (rest == 4'd0);
    wire       gcross  = csfl ? (cw[2:0] == 3'd0) : (cw[2:0] == 3'd7);
    wire [15:0] cw_n   = csfl ? (cw - 16'd1) : (cw + 16'd1);
    wire       row_end = (dst == D_RUN) && (edge_x || (wend && nib[3] == 4'hf));
    wire       g_next  = (dst == D_RUN) && !edge_x && wend && nib[3] != 4'hf && gcross;

    assign lb_we   = (dst == D_RUN) && !edge_x && (eff != 4'd0);
    wire signed [10:0] x_w = xk[{1'b0, ksel}];
    wire  [9:0] slot_base = {l_slot, 8'd0} + {2'd0, l_slot, 6'd0};
    assign lb_addr = slot_base + {1'b0, x_w[8:0]};
    assign lb_d    = {ccp, nib[ksel]};

    wire  [1:0] a_slot = t_slot[tr[2:0]];
    wire  [1:0] a_kind = t_kind[tr[2:0]];
    wire        a_pl   = t_pl[tr[2:0]];
    wire        a_ok   = spr_rdy && !abort && st != S_DRAIN;
    wire [15:0] a_w    = j_w[a_slot];
    wire  [7:0] a_mask = j_sfl[a_slot] ? (8'hff >> (3'd7 - a_w[2:0])) : (8'hff << a_w[2:0]);
    wire        term0  = grp_term(j_hi[a_slot], drom_q, j_sfl[a_slot], a_mask);
    wire        term1  = grp_term(j_hi2[a_slot], drom_q, j_sfl[a_slot], 8'hff);
    wire        cterm  = grp_term(c_tmp, drom_q, csfl, 8'hff);

    wire  [1:0] dps    = dp[1:0];
    wire  [2:0] njobs  = jp - dp;
    logic       q1_v;
    logic [1:0] q1_s;
    always_comb begin
        q1_v = 1'b0; q1_s = 2'd0;
        for (int k = 3; k >= 0; k--) begin
            if (3'(k) < njobs && j_rdy[2'(dps + 2'(k))] && j_s1[2'(dps + 2'(k))] == 2'd0) begin
                q1_v = 1'b1; q1_s = 2'(dps + 2'(k));
            end
        end
    end
    wire [15:0] q1_w   = j_w[q1_s];
    wire [12:0] q1_gid = j_sfl[q1_s] ? (q1_w[15:3] - 13'd1) : (q1_w[15:3] + 13'd1);

    wire [15:0] j_wd    = j_w[dps];
    wire c_want  = (dst != D_IDLE) && c_en && !c_out && !c_flush && c_cnt != 2'd2;
    wire d_start = (dst == D_IDLE) && (jp != dp) && j_rdy[dps] && !abort && st != S_DRAIN && !c_flush && !c_out;
    wire c_done  = a_ok && a_kind == 2'd2 && a_pl;
    wire c_push  = c_done && !c_flush;
    wire c_pop   = (c_cnt != 2'd0) && ((dst == D_WAIT) || (g_next && gsel));

    assign busy = (st != S_IDLE) || pend_go || (dst != D_IDLE) || (jp != dp) || (tw != tr) || iu_busy || c_out;

    wire  [7:0] bot_f = sp_q[15:8];
    wire  [7:0] top_f = sp_q[7:0];
    wire signed [9:0] tt_c = a_flip ? (10'sd224 - $signed({2'd0, bot_f})) : $signed({2'd0, top_f});
    wire signed [9:0] bb_c = a_flip ? (10'sd224 - $signed({2'd0, top_f})) : $signed({2'd0, bot_f});
    wire signed [9:0] ly   = $signed({2'd0, a_sy}) - (org_boot ? 10'sd2 : 10'sd0);
    wire        act_c  = !w2[14] && (top_f < bot_f) && (ly >= tt_c) && (ly < bb_c);
    wire  [9:0] kk_full = ly - tt_c + 10'sd1;
    wire        unused_k = &{1'b0, kk_full[9:8]};
    wire  [4:0] bm_c   = bank_map(sp_q[11:8], a_alt);
    wire  [4:0] bm_w4  = bank_map(w4[11:8], a_alt);
    wire        unused_b = &{1'b0, bm_c[3:0], bm_w4[4], x_w[10:9], a_w[15:3], q1_w[2:0]};
    wire  [3:0] bk_c   = bank_mod(bm_w4[3:0], a_nb);
    wire signed [10:0] sx0_s = a_flip ? (11'sd504 - $signed({2'd0, w1})) : ($signed({2'd0, w1}) - 11'sd184);
    wire signed [10:0] sx0_o = a_flip ? (11'sd245 - $signed({2'd0, w1})) : ($signed({2'd0, w1}) - 11'sd75);
    wire signed [10:0] sx0_c = org_boot ? sx0_o : sx0_s;
    wire        vis_c  = a_flip ? (sx0_c >= 11'sd0) : (sx0_c <= 11'sd319);
    wire        slot_free = (jp - dp) != 3'd4 && j_s1[jp[1:0]] != 2'd1;

    always_ff @(posedge clk) begin
        if (rst) begin
            st <= S_IDLE; sub <= 4'd0; e <= 8'd0; pend_go <= 1'b0; abort <= 1'b0;
            jp <= 3'd0; dp <= 3'd0; fq <= 3'd0; j_rdy <= 4'd0; j_t1 <= 4'd0;
            for (int k = 0; k < 4; k++) j_s1[k] <= 2'd0;
            iu_busy <= 1'b0; iu_kind <= 2'd0; iu_pl <= 1'b0; iu_slot <= 2'd0; iu_a <= 17'd0;
            tw <= 4'd0; tr <= 4'd0;
            dst <= D_IDLE; sp_addr <= 11'd0; gsel <= 1'b0;
            c_cnt <= 2'd0; c_rd <= 1'b0; c_wr <= 1'b0; c_out <= 1'b0; c_flush <= 1'b0; c_en <= 1'b0; c_armed <= 1'b0;
            pm <= 4'd0; wfirst <= 1'b1;
        end
        else begin
            if (abort_req && busy) abort <= 1'b1;
            if (go) begin
                pend_go <= 1'b1;
                n_sy <= sy; n_slot <= slot; n_flip <= flip; n_nb <= numbanks; n_alt <= bank_alt;
            end

            if (!iu_busy && !abort && st != S_DRAIN) begin
                if (c_want) begin
                    iu_busy <= 1'b1; iu_kind <= 2'd2; iu_pl <= 1'b0; iu_a <= {cbk, c_gid};
                    c_out <= 1'b1;
                    c_gid <= csfl ? (c_gid - 13'd1) : (c_gid + 13'd1);
                end
                else if (q1_v) begin
                    iu_busy <= 1'b1; iu_kind <= 2'd1; iu_pl <= 1'b0; iu_slot <= q1_s;
                    iu_a <= {j_bk[q1_s], q1_gid};
                    j_s1[q1_s] <= 2'd1;
                end
                else if (fq != jp) begin
                    iu_busy <= 1'b1; iu_kind <= 2'd0; iu_pl <= 1'b0; iu_slot <= fq[1:0];
                    iu_a <= {j_bk[fq[1:0]], j_w[fq[1:0]][15:3]};
                    fq <= fq + 3'd1;
                end
            end
            if (spr_req && spr_take) begin
                t_kind[tw[2:0]] <= iu_kind; t_slot[tw[2:0]] <= iu_slot; t_pl[tw[2:0]] <= iu_pl;
                tw <= tw + 4'd1;
                if (iu_pl) iu_busy <= 1'b0;
                iu_pl <= 1'b1;
            end

            if (spr_rdy) tr <= tr + 4'd1;
            if (a_ok) begin
                case (a_kind)
                    2'd0: begin
                        if (!a_pl) j_hi[a_slot] <= drom_q;
                        else begin
                            j_lo[a_slot] <= drom_q; j_rdy[a_slot] <= 1'b1;
                            j_s1[a_slot] <= term0 ? 2'd3 : 2'd0;
                        end
                    end
                    2'd1: begin
                        if (!a_pl) j_hi2[a_slot] <= drom_q;
                        else begin j_lo2[a_slot] <= drom_q; j_s1[a_slot] <= 2'd2; j_t1[a_slot] <= term1; end
                    end
                    default: begin
                        if (!a_pl) c_tmp <= drom_q;
                        else begin
                            c_out <= 1'b0;
                            if (c_flush) c_flush <= 1'b0;
                            else begin
                                c_hi[c_wr] <= c_tmp; c_lo[c_wr] <= drom_q; c_wr <= ~c_wr;
                                if (cterm) c_en <= 1'b0;
                            end
                        end
                    end
                endcase
            end

            case (st)
                S_IDLE: begin
                    if (pend_go && !abort) begin
                        pend_go <= 1'b0;
                        a_sy <= n_sy; l_slot <= n_slot; a_flip <= n_flip; a_nb <= n_nb; a_alt <= n_alt;
                        e <= 8'd0; sub <= 4'd0;
                        st <= S_E;
                    end
                end

                S_DRAIN: begin
                    if (tw == tr) begin
                        jp <= 3'd0; dp <= 3'd0; fq <= 3'd0; j_rdy <= 4'd0;
                        for (int k = 0; k < 4; k++) j_s1[k] <= 2'd0;
                        iu_busy <= 1'b0; dst <= D_IDLE;
                        c_rd <= 1'b0; c_wr <= 1'b0; c_out <= 1'b0; c_flush <= 1'b0; c_en <= 1'b0;
                        wfirst <= 1'b1;
                        pend_go <= 1'b0;
                        abort <= 1'b0;
                        st <= S_IDLE;
                    end
                end

                S_E: begin
                    case (sub)
                        4'd0: begin sp_addr <= {e, 3'd2}; sub <= 4'd1; end
                        4'd1: begin sp_addr <= {e, 3'd0}; sub <= 4'd2; end
                        4'd2: begin
                            w2 <= sp_q; sp_addr <= {e, 3'd5};
                            if (sp_q[15]) st <= S_IDLE;
                            else sub <= 4'd3;
                        end
                        4'd3: begin
                            if (act_c) begin
                                kk <= kk_full[7:0]; sp_addr <= {e, 3'd4}; sub <= 4'd4;
                            end
                            else if (e == e_last) st <= S_IDLE;
                            else begin e <= e + 8'd1; sp_addr <= {e + 8'd1, 3'd2}; sub <= 4'd1; end
                        end
                        4'd4: begin w5 <= sp_q; sp_addr <= {e, 3'd3}; sub <= 4'd5; end
                        4'd5: begin
                            w4 <= sp_q; m1 <= m1_c; sp_addr <= {e, 3'd1};
                            if (!bm_c[4]) begin
                                if (e == e_last) st <= S_IDLE;
                                else begin e <= e + 8'd1; sp_addr <= {e + 8'd1, 3'd2}; sub <= 4'd1; end
                            end
                            else sub <= 4'd6;
                        end
                        4'd6: begin w3 <= sp_q; rows <= rows_c; sub <= 4'd7; end
                        default: begin w1 <= sp_q[8:0]; m2 <= m2_c[16:0]; sub <= 4'd0; st <= S_JOB; end
                    endcase
                end

                S_JOB: begin
                    if (!vis_c || slot_free) begin
                        if (vis_c) begin
                            j_sx[jp[1:0]]  <= sx0_c;
                            j_sfl[jp[1:0]] <= w2[8];
                            j_w[jp[1:0]]   <= ay;
                            j_bk[jp[1:0]]  <= bk_c;
                            j_cp[jp[1:0]]  <= w4[7:0];
                            j_hz[jp[1:0]]  <= w5[4:0];
                            j_rdy[jp[1:0]] <= 1'b0;
                            j_s1[jp[1:0]]  <= 2'd0;
                            jp <= jp + 3'd1;
                        end
                        if (e == e_last) st <= S_IDLE;
                        else begin e <= e + 8'd1; sp_addr <= {e + 8'd1, 3'd2}; sub <= 4'd1; st <= S_E; end
                    end
                end

                default: st <= S_IDLE;
            endcase

            case (dst)
                D_IDLE: begin
                    if (d_start) begin
                        cx <= j_sx[dps]; cdir <= a_flip; csfl <= j_sfl[dps];
                        cw <= j_wd; cbk <= j_bk[dps]; ccp <= j_cp[dps]; chz <= j_hz[dps];
                        xacc <= {j_hz[dps], 2'b00};
                        g_hi <= j_hi[dps]; g_lo <= j_lo[dps]; gsel <= 1'b0;
                        c_gid <= j_sfl[dps] ? (j_wd[15:3] - 13'd2) : (j_wd[15:3] + 13'd2);
                        c_en <= 1'b0; c_armed <= 1'b0;
                        c_rd <= 1'b0; c_wr <= 1'b0;
                        wfirst <= 1'b1;
                        dst <= D_RUN;
                    end
                end

                D_RUN: begin
                    if (row_end) begin
                        wfirst <= 1'b1;
                        dst <= D_IDLE; dp <= dp + 3'd1; c_en <= 1'b0;
                        if (c_out && !c_done) c_flush <= 1'b1;
                    end
                    else if (!wend) begin
                        pm <= rest; wfirst <= 1'b0;
                    end
                    else begin
                        wfirst <= 1'b1;
                        cx <= xk[4]; xacc <= acc[4];
                        cw <= cw_n;
                        if (gcross) begin
                            if (!gsel) begin
                                if (j_s1[dps] == 2'd2) begin g_hi <= j_hi2[dps]; g_lo <= j_lo2[dps]; gsel <= 1'b1; end
                                else dst <= D_WAIT1;
                            end
                            else if (c_cnt != 2'd0) begin
                                g_hi <= c_hi[c_rd]; g_lo <= c_lo[c_rd]; c_rd <= ~c_rd;
                            end
                            else dst <= D_WAIT;
                        end
                    end
                end

                D_WAIT1: begin
                    if (j_s1[dps] == 2'd2) begin
                        g_hi <= j_hi2[dps]; g_lo <= j_lo2[dps]; gsel <= 1'b1;
                        dst <= D_RUN;
                    end
                end

                default: begin
                    if (c_cnt != 2'd0) begin
                        g_hi <= c_hi[c_rd]; g_lo <= c_lo[c_rd]; c_rd <= ~c_rd;
                        dst <= D_RUN;
                    end
                end
            endcase

            if (dst != D_IDLE && !row_end && !c_armed && j_s1[dps] == 2'd2) begin
                c_armed <= 1'b1;
                c_en <= !j_t1[dps];
            end

            if (d_start || st == S_DRAIN) c_cnt <= 2'd0;
            else c_cnt <= c_cnt + {1'b0, c_push} - {1'b0, c_pop};

            if (abort && st != S_DRAIN) begin
                st <= S_DRAIN; sub <= 4'd0; dst <= D_IDLE; iu_busy <= 1'b0;
            end
        end
    end

endmodule
