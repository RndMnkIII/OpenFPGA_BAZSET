// Lossless low-rate bundled-data CDC for scores. Unlike a status snapshot,
// every accepted datum is delivered in order and may be backpressured.
// Power-up initializes both domains; no independent warm reset is allowed.
module toki_pocket_score_cdc #(parameter W=11)(
 input wire src_clk,input wire src_valid,input wire [W-1:0] src_data,output wire src_ready,
 input wire dst_clk,output reg dst_valid=0,output reg [W-1:0] dst_data=0,input wire dst_ready
);
 reg [W-1:0] held=0;
 reg req=0,ack=0,settle=0;
 (* async_reg="true" *) reg [1:0] ack_sync=0,req_sync=0;
 assign src_ready=ack_sync[1]==req;
 always @(posedge src_clk)begin
  ack_sync<={ack_sync[0],ack};
  if(src_valid&&src_ready)begin held<=src_data;req<=~req;end
 end
 always @(posedge dst_clk)begin
  req_sync<={req_sync[0],req};
  if(dst_valid)begin
   if(dst_ready)begin dst_valid<=0;ack<=req_sync[1];end
  end else if(req_sync[1]!=ack)begin
   if(settle)begin dst_data<=held;dst_valid<=1;settle<=0;end
   else settle<=1;
  end else settle<=0;
 end
endmodule

// Record copy from one domain to another, retaining a coherent local image.
// Source owns the generation from start until busy drops. A falling source
// valid cancels only that generation. Receiver owns a completed bank until
// consume; no partially copied record can be read by the client.
module toki_pocket_score_copy(
 input wire src_clk,start,source_valid,japan,
 output wire [7:0] source_index,input wire [7:0] source_byte,
 output wire source_busy,
 input wire dst_clk,consume,input wire [7:0] read_index,
 output wire [7:0] read_byte,output reg record_valid=0,output reg record_japan=0,
 output reg record_aborted=0
);
 localparam START=2'b00,DATA=2'b01,ENDREC=2'b10,ABORT=2'b11;
 localparam S_IDLE=0,S_START=1,S_DATA=2,S_END=3,S_ABORT=4,S_DRAIN=5;
 reg [2:0] state=S_IDLE;
 reg [7:0] si=0;
 reg region=0;
 wire ready,valid;wire [9:0] received;
 wire [9:0] send_word=state==S_START?{START,7'd0,region}:
   state==S_DATA?{DATA,source_byte}:state==S_END?{ENDREC,8'd0}:{ABORT,8'd0};
 wire send_valid=(state==S_START||state==S_DATA||state==S_END)?source_valid:state==S_ABORT;
 assign source_index=si;assign source_busy=state!=S_IDLE;
 toki_pocket_score_cdc #(.W(10)) link(src_clk,send_valid,send_word,ready,dst_clk,valid,received,!record_valid);
 always @(posedge src_clk)begin
  case(state)
   S_IDLE:if(start&&source_valid)begin state<=S_START;region<=japan;si<=0;end
   S_START:if(!source_valid)state<=S_ABORT;else if(ready)state<=S_DATA;
   S_DATA:if(!source_valid)state<=S_ABORT;else if(ready)begin if(si==(region?183:184))state<=S_END;else si<=si+1;end
   S_END:if(!source_valid)state<=S_ABORT;else if(ready)state<=S_DRAIN;
   S_ABORT:if(ready)state<=S_DRAIN;
   S_DRAIN:if(ready)state<=S_IDLE;
   default:state<=S_IDLE;
  endcase
 end
 reg filling=0,rx_region=0;
 reg [7:0] di=0;
 // Data is consumed only after ENDREC, never in the write cycle.
 (* ramstyle="MLAB, no_rw_check" *) reg [7:0] mem[0:184];
 assign read_byte=record_valid&&read_index<(record_japan?184:185)?mem[read_index]:0;
 always @(posedge dst_clk)begin
  record_aborted<=0;
  if(consume)record_valid<=0;
  if(valid&&!record_valid)case(received[9:8])
   START:begin filling<=1;rx_region<=received[0];di<=0;end
   DATA:if(filling&&di<(rx_region?184:185))begin mem[di]<=received[7:0];di<=di+1'b1;end else begin filling<=0;record_aborted<=1;end
   ENDREC:begin if(filling&&di==(rx_region?184:185))begin record_valid<=1;record_japan<=rx_region;end else record_aborted<=1;filling<=0;end
   ABORT:begin filling<=0;record_aborted<=1;end
  endcase
 end
endmodule
