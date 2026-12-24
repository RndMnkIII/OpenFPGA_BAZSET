// Generic FX68K synchronous memory port, no game program or assets.
// Clock phases continue during cpu reset; reset must flush the backend.
module m68k_memory_port(
 input wire clk,reset,phi1,phi2,
 output wire req_valid,output wire [23:0] req_addr,
 output wire req_write,output wire [15:0] req_wdata,output wire [1:0] req_be,
 input wire req_ready,reply_valid,input wire [15:0] reply_rdata,
 output wire [23:0] cpu_addr,output wire cpu_cycle,output wire cpu_halted_n
);
 wire as_n,rw_n,uds_n,lds_n,ack;
 wire [23:1] word_addr;
 wire [15:0] di,dout;
 assign cpu_addr={word_addr,1'b0};
 assign cpu_cycle=!as_n && (!uds_n || !lds_n);
 fx68k cpu(.clk(clk),.extReset(reset),.pwrUp(reset),.enPhi1(phi1),.enPhi2(phi2),
 .HALTn(1'b1),.eRWn(rw_n),.ASn(as_n),.LDSn(lds_n),.UDSn(uds_n),
 .E(),.VMAn(),.FC0(),.FC1(),.FC2(),.BGn(),.oRESETn(),.oHALTEDn(cpu_halted_n),
 .DTACKn(!ack),.VPAn(1'b1),.BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),
 .IPL0n(1'b1),.IPL1n(1'b1),.IPL2n(1'b1),.iEdb(di),.oEdb(dout),.eab(word_addr));
 cpu_bus_bridge bridge(.clk(clk),.reset(reset),.cpu_cycle(cpu_cycle),.cpu_write(!rw_n),
 .cpu_addr(cpu_addr),.cpu_wdata(dout),.cpu_be({!uds_n,!lds_n}),.cpu_ack(ack),.cpu_rdata(di),
 .req_valid(req_valid),.req_addr(req_addr),.req_write(req_write),.req_wdata(req_wdata),.req_be(req_be),
 .req_ready(req_ready),.reply_valid(reply_valid),.reply_rdata(reply_rdata));
endmodule
