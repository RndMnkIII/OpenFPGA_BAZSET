// Reusable generic memory transport. No physical SDRAM pin or clock claims.
// The optional burst retainer is OFF unless explicitly enabled and qualified.
// backend_ready_src is synchronized readiness, not an outstanding/idle flag.
// backend_fault is in dst_clk domain; synchronize before using elsewhere.
module baz_memory_transport #(
 parameter bit USE_RETAINER=1'b0,
 parameter integer SLOT_BITS=2,
 parameter integer INDEX_SHIFT=14,
 parameter bit FAST_MISS=0,FAST_ACK=0,READY_IS_ADMISSION=0
)(
 input logic src_clk,dst_clk,rst,
 input logic src_req,src_write,
 input logic [23:0] src_addr,
 input logic [1:0] src_we,
 input logic [15:0] src_wdata,
 output logic src_ack,
 output logic [15:0] src_rdata,
 input logic backend_ready,flush_dst,
 output logic backend_ready_src,backend_fault,
 output logic b_req,b_write,
 output logic [22:0] b_word_addr,
 output logic [1:0] b_we,
 output logic [15:0] b_wdata,
 input logic b_ack,
 input logic [63:0] b_rdata
);
 logic d_req,d_write,d_ack;
 logic [23:0] d_addr;
 logic [1:0] d_we;
 logic [15:0] d_wdata,d_rdata;
 logic u_req,u_write,u_ack,u_ready,bridge_fault,retainer_fault;
 logic [22:0] u_word_addr;
 logic [1:0] u_we;
 logic [15:0] u_wdata;
 logic [63:0] u_rdata;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] ready_sync;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] dst_reset_sync;
 wire dst_reset=dst_reset_sync[1];
 always_ff @(posedge dst_clk or posedge rst)
  if(rst)dst_reset_sync<=2'b11;else dst_reset_sync<={dst_reset_sync[0],1'b0};
 always_ff @(posedge src_clk or posedge rst)
  if(rst)ready_sync<=0;else ready_sync<={ready_sync[0],backend_ready&&!dst_reset};
 assign backend_ready_src=ready_sync[1];
 assign backend_fault=bridge_fault||retainer_fault;
 baz_memory_cdc mailbox(.src_clk,.dst_clk,.rst,.src_req,.src_write,.src_addr,.src_we,.src_wdata,.src_ack,.src_rdata,
  .dst_req(d_req),.dst_write(d_write),.dst_addr(d_addr),.dst_we(d_we),.dst_wdata(d_wdata),.dst_ack(d_ack),.dst_rdata(d_rdata));
 baz_burst16_bridge converter(.clk(dst_clk),.rst(dst_reset),.mem_req(d_req),.mem_write(d_write),.mem_addr(d_addr),.mem_we(d_we),
  .mem_wdata(d_wdata),.mem_ack(d_ack),.mem_rdata(d_rdata),.protocol_error(bridge_fault),.b_ready(u_ready),.b_req(u_req),
  .b_write(u_write),.b_word_addr(u_word_addr),.b_we(u_we),.b_wdata(u_wdata),.b_ack(u_ack),.b_rdata(u_rdata));
 generate
 if(USE_RETAINER) begin:retained
  b41_burst_line_retainer #(.LINES(8)) retainer(
   .clk(dst_clk),.rst(dst_reset),.flush(flush_dst),.u_req,.u_write,.u_word_addr,.u_we,.u_wdata,.u_ready,.u_ack,.u_rdata,
   .protocol_error(retainer_fault),.d_ready(backend_ready),.d_req(b_req),.d_write(b_write),
   .d_word_addr(b_word_addr),.d_we(b_we),.d_wdata(b_wdata),.d_ack(b_ack),.d_rdata(b_rdata));
 end else begin:bypass
  assign u_ready=backend_ready&&!flush_dst;
  assign b_req=u_req;assign b_write=u_write;assign b_word_addr=u_word_addr;
  assign b_we=u_we;assign b_wdata=u_wdata;assign u_ack=b_ack;assign u_rdata=b_rdata;
  assign retainer_fault=0;
 end
 endgenerate
endmodule
