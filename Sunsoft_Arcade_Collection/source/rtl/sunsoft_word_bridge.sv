// APF host word stream to byte decoder. One outstanding word, fail closed
// on traffic exceeding the mailbox rate. Physical APF cadence remains a gate.
module sunsoft_word_bridge(
 input wire host_clk,game_clk,reset_n,game_reset_n,host_reset_n,
 input wire request,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,input wire allcomplete,
 input wire game_ready,game_fault,
 output reg slot_ack=0,output reg slot_ok=0,output wire ready,fault,
 output reg begin_load=0,output reg finish_load=0,output reg byte_valid=0,output reg [7:0] byte_data=0
);
 localparam [31:0] BASE=32'h10000000, SIZE=32'h2b208;
 reg seen=0,receiving=0,completion=0,req=0,ack=0,host_fault=0,committed=0;
 reg [31:0] held=0,count=0; reg [1:0] kind=0;
 (* async_reg="true" *) reg [1:0] ack_sync=0,req_sync=0,ready_sync=0,fault_sync=0,game_reset=0;
 wire pending=req!=ack_sync[1];
 assign fault=host_fault||fault_sync[1];
 assign ready=committed&&ready_sync[1]&&!fault;
 always @(posedge host_clk or negedge reset_n) begin
 if(!reset_n) begin
  seen<=0;receiving<=0;completion<=0;req<=0;host_fault<=0;committed<=0;
  held<=0;count<=0;kind<=0;ack_sync<=0;ready_sync<=0;fault_sync<=0;slot_ack<=0;slot_ok<=0;
 end else begin
  ack_sync<={ack_sync[0],ack};ready_sync<={ready_sync[0],game_ready};fault_sync<={fault_sync[0],game_fault};
  if(!request)begin seen<=0;slot_ack<=0;slot_ok<=0;end
  else if(!seen) begin
   seen<=1;slot_ack<=1;slot_ok<=0;
   if(slot_id==16'h0010&&slot_size==SIZE&&!host_reset_n&&!receiving&&!pending&&!host_fault)begin
    slot_ok<=1;receiving<=1;completion<=0;count<=0;committed<=0;kind<=1;req<=~req;
   end
  end
  if(receiving&&bridge_wr&&bridge_addr[31:24]==BASE[31:24]) begin
   if(pending||completion||count>=SIZE||bridge_addr!=BASE+count)begin host_fault<=1;receiving<=0;end
   else begin held<=bridge_data;kind<=0;req<=~req;count<=count+4;end
  end
  if(receiving&&allcomplete&&!completion)begin
   if(count!=SIZE || bridge_wr)begin host_fault<=1;receiving<=0;end
   else completion<=1;
  end
  if(receiving&&completion&&!pending&&!host_fault)begin receiving<=0;kind<=2;req<=~req;committed<=1;end
  if(host_reset_n&&!ready)begin host_fault<=1;receiving<=0;end
 end
 end
 reg active=0,settle=0,decode_pending=0; (* preserve *) reg [1:0] kind_game=0;reg [1:0] lane=0;reg [31:0] word=0;
 always @(posedge game_clk)
  if(!game_reset_n)game_reset<=0;else game_reset<={game_reset[0],1'b1};
 always @(posedge game_clk)begin
  if(!game_reset[1])begin req_sync<=0;ack<=0;active<=0;settle<=0;decode_pending<=0;kind_game<=0;lane<=0;word<=0;
   begin_load<=0;finish_load<=0;byte_valid<=0;byte_data<=0;end
  else begin
   req_sync<={req_sync[0],req};begin_load<=0;finish_load<=0;byte_valid<=0;
   if(active)begin
    byte_valid<=1;byte_data<=word[31:24];word<=word<<8;
    if(lane==3)begin active<=0;ack<=req_sync[1];lane<=0;end else lane<=lane+1'b1;
   end else if(decode_pending)begin
    decode_pending<=0;
    case(kind_game)
     1:begin begin_load<=1;ack<=req_sync[1];end
     2:begin finish_load<=1;ack<=req_sync[1];end
     default:begin lane<=0;active<=1;end
    endcase
   end else if(req_sync[1]!=ack)begin
    if(settle)begin
     // Capture stable bundled data and command together; consume only on next edge.
     settle<=0;kind_game<=kind;word<=held;decode_pending<=1;
    end else settle<=1;
   end else settle<=0;
  end
 end
endmodule
