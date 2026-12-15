// U1852 M310 dedicated 81x64 x2 true synchronous line RAM per original BG15 plane.
// Required for Quartus Cyclone V M10K: prevent 4*2*81*64 flop explosion.
// One WRITE port, independent registered READ port per bank. No reset RAM contents.
// Compatible with Icarus, Verilator and Quartus 17.0.2; simple dual port inference.
// No memory bypass or changed original program ROM. Source in core directory.
module gp2_bg15_double_line_m10k_m310(
 input wire clk,
 input wire [6:0]read_addr,
 output reg [63:0]read0,read1,
 input wire wr0,wr1,
 input wire [6:0]write_addr,
 input wire [63:0]write_data
);
(* ramstyle="M10K, no_rw_check" *) reg [63:0] bank0[0:80];
(* ramstyle="M10K, no_rw_check" *) reg [63:0] bank1[0:80];
always @(posedge clk) begin
 read0 <= bank0[read_addr];
 read1 <= bank1[read_addr];
 if(wr0)bank0[write_addr]<=write_data;
 if(wr1)bank1[write_addr]<=write_data;
end
endmodule
