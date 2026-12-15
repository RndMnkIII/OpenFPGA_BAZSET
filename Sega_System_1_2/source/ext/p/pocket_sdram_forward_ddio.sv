// ISOLATED CANDIDATE. No assumption of physical timing closure.
module pocket_sdram_forward_ddio(input wire phase_clk, output wire dram_clk);
 altddio_out #(
  .width(1), .intended_device_family("Cyclone V"), .power_up_high("OFF"),
  .oe_reg("UNREGISTERED"), .extend_oe_disable("OFF")
 ) clock_ddio (
  .datain_h(1'b1), .datain_l(1'b0), .outclock(phase_clk),
  .outclocken(1'b1), .oe(1'b1), .aclr(1'b0), .aset(1'b0),
  .dataout(dram_clk)
 );
endmodule
