// Generic read-only BL4 backend stream feeder. Same clock for control, backend
// and comparator. Every active epoch requires exclusive ownership; owner must
// retain grant until done or coordinated reset. No pending request may survive reset.
module generic_readback_feeder #(
 parameter integer TOTAL_WORDS=1024, ADDR_WIDTH=23,
 parameter integer INDEX_WIDTH=$clog2(TOTAL_WORDS+1),
 parameter integer TIMEOUT=1024
)(
 input wire clk,rst,start,owner_grant,
 input wire backend_operational,backend_idle,backend_fault,b_ready,b_ack,
 input wire [ADDR_WIDTH-1:0] base_word_addr,
 input wire [63:0] b_rdata,
 input wire crc_capture_done,crc_busy,crc_protocol_fault,crc_verify_done,
 output wire b_req,b_write,
 output wire [ADDR_WIDTH-1:0] b_word_addr,
 output wire [1:0] b_we,
 output wire [15:0] b_wdata,
 output wire verify_start,data_valid,
 output wire [INDEX_WIDTH-1:0] word_index,
 output wire [15:0] data,
 output wire busy,
 output reg done,fault,
 output reg [3:0] fault_reason
);
 localparam integer BURST_WORDS=((TOTAL_WORDS+3)/4)*4;
 localparam integer TW=$clog2(TIMEOUT+1);
 localparam integer RANGE_WIDTH=(ADDR_WIDTH>INDEX_WIDTH?ADDR_WIDTH:INDEX_WIDTH)+2;
 localparam [RANGE_WIDTH-1:0] MAX_ADDR={ADDR_WIDTH{1'b1}};
 wire [RANGE_WIDTH-1:0] last_addr={{(RANGE_WIDTH-ADDR_WIDTH){1'b0}},base_word_addr}+BURST_WORDS-1;
 localparam [2:0] IDLE=0,START_CRC=1,ISSUE=2,WAIT_ACK=3,EMIT=4,DRAIN=5,LOCKED=6;
 reg [2:0] state;
 reg start_seen,ack_high;
 reg [TW-1:0] timer;
 reg [INDEX_WIDTH-1:0] pos;
 reg [ADDR_WIDTH-1:0] burst_addr;
 reg [1:0] lane;
 reg [63:0] line_data;
 wire active=state!=IDLE&&state!=LOCKED;
 wire duplicate_start=start&&!start_seen&&active;
 wire healthy=!rst&&owner_grant&&backend_operational&&!backend_fault&&!crc_protocol_fault;
 wire stray_ack=b_ack&&((state==ISSUE||state==START_CRC)||((state==EMIT||state==DRAIN)&&!ack_high));
 wire permit=healthy&&!duplicate_start&&!stray_ack&&!fault;
 assign busy=active&&!rst;
 assign b_req=state==ISSUE&&permit&&b_ready&&backend_idle&&!b_ack;
 assign b_write=1'b0;
 assign b_we=2'b11;
 assign b_wdata=16'd0;
 assign b_word_addr=burst_addr;
 assign verify_start=state==START_CRC&&permit;
 assign data_valid=state==EMIT&&permit;
 assign word_index=pos;
 assign data=(lane==0)?line_data[15:0]:(lane==1)?line_data[31:16]:
             (lane==2)?line_data[47:32]:line_data[63:48];
 task automatic fail(input [3:0] reason);
  begin state<=LOCKED;fault<=1;fault_reason<=reason;done<=0; end
 endtask
 always @(posedge clk) begin
  if(rst) begin
   state<=IDLE;start_seen<=0;ack_high<=0;timer<=0;pos<=0;burst_addr<=0;lane<=0;line_data<=0;
   done<=0;fault<=0;fault_reason<=0;
  end else begin
   done<=0;
   start_seen<=start;
   if(active&&!healthy) fail(!owner_grant?4'd1:crc_protocol_fault?4'd7:4'd2);
   else if(duplicate_start) fail(4'd3);
   else if(active&&stray_ack) fail(4'd4);
   else case(state)
    IDLE: if(start&&!start_seen) begin
     if(!owner_grant) fail(4'd1);
     else if(!backend_operational||backend_fault) fail(4'd2);
     else if(b_ack) fail(4'd4);
     else if(!crc_capture_done||crc_busy||crc_protocol_fault) fail(4'd7);
     else if(base_word_addr[1:0]!=0||last_addr>MAX_ADDR) fail(4'd6);
     else begin
      state<=START_CRC;timer<=0;pos<=0;burst_addr<=base_word_addr;ack_high<=0;lane<=0;
     end
    end
    START_CRC: begin state<=ISSUE;timer<=0;end
    ISSUE: if(b_req) begin state<=WAIT_ACK;timer<=0;end
           else if(timer>=TIMEOUT-1) fail(4'd5);
           else timer<=timer+1'b1;
    WAIT_ACK: if(b_ack) begin
      line_data<=b_rdata;lane<=0;ack_high<=1;state<=EMIT;timer<=0;
     end else if(timer>=TIMEOUT-1) fail(4'd5);
     else timer<=timer+1'b1;
    EMIT: begin
      if(!b_ack) ack_high<=0;
      // pos == TOTAL_WORDS signals a completed stream even when last physical
      // burst contains unused trailing words (they are never emitted).
      pos<=pos+1'b1;
      if(pos==TOTAL_WORDS-1||lane==3) begin state<=DRAIN;timer<=0;end
      else lane<=lane+1'b1;
     end
    DRAIN: begin
     if(!b_ack) ack_high<=0;
     if(!b_ack&&backend_idle) begin
      if(pos==TOTAL_WORDS) begin
       if(crc_verify_done) begin done<=1;state<=IDLE;end
       else fail(4'd7);
      end else begin burst_addr<=burst_addr+4;state<=ISSUE;timer<=0;end
     end else if(timer>=TIMEOUT-1) fail(4'd5);
     else timer<=timer+1'b1;
    end
    LOCKED: ;
    default: fail(4'd8);
   endcase
  end
 end
 initial if(TOTAL_WORDS<1||ADDR_WIDTH<2||INDEX_WIDTH<$clog2(TOTAL_WORDS+1)||TIMEOUT<2||
             BURST_WORDS>MAX_ADDR+1) $fatal(1,"invalid feeder geometry");
endmodule
