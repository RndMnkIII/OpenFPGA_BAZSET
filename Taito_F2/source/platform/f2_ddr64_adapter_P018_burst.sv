// P002 experiment: reuse a native 64-bit read / masked 16-bit write channel.
// Same-clock, toggle request/ack contract. One request in flight.
module f2_ddr64_adapter(
 input wire clk,reset,
 input wire [31:0] ddr_addr,
 input wire ddr_read,ddr_write,
 input wire [7:0] ddr_burstcnt,ddr_byteenable,
 input wire [63:0] ddr_wdata,
 output wire ddr_busy,
 output reg ddr_rdata_ready,
 output reg [63:0] ddr_rdata,
 output reg fault,
 output reg sdr_req,
 input wire sdr_ack,
 output reg [26:0] sdr_addr,
 output wire [63:0] sdr_din,
 output wire [7:0] sdr_be,
 output reg sdr_rnw,
 input wire [63:0] sdr_dout
);
 wire [24:0] translated;
 wire valid;
 pocket_ddr_window window(ddr_addr,ddr_burstcnt,translated,valid);
 localparam IDLE=0,ISSUE=1,WAIT_ACK=2,RETURN=3,WRITE_DONE=4;
 reg [2:0] state;
 reg [7:0] remain,mask;
 reg [63:0] data;
 reg [1:0] lane;
 assign sdr_din=data;
 assign sdr_be=mask;
 // RETURN allows the upstream consumer to observe valid data with !busy.
 assign ddr_busy=(state!=IDLE&&state!=RETURN&&state!=WRITE_DONE);
 always @(posedge clk) begin
  if(reset) begin
   state<=IDLE;sdr_req<=0;sdr_addr<=0;sdr_rnw<=1;remain<=0;
   mask<=0;data<=0;lane<=0;fault<=0;ddr_rdata<=0;ddr_rdata_ready<=0;
  end else begin
   ddr_rdata_ready<=0;
   case(state)
    IDLE: if(ddr_read||ddr_write) begin
     if(!valid||(ddr_read&&ddr_write)||(ddr_write&&ddr_burstcnt!=1)) fault<=1;
     else begin
      sdr_addr<={2'b0,translated};sdr_rnw<=ddr_read;
      remain<=ddr_burstcnt;data<=ddr_wdata;mask<=ddr_byteenable;lane<=0;state<=ISSUE;
     end
    end
    ISSUE: if(sdr_req==sdr_ack) begin
     if(!sdr_rnw && sdr_be==0)state<=WRITE_DONE;
     else begin sdr_req<=~sdr_req;state<=WAIT_ACK;end
    end
    WAIT_ACK: if(sdr_req==sdr_ack) begin
     if(sdr_rnw) begin
      ddr_rdata<=sdr_dout;ddr_rdata_ready<=1;state<=RETURN;
     end else state<=WRITE_DONE;
    end
    RETURN: if(remain==1)state<=IDLE;
    else begin remain<=remain-1'b1;sdr_addr<=sdr_addr+8;state<=ISSUE;end
    WRITE_DONE:state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
endmodule
