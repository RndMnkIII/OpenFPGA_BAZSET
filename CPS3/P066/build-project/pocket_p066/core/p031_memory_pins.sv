// Runtime 16-byte controller transport, no standalone core_top or PLL assumption.
// Port widths match APF core_top only at the physical memory pin boundary.
// Common memory clock domain; CDC and arbitration live outside this module.
module p005_memory_pins (
 input wire mem_clk, mem_rst,
 input wire dram_clk_fwd, cram0_clk_fwd, cram1_clk_fwd,
 input wire [2:0] bank_req,
 input wire bank_wr,
 input wire [25:0] bank_addr,
 input wire [127:0] bank_din,
 input wire [15:0] bank_dsn,
 output wire [2:0] bank_ready,bank_done,bank_error,
 output wire [7:0] psram_fault_detail,
 output wire [2:0][127:0] bank_dout,
 output wire [127:0] pair_hi,
 output wire [12:0] dram_a,
 output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [21:16] cram0_a,cram1_a,
 inout wire [15:0] cram0_dq,cram1_dq,
 input wire cram0_wait,cram1_wait,
 output wire cram0_clk,cram0_adv_n,cram0_cre,cram0_ce0_n,cram0_ce1_n,cram0_oe_n,cram0_we_n,cram0_ub_n,cram0_lb_n,
 output wire cram1_clk,cram1_adv_n,cram1_cre,cram1_ce0_n,cram1_ce1_n,cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n
);
 wire [1:0] ps_err,ps_fault;
 assign bank_error[2:1]=ps_err|ps_fault|({2{invalid_ps}}&bank_req[2:1]);
 // Illegal PSRAM upper address bits must be rejected by the owner before request.
 // No physical read or write may be signaled for an out-of-range bank address.
 wire invalid_ps=|bank_addr[25:24];
 p004_sdram_controller sdram (
  .clk(mem_clk),.clk_fwd(dram_clk_fwd),.rst(mem_rst),.req(bank_req[0]),.wr(bank_wr),
  .byte_addr({1'b0,bank_addr[25:1],1'b0}),.pair_read(bank_addr[0]),.nbytes(5'd16),.din(bank_din),.dsn(bank_dsn),
  .ready(bank_ready[0]),.done(bank_done[0]),.error(bank_error[0]),.dout(bank_dout[0]),.pair_hi,
  .dram_a,.dram_ba,.dram_dqm,.dram_dq,.dram_clk,.dram_cke,.dram_ras_n,.dram_cas_n,.dram_we_n
 );
 p031_psram_selftest psram0 (
  .clk(mem_clk),.rst(mem_rst),.req(bank_req[1]&&!invalid_ps),.wr(bank_wr),
  .byte_addr({3'b000,bank_addr[23:0]}),.nbytes(5'd16),.din(bank_din),.dsn(bank_dsn),
  .ready(bank_ready[1]),.done(bank_done[1]),.error(ps_err[0]),.fault(ps_fault[0]),.fault_detail(psram_fault_detail[7:4]),.dout(bank_dout[1]),
  .cram_clk(cram0_clk),.cram_cre(cram0_cre),.cram_adv_n(cram0_adv_n),.cram_oe_n(cram0_oe_n),
  .cram_we_n(cram0_we_n),.cram_ce0_n(cram0_ce0_n),.cram_ce1_n(cram0_ce1_n),
  .cram_ub_n(cram0_ub_n),.cram_lb_n(cram0_lb_n),.cram_a(cram0_a),.cram_dq(cram0_dq),.cram_wait(cram0_wait)
 );
 p031_psram_selftest psram1 (
  .clk(mem_clk),.rst(mem_rst),.req(bank_req[2]&&!invalid_ps),.wr(bank_wr),
  .byte_addr({3'b000,bank_addr[23:0]}),.nbytes(5'd16),.din(bank_din),.dsn(bank_dsn),
  .ready(bank_ready[2]),.done(bank_done[2]),.error(ps_err[1]),.fault(ps_fault[1]),.fault_detail(psram_fault_detail[3:0]),.dout(bank_dout[2]),
  .cram_clk(cram1_clk),.cram_cre(cram1_cre),.cram_adv_n(cram1_adv_n),.cram_oe_n(cram1_oe_n),
  .cram_we_n(cram1_we_n),.cram_ce0_n(cram1_ce0_n),.cram_ce1_n(cram1_ce1_n),
  .cram_ub_n(cram1_ub_n),.cram_lb_n(cram1_lb_n),.cram_a(cram1_a),.cram_dq(cram1_dq),.cram_wait(cram1_wait)
 );
endmodule
