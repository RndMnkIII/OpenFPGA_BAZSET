// Same-clock, synchronous read-first memory, one independent write and read port.
module bazset_m10k_sdp8 #(parameter AW=10)(
 input wire clk, we, re, input wire [AW-1:0] wa,ra,
 input wire [7:0] wd, output wire [7:0] q
);
`ifdef GALAXIAN_EXPLICIT_M10K
 altsyncram #(
  .operation_mode("DUAL_PORT"), .width_a(8), .widthad_a(AW),
  .numwords_a(1<<AW), .width_b(8), .widthad_b(AW), .numwords_b(1<<AW),
  .address_reg_b("CLOCK0"), .outdata_reg_b("UNREGISTERED"),
  .read_during_write_mode_mixed_ports("OLD_DATA"),
  .ram_block_type("M10K"), .intended_device_family("Cyclone V"),
  .power_up_uninitialized("TRUE"), .clock_enable_input_a("BYPASS"),
  .clock_enable_input_b("BYPASS"), .clock_enable_output_b("BYPASS"),
  .width_byteena_a(1)
 ) bank(.clock0(clk),.clock1(1'b0),.clocken0(1'b1),.clocken1(1'b1),
 .clocken2(1'b1),.clocken3(1'b1),.aclr0(1'b0),.aclr1(1'b0),
 .address_a(wa),.address_b(ra),.addressstall_a(1'b0),.addressstall_b(1'b0),
 .data_a(wd),.data_b(8'd0),.byteena_a(1'b1),.byteena_b(1'b1),
 .wren_a(we),.wren_b(1'b0),.rden_a(1'b0),.rden_b(re),.q_a(),.q_b(q),.eccstatus());
`else
 (* ramstyle="M10K" *) reg [7:0] contents[0:(1<<AW)-1];
 reg [7:0] read_q;
 always @(posedge clk) begin
  if(we) contents[wa]<=wd;
  if(re) read_q<=contents[ra];
 end
 assign q=read_q;
`endif
endmodule
