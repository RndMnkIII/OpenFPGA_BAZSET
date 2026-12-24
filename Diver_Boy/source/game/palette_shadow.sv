// Compact authoritative palette mirror: 1024 x 12-bit xBGR444.
// CPU snoop includes startup zeroes; ignored top nibble does not affect color.
// Separate byte-lane banks infer small synchronous RAM, no bulk reset.
module palette_shadow(
 input wire clk,
 input wire write_valid,input wire[20:0]write_addr,input wire[15:0]write_data,input wire[1:0]write_be,
 input wire[9:0]pixel_index,
 output wire[7:0]red,green,blue
);
 wire selected=write_valid&&write_addr>=21'h13e000&&write_addr<21'h13e400;
 reg[7:0]low[0:1023];reg[3:0]high[0:1023];
 reg[7:0]lr;reg[3:0]hr;
 always @(posedge clk)begin
  if(selected&&write_be[0])low[write_addr[9:0]]<=write_data[7:0];
  if(selected&&write_be[1])high[write_addr[9:0]]<=write_data[11:8];
  lr<=low[pixel_index];hr<=high[pixel_index];
 end
 assign red={lr[3:0],lr[3:0]};
 assign green={lr[7:4],lr[7:4]};
 assign blue={hr,hr};
endmodule
