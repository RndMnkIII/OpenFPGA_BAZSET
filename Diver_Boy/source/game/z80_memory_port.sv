// Generic Z80 synchronous memory port; no game code or I/O decoding.
module z80_memory_port(
 input wire clk,reset,ce,irq_n,nmi_n,
 output wire req_valid,output wire [15:0] req_addr,
 output wire req_write,output wire [7:0] req_wdata,
 input wire req_ready,reply_valid,input wire [7:0] reply_rdata,
 output wire halt_n,output wire [15:0] cpu_addr,
 output wire mem_cycle,mem_write
);
 wire mreq_n,rd_n,wr_n,ack;
 wire [7:0] cpu_di,cpu_do;
 assign mem_cycle=!mreq_n && (!rd_n || !wr_n);
 assign mem_write=!wr_n;
 tv80s_ce cpu(.clk(clk),.cen(ce),.reset_n(!reset),.wait_n(!mem_cycle||ack),
 .int_n(irq_n),.nmi_n(nmi_n),.busrq_n(1'b1),.di(cpu_di),.dout(cpu_do),
 .mreq_n(mreq_n),.rd_n(rd_n),.wr_n(wr_n),.A(cpu_addr),.halt_n(halt_n),
 .m1_n(),.iorq_n(),.rfsh_n(),.busak_n());
 cpu_bus_bridge #(.AW(16),.DW(8)) bridge(.clk(clk),.reset(reset),.cpu_cycle(mem_cycle),
 .cpu_write(mem_write),.cpu_addr(cpu_addr),.cpu_wdata(cpu_do),.cpu_be(1'b1),
 .cpu_ack(ack),.cpu_rdata(cpu_di),.req_valid(req_valid),.req_addr(req_addr),
 .req_write(req_write),.req_wdata(req_wdata),.req_be(),
 .req_ready(req_ready),.reply_valid(reply_valid),.reply_rdata(reply_rdata));
endmodule
