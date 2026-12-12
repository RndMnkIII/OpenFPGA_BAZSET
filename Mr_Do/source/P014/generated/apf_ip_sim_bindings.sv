// Behavioral stand-ins solely for APF pin-shell elaboration; not synthesizable IP.
`timescale 1ns/1ps
module altera_pll #(
 parameter fractional_vco_multiplier="true",reference_clock_frequency="74.25 MHz",operation_mode="normal",
 parameter number_of_clocks=1,output_clock_frequency0="98.0 MHz",phase_shift0="0 ps",duty_cycle0=50,
 parameter output_clock_frequency1="49.0 MHz",phase_shift1="0 ps",duty_cycle1=50,pll_type="General",pll_subtype="General")(
 input refclk,rst,fbclk,output wire [number_of_clocks-1:0] outclk,output reg locked=0,output wire fboutclk);
 reg c0=0,c1=0;
 assign fboutclk=0;assign outclk[0]=c0;
 generate if(number_of_clocks==2)begin assign outclk[1]=c1;always #5.1020408 c0=~c0;always #10.2040816 c1=~c1;end
 else begin always #40.6901042 c0=~c0;end endgenerate
 initial begin #200; locked=1;end
endmodule
module mf_datatable(input clock_a,clock_b,wren_a,wren_b,input [7:0] address_a,address_b,input [31:0] data_a,data_b,output [31:0] q_a,q_b);
 arcade_tdp_memory #(.AW(8),.DW(32),.INIT_ZERO(1)) data(clock_a,wren_a,address_a,data_a,q_a,clock_b,wren_b,address_b,data_b,q_b);
endmodule
module mf_ddio_bidir_12(input [11:0] datain_h,datain_l,input inclock,oe,outclock,output wire [11:0] dataout_h,dataout_l,inout [11:0] padio);
 assign padio=oe?(outclock?datain_h:datain_l):12'bz;
 assign dataout_h=padio;assign dataout_l=padio;
endmodule

