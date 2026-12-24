// Source-only APF pad seam; exact donor mailbox body, renamed only.
module chase_pocket_held_mailbox #(parameter W=32,parameter [W-1:0] INIT=0)(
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
module chase_pocket_pad_cdc(
 input wire host_clk,clk_sys,transport_reset_async,
 input wire [31:0] cont1_key,cont1_joy,
 input wire analog_enable_host,in_menu_host,
 output wire [15:0] pad_key,output wire [7:0] pad_lstick_x,
 output wire analog_enable,in_menu
);
 wire [25:0] coherent;
 chase_pocket_held_mailbox #(.W(26),.INIT(26'h00800000)) transport(
   .src_clk(host_clk),.dst_clk(clk_sys),.reset(transport_reset_async),
   .src_data({analog_enable_host,in_menu_host,cont1_joy[7:0],cont1_key[15:0]}),
   .dst_data(coherent));
 assign {analog_enable,in_menu,pad_lstick_x,pad_key}=coherent;
endmodule
