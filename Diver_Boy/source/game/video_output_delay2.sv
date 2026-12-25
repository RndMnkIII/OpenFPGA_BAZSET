// Two system-clock stages matching the diagnostic RGB pipeline. Preserve
// native pixel CE cadence; no clock-domain crossing or extra pixel phase.
module video_output_delay2(
 input wire clk,reset,ce_in,hs_in,vs_in,de_in,
 output reg ce_out,hs_out,vs_out,de_out
);
 reg ce_d,hs_d,vs_d,de_d;
 always @(posedge clk)begin
  if(reset)begin ce_d<=0;hs_d<=1;vs_d<=1;de_d<=0;ce_out<=0;hs_out<=1;vs_out<=1;de_out<=0;end
  else begin
   ce_d<=ce_in;hs_d<=hs_in;vs_d<=vs_in;de_d<=de_in;
   ce_out<=ce_d;hs_out<=hs_d;vs_out<=vs_d;de_out<=de_d;
  end
 end
endmodule
