 // Stable bundled-data handshake. One in flight; reset must be common to both domains.
module baz_pocket_read_cdc(
 input logic src_clk,dst_clk,rst,
 input logic src_req,
 input logic [23:0] src_addr,
 output logic src_ack,
 output logic [31:0] src_data,
 output logic dst_req,
 output logic [23:0] dst_addr,
 input logic dst_ack,
 input logic [31:0] dst_data
);
 logic req_toggle,ack_toggle;
 logic [23:0] addr_hold;
 logic [31:0] data_hold;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] src_ack_sync,dst_req_sync;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] sr,dr;
 logic outstanding,dst_gap;
 always_ff @(posedge src_clk or posedge rst)if(rst)sr<=3;else sr<={sr[0],1'b0};
 always_ff @(posedge dst_clk or posedge rst)if(rst)dr<=3;else dr<={dr[0],1'b0};
 always_ff @(posedge src_clk or posedge sr[1])begin
  if(sr[1])begin req_toggle<=0;src_ack_sync<=0;src_ack<=0;src_data<=0;addr_hold<=0;outstanding<=0;end
  else begin
   src_ack_sync<={src_ack_sync[0],ack_toggle};
   if(src_ack)begin if(!src_req)src_ack<=0;end
   else if(outstanding)begin
    if(src_ack_sync[1]==req_toggle)begin src_data<=data_hold;src_ack<=1;outstanding<=0;end
   end
   else if(src_req)begin addr_hold<=src_addr;req_toggle<=!req_toggle;outstanding<=1;end
  end
 end
 always_ff @(posedge dst_clk or posedge dr[1])begin
  if(dr[1])begin dst_req_sync<=0;ack_toggle<=0;data_hold<=0;dst_req<=0;dst_addr<=0;dst_gap<=0;end
  else begin
   dst_req_sync<={dst_req_sync[0],req_toggle};
   if(dst_req)begin
    if(dst_ack)begin data_hold<=dst_data;ack_toggle<=dst_req_sync[1];dst_req<=0;dst_gap<=1;end
   end else if(dst_gap)begin if(!dst_ack)dst_gap<=0;end
   else if(!dst_ack&&dst_req_sync[1]!=ack_toggle)begin dst_addr<=addr_hold;dst_req<=1;end
  end
 end
endmodule
