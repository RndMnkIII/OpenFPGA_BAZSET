// GPL-3.0; P063 candidate only, no live-stage or release use.
// Dedicated CPU-visible logical bank3 main palette RAM (not renderer palette).
// All other SRAM addresses (including both Blandia PAL2 ranges and holes)
// still use baseline cache+external SRAM. Optional nesting with P062 WRAM80.
// Global SRAM init, not per-game reset, clears the local aperture.
module seta_pocket_sram_fast_palette #(
 parameter integer CLEAR_ON_RESET=1,
 parameter [16:0] CLEAR_LAST=17'h1ffff,
 parameter integer INDEX_BITS=7,
 parameter integer HOT_WRAM80=0,
 parameter integer HIGH16=1,
 parameter integer HIGH32=0
)(
 input wire clk,reset,req,we,input wire [16:0] addr,
 input wire [15:0] wdata,input wire uds,lds,
 output wire [15:0] rdata,output wire busy,ready,initialized,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 localparam ENABLED=(CLEAR_ON_RESET!=0)&&(CLEAR_LAST==17'h1ffff);
 // Main palette bytes 0400..0fff => logical bank3 words 18200..187ff.
 // Physical address predicate is profile-independent; never aliases render RAM.
 wire pal_select=ENABLED&&(addr[16:11]==6'h30)&&(|addr[10:9]);
 wire pal_clear,backend_ready,backend_init;
 wire [15:0] pal_q,backend_q;
 reg pal_last_read=0;
 assign ready=backend_ready&&!pal_clear;
 assign initialized=backend_init&&!pal_clear;
 assign busy=!ready||req;
 wire accept=req&&ready;
 wire backend_req=accept&&!pal_select;
 assign rdata=pal_last_read?pal_q:backend_q;
 always @(posedge clk)
  if(reset) pal_last_read<=0;
  else if(accept&&!we) pal_last_read<=pal_select;
 generate if(ENABLED) begin: shadow
  seta_fast_palette_bank words (
   .clk(clk),.reset(reset),.access(accept&&pal_select),.we(we),.addr(addr[10:0]),
   .wdata(wdata),.uds(uds),.lds(lds),.rdata(pal_q),.clearing(pal_clear));
 end else begin: disabled
  assign pal_clear=0; assign pal_q=0;
 end endgenerate

 // Exactly one lower controller drives pins; existing full SRAM init retained.
 generate if(HOT_WRAM80!=0)begin: wram_backend
  seta_pocket_sram_hot_wram80 #(.CLEAR_ON_RESET(CLEAR_ON_RESET),.CLEAR_LAST(CLEAR_LAST),
   .INDEX_BITS(INDEX_BITS),.HIGH16(HIGH16),.HIGH32(HIGH32)) backend (
   .clk(clk),.reset(reset),.req(backend_req),.we(we),.addr(addr),.wdata(wdata),
   .uds(uds),.lds(lds),.rdata(backend_q),.busy(),.ready(backend_ready),
   .initialized(backend_init),.sram_a(sram_a),.sram_dq(sram_dq),
   .sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
 end else begin: cached_backend
  seta_pocket_sram_cached #(.CLEAR_ON_RESET(CLEAR_ON_RESET),.CLEAR_LAST(CLEAR_LAST),
   .INDEX_BITS(INDEX_BITS)) backend (
   .clk(clk),.reset(reset),.req(backend_req),.we(we),.addr(addr),.wdata(wdata),
   .uds(uds),.lds(lds),.rdata(backend_q),.busy(),.ready(backend_ready),
   .initialized(backend_init),.sram_a(sram_a),.sram_dq(sram_dq),
   .sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
 end endgenerate
endmodule

module seta_fast_palette_bank (
 input wire clk,reset,access,we,input wire [10:0] addr,
 input wire [15:0] wdata,input wire uds,lds,
 output reg [15:0] rdata,output reg clearing=1
);
 // Natural 2K addressing avoids an adder. Only 0x200..0x7ff can be selected.
 // Both lanes clear in parallel with the whole external chip.
 reg [10:0] ci=11'h200;
 wire [10:0] mem_addr=clearing?ci:addr;
 wire [15:0] mem_data=clearing?16'b0:wdata;
 wire lo_we=!reset&&(clearing||(access&&we&&lds));
 wire hi_we=!reset&&(clearing||(access&&we&&uds));
 wire rd_en=!reset&&!clearing&&access&&!we;
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] low [0:2047];
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] high[0:2047];
 always @(posedge clk) begin
   if(lo_we) low[mem_addr]<=mem_data[7:0];
   else if(rd_en) rdata[7:0]<=low[mem_addr];
 end
 always @(posedge clk) begin
   if(hi_we) high[mem_addr]<=mem_data[15:8];
   else if(rd_en) rdata[15:8]<=high[mem_addr];
 end
 always @(posedge clk)begin
  if(reset)begin clearing<=1;ci<=11'h200;end
  else if(clearing)begin
   if(&ci)clearing<=0;
   else ci<=ci+1'b1;
  end
 end
endmodule
