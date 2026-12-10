// SPDX-License-Identifier: GPL-3.0-only
// Kaneko CALC3/TOYBOX 64 KiB shared RAM.
`timescale 1ns/1ps
`default_nettype none
module brap_pocket_mcuram_striped_candidate (
    input wire clk,
    input wire cpu_en,input wire cpu_we,input wire [1:0] cpu_be,
    input wire [14:0] cpu_addr,input wire [15:0] cpu_din,output logic [15:0] cpu_dout,
    input wire mcu_en,input wire mcu_we,input wire [15:0] mcu_addr,
    input wire [7:0] mcu_din,output logic [7:0] mcu_dout
);
`ifndef VERILATOR
    wire [7:0] ce,co,me,mo;
    // Partition each independent byte into 5+2+1 bits. Each 32768-word
    // memory uses legal Cyclone V M10K TDP depths 2K, 4K, and 8K:
    // 16+8+4=28 blocks per byte; 56 total instead of 64. CPU output
    // register, B address register, enables and same-port collision mode
    // are preserved. No address aliasing or changes to protocol.
    wire [4:0] qa_even [0:15], qb_even [0:15];
    logic [3:0] sa_even, sa_d_even, sb_even;
    always_ff @(posedge clk) begin
        if(cpu_en) sa_even<=cpu_addr[14:11];
        sa_d_even<=sa_even;
        if(mcu_en && ~mcu_addr[0]) sb_even<=mcu_addr[15:12];
    end
    assign ce[7:3]=qa_even[sa_d_even];
    assign me[7:3]=qb_even[sb_even];
    genvar g_even;
    generate for(g_even=0;g_even<16;g_even=g_even+1) begin : even_high_banks
    altsyncram ram (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr[10:0]),.data_a(cpu_din[15:11]),
      .wren_a(cpu_en & cpu_we & cpu_be[1] & (cpu_addr[14:11]==g_even)),.rden_a(cpu_en),.q_a(qa_even[g_even]),
      .address_b(mcu_addr[11:1]),.data_b(mcu_din[7:3]),
      .wren_b(mcu_en & mcu_we & ~mcu_addr[0] & (mcu_addr[15:12]==g_even)),.rden_b(mcu_en & ~mcu_addr[0]),.q_b(qb_even[g_even]),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram.numwords_a=2048,ram.widthad_a=11,ram.width_a=5,
      ram.numwords_b=2048,ram.widthad_b=11,ram.width_b=5,
      ram.intended_device_family="Cyclone V",ram.lpm_type="altsyncram",
      ram.ram_block_type="M10K",
      ram.operation_mode="BIDIR_DUAL_PORT",ram.outdata_reg_a="CLOCK0",
      // Port B already has the mandatory registered address/control stage in
      // BIDIR_DUAL_PORT.  A second registered output made hardware reads two
      // clocks deep while the verified CALC3 model/handshake is one clock.
      ram.outdata_reg_b="UNREGISTERED",ram.power_up_uninitialized="TRUE",
      ram.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram.width_byteena_a=1,ram.width_byteena_b=1;

    end endgenerate

    altsyncram ram_even_mid (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr),.data_a(cpu_din[10:9]),
      .wren_a(cpu_en & cpu_we & cpu_be[1]),.rden_a(cpu_en),.q_a(ce[2:1]),
      .address_b(mcu_addr[15:1]),.data_b(mcu_din[2:1]),
      .wren_b(mcu_en & mcu_we & ~mcu_addr[0]),.rden_b(mcu_en & ~mcu_addr[0]),.q_b(me[2:1]),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram_even_mid.numwords_a=32768,ram_even_mid.widthad_a=15,ram_even_mid.width_a=2,
      ram_even_mid.numwords_b=32768,ram_even_mid.widthad_b=15,ram_even_mid.width_b=2,
      ram_even_mid.intended_device_family="Cyclone V",ram_even_mid.lpm_type="altsyncram",
      ram_even_mid.ram_block_type="M10K",
      ram_even_mid.operation_mode="BIDIR_DUAL_PORT",ram_even_mid.outdata_reg_a="CLOCK0",
      // Port B already has the mandatory registered address/control stage in
      // BIDIR_DUAL_PORT.  A second registered output made hardware reads two
      // clocks deep while the verified CALC3 model/handshake is one clock.
      ram_even_mid.outdata_reg_b="UNREGISTERED",ram_even_mid.power_up_uninitialized="TRUE",
      ram_even_mid.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram_even_mid.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram_even_mid.width_byteena_a=1,ram_even_mid.width_byteena_b=1;

    altsyncram ram_even_lo (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr),.data_a(cpu_din[8]),
      .wren_a(cpu_en & cpu_we & cpu_be[1]),.rden_a(cpu_en),.q_a(ce[0]),
      .address_b(mcu_addr[15:1]),.data_b(mcu_din[0]),
      .wren_b(mcu_en & mcu_we & ~mcu_addr[0]),.rden_b(mcu_en & ~mcu_addr[0]),.q_b(me[0]),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram_even_lo.numwords_a=32768,ram_even_lo.widthad_a=15,ram_even_lo.width_a=1,
      ram_even_lo.numwords_b=32768,ram_even_lo.widthad_b=15,ram_even_lo.width_b=1,
      ram_even_lo.intended_device_family="Cyclone V",ram_even_lo.lpm_type="altsyncram",
      ram_even_lo.ram_block_type="M10K",
      ram_even_lo.operation_mode="BIDIR_DUAL_PORT",ram_even_lo.outdata_reg_a="CLOCK0",
      // Port B already has the mandatory registered address/control stage in
      // BIDIR_DUAL_PORT.  A second registered output made hardware reads two
      // clocks deep while the verified CALC3 model/handshake is one clock.
      ram_even_lo.outdata_reg_b="UNREGISTERED",ram_even_lo.power_up_uninitialized="TRUE",
      ram_even_lo.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram_even_lo.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram_even_lo.width_byteena_a=1,ram_even_lo.width_byteena_b=1;

    wire [4:0] qa_odd [0:15], qb_odd [0:15];
    logic [3:0] sa_odd, sa_d_odd, sb_odd;
    always_ff @(posedge clk) begin
        if(cpu_en) sa_odd<=cpu_addr[14:11];
        sa_d_odd<=sa_odd;
        if(mcu_en && mcu_addr[0]) sb_odd<=mcu_addr[15:12];
    end
    assign co[7:3]=qa_odd[sa_d_odd];
    assign mo[7:3]=qb_odd[sb_odd];
    genvar g_odd;
    generate for(g_odd=0;g_odd<16;g_odd=g_odd+1) begin : odd_high_banks
    altsyncram ram (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr[10:0]),.data_a(cpu_din[7:3]),
      .wren_a(cpu_en & cpu_we & cpu_be[0] & (cpu_addr[14:11]==g_odd)),.rden_a(cpu_en),.q_a(qa_odd[g_odd]),
      .address_b(mcu_addr[11:1]),.data_b(mcu_din[7:3]),
      .wren_b(mcu_en & mcu_we & mcu_addr[0] & (mcu_addr[15:12]==g_odd)),.rden_b(mcu_en & mcu_addr[0]),.q_b(qb_odd[g_odd]),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram.numwords_a=2048,ram.widthad_a=11,ram.width_a=5,
      ram.numwords_b=2048,ram.widthad_b=11,ram.width_b=5,
      ram.intended_device_family="Cyclone V",ram.lpm_type="altsyncram",
      ram.ram_block_type="M10K",
      ram.operation_mode="BIDIR_DUAL_PORT",ram.outdata_reg_a="CLOCK0",
      ram.outdata_reg_b="UNREGISTERED",ram.power_up_uninitialized="TRUE",
      ram.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram.width_byteena_a=1,ram.width_byteena_b=1;

    end endgenerate

    altsyncram ram_odd_mid (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr),.data_a(cpu_din[2:1]),
      .wren_a(cpu_en & cpu_we & cpu_be[0]),.rden_a(cpu_en),.q_a(co[2:1]),
      .address_b(mcu_addr[15:1]),.data_b(mcu_din[2:1]),
      .wren_b(mcu_en & mcu_we & mcu_addr[0]),.rden_b(mcu_en & mcu_addr[0]),.q_b(mo[2:1]),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram_odd_mid.numwords_a=32768,ram_odd_mid.widthad_a=15,ram_odd_mid.width_a=2,
      ram_odd_mid.numwords_b=32768,ram_odd_mid.widthad_b=15,ram_odd_mid.width_b=2,
      ram_odd_mid.intended_device_family="Cyclone V",ram_odd_mid.lpm_type="altsyncram",
      ram_odd_mid.ram_block_type="M10K",
      ram_odd_mid.operation_mode="BIDIR_DUAL_PORT",ram_odd_mid.outdata_reg_a="CLOCK0",
      ram_odd_mid.outdata_reg_b="UNREGISTERED",ram_odd_mid.power_up_uninitialized="TRUE",
      ram_odd_mid.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram_odd_mid.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram_odd_mid.width_byteena_a=1,ram_odd_mid.width_byteena_b=1;

    altsyncram ram_odd_lo (
      .clock0(clk),.clock1(clk),
      .address_a(cpu_addr),.data_a(cpu_din[0]),
      .wren_a(cpu_en & cpu_we & cpu_be[0]),.rden_a(cpu_en),.q_a(co[0]),
      .address_b(mcu_addr[15:1]),.data_b(mcu_din[0]),
      .wren_b(mcu_en & mcu_we & mcu_addr[0]),.rden_b(mcu_en & mcu_addr[0]),.q_b(mo[0]),
      .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
      .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
      .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
    );
    defparam ram_odd_lo.numwords_a=32768,ram_odd_lo.widthad_a=15,ram_odd_lo.width_a=1,
      ram_odd_lo.numwords_b=32768,ram_odd_lo.widthad_b=15,ram_odd_lo.width_b=1,
      ram_odd_lo.intended_device_family="Cyclone V",ram_odd_lo.lpm_type="altsyncram",
      ram_odd_lo.ram_block_type="M10K",
      ram_odd_lo.operation_mode="BIDIR_DUAL_PORT",ram_odd_lo.outdata_reg_a="CLOCK0",
      ram_odd_lo.outdata_reg_b="UNREGISTERED",ram_odd_lo.power_up_uninitialized="TRUE",
      ram_odd_lo.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
      ram_odd_lo.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
      ram_odd_lo.width_byteena_a=1,ram_odd_lo.width_byteena_b=1;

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
