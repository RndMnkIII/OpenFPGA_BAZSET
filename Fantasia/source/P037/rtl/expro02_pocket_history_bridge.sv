// SPDX-License-Identifier: GPL-3.0-only
// BAZSET EXPRO02 Pocket platform adapter. No game data.
// Maps the B96 logical 64-bit sprite history aperture to 16-bit PSRAM words.
// The PHY is a separate ordered request/response interface: each request
// accepted with phy_ready receives one later phy_rsp (including writes).
module expro02_pocket_history_bridge(
 input logic clk,reset,
 input logic hist_rd,hist_wr,
 input logic [28:0] hist_addr,
 input logic [7:0] hist_count,
 input logic [63:0] hist_wdata,
 output logic hist_busy,hist_rvalid,
 output logic [63:0] hist_rdata,
 output logic phy_req,phy_write,
 output logic [16:0] phy_addr,
 output logic [15:0] phy_wdata,
 input logic phy_ready,phy_rsp,
 input logic [15:0] phy_rdata,
 output logic fault
);
 localparam logic [28:0] BASE=29'h04c00000;
 localparam logic [29:0] END_EXCL={1'b0,BASE}+30'd32768;
 typedef enum logic [1:0] {IDLE,ISSUE,WAIT_RSP,FAILED} st_t;
 st_t st;
 logic wr;
 logic [14:0] word_index;
 logic [7:0] remaining;
 logic [1:0] lane;
 logic [63:0] wbuf,rbuf;
 wire [29:0] requested_end={1'b0,hist_addr}+{22'd0,hist_count};
 assign hist_busy=(st!=IDLE);
 assign phy_req=(st==ISSUE);
 assign phy_write=wr;
 assign phy_addr={word_index,lane};
 assign phy_wdata=wbuf[16*lane+:16];
 always_ff @(posedge clk) begin
  hist_rvalid<=0;
  if(reset) begin
   st<=IDLE; wr<=0; word_index<=0; remaining<=0; lane<=0; wbuf<=0;rbuf<=0;hist_rdata<=0;fault<=0;
  end else case(st)
   IDLE:if(hist_rd||hist_wr) begin
    if((hist_rd&&hist_wr)||hist_count==0||hist_count>64||
       (hist_wr&&hist_count!=1)||hist_addr<BASE||requested_end>END_EXCL)begin
     st<=FAILED;fault<=1;
    end else begin
     wr<=hist_wr;word_index<=hist_addr[14:0];remaining<=hist_count;lane<=0;wbuf<=hist_wdata;rbuf<=0;st<=ISSUE;
    end
   end
   ISSUE:if(phy_ready)st<=WAIT_RSP;
   WAIT_RSP:if(phy_rsp)begin
    if(!wr)rbuf[16*lane+:16]<=phy_rdata;
    if(lane==3)begin
     if(!wr)begin hist_rdata<={phy_rdata,rbuf[47:0]};hist_rvalid<=1;end
     if(remaining==1)st<=IDLE;
     else begin word_index<=word_index+1'b1;remaining<=remaining-1'b1;lane<=0;st<=ISSUE;end
    end else begin lane<=lane+1'b1;st<=ISSUE;end
   end
   FAILED:st<=FAILED;
   default:begin st<=FAILED;fault<=1;end
  endcase
 end
endmodule
