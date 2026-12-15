// Experimental source-domain BL4 cache + single-outstanding CDC.
// Only this transport writes backing memory while cached. External owners
// must quiesce source, then pulse flush_src (source-domain) before reuse.
// Common reset aborts both endpoints; cache invalidated on every reset.
// No speculative reads, write-through, 16-bit byte address, positive masks.
module baz_source_cache_transport #(
 parameter integer LINES=8192
)(
 input logic src_clk,dst_clk,rst,
 input logic src_req,src_write,
 input logic [23:0] src_addr,
 input logic [1:0] src_we,
 input logic [15:0] src_wdata,
 output logic src_ack,
 output logic [15:0] src_rdata,
 input logic backend_ready,flush_src,
 output logic backend_ready_src,backend_fault,src_fault,
 output logic b_req,b_write,
 output logic [22:0] b_word_addr,
 output logic [1:0] b_we,
 output logic [15:0] b_wdata,
 input logic b_ack,
 input logic [63:0] b_rdata
);
 localparam integer IW=LINES<=1?1:$clog2(LINES);
 typedef enum logic [2:0] {S_IDLE,S_LOOKUP,S_WAIT,S_HOLD} sstate_t;
 typedef enum logic [1:0] {D_IDLE,D_ISSUE,D_WAIT,D_GAP} dstate_t;
 sstate_t ss; dstate_t ds;
 logic [21:0] tag_record[0:LINES-1];
 logic clear_active;
 logic [IW-1:0] clear_slot;
 logic [63:0] payload[0:LINES-1];
 logic [IW-1:0] lookup_slot,held_slot;
 logic read_valid;
 logic [20:0] read_tag;
 logic [63:0] read_payload;
 logic req_toggle,resp_toggle;
 // 1+23+2+16 bit source fields held until synchronized response.
 logic [41:0] req_bundle;
 logic [63:0] resp_bundle;
 logic [1:0] held_lane;
 logic held_write,fill_ok;
 logic [20:0] held_tag;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] srst,drst;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] req_sync,resp_sync,ready_sync;
 always_ff @(posedge src_clk or posedge rst)
  if(rst)srst<=2'b11;else srst<={srst[0],1'b0};
 always_ff @(posedge dst_clk or posedge rst)
  if(rst)drst<=2'b11;else drst<={drst[0],1'b0};
 always_ff @(posedge src_clk or posedge rst)
  if(rst)begin resp_sync<=0;ready_sync<=0;end
  else if(srst[1])begin resp_sync<=0;ready_sync<=0;end
  else begin resp_sync<={resp_sync[0],resp_toggle};ready_sync<={ready_sync[0],backend_ready&&!drst[1]};end
 always_ff @(posedge dst_clk or posedge rst)
  if(rst) req_sync<=0;else if(drst[1]) req_sync<=0;else req_sync<={req_sync[0],req_toggle};
 // 128 slots: background planar ROM uses all four planes and 32 tiles
 // without conflict in one scanline. Other ranges use a mixed index.
 always_comb begin
  if(src_addr[23:21]==3'b001)lookup_slot=IW'({1'b0,src_addr[20:19],(src_addr[12:3]^{src_addr[18:13],4'd0})});
  else lookup_slot=IW'({1'b1,(src_addr[14:3]^src_addr[23:12])});
 end
 wire install=(ss==S_WAIT && resp_sync[1]==req_toggle && !held_write && fill_ok && !flush_src && !clear_active && !srst[1] && !rst);
 // Synchronous single-address read + one write port: inferred memory candidate,
 // not a combinational 128-way compare or mux.
 // Valid bit travels with the synchronous RAM tag. Invalidation scrubs only
 // tags, avoiding a large resettable validity vector and dynamic write decoder.
 wire lookup_accept=ss==S_IDLE&&src_req&&!flush_src&&!clear_active&&!rst&&!srst[1];
 wire invalidate_write=lookup_accept&&src_write&&!src_addr[0]&&src_we!=0;
 always_ff @(posedge src_clk)begin
  if(lookup_accept)begin
   {read_valid,read_tag}<=tag_record[lookup_slot];
   read_payload<=payload[lookup_slot];
  end
  if(!rst&&!srst[1]&&!flush_src)begin
   if(clear_active)tag_record[clear_slot]<=22'd0;
   else if(invalidate_write)tag_record[lookup_slot]<=22'd0;
   else if(install)begin tag_record[held_slot]<={1'b1,held_tag};payload[held_slot]<=resp_bundle;end
  end
 end
 assign src_ack=ss==S_HOLD&&!srst[1]&&!rst;
 assign backend_ready_src=ready_sync[1]&&!clear_active;
 // Accept source req independently of backend readiness on hit. A miss waits
 // in destination admission. A source-side flush blocks new acceptance.
 assign b_req=ds==D_ISSUE&&backend_ready&&!b_ack&&!drst[1]&&!rst;
 always_ff @(posedge src_clk or posedge rst) begin
  if(rst)begin ss<=S_IDLE;clear_active<=1;clear_slot<=0;held_slot<=0;held_lane<=0;held_tag<=0;held_write<=0;fill_ok<=0;req_toggle<=0;req_bundle<=0;src_rdata<=0;src_fault<=0;end
  else if(srst[1])begin ss<=S_IDLE;clear_active<=1;clear_slot<=0;req_toggle<=0;fill_ok<=0;end
  else begin
   if(flush_src)begin clear_active<=1;clear_slot<=0;fill_ok<=0;end
   else if(clear_active)begin
    if(clear_slot==IW'(LINES-1))begin clear_active<=0;clear_slot<=0;end
    else clear_slot<=clear_slot+1'b1;
   end
   case(ss)
    S_IDLE:if(src_req&&!flush_src&&!clear_active)begin
     if(src_addr[0]||(src_write&&src_we==0))begin src_fault<=1;src_rdata<=16'hffff;ss<=S_HOLD;end
     else begin
      held_slot<=lookup_slot;held_lane<=src_addr[2:1];held_tag<=src_addr[23:3];held_write<=src_write;fill_ok<=!src_write;
      req_bundle<={src_write,src_write?src_addr[23:1]:{src_addr[23:3],2'b00},src_write?src_we:2'b00,src_wdata};
      if(src_write)begin req_toggle<=~req_toggle;ss<=S_WAIT;end
      else ss<=S_LOOKUP;
     end
    end
    S_LOOKUP:begin
     if(read_valid&&read_tag==held_tag&&!flush_src)begin src_rdata<=read_payload[held_lane*16+:16];ss<=S_HOLD;end
     else begin req_toggle<=~req_toggle;ss<=S_WAIT;end
    end
    S_WAIT:if(resp_sync[1]==req_toggle)begin
     src_rdata<=held_write?16'd0:resp_bundle[held_lane*16+:16];
     ss<=S_HOLD;
    end
    S_HOLD:if(!src_req)ss<=S_IDLE;
    default:ss<=S_IDLE;
   endcase
  end
 end
 always_ff @(posedge dst_clk or posedge rst)begin
  if(rst)begin ds<=D_IDLE;resp_toggle<=0;resp_bundle<=0;b_write<=0;b_word_addr<=0;b_we<=0;b_wdata<=0;backend_fault<=0;end
  else if(drst[1])begin ds<=D_IDLE;resp_toggle<=0;end
  else begin
   if(b_ack&&ds!=D_WAIT&&ds!=D_GAP)backend_fault<=1;
   case(ds)
    D_IDLE:if(req_sync[1]!=resp_toggle&&!b_ack)begin
      {b_write,b_word_addr,b_we,b_wdata}<=req_bundle;ds<=D_ISSUE;
    end
    D_ISSUE:if(b_req)ds<=D_WAIT;
    D_WAIT:if(b_ack)begin resp_bundle<=b_write?64'd0:b_rdata;resp_toggle<=req_sync[1];ds<=D_GAP;end
    D_GAP:if(!b_ack)ds<=D_IDLE;
    default:ds<=D_IDLE;
   endcase
  end
 end
 initial if(LINES!=8192)$fatal(1,"cache geometry");
endmodule

