// GENERATED CANDIDATE; not selected by production QSF.
// One-outstanding bundled-data CDC bridge. System/video clock domain
// and integer-multiple memory clock domain. Payload registers held from
// request toggle until response returns; response held until next transaction.
// Both resets MUST be asserted together and synchronized on release.
// Physical CDC timing constraints are required; no fitted guarantee here.
module dg_pocket_mem_cdc_upper(
 input wire sys_clk,sys_reset,fast_clk,fast_reset,
 input wire sys_req,sys_write,input wire [24:0] sys_addr,input wire [2:0] sys_words,
 input wire [63:0] sys_wdata,input wire [7:0] sys_mask,
 output reg sys_done,sys_fault,output reg [63:0] sys_data,
 output wire sys_busy,
 output reg fast_req,fast_write,output reg [24:0] fast_addr,output reg [2:0] fast_words,
 output reg [63:0] fast_wdata,output reg [7:0] fast_mask,
 input wire fast_done,fast_fault,input wire [63:0] fast_data
);
 reg request_toggle,response_toggle,busy;
 reg write_hold;reg [24:0] addr_hold;reg [2:0] words_hold;reg [63:0] wdata_hold;reg [7:0] mask_hold;
 reg [63:0] response_hold; reg fault_hold;
 (* ASYNC_REG="TRUE" *) reg req_meta,req_sync;
 (* ASYNC_REG="TRUE" *) reg rsp_meta,rsp_sync;
 reg req_seen;
 assign sys_busy=busy||sys_done;
 always @(posedge sys_clk)begin
  sys_done<=0;sys_fault<=0;
  if(sys_reset)begin request_toggle<=0;rsp_meta<=0;rsp_sync<=0;busy<=0;sys_data<=0;write_hold<=0;addr_hold<=0;words_hold<=0;wdata_hold<=0;mask_hold<=0;end
  else begin
   rsp_meta<=response_toggle;rsp_sync<=rsp_meta;
   if(busy)begin
    if(rsp_sync==request_toggle)begin sys_data<=fault_hold?64'b0:response_hold;sys_fault<=fault_hold;sys_done<=1;busy<=0;end
   end else if(sys_req&&!sys_done)begin
    write_hold<=sys_write;addr_hold<=sys_addr;words_hold<=sys_words;wdata_hold<=sys_wdata;mask_hold<=sys_mask;
    request_toggle<=!request_toggle;busy<=1;
   end
  end
 end
 always @(posedge fast_clk)begin
  if(fast_reset)begin req_meta<=0;req_sync<=0;req_seen<=0;response_toggle<=0;response_hold<=0;fault_hold<=0;fast_req<=0;fast_write<=0;fast_addr<=0;fast_words<=0;fast_wdata<=0;fast_mask<=0;end
  else begin
   req_meta<=request_toggle;req_sync<=req_meta;
   if(fast_req)begin
    if(fast_done)begin response_hold<=fast_data;fault_hold<=fast_fault;response_toggle<=req_seen;fast_req<=0;end
   end else if(req_sync!=req_seen)begin
    req_seen<=req_sync;fast_req<=1;
    fast_write<=write_hold;fast_addr<=addr_hold;fast_words<=words_hold;fast_wdata<=wdata_hold;fast_mask<=mask_hold;
   end
  end
 end
endmodule

