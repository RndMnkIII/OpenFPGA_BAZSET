// One-outstanding bundled-data CDC, for unrelated phases at sys:SDRAM 1:2.
// Reset must cover both domains and backend. No independent CPU/game reset.
module word_memory_cdc(
 input wire sys_clk,sys_reset,
 input wire sys_valid,input wire [20:0] sys_addr,input wire sys_write,input wire [15:0] sys_data,input wire [1:0] sys_be,
 output wire sys_ready,output reg sys_reply,output reg [15:0] sys_rdata,
 input wire fast_clk,fast_reset,
 output reg fast_valid,output reg [20:0] fast_addr,output reg fast_write,output reg [15:0] fast_data,output reg [1:0] fast_be,
 input wire fast_ready,fast_reply,input wire [15:0] fast_rdata
);
 reg req,ack,busy;
 reg [20:0] hold_addr;reg hold_write;reg [15:0] hold_data;reg [1:0] hold_be;
 reg [15:0] hold_rdata;
 (* async_reg="true" *) reg req_s1,req_s2,ack_s1,ack_s2;
 assign sys_ready=!sys_reset&&!busy;
 always @(posedge sys_clk)begin
  if(sys_reset)begin req<=0;busy<=0;ack_s1<=0;ack_s2<=0;sys_reply<=0;sys_rdata<=0;hold_addr<=0;hold_write<=0;hold_data<=0;hold_be<=0;end
  else begin
   ack_s1<=ack;ack_s2<=ack_s1;sys_reply<=0;
   if(sys_valid&&sys_ready)begin hold_addr<=sys_addr;hold_write<=sys_write;hold_data<=sys_data;hold_be<=sys_be;req<=!req;busy<=1;end
   if(busy&&ack_s2==req)begin sys_rdata<=hold_rdata;sys_reply<=1;busy<=0;end
  end
 end
 // ISSUE is already represented by registered fast_valid.
 // The only other active state is waiting for a deferred reply.
 reg waiting;
 task complete;
 begin hold_rdata<=fast_rdata;ack<=req_s2;waiting<=0;end
 endtask
 always @(posedge fast_clk)begin
  if(fast_reset)begin req_s1<=0;req_s2<=0;ack<=0;hold_rdata<=0;waiting<=0;fast_valid<=0;fast_addr<=0;fast_write<=0;fast_data<=0;fast_be<=0;end
  else begin
   req_s1<=req;req_s2<=req_s1;
   if(fast_valid)begin
    if(fast_ready)begin fast_valid<=0;if(fast_reply)complete();else waiting<=1;end
   end else if(waiting)begin
    if(fast_reply)complete();
   end else if(req_s2!=ack)begin
    fast_addr<=hold_addr;fast_write<=hold_write;fast_data<=hold_data;fast_be<=hold_be;fast_valid<=1;
   end
  end
 end
endmodule
