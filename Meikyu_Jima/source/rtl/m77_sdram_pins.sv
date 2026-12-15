// SPDX-License-Identifier: GPL-3.0-or-later
// Dedicated generic port-2 mode of the licensed M62 Pocket x16 controller.
// All contents use SDRAM bank 2; no M62 CPU/tile/speculative traffic.
module m77_sdram_pins(
 input wire mem_clk,board_clk,pll_locked,reset_n,
 input wire write_valid,input wire [31:0] write_index,write_data,
 output wire write_ready,write_idle,
 input wire read_req,input wire [17:0] read_addr,
 output wire read_accept,read_valid,output wire [31:0] read_data,
 output wire mem_ready,fault,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 wire p_req,p_ack,p_we;
 wire [22:0] p_addr;
 wire [15:0] p_data;
 wire [31:0] p_q;
 m77_sdram_transport transport(mem_clk,board_clk,reset_n,mem_ready,
  write_valid,write_index,write_data,write_ready,write_idle,
  read_req,read_addr,read_accept,read_valid,read_data,
  p_req,p_ack,p_we,p_addr,p_data,p_q,fault);
 sdram memory(.SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_DQML(dram_dqm[0]),
  .SDRAM_DQMH(dram_dqm[1]),.SDRAM_BA(dram_ba),.SDRAM_nCS(),.SDRAM_nWE(dram_we_n),
  .SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_CKE(dram_cke),.SDRAM_CLK(dram_clk),
  .init_n(pll_locked),.clk(mem_clk),.clkref(board_clk),.load_mode(1'b1),.ready(mem_ready),
  .port1_req(1'b0),.port1_ack(),.port1_we(1'b0),.port1_a(23'd0),.port1_ds(2'b0),.port1_d(16'd0),.port1_q(),
  .cpu1_addr(17'd0),.cpu1_q(),.cpu2_addr(17'd0),.cpu2_q(),
  .port2_req(p_req),.port2_ack(p_ack),.port2_we(p_we),.port2_a(p_addr),.port2_ds(2'b11),.port2_d(p_data),.port2_q(p_q),
  .chr1_addr(18'd0),.chr1_q(),.chr2_addr(18'd0),.chr2_q(),.sp_addr(18'd0),.sp_q());
endmodule
