module sprite_tile_row_fetch_cached(
 input wire clk,reset,
 input wire cmd_valid,
 output wire cmd_ready,
 input wire [20:0] cmd_row_word_addr,
 input wire [3:0] cmd_first_col,cmd_last_col,
 input wire [8:0] cmd_first_x,
 input wire [5:0] cmd_palette_group,
 input wire cmd_opaque,cmd_zero,
 output wire mem_valid,
 output wire [20:0] mem_word_addr,
 input wire mem_ready,mem_reply,
 input wire [63:0] mem_rdata,
 output wire pixel_valid,
 input wire pixel_ready,
 output wire [8:0] pixel_x,
 output wire [9:0] pixel_palette_addr,
 output wire done
);
 wire inner_valid,inner_ready,inner_reply;
 wire [20:0] inner_addr;
 wire [15:0] inner_data;
 sprite_tile_row_fetch_prefetch fetch(.clk(clk),.reset(reset),.cmd_valid(cmd_valid),.cmd_ready(cmd_ready),
  .cmd_row_word_addr(cmd_row_word_addr),.cmd_first_col(cmd_first_col),.cmd_last_col(cmd_last_col),
  .cmd_first_x(cmd_first_x),.cmd_palette_group(cmd_palette_group),.cmd_opaque(cmd_opaque),.cmd_zero(cmd_zero),
  .mem_valid(inner_valid),.mem_word_addr(inner_addr),.mem_ready(inner_ready),.mem_reply(inner_reply),.mem_rdata(inner_data),
  .pixel_valid(pixel_valid),.pixel_ready(pixel_ready),.pixel_x(pixel_x),.pixel_palette_addr(pixel_palette_addr),.done(done));
 sprite_rom_row_cache cache(.clk(clk),.reset(reset),.req_valid(inner_valid),.req_addr(inner_addr),.req_ready(inner_ready),
  .reply(inner_reply),.rdata(inner_data),.ext_valid(mem_valid),.ext_addr(mem_word_addr),.ext_ready(mem_ready),.ext_reply(mem_reply),.ext_rdata(mem_rdata));
endmodule
