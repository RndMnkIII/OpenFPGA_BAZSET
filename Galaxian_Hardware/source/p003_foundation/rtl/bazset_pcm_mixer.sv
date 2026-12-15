// Generic four-channel signed PCM adder, registered saturating output.
// Muted output is zero on next sample; valid accompanies one update.
module bazset_pcm_mixer(
 input wire clk, reset, sample_ce, mute,
 input wire signed [15:0] channel0,channel1,channel2,channel3,
 output reg signed [15:0] pcm,
 output reg valid
);
 wire signed [17:0] a={{2{channel0[15]}},channel0};
 wire signed [17:0] b={{2{channel1[15]}},channel1};
 wire signed [17:0] c={{2{channel2[15]}},channel2};
 wire signed [17:0] d={{2{channel3[15]}},channel3};
 wire signed [17:0] sum=(a+b)+(c+d);
 always @(posedge clk) begin
   if(reset) begin pcm<=0; valid<=0; end
   else begin
     valid<=sample_ce;
     if(sample_ce) begin
       if(mute) pcm<=0;
       else if(sum>18'sd32767) pcm<=16'sh7fff;
       else if(sum< -18'sd32768) pcm<=16'sh8000;
       else pcm<=sum[15:0];
     end
   end
 end
endmodule
