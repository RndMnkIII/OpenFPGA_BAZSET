// m6301ysv.sv -- HD6301Y0 / HD63701Y0 / HD6303Y top: the m6800sv 6301 core + the Y family on-chip blocks.
// Copyright (C) 2026 Rodimus.  Clean-room design from the Hitachi HD6301 / HD6303 Series Handbook (1989), HD6301Y0 part
// (Claude/m6800sv/docs).  The CPU core (m6800sv_core.sv, m6800sv_seq_*.sv) is used unchanged.
//
// cen4 = four enables per E cycle (the crystal rate).  mode = {MP1, MP0}: 1 expanded without ROM, 2 expanded with ROM,
// 3 single chip; latched while reset_n is low.  A bus cycle ends on cyc_end.  x_cs = an external access.  The ROM is outside:
// rom_a -> rom_d, read in the same cycle.
// HALT (P53, when RP5CR.HLTE): the CPU stops at an instruction boundary, ba = 1 and the bus is free; the timers keep running.
// An enabled interrupt or NMI cancels it (Handbook 2.3.13): the instruction already prefetched runs first, then the
// interrupt entry, and a HALT that is still low stops the CPU again at the next boundary #unverified.
// MR / AMRE (Table 2-8): external accesses are stretched by whole E cycles, E high; AMRE is set by reset.
// Not modelled: the SCI (its registers read as idle), standby, high impedance pins.

module m6301ysv #(
    parameter string MODEL = "HD63701Y0"    // HD63701Y0 | HD6301Y0 | HD6303Y (no ROM: tie mode = 1)
) (
    input  logic        clk,
    input  logic        cen4,
    input  logic        reset_n,
    input  logic  [1:0] mode,
    input  logic        nmi_n,
    input  logic  [7:0] d,
    output logic [15:0] a,
    output logic  [7:0] dout,
    output logic        rw,
    output logic        x_cs,
    output logic        ba,
    output logic        e,
    output logic        q,
    output logic        cyc_end,
    output logic [13:0] rom_a,
    input  logic  [7:0] rom_d,
    input  logic  [7:0] p1_in, p2_in, p3_in, p4_in, p5_in, p6_in,   // P5: IRQ1 IRQ2 MR HALT IS on bits 0-4, active low
    output logic  [7:0] p1_out, p2_out, p3_out, p4_out, p5_out, p6_out, p7_out,
    output logic  [7:0] p1_ddr, p2_ddr, p3_ddr, p4_ddr, p5_ddr, p6_ddr
);
    generate
        if (!(MODEL == "HD63701Y0" || MODEL == "HD6301Y0" || MODEL == "HD6303Y")) begin : g_bad_model
            m6301ysv_unknown_MODEL u_stop ();
        end
    endgenerate

    logic [1:0] rst_s, mode_q;
    always_ff @(posedge clk) begin
        rst_s <= {rst_s[0], reset_n};
        if (!rst_s[1]) mode_q <= mode;
    end
    wire rst_ok   = rst_s[1];
    wire expanded = (mode_q != 2'd3);

    // ------------------------------------------------------------------ phases, wait states, HALT
    logic        core_vma, core_rw, core_ba, core_e, core_q, core_end, core_ifetch, core_sleep;
    logic        core_dint, core_dfc;
    logic [15:0] core_a, core_pc, core_x, core_sp, irq2_vec;
    logic  [7:0] core_ra, core_rb, core_cc, core_din;
    logic        irq1_n, irq2, int_sel, rom_sel, addr_err, halt_en, mr_en, amr_en;
    logic  [7:0] rd_q;
    logic  [1:0] ph;
    logic  [1:0] sub;
    logic        frozen, stretched, nmi_pin_q, nmi_hold;

    wire halt_req = expanded & halt_en & ~p5_in[3];
    wire hold     = frozen | (core_ifetch & halt_req);
    wire ext_acc  = core_vma & ~int_sel & ~hold;
    // one extra E cycle (AMRE), or as many as MR is low (MRE alone)
    wire want_wait = expanded & ext_acc &
                     ((amr_en & (~mr_en | ~p5_in[2]) & ~stretched) | (mr_en & ~amr_en & ~p5_in[2]));
    logic waiting;
    wire  stall   = (ph == 2'd2) & (waiting | want_wait);
    wire  adv     = cen4 & ~stall;
    assign cyc_end = adv & (ph == 2'd3);

    wire nmi_fall = nmi_pin_q & ~nmi_n;
    wire wake     = nmi_hold | nmi_fall | ((~irq1_n | irq2) & ~core_cc[4]);

    always_ff @(posedge clk) begin
        if (!rst_ok) begin
            ph <= 2'd0; sub <= 2'd0; frozen <= 1'b0; stretched <= 1'b0; waiting <= 1'b0;
            nmi_pin_q <= 1'b1; nmi_hold <= 1'b0;
        end else begin
            nmi_pin_q <= nmi_n;
            if (adv) ph <= ph + 2'd1;
            if (cen4 && ph == 2'd2) begin
                if (!waiting) begin
                    if (want_wait) begin waiting <= 1'b1; sub <= 2'd1; end
                end else begin
                    sub <= sub + 2'd1;
                    if (sub == 2'd3) begin waiting <= 1'b0; stretched <= 1'b1; end
                end
            end
            if (cyc_end) stretched <= 1'b0;
            if (core_ifetch && halt_req) frozen <= 1'b1;
            if (frozen && cyc_end && (!halt_req || wake)) frozen <= 1'b0;
            if (hold && nmi_fall) nmi_hold <= 1'b1;
            else if (core_end) nmi_hold <= 1'b0;
        end
    end

    m6800sv_core #(.ISA(6301)) u_core (
        .clk(clk), .cen4(cen4 & ~hold), .reset_n(rst_ok), .halt_n(1'b1), .mr(~stall), .irq_n(irq1_n),
        .nmi_n(nmi_n & ~nmi_hold), .irq2(irq2), .irq2_vec(irq2_vec), .addr_err(addr_err), .din(core_din),
        .a(core_a), .dout(dout), .rw(core_rw), .vma(core_vma), .ba(core_ba), .e(core_e), .q(core_q), .cyc_end(core_end),
        .dbg_pc(core_pc), .dbg_x(core_x), .dbg_sp(core_sp), .dbg_a(core_ra), .dbg_b(core_rb), .dbg_cc(core_cc),
        .dbg_ifetch(core_ifetch), .dbg_int(core_dint), .dbg_fetchcyc(core_dfc), .dbg_sleep(core_sleep)
    );

    assign a     = core_a;
    assign rw    = core_rw | hold;
    assign ba    = hold | (core_sleep & halt_req);
    assign e     = ph[1];
    assign q     = ph[0] ^ ph[1];
    assign x_cs  = expanded & ext_acc & ~ba;
    assign rom_a = core_a[13:0];

    // ------------------------------------------------------------------ on-chip blocks
    m6301ysv_mcu #(.HAS_ROM(MODEL != "HD6303Y")) u_mcu (
        .clk(clk), .reset_n(rst_ok), .mode(mode_q), .cyc_end(cyc_end), .acc(core_vma & ~hold), .a(core_a), .rw(core_rw),
        .wd(dout), .int_sel(int_sel), .rom_sel(rom_sel), .rd_q(rd_q), .addr_err(addr_err),
        .irq1_n(irq1_n), .irq2(irq2), .irq2_vec(irq2_vec), .halt_en(halt_en), .mr_en(mr_en), .amr_en(amr_en),
        .p1_in(p1_in), .p2_in(p2_in), .p3_in(p3_in), .p4_in(p4_in), .p5_in(p5_in), .p6_in(p6_in),
        .p1_out(p1_out), .p2_out(p2_out), .p3_out(p3_out), .p4_out(p4_out), .p5_out(p5_out), .p6_out(p6_out),
        .p7_out(p7_out), .p1_ddr(p1_ddr), .p2_ddr(p2_ddr), .p3_ddr(p3_ddr), .p4_ddr(p4_ddr), .p5_ddr(p5_ddr),
        .p6_ddr(p6_ddr)
    );

    logic sel_rom_q, sel_int_q;
    always_ff @(posedge clk) begin sel_rom_q <= rom_sel; sel_int_q <= int_sel; end
    assign core_din = sel_rom_q ? rom_d : sel_int_q ? rd_q : expanded ? d : 8'hFF;
endmodule
