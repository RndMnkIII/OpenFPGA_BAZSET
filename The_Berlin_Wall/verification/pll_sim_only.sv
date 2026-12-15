`timescale 1ns/1ps
module gp2_pocket_pll_p012(input wire refclk,output reg clk_sys=0,clk_video90=0,clk_sdram=0,clk_capture=0,clk_sdram_read=0,output reg locked=0,audio_mclk=0,audio_locked=0);
always #5.079 clk_sdram=~clk_sdram;
always @(posedge clk_sdram) clk_sys<=~clk_sys;
initial begin #10.158; forever #10.158 clk_video90=~clk_video90; end
initial begin #5.079; forever #5.079 clk_capture=~clk_capture; end
initial begin #8.886; forever #5.079 clk_sdram_read=~clk_sdram_read; end
always #40.690 audio_mclk=~audio_mclk;
initial begin #500;locked=1;audio_locked=1;end
endmodule
