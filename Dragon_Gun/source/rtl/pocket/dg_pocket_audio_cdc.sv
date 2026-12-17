// Coherent signed stereo CDC for Pocket audio serializer.
// 8-entry FIFO; preserve paired L/R samples. Both resets are cold only.
// Source should present one cycle valid per native sample. Consumer pulls at
// its sample boundary. Long-term clock rate equivalence is still required.
module dg_pocket_audio_cdc(
 input wire src_clk,src_reset,src_valid,input wire signed [15:0] src_l,src_r,
 output wire src_ready,output reg overflow,
 input wire dst_clk,dst_reset,dst_pop,
 output wire dst_available,output reg dst_valid,
 output reg signed [15:0] dst_l,dst_r,output reg underflow
);
 reg [31:0] samples[0:7];
 reg [3:0] wbin,wgray,rbin,rgray;
 (* ASYNC_REG="TRUE" *) reg [3:0] rs1,rs2,ws1,ws2;
 wire full=wgray=={~rs2[3:2],rs2[1:0]};
 wire empty=rgray==ws2;
 assign src_ready=!src_reset&&!full;
 assign dst_available=!dst_reset&&!empty;
 function automatic [3:0] gray(input [3:0] a);gray=(a>>1)^a;endfunction
 always @(posedge src_clk)begin
  if(src_reset)begin wbin<=0;wgray<=0;rs1<=0;rs2<=0;overflow<=0;end
  else begin
   rs1<=rgray;rs2<=rs1;
   if(src_valid&&src_ready)begin samples[wbin[2:0]]<={src_l,src_r};wbin<=wbin+1'b1;wgray<=gray(wbin+1'b1);end
   else if(src_valid)overflow<=1;
  end
 end
 always @(posedge dst_clk)begin
  if(dst_reset)begin rbin<=0;rgray<=0;ws1<=0;ws2<=0;dst_valid<=0;dst_l<=0;dst_r<=0;underflow<=0;end
  else begin
   ws1<=wgray;ws2<=ws1;dst_valid<=0;
   if(dst_pop&&dst_available)begin {dst_l,dst_r}<=samples[rbin[2:0]];dst_valid<=1;rbin<=rbin+1'b1;rgray<=gray(rbin+1'b1);end
   else if(dst_pop)underflow<=1;
  end
 end
endmodule
