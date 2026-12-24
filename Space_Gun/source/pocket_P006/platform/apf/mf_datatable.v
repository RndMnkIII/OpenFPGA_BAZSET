// Isolated P003-only projection. Port A is bound to constants and q_a unobserved at actual core_top.
// Do not reuse where port A is consumed. Preserve original host B registered output, all words, MIF.
module mf_datatable (
 input [7:0] address_a,address_b,input clock_a,clock_b,
 input [31:0] data_a,data_b,input wren_a,wren_b,output [31:0] q_a,q_b
);
 assign q_a=32'd0;
 // Single-port RAM: connect only used port-A signals. Remaining
 // altsyncram ports retain the megafunction's internal default values.
 altsyncram host_only (
  .address_a(address_b),.clock0(clock_b),
  .data_a(data_b),.wren_a(wren_b),.q_a(q_b)
 );
 defparam
  host_only.clock_enable_input_a="BYPASS",
  host_only.clock_enable_output_a="BYPASS",
  host_only.init_file="./apf/build_id.mif",
  host_only.intended_device_family="Cyclone V",
  host_only.lpm_type="altsyncram",
  host_only.numwords_a=256,
  host_only.operation_mode="SINGLE_PORT",
  host_only.outdata_aclr_a="NONE",
  host_only.outdata_reg_a="CLOCK0",
  host_only.power_up_uninitialized="FALSE",
  host_only.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
  host_only.widthad_a=8,
  host_only.width_a=32,
  host_only.width_byteena_a=1;
endmodule
