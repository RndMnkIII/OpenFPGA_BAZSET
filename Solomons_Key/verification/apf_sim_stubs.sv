`timescale 1ns/1ps
module mf_datatable(input [9:0] address_a,address_b,input clock_a,clock_b,
 input [31:0] data_a,data_b,input wren_a,wren_b,output [31:0] q_a,q_b);
 assign q_a=0;assign q_b=0;
endmodule
module altera_pll #(
 parameter fractional_vco_multiplier="",reference_clock_frequency="",operation_mode="",
 parameter integer number_of_clocks=1,
 parameter output_clock_frequency0="",phase_shift0="",parameter integer duty_cycle0=50,
 parameter output_clock_frequency1="",phase_shift1="",parameter integer duty_cycle1=50,
 parameter output_clock_frequency2="",phase_shift2="",parameter integer duty_cycle2=50,
 parameter pll_type="",pll_subtype=""
)(input refclk,rst,fbclk,output [number_of_clocks-1:0] outclk,output reg locked=0,output fboutclk);
 initial #100 locked=1;
 assign fboutclk=0;
 generate if(number_of_clocks==3)begin
  reg sys=0,vid=0,vid90=0;
  always #10.4167 sys=~sys;always #41.6667 vid=~vid;
  initial begin #20.8333; forever #41.6667 vid90=~vid90;end
  assign outclk={vid90,vid,sys};
 end else begin reg aud=0;always #40.6901 aud=~aud;assign outclk=aud;end endgenerate
endmodule

// Synthetic native boundary, not game emulation.
module FPGA_SOLOMON(input MCLK,RESET,input[7:0]INP0,INP1,INP2,DSW0,DSW1,input[8:0]PH,PV,
 output PCLK,output[11:0]POUT,output[15:0]SND,input ROMCL,input[19:0]ROMAD,input[7:0]ROMDT,input ROMEN);
 reg [2:0] div=0;integer received=0;
 always @(posedge MCLK)div<=div+1;
 assign PCLK=div[2];assign POUT=0;assign SND=0;
 always @(posedge ROMCL)if(ROMEN)begin
  if(!RESET||ROMAD!=received||ROMDT!=(received%256))$fatal(1,"bad payload or reset");
  received=received+1;
 end
endmodule
