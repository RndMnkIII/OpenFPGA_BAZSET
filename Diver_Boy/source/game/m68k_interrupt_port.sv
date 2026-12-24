// Generic FX68K bus port with CPU-space autovector support.
module m68k_interrupt_port(
 input wire clk,reset,phi1,phi2,input wire [2:0] irq_level,
 output reg irq_ack,output reg [2:0] irq_ack_level,
 output wire req_valid,output wire [23:0] req_addr,
 output wire req_write,output wire [15:0] req_wdata,output wire [1:0] req_be,
 input wire req_ready,reply_valid,input wire [15:0] reply_rdata,
 output wire [23:0] cpu_addr,output wire cpu_cycle,output wire cpu_halted_n,
 output wire wait_repeat,bus_pending,
 output wire diag_mug_cpu_ack,output wire [15:0] diag_mug_cpu_bus_data
);
 wire as_n,rw_n,uds_n,lds_n,ack;
 wire [2:0] fc;
 wire [23:1] word_addr;
 wire [15:0] di,dout;
 assign diag_mug_cpu_ack=ack;assign diag_mug_cpu_bus_data=di;
 wire iack=!as_n&&(&fc);
 reg prior_iack;
 assign cpu_addr={word_addr,1'b0};
 assign cpu_cycle=!as_n&&(!uds_n||!lds_n)&&!iack;
 // Pending bus is a conservative repay inhibit only; never a credit witness.
 assign bus_pending=!as_n&&!ack;
 always @(posedge clk)begin
  if(reset)begin prior_iack<=0;irq_ack<=0;irq_ack_level<=0;end
  else begin
   prior_iack<=iack;irq_ack<=iack&&!prior_iack;
   if(iack&&!prior_iack)irq_ack_level<=word_addr[3:1];
  end
 end
 fx68k cpu(.clk(clk),.extReset(reset),.pwrUp(reset),.enPhi1(phi1),.enPhi2(phi2),
 .HALTn(1'b1),.eRWn(rw_n),.ASn(as_n),.LDSn(lds_n),.UDSn(uds_n),
 .E(),.VMAn(),.FC0(fc[0]),.FC1(fc[1]),.FC2(fc[2]),.BGn(),.oRESETn(),.oHALTEDn(cpu_halted_n),
 .DTACKn(!ack),.VPAn(!iack),.BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),
 .IPL0n(!irq_level[0]),.IPL1n(!irq_level[1]),.IPL2n(!irq_level[2]),.iEdb(di),.oEdb(dout),.eab(word_addr),.waitRepeat(wait_repeat));
 cpu_bus_bridge bridge(.clk(clk),.reset(reset),.cpu_cycle(cpu_cycle),.cpu_write(!rw_n),
 .cpu_addr(cpu_addr),.cpu_wdata(dout),.cpu_be({!uds_n,!lds_n}),.cpu_ack(ack),.cpu_rdata(di),
 .req_valid(req_valid),.req_addr(req_addr),.req_write(req_write),.req_wdata(req_wdata),.req_be(req_be),
 .req_ready(req_ready),.reply_valid(reply_valid),.reply_rdata(reply_rdata));
endmodule
