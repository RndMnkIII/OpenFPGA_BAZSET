// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02 Pocket platform memory fabric, no physical PHY or APF dependencies.
// The B96 game/loader/clear owner still supplies one held Port-A transaction.
// MR_FGFB/MR_BGFB route to coherent PSRAM0; MR_ZIP_AUX remains in SDRAM.
module expro02_pocket_memory_fabric(
 input logic clk,reset,
 input logic [22:0] a_addr,input logic a_we,input logic [1:0] a_be,input logic [15:0] a_din,
 input logic a_req,a_new,output logic a_ack,output logic [15:0] a_dout,output logic owner_idle,
 output logic [22:0] ext_a_addr,output logic ext_a_we,output logic [1:0] ext_a_be,
 output logic [15:0] ext_a_din,output logic ext_a_req,ext_a_new,
 input logic ext_a_ack,input logic [15:0] ext_a_dout,input logic ext_idle,
 input logic prime_valid,input logic [7:0] prime_y,output logic prime_ready,
 input logic prefetch_valid,input logic [7:0] prefetch_y,output logic fill_busy,
 input logic [15:0] pixel_addr,output logic [31:0] pixel_data,output logic pixel_valid,
 output logic deadline_fault,
 output logic ps0_req,ps0_wr,output logic [16:0] ps0_addr,output logic [4:0] ps0_count,
 output logic [15:0] ps0_wdata,output logic [1:0] ps0_be,
 input logic ps0_ready,ps0_rsp,input logic [15:0] ps0_rdata,
 input logic hist_rd,hist_wr,input logic [28:0] hist_addr,input logic [7:0] hist_count,
 input logic [63:0] hist_wdata,output logic hist_busy,hist_rvalid,output logic [63:0] hist_rdata,
 output logic ps1_req,ps1_wr,output logic [16:0] ps1_addr,output logic [15:0] ps1_wdata,
 input logic ps1_ready,ps1_rsp,input logic [15:0] ps1_rdata,output logic transport_fault,
 output logic [7:0] ps1_count,output logic [255:0] ps1_burst_wdata,
 output logic history_drained,
 input logic guest_hist_rd,guest_hist_wr,output logic guest_hist_busy
);
 // 0x580000..0x59ffff word addresses, exactly the 2*65536 bitmap words.
 wire local_a=(a_addr[22:17]==6'h2c);
 logic local_busy,blocked,pending_new,last_local;
 wire cache_ready,local_ack;
 wire [15:0] local_q;
 wire local_offer=a_req&&local_a&&!local_busy&&(!blocked||a_new||pending_new);
 assign ext_a_addr=a_addr;assign ext_a_we=a_we;assign ext_a_be=a_be;assign ext_a_din=a_din;
 assign ext_a_req=a_req&&!local_a&&!local_busy;
 assign ext_a_new=a_new&&!local_a&&!local_busy;
 assign a_ack=local_ack||ext_a_ack;
 assign a_dout=(local_ack||(!ext_a_ack&&last_local))?local_q:ext_a_dout;
 assign owner_idle=ext_idle&&!local_busy&&!local_ack&&!ext_a_ack;
 always_ff @(posedge clk)begin
  if(reset)begin local_busy<=0;blocked<=0;pending_new<=0;last_local<=0;deadline_fault<=0;end
  else begin
   if(!a_req||!local_a)begin blocked<=0;pending_new<=0;end
   else if(a_new)pending_new<=1;
   if(local_offer&&cache_ready)begin local_busy<=1;blocked<=1;pending_new<=0;end
   if(local_ack)local_busy<=0;
   if(local_ack||ext_a_ack)last_local<=local_ack;
   if(prefetch_valid&&(!prime_ready||prime_valid))deadline_fault<=1;
  end
 end
 wire mem_req,mem_wr,mem_ready,mem_rsp;wire [15:0] mem_addr;
 wire [31:0] mem_wdata,mem_rdata;wire [3:0] mem_be;wire [4:0] mem_count;
 wire bitmap_fault,history_fault;
 assign transport_fault=bitmap_fault||history_fault;
 expro02_pocket_bitmap_burst_cache cache(
  .clk(clk),.reset(reset),.prefetch_valid(prime_valid||prefetch_valid),.prefetch_y(prime_valid?prime_y:prefetch_y),
  .prefetch_ready(prime_ready),.fill_busy(fill_busy),
  .pix_addr(pixel_addr),.pix_data(pixel_data),.pix_valid(pixel_valid),
  .cpu_valid(local_offer),.cpu_addr(a_addr[16:0]),.cpu_write(a_we),.cpu_be(a_be),.cpu_wdata(a_din),
  .cpu_ready(cache_ready),.cpu_ack(local_ack),.cpu_rdata(local_q),
  .mem_req(mem_req),.mem_write(mem_wr),.mem_addr(mem_addr),.mem_count(mem_count),.mem_wdata(mem_wdata),.mem_be(mem_be),
  .mem_ready(mem_ready),.mem_rsp(mem_rsp),.mem_rdata(mem_rdata));
 expro02_pocket_bitmap_burst_bridge bmp(
  .clk(clk),.reset(reset),.req(mem_req),.wr(mem_wr),.addr(mem_addr),.count(mem_count),.wdata(mem_wdata),.be(mem_be),
  .ready(mem_ready),.rsp(mem_rsp),.rdata(mem_rdata),.phy_req(ps0_req),.phy_wr(ps0_wr),.phy_addr(ps0_addr),
  .phy_count(ps0_count),.phy_wdata(ps0_wdata),.phy_be(ps0_be),.phy_ready(ps0_ready),.phy_rsp(ps0_rsp),.phy_rdata(ps0_rdata),.fault(bitmap_fault));
 expro02_pocket_psram_history_bridge hist(
  .clk(clk),.reset(reset),.hist_rd(hist_rd),.hist_wr(hist_wr),.hist_addr(hist_addr),.hist_count(hist_count),
  .hist_wdata(hist_wdata),.hist_busy(hist_busy),.hist_rvalid(hist_rvalid),.hist_rdata(hist_rdata),
  .phy_req(ps1_req),.phy_write(ps1_wr),.phy_addr(ps1_addr),.phy_wdata(ps1_wdata),.phy_count(ps1_count),.phy_burst_wdata(ps1_burst_wdata),
  .phy_ready(ps1_ready),.phy_rsp(ps1_rsp),.phy_rdata(ps1_rdata),.fault(history_fault),.history_drained(history_drained),
  .guest_hist_rd(guest_hist_rd),.guest_hist_wr(guest_hist_wr),.guest_hist_busy(guest_hist_busy));
endmodule
