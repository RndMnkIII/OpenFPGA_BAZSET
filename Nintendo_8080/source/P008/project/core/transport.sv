module family_pocket_i2s(input wire mclk,reset,input wire [15:0] pcm,
 output reg lrck=1, output reg dac=0);
 reg [7:0] count=0;
 reg [15:0] sample=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk)begin
  if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)dac<=sample[16-bitnum];
    else dac<=0;
   end
  end
 end
endmodule


// Coherent continuously sampled asynchronous mailbox; payload stays fixed until acknowledged.
module family_pocket_mailbox #(parameter W=32,parameter [W-1:0] INIT=0)(
 input wire src_clk,dst_clk,reset,input wire [W-1:0] src_data,output reg [W-1:0] dst_data=INIT
);
 reg [W-1:0] held=INIT;reg req=0,ack=0;
 (* async_reg="true" *) reg [1:0] req_sync=0,ack_sync=0;
 reg settle=0;
 (* async_reg="true" *) reg [1:0] sr=2'b11,dr=2'b11;
 always @(posedge src_clk or posedge reset)
  if(reset)sr<=2'b11;else sr<={sr[0],1'b0};
 always @(posedge dst_clk or posedge reset)
  if(reset)dr<=2'b11;else dr<={dr[0],1'b0};
 always @(posedge src_clk) if(sr[1]) begin
  held<=INIT;req<=0;ack_sync<=0;
 end else begin
  ack_sync<={ack_sync[0],ack};
  if(req==ack_sync[1])begin held<=src_data;req<=~req;end
 end
 always @(posedge dst_clk) if(dr[1]) begin
  dst_data<=INIT;ack<=0;req_sync<=0;settle<=0;
 end else begin
  req_sync<={req_sync[0],req};
  if(req_sync[1]!=ack)begin
   if(settle)begin dst_data<=held;ack<=req_sync[1];settle<=0;end
   else settle<=1;
  end else settle<=0;
 end
endmodule





// Edge-trigger toggle, per game. Menu pause does not change the user's latch.
module family_pause_latch(input wire clk,enabled,menu,pressed,output wire paused);
 reg latched=0,last=0;
 always @(posedge clk)begin
   last<=pressed;
   if(!enabled)latched<=0;
   else if(!menu&&pressed&&!last)latched<=~latched;
 end
 assign paused=menu||latched;
endmodule
