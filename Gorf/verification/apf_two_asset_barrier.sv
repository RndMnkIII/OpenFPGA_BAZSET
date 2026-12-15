// Generic two-slot barrier around independently loaded, uninitialized RAMs.
// Synthetic slot defaults are illustrative, not a game memory map.
module apf_two_asset_barrier #(
 parameter integer WORDS0=8, WORDS1=8,
 parameter integer AW0=$clog2(WORDS0), AW1=$clog2(WORDS1),
 parameter [15:0] SLOT0=16'h10, SLOT1=16'h11,
 parameter [31:0] BASE0=32'h10000000, BASE1=32'h20000000
)(
 input wire bridge_clk,core_clk,reset_n,
 input wire slot_request,input wire [15:0] slot_id,input wire [31:0] slot_bytes,
 output wire slot_ack,slot_ok,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,
 input wire bridge_little_endian,all_complete,host_reset_n,
 output wire setup_done,core_active,
 input wire read0,read1,input wire [AW0-1:0] index0,input wire [AW1-1:0] index1,
 output wire [31:0] data0,data1,output wire valid0,valid1
);
 wire ack0,ack1,ok0,ok1,setup0,setup1,active0,active1,v0,v1;
 reg prev_reset,run_request;
 assign setup_done=setup0 && setup1;
 assign core_active=active0 && active1;
 assign valid0=v0 && core_active;
 assign valid1=v1 && core_active;
 assign slot_ack=host_reset_n ? slot_request : (ack0 && ack1);
 assign slot_ok=!host_reset_n && (ok0 || ok1);
 // A premature reset exit is not remembered; the host must issue a new exit.
 always @(posedge bridge_clk or negedge reset_n) begin
  if(!reset_n) begin prev_reset<=0;run_request<=0;end
  else begin
   prev_reset<=host_reset_n;
   if(!host_reset_n) run_request<=0;
   else if(!prev_reset && setup_done) run_request<=1;
  end
 end
 apf_external_asset_adapter #(.WORDS(WORDS0),.AW(AW0),.SLOT_ID(SLOT0),.BASE_ADDR(BASE0))
  a0(bridge_clk,core_clk,reset_n,slot_request&&!host_reset_n,slot_id,slot_bytes,ack0,ok0,
  bridge_wr,bridge_addr,bridge_data,bridge_little_endian,all_complete,run_request,
  setup0,active0,read0&&core_active,index0,data0,v0);
 apf_external_asset_adapter #(.WORDS(WORDS1),.AW(AW1),.SLOT_ID(SLOT1),.BASE_ADDR(BASE1))
  a1(bridge_clk,core_clk,reset_n,slot_request&&!host_reset_n,slot_id,slot_bytes,ack1,ok1,
  bridge_wr,bridge_addr,bridge_data,bridge_little_endian,all_complete,run_request,
  setup1,active1,read1&&core_active,index1,data1,v1);
endmodule
