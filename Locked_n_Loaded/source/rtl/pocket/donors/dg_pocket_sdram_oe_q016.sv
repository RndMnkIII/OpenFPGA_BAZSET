// Q016 isolated OE candidate. No extra pipeline stage and no enable/load.
// The controller's rst_n is derived from the same bank_reset as the former
// output gate. Async assertion ensures the pins release even if CLK stops;
// production bank_reset release is synchronized by four bank clock edges.
module dg_pocket_sdram_oe_q016(input wire clk,rst_n,write_strobe,output reg oe);
  always @(posedge clk or negedge rst_n)
    if(!rst_n) oe<=1'b0;
    else oe<=write_strobe;
endmodule
