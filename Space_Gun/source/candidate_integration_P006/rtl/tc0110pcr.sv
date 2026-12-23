// =============================================================================
// tc0110pcr.sv
// Taito TC0110PCR — palette RAM + xRGB555 color lookup (Space Gun)
// =============================================================================
// Port of MAME src/mame/taito/tc0110pcr.cpp (Nicola Salmoria). The real
// chip is deliberately simple: an address-select register, one R/W data
// port that auto-uses the selected address, and a per-entry 16-bit RAM
// word decoded as xRGB555 (5 bits each of R/G/B, MSB unused), matching
// Space Gun's MAME color_xrgb555 callback. 4096 entries (12-bit address,
// matching MAME's `(data >> shift) & 0xfff` masking and this family's
// standard palette size -- large enough for TC0100SCN's 8-bit color index
// x 16 sub-colors convention).
//
// CPU register map ($B00000-$B00007 in Space Gun, word-spaced):
//   offset 0  W   address select: addr <= data & 0xFFF
//   offset 1  RW  palette data at the selected address; write also
//                 auto-increments nothing (matches MAME -- no autoincrement)
//   other offsets: writes ignored; reads return 0x00ff, matching MAME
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
    // MAME initializes m_addr to 0 at device creation, but device_reset() is
    // empty: the address latch persists across subsequent machine resets.
    logic [11:0] cpu_addr = 12'h000;
    logic [15:0] ram_qa, ram_qb;

    // Real palette SRAM powers up undefined; the clear is only needed to keep
    // simulation determinate, so it is opt-in and never reaches synthesis.
    // Exact synchronous read ports, complete 16-bit CPU readback. Bit15
    // is a separate plane but never discarded.
    spacegun_palette_banked_storage storage(
        .clk(clk),.we(cs&&we&&addr_sel==2'd1),.cpu_addr(cpu_addr),
        .pen_addr(pen_addr),.din(din),.cpu_q(ram_qa),.pen_q(ram_qb)
    );

    always_ff @(posedge clk) begin
        // Intentionally no reset assignment: tc0110pcr_device::device_reset()
        // does not reset m_addr or palette RAM.
        if (cs && we) begin
            case (addr_sel)
                2'd0: cpu_addr <= din[11:0];
                2'd1: ; // storage commits this same edge
                default: ; // unknown TC0110PCR offsets have no write effect
            endcase
        end
    end

    always_comb begin
        dout = 16'h0000;
        if (cs && !we) begin
            case (addr_sel)
                2'd1: dout = ram_qa;
                default: dout = 16'h00FF; // MAME word_r() unknown-offset value
            endcase
        end
    end

    // xRGB555: bit15 unused, [14:10]=R, [9:5]=G, [4:0]=B
    wire [15:0] pen_word = ram_qb;
    assign pen_r = pen_word[14:10];
    assign pen_g = pen_word[9:5];
    assign pen_b = pen_word[4:0];

endmodule

// 4096x16 full-word palette, exact two read ports and one concurrent CPU
// write. 7-M10K structural geometry, no inferred-area/STA claim.
// P076 isolated seven-bank native candidate. Not production or qualified.
// Same-port CPU NEW_DATA; mixed-port pen OLD_DATA; one cycle.
module spacegun_palette_banked_storage(
 input wire clk,we,
 input wire [11:0] cpu_addr,pen_addr,
 input wire [15:0] din,
 output wire [15:0] cpu_q,pen_q
);
 wire hi_a,hi_b;
 reg [1:0] lo_a_bank,lo_b_bank;
 reg mid_a_bank,mid_b_bank;
 wire [9:0] low_a[0:3],low_b[0:3];
 wire [4:0] mid_a[0:1],mid_b[0:1];
 always @(posedge clk) begin
  lo_a_bank<=cpu_addr[11:10]; lo_b_bank<=pen_addr[11:10];
  mid_a_bank<=cpu_addr[11]; mid_b_bank<=pen_addr[11];
 end
 sg_p076_palette_native_bank #(.W(1),.AW(12)) hi(
  .clk(clk),.we(we),.a(cpu_addr),.b(pen_addr),.d(din[15]),.qa(hi_a),.qb(hi_b));
 genvar k;
 generate
  for(k=0;k<4;k=k+1)begin:g_low
   sg_p076_palette_native_bank #(.W(10),.AW(10)) mem(
    .clk(clk),.we(we && cpu_addr[11:10]==2'(k)),.a(cpu_addr[9:0]),.b(pen_addr[9:0]),
    .d(din[9:0]),.qa(low_a[k]),.qb(low_b[k]));
  end
  for(k=0;k<2;k=k+1)begin:g_mid
   sg_p076_palette_native_bank #(.W(5),.AW(11)) mem(
    .clk(clk),.we(we && cpu_addr[11]==1'(k)),.a(cpu_addr[10:0]),.b(pen_addr[10:0]),
    .d(din[14:10]),.qa(mid_a[k]),.qb(mid_b[k]));
  end
 endgenerate
 assign cpu_q={hi_a,mid_a[mid_a_bank],low_a[lo_a_bank]};
 assign pen_q={hi_b,mid_b[mid_b_bank],low_b[lo_b_bank]};
endmodule

module sg_p076_palette_native_bank #(parameter integer W=10,AW=10)(
 input wire clk,we,
 input wire [AW-1:0] a,b,
 input wire [W-1:0] d,
 output wire [W-1:0] qa,qb
);
 // No byte enables, no write on B. CHQ_SIM_MEM_INIT for directed bench only.
 altsyncram #(
  .operation_mode("BIDIR_DUAL_PORT"), .intended_device_family("Cyclone V"),
  .ram_block_type("M10K"), .width_a(W), .width_b(W),
  .widthad_a(AW), .widthad_b(AW), .numwords_a(1<<AW), .numwords_b(1<<AW),
  .width_byteena_a(1), .width_byteena_b(1), .byte_size(8),
  .address_reg_b("CLOCK0"), .indata_reg_b("CLOCK0"),
  .wrcontrol_wraddress_reg_b("CLOCK0"), .byteena_reg_b("CLOCK0"),
  .rdcontrol_reg_b("CLOCK0"), .outdata_reg_a("UNREGISTERED"), .outdata_reg_b("UNREGISTERED"),
  .clock_enable_input_a("BYPASS"), .clock_enable_input_b("BYPASS"),
  .clock_enable_output_a("BYPASS"), .clock_enable_output_b("BYPASS"),
  .read_during_write_mode_port_a("NEW_DATA_NO_NBE_READ"),
  .read_during_write_mode_port_b("NEW_DATA_NO_NBE_READ"),
  .read_during_write_mode_mixed_ports("OLD_DATA"),
  .init_file("UNUSED"),
`ifdef CHQ_SIM_MEM_INIT
  .power_up_uninitialized("FALSE"),
`else
  .power_up_uninitialized("TRUE"),
`endif
  .lpm_type("altsyncram")
 ) ram (
  .clock0(clk), // P077: unused single-clock ports removed; Quartus 17 rejects a connected clock1
  .address_a(a),.address_b(b),.data_a(d),.data_b({W{1'b0}}),
  .wren_a(we),.wren_b(1'b0),
  .rden_a(1'b1),.rden_b(1'b1),.q_a(qa),.q_b(qb)
 );
endmodule
