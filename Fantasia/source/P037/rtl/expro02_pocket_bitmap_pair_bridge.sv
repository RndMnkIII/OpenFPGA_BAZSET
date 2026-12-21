// SPDX-License-Identifier: GPL-3.0-only
// BAZSET EXPRO02 Pocket: 32-bit pixel pair to PSRAM0 16-bit words.
// Pair address p -> FG @ 2*p, BG @ 2*p+1. Skip disabled write lanes.
// Ordered backend: one response per accepted PHY word, response later.
module expro02_pocket_bitmap_pair_bridge(
 input logic clk,reset,
 input logic req,wr,input logic [15:0] addr,
 input logic [31:0] wdata,input logic [3:0] be,
 output logic ready,rsp,output logic [31:0] rdata,
 output logic phy_req,phy_wr,output logic [16:0] phy_addr,
 output logic [15:0] phy_wdata,output logic [1:0] phy_be,
 input logic phy_ready,phy_rsp,input logic [15:0] phy_rdata
);
 typedef enum logic [1:0] {IDLE,ISSUE,WAIT_RSP} st_t;
 st_t st;
 logic write_q,bank;
 logic [15:0] address_q,low_q;
 logic [31:0] data_q;logic [3:0] mask_q;
 assign ready=(st==IDLE)&&!reset;
 // Bypass idle dispatch and chain the second halfword on the first
 // completion edge if the PHY is ready. Commands and mask remain stable.
 wire opening=(st==IDLE)&&req&&!reset&&(!wr||be!=0);
 wire opening_bank=wr&&be[1:0]==0;
 wire chaining=(st==WAIT_RSP)&&phy_rsp&&!bank&&(!write_q||mask_q[3:2]!=0);
 assign phy_req=(st==ISSUE)||opening||chaining;
 assign phy_wr=opening?wr:write_q;
 assign phy_addr=opening?{addr,opening_bank}:{address_q,(chaining?1'b1:bank)};
 assign phy_wdata=opening?(opening_bank?wdata[31:16]:wdata[15:0]):((chaining||bank)?data_q[31:16]:data_q[15:0]);
 assign phy_be=opening?(wr?(opening_bank?be[3:2]:be[1:0]):2'b11):
                       (write_q?((chaining||bank)?mask_q[3:2]:mask_q[1:0]):2'b11);
 always_ff @(posedge clk)begin
  rsp<=0;
  if(reset)begin st<=IDLE;write_q<=0;bank<=0;address_q<=0;low_q<=0;data_q<=0;mask_q<=0;rdata<=0;end
  else case(st)
   IDLE:if(req)begin
    write_q<=wr;address_q<=addr;data_q<=wdata;mask_q<=be;low_q<=0;
    bank<=wr&&be[1:0]==0;
    if(wr&&be==0)begin rsp<=1;rdata<=0;end
    else st<=phy_ready?WAIT_RSP:ISSUE;
   end
   ISSUE:if(phy_ready)st<=WAIT_RSP;
   WAIT_RSP:if(phy_rsp)begin
    if(!bank&&(!write_q||mask_q[3:2]!=0))begin
     low_q<=phy_rdata;bank<=1;st<=phy_ready?WAIT_RSP:ISSUE;
    end else begin
     rdata<=write_q?32'b0:{phy_rdata,low_q};rsp<=1;st<=IDLE;
    end
   end
   default:st<=IDLE;
  endcase
 end
endmodule
