// Dual-port two-plane assets for the base and Moon Cresta raster path.
// Plane length is a board descriptor, not inferred from ROM bytes.
module bazset_p005_assets #(
 parameter integer PLANE_BYTES=32768, PROM_BYTES=320
)(
 input wire [16:0] gfx_bytes,input wire clk,hold,region_we,input wire [2:0] region_id,
 input wire [15:0] region_addr,input wire [7:0] region_data,
 input wire [14:0] tile_addr,sprite_addr,
 output reg [7:0] tile0,tile1,sprite0,sprite1,
 input wire [9:0] prom_addr,output reg [7:0] prom_byte,input wire three_bpp,output reg [7:0] tile2,sprite2
);
 localparam AW=$clog2(PLANE_BYTES), PW=$clog2(PROM_BYTES);
 reg [7:0] g0[0:PLANE_BYTES-1],g1[0:PLANE_BYTES-1],g2[0:8191],prom[0:PROM_BYTES-1];
 wire gwrite=hold&&region_we&&region_id==1;
 wire pwrite=hold&&region_we&&region_id==2&&region_addr<PROM_BYTES;
 wire [15:0] plane_bytes=three_bpp?(gfx_bytes==24576?16'd8192:16'd4096):(gfx_bytes>>1); wire w0=gwrite&&region_addr<plane_bytes;
 wire w1=gwrite&&region_addr>=plane_bytes&&{1'b0,region_addr}<{plane_bytes,1'b0};
 wire w2=gwrite&&three_bpp&&{1'b0,region_addr}>={plane_bytes,1'b0}&&region_addr<gfx_bytes;
 always @(posedge clk)begin
   tile2<=three_bpp&&tile_addr<plane_bytes?g2[tile_addr[12:0]]:0;
   if(w2)g2[region_addr[12:0]]<=region_data;else sprite2<=three_bpp&&sprite_addr<plane_bytes?g2[sprite_addr[12:0]]:0;
   tile0<=tile_addr<plane_bytes?g0[tile_addr[AW-1:0]]:0;
   tile1<=tile_addr<plane_bytes?g1[tile_addr[AW-1:0]]:0;
   if(w0)g0[region_addr[AW-1:0]]<=region_data;
   else sprite0<=sprite_addr<plane_bytes?g0[sprite_addr[AW-1:0]]:0;
   if(w1)g1[AW'(region_addr-plane_bytes)]<=region_data;
   else sprite1<=sprite_addr<plane_bytes?g1[sprite_addr[AW-1:0]]:0;
   if(pwrite)prom[region_addr[PW-1:0]]<=region_data;
   else prom_byte<=prom_addr<PROM_BYTES?prom[prom_addr[PW-1:0]]:0;
 end
endmodule
