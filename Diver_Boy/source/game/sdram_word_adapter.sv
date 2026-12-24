// Adapt accepted/completed single-word requests to level request / done
// SDRAM controller. Controller ready is initialization complete, not acceptance.
module sdram_word_adapter #(parameter bit DIRECT_PAYLOAD=0, parameter bit OBSERVE_TIMEOUT=0)(
 input wire clk,reset,
 input wire valid,input wire [20:0] addr,input wire write,input wire [15:0] data,input wire [1:0] be,
 output wire ready,reply,output wire [15:0] rdata,
 output reg ctrl_req,output wire [23:0] ctrl_addr,output wire ctrl_write,output wire [63:0] ctrl_data,output wire [7:0] ctrl_mask,
 input wire ctrl_ready,ctrl_done,ctrl_fault,input wire [63:0] ctrl_rdata,
 output wire fault
);
 wire[23:0]mapped; sdram_bank_map bank_map(.logical_addr(addr),.physical_addr(mapped));
 assign ready=!reset&&!ctrl_req&&ctrl_ready;
 assign reply=!reset&&ctrl_req&&ctrl_done;
 assign rdata=ctrl_rdata[15:0];
 // Only select direct mode with an upstream owner that holds addr/write/data/be
 // from acceptance through reply. In the backend, the bundled-data CDC holds
 // fast payload across ISSUE and WAIT_REPLY, including deferred refresh service.
 // ctrl_* payload is meaningful only when ctrl_req is asserted in direct mode.
 generate if(DIRECT_PAYLOAD)begin: shared
  // Retain the two-bit bank map result at the original launch edge.
  // Low logical-address bits and write payload already held by CDC.
  reg [1:0] bank_q;
  always @(posedge clk) begin
   if(reset) bank_q<=0;
   else if(valid&&ready) bank_q<=mapped[23:22];
  end
  assign ctrl_addr={bank_q,1'b0,addr};
  assign ctrl_write=write;
  assign ctrl_data={48'b0,data};
  assign ctrl_mask={6'b0,be};
 end else begin: registered
  reg [23:0] addr_q;reg write_q;reg [63:0] data_q;reg [7:0] mask_q;
  assign ctrl_addr=addr_q;assign ctrl_write=write_q;
  assign ctrl_data=data_q;assign ctrl_mask=mask_q;
  always @(posedge clk)begin
   if(reset)begin addr_q<=0;write_q<=0;data_q<=0;mask_q<=0;end
   else if(valid&&ready)begin addr_q<=mapped;write_q<=write;data_q<={48'b0,data};mask_q<={6'b0,be};end
  end
 end endgenerate
 reg protocol_fault;
 wire timeout_fault;
 assign fault=protocol_fault|timeout_fault;
 generate if(OBSERVE_TIMEOUT)begin: watchdog
  reg [7:0] age; reg sticky;
  always @(posedge clk)begin
   if(reset)begin age<=0;sticky<=0;end
   else if(!ctrl_req||reply)age<=0;
   else if(&age)sticky<=1;
   else age<=age+1'b1;
  end
  assign timeout_fault=sticky;
 end else begin: no_watchdog
  assign timeout_fault=1'b0;
 end endgenerate
 always @(posedge clk)begin
  if(reset)begin ctrl_req<=0;protocol_fault<=0;end
  else begin
   if(valid&&ready)ctrl_req<=1;
   if(reply)begin ctrl_req<=0;if(ctrl_fault)protocol_fault<=1;end
  end
 end
endmodule
