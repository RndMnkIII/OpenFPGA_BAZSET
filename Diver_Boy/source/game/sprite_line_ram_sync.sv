// C194: eight 512-pixel line banks.
// Single synchronous read/single write line buffer. Read data has no reset;
// caller gates validity after the registered read. Separate enables/muxed
// write port match Cyclone V M10K inference templates.
module sprite_line_ram_sync(
 input wire clk,read_en,write_en,
 input wire [11:0] read_addr,write_addr,
 input wire [9:0] write_data,
 output reg [9:0] read_data
);
 (* ramstyle="M10K, no_rw_check" *) reg[9:0] mem[0:4095];
 always @(posedge clk) begin
  if(write_en)mem[write_addr]<=write_data;
  if(read_en)read_data<=mem[read_addr];
 end
endmodule
