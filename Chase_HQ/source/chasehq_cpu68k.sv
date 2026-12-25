`timescale 1ns/1ps

// Minimal synchronous FX68K board wrapper for Foundation simulation.
// The real board clock is 12 MHz; clk_sys is the simulation/FPGA clock.
module chasehq_cpu68k #(
    parameter int CEN_DIV = 4,
    parameter int IRQ_LEVEL = 7,
    parameter bit POCKET_SHARED_UCODE = 1'b0
)(
    input  logic        clk_sys,
    input  logic        reset,
    input  logic        pause,
    output logic [23:1] cpu_a,
    input  logic [15:0] cpu_din,
    output logic [15:0] cpu_dout,
    output logic        cpu_as_n,
    output logic        cpu_rw,
    output logic        cpu_uds_n,
    output logic        cpu_lds_n,
    input  logic        cpu_dtack_n
    ,input logic        irq4_pulse
     ,output logic       irq4_pending,
    output wire [9:0] pocket_micro_addr,
    output wire [8:0] pocket_nano_addr,
    input wire [16:0] pocket_micro_data,
    input wire [67:0] pocket_nano_data
);
    localparam int PHI1 = CEN_DIV - 1;
    localparam int PHI2 = (CEN_DIV / 2) - 1;
    logic [$clog2(CEN_DIV)-1:0] phase;
    wire en_phi1 = (phase == PHI1[$clog2(CEN_DIV)-1:0]) & ~pause;
    wire en_phi2 = (phase == PHI2[$clog2(CEN_DIV)-1:0]) & ~pause;

    always_ff @(posedge clk_sys) begin
        if (reset) phase <= '0;
        else if (!pause) phase <= (phase == CEN_DIV-1) ? '0 : phase + 1'b1;
    end

    wire e_rw_n, as_n, lds_n, uds_n, e, vma_n;
    wire fc0, fc1, fc2, bg_n, reset_n, halted_n;
    wire [15:0] e_dout;

    wire int_ack = (fc0 && fc1 && fc2) && !as_n;
    // Main and sub run different ROM images with different real interrupt
    // levels -- verified against maincpu.bin's own exception vector table
    // (autovectors 1-6 all point to a dead bra.s-self loop at $254, only
    // level7/NMI points to real code at $3fa00). Sub's own ROM already ran
    // correctly at level4 before this param existed, so each instance
    // passes its own real level rather than sharing one hardcoded value.
    localparam [2:0] IRQ_LVL = IRQ_LEVEL[2:0];
    wire [2:0] ipl_n = irq4_pending ? ~IRQ_LVL : 3'b111;

    // Consume each bus acknowledge once; an extended IACK must not
    // discard a new interrupt which arrives while that IACK is held.
    logic int_ack_d;
    always_ff @(posedge clk_sys) begin
        if (reset) begin
            int_ack_d <= 1'b0;
            irq4_pending <= 1'b0;
        end else begin
            int_ack_d <= int_ack;
            if (irq4_pulse) irq4_pending <= 1'b1;
            else if (int_ack && !int_ack_d) irq4_pending <= 1'b0;
        end
    end

    fx68k #(.POCKET_SHARED_UCODE(POCKET_SHARED_UCODE)) u_fx68k (
        .clk(clk_sys), .HALTn(1'b1), .extReset(reset), .pwrUp(reset),
        .enPhi1(en_phi1), .enPhi2(en_phi2),
        .eRWn(e_rw_n), .ASn(as_n), .LDSn(lds_n), .UDSn(uds_n),
        .E(e), .VMAn(vma_n), .FC0(fc0), .FC1(fc1), .FC2(fc2),
        .BGn(bg_n), .oRESETn(reset_n), .oHALTEDn(halted_n),
        .DTACKn(int_ack ? 1'b1 : cpu_dtack_n), .VPAn(int_ack ? 1'b0 : 1'b1), .BERRn(1'b1),
        .BRn(1'b1), .BGACKn(1'b1), .IPL0n(ipl_n[0]), .IPL1n(ipl_n[1]), .IPL2n(ipl_n[2]),
        .iEdb(cpu_din), .oEdb(e_dout), .eab(cpu_a),
        .pocket_micro_addr(pocket_micro_addr), .pocket_nano_addr(pocket_nano_addr),
        .pocket_micro_data(pocket_micro_data), .pocket_nano_data(pocket_nano_data)
    );

    assign cpu_dout = e_dout;
    assign cpu_as_n = as_n;
    // FX68K's eRWn is high for reads in this bus interface. Keep the
    // board-facing convention: cpu_rw=1 means read, cpu_rw=0 means write.
    assign cpu_rw   = e_rw_n;
    assign cpu_uds_n = uds_n;
    assign cpu_lds_n = lds_n;
endmodule
