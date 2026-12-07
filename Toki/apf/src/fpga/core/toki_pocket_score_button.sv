// P012 candidate: dedicated score button, no repeat, no false event at boot
// or reconnect. P1 left shoulder is APF PAD key bit 8.
module toki_pocket_score_button(
 input wire clk,enabled,input wire [31:0] packet,output reg pulse=0
);
 reg armed=0;
 wire valid=packet[31:28]>=1&&packet[31:28]<=3;
 always @(posedge clk)begin
  pulse<=0;
  if(!enabled||!valid)armed<=0;
  else if(!packet[8])armed<=1;
  else if(armed)begin pulse<=1;armed<=0;end
 end
endmodule

