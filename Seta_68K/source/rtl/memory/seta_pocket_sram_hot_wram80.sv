// GPL-3.0. P062 SOURCE-ONLY larger static fast-WRAM prototype / NO PROMOTION.
// Full normalized low 64KiB, optional high 16/32KiB of 128KiB main WRAM.
// No runtime partition switching, no write-back, no cache alias, no external
// access to hot addresses except unchanged full-chip cold clear. WRAM2/NVRAM
// and palette/XRAM always use existing physical controller.
module seta_pocket_sram_hot_wram80 #(
 parameter integer CLEAR_ON_RESET=1,
 parameter [16:0] CLEAR_LAST=17'h1ffff,
 parameter integer INDEX_BITS=7,
 parameter integer HIGH16=1,
 parameter integer HIGH32=0
)(
 input wire clk,reset,req,we,input wire [16:0] addr,
 input wire [15:0] wdata,input wire uds,lds,
 output wire [15:0] rdata,output wire busy,ready,initialized,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 localparam HOT_ENABLED=(CLEAR_ON_RESET!=0)&&(CLEAR_LAST==17'h1ffff);
 wire lo_select,hi_select,lo_clear,hi_clear;
 wire [15:0] lo_rdata,hi_rdata,cache_rdata;
 wire cache_ready,cache_initialized;
 wire clearing=lo_clear||hi_clear;
 reg [1:0] last_read=0; // 00 external, 01 low, 10 high
 assign initialized=cache_initialized&&!clearing;
 assign ready=cache_ready&&!clearing;
 assign busy=!ready||req;
 wire accept=req&&ready;
 assign rdata=(last_read==2'd1)?lo_rdata:(last_read==2'd2)?hi_rdata:cache_rdata;
 always @(posedge clk)
  if(reset)last_read<=2'd0;
  else if(accept&&!we)last_read<=lo_select?2'd1:hi_select?2'd2:2'd0;
 generate if(HOT_ENABLED)begin: low_bank
  assign lo_select=!addr[16]&&!addr[15]; // 00000..07fff WORD addresses (64KiB)
  seta_hot_wram_bank #(.WORD_BITS(15)) mem (
   .clk(clk),.reset(reset),.access(accept&&lo_select),.we(we),.addr(addr[14:0]),
   .wdata(wdata),.uds(uds),.lds(lds),.rdata(lo_rdata),.clearing(lo_clear));
 end else begin: no_low
  assign lo_select=0;assign lo_clear=0;assign lo_rdata=0;
 end endgenerate
 generate if(HOT_ENABLED && HIGH16!=0)begin: high_bank
  localparam HI_BITS=(HIGH32!=0)?14:13;
  // HIGH32 selects c000..ffff; original HIGH16 selects e000..ffff.
  assign hi_select=!addr[16]&&((HIGH32!=0)?(&addr[15:14]):(&addr[15:13]));
  seta_hot_wram_bank #(.WORD_BITS(HI_BITS)) mem (
   .clk(clk),.reset(reset),.access(accept&&hi_select),.we(we),.addr(addr[HI_BITS-1:0]),
   .wdata(wdata),.uds(uds),.lds(lds),.rdata(hi_rdata),.clearing(hi_clear));
 end else begin: no_high
  assign hi_select=0;assign hi_clear=0;assign hi_rdata=0;
 end endgenerate
 // All physical banks and cold clear behavior remain exactly legacy.
 // If partial/no clear is selected both hot banks compile out.
 seta_pocket_sram_cached #(.CLEAR_ON_RESET(CLEAR_ON_RESET),.CLEAR_LAST(CLEAR_LAST),.INDEX_BITS(INDEX_BITS)) legacy (
   .clk(clk),.reset(reset),.req(req&&!lo_select&&!hi_select&&!clearing),.we(we),
   .addr(addr),.wdata(wdata),.uds(uds),.lds(lds),
   .rdata(cache_rdata),.busy(),.ready(cache_ready),.initialized(cache_initialized),
   .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),
   .sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n)
 );
endmodule

// One synchronously read, byte-lane-written static aperture. All words clear
// once at same physical cold init; local clear overlaps full physical clear.
// Reads return a registered value; writes leave previous read result intact.
module seta_hot_wram_bank #(parameter integer WORD_BITS=15)(
 input wire clk,reset,access,we,input wire [WORD_BITS-1:0] addr,
 input wire [15:0] wdata,input wire uds,lds,
 output reg [15:0] rdata,output reg clearing=1
);
 localparam WORDS=1<<WORD_BITS;
 reg [WORD_BITS-1:0] clear_index=0;
 // P065: one physical address and one write site per byte lane.
 // No simultaneous read/write; explicitly preserve previous read on writes.
 wire [WORD_BITS-1:0] mem_addr=clearing?clear_index:addr;
 wire [15:0] mem_data=clearing?16'b0:wdata;
 wire lo_we=!reset&&(clearing||(access&&we&&lds));
 wire hi_we=!reset&&(clearing||(access&&we&&uds));
 wire rd_en=!reset&&!clearing&&access&&!we;
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] lo [0:WORDS-1];
 (* ramstyle="M10K, no_rw_check" *) reg [7:0] hi [0:WORDS-1];
 always @(posedge clk) begin
   if(lo_we) lo[mem_addr]<=mem_data[7:0];
   else if(rd_en) rdata[7:0]<=lo[mem_addr];
 end
 always @(posedge clk) begin
   if(hi_we) hi[mem_addr]<=mem_data[15:8];
   else if(rd_en) rdata[15:8]<=hi[mem_addr];
 end
 always @(posedge clk)begin
  if(reset)begin clearing<=1;clear_index<=0;end
  else if(clearing)begin
   if(&clear_index)clearing<=0;
   else clear_index<=clear_index+1'b1;
  end
 end
endmodule
