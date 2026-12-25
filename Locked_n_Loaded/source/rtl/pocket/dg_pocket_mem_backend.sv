// DGP005: compose legacy/expanded logical dispatch and per-chip PSRAM guards.
// Physical bank order: 0 SDRAM, 1 PSRAM0, 2 PSRAM1, 3 SRAM.
// In each packed port X, bank n occupies X[n*WIDTH +: WIDTH].
// Each native controller must hold response valid on phy_done; exact word count.
// Use only master cold reset; warm reset quiesces/drains before resetting game.
module dg_pocket_mem_backend(
 input wire clk,cold_reset,
 input wire req,write,
 input wire [24:0] addr,
 input wire [2:0] words,
 input wire [63:0] wdata,
 input wire [7:0] mask,
 output wire ready,done,fault,
 output wire [63:0] rdata,
 output wire [3:0] phy_req,phy_write,
 output wire [99:0] phy_addr,
 output wire [11:0] phy_words,
 output wire [255:0] phy_wdata,
 output wire [31:0] phy_mask,
 input wire [3:0] phy_done,phy_fault,
 input wire [255:0] phy_rdata
);
 wire [3:0] bank_req,bank_done,bank_fault;
 wire bank_write;
 wire [24:0] bank_addr;
 wire [2:0] bank_words;
 wire [63:0] bank_wdata;
 wire [7:0] bank_mask;
 wire [255:0] bank_rdata;
 dg_pocket_mem_router router(
  .clk(clk),.reset(cold_reset),
  .req(req),.write(write),.addr(addr),.words(words),.wdata(wdata),.mask(mask),
  .ready(ready),.done(done),.fault(fault),.rdata(rdata),
  .bank_req(bank_req),.bank_write(bank_write),.bank_addr(bank_addr),
  .bank_words(bank_words),.bank_wdata(bank_wdata),.bank_mask(bank_mask),
  .bank_done(bank_done),.bank_fault(bank_fault),.bank_rdata(bank_rdata)
 );
 genvar b;
 generate for(b=0;b<4;b=b+1) begin: chip
  if(b==1 || b==2) begin: psram
   wire [22:0] native_addr;
   dg_pocket_psram_guard guard(
    .clk(clk),.cold_reset(cold_reset),
    .req(bank_req[b]),.write(bank_write),.addr(bank_addr),.words(bank_words),
    .wdata(bank_wdata),.mask(bank_mask),.ready(),
    .done(bank_done[b]),.fault(bank_fault[b]),.rdata(bank_rdata[b*64+:64]),
    .native_req(phy_req[b]),.native_write(phy_write[b]),.native_addr(native_addr),
    .native_words(phy_words[b*3+:3]),.native_wdata(phy_wdata[b*64+:64]),
    .native_mask(phy_mask[b*8+:8]),.native_done(phy_done[b]),
    .native_fault(phy_fault[b]),.native_rdata(phy_rdata[b*64+:64])
   );
   assign phy_addr[b*25+:25]={2'b0,native_addr};
  end else begin: direct
   assign phy_req[b]=bank_req[b]; assign phy_write[b]=bank_write;
   assign phy_addr[b*25+:25]=bank_addr;
   assign phy_words[b*3+:3]=bank_words;
   assign phy_wdata[b*64+:64]=bank_wdata;
   assign phy_mask[b*8+:8]=bank_mask;
   assign bank_done[b]=phy_done[b]; assign bank_fault[b]=phy_fault[b];
   assign bank_rdata[b*64+:64]=phy_rdata[b*64+:64];
  end
 end endgenerate
endmodule
