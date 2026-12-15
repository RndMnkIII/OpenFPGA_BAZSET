// P008: explicit Cyclone V true dual-port bit RAM, no inferred multiple writers.
// Caller excludes simultaneous writes to the same address; lookup hazards are masked.
module gp2_validity_plane_p008 #(parameter integer INDEX_BITS=10)(
 input wire clk,write_a,read_a,data_a,
 input wire [INDEX_BITS-1:0] address_a,
 input wire clear_b,
 input wire [INDEX_BITS-1:0] address_b,
 output wire q
);
 altsyncram ram(
 .clock0(clk),.address_a(address_a),.data_a(data_a),.wren_a(write_a),.rden_a(read_a),.q_a(q),
 .address_b(address_b),.data_b(1'b0),.wren_b(clear_b),.rden_b(1'b0),.q_b(),
 .byteena_a(1'b1),.byteena_b(1'b1),.aclr0(1'b0),.aclr1(1'b0),
 .addressstall_a(1'b0),.addressstall_b(1'b0),
 .clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),.eccstatus());
 defparam ram.numwords_a=(1<<INDEX_BITS),ram.widthad_a=INDEX_BITS,ram.width_a=1,
 ram.numwords_b=(1<<INDEX_BITS),ram.widthad_b=INDEX_BITS,ram.width_b=1,
 ram.operation_mode="BIDIR_DUAL_PORT",ram.intended_device_family="Cyclone V",
 ram.lpm_type="altsyncram",ram.ram_block_type="M10K",
 ram.address_reg_b="CLOCK0",ram.indata_reg_b="CLOCK0",ram.wrcontrol_wraddress_reg_b="CLOCK0",
 ram.rdcontrol_reg_b="CLOCK0",ram.outdata_reg_a="UNREGISTERED",ram.outdata_reg_b="UNREGISTERED",
 ram.power_up_uninitialized="FALSE",ram.read_during_write_mode_mixed_ports="OLD_DATA",
 ram.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",ram.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ";
endmodule
