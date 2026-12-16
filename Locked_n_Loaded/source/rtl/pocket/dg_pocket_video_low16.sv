// Exactly the donor's renderer-visible low16 storage, without upper16 CPU-only RAM.
// For AW13 reuse donor's packed slice layout; for AW<=12 use the same M10K port shape.
// Clock and undefined simultaneous mixed-port collision semantics are unchanged.
module dg_pocket_video_low16 #(parameter AW=11)(
 input wire clk,render_clk,cpu_rd,cpu_wr,
 input wire [AW-1:0] cpu_addr,render_addr,
 input wire [15:0] cpu_wdata,input wire [1:0] cpu_mask,
 output wire [15:0] cpu_rdata,render_data
);
 genvar j;
 generate for(j=0;j<2;j=j+1)begin:lane
 if(AW==13)begin:packed_lane
  dg531_table_lane #(.SHARED(1)) packed_ram(
   .clk(clk),.render_clk(render_clk),.cpu_rd(cpu_rd),.cpu_wr(cpu_wr&&cpu_mask[j]),
   .cpu_addr(cpu_addr),.render_addr(render_addr),.cpu_wdata(cpu_wdata[j*8+:8]),
   .cpu_rdata(cpu_rdata[j*8+:8]),.render_data(render_data[j*8+:8]));
 end else begin:shared_ram
  altsyncram #(
   .operation_mode("BIDIR_DUAL_PORT"),.width_a(8),.widthad_a(AW),.numwords_a(1<<AW),
   .width_b(8),.widthad_b(AW),.numwords_b(1<<AW),
   .width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),
   .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
   .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),
   .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),
   .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),
   .read_during_write_mode_mixed_ports("DONT_CARE"),
   .intended_device_family("Cyclone V"),.ram_block_type("M10K"),
   .power_up_uninitialized("FALSE")
  ) ram(.clock0(clk),.clock1(render_clk),.clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),
   .address_a(cpu_addr),.data_a(cpu_wdata[j*8+:8]),.wren_a(cpu_wr&&cpu_mask[j]),.rden_a(cpu_rd),.q_a(cpu_rdata[j*8+:8]),
   .address_b(render_addr),.data_b(8'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(render_data[j*8+:8]),
   .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 end
 end endgenerate
endmodule
