 // Dedicated staging memory transport: APF host clock, one word at a time.
 // Independent generic async PSRAM controller is the previously tested donor.
 // stage_ready is a boot milestone, not the transient command-ready signal.
module baz_pocket_stage_psram(
 input logic clk,rst,stage_wr,stage_rd,
 input logic [23:0] stage_waddr,stage_raddr,
 input logic [31:0] stage_wdata,
 output logic stage_wack,stage_rack,stage_ready,stage_fault,
 output logic [31:0] stage_rdata,
 output wire [3:0] stage_fault_detail,
 output logic [21:16] cram_a,
 inout wire [15:0] cram_dq,
 input logic cram_wait,
 output logic cram_clk,cram_cre,cram_adv_n,cram_ce0_n,cram_ce1_n,cram_oe_n,cram_we_n,cram_ub_n,cram_lb_n
);
 logic req,wr;
 logic [26:0] addr;
 logic [31:0] wdata;
 wire ready,done,error,fault;
 wire [127:0] dout;
 wire [3:0] fault_detail;
 assign stage_fault_detail=fault_detail;
 // Host clock 74.25 MHz; 15k clocks just over 200 us.
 p031_psram_selftest #(.INIT_CYCLES(15000),.ACCESS_CYCLES(12),.RECOVERY_CYCLES(3),.CONFIG_CYCLES(12)) ram(
 .clk,.rst,.req,.wr,.byte_addr(addr),.nbytes(5'd4),.din({96'd0,wdata}),.dsn(16'hfff0),
 .ready,.done,.error,.fault,.fault_detail,.dout,.cram_a,.cram_dq,.cram_wait,.cram_clk,.cram_cre,.cram_adv_n,.cram_ce0_n,.cram_ce1_n,.cram_oe_n,.cram_we_n,.cram_ub_n,.cram_lb_n);
 always_ff @(posedge clk)begin
  if(rst)begin req<=0;wr<=0;addr<=0;wdata<=0;stage_wack<=0;stage_rack<=0;stage_ready<=0;stage_fault<=0;stage_rdata<=0;end
  else begin
   if(ready)stage_ready<=1;
   if(error||fault||(stage_wr&&stage_rd))stage_fault<=1;
   if(req)begin
    if(done||fault)begin
     req<=0;
     if(wr)stage_wack<=1;else begin stage_rack<=1;stage_rdata<=dout[31:0];end
    end
   end else if(stage_wack)begin if(!stage_wr)stage_wack<=0;end
   else if(stage_rack)begin if(!stage_rd)stage_rack<=0;end
   else if(ready&&!stage_fault&&!fault&&stage_wr!=stage_rd)begin
    req<=1;wr<=stage_wr;addr<={3'd0,stage_wr?stage_waddr:stage_raddr};wdata<=stage_wdata;
   end
  end
 end
endmodule

