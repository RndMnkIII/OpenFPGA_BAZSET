// U724 TEST ONLY: visible MAME BG15 CPU sub WRAM layout:
// CPU sub BG15 source word [0x20000+(x<<11)+y] is column-major.
// Writable row-major display mirror at physical SDRAM 52MiB (word 0x1a00000).
// A real owner must write BOTH original and mirror before acknowledging the
// 68000 operation, preserving byte strobe and loader/startup gates.
module gp2_bg15_visible_write_mirror (
 input wire [23:1] sub_addr,
 input wire sub_cs_bg15,
 input wire sub_as_n,sub_rw_n,sub_uds_n,sub_lds_n,
 input wire gp2_active,game_ready,ioctl_download,
 output wire valid_mirror_write,
 output wire [24:0] mirror_sdram_word,
 output wire [1:0] mirror_be
);
wire[24:0] offset={2'b0,sub_addr}-25'h200000;
wire addr_range=sub_addr>=23'h200000&&sub_addr<=23'h2fffff;
wire has_mame_image=offset>=25'h020000;
wire[24:0] pixel_idx=offset-25'h020000;
wire[8:0] pix_x=pixel_idx[19:11];
wire[10:0] pix_y=pixel_idx[10:0];
assign valid_mirror_write=gp2_active&&game_ready&&!ioctl_download&&
 !sub_as_n&&!sub_rw_n&&(!sub_uds_n||!sub_lds_n)&&
 sub_cs_bg15&&addr_range&&has_mame_image&&pix_x<9'd320&&pix_y<11'd240;
assign mirror_sdram_word=25'h1a00000+({14'd0,pix_y}*25'd320+{16'd0,pix_x});
assign mirror_be={!sub_uds_n,!sub_lds_n};
endmodule
