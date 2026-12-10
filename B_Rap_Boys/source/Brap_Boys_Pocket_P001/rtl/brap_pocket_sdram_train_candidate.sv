// Selected P001 SDRAM training block; physical acceptance pending.
// All request, ACK and state signals use the 96MHz SDRAM controller clock.
// Train before file loading. Scratch words are outside the 0xF60000-byte asset.
module brap_pocket_sdram_train_candidate #(
 parameter integer ACK_TIMEOUT=4096,
 parameter integer SETTLE_CYCLES=8
)(
 input wire clk, reset, start,
 output reg wr_req, output reg [24:0] wr_addr,
 output reg [15:0] wr_data, output reg [1:0] wr_be,
 input wire wr_ack,
 output reg rd_req, output reg [24:0] rd_addr,
 input wire rd_ack,input wire [63:0] rd_data,
 output reg [1:0] capture_sel,
 output reg done,failed,
 output reg [3:0] passing_phases
);
 localparam integer TW=$clog2(ACK_TIMEOUT+1);
 localparam integer SW=$clog2(SETTLE_CYCLES+1);
 localparam [3:0] IDLE=0,WR_ISSUE=1,WR_ACK=2,WR_DROP=3,
  SELECT=4,SETTLE=5,RD_ISSUE=6,RD_ACK=7,RD_DROP=8,FINAL=9,FINISHED=10;
 reg [3:0] state,idx;
 reg masked;
 reg [1:0] bank,tap;
 reg candidate_ok;
 reg [TW-1:0] timer;
 reg [SW-1:0] settle;
 // 4 aligned bursts, one in each logical bank, all outside game ROM extent.
 function automatic [24:0] scratch(input [3:0] i);
  scratch={i[3:2],23'h7fff00}+{23'd0,i[1:0]};
 endfunction
 function automatic [15:0] pattern(input [3:0] i);
  pattern=16'ha53c^{i,~i,i,~i};
 endfunction
 function automatic [15:0] expected(input [3:0] i);
  reg [15:0] w;
  begin
   w=pattern(i);
   if(i[0]) expected={w[15:8],~w[7:0]};
   else expected={~w[15:8],w[7:0]};
  end
 endfunction
 wire [63:0] expected_burst={expected({bank,2'd3}),expected({bank,2'd2}),
                             expected({bank,2'd1}),expected({bank,2'd0})};
 task automatic fail;
  begin
   wr_req<=0;rd_req<=0;failed<=1;done<=0;passing_phases<=0;state<=FINISHED;
  end
 endtask
 always @(posedge clk) begin
  if(reset) begin
   state<=IDLE;idx<=0;masked<=0;bank<=0;tap<=0;candidate_ok<=0;
   timer<=0;settle<=0;wr_req<=0;wr_addr<=0;wr_data<=0;wr_be<=0;
   rd_req<=0;rd_addr<=0;capture_sel<=3;done<=0;failed<=0;passing_phases<=0;
  end else case(state)
   IDLE:if(start)begin idx<=0;masked<=0;state<=WR_ISSUE;end
   WR_ISSUE:if(wr_ack||rd_ack)fail();else begin
    wr_req<=1;wr_addr<=scratch(idx);wr_data<=masked?~pattern(idx):pattern(idx);
    wr_be<=masked?(idx[0]?2'b01:2'b10):2'b11;
    timer<=0;state<=WR_ACK;
   end
   WR_ACK:if(wr_ack)begin wr_req<=0;timer<=0;state<=WR_DROP;end
    else if(timer==TW'(ACK_TIMEOUT))fail();else timer<=timer+1'b1;
   WR_DROP:if(!wr_ack)begin
    if(idx==15)begin
     if(masked)begin tap<=0;state<=SELECT;end
     else begin idx<=0;masked<=1;state<=WR_ISSUE;end
    end else begin idx<=idx+1'b1;state<=WR_ISSUE;end
   end else if(timer==TW'(ACK_TIMEOUT))fail();else timer<=timer+1'b1;
   SELECT:begin
    capture_sel<=tap;bank<=0;candidate_ok<=1;settle<=0;state<=SETTLE;
   end
   SETTLE:if(settle==SW'(SETTLE_CYCLES-1))state<=RD_ISSUE;
    else settle<=settle+1'b1;
   RD_ISSUE:if(rd_ack||wr_ack)fail();else begin
    rd_req<=1;rd_addr<=scratch({bank,2'b00});timer<=0;state<=RD_ACK;
   end
   RD_ACK:if(rd_ack)begin
    if(rd_data!==expected_burst)candidate_ok<=0;
    rd_req<=0;timer<=0;state<=RD_DROP;
   end else if(timer==TW'(ACK_TIMEOUT))fail();else timer<=timer+1'b1;
   RD_DROP:if(!rd_ack)begin
    if(bank==3)begin
     if(candidate_ok)passing_phases[tap]<=1;
     if(tap==3)state<=FINAL;
     else begin tap<=tap+1'b1;state<=SELECT;end
    end else begin bank<=bank+1'b1;state<=RD_ISSUE;end
   end else if(timer==TW'(ACK_TIMEOUT))fail();else timer<=timer+1'b1;
   FINAL:begin
    // Nominal Pocket PHY has +2.5ns capture and another controller FF.
    // Prefer CL+3 if it passes; alternative phases must independently pass.
    if (passing_phases[3])begin capture_sel<=3;done<=1;state<=FINISHED;end
    else if(passing_phases[2])begin capture_sel<=2;done<=1;state<=FINISHED;end
    else if(passing_phases[0])begin capture_sel<=0;done<=1;state<=FINISHED;end
    else if(passing_phases[1])begin capture_sel<=1;done<=1;state<=FINISHED;end
    else fail();
   end
   FINISHED:begin wr_req<=0;rd_req<=0;end
   default:fail();
  endcase
 end
endmodule
