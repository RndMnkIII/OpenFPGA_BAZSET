// Acknowledged coherent data crossing. Source holds the bundle until destination ACK.
module asuka_pocket_mailbox #(parameter W=32)(
 input wire src_clk,dst_clk,reset,
 input wire [W-1:0] src_data,
 output reg [W-1:0] dst_data=0
);
 reg [W-1:0] held=0;
 reg req=0,ack=0;
 (* async_reg="true" *) reg [1:0] req_sync=0,ack_sync=0;
 reg capture_pending=0;
 (* async_reg="true" *) reg [1:0] srst=2'b11,drst=2'b11;
 always @(posedge src_clk or posedge reset)
  if(reset)srst<=2'b11;else srst<={srst[0],1'b0};
 always @(posedge dst_clk or posedge reset)
  if(reset)drst<=2'b11;else drst<={drst[0],1'b0};
 always @(posedge src_clk or posedge srst[1]) begin
  if(srst[1])begin held<=0;req<=0;ack_sync<=0;end
  else begin
   ack_sync<={ack_sync[0],ack};
   if(req==ack_sync[1])begin held<=src_data;req<=~req;end
  end
 end
 always @(posedge dst_clk or posedge drst[1]) begin
  if(drst[1])begin dst_data<=0;ack<=0;req_sync<=0;capture_pending<=0;end
  else begin
   req_sync<={req_sync[0],req};
   if(capture_pending)begin dst_data<=held;ack<=req_sync[1];capture_pending<=0;end
   else if(req_sync[1]!=ack)capture_pending<=1;
  end
 end
endmodule
module asuka_pocket_pad(input wire host_clk,clk_sys,reset,input wire [31:0] packet,
 output wire [15:0] joystick,output wire start,coin,service);
 wire good=packet[31:28]>=1&&packet[31:28]<=3;
 wire [8:0] decoded=good?{packet[9],packet[14],packet[15],packet[5],packet[4],packet[0],packet[1],packet[2],packet[3]}:9'd0;
 wire [8:0] coherent;
 asuka_pocket_mailbox #(.W(9)) link(host_clk,clk_sys,reset,decoded,coherent);
 assign joystick={10'd0,coherent[5:0]};
 assign {service,coin,start}=coherent[8:6];
endmodule
// APF skip stream clocked at clk_sys; phase-shifted output clock from PLL.
module asuka_pocket_video(input wire clk,reset,ce_pix,enable,
 input wire [23:0] rgb_in,input wire hb,vb,hs_in,vs_in,
 output reg [23:0] rgb=0,output reg de=0,skip=0,hs=0,vs=0);
 reg hs_last=0,vs_last=0;
 (* async_reg="true" *) reg [1:0] reset_pipe=2'b11;
 always @(posedge clk or posedge reset)
  if(reset)reset_pipe<=2'b11;else reset_pipe<={reset_pipe[0],1'b0};
 always @(posedge clk or posedge reset_pipe[1]) begin
  if(reset_pipe[1])begin rgb<=0;de<=0;skip<=0;hs<=0;vs<=0;hs_last<=0;vs_last<=0;end
  else begin
   hs<=0;vs<=0;
   if(ce_pix)begin
    de<=enable&&!hb&&!vb;skip<=0;
    rgb<=enable&&!hb&&!vb?rgb_in:24'd0;
    hs<=hs_in&&!hs_last;vs<=vs_in&&!vs_last;
    hs_last<=hs_in;vs_last<=vs_in;
   end else begin
    if(!enable)begin de<=0;rgb<=0;skip<=0;end
    else skip<=de;
   end
  end
 end
endmodule
// 12.288 MHz MCLK, 48 kHz stereo, 32-bit channel slots, one-bit I2S delay.
module asuka_pocket_i2s(input wire mclk,reset,input wire [15:0] left,right,
 output reg lrck=1,output reg dac=0);
 reg [7:0] count=0;
 reg [15:0] l=0,r=0;
 wire [4:0] bitnum=count[6:2];
 (* async_reg="true" *) reg [1:0] reset_pipe=2'b11;
 always @(negedge mclk or posedge reset)
  if(reset)reset_pipe<=2'b11;else reset_pipe<={reset_pipe[0],1'b0};
 always @(negedge mclk or posedge reset_pipe[1]) begin
  if(reset_pipe[1])begin count<=0;l<=0;r<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)begin l<=left;r<=right;end
    if(bitnum>=1&&bitnum<=16) dac<=count[7]?r[16-bitnum]:l[16-bitnum];
    else dac<=0;
   end
  end
 end
endmodule
