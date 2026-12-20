// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02 Pocket bitmap burst adapter: logical 32-bit {BG,FG} pixel pairs
// to a PSRAM0 16-bit burst endpoint. Physical PHY must return ordered beats.
// Read count 1..8 pairs; writes are exactly one masked plane (CPU bus).
module expro02_pocket_bitmap_burst_bridge(
 input logic clk,reset,
 input logic req,wr,input logic [15:0] addr,input logic [4:0] count,
 input logic [31:0] wdata,input logic [3:0] be,
 output logic ready,rsp,output logic [31:0] rdata,
 output logic phy_req,phy_wr,output logic [16:0] phy_addr,
 output logic [4:0] phy_count,output logic [15:0] phy_wdata,
 output logic [1:0] phy_be,
 input logic phy_ready,phy_rsp,input logic [15:0] phy_rdata,
 output logic fault
);
 typedef enum logic [1:0] {IDLE,ISSUE,STREAM,FAILED} st_t;
 st_t st;
 logic [4:0] remain_pairs;logic half;
 logic [15:0] low_q;
 wire upper=(be[1:0]==0);
 wire [16:0] finish_address={1'b0,addr}+{12'd0,count};
 assign ready=(st==IDLE)&&!reset;
 assign phy_req=(st==ISSUE);
 always_ff @(posedge clk)begin
  rsp<=0;
  if(reset)begin st<=IDLE;fault<=0;rdata<=0;remain_pairs<=0;half<=0;low_q<=0;
   phy_wr<=0;phy_addr<=0;phy_count<=0;phy_wdata<=0;phy_be<=0;
  end else case(st)
   IDLE:if(req)begin
    if(count==0||count>8||finish_address>17'd65536||
       (wr&&(count!=1||((be[1:0]!=0)&&(be[3:2]!=0)))))begin st<=FAILED;fault<=1;end
    else if(wr&&be==0)begin rsp<=1;rdata<=0;end
    else begin
     remain_pairs<=count;half<=0;phy_wr<=wr;
     phy_addr<={addr,(wr&&upper)};phy_count<=wr?5'd1:{count[3:0],1'b0};
     phy_wdata<=upper?wdata[31:16]:wdata[15:0];
     phy_be<=wr?(upper?be[3:2]:be[1:0]):2'b11;
     st<=ISSUE;
    end
   end
   ISSUE:if(phy_ready)st<=STREAM;
   STREAM:if(phy_rsp)begin
    if(phy_wr)begin rsp<=1;rdata<=0;st<=IDLE;end
    else if(!half)begin low_q<=phy_rdata;half<=1;end
    else begin
     half<=0;rdata<={phy_rdata,low_q};rsp<=1;
     if(remain_pairs==1)st<=IDLE;
     else remain_pairs<=remain_pairs-1;
    end
   end
   FAILED:st<=FAILED;
   default:begin st<=FAILED;fault<=1;end
  endcase
 end
endmodule
