// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall Kaneko VIEW2 register-window bus.
// MAME 0.289 kaneko_tmap.cpp: regs_r = m_regs[offset],
// regs_w = COMBINE_DATA(&m_regs[offset]); clear-on-device-start 16 words.
// Actual VIEW2 tile renderer, 0xC00000 VRAM, and raster effects NOT included.
module berlinwall_view2_reg_adapter(
    input  wire        as_n,
    input  wire        uds_n,
    input  wire        lds_n,
    input  wire        read_n,
    input  wire [23:0] cpu_byte_addr,
    output wire        selected,
    output wire        backend_write,
    output wire [3:0]  reg_word_addr,
    output wire [1:0]  byte_en,
    input  wire [15:0] backend_data,
    output wire [15:0] read_data
);
    assign selected=!as_n && (!uds_n||!lds_n) &&
      cpu_byte_addr >=24'hd00000 && cpu_byte_addr <=24'hd0001f;
    assign backend_write=selected && !read_n;
    assign reg_word_addr=cpu_byte_addr[4:1];
    assign byte_en={~uds_n,~lds_n};
    assign read_data=backend_data;
endmodule
