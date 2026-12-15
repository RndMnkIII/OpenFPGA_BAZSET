// Pocket AS4C32M16MSA PHY. Related PLL clocks, no asynchronous CDC.
// EXPERIMENT: clk_capture = clk_fast (96 MHz) + 8.4ns; memory posedge = clk_fast +5.208ns.
// The extra capture register is absorbed by native SDRAM autotrain.
module gp2_pocket_sdram_phy_p012(
 input wire clk_fast,clk_capture,pll_locked,
 input wire [15:0] dq_out,input wire dq_oe,
 inout wire [15:0] dram_dq,
 output wire dram_clk,
 output reg [15:0] dq_in
);
 // ODDR emits low on internal positive edge and high on negative edge.
 // Use vendor I/O DDR register rather than a combinational clock inverter.
 altddio_out #(.intended_device_family("Cyclone V"),.lpm_type("altddio_out"),
 .extend_oe_disable("OFF"),.invert_output("OFF"),.oe_reg("UNREGISTERED"),
 .power_up_high("OFF"),.width(1)) u_forward_clk(
 .datain_h(1'b0),.datain_l(1'b1),.outclock(clk_fast),.dataout(dram_clk),
 .aclr(1'b0),.aset(1'b0),.outclocken(1'b1),.oe(1'b1),.sclr(1'b0),.sset(1'b0));
 // dq_oe is asynchronously cleared by B20 reset epoch in controller.
 // Keep direct FF->IOE enable path; no additional cycle or fabric lock gate.
 assign dram_dq=dq_oe?dq_out:16'bz;
 // Related clock handoff, deliberately not asynchronous.
 wire [15:0] dq_sample=dram_dq;
 reg [15:0] dq_raw;
 always @(posedge clk_capture) dq_raw<=dq_sample;
 always @(negedge clk_fast) dq_in<=dq_raw;
endmodule
