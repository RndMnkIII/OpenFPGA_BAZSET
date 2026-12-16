// Physical lane binding for dg_pocket_mem_backend. One common 96MHz
// clock domain; clk_capture is related to clk by +2.5ns for GP2 donor PHY.
// PLL lock/cold reset synchronously released by caller; no hidden CDC.
// PSRAM conservative asynchronous exact-word accesses; SDRAM uses GP2 P012
// mobile 64MiB controller and its dedicated forwarded clock PHY.
// Native memory timing still requires board constraints and physical STA.
module dg_pocket_native_banks #(
 parameter integer POWERUP_CYCLES=20000,
 parameter integer SDRAM_INIT_NOP=20000,
 parameter bit NARROW_READ_PS0_SRAM=0
)(
 input wire clk,clk_capture,pll_locked,cold_reset,
 input wire [1:0] sdram_rd_lat_sel,
 input wire [3:0] phy_req,phy_write,phy_valid,
 input wire [99:0] phy_addr,input wire [11:0] phy_words,
 input wire [255:0] phy_wdata,input wire [31:0] phy_mask,
 output wire [3:0] phy_done,phy_fault,output wire [255:0] phy_rdata,
 output wire initialized,
 // openFPGA physical pins
 output wire [12:0] dram_a,output wire [1:0] dram_ba,
 inout wire [15:0] dram_dq,output wire [1:0] dram_dqm,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [21:16] cram0_a,inout wire [15:0] cram0_dq,
 input wire cram0_wait,
 output wire cram0_clk,cram0_adv_n,cram0_cre,cram0_ce0_n,cram0_ce1_n,
 output wire cram0_oe_n,cram0_we_n,cram0_ub_n,cram0_lb_n,
 output wire [21:16] cram1_a,inout wire [15:0] cram1_dq,
 input wire cram1_wait,
 output wire cram1_clk,cram1_adv_n,cram1_cre,cram1_ce0_n,cram1_ce1_n,
 output wire cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 wire bank_reset=cold_reset||!pll_locked;
 // PSRAM0, PSRAM1 and SRAM have the same clock/reset and startup
 // duration. Share only this saturating startup wait, not their
 // independent transaction or pin phase timers.
 localparam [15:0] ASYNC_START_RELOAD=16'(POWERUP_CYCLES-1);
 localparam integer ASYNC_START_W=(ASYNC_START_RELOAD==0)?1:$clog2({1'b0,ASYNC_START_RELOAD}+17'd1);
 reg [ASYNC_START_W-1:0] async_start_timer;
 always @(posedge clk)begin
  if(bank_reset)async_start_timer<=ASYNC_START_W'(ASYNC_START_RELOAD);
  else if(async_start_timer!=0)async_start_timer<=async_start_timer-1'b1;
 end
 wire async_start_ready=(async_start_timer==0);
 wire [3:0] init;
 assign initialized=&init;
 wire nreq,nwr;
 wire [24:0] naddr;
 wire [15:0] nwdata;
 wire [1:0] nbe,pack;
 wire [127:0] pdout;
 wire [15:0] dq_o,dq_i;
 wire dq_oe;
 dg_pocket_sdram_adapter #(.PREVALID(1),.NATIVE_HELD_DATA(1)) sd_adapter(
  .clk(clk),.cold_reset(bank_reset),.initialized(init[0]),
  .req(phy_req[0]),.write(phy_write[0]),.request_prevalid(phy_valid[0]),.addr(phy_addr[0+:25]),.words(phy_words[0+:3]),
  .wdata(phy_wdata[0+:64]),.mask(phy_mask[0+:8]),.done(phy_done[0]),.fault(phy_fault[0]),
  .rdata(phy_rdata[0+:64]),.native_req(nreq),.native_write(nwr),.native_addr(naddr),
  .native_wdata(nwdata),.native_be(nbe),.native_ack(pack[0]),.native_rdata(pdout[0+:64])
 );
 // NP=2 avoids the zero-width arbiter corner of the inherited NP=1
 // parameterization; second port unused and can be constant-pruned.
 kaneko_sdram #(.COL_BITS(10),.ROW_BITS(13),.BA_BITS(2),.NP(2),.POCKET_PORT0_ONLY(1),.FAST_PORT0_IDLE(1),
   .CL(3),.INIT_NOP(SDRAM_INIT_NOP),.ACK_HOLD(2)) sd(
  .clk(clk),.rst_n(!bank_reset),.ready(init[0]),.rd_lat_sel(sdram_rd_lat_sel),
  .deadline_boost(1'b0),.gp2_p0_fair_mode(1'b0),
  .sd_cke(dram_cke),.sd_cs_n(),.sd_ras_n(dram_ras_n),.sd_cas_n(dram_cas_n),
  .sd_we_n(dram_we_n),.sd_ba(dram_ba),.sd_a(dram_a),.sd_dqm(dram_dqm),
  .sd_dq_o(dq_o),.sd_dq_oe(dq_oe),.sd_dq_i(dq_i),
  .wr_req(1'b0),.wr_addr(25'b0),.wr_din(16'b0),.wr_be(2'b0),.wr_ack(),
  .p_req({1'b0,nreq}),.p_we({1'b0,nwr}),.p_addr({25'b0,naddr}),
  .p_din({16'b0,nwdata}),.p_be({2'b0,nbe}),.p_dout(pdout),.p_ack(pack),
  .dbg_req(),.dbg_grant()
 );
 gp2_pocket_sdram_phy_p012 sd_phy(.clk_fast(clk),.clk_capture(clk_capture),
  .pll_locked(pll_locked&&!cold_reset),.dq_out(dq_o),.dq_oe(dq_oe),
  .dram_dq(dram_dq),.dram_clk(dram_clk),.dq_in(dq_i));
 wire [22:0] p0a,p1a,sa;
 assign cram0_a=p0a[21:16];assign cram1_a=p1a[21:16];assign sram_a=sa[16:0];
 dg_pocket_async_bank #(.PSRAM(1),.POWERUP_CYCLES(POWERUP_CYCLES),.FAST_TERMINAL(1),.SHARED_POWERUP_TIMER(1),.READ32_ONLY(NARROW_READ_PS0_SRAM)) ps0(
  .clk(clk),.cold_reset(bank_reset),.req(phy_req[1]),.write(phy_write[1]),.request_prevalid(phy_valid[1]),
  .addr(phy_addr[25+:25]),.words(phy_words[3+:3]),.wdata(phy_wdata[64+:64]),.mask(phy_mask[8+:8]),
  .shared_powerup_ready(async_start_ready),
  .done(phy_done[1]),.fault(phy_fault[1]),.rdata(phy_rdata[64+:64]),.initialized(init[1]),
  .pin_addr(p0a),.pin_dq(cram0_dq),.pin_clk(cram0_clk),.pin_cre(cram0_cre),.pin_adv_n(cram0_adv_n),
  .pin_ce_n({cram0_ce1_n,cram0_ce0_n}),.pin_oe_n(cram0_oe_n),.pin_we_n(cram0_we_n),
  .pin_ub_n(cram0_ub_n),.pin_lb_n(cram0_lb_n)
 );
 dg_pocket_async_bank #(.PSRAM(1),.POWERUP_CYCLES(POWERUP_CYCLES),.FAST_TERMINAL(1),.SHARED_POWERUP_TIMER(1)) ps1(
  .clk(clk),.cold_reset(bank_reset),.req(phy_req[2]),.write(phy_write[2]),.request_prevalid(phy_valid[2]),
  .addr(phy_addr[50+:25]),.words(phy_words[6+:3]),.wdata(phy_wdata[128+:64]),.mask(phy_mask[16+:8]),
  .shared_powerup_ready(async_start_ready),
  .done(phy_done[2]),.fault(phy_fault[2]),.rdata(phy_rdata[128+:64]),.initialized(init[2]),
  .pin_addr(p1a),.pin_dq(cram1_dq),.pin_clk(cram1_clk),.pin_cre(cram1_cre),.pin_adv_n(cram1_adv_n),
  .pin_ce_n({cram1_ce1_n,cram1_ce0_n}),.pin_oe_n(cram1_oe_n),.pin_we_n(cram1_we_n),
  .pin_ub_n(cram1_ub_n),.pin_lb_n(cram1_lb_n)
 );
 dg_pocket_async_bank #(.PSRAM(0),.POWERUP_CYCLES(POWERUP_CYCLES),.FAST_TERMINAL(1),.SHARED_POWERUP_TIMER(1),.READ32_ONLY(NARROW_READ_PS0_SRAM)) sram(
  .clk(clk),.cold_reset(bank_reset),.req(phy_req[3]),.write(phy_write[3]),.request_prevalid(phy_valid[3]),
  .addr(phy_addr[75+:25]),.words(phy_words[9+:3]),.wdata(phy_wdata[192+:64]),.mask(phy_mask[24+:8]),
  .shared_powerup_ready(async_start_ready),
  .done(phy_done[3]),.fault(phy_fault[3]),.rdata(phy_rdata[192+:64]),.initialized(init[3]),
  .pin_addr(sa),.pin_dq(sram_dq),.pin_clk(),.pin_cre(),.pin_adv_n(),.pin_ce_n(),
  .pin_oe_n(sram_oe_n),.pin_we_n(sram_we_n),.pin_ub_n(sram_ub_n),.pin_lb_n(sram_lb_n)
 );
 // cram*_wait intentionally unused in asynchronous mode. Synchronous burst
 // mode requires a separate qualified configuration and WAIT-aware controller.
endmodule
