// Cold-reset bundled CDC for a request/ready/done read endpoint.
// Source request must be held until ready; response is a single source-clock pulse.
module dg_pocket_dvi_read_cdc #(
 parameter integer AW=32, DW=32
)(
 input wire cpu_clk,cpu_reset,clk,reset,
 input wire req, input wire [AW-1:0] addr,input wire byte_access,
 output wire ready,done,fault,output wire [DW-1:0] data,output wire idle,
 output wire stage_req,output wire [AW-1:0] stage_addr,output wire stage_byte,
 input wire stage_ready,stage_done,stage_fault,input wire [DW-1:0] stage_data
);
 wire sys_busy,held_req;
 wire [63:0] sc_data,fc_data;
 reg accepted;
 assign ready=!sys_busy&&!cpu_reset;
 assign idle=!held_req&&!accepted;
 assign data=sc_data[DW-1:0];
 assign stage_addr=fc_data[AW-1:0];
 assign stage_byte=fc_data[32];
 assign stage_req=held_req&&!accepted&&!stage_done;
 always @(posedge clk) begin
  if(reset||!held_req) accepted<=0;
  else if(stage_req&&stage_ready) accepted<=1;
 end
 deco32_mem_cdc_v2 cdc(
  .sys_clk(cpu_clk),.sys_reset(cpu_reset),.fast_clk(clk),.fast_reset(reset),
  .sys_req(req&&ready),.sys_write(1'b0),.sys_addr(24'b0),.sys_words(3'd1),
  .sys_wdata({31'b0,byte_access,32'(addr)}),.sys_mask(8'b0),
  .sys_done(done),.sys_fault(fault),.sys_data(sc_data),.sys_busy(sys_busy),
  .fast_req(held_req),.fast_write(),.fast_addr(),.fast_words(),.fast_wdata(fc_data),.fast_mask(),
  .fast_done(stage_done),.fast_fault(stage_fault),.fast_data(64'(stage_data))
 );
endmodule
