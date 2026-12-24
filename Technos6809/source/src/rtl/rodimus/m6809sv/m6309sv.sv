// m6309sv.sv -- m6309sv top: MODEL selection and pins.  Copyright (C) 2026 Rodimus.
// Models: "HD6309" (MRDY, DMA / BREQ; E / Q made here from cen4) and "HD6309E" (LIC, AVMA, BUSY, TSC; E and Q come from the
// board).  Same ports as m6809sv.sv, so a board swaps one for the other; m6809sv itself is untouched.
// The core needs at least 8 clk per E cycle.  drive = 0: the CPU does not drive address / R/W / data.

module m6309sv #(
    parameter string MODEL = "HD6309E"
) (
    input  logic        clk,
    input  logic        cen4,               // HD6309: four enables per E cycle; tie 0 on the HD6309E
    input  logic        e_in,               // HD6309E: the board's E and Q levels; tie 0 on the HD6309
    input  logic        q_in,
    input  logic        reset_n,
    input  logic        halt_n,
    input  logic        nmi_n,
    input  logic        firq_n,
    input  logic        irq_n,
    input  logic        mrdy,               // HD6309; tie 1 when unused
    input  logic        dmabreq_n,          // HD6309; tie 1 when unused
    input  logic        tsc,                // HD6309E; tie 0 when unused
    input  logic  [7:0] d,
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
    output logic        drive
);
    localparam bit IS_E = (MODEL == "HD6309E");
    generate
        if (!(IS_E || MODEL == "HD6309")) begin : g_bad_model
            m6309sv_unknown_MODEL u_stop ();              // unknown MODEL: fail elaboration on purpose
        end
    endgenerate
    logic [1:0] rst_s;
    always_ff @(posedge clk) rst_s <= {rst_s[0], reset_n};
    logic c_lic, c_avma, c_busy, c_drive;
    /* verilator lint_off PINCONNECTEMPTY */
    m6309sv_core #(.EXT_EQ(IS_E)) u_core (
        .clk(clk), .cen4(cen4 & ~IS_E), .e_in(e_in & IS_E), .q_in(q_in & IS_E), .reset_n(rst_s[1]), .halt_n(halt_n), .nmi_n(nmi_n),
        .firq_n(firq_n), .irq_n(irq_n), .mrdy(mrdy | IS_E), .dmabreq_n(dmabreq_n | IS_E), .din(d), .a(a), .dout(dout), .rw(rw),
        .ba(ba), .bs(bs), .e(e), .q(q), .lic(c_lic), .avma(c_avma), .busy(c_busy), .drive(c_drive), .cyc_end(), .dbg_pc(), .dbg_x(),
        .dbg_y(), .dbg_u(), .dbg_s(), .dbg_w(), .dbg_v(), .dbg_a(), .dbg_b(), .dbg_dp(), .dbg_cc(), .dbg_md(), .dbg_ifetch(),
        .dbg_fetchcyc(), .dbg_int(), .dbg_dead(), .dbg_dma());
    /* verilator lint_on PINCONNECTEMPTY */
    assign lic   = c_lic & IS_E;
    assign avma  = c_avma & IS_E;
    assign busy  = c_busy & IS_E;
    assign drive = c_drive & ~(tsc & IS_E);
endmodule
