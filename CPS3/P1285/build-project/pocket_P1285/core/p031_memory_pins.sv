// Runtime 16-byte controller transport, no standalone core_top or PLL assumption.
// Port widths match APF core_top only at the physical memory pin boundary.
// Common memory clock domain; CDC and arbitration live outside this module.
module p005_memory_pins (
 input wire mem_clk, mem_rst,
 input wire side_fast,main_fast,
 input wire side_mem_req,input wire [23:0] side_mem_addr,
 output wire side_pin_ready,side_pin_done,side_pin_error,output wire [127:0] side_pin_data,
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
 output wire raw_stream_valid,output wire [15:0] raw_stream_data,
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
 wire invalid_ps=|bank_addr[25:24];
 p004_sdram_controller #(.INIT_CYCLES(16002),.REFRESH_PERIOD(420),.TRCD(3),.TRP(3),.TRFC(8),.TMRD(4),.TWR(4)) sdram (
  .clk(mem_clk),.clk_fwd(dram_clk_fwd),.rst(mem_rst),.req(bank_req[0]),.wr(bank_wr),
  .byte_addr({1'b0,bank_addr[25:1],1'b0}),.pair_read(bank_addr[0]),.nbytes(5'd16),.din(bank_din),.dsn(bank_dsn),
  .ready(bank_ready[0]),.done(bank_done[0]),.error(bank_error[0]),.dout(bank_dout[0]),.pair_hi,
  .stream_valid(raw_stream_valid),.stream_data(raw_stream_data),
  .dram_a,.dram_ba,.dram_dqm,.dram_dq,.dram_clk,.dram_cke,.dram_ras_n,.dram_cas_n,.dram_we_n
 );
 // P392 serialized PSRAM path: side requester is disabled in this candidate.
 wire [1:0] ps_error;
 wire [127:0] ps_dout;
 wire [7:0] shared_detail;
 assign bank_error[2:1]=ps_error|({2{invalid_ps}}&bank_req[2:1])|{2{side_mem_req&&bank_req[1]}};
 assign bank_dout[1]=ps_dout;assign bank_dout[2]=ps_dout;
 // Preserve established diagnostic nibble ordering: CRAM0 high, CRAM1 low.
 assign psram_fault_detail={shared_detail[3:0],shared_detail[7:4]};
 p391_psram_shared ps(.clk(mem_clk),.rst(mem_rst),.side_fast,.main_fast,.req(bank_req[2:1]&{2{!invalid_ps}}),.wr(bank_wr),.side_req(side_mem_req),.side_addr(side_mem_addr),.side_ready(side_pin_ready),.side_done(side_pin_done),.side_error(side_pin_error),.side_data(side_pin_data),
  .byte_addr(bank_addr[23:0]),.din(bank_din),.dsn(bank_dsn),.ready(bank_ready[2:1]),.done(bank_done[2:1]),.error(ps_error),.dout(ps_dout),.fault_detail(shared_detail),
  .a({cram1_a,cram0_a}),.dq0(cram0_dq),.dq1(cram1_dq),.wait_pin({cram1_wait,cram0_wait}),
  .cp({cram1_clk,cram0_clk}),.cre({cram1_cre,cram0_cre}),.adv({cram1_adv_n,cram0_adv_n}),.ce0({cram1_ce0_n,cram0_ce0_n}),.ce1({cram1_ce1_n,cram0_ce1_n}),
  .oe({cram1_oe_n,cram0_oe_n}),.we({cram1_we_n,cram0_we_n}),.ub({cram1_ub_n,cram0_ub_n}),.lb({cram1_lb_n,cram0_lb_n}));
endmodule
