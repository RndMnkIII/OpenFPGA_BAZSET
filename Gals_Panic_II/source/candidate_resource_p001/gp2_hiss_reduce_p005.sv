// Exact 9-tap filter using spare clocks between 48kHz output samples.
// Process history only; newest sample is still sampled at the original edge.
module gp2_m1954_hiss_reduce #(parameter integer PERIOD=1000)(
 input wire clk,reset,active,reduce_hiss,
 input wire signed [15:0] pcm_l,pcm_r,
 output wire signed [15:0] out_l,out_r
);
 generate if(PERIOD>=511)begin: serial
 reg [9:0] tick=0;
 reg selected=0;
 reg signed [15:0] l[0:7],r[0:7];
 reg signed [15:0] soft_l=0,soft_r=0;
 reg signed [24:0] accum=0,left_hist=0;
 wire right_phase=tick>=10'd255;
 wire [7:0] history_ix=8'(right_phase?tick-10'd255:tick);
 reg signed [15:0] hist;
 always @* begin
  if(history_ix<8'd8)hist=right_phase?r[0]:l[0];
  else if(history_ix<8'd36)hist=right_phase?r[1]:l[1];
  else if(history_ix<8'd92)hist=right_phase?r[2]:l[2];
  else if(history_ix<8'd162)hist=right_phase?r[3]:l[3];
  else if(history_ix<8'd218)hist=right_phase?r[4]:l[4];
  else if(history_ix<8'd246)hist=right_phase?r[5]:l[5];
  else if(history_ix<8'd254)hist=right_phase?r[6]:l[6];
  else hist=right_phase?r[7]:l[7];
 end
 wire signed [24:0] ext_hist={{9{hist[15]}},hist};
 wire signed [24:0] acc_next=(tick==0||tick==255)?ext_hist:accum+ext_hist;
 wire signed [24:0] sum_l=left_hist+$signed({{9{pcm_l[15]}},pcm_l});
 wire signed [24:0] sum_r=accum+$signed({{9{pcm_r[15]}},pcm_r});
 integer i;
 always @(posedge clk) begin
  if(reset||!active)begin
   tick<=0;selected<=0;soft_l<=0;soft_r<=0;accum<=0;left_hist<=0;
   for(i=0;i<8;i=i+1)begin l[i]<=0;r[i]<=0;end
  end else begin
   if(tick<10'd510)begin
    accum<=acc_next;
    if(tick==10'd254)left_hist<=acc_next;
   end
   if(tick==PERIOD-1)begin
    tick<=0;selected<=reduce_hiss;
    for(i=7;i>0;i=i-1)begin l[i]<=l[i-1];r[i]<=r[i-1];end
    l[0]<=pcm_l;r[0]<=pcm_r;
    soft_l<=sum_l[23:8];soft_r<=sum_r[23:8];
   end else tick<=tick+1'b1;
  end
 end
 assign out_l=selected&&active&&!reset?soft_l:pcm_l;
 assign out_r=selected&&active&&!reset?soft_r:pcm_r;
 end else begin: short_period
  gp2_hiss_parallel_legacy_p005 #(.PERIOD(PERIOD)) fallback(clk,reset,active,reduce_hiss,pcm_l,pcm_r,out_l,out_r);
 end endgenerate
endmodule

module gp2_hiss_parallel_legacy_p005 #(parameter integer PERIOD=1000)(
 input wire clk,reset,active,reduce_hiss,
 input wire signed [15:0] pcm_l,pcm_r,
 output wire signed [15:0] out_l,out_r
);
 reg [9:0] tick=0;
 reg selected=0;
 reg signed [15:0] l[0:7],r[0:7];
 reg signed [15:0] soft_l=0,soft_r=0;
 function automatic signed [24:0] ex(input signed [15:0] a);
  ex={{9{a[15]}},a};
 endfunction
 function automatic signed [24:0] c28(input signed [24:0] a);
  c28=(a<<<5)-(a<<<2);
 endfunction
 function automatic signed [24:0] c56(input signed [24:0] a);
  c56=(a<<<6)-(a<<<3);
 endfunction
 function automatic signed [24:0] c70(input signed [24:0] a);
  c70=(a<<<6)+(a<<<2)+(a<<<1);
 endfunction
 // 9 tap binomial, DC gain 1: 1,8,28,56,70,56,28,8,1.
 wire signed [24:0] sl=ex(pcm_l)+ex(l[7])+((ex(l[0])+ex(l[6]))<<<3)+c28(ex(l[1])+ex(l[5]))+c56(ex(l[2])+ex(l[4]))+c70(ex(l[3]));
 wire signed [24:0] sr=ex(pcm_r)+ex(r[7])+((ex(r[0])+ex(r[6]))<<<3)+c28(ex(r[1])+ex(r[5]))+c56(ex(r[2])+ex(r[4]))+c70(ex(r[3]));
 integer i;
 always @(posedge clk) begin
  if(reset||!active)begin
   tick<=0;selected<=0;soft_l<=0;soft_r<=0;
   for(i=0;i<8;i=i+1)begin l[i]<=0;r[i]<=0;end
  end else if(tick==PERIOD-1)begin
   tick<=0;selected<=reduce_hiss;
   for(i=7;i>0;i=i-1)begin l[i]<=l[i-1];r[i]<=r[i-1];end
   l[0]<=pcm_l;r[0]<=pcm_r;
   soft_l<=sl>>>8;soft_r<=sr>>>8;
  end else tick<=tick+1'b1;
 end
 assign out_l=selected&&active&&!reset?soft_l:pcm_l;
 assign out_r=selected&&active&&!reset?soft_r:pcm_r;
endmodule
