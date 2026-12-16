
// GPL-3.0. Write-through cache plus the unchanged physical SRAM boundary.
// Keep cache and physical cold-reset cohort identical; no bypass writers.
module seta_pocket_sram_cached #(
 parameter integer CLEAR_ON_RESET=1,
 parameter [16:0] CLEAR_LAST=17'h1ffff,
 parameter integer INDEX_BITS=7
)(
 input wire clk,reset,req,we,input wire [16:0] addr,
 input wire [15:0] wdata,input wire uds,lds,
 output wire [15:0] rdata,output wire busy,ready,initialized,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 wire backend_ready,backend_init,backend_req,backend_we,backend_uds,backend_lds;
 wire [16:0] backend_addr;
 wire [15:0] backend_wdata,backend_rdata;
 // backend_ready includes physical clearing; cache reset clear is shorter.
 assign initialized=backend_init;
 seta_sram_cache #(.INDEX_BITS(INDEX_BITS)) cache (
  .clk(clk),.reset(reset),.req(req),.we(we),.addr(addr),.wdata(wdata),
  .uds(uds),.lds(lds),.rdata(rdata),.busy(busy),.ready(ready),
  .backend_initialized(backend_init),.backend_ready(backend_ready),
  .backend_req(backend_req),.backend_we(backend_we),.backend_addr(backend_addr),
  .backend_wdata(backend_wdata),.backend_uds(backend_uds),.backend_lds(backend_lds),
  .backend_rdata(backend_rdata)
 );
 seta_pocket_sram #(.CLEAR_ON_RESET(CLEAR_ON_RESET),.CLEAR_LAST(CLEAR_LAST)) physical (
  .clk(clk),.reset(reset),.req(backend_req),.we(backend_we),.addr(backend_addr),
  .wdata(backend_wdata),.uds(backend_uds),.lds(backend_lds),.rdata(backend_rdata),
  .busy(),.ready(backend_ready),.initialized(backend_init),
  .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),
  .sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n)
 );
endmodule
