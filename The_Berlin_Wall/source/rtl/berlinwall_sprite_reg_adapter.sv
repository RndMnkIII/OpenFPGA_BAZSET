// SPDX-License-Identifier: GPL-3.0-only
// BW-002 sprite-register bus adapter to the shared VU-002 register backend.
// MAME berlwall_spriteregs_r/w: offset & 4 => reads 0, writes ignored;
// otherwise bitswap<8>(offset,7,6,5,2,4,3,1,0).
// Real sprite register DATA must come from renderer backend, NOT invented here.
module berlinwall_sprite_reg_adapter(
 input  wire [23:0] cpu_byte_addr,
 input  wire        as_n,uds_n,lds_n,read_n,
 input  wire [15:0] sprite_backend_read,
 output wire        selected,
 output wire        backend_selected,
 output wire        backend_write,
 output wire [7:0]  backend_reg_word,
 output wire [1:0]  backend_byte_en,
 output wire [15:0] cpu_read_data
);
 wire [7:0] board_offset = (cpu_byte_addr-24'h600000)>>1;
 wire [15:0] unused_ram_word;
 wire backend_enable;
 kaneko_bw002_sprite_address u_mame_exact_bw002_address(
  .ram_word_offset(16'd0),.reg_word_offset(board_offset),
  .physical_ram_word(unused_ram_word),.physical_reg_word(backend_reg_word),
  .reg_enable(backend_enable));
 assign selected = !as_n && (!uds_n || !lds_n) &&
                   cpu_byte_addr>=24'h600000 && cpu_byte_addr<=24'h60003f;
 assign backend_selected = selected && backend_enable;
 assign backend_write=backend_selected && !read_n;
 assign backend_byte_en={~uds_n,~lds_n};
 assign cpu_read_data=backend_enable ? sprite_backend_read:16'h0000;
endmodule
