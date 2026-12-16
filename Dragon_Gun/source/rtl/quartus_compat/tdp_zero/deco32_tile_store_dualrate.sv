// Explicit true dual port for renderer-visible bytes. CPU read/write are
// mutually exclusive in board decoder; related-clock qualification required.
module deco32_tile_store_dualrate(
 input wire clk,render_clk,cpu_rd,cpu_wr,
 input wire [10:0] cpu_addr,render_addr,
 input wire [31:0] cpu_wdata,input wire [3:0] cpu_mask,
 output wire [31:0] cpu_rdata,output wire [15:0] render_data
);
 localparam AW=11;
 reg [15:0] cpu_hi;
 always @(posedge clk)if(cpu_rd)cpu_hi<=16'hffff;
 assign cpu_rdata[31:16]=cpu_hi;
 genvar j;generate for(j=0;j<2;j=j+1)begin:lane
 if(j<2)begin:shared_ram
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
 end else begin:cpu_only
  (* ramstyle="M10K" *) reg [7:0] mem[0:(1<<AW)-1],q;
  initial for(integer i=0;i<(1<<AW);i=i+1)mem[i]=0;
  always @(posedge clk)begin
   if(cpu_wr&&cpu_mask[j])mem[cpu_addr]<=cpu_wdata[j*8+:8];
   if(cpu_rd)q<=mem[cpu_addr];
  end
  assign cpu_rdata[j*8+:8]=q;
 end
 end endgenerate
endmodule
