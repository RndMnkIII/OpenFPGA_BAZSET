// SPDX-License-Identifier: GPL-3.0-only
// BW-002 standalone 68000 CPU socket (bring-up only).
// Reuses unmodified Jorge Cwik fx68k from owner's isolated Kaneko donor.
// The external bus request/ack/data path is REAL, but no full BW-002
// peripherals/video/sound or physical SDRAM are attached yet.
// A fractional NCO produces authentic 12MHz CPU phase enables at the
// declared 47.18592MHz system clock. Only the CPU clocks are fractional;
// no pixel/DV clock depends on the NCO. No physical PCB clock proof yet.
module berlinwall_m68k_socket #(
    parameter integer CLK_SYS_HZ = 47185920
)(
    input  wire        clk_sys,
    input  wire        reset,
    input  wire        pause,
    input  wire [15:0] read_data,
    input  wire        dtack_n,
    input  wire [2:0]  ipl_n,
    input  wire        vpa_n,
    output wire [23:1] word_address,
    output wire [15:0] write_data,
    output wire        as_n,
    output wire        uds_n,
    output wire        lds_n,
    output wire        read_n,
    output wire [2:0]  function_code,
    output wire        cpu_phi1,
    output wire        cpu_phi2,
    output wire        address_error, address_bit0
);
    berlinwall_cpu_phase_nco #(.CLK_SYS_HZ(CLK_SYS_HZ),.M68K_HZ(12000000)) u_native_12mhz(
      .clk_sys(clk_sys),.reset(reset),.step_enable(!pause || !as_n),
      .cpu_phi1(cpu_phi1),.cpu_phi2(cpu_phi2));
    fx68k u_cpu(
      .clk(clk_sys), .HALTn(1'b1), .extReset(reset), .pwrUp(reset),
      .enPhi1(cpu_phi1), .enPhi2(cpu_phi2),
      .eRWn(read_n), .ASn(as_n), .LDSn(lds_n), .UDSn(uds_n),
      .E(), .VMAn(), .FC0(function_code[0]), .FC1(function_code[1]),
      .FC2(function_code[2]), .BGn(), .oRESETn(), .oHALTEDn(),
      .DTACKn(dtack_n), .VPAn(vpa_n), .BERRn(1'b1), .BRn(1'b1),
      .BGACKn(1'b1), .IPL0n(ipl_n[0]), .IPL1n(ipl_n[1]),
      .IPL2n(ipl_n[2]), .iEdb(read_data), .oEdb(write_data), .eab(word_address), .bazset_address_error(address_error), .bazset_address_bit0(address_bit0)
    );
endmodule
