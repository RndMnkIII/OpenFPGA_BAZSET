// SPDX-License-Identifier: GPL-3.0-only
// Isolated P005 study: 4-word staging queue overlaps an immutable 4-word PHY payload.
// Accept one contiguous write per caller offer; fence reads/drain behind both queues.
module expro02_pocket_psram_history_bridge(
 input logic clk,reset,hist_rd,hist_wr,
 input logic [28:0] hist_addr,input logic [7:0] hist_count,
 input logic [63:0] hist_wdata,output logic hist_busy,hist_rvalid,
 output logic [63:0] hist_rdata,
 output logic phy_req,phy_write,output logic [16:0] phy_addr,
 output logic [7:0] phy_count,output logic [15:0] phy_wdata,
 output logic [255:0] phy_burst_wdata,
 input logic phy_ready,phy_rsp,input logic [15:0] phy_rdata,
 output logic fault,output logic history_drained,
 // Observation-side predicted busy, based on caller intent before the raw gate.
 // No functional admission, flush or PHY path consumes these preview ports.
 input logic guest_hist_rd,guest_hist_wr,output logic guest_hist_busy
);
 localparam logic [28:0] BASE=29'h04c00000;
 localparam logic [29:0] END_EXCL={1'b0,BASE}+30'd32768;
 typedef enum logic [2:0] {IDLE,W_ISSUE,W_WAIT,R_ISSUE,R_STREAM,FAILED} st_t;
 st_t st;
 logic [14:0] word_idx;
 logic [7:0] remaining;
 logic [5:0] chunk;
 logic [1:0] lane;
 logic [14:0] collect_idx;
 logic [2:0] wcount, tx_count;
 logic [1:0] gap_age;
 logic [255:0] wbuf,tx_buf;
 logic [47:0] rbuf;
 wire [29:0] requested_end={1'b0,hist_addr}+{22'd0,hist_count};
 wire valid_addr=hist_addr>=BASE&&requested_end<=END_EXCL;
 wire valid_req=!(hist_rd&&hist_wr)&&valid_addr&&hist_count!=0&&hist_count<=64&&(!hist_wr||hist_count==1);
 wire [15:0] next_write_idx={1'b0,collect_idx}+{13'd0,wcount};
 wire coalesce=wcount==0||(wcount<4&&next_write_idx<16'd32768&&hist_addr[14:0]==next_write_idx[14:0]);
 wire writing_state=st==W_ISSUE||st==W_WAIT;
 wire can_append=(st==IDLE||writing_state)&&hist_wr&&!hist_rd&&valid_req&&coalesce;
 wire guest_valid_req=!(guest_hist_rd&&guest_hist_wr)&&valid_addr&&hist_count!=0&&hist_count<=64&&(!guest_hist_wr||hist_count==1);
 wire guest_can_append=(st==IDLE||writing_state)&&guest_hist_wr&&!guest_hist_rd&&guest_valid_req&&coalesce;
 wire take_write=hist_wr&&valid_req&&!hist_busy;
 wire flush_collect=st==IDLE&&wcount!=0&&!take_write&&(wcount==4||gap_age==2||hist_rd||hist_wr);
 function automatic [5:0] take_words(input logic [7:0] n);
  take_words=n>32?6'd32:n[5:0];
 endfunction
 // A low busy with WR is an acceptance event, NOT an idle/drained indication.
 // Without an offered request, busy drops only after BOTH payloads have drained.
 assign hist_busy=!((st==IDLE&&wcount==0)||can_append);
 // The caller sees the same coalescing readiness under normal run, without
 // feeding the raw outgoing safety mask back into synchronous guest D logic.
 assign guest_hist_busy=!((st==IDLE&&wcount==0)||guest_can_append);
 // Status-only drain is independent of the current caller offer/accept path.
 assign history_drained=(st==IDLE&&wcount==0);
 assign phy_req=(st==W_ISSUE)||(st==R_ISSUE);
 assign phy_write=writing_state;
 assign phy_addr={word_idx,2'b00};
 assign phy_count=phy_write?{3'd0,tx_count,2'b00}:{chunk,2'b00};
 assign phy_wdata=tx_buf[15:0];
 // Stable for full physical command, independently from new accepted requests.
 assign phy_burst_wdata=tx_buf;
 // Intentionally hold tx_buf through fabric-only reset. A healthy PS1 PHY
 // may still stream this accepted command when another controller loses
 // memory_ready. The session blocks new game requests and invalidates history,
 // but the already-issued payload must not change. No command consumes tx_buf
 // before the first flush_collect populates it. Full board reset aborts PHY.
 always_ff @(posedge clk)begin
  hist_rvalid<=0;
  if(reset)begin st<=IDLE;fault<=0;word_idx<=0;remaining<=0;chunk<=0;lane<=0;collect_idx<=0;wcount<=0;tx_count<=0;gap_age<=0;wbuf<=0;rbuf<=0;hist_rdata<=0;end
  else begin
   if(take_write)begin
    if(wcount==0)collect_idx<=hist_addr[14:0];
    case(wcount)
     0:wbuf[63:0]<=hist_wdata;
     1:wbuf[127:64]<=hist_wdata;
     2:wbuf[191:128]<=hist_wdata;
     3:wbuf[255:192]<=hist_wdata;
     default:;
    endcase
    gap_age<=0;wcount<=wcount+1'b1;
   end else if(flush_collect)begin
    wcount<=0;gap_age<=0;tx_buf<=wbuf;tx_count<=wcount;word_idx<=collect_idx;
   end else if(wcount!=0&&gap_age!=2)gap_age<=gap_age+1'b1;
   case(st)
    IDLE:begin
     if(flush_collect)st<=W_ISSUE;
     else if(wcount==0&&(hist_rd||hist_wr))begin
      if(!valid_req)begin st<=FAILED;fault<=1;end
      else if(hist_rd)begin word_idx<=hist_addr[14:0];remaining<=hist_count;chunk<=take_words(hist_count);lane<=0;st<=R_ISSUE;end
     end
    end
    W_ISSUE:if(phy_ready)st<=W_WAIT;
    W_WAIT:if(phy_rsp)st<=IDLE;
    R_ISSUE:if(phy_ready)st<=R_STREAM;
    R_STREAM:if(phy_rsp)begin
     case(lane)
      0:rbuf[15:0]<=phy_rdata;
      1:rbuf[31:16]<=phy_rdata;
      2:rbuf[47:32]<=phy_rdata;
      default:;
     endcase
     if(lane==3)begin
      hist_rdata<={phy_rdata,rbuf};hist_rvalid<=1;lane<=0;
      if(remaining==1)st<=IDLE;
      else begin
       word_idx<=word_idx+1'b1;remaining<=remaining-1'b1;
       if(chunk==1)begin chunk<=take_words(remaining-1'b1);st<=R_ISSUE;end
       else chunk<=chunk-1'b1;
      end
     end else lane<=lane+1'b1;
    end
    FAILED:st<=FAILED;
    default:begin st<=FAILED;fault<=1;end
   endcase
  end
 end
endmodule


