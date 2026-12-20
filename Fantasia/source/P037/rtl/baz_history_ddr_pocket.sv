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

 // One explicitly muxed address per READ and WRITE port, per lane.
 // The original draw/read and writeback reads, plus two write sites
 // per lane, caused Quartus 17 to reject BRAM inference. RAM output
 // selection and forwarding are OUTSIDE the inferable RAM processes.
 logic [5:0] ram_raddr,ram_waddr;
 logic ram_ren,draw_read,fill_write,prep_read;
 logic [3:0] lane_we;
 logic [3:0] valid_rd;
 logic [9:0] lane_q[0:3];
 logic [3:0] prep_valid_q;
 logic read_is_draw;
 logic [1:0] draw_lane_q;
 logic draw_forward_q;
 logic [9:0] draw_forward_data_q;
 logic [9:0] draw_q,pix_hold;
 logic [63:0] commit_q,wr_hold;
 logic line_nonempty,restored,dirty;
 logic pix_vq;
 assign ready=st==DRAW;
 assign mem_rd=st==RD_REQ;
 assign mem_wr=st==WR_REQ;
 assign mem_count=mem_rd ? 8'd64:8'd1;
 assign mem_addr=BASE_WORD+{14'd0,key,((st==RD_REQ)?6'd0:cursor)};
 assign draw_read=st==DRAW;
 assign prep_read=!reset && st==WR_PREP;
 assign fill_write=!reset && st==RD_WAIT && mem_rvalid;
 assign ram_ren=draw_read || prep_read;
 assign ram_raddr=draw_read ? pix_rx[7:2] : cursor;
 assign ram_waddr=fill_write ? cursor : pix_wx[7:2];
 // The four small banks independently support single-pixel writes
 // or a four-pixel restore on one cycle.
 genvar g;
 generate for(g=0;g<4;g=g+1)begin : ram_lane
   (* ramstyle="M10K, no_rw_check" *) logic [9:0] data[0:63];
   logic [63:0] valid_bits;
   wire [9:0] write_data=fill_write ? mem_rdata[g*16+:10] : pix_wdata;
   assign lane_we[g]=fill_write || (draw_read && pix_we && pix_wx[1:0]==g[1:0]);
   // SDPRAM: precisely one write address, one synchronous read address,
   // independent write and read enables, no reset of data or RAM output.
   always @(posedge clk) begin
     if(lane_we[g]) data[ram_waddr]<=write_data;
     if(ram_ren) lane_q[g]<=data[ram_raddr];
   end
   // Per-line validity clears on begin/reset. Data need not be cleared.
   // Separate shallow vectors reduce the original 256-bit dynamic
   // indexed-mask write network without adding a read latency.
   always @(posedge clk) begin
     if(reset || (st==IDLE && begin_line)) valid_bits<=0;
     else if(lane_we[g]) valid_bits[ram_waddr]<=fill_write ? mem_rdata[g*16+10] : 1'b1;
   end
   assign valid_rd[g]=valid_bits[ram_raddr];
 end endgenerate
 // Preserve original one-cycle pixel read / write-through semantics and
 // hold both pixel and transport outputs exactly when their read kind
 // changes. WR_PREP remains a single cycle, as before.
 assign draw_q=draw_forward_q ? draw_forward_data_q : lane_q[draw_lane_q];
 assign commit_q={{5{1'b0}},prep_valid_q[3],(prep_valid_q[3]?lane_q[3]:10'd0),
                  {5{1'b0}},prep_valid_q[2],(prep_valid_q[2]?lane_q[2]:10'd0),
                  {5{1'b0}},prep_valid_q[1],(prep_valid_q[1]?lane_q[1]:10'd0),
                  {5{1'b0}},prep_valid_q[0],(prep_valid_q[0]?lane_q[0]:10'd0)};
 assign pix_rdata=read_is_draw ? draw_q : pix_hold;
 assign mem_wdata=read_is_draw ? wr_hold : commit_q;
 assign pix_rvalid=pix_vq;
 always @(posedge clk) begin
   if(draw_read) begin
     if(!read_is_draw) wr_hold<=commit_q;
     read_is_draw<=1'b1;
     draw_lane_q<=pix_rx[1:0];
     draw_forward_q<=pix_we && pix_rx==pix_wx;
     draw_forward_data_q<=pix_wdata;
   end else if(prep_read) begin
     if(read_is_draw) pix_hold<=draw_q;
     read_is_draw<=1'b0;
     prep_valid_q<=valid_rd;
   end
 end
 always_ff @(posedge clk) begin
   if(st==DRAW) begin
     pix_vq<=valid_rd[pix_rx[1:0]];
     if(pix_we)begin
       line_nonempty<=1'b1;dirty<=1'b1;
       if(pix_rx==pix_wx)pix_vq<=1'b1;
     end
   end
   committed<=0;
   if(reset)begin st<=IDLE;key<=0;cursor<=0;pix_vq<=0;line_nonempty<=0;restored<=0;dirty<=0;committed_valid<=0;end
   else case(st)
    IDLE:if(begin_line)begin
      key<={begin_bank,begin_y};cursor<=0;line_nonempty<=0;restored<=begin_keep;dirty<=0;
      st<=begin_keep?RD_REQ:DRAW;
    end
    RD_REQ:if(!mem_busy)st<=RD_WAIT;
    RD_WAIT:if(mem_rvalid)begin
      if(mem_rdata[58]||mem_rdata[42]||mem_rdata[26]||mem_rdata[10])line_nonempty<=1;
      if(cursor==63)st<=DRAW;else cursor<=cursor+1'b1;
    end
    DRAW:if(commit)begin
       if(cancel_commit)begin
         committed<=1;committed_valid<=0;st<=IDLE;
       end else
       if((!line_nonempty&&!pix_we)||(restored&&!dirty&&!pix_we))begin
         committed<=1;committed_valid<=line_nonempty;st<=IDLE;
       end else begin cursor<=0;st<=WR_PREP;end
     end
    WR_PREP:st<=WR_REQ;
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
