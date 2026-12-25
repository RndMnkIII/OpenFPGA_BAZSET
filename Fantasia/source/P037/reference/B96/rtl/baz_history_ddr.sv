// EXPRO-02 sprite-history line cache. Two persistent frame banks in DDR,
// with 4 pixels per 64-bit word. The 256-bit mask prevents stale transparent
// data; only one working line resides in this memory. Read burst = 64 words,
// writes are individual beats so rotation can always interleave safely.
module baz_history_line_sparse(
 input logic clk,reset,
 input logic begin_line,begin_bank,begin_keep,input logic [7:0] begin_y,
 output logic ready,committed,committed_valid,
 input logic pix_we,input logic [7:0] pix_wx,input logic [9:0] pix_wdata,
 input logic [7:0] pix_rx,output logic [9:0] pix_rdata,output logic pix_rvalid,
 input logic commit,cancel_commit,
 output logic mem_rd,mem_wr,output logic [28:0] mem_addr,
 output logic [7:0] mem_count,output logic [63:0] mem_wdata,
 input logic mem_busy,mem_rvalid,input logic [63:0] mem_rdata
);
 localparam logic [28:0] BASE_WORD=29'h04c00000;
 typedef enum logic [2:0] {IDLE,RD_REQ,RD_WAIT,DRAW,WR_PREP,WR_REQ} st_t;
 st_t st;
 logic [8:0] key;
 logic [5:0] cursor;
 (* ramstyle="M10K, no_rw_check" *) logic [9:0] lane0[0:63],lane1[0:63],lane2[0:63],lane3[0:63];
 logic [255:0] valid_mask;
 logic line_nonempty,restored,dirty;
 logic [9:0] pix_q;
 logic pix_vq;
 logic [63:0] wr_q;
 assign ready=st==DRAW;
 assign mem_rd=st==RD_REQ;
 assign mem_wr=st==WR_REQ;
 assign mem_count=mem_rd ? 8'd64:8'd1;
 assign mem_addr=BASE_WORD+{14'd0,key,((st==RD_REQ)?6'd0:cursor)};
 assign mem_wdata=wr_q;
 assign pix_rdata=pix_q;assign pix_rvalid=pix_vq;
 always_ff @(posedge clk) begin
   // A regular synchronous read is available on every draw cycle.
   if(st==DRAW) begin
     case(pix_rx[1:0])
       0:pix_q<=lane0[pix_rx[7:2]];
       1:pix_q<=lane1[pix_rx[7:2]];
       2:pix_q<=lane2[pix_rx[7:2]];
       3:pix_q<=lane3[pix_rx[7:2]];
     endcase
     pix_vq<=valid_mask[pix_rx];
     if(pix_we)begin
       case(pix_wx[1:0])
         0:lane0[pix_wx[7:2]]<=pix_wdata;
         1:lane1[pix_wx[7:2]]<=pix_wdata;
         2:lane2[pix_wx[7:2]]<=pix_wdata;
         3:lane3[pix_wx[7:2]]<=pix_wdata;
       endcase
       valid_mask[pix_wx]<=1'b1;line_nonempty<=1'b1;dirty<=1'b1;
       if(pix_rx==pix_wx)begin pix_q<=pix_wdata;pix_vq<=1'b1;end
     end
   end
   committed<=0;
   if(reset)begin st<=IDLE;key<=0;cursor<=0;valid_mask<=0;pix_vq<=0;line_nonempty<=0;restored<=0;dirty<=0;committed_valid<=0;end
   else case(st)
    IDLE:if(begin_line)begin
      key<={begin_bank,begin_y};cursor<=0;valid_mask<=0;line_nonempty<=0;restored<=begin_keep;dirty<=0;
      st<=begin_keep?RD_REQ:DRAW;
    end
    RD_REQ:if(!mem_busy)st<=RD_WAIT;
    RD_WAIT:if(mem_rvalid)begin
      lane0[cursor]<=mem_rdata[9:0];lane1[cursor]<=mem_rdata[25:16];
      lane2[cursor]<=mem_rdata[41:32];lane3[cursor]<=mem_rdata[57:48];
      valid_mask[{cursor,2'b00}+:4]<={mem_rdata[58],mem_rdata[42],mem_rdata[26],mem_rdata[10]};
       if(mem_rdata[58]||mem_rdata[42]||mem_rdata[26]||mem_rdata[10])line_nonempty<=1;
      if(cursor==63)st<=DRAW;else cursor<=cursor+1'b1;
    end
    DRAW:if(commit)begin
       // Abandon obsolete work before any write can escape. Reads already
       // in progress are drained normally; WR_REQ already started also
       // drains normally and its caller invalidates that physical row.
       if(cancel_commit)begin
         committed<=1;committed_valid<=0;st<=IDLE;
       end else
       // A logical empty line has no valid external pixels; caller clears its
       // per-bank validity tag rather than writing 64 zero-valued beats.
       // A kept, unmodified line retains exactly its existing DDR contents.
       if((!line_nonempty&&!pix_we)||(restored&&!dirty&&!pix_we))begin
         committed<=1;committed_valid<=line_nonempty;st<=IDLE;
       end else begin cursor<=0;st<=WR_PREP;end
     end
    WR_PREP:begin
      wr_q<={{5{1'b0}},valid_mask[{cursor,2'b11}],(valid_mask[{cursor,2'b11}]?lane3[cursor]:10'd0),
             {5{1'b0}},valid_mask[{cursor,2'b10}],(valid_mask[{cursor,2'b10}]?lane2[cursor]:10'd0),
             {5{1'b0}},valid_mask[{cursor,2'b01}],(valid_mask[{cursor,2'b01}]?lane1[cursor]:10'd0),
             {5{1'b0}},valid_mask[{cursor,2'b00}],(valid_mask[{cursor,2'b00}]?lane0[cursor]:10'd0)};
      st<=WR_REQ;
    end
    WR_REQ:if(!mem_busy)begin
      if(cursor==63)begin committed<=1;committed_valid<=line_nonempty;st<=IDLE;end
      else begin cursor<=cursor+1'b1;st<=WR_PREP;end
    end
    default:st<=IDLE;
   endcase
 end
endmodule


module baz_history_arb(
 input logic clk,power_reset,
 input logic rot_wr,input logic [28:0] rot_addr,input logic [63:0] rot_data,input logic [7:0] rot_be,
 output logic rot_busy, rot_pending,
 input logic hist_rd,hist_wr,input logic [28:0] hist_addr,input logic [63:0] hist_data,input logic [7:0] hist_count,
 output logic hist_busy, output logic hist_rvalid,
 output logic ddr_rd,ddr_wr,output logic [28:0] ddr_addr,output logic [63:0] ddr_data,output logic [7:0] ddr_be,ddr_count,
 input logic ddr_busy,ddr_rvalid
);
 logic pending,kind_read,prefer_hist,owner_rot;
  assign rot_pending=pending&&owner_rot;
 logic [7:0] outstanding;
 wire hreq=hist_wr || (hist_rd && outstanding==0 && !(pending&&kind_read));
 wire choose_hist=hreq&&(!rot_wr||prefer_hist);
 wire take=(!pending||!ddr_busy)&&(rot_wr||hreq);
 wire accept=pending&&!ddr_busy;
 assign rot_busy=!(take&&!choose_hist);
 assign hist_busy=!(take&&choose_hist);
 assign ddr_rd=pending&&kind_read;
 assign ddr_wr=pending&&!kind_read;
 assign hist_rvalid=ddr_rvalid&&(outstanding!=0);
 always_ff @(posedge clk)begin
  if(power_reset)begin
   pending<=0;kind_read<=0;prefer_hist<=1;outstanding<=0;owner_rot<=0;
   ddr_addr<=0;ddr_data<=0;ddr_be<=0;ddr_count<=1;
  end else begin
   if(accept&&kind_read)outstanding<=ddr_count;
   else if(hist_rvalid)outstanding<=outstanding-1'b1;
   if(take)begin
    pending<=1;kind_read<=choose_hist&&hist_rd;prefer_hist<=!choose_hist;owner_rot<=!choose_hist;
    ddr_addr<=choose_hist?hist_addr:rot_addr;
    ddr_data<=choose_hist?hist_data:rot_data;
    ddr_be<=choose_hist?8'hff:rot_be;
    ddr_count<=choose_hist?hist_count:8'd1;
   end else if(accept)pending<=0;
  end
 end
endmodule
