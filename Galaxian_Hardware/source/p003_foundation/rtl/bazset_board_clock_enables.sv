// Original synchronous clock enables; no fabric clocks or PLL implementation.
// sys_clk nominal 24.576 MHz: pixel /4, CPU /8. Distinct phases leave
// synchronous video/program memory read latency between consumer enables.
module bazset_board_clock_enables(
 input wire sys_clk,reset,
 output wire pixel_ce,cpu_ce
);
 reg [2:0] phase;
 always @(posedge sys_clk or posedge reset)
   if(reset)phase<=0;else phase<=phase+1'b1;
 assign pixel_ce=!reset&&(phase[1:0]==2'd0);
 assign cpu_ce=!reset&&(phase==3'd2);
endmodule
