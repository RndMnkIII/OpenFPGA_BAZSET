// Original functional adapter for a sample-qualified parallel video stream.
// Output clock is clk, not a fabric-divided native pixel clock. Continuous
// active span, skip on unused active cycles, one-cycle sync events and zero
// blank data. Physical phase-shifted output clock remains a PLL/constraint gate.
module bazset_video_event_out(
 input wire clk,reset,sample_ce,sample_de,sample_hs,sample_vs,
 input wire [23:0] sample_rgb,
 output reg video_de,video_skip,video_hs,video_vs,
 output reg [23:0] video_rgb
);
 reg prev_h,prev_v;
 always @(posedge clk)begin
   if(reset)begin
     video_de<=0;video_skip<=0;video_hs<=0;video_vs<=0;video_rgb<=0;prev_h<=0;prev_v<=0;
   end else begin
     video_hs<=0;video_vs<=0;
     if(sample_ce)begin
       video_de<=sample_de;
       video_rgb<=sample_de?sample_rgb:24'd0;
       video_skip<=0;
       video_hs<=sample_hs&&!prev_h;
       video_vs<=sample_vs&&!prev_v;
       prev_h<=sample_hs;prev_v<=sample_vs;
     end else video_skip<=video_de;
   end
 end
endmodule
