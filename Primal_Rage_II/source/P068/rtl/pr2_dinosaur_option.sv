// BAZSET PR2 v0.36a tested runtime option, not a modified ROM.
// Zero-valued disable register means ON; require verified revision and active game.
// One poll per vblank; status guards precede four word checks; only write changes.
// Input dma_idle and frame_tick are source clock-domain signals.
`default_nettype none
module pr2_dinosaur_option(
 input wire clk,rst,core_release,revision_verified,disable_dinosaurs,
 input wire frame_tick,dma_idle,
 output wire mem_req,mem_rnw,output wire [26:0] mem_addr,
 output wire [31:0] mem_din,output wire [3:0] mem_be,
 input wire mem_ack,input wire [31:0] mem_dout
);
 localparam [3:0] IDLE=0,STATE_REQ=1,STATE_ACK=2,MARK_REQ=3,MARK_ACK=4,
                  FLAG_REQ=5,FLAG_ACK=6,WRITE_REQ=7,WRITE_ACK=8;
 reg [3:0] state;
 reg [1:0] word_index;
 reg aborted;
 wire enabled=core_release && revision_verified && !disable_dinosaurs;
 wire safe=enabled && !aborted;
 wire issue_ok=safe && dma_idle;
 wire flag_value_known=mem_dout[7:0]<=2 && mem_dout[15:8]<=2 &&
                       mem_dout[23:16]<=2 && mem_dout[31:24]<=2;
 assign mem_req=!rst && issue_ok && (state==STATE_REQ || state==MARK_REQ ||
                     state==FLAG_REQ || state==WRITE_REQ);
 assign mem_rnw=state!=WRITE_REQ && state!=WRITE_ACK;
 assign mem_addr=(state==STATE_REQ || state==STATE_ACK)?27'h007e8c4:
                 (state==MARK_REQ || state==MARK_ACK)?27'h008137c:
                 27'h007e8e8+{23'b0,word_index,2'b0};
 assign mem_din=32'h02020202;
 assign mem_be=4'hf;
 task automatic advance;
 begin
  if(word_index==3) state<=IDLE;
  else begin word_index<=word_index+1'b1;state<=FLAG_REQ;end
 end
 endtask
 always @(posedge clk) begin
  if(rst || !core_release) begin state<=IDLE;word_index<=0;aborted<=0;end
  else begin
   if(state==IDLE)aborted<=0;
   else if(!enabled || !dma_idle)aborted<=1;
   case(state)
   IDLE: if(frame_tick && issue_ok) begin word_index<=0;state<=STATE_REQ;end
   STATE_REQ: if(!safe) state<=IDLE;else if(issue_ok) state<=STATE_ACK;
   STATE_ACK: if(mem_ack) begin
    if(safe && mem_dout==32'd1) state<=MARK_REQ;else state<=IDLE;
   end
   MARK_REQ: if(!safe) state<=IDLE;else if(issue_ok) state<=MARK_ACK;
   MARK_ACK: if(mem_ack) begin
    if(safe && mem_dout==32'd1) state<=FLAG_REQ;else state<=IDLE;
   end
   FLAG_REQ: if(!safe || !dma_idle) state<=IDLE;else state<=FLAG_ACK;
   FLAG_ACK: if(mem_ack) begin
    if(!safe || !dma_idle || !flag_value_known) state<=IDLE;
    else if(mem_dout==32'h02020202) advance();
    else state<=WRITE_REQ;
   end
   WRITE_REQ: if(!safe || !dma_idle) state<=IDLE;else state<=WRITE_ACK;
   WRITE_ACK: if(mem_ack) begin if(safe && dma_idle) advance();else state<=IDLE;end
   default: state<=IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
