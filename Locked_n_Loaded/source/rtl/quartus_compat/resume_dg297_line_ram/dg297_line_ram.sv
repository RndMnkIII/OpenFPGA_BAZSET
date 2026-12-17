// Single write address and synchronous read, same-clock old-data contract.
module dg297_line_ram #(parameter AW=11,DW=10,DEPTH=(1<<AW))(
 input wire clk,we,input wire [AW-1:0] wa,ra,input wire [DW-1:0] wd,output wire [DW-1:0] q
);
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(DW),.widthad_a(AW),.numwords_a(DEPTH),
 .width_b(DW),.widthad_b(AW),.numwords_b(DEPTH),.width_byteena_a(1),.width_byteena_b(1),
 .address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),.read_during_write_mode_mixed_ports("OLD_DATA"),
 .ram_block_type("M10K"),.intended_device_family("Cyclone V"),.power_up_uninitialized("FALSE")
 ) ram(.clock0(clk),.clocken0(1'b1),
 .address_a(wa),.data_a(wd),.wren_a(we),.rden_a(1'b0),.q_a(),
 .address_b(ra),.data_b({DW{1'b0}}),.wren_b(1'b0),.rden_b(1'b1),.q_b(q),
 .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
endmodule

