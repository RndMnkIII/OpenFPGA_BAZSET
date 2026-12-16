// SPDX-License-Identifier: GPL-3.0-or-later
// DECO16 control register file. Renderer interprets fields and raster timing later.
module deco32_tile_control(
 input wire clk,reset,wr,
 input wire [2:0] addr,
 input wire [15:0] wdata,
 input wire [1:0] mask,
 output wire [15:0] rdata,
 output wire [127:0] registers
);
 reg [15:0] regfile[0:7];
 integer i;
 assign rdata=regfile[addr];
 genvar g;
 generate for(g=0;g<8;g=g+1)begin:r
   assign registers[g*16+:16]=regfile[g];
 end endgenerate
 always @(posedge clk)begin
   if(reset)for(i=0;i<8;i=i+1)regfile[i]<=0;
   else if(wr)begin
     if(mask[0])regfile[addr][7:0]<=wdata[7:0];
     if(mask[1])regfile[addr][15:8]<=wdata[15:8];
   end
 end
endmodule
