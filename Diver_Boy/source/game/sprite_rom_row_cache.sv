// C194: one aligned four-word graphics row, filled by a single SDRAM burst.
// Same word-level request side as D008. A miss always fills the whole row, so
// the remaining words of the row are hits and use no further SDRAM slots.
module sprite_rom_row_cache(
 input wire clk,reset,
 input wire req_valid,
 input wire [20:0] req_addr,
 output wire req_ready,
 output wire reply,
 output wire [15:0] rdata,
 output wire ext_valid,
 output wire [20:0] ext_addr,
 input wire ext_ready,ext_reply,
 input wire [63:0] ext_rdata
);
 reg [18:0] tag;
 reg row_valid,pending,hit_reply;
 reg [63:0] data;
 reg [1:0] lane;
 wire hit=row_valid&&tag==req_addr[20:2];
 wire free=!reset&&!pending&&!hit_reply;
 assign req_ready=free&&(hit||ext_ready);
 assign ext_valid=free&&req_valid&&!hit;
 assign ext_addr={req_addr[20:2],2'b00};
 // The runtime mux replies at least one cycle after acceptance.
 wire fill=ext_reply&&pending;
 assign reply=!reset&&(hit_reply||fill);
 assign rdata=hit_reply?data[16*lane+:16]:ext_rdata[16*lane+:16];
 always @(posedge clk)begin
  if(reset)begin tag<=0;row_valid<=0;pending<=0;hit_reply<=0;data<=0;lane<=0;end
  else begin
   hit_reply<=req_valid&&req_ready&&hit;
   if(req_valid&&req_ready)lane<=req_addr[1:0];
   if(ext_valid&&ext_ready)begin tag<=req_addr[20:2];row_valid<=0;pending<=1;end
   if(fill)begin data<=ext_rdata;row_valid<=1;pending<=0;end
  end
 end
endmodule
