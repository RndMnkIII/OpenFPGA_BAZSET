// SPDX-License-Identifier: GPL-3.0-or-later
// Original Chack'n Pop 68705P5 instruction/peripheral engine + Taito link.
// Generic CPU/peripherals vendored unchanged (see vendor/PROVENANCE.md).
// Firmware ROM is supplied EXTERNALLY via MRA index0, not embedded in RBF.
// Standalone subsystem: to be instantiated behind production CPU ROM/reset bus.
module chack_p5_subsystem (
  input logic clk_sys,
  input logic reset,
  input logic ce_68705,
  input logic host_write,
  input logic [7:0] host_din,
  input logic host_read,
  output logic [7:0] host_dout,
  output logic [7:0] host_status,
  output logic [10:0] rom_addr,
  input logic [7:0] rom_data,
  output logic [12:0] mcu_addr_debug,
  output logic mcu_wr_debug
);
  logic [7:0] pa_in,pa_out,pb_out,pc_in;
  logic [3:0] pc_out;
  logic irq,rom_cs;
  logic [7:0] mcudout;
  logic [12:0] mcu_addr;
  logic mcu_wr;

  chack_68705_link u_link (
    .clk(clk_sys),.reset(reset),
    .host_write(host_write),.host_din(host_din),
    .host_read(host_read),.host_dout(host_dout),.host_status(host_status),
    .mcu_pa_write(1'b1),.mcu_pa_output(pa_out),
    .mcu_pb_write(1'b1),.mcu_pb_output(pb_out),
    .mcu_pa_input(pa_in),.mcu_pc_input(pc_in),.mcu_irq(irq));

  jtframe_6805mcu #(.ROMW(11)) u_mcu (
    .clk(clk_sys),.rst(reset),.cen(ce_68705),
    .wr(mcu_wr),.addr(mcu_addr),.dout(mcudout),
    .irq(irq),.timer(1'b0),
    .pa_in(pa_in),.pa_out(pa_out),
    .pb_in(8'hff),.pb_out(pb_out),
    .pc_in(pc_in[3:0]),.pc_out(pc_out),
    .rom_addr(rom_addr),.rom_data(rom_data),.rom_cs(rom_cs));
  assign mcu_addr_debug=mcu_addr;
  assign mcu_wr_debug=mcu_wr;
endmodule
