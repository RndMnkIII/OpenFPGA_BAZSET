// SPDX-License-Identifier: GPL-3.0-or-later
// New independently written V30-compatible CPU board interface.
// Board owns IRQ pending; acknowledge is returned only after CPU accepts IRQ.
// Pause requests enter CPU instruction boundary; outstanding memory completes.
module p009_board_cpu(
 input logic clk,clk_cpu,reset,pause,rom_wait,
 output logic [19:0] bus_addr,output logic bus_read,bus_write,
 output logic [1:0] bus_be,output logic [15:0] bus_dout,
 input logic [15:0] bus_din,
 input logic irq_req,input logic [9:0] irq_vector,
 output logic cpu_idle, cpu_irqrequest
);
 (* ASYNC_REG="TRUE" *) logic [1:0] cpu_reset_release;
 always_ff @(posedge clk_cpu or posedge reset)
   if(reset)cpu_reset_release<=0;else cpu_reset_release<={cpu_reset_release[0],1'b1};
 wire cpu_reset=~cpu_reset_release[1];
 (* ASYNC_REG="TRUE" *) logic [1:0] irq_sync,pause_sync,idle_sync,ack_sync;
 logic ack_t,ack_seen,irq_serviced,inta_last;
 logic inta,debug_stopped;
 always_ff @(posedge clk_cpu or posedge cpu_reset)begin
  if(cpu_reset)begin irq_sync<=0;pause_sync<=0;ack_t<=0;irq_serviced<=0;inta_last<=0;end
  else begin
   irq_sync<={irq_sync[0],irq_req};pause_sync<={pause_sync[0],pause};
   inta_last<=inta;
   if(!irq_sync[1])irq_serviced<=0;
   if(inta&&!inta_last)begin ack_t<=~ack_t;irq_serviced<=1;end
  end
 end
 always_ff @(posedge clk or posedge reset)begin
  if(reset)begin idle_sync<=0;ack_sync<=0;ack_seen<=0;end
  else begin
   idle_sync<={idle_sync[0],debug_stopped};
   ack_sync<={ack_sync[0],ack_t};ack_seen<=ack_sync[1];
  end
 end
 assign cpu_idle=idle_sync[1];
 assign cpu_irqrequest=ack_sync[1]^ack_seen;
 logic i_req,d_req,i_ack,d_ack,d_wr,d_io;
 logic [18:0] i_addr,d_addr;
 logic [15:0] i_rdata,d_rdata,d_wdata;
 logic [1:0] d_be;
 Core cpu(.clk(clk_cpu),.reset(cpu_reset),.intr(irq_sync[1]&&!irq_serviced),
 .nmi(1'b0),.irq(irq_vector[9:2]),.inta(inta),
 .instr_m_addr(i_addr),.instr_m_data_in(i_rdata),.instr_m_access(i_req),.instr_m_ack(i_ack),
 .data_m_addr(d_addr),.data_m_data_in(d_rdata),.data_m_data_out(d_wdata),
 .data_m_access(d_req),.data_m_ack(d_ack),.data_m_wr_en(d_wr),.data_m_bytesel(d_be),.d_io(d_io),.lock(),
 .debug_stopped(debug_stopped),.debug_seize(pause_sync[1]),
 .debug_addr(8'h00),.debug_run(debug_stopped&&!pause_sync[1]),
 .debug_val(),.debug_wr_val(16'b0),.debug_wr_en(1'b0));
 logic s_valid,s_ready,s_wr,s_io,d_valid,d_ready,b_wr,b_io;
 logic [19:0] s_addr,b_addr;
 logic [1:0] s_be,b_be;
 logic [15:0] s_wdata,s_rdata,b_wdata,b_rdata;
 p009_split_bus arb(.clk(clk_cpu),.reset(cpu_reset),.i_req(i_req),.i_addr(i_addr),
 .i_ack(i_ack),.i_rdata(i_rdata),.d_req(d_req),.d_addr(d_addr),.d_wr(d_wr),.d_io(d_io),
 .d_be(d_be),.d_wdata(d_wdata),.d_ack(d_ack),.d_rdata(d_rdata),
 .bus_valid(s_valid),.bus_ready(s_ready),.bus_addr(s_addr),.bus_wr(s_wr),.bus_io(s_io),
 .bus_be(s_be),.bus_wdata(s_wdata),.bus_rdata(s_rdata));
 p009_bus_cdc cdc(.s_clk(clk_cpu),.d_clk(clk),.reset(reset),
 .s_valid(s_valid),.s_ready(s_ready),.s_addr(s_addr),.s_wr(s_wr),.s_io(s_io),
 .s_be(s_be),.s_wdata(s_wdata),.s_rdata(s_rdata),
 .d_valid(d_valid),.d_ready(d_ready),.d_addr(b_addr),.d_wr(b_wr),.d_io(b_io),
 .d_be(b_be),.d_wdata(b_wdata),.d_rdata(b_rdata));
 p009_board_endpoint endpoint(.clk(clk),.reset(reset),.pause(1'b0),.rom_wait(rom_wait),
 .req(d_valid),.wr(b_wr),.io(b_io),.addr(b_addr),.be(b_be),.wdata(b_wdata),
 .ready(d_ready),.rdata(b_rdata),.bus_addr(bus_addr),.bus_be(bus_be),
 .bus_read(bus_read),.bus_write(bus_write),.bus_dout(bus_dout),.bus_din(bus_din));
endmodule
