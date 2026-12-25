// m6309sv_core.sv -- m6309sv CPU core: HD6309 / HD6309E, emulation and native mode, cycle by cycle.
// Copyright (C) 2026 Rodimus.  Clean-room design; behaviour and cycle shapes: verify/datasheet/hd6309_spec.md.
// Clocking, phases and pins as m6809sv_core.sv (registered pins, data latched at E fall, EXT_EQ = the board's E / Q).
//
// Bus and execution are separate: a bus cycle only moves bytes; the work it triggers runs in the clocks after its E fall
// (x1 = latch the operands, x2 = one shared ALU / write port, x3 = a second register write).  Decode, control and pins are
// registered steps after the E fall too.  **Needs >= 8 clk per E cycle.**
//   clk after E fall: 1 decode registers | 2 control registers, operand codes | 3 x1 | 4 x2, pins | 5 x3 | .. next E fall
// Register codes are the TFR post byte's: 0 D 1 X 2 Y 3 U 4 S 5 PC 6 W 7 V 8 A 9 B A CC B DP C, D zero E E F F.

module m6309sv_core #(
    parameter bit EXT_EQ = 1'b0         // HD6309E: the phase comes from the E / Q input pins, cen4 unused
)(
    input  logic        clk,
    input  logic        cen4,
    input  logic        e_in,
    input  logic        q_in,
    input  logic        reset_n,
    input  logic        halt_n,
    input  logic        nmi_n,
    input  logic        firq_n,
    input  logic        irq_n,
    input  logic        mrdy,
    input  logic        dmabreq_n,
    input  logic  [7:0] din,
    output logic [15:0] a,
    output logic  [7:0] dout,
    output logic        rw,
    output logic        ba,
    output logic        bs,
    output logic        e,
    output logic        q,
    output logic        lic,
    output logic        avma,
    output logic        busy,
    output logic        drive,
    output logic        cyc_end,
    output logic [15:0] dbg_pc,
    output logic [15:0] dbg_x,
    output logic [15:0] dbg_y,
    output logic [15:0] dbg_u,
    output logic [15:0] dbg_s,
    output logic [15:0] dbg_w,
    output logic [15:0] dbg_v,
    output logic  [7:0] dbg_a,
    output logic  [7:0] dbg_b,
    output logic  [7:0] dbg_dp,
    output logic  [7:0] dbg_cc,
    output logic  [7:0] dbg_md,
    output logic        dbg_ifetch,
    output logic        dbg_fetchcyc,
    output logic        dbg_int,
    output logic        dbg_dead,
    output logic        dbg_dma
);
    localparam logic [5:0] ST_RST = 6'd0, ST_FETCH = 6'd1, ST_PREFIX = 6'd2, ST_BR8 = 6'd3, ST_BR16 = 6'd4, ST_BSR = 6'd5,
        ST_INH = 6'd6, ST_RTS = 6'd7, ST_SWI = 6'd8, ST_RTI = 6'd9, ST_SYNC = 6'd10, ST_SYNCW = 6'd11, ST_SYNCL = 6'd12,
        ST_CWAI = 6'd13, ST_CWAIW = 6'd14, ST_REG = 6'd15, ST_PSHPUL = 6'd16, ST_PUSH = 6'd17, ST_PULL = 6'd18,
        ST_PULT = 6'd19, ST_CCIMM = 6'd20, ST_DIR = 6'd21, ST_EXT = 6'd22, ST_IDX = 6'd23, ST_IDXF = 6'd24, ST_IND = 6'd25,
        ST_OP = 6'd26, ST_INT = 6'd27, ST_VEC = 6'd28, ST_HALT = 6'd29, ST_HREL = 6'd30, ST_PSW = 6'd31, ST_IMM = 6'd32,
        ST_MDI = 6'd33, ST_MD = 6'd34, ST_TRAP = 6'd35, ST_TFP = 6'd36, ST_TFR = 6'd37, ST_TFV = 6'd38, ST_TFW = 6'd39;

    localparam logic [3:0] O_NONE = 4'd0, O_READ8 = 4'd1, O_STORE8 = 4'd2, O_LOAD16 = 4'd3, O_STORE16 = 4'd4, O_RMW = 4'd5,
        O_TST = 4'd6, O_ARITH16 = 4'd7, O_JSR = 4'd8, O_JMP = 4'd9, O_LEA = 4'd10, O_LOAD32 = 4'd11, O_STORE32 = 4'd12,
        O_MD8 = 4'd13, O_MD16 = 4'd14, O_BIT = 4'd15;
    localparam logic [1:0] PN_BND = 2'd0, PN_VEC = 2'd1, PN_CWAIW = 2'd2, PN_JMP = 2'd3;
    localparam logic [3:0] AS_PC = 4'd0, AS_PC1 = 4'd1, AS_FFFF = 4'd2, AS_EA = 4'd3, AS_SPD = 4'd4, AS_SP = 4'd5,
        AS_VEC = 4'd6, AS_VEC1 = 4'd7, AS_FFFE = 4'd8, AS_RD = 4'd9;
    localparam logic [3:0] C_D = 4'd0, C_X = 4'd1, C_Y = 4'd2, C_U = 4'd3, C_S = 4'd4, C_PC = 4'd5, C_W = 4'd6, C_V = 4'd7,
        C_A = 4'd8, C_B = 4'd9, C_CC = 4'd10, C_DP = 4'd11, C_0 = 4'd12, C_E = 4'd14, C_F = 4'd15;
    // work started by a bus cycle
    localparam logic [4:0] K_RM = 5'd0, K_INH = 5'd1, K_RMW = 5'd2, K_IDX = 5'd3, K_OFS = 5'd4, K_BR = 5'd5, K_RR = 5'd6,
        K_TFR = 5'd7, K_LEA = 5'd8, K_MUL = 5'd9, K_MD = 5'd10, K_LDW = 5'd11, K_ST = 5'd12, K_TFS = 5'd13, K_TFD = 5'd14,
        K_BIT = 5'd15, K_DIV = 5'd16, K_SEXW = 5'd17, K_STQ = 5'd18, K_LDQ = 5'd19, K_PC3 = 5'd20;
    // ALU: 0xxxx = the opcode column of the two-operand group, 1xxxx = the low nibble of the unary group
    localparam logic [4:0] X_SUB = 5'h00, X_CMP = 5'h01, X_SBC = 5'h02, X_AND = 5'h04, X_LD = 5'h06, X_EOR = 5'h08,
        X_ADC = 5'h09, X_OR = 5'h0A, X_ADD = 5'h0B, X_TST = 5'h1D;

    // ------------------------------------------------------------------ registers
    logic  [7:0] ra, rb, rdp, cc, ir, pb, mr;                   // mr = the hidden M register (also holds AIM..TIM's byte)
    logic [15:0] rx, ry, ru, rs, rv, rw16, pc, ea, tmp;
    logic  [3:1] vec;                                          // vector $FFF0 + 2 n
    logic  [3:0] md;                                           // 3 div by zero, 2 illegal, 1 FIRQ mode, 0 native
    logic  [1:0] pg;
    logic  [5:0] st;
    logic  [3:0] k;
    logic  [5:0] mc;
    logic  [9:0] pmask;                                        // 9 PC, 8 U / S, 7 Y, 6 X, 5 DP, 4 F, 3 E, 2 B, 1 A, 0 CC
    logic        phalf, use_u, trap4, trapdz, jmp;              // jmp: PC <= EA one clk after the E fall
    logic  [1:0] pnext, ph, int_kind;
    logic        int_hw, nmi_armed, nmi_lat, nmi_s1, nmi_s0;
    logic        irq_s1, firq_s1, halt_s1, irq_s2, firq_s2, halt_s2;
    logic  [2:0] dma_ph;
    wire         dma_ov = (dma_ph != 3'd0);
    wire         nat = md[0];
    wire [15:0]  sp  = use_u ? ru : rs;
    wire [15:0]  inc = a + 16'd1;                                 // the address on the bus + 1: PC, EA, S / U

    // ------------------------------------------------------------------ decode
    // (functions hold one flat case each: Quartus 17's front end has crashed on nested ones)
    function automatic logic def1(input logic [7:0] o);
        logic [3:0] c; c = o[3:0];
        case (o[7:4])
            4'h2: def1 = (c != 4'h0);
            4'h3: def1 = (c <= 4'hB) | (c == 4'hF);
            4'h4: def1 = (c != 4'h1) & (c != 4'h2) & (c != 4'h5) & (c != 4'hB) & (c != 4'hE);
            4'h5: def1 = (c == 4'h3) | (c == 4'h4) | (c == 4'h6) | (c == 4'h9) | (c == 4'hA) | (c == 4'hC) | (c == 4'hD) | (c == 4'hF);
            4'h8: def1 = (c != 4'h7) & (c != 4'hD) & (c != 4'hF);
            4'h9, 4'hA, 4'hB: def1 = (c != 4'hD);
            4'hC: def1 = (c == 4'hE);
            4'hD, 4'hE, 4'hF: def1 = (c >= 4'hC);
            default: def1 = 1'b0;
        endcase
    endfunction
    function automatic logic def2(input logic [7:0] o);
        logic [3:0] c; c = o[3:0];
        case (o[7:4])
            4'h3: def2 = (c != 4'hE);
            4'h4, 4'h5: def2 = (c == 4'h3) | (c == 4'hA) | (c == 4'hC) | (c == 4'hD) | (c == 4'hF);
            4'h8, 4'h9, 4'hA, 4'hB: def2 = (c <= 4'h1) | (c == 4'h3) | (c == 4'h6) | (c >= 4'hB) | (c == 4'h7 && o[5:4] != 2'd0);
            4'hC, 4'hD, 4'hE, 4'hF: def2 = (c <= 4'h1) | (c == 4'h6) | (c == 4'hB) | (c == 4'h7 && o[5:4] != 2'd0);
            default: def2 = 1'b0;
        endcase
    endfunction
    function automatic logic def0(input logic [7:0] o);
        logic [3:0] c; c = o[3:0];
        case (o[7:4])
            4'h1: def0 = (c != 4'h5) & (c != 4'h8) & (c != 4'hB);
            4'h3: def0 = (c != 4'h8) & (c != 4'hE);
            4'h4, 4'h5: def0 = (c != 4'h1) & (c != 4'h2) & (c != 4'h5) & (c != 4'hB) & (c != 4'hE);
            4'h8, 4'hC: def0 = (c != 4'h7) & (c != 4'hF);
            default: def0 = 1'b1;
        endcase
    endfunction
    function automatic logic is_imop(input logic [7:0] o);     // OIM AIM EIM TIM (page 0)
        is_imop = (o[7:4] == 4'h0 || o[7:5] == 3'b011) && (o[3:0] == 4'h1 || o[3:0] == 4'h2 || o[3:0] == 4'h5 || o[3:0] == 4'hB);
    endfunction
    function automatic logic is_one(input logic [1:0] p, input logic [7:0] o);   // o n in emulation mode, o in native mode
        is_one = (o[7:5] == 3'b010) || (p == 2'd0 && (o == 8'h12 || o == 8'h19 || o == 8'h1D || o == 8'h3A));
    endfunction

    wire       up  = ir[7];
    wire [3:0] col = ir[3:0];
    wire       pg0 = (pg == 2'd0), pg1 = (pg == 2'd1), pg2 = (pg == 2'd2);
    logic       mem1, imop, bitop, is_imm;
    logic [3:0] d_op, d_op_c, rcode, rcode_c, acol;
    wire        mem1_c  = pg0 & (ir[7:4] == 4'h0 || ir[7:5] == 3'b011);
    wire        bitop_c = pg2 & (ir[7:3] == 5'b00110);
    always_ff @(posedge clk) begin
        mem1 <= mem1_c; imop <= pg0 & is_imop(ir); bitop <= bitop_c; is_imm <= up & (ir[5:4] == 2'd0);
        d_op <= d_op_c; rcode <= rcode_c;
        acol <= (col == 4'h3) ? ((pg0 & ir[6]) ? 4'hB : pg0 ? 4'h0 : 4'h1) : (col == 4'hC) ? 4'h1 : col;
    end
    wire is_imm_c = up & (ir[5:4] == 2'd0);
    always_comb begin
        d_op_c = O_NONE;
        if (mem1_c) d_op_c = (col == 4'hE) ? O_JMP : (col == 4'hD) ? O_TST : (col == 4'hB) ? O_READ8 : O_RMW;
        else if (bitop_c) d_op_c = (ir[2:0] == 3'd7) ? O_RMW : O_BIT;
        else if (!up) d_op_c = O_LEA;
        else case (col)
            4'h3:    d_op_c = O_ARITH16;
            4'h6:    d_op_c = pg1 ? O_LOAD16 : O_READ8;
            4'h7:    d_op_c = pg1 ? O_STORE16 : O_STORE8;
            4'hC:    d_op_c = !ir[6] ? O_ARITH16 : pg1 ? O_LOAD32 : O_LOAD16;
            4'hD:    d_op_c = pg2 ? O_MD8 : !ir[6] ? O_JSR : is_imm_c ? O_LOAD32 : pg1 ? O_STORE32 : O_STORE16;
            4'hE:    d_op_c = pg2 ? O_MD16 : O_LOAD16;
            4'hF:    d_op_c = pg2 ? O_MD16 : O_STORE16;
            default: d_op_c = pg1 ? O_ARITH16 : O_READ8;
        endcase
    end
                                                               // the instruction's register
    always_comb begin
        rcode_c = pg1 ? (ir[4] ? C_W : C_D) : {1'b1, pg2, pg2, ir[4]};                              // 4x / 5x
        if (ir[7:4] == 4'h3) rcode_c = (ir[1:0] == 2'd0) ? C_X : (ir[1:0] == 2'd1) ? C_Y : ir[0] ? C_U : C_S;   // LEA
        if (up) begin
            rcode_c = {1'b1, pg2, pg2, ir[6]};
            if (pg1) rcode_c = (col <= 4'h1 || col == 4'h6 || col == 4'h7 || col == 4'hB) ? C_W : C_D;
            if (col == 4'h3) rcode_c = pg2 ? C_U : C_D;
            if (col == 4'hC) rcode_c = ir[6] ? C_D : pg0 ? C_X : pg1 ? C_Y : C_S;
            if (col == 4'hD) rcode_c = C_D;
            if (col >= 4'hE) rcode_c = ir[6] ? (pg1 ? C_S : C_U) : (pg1 ? C_Y : C_X);
        end
    end

    logic bcond;
    always_comb begin
        case (ir[3:1])
            3'd0: bcond = 1'b1;
            3'd1: bcond = ~(cc[0] | cc[2]);
            3'd2: bcond = ~cc[0];
            3'd3: bcond = ~cc[2];
            3'd4: bcond = ~cc[1];
            3'd5: bcond = ~cc[3];
            3'd6: bcond = ~(cc[3] ^ cc[1]);
            default: bcond = ~(cc[2] | (cc[3] ^ cc[1]));
        endcase
        bcond = bcond ^ ir[0];
    end
    wire br_uncond = pg0 & (ir[7:4] == 4'h1);                  // LBRA / LBSR
    wire taken     = br_uncond | bcond;

    // indexed post byte: {trap, W form, cycles after the post byte - 1 (native), extra in emulation mode}
    wire       pw  = pb[7] & ((pb[3:0] == 4'hF && !pb[4]) | (pb[3:0] == 4'h0 && pb[4]));             // ,W n16,W ,W++ ,--W
    wire       pe16 = (pb == 8'h9F);
    wire       pbad = pb[7] & pb[4] & (pb[3:0] == 4'h2 || (pb[3:0] == 4'hF && !pe16));
    wire       ind = pb[7] & pb[4];
    wire       p2b  = pb[7] & ((pw ? (pb[6:5] == 2'd1) : (pb[3:0] == 4'h9 || pb[3:0] == 4'hD)) | pe16);   // two offset bytes
    wire       p1b  = pb[7] & ~pw & (pb[3:0] == 4'h8 || pb[3:0] == 4'hC);
    logic [2:0] il, il_c;
    always_ff @(posedge clk) il <= il_c;
    always_comb begin
        il_c = 3'd1;
        if (pe16) il_c = nat ? 3'd1 : 3'd2;
        else if (pw) il_c = (pb[6:5] == 2'd0) ? 3'd0 : (pb[6:5] == 2'd1) ? 3'd2 : 3'd1;
        else if (pb[7]) case (pb[3:0])
            4'h0, 4'h2: il_c = nat ? 3'd1 : 3'd2;
            4'h1, 4'h3: il_c = nat ? 3'd2 : 3'd3;
            4'h4:       il_c = 3'd0;
            4'h9:       il_c = nat ? 3'd3 : 3'd4;
            4'hB:       il_c = nat ? 3'd2 : 3'd4;
            4'hD:       il_c = nat ? 3'd3 : 3'd5;
            default:    il_c = 3'd1;
        endcase
    end

    // ------------------------------------------------------------------ interrupts / boundary
    wire take_nmi  = nmi_lat;
    wire take_firq = ~firq_s2 & ~cc[6];
    wire take_irq  = ~irq_s2 & ~cc[4];
    wire any_int   = take_nmi | take_firq | take_irq;
    wire sync_wake = nmi_lat | ~firq_s2 | ~irq_s2;
    wire [5:0] bnd_st = !halt_s2 ? ST_HALT : any_int ? ST_INT : ST_FETCH;

    // ------------------------------------------------------------------ push / pull
    logic        pushing;                                      // pmask is mirrored for a push: both directions take the lowest bit
    logic [3:0] pb_lo;
    always_comb begin
        pb_lo = 4'd9;
        for (int i = 9; i >= 0; i--) if (pmask[i]) pb_lo = 4'(i);
    end
    function automatic logic [3:0] pcode(input logic [3:0] n, input logic u);
        case (n)
            4'd9: pcode = C_PC;  4'd8: pcode = u ? C_S : C_U;  4'd7: pcode = C_Y;  4'd6: pcode = C_X;  4'd5: pcode = C_DP;
            4'd4: pcode = C_F;   4'd3: pcode = C_E;  4'd2: pcode = C_B;  4'd1: pcode = C_A;  default: pcode = C_CC;
        endcase
    endfunction
    wire [3:0] pp_code = pcode(pushing ? 4'd9 - pb_lo : pb_lo, use_u);
    wire       pp_last = ((pmask & (pmask - 10'd1)) == 10'd0) & (pp_code[3] | phalf);
    function automatic logic [9:0] mir(input logic [9:0] m);
        mir = {m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9]};
    endfunction
    function automatic logic [9:0] pmap(input logic [7:0] m);
        pmap = {m[7:3], 2'b00, m[2:0]};
    endfunction
    wire [9:0] full = {3'b111, nat, nat, 5'b11111};               // (mirrored: all frames are pushed)

    // ------------------------------------------------------------------ per-cycle control: bus + next state
    // (*_x: this cycle's values from the state; the registered copies are used from 3 clk after the E fall on)
    logic  [3:0] asrc, nk, wcode, asrc_x, nk_x, wcode_x;
    logic        c_rw, c_tri, c_bs, c_busy, c_last, c_halted, whi, wtmp, c_dead, nx_dead;
    logic        c_rw_x, c_tri_x, c_bs_x, c_busy_x, c_last_x, c_halted_x, whi_x, wtmp_x;
    logic  [5:0] nst, nst_x, bnd_q;
    always_ff @(posedge clk) begin
        asrc <= asrc_x; nk <= nk_x; wcode <= wcode_x; c_rw <= c_rw_x; c_tri <= c_tri_x; c_bs <= c_bs_x; c_busy <= c_busy_x;
        c_last <= c_last_x; c_halted <= c_halted_x; whi <= whi_x; wtmp <= wtmp_x; c_dead <= c_dead_x; nx_dead <= nx_dead_x;
        nst <= nst_x; bnd_q <= bnd_st;
    end
    logic  [1:0] op_last;
    always_comb begin
        case (d_op)
            O_LOAD16, O_STORE16, O_MD16, O_BIT: op_last = 2'd1;
            O_JSR:                 op_last = (nat && ir[5:4] == 2'd2) ? 2'd0 : 2'd1;
            O_TST:                 op_last = nat ? 2'd1 : 2'd2;
            O_ARITH16:             op_last = nat ? 2'd1 : 2'd2;
            O_RMW:                 op_last = 2'd2;
            O_LOAD32, O_STORE32:   op_last = 2'd3;
            default:               op_last = 2'd0;
        endcase
    end
    function automatic logic op_dead(input logic [3:0] op, input logic [3:0] n);
        case (op)
            O_RMW, O_JSR, O_BIT: op_dead = (n == 4'd1);
            O_TST:         op_dead = (n != 4'd0);
            O_ARITH16:     op_dead = (n == 4'd2);
            O_LEA:         op_dead = 1'b1;
            default:       op_dead = 1'b0;
        endcase
    endfunction
    function automatic logic is_dead(input logic [5:0] s, input logic [3:0] n, input logic nt, input logic od,
                                     input logic p2, input logic dr);
        case (s)
            ST_BR8, ST_DIR, ST_PSW: is_dead = (n == 4'd1);
            ST_BR16:           is_dead = (n >= 4'd2);
            ST_BSR, ST_MD, ST_TFV, ST_CWAIW: is_dead = 1'b1;
            ST_INH, ST_REG, ST_MDI, ST_TRAP, ST_TFP: is_dead = (n != 4'd0);
            ST_RTS:            is_dead = (n == 4'd3);
            ST_SWI:            is_dead = (n == 4'd1) & ~nt;
            ST_CWAI, ST_EXT, ST_IND: is_dead = (n == 4'd2);
            ST_PSHPUL:         is_dead = (n == 4'd1) | (n == 4'd2);
            ST_INT:            is_dead = (n == (nt ? 4'd3 : 4'd2));
            ST_VEC:            is_dead = (n == 4'd0) | (n == 4'd3);
            ST_RST:            is_dead = (n == 4'd5);
            ST_IDXF:           is_dead = (n != 4'd0) & ~(n == 4'd1 & (p2 | dr));
            ST_OP:             is_dead = od;
            default:           is_dead = 1'b0;
        endcase
    endfunction
    wire pdr    = pb[7] & ~pw & (pb[3:0] == 4'hB);
    wire c_dead_x = is_dead(st, k, nat, op_dead(d_op, k), p2b, pdr);
    wire nx_dead_x = is_dead(nst_x, nk_x, nat, op_dead(d_op, nk_x), p2b, pdr);
    logic [5:0] mdl;                                           // MULD / DIVD / DIVQ internal cycles
    wire  [15:0] w_dec = rw16 - 16'd1;
    wire  tf_bad = (pb[7:4] > 4'd4) | (pb[3:0] > 4'd4);

    always_comb begin
        asrc_x = AS_FFFF; c_rw_x = 1'b1; c_tri_x = 1'b0; c_bs_x = 1'b0; c_busy_x = 1'b0; c_last_x = 1'b0; c_halted_x = 1'b0;
        wcode_x = rcode; whi_x = 1'b0; wtmp_x = 1'b0;
        nst_x = st; nk_x = k + 4'd1;
        case (st)
            ST_RST: begin
                asrc_x = (k == 4'd4) ? AS_VEC1 : (k == 4'd5) ? AS_FFFF : AS_FFFE;
                c_bs_x = (k == 4'd3) | (k == 4'd4); c_busy_x = (k == 4'd3);
                if (k == 4'd5) c_last_x = 1'b1;
            end
            ST_FETCH, ST_PREFIX: begin asrc_x = AS_PC; nk_x = 4'd0; nst_x = ST_INH; end                 // decoded in the datapath
            ST_BR8: begin
                if (k == 4'd0) asrc_x = AS_PC;
                if (k == 4'd1) begin if (ir == 8'h8D) begin nst_x = ST_BSR; nk_x = 4'd0; end else c_last_x = 1'b1; end
            end
            ST_BR16: begin
                if (k <= 4'd1) asrc_x = AS_PC;
                if ((k == 4'd2 && (nat || !taken)) || k == 4'd3) begin
                    if (br_uncond && ir[0]) begin nst_x = ST_BSR; nk_x = 4'd0; end else c_last_x = 1'b1;
                end
            end
            ST_BSR: if (nat || k == 4'd1) begin nst_x = ST_PUSH; nk_x = 4'd0; end
            ST_INH: begin
                // MUL o n v x9 (native x8); SEXW o n v v; ABX o n v; the rest o n
                if (k == 4'd0) asrc_x = AS_PC;
                c_last_x = (ir == 8'h3D && pg0) ? (k == (nat ? 4'd8 : 4'd9)) : (ir == 8'h14) ? (k == 4'd2) :
                         (ir == 8'h3A) ? (k == 4'd1) : 1'b1;
            end
            ST_RTS: begin
                asrc_x = (k == 4'd0) ? AS_PC : (k == 4'd3) ? AS_FFFF : AS_SP;
                c_last_x = (k == 4'd3);
            end
            ST_SWI: begin
                if (k == 4'd0 || nat) asrc_x = AS_PC;
                if (k == 4'd1) begin nst_x = ST_PUSH; nk_x = 4'd0; end
            end
            ST_RTI: begin
                asrc_x = (k == 4'd0) ? AS_PC : AS_SP;
                if (k == 4'd1) begin nst_x = ST_PULL; nk_x = 4'd0; end
            end
            ST_SYNC: begin asrc_x = AS_PC; nst_x = ST_SYNCW; nk_x = 4'd0; end
            ST_SYNCW: begin c_tri_x = 1'b1; c_halted_x = 1'b1; if (sync_wake) nst_x = ST_SYNCL; end
            ST_SYNCL: begin c_tri_x = 1'b1; c_last_x = 1'b1; end
            ST_CWAI: begin
                if (k <= 4'd1) asrc_x = AS_PC;
                if (k == 4'd2) begin nst_x = ST_PUSH; nk_x = 4'd0; end
            end
            ST_CWAIW: begin
                nk_x = 4'd0;
                if (!halt_s2) c_halted_x = 1'b1;
                else if (any_int) begin nst_x = ST_VEC; nk_x = 4'd1; end
            end
            ST_REG: begin                                                                          // TFR EXG xxxR
                if (k == 4'd0) asrc_x = AS_PC;
                c_last_x = (k == (!pg0 ? 4'd1 : ir[0] ? (nat ? 4'd2 : 4'd4) : (nat ? 4'd3 : 4'd6)));
            end
            ST_PSHPUL: begin
                asrc_x = (k == 4'd0) ? AS_PC : (k == 4'd3) ? AS_SP : AS_FFFF;
                if (!ir[0] && k == (nat ? 4'd2 : 4'd3)) begin
                    nk_x = 4'd0; nst_x = ST_PUSH; if (pmask == 10'd0) c_last_x = 1'b1; end
                if (ir[0] && k == (nat ? 4'd1 : 4'd2)) begin nk_x = 4'd0; nst_x = (pmask == 10'd0) ? ST_PULT : ST_PULL; end
            end
            ST_PSW: begin                                                                          // PSHSW / PULSW ..: o o n v
                if (k == 4'd0) asrc_x = AS_PC;
                if (k == 4'd1) begin nk_x = 4'd0; nst_x = ir[0] ? ST_PULL : ST_PUSH; end
            end
            ST_PUSH: begin
                asrc_x = AS_SPD; c_rw_x = 1'b0; nk_x = 4'd0; wcode_x = pp_code; whi_x = phalf;
                if (pp_last) case (pnext)
                    PN_VEC:   nst_x = ST_VEC;
                    PN_CWAIW: nst_x = ST_CWAIW;
                    default:  c_last_x = 1'b1;
                endcase
            end
            ST_PULL: begin
                asrc_x = AS_SP; nk_x = 4'd0;
                if (pp_last) begin if (pg1) c_last_x = 1'b1; else nst_x = ST_PULT; end
            end
            ST_PULT: begin asrc_x = AS_SP; c_last_x = 1'b1; end
            ST_CCIMM: begin
                asrc_x = AS_PC;
                c_last_x = (k == 4'd1);
            end
            ST_IMM: begin                                                                          // AIM.. byte, BAND.. post byte
                asrc_x = AS_PC; nk_x = 4'd0;
                nst_x = bitop ? ST_DIR : (ir[7:4] == 4'h0) ? ST_DIR : ir[4] ? ST_EXT : ST_IDX;
            end
            ST_DIR: begin
                if (k == 4'd0) asrc_x = AS_PC;
                if (k == 4'd1 || nat || imop) begin nk_x = 4'd0; if (d_op == O_JMP) c_last_x = 1'b1; else nst_x = ST_OP; end
            end
            ST_EXT: begin
                if (k <= 4'd1) asrc_x = AS_PC;
                if (k == 4'd2 || (k == 4'd1 && (nat || imop))) begin
                    nk_x = 4'd0; if (d_op == O_JMP) c_last_x = 1'b1; else nst_x = ST_OP; end
            end
            ST_IDX: begin asrc_x = AS_PC; nst_x = ST_IDXF; nk_x = 4'd0; end
            ST_IDXF: begin
                asrc_x = (k == 4'd0 || (k == 4'd1 && p2b)) ? AS_PC : (k == 4'd1 && pdr) ? AS_PC1 : AS_FFFF;
                if (pbad) begin if (k == 4'd2) begin nst_x = ST_PUSH; nk_x = 4'd0; end end
                else if (k == {1'b0, il}) begin
                    nk_x = 4'd0;
                    if (ind) nst_x = ST_IND; else if (d_op == O_JMP) c_last_x = 1'b1; else nst_x = ST_OP;
                end
            end
            ST_IND: begin
                if (k <= 4'd1) asrc_x = AS_EA;
                c_busy_x = (k == 4'd0);
                if (k == 4'd2) begin nk_x = 4'd0; if (d_op == O_JMP) c_last_x = 1'b1; else nst_x = ST_OP; end
            end
            ST_OP: begin
                asrc_x = is_imm ? AS_PC : AS_EA;
                case (d_op)
                    O_STORE8:  c_rw_x = 1'b0;
                    O_STORE16: begin c_rw_x = 1'b0; whi_x = ~k[0]; c_busy_x = ~k[0]; end
                    O_STORE32: begin c_rw_x = 1'b0; whi_x = ~k[0]; c_busy_x = (k != 4'd3); if (k[1]) wcode_x = C_W; end
                    O_RMW:     begin c_rw_x = (k != 4'd2); wtmp_x = 1'b1; c_busy_x = (k <= 4'd1); end
                    O_LOAD16, O_ARITH16, O_MD16: c_busy_x = (k == 4'd0) & ~is_imm;
                    O_LOAD32:  c_busy_x = (k != 4'd3) & ~is_imm;
                    default: ;
                endcase
                if (c_dead_x) asrc_x = AS_FFFF;
                if (k == {2'b00, op_last}) begin
                    nk_x = 4'd0;
                    if (d_op == O_JSR) nst_x = ST_PUSH;
                    else if (d_op == O_MD8 || d_op == O_MD16) nst_x = ST_MD;
                    else c_last_x = 1'b1;
                end
            end
            ST_MDI: begin if (k == 4'd0) asrc_x = AS_PC; c_last_x = (k == (ir[0] ? 4'd2 : 4'd1)); end   // BITMD i v, LDMD i v v
            ST_MD: begin
                nk_x = 4'd0;
                if (mc == mdl) begin if (trapdz) nst_x = ST_PUSH; else c_last_x = 1'b1; end
            end
            ST_TRAP: begin
                if (k == 4'd0) asrc_x = AS_PC;
                if (k == (trap4 ? 4'd3 : 4'd2)) begin nst_x = ST_PUSH; nk_x = 4'd0; end
            end
            ST_TFP: begin                                                                          // TFM: o o p v v v
                if (k == 4'd0) asrc_x = AS_PC;
                if (tf_bad && k == 4'd4) begin nst_x = ST_PUSH; nk_x = 4'd0; end
                if (!tf_bad && k == 4'd3) begin
                    nk_x = 4'd0; if (rw16 == 16'd0) c_last_x = 1'b1; else nst_x = ST_TFR; end
            end
            ST_TFR: begin asrc_x = AS_RD; wcode_x = pb[7:4]; nst_x = ST_TFV; nk_x = 4'd0; end
            ST_TFV: begin
                nk_x = 4'd0; nst_x = ST_TFW;
                if (any_int) begin nst_x = ST_INT; nk_x = nat ? 4'd3 : 4'd2; end
            end
            ST_TFW: begin
                asrc_x = AS_RD; wcode_x = pb[3:0]; c_rw_x = 1'b0; wtmp_x = 1'b1; nk_x = 4'd0;
                if (rw16 == 16'd0) c_last_x = 1'b1; else nst_x = ST_TFR;
            end
            ST_INT: begin
                if (!c_dead_x) asrc_x = AS_PC;
                if (c_dead_x) begin nst_x = ST_PUSH; nk_x = 4'd0; end
            end
            ST_VEC: begin
                asrc_x = (k == 4'd1) ? AS_VEC : (k == 4'd2) ? AS_VEC1 : AS_FFFF;
                c_bs_x = (k == 4'd1) | (k == 4'd2); c_busy_x = (k == 4'd1);
                c_last_x = (k == 4'd3);
            end
            ST_HALT: begin c_tri_x = 1'b1; c_halted_x = 1'b1; if (halt_s2) begin nst_x = ST_HREL; nk_x = 4'd0; end end
            ST_HREL: begin c_tri_x = 1'b1; nk_x = 4'd0; nst_x = any_int ? ST_INT : ST_FETCH; end
            default: begin nst_x = ST_FETCH; nk_x = 4'd0; end
        endcase
        if (c_last_x) begin nst_x = bnd_st; nk_x = 4'd0; end
    end

    // ------------------------------------------------------------------ phase / cycle timing (as m6809sv_core)
    logic eq_e_p, eq_q_p;
    always_ff @(posedge clk) begin eq_e_p <= e_in; eq_q_p <= q_in; end
    wire       eq_qr = q_in & ~eq_q_p, eq_er = e_in & ~eq_e_p, eq_qf = ~q_in & eq_q_p, eq_ef = ~e_in & eq_e_p;
    wire       cen   = EXT_EQ ? (eq_qr | eq_er | eq_qf | eq_ef) : cen4;
    logic rst_al_n;
    always_ff @(posedge clk) if (!reset_n) rst_al_n <= 1'b0; else if (eq_ef) rst_al_n <= 1'b1;
    wire  rstn = EXT_EQ ? rst_al_n : reset_n;
    wire [1:0] phc = EXT_EQ ? (eq_qr ? 2'd0 : eq_er ? 2'd1 : eq_qf ? 2'd2 : 2'd3) : ph;
    wire adv = cen & ~(phc == 2'd3 & ~mrdy & (dma_ov | ~dbg_dead));
    assign cyc_end = adv & (phc == 2'd3) & rstn;
    wire cyc_run   = cyc_end & ~dma_ov;
    wire q_fall    = cen & (phc == 2'd2) & ~dma_ov;
    wire q_rise    = cen & (phc == 2'd0);

    logic        x0, xs, x1, x2, x3;
    logic  [3:0] ca, cb, ca_x, cb_x;                                       // register codes of the two operands
    // ------------------------------------------------------------------ register read
    logic        rr1;                                          // xxxR reads PC one ahead (measured)
    always_ff @(posedge clk) rr1 <= xs & (xk == K_RR);
    wire  [15:0] pc_r = pc + {15'd0, rr1};
    function automatic logic [15:0] rf(input logic [3:0] c);
        case (c)
            C_D: rf = {ra, rb};  C_X: rf = rx;  C_Y: rf = ry;  C_U: rf = ru;  C_S: rf = rs;  C_PC: rf = pc_r;
            C_W: rf = rw16;      C_V: rf = rv;  C_A: rf = {8'h00, ra};  C_B: rf = {8'h00, rb};  C_CC: rf = {8'h00, cc};
            C_DP: rf = {8'h00, rdp};  C_E: rf = {8'h00, rw16[15:8]};  C_F: rf = {8'h00, rw16[7:0]};
            default: rf = 16'h0000;
        endcase
    endfunction
    wire [15:0] ra_v = rf(x1 ? ca : wcode), rb_v = rf(cb);     // port A: the ALU at x1, else store / push data, TFM addresses
    logic [15:0] addr_n;
    always_comb begin
        case (asrc)
            AS_PC:   addr_n = pc;
            AS_PC1:  addr_n = inc;                             // (the cycle before was at PC)
            AS_EA:   addr_n = ea;
            AS_SPD:  addr_n = sp - 16'd1;
            AS_SP:   addr_n = sp;
            AS_VEC:  addr_n = {12'hFFF, vec, 1'b0};
            AS_VEC1: addr_n = {12'hFFF, vec, 1'b1};
            AS_FFFE: addr_n = 16'hFFFE;
            AS_RD:   addr_n = ra_v;
            default: addr_n = 16'hFFFF;
        endcase
    end
    wire [7:0] wdat_n = c_rw ? 8'hFF : wtmp ? tmp[7:0] : whi ? ra_v[15:8] : ra_v[7:0];

    // ------------------------------------------------------------------ execution: x1 operands, x2 ALU + write, x3 second write
    logic  [4:0] xk;
    logic [15:0] oa, ob;
    logic  [4:0] xop;
    logic        x16, xfl, xnov, xh, xdiv, xsexw, xmul, xdaa, xnon, xtfr;
    logic        xwr, xea, xtmp, xtwo, xidx;
    logic  [3:0] xd, xd2;

    logic        dv_zero, dv_range, dv_twos, dv_nn, dv_nd;
    logic [15:0] dv_d, dv_w;
    logic  [3:0] dv_nzvc;
    m6309sv_div u_div (.clk(clk), .start(x1 & (xk == K_DIV)), .is_q(col == 4'hE), .num({ra, rb, rw16}), .den(tmp),
        /* verilator lint_off PINCONNECTEMPTY */ .busy(), /* verilator lint_on PINCONNECTEMPTY */ .zero(dv_zero), .ov_range(dv_range),
        .ov_twos(dv_twos), .res_d(dv_d), .res_w(dv_w), .nzvc(dv_nzvc), .neg_num(dv_nn), .neg_den(dv_nd));
    wire         muld = (col == 4'hF);
    logic signed [31:0] mul_r;
    always_ff @(posedge clk) begin
        mul_r <= $signed(up ? {ra, rb} : {8'h00, ra}) * $signed(up ? tmp : {8'h00, rb});
        mdl <= muld ? (6'd23 + {4'd0, ra[7] & tmp[15], ra[7] ^ tmp[15]} + {5'd0, ra[7] ^ tmp[15]}) :
               dv_zero ? 6'd3 :
               ((col == 4'hE) ? 6'd29 : 6'd21) + {5'd0, dv_nn} + {5'd0, dv_nd}
               - (dv_range ? ((col == 4'hE) ? 6'd21 : 6'd13) : {5'd0, dv_twos & (col == 4'hD)});
        trapdz <= dv_zero & ~muld;
    end
    wire  [31:0] md_r = muld ? mul_r : {dv_d, dv_w};

    logic  [7:0] daa_c;
    always_comb begin
        daa_c = 8'h00;
        if (cc[5] || ra[3:0] > 4'h9) daa_c = 8'h06;
        if (cc[0] || ra[7:4] > 4'h9 || (ra[7:4] > 4'h8 && ra[3:0] > 4'h9)) daa_c = daa_c | 8'h60;
        if (cc[0] && ra[7:4] == 4'h8) daa_c = daa_c + 8'h20;
        if (cc[0] && ra[7:4] == 4'h9) begin
            if (ra[3:0] <= 4'h7) daa_c = daa_c + 8'h10;
            if (ra[3:0] == 4'h8) daa_c = 8'h68;
            if (ra[3:0] == 4'h9) daa_c = {7'b0110_100, 1'b0} - {7'd0, cc[5]};
        end
    end

    // register-register sizes: a 16-bit destination takes D for A / B, W for E / F
    wire         rr16 = ~pb[3];
    always_ff @(posedge clk) begin ca <= ca_x; cb <= cb_x; end
    always_comb begin
        ca_x = rcode; cb_x = rcode;
        case (xk)
            K_IDX, K_OFS: begin
                ca_x = pw ? C_W : (pb[3:0] == 4'hC || pb[3:0] == 4'hD) & pb[7] ? C_PC :
                     (pb[6:5] == 2'd0) ? C_X : (pb[6:5] == 2'd1) ? C_Y : (pb[6:5] == 2'd2) ? C_U : C_S;
                case (pb[3:0])
                    4'h5: cb_x = C_B;  4'h6: cb_x = C_A;  4'h7: cb_x = C_E;  4'hA: cb_x = C_F;  4'hB: cb_x = C_D;  4'hE: cb_x = C_W;
                    default: cb_x = C_0;
                endcase
            end
            K_BR, K_PC3: ca_x = C_PC;
            K_RR:  begin ca_x = pb[3:0];
                         cb_x = (rr16 && pb[7:5] == 3'b100) ? C_D : (rr16 && pb[7:5] == 3'b111) ? C_W : pb[7:4]; end
            K_TFR: begin ca_x = pb[7:4]; cb_x = ir[0] ? pb[7:4] : pb[3:0]; end
            K_TFS: ca_x = pb[7:4];
            K_TFD: ca_x = pb[3:0];
            K_BIT, K_RMW: ca_x = (pb[7:6] == 2'd0) ? C_CC : (pb[7:6] == 2'd1) ? C_A : (pb[7:6] == 2'd2) ? C_B : C_0;
            K_INH: if (ir == 8'h19) ca_x = C_A; else if (ir == 8'h1D) cb_x = C_B; else if (ir == 8'h3A) begin ca_x = C_X; cb_x = C_B; end
            K_STQ: ca_x = C_D;
            default: ;
        endcase
    end
    wire signed [7:0] eb = rb_v[7:0];
    function automatic logic hi_dst(input logic [3:0] c);      // TFR / EXG of a 16-bit register: these take the high byte
        hi_dst = (c == C_A) | (c == C_E) | (c == C_DP);
    endfunction
    wire        bm = tmp[{1'b0, pb[5:3]}], br = ra_v[{1'b0, pb[2:0]}];
    wire        bx = bm ^ ir[0];                               // BIAND BIOR BIEOR invert the memory bit
    wire        bn = (ir[2:1] == 2'd0) ? (br & bx) : (ir[2:1] == 2'd1) ? (br | bx) : (ir[2:1] == 2'd2) ? (br ^ bx) : bm;
    logic [7:0] bmask;
    always_comb begin bmask = 8'h00; bmask[pb[2:0]] = 1'b1; end
    wire  [7:0] st_b = ra_v[{1'b0, pb[5:3]}] ? (tmp[7:0] | bmask) : (tmp[7:0] & ~bmask);

    // ALU on the latched operands
    // unary: 0 - x = ~x + 1, x - 1 = x + ~0, x + 1 = x + 0 + 1 (ob = 0)
    wire         neg  = (xop == 5'h10), dec = (xop == 5'h1A), incr = (xop == 5'h1C);
    wire         sub  = (~xop[4] & (xop[3:0] <= 4'h2)) | dec;
    wire         cin  = (xop == X_SBC) ? ~cc[0] : (xop == X_ADC) ? cc[0] : ((sub & ~dec) | neg | incr);
    wire  [16:0] oax  = {1'b0, oa} ^ {17{neg}};
    wire  [16:0] obx  = {1'b0, ob} ^ {17{sub}};
    wire  [16:0] sum  = oax + obx + {16'd0, cin};
    logic [15:0] res;
    logic        fc, fv;
    wire         top  = x16 ? oa[15] : oa[7], top1 = x16 ? oa[14] : oa[6];
    wire         si   = (xop[3:0] == 4'h6) ? cc[0] : (xop[3:0] == 4'h7) & top;                     // ROR / ASR / LSR in
    always_comb begin
        res = sum[15:0]; fc = x16 ? sum[16] : sum[8];
        fv  = x16 ? (~(oax[15] ^ obx[15]) & (oax[15] ^ sum[15])) : (~(oax[7] ^ obx[7]) & (oax[7] ^ sum[7]));
        if (!xop[4]) case (xop[3:0])
            4'h4, 4'h5: begin res = oa & ob; fv = 1'b0; end
            4'h6:       begin res = ob;      fv = 1'b0; end
            4'h8:       begin res = oa ^ ob; fv = 1'b0; end
            4'hA:       begin res = oa | ob; fv = 1'b0; end
            default: ;
        endcase else case (xop[3:0])
            4'h3:       begin res = ~oa; fv = 1'b0; fc = 1'b1; end
            4'h4, 4'h6, 4'h7: begin res = x16 ? {si, oa[15:1]} : {8'h00, si, oa[7:1]}; fc = oa[0]; end
            4'h8, 4'h9: begin res = {oa[14:0], xop[0] & cc[0]}; fc = top; fv = top ^ top1; end
            4'hD:       begin res = oa; fv = 1'b0; end
            4'hF:       begin res = 16'h0000; fv = 1'b0; fc = 1'b0; end
            default: ;
        endcase
        if (xdaa) begin fc = cc[0] | sum[8]; fv = fc ^ sum[7]; end
        if (xmul) fc = res[7];
    end
    wire res_z = xsexw ? (rw16 == 16'h0000) : x16 ? (res == 16'h0000) : (res[7:0] == 8'h00);
    wire up_v  = ~xnov & ~(xop[4] & (xop[3:0] == 4'h4 || xop[3:0] == 4'h6 || xop[3:0] == 4'h7));
    wire up_c  = xmul | (xop[4] ? (xop[3:0] != 4'hA && xop[3:0] != 4'hC && xop[3:0] != 4'hD)
                                : (xop[3:0] <= 4'h2 || xop[3:0] == 4'h9 || xop[3:0] == 4'hB));
    logic [7:0] cc_x;                                          // flags after x2
    always_comb begin
        cc_x = cc;
        if (xwr && xd == C_CC) cc_x = res[7:0];
        if (xfl) begin
            if (xwr && xd == C_CC) begin                       // xxxR into CC: the result, the new flags on top
                cc_x[3] = res[3] | res[7]; cc_x[2] = res[2] | res_z;
                if (up_v) cc_x[1] = res[1] | fv;
                if (up_c) cc_x[0] = res[0] | fc;
            end else begin
                if (!xnon) cc_x[3] = x16 ? res[15] : res[7];
                cc_x[2] = res_z;
                if (up_v) cc_x[1] = fv;
                if (up_c) cc_x[0] = fc;
                if (xh)   cc_x[5] = oa[4] ^ ob[4] ^ res[4];
            end
        end
        if (xdiv) cc_x[3:0] = dv_nzvc;
    end

    // the write port: x2 / x3 results, or a pulled byte
    function automatic logic [15:0] tfr_fmt(input logic [15:0] v, input logic t, input logic s8, input logic hi);
        tfr_fmt = {(t & s8) ? v[7:0] : v[15:8], (t & hi & ~s8) ? v[15:8] : v[7:0]};      // 8-bit source: in both halves
    endfunction
    logic        we_h, we_l;
    logic  [3:0] wc;
    logic [15:0] wv;
    always_comb begin
        we_h = 1'b0; we_l = 1'b0; wc = xd; wv = res;
        if (x3 && xtwo)      begin wc = xd2; wv = tfr_fmt(oa, xtfr, ca[3], hi_dst(xd2)); we_h = ~xd2[3]; we_l = 1'b1; end
        else if (x2 && xwr)  begin wv = tfr_fmt(res, xtfr, cb[3], hi_dst(xd)); we_h = ~xd[3]; we_l = 1'b1; end
        else if (cyc_run && st == ST_PULL) begin
            wc = pp_code; wv = {din, din}; we_h = ~pp_code[3] & ~phalf; we_l = pp_code[3] | phalf; end
        else if (cyc_run && ((st == ST_TFV && !any_int) || st == ST_TFW)) begin
            wc = (st == ST_TFW) ? pb[3:0] : pb[7:4]; wv = ea; we_h = 1'b1; we_l = 1'b1; end
    end

    wire       f_def = (st == ST_FETCH) ? def0(din) : pg1 ? def1(din) : def2(din);
    wire       f_one = is_one(st == ST_FETCH ? 2'd0 : pg, din);
    wire       f_pre = (st == ST_FETCH) & (din[7:1] == 7'b0001000);
    wire       fetching = (st == ST_FETCH) | (st == ST_PREFIX);
    wire       one_end  = fetching & ~f_pre & f_def & f_one & nat;     // a native one-cycle instruction ends here
    wire       bnd      = c_last | one_end;

    // ------------------------------------------------------------------ datapath / sequencer
    always_ff @(posedge clk) begin
        if (adv) ph <= phc + 2'd1;
        dbg_ifetch <= 1'b0; dbg_int <= 1'b0;
        x0 <= 1'b0; xs <= x0; x1 <= xs; x2 <= x1; x3 <= x2; jmp <= 1'b0;
        if (jmp) pc <= ea;
        if (q_fall) begin
            irq_s1 <= irq_n; firq_s1 <= firq_n; halt_s1 <= halt_n;
            nmi_s0 <= nmi_s1; nmi_s1 <= nmi_n;
        end

        // ---- x1: operands and the operation
        if (x1) begin
            oa <= ra_v; ob <= tmp; xop <= {1'b0, acol}; x16 <= 1'b0; xfl <= 1'b0; xnov <= 1'b0; xh <= 1'b0; xdiv <= 1'b0;
            xsexw <= 1'b0; xmul <= 1'b0; xdaa <= 1'b0; xnon <= 1'b0; xtfr <= 1'b0; xwr <= 1'b0; xea <= 1'b0; xtmp <= 1'b0; xtwo <= 1'b0; xidx <= 1'b0;
            xd <= rcode; xd2 <= C_W;
            case (xk)
                K_RM: begin
                    x16 <= (d_op != O_READ8); xfl <= 1'b1;
                    if (d_op == O_LOAD16) xop <= X_LD;
                    if (d_op == O_READ8) xh <= (acol == 4'h9) | (acol == 4'hB);
                    xwr <= (d_op == O_LOAD16) | (acol != 4'h1 && acol != 4'h5);
                    if (mem1) begin oa <= tmp; ob <= {8'h00, mr}; xop <= X_AND; xwr <= 1'b0; xh <= 1'b0; end   // TIM
                end
                K_INH: begin
                    xop <= {1'b1, col}; x16 <= pg1; xfl <= 1'b1; xwr <= (col != 4'hD); ob <= 16'h0000;
                    if (ir == 8'h12) begin xfl <= 1'b0; xwr <= 1'b0; end
                    if (ir == 8'h19) begin xop <= X_ADD; ob <= {8'h00, daa_c}; xdaa <= 1'b1; xd <= C_A; xwr <= 1'b1; end
                    if (ir == 8'h1D) begin xop <= X_LD; ob <= {{8{eb[7]}}, eb}; x16 <= 1'b1; xnov <= 1'b1; xd <= C_D; xwr <= 1'b1; end
                    if (ir == 8'h3A) begin xop <= X_ADD; ob <= rb_v; x16 <= 1'b1; xfl <= 1'b0; xd <= C_X; xwr <= 1'b1; end
                end
                K_RMW: begin
                    oa <= tmp; ob <= 16'h0000; xop <= {1'b1, col}; xfl <= 1'b1; xtmp <= 1'b1;
                    if (imop) begin ob <= {8'h00, mr}; xop <= (col == 4'h1) ? X_OR : (col == 4'h2) ? X_AND : X_EOR; end
                    if (bitop) begin ob <= {8'h00, st_b}; xop <= X_LD; xnov <= 1'b1; end
                end
                K_IDX: begin
                    xop <= X_ADD; xea <= 1'b1; xidx <= 1'b1; xd <= ca;
                    ob  <= (cb == C_D || cb == C_W) ? rb_v : {{8{eb[7]}}, eb};
                    if (!pb[7]) ob <= {{11{pb[4]}}, pb[4:0]};
                    else if (pw) begin
                        ob <= (pb[6:5] == 2'd2) ? 16'h0002 : (pb[6:5] == 2'd3) ? 16'hFFFE : 16'h0000; xwr <= pb[6] & ~pbad; end
                    else if (pb[3:2] == 2'd0) begin
                        ob <= pb[1] ? (pb[0] ? 16'hFFFE : 16'hFFFF) : (pb[0] ? 16'h0002 : 16'h0001); xwr <= ~pbad; end
                end
                K_OFS, K_BR: begin xop <= X_ADD; xea <= 1'b1; end
                K_RR: begin
                    x16 <= rr16; xfl <= 1'b1; xd <= pb[3:0]; xwr <= (ir[2:0] != 3'd7);
                    ob <= rb_v;
                    if (rr16) begin if (pb[7:4] == C_DP) ob <= {rdp, mr}; end
                    else ob[15:8] <= 8'h00;
                    case (ir[2:0])
                        3'd0: xop <= X_ADD;  3'd1: xop <= X_ADC;  3'd2: xop <= X_SUB;  3'd3: xop <= X_SBC;
                        3'd4: xop <= X_AND;  3'd5: xop <= X_OR;   3'd6: xop <= X_EOR;  default: xop <= X_CMP;
                    endcase
                end
                K_TFR: begin                                   // EXG: the high nibble's register first
                    xop <= X_LD; xwr <= 1'b1; xtfr <= 1'b1; xtwo <= ~ir[0]; ob <= rb_v; xd2 <= pb[3:0]; xd <= ir[0] ? pb[3:0] : pb[7:4];
                end
                K_LEA: begin xop <= X_LD; ob <= ea; x16 <= 1'b1; xfl <= ~ir[1]; xnov <= 1'b1; xnon <= 1'b1; xwr <= 1'b1; end
                K_MUL: begin xop <= X_LD; ob <= mul_r[15:0]; x16 <= 1'b1; xfl <= 1'b1; xnov <= 1'b1; xmul <= 1'b1; xnon <= 1'b1; xd <= C_D; xwr <= 1'b1;
                             mr <= rb; end
                K_MD: begin
                    xop <= X_LD; ob <= md_r[31:16]; oa <= md_r[15:0]; x16 <= 1'b1; xd <= C_D; xwr <= 1'b1; xtwo <= (col != 4'hD);
                    xfl <= muld; xnov <= 1'b1; xdiv <= ~muld; mr <= {8{muld ? (ra[7] ^ tmp[15]) : (dv_nn ^ dv_nd)}};
                end
                K_LDQ: begin xop <= X_LD; x16 <= 1'b1; xfl <= 1'b1; xnov <= 1'b1; xd <= C_D; xwr <= 1'b1; end
                K_LDW: begin xop <= X_LD; xd <= C_W; xwr <= 1'b1; end
                K_ST:  begin xop <= X_TST; x16 <= (d_op != O_STORE8); xfl <= 1'b1; end
                K_STQ: begin xop <= X_TST; x16 <= 1'b1; xfl <= 1'b1; xnov <= 1'b1; end
                K_SEXW: begin xop <= X_LD; ob <= {16{rw16[15]}}; x16 <= 1'b1; xfl <= 1'b1; xnov <= 1'b1; xsexw <= 1'b1; xd <= C_D; xwr <= 1'b1; end
                K_TFS: begin xop <= X_ADD; xea <= 1'b1;
                             ob <= (ir[1:0] == 2'd3) ? 16'h0000 : (ir[1:0] == 2'd1) ? 16'hFFFF : 16'h0001; end
                K_TFD: begin xop <= X_ADD; xea <= 1'b1;
                             ob <= (ir[1:0] == 2'd2) ? 16'h0000 : (ir[1:0] == 2'd1) ? 16'hFFFF : 16'h0001; end
                K_PC3: begin xop <= X_ADD; ob <= 16'hFFFD; x16 <= 1'b1; xd <= C_PC; xwr <= 1'b1; end
                K_BIT: begin xop <= X_LD; ob <= {8'h00, bn ? (ra_v[7:0] | bmask) : (ra_v[7:0] & ~bmask)}; xd <= ca; xwr <= (pb[7:6] != 2'd3); end
                default: ;
            endcase
        end
        // ---- x2: result
        if (x2) begin
            cc <= cc_x;
            if (xea)  ea <= (xidx && pb[7] && ~pw && pb[3:1] == 3'd0) || (xidx && pw && pb[6:5] == 2'd2) ? oa : sum[15:0];
            if (xtmp) begin tmp[7:0] <= res[7:0]; if (mem1 && !imop && col != 4'hD) mr <= res[7:0]; end
            if (xwr && xd == C_S && !xidx) nmi_armed <= 1'b1;
        end
        if (x3 && xtwo && xd2 == C_CC) cc <= wv[7:0];
        if (x3 && xtwo && xd2 == C_S) nmi_armed <= 1'b1;

        if (we_h) case (wc)
            C_D: ra <= wv[15:8];  C_X: rx[15:8] <= wv[15:8];  C_Y: ry[15:8] <= wv[15:8];  C_U: ru[15:8] <= wv[15:8];
            C_S: rs[15:8] <= wv[15:8];  C_PC: pc[15:8] <= wv[15:8];  C_W: rw16[15:8] <= wv[15:8];  C_V: rv[15:8] <= wv[15:8];
            default: ;
        endcase
        if (we_l) case (wc)
            C_D, C_B: rb <= wv[7:0];  C_X: rx[7:0] <= wv[7:0];  C_Y: ry[7:0] <= wv[7:0];  C_U: ru[7:0] <= wv[7:0];
            C_S: rs[7:0] <= wv[7:0];  C_PC: pc[7:0] <= wv[7:0];  C_W, C_F: rw16[7:0] <= wv[7:0];  C_V: rv[7:0] <= wv[7:0];
            C_A: ra <= wv[7:0];  C_DP: rdp <= wv[7:0];  C_E: rw16[15:8] <= wv[7:0];
            default: ;
        endcase

        if (!rstn) begin
            ph <= 2'd0; st <= ST_RST; k <= 4'd0;
            cc <= cc | 8'h50; rdp <= 8'h00; md <= 4'd0;
            nmi_armed <= 1'b0; nmi_lat <= 1'b0; nmi_s0 <= 1'b1; nmi_s1 <= 1'b1;
            irq_s1 <= 1'b1; firq_s1 <= 1'b1; halt_s1 <= 1'b1; irq_s2 <= 1'b1; firq_s2 <= 1'b1; halt_s2 <= 1'b1;
            int_hw <= 1'b0; use_u <= 1'b0; pg <= 2'd0; vec <= 3'd7; x0 <= 1'b0; xs <= 1'b0; x1 <= 1'b0; x2 <= 1'b0; x3 <= 1'b0;
        end else if (cyc_run) begin
            irq_s2 <= irq_s1; firq_s2 <= firq_s1; halt_s2 <= halt_s1;
            if (nmi_armed && nmi_s0 && !nmi_s1) nmi_lat <= 1'b1;
            st <= nst; k <= nk;
            case (st)
                ST_RST: begin if (k == 4'd3) tmp[15:8] <= din; if (k == 4'd4) begin ea <= {tmp[15:8], din}; jmp <= 1'b1; end end
                ST_FETCH, ST_PREFIX: begin
                    pc <= inc; ir <= din; k <= 4'd0; phalf <= 1'b0; trap4 <= 1'b0; mc <= 6'd0;
                    if (st == ST_FETCH) begin pg <= 2'd0; dbg_ifetch <= 1'b1; end
                    use_u <= (st == ST_FETCH) ? (din[7:1] == 7'b0011011) : (pg1 & (din[7:1] == 7'b0011101));
                    if (f_pre) begin pg <= din[0] ? 2'd2 : 2'd1; st <= ST_PREFIX; end
                    else if (!f_def) begin
                        st <= ST_TRAP; md[2] <= 1'b1; end
                    else begin
                        st <= dispatch((st == ST_FETCH) ? 2'd0 : pg, din);
                        if (f_one) begin x0 <= 1'b1; xk <= K_INH; if (nat) st <= bnd_q; end
                        if (st == ST_FETCH && din == 8'h39 && nat) k <= 4'd1;
                    end
                end
                ST_BR8: begin
                    if (k == 4'd0) begin pc <= inc; tmp <= {{8{din[7]}}, din}; x0 <= 1'b1; xk <= K_BR; end
                    if (c_last && bcond) jmp <= 1'b1;
                    if (nst == ST_BSR) begin pmask <= 10'h001; pushing <= 1'b1; pnext <= PN_JMP; end
                end
                ST_BR16: begin
                    if (k == 4'd0) begin pc <= inc; tmp[15:8] <= din; end
                    if (k == 4'd1) begin pc <= inc; tmp[7:0] <= din; x0 <= 1'b1; xk <= K_BR; end
                    if (c_last && taken) jmp <= 1'b1;
                    if (nst == ST_BSR) begin pmask <= 10'h001; pushing <= 1'b1; pnext <= PN_JMP; end
                end
                ST_INH: begin
                    if (c_last && ir == 8'h3D) begin x0 <= 1'b1; xk <= K_MUL; end
                    if (k == 4'd0 && ir == 8'h14) begin x0 <= 1'b1; xk <= K_SEXW; end
                end
                ST_RTS: begin
                    if (k == 4'd1) begin tmp[15:8] <= din; rs <= inc; end
                    if (k == 4'd2) begin ea <= {tmp[15:8], din}; jmp <= 1'b1; rs <= inc; end
                end
                ST_SWI: if (k == 4'd1) begin
                    cc[7] <= 1'b1; pmask <= full; pushing <= 1'b1; pnext <= PN_VEC; int_kind <= 2'd3; vec <= pg0 ? 3'd5 : pg1 ? 3'd2 : 3'd1; end
                ST_RTI: if (k == 4'd1) begin
                    cc <= din; rs <= inc; pushing <= 1'b0; pmask <= din[7] ? {5'b11111, nat, nat, 3'b110} : 10'h200; end
                ST_CWAI: begin
                    if (k == 4'd0) begin pc <= inc; cc <= cc & din; end
                    if (k == 4'd2) begin cc[7] <= 1'b1; pmask <= full; pushing <= 1'b1; pnext <= PN_CWAIW; end
                end
                ST_CWAIW: if (nst == ST_VEC) begin
                    int_kind <= take_nmi ? 2'd0 : take_firq ? 2'd1 : 2'd2; vec <= take_nmi ? 3'd6 : take_firq ? 3'd3 : 3'd4;
                    if (take_nmi) nmi_lat <= 1'b0; end
                ST_REG: if (k == 4'd0) begin pc <= inc; pb <= din; x0 <= 1'b1; xk <= pg0 ? K_TFR : K_RR; end
                ST_PSHPUL: if (k == 4'd0) begin pc <= inc; pushing <= ~ir[0]; pmask <= ir[0] ? pmap(din) : mir(pmap(din)); pnext <= PN_BND; end
                ST_PSW: if (k == 4'd0) begin pushing <= ~ir[0]; pmask <= ir[0] ? 10'h018 : 10'h060; pnext <= PN_BND; end
                ST_PUSH: begin
                    if (use_u) ru <= a; else rs <= a;
                    if (!pp_code[3] && !phalf) phalf <= 1'b1; else begin phalf <= 1'b0; pmask <= pmask & (pmask - 10'd1); end
                    if (pp_last && pnext == PN_JMP) jmp <= 1'b1;
                end
                ST_PULL: begin
                    if (use_u) ru <= inc; else rs <= inc;
                    if (!pp_code[3] && !phalf) phalf <= 1'b1; else begin phalf <= 1'b0; pmask <= pmask & (pmask - 10'd1); end
                    if (pp_code == C_CC) cc <= din;
                    if (use_u && pp_code == C_S) nmi_armed <= 1'b1;
                end
                ST_CCIMM: if (k == 4'd0) begin pc <= inc; cc <= ir[2] ? (cc & din) : (cc | din); end
                ST_IMM: begin pc <= inc; if (bitop) pb <= din; else mr <= din; end
                ST_DIR: begin
                    if (k == 4'd0) begin pc <= inc; ea <= {rdp, din}; end
                    if (c_last) jmp <= 1'b1;
                end
                ST_EXT: begin
                    if (k == 4'd0) begin pc <= inc; tmp[15:8] <= din; end
                    if (k == 4'd1) begin pc <= inc; ea <= {tmp[15:8], din}; end
                    if (c_last) jmp <= 1'b1;
                end
                ST_IDX: begin pc <= inc; pb <= din; x0 <= 1'b1; xk <= K_IDX; end
                ST_IDXF: begin
                    if (k == 4'd0 && p1b) begin pc <= inc; tmp <= {{8{din[7]}}, din}; x0 <= 1'b1; xk <= K_OFS; end
                    if (k == 4'd0 && p2b) begin pc <= inc; tmp[15:8] <= din; end
                    if (k == 4'd1 && p2b) begin
                        pc <= inc; tmp[7:0] <= din; if (pe16) ea <= {tmp[15:8], din}; else begin x0 <= 1'b1; xk <= K_OFS; end end
                    if (c_last) jmp <= 1'b1;
                    if (nst == ST_PUSH) begin md[2] <= 1'b1; end
                end
                ST_IND: begin
                    if (k == 4'd0) begin tmp[15:8] <= din; ea <= inc; end
                    if (k == 4'd1) ea <= {tmp[15:8], din};
                    if (c_last) jmp <= 1'b1;
                end
                ST_OP: begin
                    if (is_imm && !c_dead) pc <= inc;
                    if (!c_dead && !is_imm && (d_op == O_LOAD16 || d_op == O_STORE16 || d_op == O_ARITH16 || d_op == O_MD16 ||
                                               d_op == O_LOAD32 || d_op == O_STORE32)) ea <= inc;
                    case (d_op)
                        O_READ8:  begin tmp <= {8'h00, din}; x0 <= 1'b1; xk <= K_RM; end
                        O_STORE8: begin x0 <= 1'b1; xk <= K_ST; end
                        O_STORE16: if (k == 4'd1) begin x0 <= 1'b1; xk <= K_ST; end
                        O_STORE32: if (k == 4'd3) begin x0 <= 1'b1; xk <= K_STQ; end
                        O_LOAD16, O_ARITH16, O_MD16, O_LOAD32: begin
                            if (!c_dead) begin if (!k[0]) tmp[15:8] <= din; else tmp[7:0] <= din; end
                            if (k == 4'd1) begin x0 <= 1'b1; xk <= (d_op == O_MD16) ? K_DIV : (d_op == O_LOAD32) ? K_LDQ : K_RM; end
                            if (k == 4'd3) begin x0 <= 1'b1; xk <= K_LDW; end
                        end
                        O_MD8:    begin tmp <= {8'h00, din}; x0 <= 1'b1; xk <= K_DIV; end
                        O_RMW, O_TST: if (k == 4'd0) begin tmp <= {8'h00, din}; x0 <= 1'b1; xk <= K_RMW; end
                        O_BIT:    if (k == 4'd0) begin tmp <= {8'h00, din}; x0 <= 1'b1; xk <= K_BIT; end
                        O_JSR:    if (nst == ST_PUSH) begin pmask <= 10'h001; pushing <= 1'b1; pnext <= PN_JMP; end
                        O_LEA:    begin x0 <= 1'b1; xk <= K_LEA; end
                        default: ;
                    endcase
                end
                ST_MDI: if (k == 4'd0) begin
                    pc <= inc;
                    if (ir[0]) md[1:0] <= din[1:0];
                    else begin cc[2] <= ((md[3:2] & din[7:6]) == 2'd0); md[3:2] <= md[3:2] & ~din[7:6]; mr <= din; end
                end
                ST_MD: begin
                    mc <= mc + 6'd1;
                    if (c_last) begin x0 <= 1'b1; xk <= K_MD; end
                    if (nst == ST_PUSH) begin md[3] <= 1'b1; cc[3:1] <= 3'b010; end
                end
                ST_TFP: begin
                    if (k == 4'd0) begin pc <= inc; pb <= din; end
                    if (nst == ST_PUSH) md[2] <= 1'b1;
                    if (nst == ST_PUSH || c_last) cc[2] <= (rw16 == 16'd0);
                end
                ST_TFR: begin tmp[7:0] <= din; x0 <= 1'b1; xk <= K_TFS; end
                ST_TFV: if (nst == ST_TFW) begin rw16 <= w_dec; x0 <= 1'b1; xk <= K_TFD; mr <= tmp[7:0]; end
                        else begin x0 <= 1'b1; xk <= K_PC3; cc[2] <= 1'b0; phalf <= 1'b0; end
                ST_TFW: if (c_last) cc[2] <= 1'b1;
                ST_INT: if (nst == ST_PUSH) begin
                    pnext <= PN_VEC;
                    if (int_kind == 2'd1 && !md[1]) begin cc[7] <= 1'b0; pmask <= 10'h201; pushing <= 1'b1; end
                    else begin cc[7] <= 1'b1; pmask <= full; pushing <= 1'b1; end
                end
                ST_VEC: begin
                    if (k == 4'd1) begin
                        tmp[15:8] <= din;
                        if (int_kind != 2'd3 || vec == 3'd5) begin cc[4] <= 1'b1; if (int_kind != 2'd2) cc[6] <= 1'b1; end
                    end
                    if (k == 4'd2) begin ea <= {tmp[15:8], din}; jmp <= 1'b1; end
                    if (k == 4'd3) int_hw <= 1'b0;
                end
                default: ;
            endcase

            // traps: everything stacked, vector $FFF0
            if (nst == ST_PUSH && (st == ST_TRAP || st == ST_IDXF || st == ST_MD || st == ST_TFP)) begin
                cc[7] <= 1'b1; pmask <= full; pushing <= 1'b1; pnext <= PN_VEC; int_kind <= 2'd3; vec <= 3'd0; use_u <= 1'b0; phalf <= 1'b0;
            end
            // an interrupt entry starts (at a boundary, or inside TFM)
            if ((bnd && bnd_q == ST_INT) || (st == ST_TFV && nst == ST_INT) || (st == ST_HREL && any_int)) begin
                vec <= take_nmi ? 3'd6 : take_firq ? 3'd3 : 3'd4; int_kind <= take_nmi ? 2'd0 : take_firq ? 2'd1 : 2'd2;
                dbg_int <= 1'b1; int_hw <= 1'b1; use_u <= 1'b0; phalf <= 1'b0;
                if (take_nmi) nmi_lat <= 1'b0;
            end
        end
    end

    function automatic logic [5:0] disp1(input logic [3:0] c);
        case (c)
            4'h3: disp1 = ST_SYNC;
            4'h6, 4'h7: disp1 = ST_BR16;
            4'hA, 4'hC: disp1 = ST_CCIMM;
            4'hE, 4'hF: disp1 = ST_REG;
            default: disp1 = ST_INH;
        endcase
    endfunction
    function automatic logic [5:0] disp3(input logic [1:0] p, input logic [3:0] c);
        case ({p, c})
            6'h00, 6'h01, 6'h02, 6'h03: disp3 = ST_IDX;
            6'h04, 6'h05, 6'h06, 6'h07: disp3 = ST_PSHPUL;
            6'h09: disp3 = ST_RTS;
            6'h0B: disp3 = ST_RTI;
            6'h0C: disp3 = ST_CWAI;
            6'h0F, 6'h1F, 6'h2F: disp3 = ST_SWI;
            6'h10, 6'h11, 6'h12, 6'h13, 6'h14, 6'h15, 6'h16, 6'h17: disp3 = ST_REG;
            6'h18, 6'h19, 6'h1A, 6'h1B: disp3 = ST_PSW;
            6'h20, 6'h21, 6'h22, 6'h23, 6'h24, 6'h25, 6'h26, 6'h27: disp3 = ST_IMM;
            6'h28, 6'h29, 6'h2A, 6'h2B: disp3 = ST_TFP;
            6'h2C, 6'h2D: disp3 = ST_MDI;
            default: disp3 = ST_INH;
        endcase
    endfunction
    function automatic logic [5:0] dispatch(input logic [1:0] p, input logic [7:0] o);
        case (o[7:4])
            4'h0: dispatch = is_imop(o) ? ST_IMM : ST_DIR;
            4'h1: dispatch = disp1(o[3:0]);
            4'h2: dispatch = (p == 2'd1) ? ST_BR16 : ST_BR8;
            4'h3: dispatch = disp3(p, o[3:0]);
            4'h6: dispatch = is_imop(o) ? ST_IMM : ST_IDX;
            4'h7: dispatch = is_imop(o) ? ST_IMM : ST_EXT;
            4'h8, 4'hC: dispatch = (p == 2'd0 && o == 8'h8D) ? ST_BR8 : ST_OP;
            4'h9, 4'hD: dispatch = ST_DIR;
            4'hA, 4'hE: dispatch = ST_IDX;
            4'hB, 4'hF: dispatch = ST_EXT;
            default: dispatch = ST_INH;
        endcase
    endfunction

    // ------------------------------------------------------------------ DMA / BREQ (HD6309: no auto-refresh)
    always_ff @(posedge clk) begin
        if (!rstn) dma_ph <= 3'd0;
        else if (cyc_end) case (dma_ph)
            3'd0:    if (!dmabreq_n) dma_ph <= 3'd1;
            3'd1:    dma_ph <= dmabreq_n ? 3'd3 : 3'd2;
            3'd2:    if (dmabreq_n) dma_ph <= 3'd3;
            default: dma_ph <= 3'd0;
        endcase
    end

    // ------------------------------------------------------------------ pins
    logic pins_due, pd0, pd1, pd2, qr0, qr1;
    always_ff @(posedge clk) begin
        pd0 <= ~rstn | cyc_end; pd1 <= pd0; pd2 <= pd1; pins_due <= pd2; qr0 <= q_rise; qr1 <= qr0;
        if (!rstn) begin
            a <= 16'hFFFE; rw <= 1'b1; ba <= 1'b0; bs <= 1'b0; dout <= 8'hFF; drive <= 1'b1;
            dbg_fetchcyc <= 1'b0; dbg_dead <= 1'b0;
        end else if (pins_due && dma_ov) begin
            a <= 16'hFFFF; rw <= 1'b1; drive <= 1'b0; dbg_fetchcyc <= 1'b0; dbg_dead <= 1'b0;
            ba <= (dma_ph != 3'd3); bs <= (dma_ph != 3'd3);
        end else if (pins_due) begin
            a     <= c_tri ? 16'hFFFF : addr_n;
            rw    <= c_rw | c_tri;
            dout  <= wdat_n;
            ba    <= c_halted;
            bs    <= c_bs | (c_halted & (st == ST_HALT || st == ST_CWAIW || (st == ST_SYNCW && !halt_s2)));
            drive <= ~c_tri;
            dbg_fetchcyc <= (st == ST_FETCH);
            dbg_dead <= c_dead;
        end
        if (!rstn) begin
            lic <= 1'b0; avma <= 1'b0; busy <= 1'b0;
        end else if (qr1 && dma_ov) begin
            lic <= 1'b0; avma <= 1'b0; busy <= 1'b0;
        end else if (qr1) begin
            // LIC: emulation = last cycle, native = first cycle (an LDMD switches before its own last cycle)
            lic  <= nat ? (st == ST_FETCH || (c_halted && st != ST_CWAIW)) :
                          (c_last | (st == ST_HREL) | int_hw | (c_halted & (st != ST_CWAIW)) | (st == ST_SYNC));
            avma <= ~(c_halted | nx_dead);
            busy <= c_busy;
        end
    end
    assign e = EXT_EQ ? eq_e_p : ph[1];
    assign q = EXT_EQ ? eq_q_p : (ph[0] ^ ph[1]);

    assign dbg_pc = pc;  assign dbg_x = rx;  assign dbg_y = ry;  assign dbg_u = ru;  assign dbg_s = rs;
    assign dbg_w = rw16; assign dbg_v = rv;  assign dbg_a = ra;  assign dbg_b = rb;  assign dbg_dp = rdp;
    assign dbg_cc = cc;  assign dbg_md = {md[3:2], 4'd0, md[1:0]};
    assign dbg_dma = dma_ov;
endmodule
