// SPDX-License-Identifier: BSD-3-Clause
// One outstanding transaction CDC for a fast SDRAM transport.
// Request and reply payloads are held stable for the respective toggle
// synchronizers. Write completion is returned only after backend commit.
module licensed_upl_pocket_mem_cdc(
 input wire board_clk,mem_clk,reset_n,
 input wire read_req,write_req,
 output wire read_ready,write_ready,
 input wire [21:0] read_addr,write_addr,
 input wire [31:0] write_data,
 output reg read_valid,
 output reg [31:0] read_data,
 output wire cmd_valid,cmd_write,
 output wire [21:0] cmd_addr,
 output wire [31:0] cmd_data,
 input wire cmd_ready,resp_valid,
 input wire [31:0] resp_data
);
 localparam B_IDLE=0,B_READ=1,B_WRITE=2;
 localparam M_IDLE=0,M_CMD=1,M_RESP=2;
 (* async_reg="true" *) reg [1:0] board_reset_sync=0;
 always @(posedge board_clk or negedge reset_n)
  if(!reset_n)board_reset_sync<=0;else board_reset_sync<={board_reset_sync[0],1'b1};
 wire board_reset_n=board_reset_sync[1];
 reg [1:0] bs,ms;
 reg req_toggle,reply_toggle;
 (* async_reg="true" *) reg [1:0] req_sync,reply_sync;
 reg req_write,mem_write;
 reg [21:0] req_addr,mem_addr;
 reg [31:0] req_data,reply_data,mem_data;
 assign read_ready=board_reset_n&&bs==B_IDLE&&!write_req;
 assign write_ready=bs==B_WRITE&&reply_sync[1]==req_toggle;
 assign cmd_valid=ms==M_CMD;
 assign cmd_write=mem_write;
 assign cmd_addr=mem_addr;
 assign cmd_data=mem_data;
 always @(posedge board_clk or negedge board_reset_n)begin
  if(!board_reset_n)begin bs<=B_IDLE;req_toggle<=0;reply_sync<=0;req_write<=0;req_addr<=0;req_data<=0;read_valid<=0;read_data<=0;end
  else begin
   reply_sync<={reply_sync[0],reply_toggle};read_valid<=0;
   case(bs)
    B_IDLE:if(write_req||read_req)begin req_toggle<=!req_toggle;req_write<=write_req;
     req_addr<=write_req?write_addr:read_addr;req_data<=write_data;bs<=write_req?B_WRITE:B_READ;end
    B_READ:if(reply_sync[1]==req_toggle)begin read_data<=reply_data;read_valid<=1;bs<=B_IDLE;end
    B_WRITE:if(write_ready)bs<=B_IDLE;
    default:bs<=B_IDLE;
   endcase
  end
 end
 always @(posedge mem_clk or negedge reset_n)begin
  if(!reset_n)begin ms<=M_IDLE;req_sync<=0;reply_toggle<=0;reply_data<=0;mem_write<=0;mem_addr<=0;mem_data<=0;end
  else begin
   req_sync<={req_sync[0],req_toggle};
   case(ms)
    M_IDLE:if(req_sync[1]!=reply_toggle)begin mem_write<=req_write;mem_addr<=req_addr;mem_data<=req_data;ms<=M_CMD;end
    M_CMD:if(cmd_ready)ms<=M_RESP;
    M_RESP:if(resp_valid)begin reply_data<=resp_data;reply_toggle<=req_sync[1];ms<=M_IDLE;end
    default:ms<=M_IDLE;
   endcase
  end
 end
endmodule

