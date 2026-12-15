// LEAN ORIGINAL GALAXIAN BOARD specialization; retain only standard 2bpp modes 0..3.
// Do not use with derivative boards; same public ports for migration.
// BAZSET independent background tile fetch pipeline, base board only.
// Hardware reference: MAME galaxian.cpp / galaxian_v.cpp, BSD-3-Clause,
// pinned afb4e147df7f6bed9d872664387fe07bf7dbbf4d.
// No game data or legacy FPGA code. Each external read port has one-clock latency.
// Column attributes are packed {color byte, scroll byte}; plane data separate.
// Coordinate orientation, sprites, palette, stars and final compositing are separate gates.
module bazset_shared_tile_pipe(
 input wire rack_mode,input wire [2:0] rack_bank,input wire frogger,clk,reset,request,
 input wire [7:0] x,y,
 output wire [4:0] attr_col,
 input wire [15:0] attr_data,
 output wire [9:0] tile_addr,
 input wire [7:0] tile_code,
 input wire [3:0] gfx_mode,input wire [4:0] gfx_bank,output wire [14:0] gfx_addr,
 input wire [7:0] plane0,plane1,
 output wire valid,
 output wire [4:0] color_index,
 output wire [7:0] out_x,out_y,input wire three_bpp,input wire [7:0] plane2,input wire mariner_bank,input wire harem_bank,input wire nam,input wire scorp,input wire [7:0] row_attr,input wire wide_bank,input wire board119,dam,dam_graphics,output wire gfx_request
);
 reg va,vb,vc;
 reg [7:0] xa,ya,xb,yb,xc,yc;
 reg [2:0] row_b,color_b,color_c; reg [7:0] attr_b; wire [9:0] mapped_tile;
 wire [7:0] sy=ya+attr_data[7:0];
 assign attr_col=x[7:3];
 assign tile_addr={sy[7:3],xa[7:3]};
 bazset_gfx_code_mapper map(gfx_mode,gfx_bank,tile_code,attr_b,6'd0,8'd0,mapped_tile,);

 assign gfx_addr={2'b00,mapped_tile,row_b};
 assign valid=vc;assign gfx_request=vb;
 assign color_index={color_c,plane0[7-xc[2:0]],plane1[7-xc[2:0]]};
 assign out_x=xc;assign out_y=yc;
 always @(posedge clk) begin
   if(reset) begin
     va<=0;vb<=0;vc<=0;xa<=0;ya<=0;xb<=0;yb<=0;xc<=0;yc<=0;
     row_b<=0;attr_b<=0;color_b<=0;color_c<=0;
   end else begin
     va<=request;xa<=x;ya<=y;
     vb<=va;xb<=xa;yb<=ya;row_b<=sy[2:0];color_b<=attr_data[10:8];attr_b<=attr_data[15:8];
     vc<=vb;xc<=xb;yc<=yb;color_c<=color_b;
   end
 end
endmodule



