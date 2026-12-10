// SPDX-License-Identifier: GPL-3.0-only
// Kaneko CALC3/TOYBOX 64 KiB shared RAM.
`timescale 1ns/1ps
`default_nettype none
module kaneko_mcuram (
    input wire clk,
    input wire cpu_en,input wire cpu_we,input wire [1:0] cpu_be,
    input wire [14:0] cpu_addr,input wire [15:0] cpu_din,output logic [15:0] cpu_dout,
    input wire mcu_en,input wire mcu_we,input wire [15:0] mcu_addr,
    input wire [7:0] mcu_din,output logic [7:0] mcu_dout
);
`ifndef VERILATOR
    wire [7:0] ce,co,me,mo;
    // Quartus 17.0 would not infer the original two-clock-port coding style
    // and expanded 64 KiB into registers. Explicit Cyclone-V dual-port M10Ks
    // keep the exact one-cycle synchronous semantics without that resource cliff.
    altsyncram ram_even (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr),.data_a(cpu_din[15:8]),
      .wren_a(cpu_en & cpu_we & cpu_be[1]),.rden_a(cpu_en),.q_a(ce),
      .address_b(mcu_addr[15:1]),.data_b(mcu_din),
      .wren_b(mcu_en & mcu_we & ~mcu_addr[0]),.rden_b(mcu_en & ~mcu_addr[0]),.q_b(me),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram_even.numwords_a=32768,ram_even.widthad_a=15,ram_even.width_a=8,
      ram_even.numwords_b=32768,ram_even.widthad_b=15,ram_even.width_b=8,
      ram_even.intended_device_family="Cyclone V",ram_even.lpm_type="altsyncram",
      ram_even.operation_mode="BIDIR_DUAL_PORT",ram_even.outdata_reg_a="CLOCK0",
      // Port B already has the mandatory registered address/control stage in
      // BIDIR_DUAL_PORT.  A second registered output made hardware reads two
      // clocks deep while the verified CALC3 model/handshake is one clock.
      ram_even.outdata_reg_b="UNREGISTERED",ram_even.power_up_uninitialized="TRUE",
      ram_even.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram_even.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram_even.width_byteena_a=1,ram_even.width_byteena_b=1;

    altsyncram ram_odd (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr),.data_a(cpu_din[7:0]),
      .wren_a(cpu_en & cpu_we & cpu_be[0]),.rden_a(cpu_en),.q_a(co),
      .address_b(mcu_addr[15:1]),.data_b(mcu_din),
      .wren_b(mcu_en & mcu_we & mcu_addr[0]),.rden_b(mcu_en & mcu_addr[0]),.q_b(mo),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram_odd.numwords_a=32768,ram_odd.widthad_a=15,ram_odd.width_a=8,
      ram_odd.numwords_b=32768,ram_odd.widthad_b=15,ram_odd.width_b=8,
      ram_odd.intended_device_family="Cyclone V",ram_odd.lpm_type="altsyncram",
      ram_odd.operation_mode="BIDIR_DUAL_PORT",ram_odd.outdata_reg_a="CLOCK0",
      ram_odd.outdata_reg_b="UNREGISTERED",ram_odd.power_up_uninitialized="TRUE",
      ram_odd.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram_odd.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram_odd.width_byteena_a=1,ram_odd.width_byteena_b=1;

    always_comb begin
      cpu_dout={ce,co};
      mcu_dout=mcu_addr[0] ? mo : me;
    end
`else
    (* ramstyle = "M10K, no_rw_check" *) logic [7:0] ram_even [0:32767];
    (* ramstyle = "M10K, no_rw_check" *) logic [7:0] ram_odd [0:32767];
    always_ff @(posedge clk) if(cpu_en) begin
      cpu_dout<={ram_even[cpu_addr],ram_odd[cpu_addr]};
      if(cpu_we) begin
        if(cpu_be[1]) ram_even[cpu_addr]<=cpu_din[15:8];
        if(cpu_be[0]) ram_odd[cpu_addr]<=cpu_din[7:0];
      end
    end
    always_ff @(posedge clk) if(mcu_en) begin
      if(mcu_addr[0]) begin mcu_dout<=ram_odd[mcu_addr[15:1]]; if(mcu_we) ram_odd[mcu_addr[15:1]]<=mcu_din; end
      else begin mcu_dout<=ram_even[mcu_addr[15:1]]; if(mcu_we) ram_even[mcu_addr[15:1]]<=mcu_din; end
    end
`endif
endmodule
`default_nettype wire
