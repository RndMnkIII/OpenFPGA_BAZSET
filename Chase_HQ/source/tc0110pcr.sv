// =============================================================================
// tc0110pcr.sv
// Taito TC0110PCR — palette RAM + xBGR555 color lookup (Chase H.Q.)
// =============================================================================
// Port of MAME src/mame/taito/tc0110pcr.cpp (Nicola Salmoria). The real
// chip is deliberately simple: an address-select register, one R/W data
// port that auto-uses the selected address, and a per-entry 16-bit RAM
// word decoded as xBGR555 (5 bits each of R/G/B, MSB unused) per the
// schematics doc's "color_xbgr555" note. 4096 entries (12-bit address,
// matching MAME's `(data >> shift) & 0xfff` masking and this family's
// standard palette size -- large enough for TC0100SCN's 8-bit color index
// x 16 sub-colors convention).
//
// CPU register map ($A00000-$A00007 per the schematics doc, word-spaced):
//   offset 0  W   address select: addr <= data & 0xFFF
//   offset 1  RW  palette data at the selected address; write also
//                 auto-increments nothing (matches MAME -- no autoincrement)
//   offset 2  W   "unknown, often written to" per MAME's own comment --
//                 modeled as a plain read/write scratch register, no known
//                 hardware effect
// =============================================================================

`timescale 1ns / 1ps

module tc0110pcr (
    input  logic        clk,
    input  logic        reset,

    input  logic        cs,
    input  logic        we,
    input  logic [1:0]  addr_sel,   // word offset 0/1/2 within the $A00000 window
    input  logic [15:0] din,
    output logic [15:0] dout,

    // Video-side readout port: independent from the CPU port so the
    // display pipeline can look up a color every pixel without
    // contending with CPU palette writes.
    input  logic [11:0] pen_addr,
    output logic [4:0]  pen_r,
    output logic [4:0]  pen_g,
    output logic [4:0]  pen_b
);

    // Palette RAM: two registered ports (CPU + pen lookup). Both reads were
    // combinational before, and the reset branch cleared all 4096 entries in
    // a synchronous loop -- either alone blocks BRAM inference, so Quartus
    // built this from logic (9,755 registers / 65,548 LUTs on 2026-08-20).
    (* ramstyle = "no_rw_check" *) logic [15:0] ram [0:4095];
    logic [11:0] cpu_addr;
    logic [15:0] unknown_reg;
    logic [15:0] ram_qa, ram_qb;

    // Real palette SRAM powers up undefined; the clear is only needed to keep
    // simulation determinate, so it is opt-in and never reaches synthesis.
`ifdef CHQ_SIM_MEM_INIT
    initial for (int ii = 0; ii < 4096; ii = ii + 1) ram[ii] = 16'h0000;
`endif

    // Port A read (CPU) and port B read (pen lookup). Kept out of the reset
    // branch so they issue every clock, which is what BRAM inference needs.
    always_ff @(posedge clk) begin
        ram_qa <= ram[cpu_addr];
        ram_qb <= ram[pen_addr];
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            cpu_addr    <= 12'h000;
            unknown_reg <= 16'h0000;
        end else if (cs && we) begin
            case (addr_sel)
                2'd0: cpu_addr <= din[11:0];
                2'd1: ram[cpu_addr] <= din;
                2'd2: unknown_reg <= din;
                default: ;
            endcase
        end
    end

    always_comb begin
        dout = 16'h0000;
        if (cs && !we) begin
            case (addr_sel)
                2'd1: dout = ram_qa;
                default: dout = 16'hFFFF; // matches MAME's unknown-offset read
            endcase
        end
    end

    // xBGR555: bit15 unused, [14:10]=B, [9:5]=G, [4:0]=R
    wire [15:0] pen_word = ram_qb;
    assign pen_b = pen_word[14:10];
    assign pen_g = pen_word[9:5];
    assign pen_r = pen_word[4:0];

endmodule
