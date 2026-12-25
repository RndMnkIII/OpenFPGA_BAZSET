`ifdef JTFRAME_SRAM
    output    [16:0]  sram_addr,
    output    [15:0]  sram_din,
    input     [15:0]  sram_dout,
    output            sram_wen,
    output    [ 1:0]  sram_dsn,
    input             sram_ok,
`endif
    input v1_cen, v0_cen, // 17181818 = 96000000*63/352 Hz 

    // Audio channels
    output signed [15:0] pcm_l,
    output signed [15:0] pcm_r,
    // Memory ports
`ifdef JTFRAME_SDRAM_XL
    input   [23:0]  prog_addr,
`elsif JTFRAME_SDRAM_LARGE
    input   [22:0]  prog_addr,
`else
    input   [21:0]  prog_addr,
`endif
    input   [ 7:0]  prog_data,
    input           prog_we,
    input   [ 1:0]  prog_ba,
`ifdef JTFRAME_SDRAM_XL
    input   [26:0]  ioctl_addr,
`else
    input   [25:0]  ioctl_addr,
`endif
    input           prom_we,
`ifdef JTFRAME_HEADER
    input           header,
`endif
`ifdef JTFRAME_IOCTL_RD
    input           ioctl_wr,
    output   [ 7:0] ioctl_din,
    input    [ 7:0] ioctl_dout, `endif
    input           ioctl_ram,
    input           ioctl_cart,
    // Explicit ports
    // Buses to BRAM

    input    [127:0] rdchar_data,
    output          rdchar_rd,
    output   [26:4] rdchar_addr,
    input           rdchar_ok,
    input    [127:0] rdtile_data,
    output          rdtile_rd,
    output   [26:4] rdtile_addr,
    input           rdtile_ok,
    input    [127:0] vdma_data,
    output          vdma_rd,
    output   [26:4] vdma_addr,
    input           vdma_ok,
    output          vdma_we,
    output   [127:0] vdma_din,
    output   [15:0] vdma_dsn,
    input           vdma_flushing,
    input           vdma_flush_done,
    output          vdma_flush,
    input    [31:0] main_data,
    output          main_rd,
    output   [26:2] main_addr,
    input           main_ok,
    output          main_we,
    output   [31:0] main_din,
    output   [3:0] main_dsn,
    input           main_flushing,
    input           main_flush_done,
    output          main_flush,
    input    [127:0] rdmap_data,
    output          rdmap_rd,
    output   [26:4] rdmap_addr,
    input           rdmap_ok
