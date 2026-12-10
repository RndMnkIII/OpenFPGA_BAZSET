// Explicit Cyclone-V true dual-port byte RAM for Quartus 17 inference stability.
`timescale 1ns/1ps
`default_nettype none
module kaneko_dp8 #(parameter integer AW=12, parameter integer N=4096, parameter MIXED_RDW="DONT_CARE")(
 input wire clk,
 input wire [AW-1:0] a_addr,input wire [7:0] a_din,input wire a_we,output wire [7:0] a_q,
 input wire [AW-1:0] b_addr,output wire [7:0] b_q
);
`ifndef VERILATOR
 altsyncram ram(
  .clock0(clk),.clock1(clk),
  .address_a(a_addr),.data_a(a_din),.wren_a(a_we),.rden_a(1'b1),.q_a(a_q),
  .address_b(b_addr),.data_b(8'd0),.wren_b(1'b0),.rden_b(1'b1),.q_b(b_q),
  .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
  .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
  .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
 );
 defparam ram.numwords_a=N,ram.widthad_a=AW,ram.width_a=8,
  ram.numwords_b=N,ram.widthad_b=AW,ram.width_b=8,
  ram.intended_device_family="Cyclone V",ram.lpm_type="altsyncram",
  ram.operation_mode="BIDIR_DUAL_PORT",ram.outdata_reg_a="CLOCK0",
  ram.outdata_reg_b="UNREGISTERED",ram.power_up_uninitialized="TRUE",
  ram.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
  ram.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
  ram.read_during_write_mode_mixed_ports=MIXED_RDW,
  ram.width_byteena_a=1,ram.width_byteena_b=1;
`else
 logic [7:0] mem[0:N-1];logic [7:0] aq,bq;
 always_ff @(posedge clk) begin aq<=mem[a_addr];if(a_we)mem[a_addr]<=a_din;end
 always_ff @(posedge clk) bq<=mem[b_addr];
 assign a_q=aq;assign b_q=bq;
`endif
endmodule
`default_nettype wire
