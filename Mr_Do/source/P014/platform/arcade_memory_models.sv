// Generic memory boundary models. No embedded data or game-specific logic.
// Collision between independent clock ports at the same address is undefined.
module arcade_sdp_memory #(parameter AW=8,DW=8,INIT_ZERO=0)(
 input wire wrclk,wr_en,input wire [AW-1:0] wraddr,input wire [DW-1:0] din,
 input wire rdclk,input wire [AW-1:0] rdaddr,output reg [DW-1:0] dout);
 (* ramstyle="M10K" *) reg [DW-1:0] mem[0:(1<<AW)-1];
 integer init_i; initial if(INIT_ZERO) for(init_i=0;init_i<(1<<AW);init_i=init_i+1) mem[init_i]=0;
 always @(posedge wrclk) if(wr_en) mem[wraddr]<=din;
 always @(posedge rdclk) dout<=mem[rdaddr];
endmodule

module arcade_tdp_memory #(parameter AW=8,DW=8,INIT_ZERO=0)(
 input wire clk_a,we_a,input wire [AW-1:0] addr_a,input wire [DW-1:0] din_a,output reg [DW-1:0] dout_a,
 input wire clk_b,we_b,input wire [AW-1:0] addr_b,input wire [DW-1:0] din_b,output reg [DW-1:0] dout_b);
 (* ramstyle="M10K" *) reg [DW-1:0] mem[0:(1<<AW)-1];
 integer init_i; initial if(INIT_ZERO) for(init_i=0;init_i<(1<<AW);init_i=init_i+1) mem[init_i]=0;
 // Same-port write-through; no claim about mixed-port concurrent access.
 always @(posedge clk_a) begin
   if(we_a) begin mem[addr_a]<=din_a;dout_a<=din_a;end
   else dout_a<=mem[addr_a];
 end
 always @(posedge clk_b) begin
   if(we_b) begin mem[addr_b]<=din_b;dout_b<=din_b;end
   else dout_b<=mem[addr_b];
 end
endmodule


