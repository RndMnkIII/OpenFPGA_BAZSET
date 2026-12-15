// Generic single-outstanding bundled-data CDC mailbox.
// Shared asynchronous reset aborts both endpoints; release synchronized locally.
// Source fields are held until the synchronized response; destination fields
// are held until the backend ACK. Only toggles cross synchronizers.
module baz_memory_cdc #(
 parameter integer AW=24
)(
 input logic src_clk,dst_clk,rst,
 input logic src_req,src_write,
 input logic [AW-1:0] src_addr,
 input logic [1:0] src_we,
 input logic [15:0] src_wdata,
 output logic src_ack,
 output logic [15:0] src_rdata,
 output logic dst_req,dst_write,
 output logic [AW-1:0] dst_addr,
 output logic [1:0] dst_we,
 output logic [15:0] dst_wdata,
 input logic dst_ack,
 input logic [15:0] dst_rdata
);
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] srst,drst;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] ack_sync,req_sync;
 logic request_toggle,response_toggle;
 logic [AW+18:0] req_payload;
 logic [15:0] response_payload;
 typedef enum logic [1:0] {S_IDLE,S_WAIT,S_HOLD} sstate_t;
 typedef enum logic [1:0] {D_IDLE,D_WAIT,D_GAP} dstate_t;
 sstate_t ss;
 dstate_t ds;
 always_ff @(posedge src_clk or posedge rst)
  if(rst) srst<=2'b11;else srst<={srst[0],1'b0};
 always_ff @(posedge dst_clk or posedge rst)
  if(rst) drst<=2'b11;else drst<={drst[0],1'b0};
 always_ff @(posedge src_clk or posedge rst)
  if(rst) ack_sync<=0;else if(srst[1]) ack_sync<=0;else ack_sync<={ack_sync[0],response_toggle};
 always_ff @(posedge dst_clk or posedge rst)
  if(rst) req_sync<=0;else if(drst[1]) req_sync<=0;else req_sync<={req_sync[0],request_toggle};
 always_comb begin
  src_ack=ss==S_HOLD&&!srst[1];
  dst_req=ds==D_WAIT&&!drst[1];
 end
 always_ff @(posedge src_clk or posedge rst) begin
  if(rst) begin ss<=S_IDLE;request_toggle<=0;req_payload<=0;src_rdata<=0;end
  else if(srst[1]) begin ss<=S_IDLE;request_toggle<=0;end
  else case(ss)
   S_IDLE:if(src_req) begin
    req_payload<={src_write,src_addr,src_we,src_wdata};
    request_toggle<=~request_toggle;ss<=S_WAIT;
   end
   S_WAIT:if(ack_sync[1]==request_toggle) begin src_rdata<=response_payload;ss<=S_HOLD;end
   S_HOLD:if(!src_req) ss<=S_IDLE;
   default:ss<=S_IDLE;
  endcase
 end
 always_ff @(posedge dst_clk or posedge rst) begin
  if(rst) begin ds<=D_IDLE;response_toggle<=0;response_payload<=0;dst_write<=0;dst_addr<=0;dst_we<=0;dst_wdata<=0;end
  else if(drst[1]) begin ds<=D_IDLE;response_toggle<=0;end
  else case(ds)
   D_IDLE:if(req_sync[1]!=response_toggle&&!dst_ack) begin
    {dst_write,dst_addr,dst_we,dst_wdata}<=req_payload;ds<=D_WAIT;
   end
   D_WAIT:if(dst_ack) begin
    response_payload<=dst_rdata;response_toggle<=req_sync[1];ds<=D_GAP;
   end
   D_GAP:if(!dst_ack) ds<=D_IDLE;
   default:ds<=D_IDLE;
  endcase
 end
endmodule
