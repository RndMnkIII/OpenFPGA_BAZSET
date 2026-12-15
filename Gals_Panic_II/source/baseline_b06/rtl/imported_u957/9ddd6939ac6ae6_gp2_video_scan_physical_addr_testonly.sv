// TESTONLY GP2 source pixel -> physical external VRAM word and aligned x2 read.
// This is NOT a framebuffer fetcher or full renderer; three independent SDRAM
// requests per pixel would be too expensive. Buffer/line DMA must come next.
module kaneko_gp2_video_scan_sdram_addr #(parameter BAD_BG8_1_ALIAS=0)(
 input wire[8:0]x,
 input wire[7:0]y,
 input wire[15:0]bg8_scrollx0,bg8_scrolly0,bg8_scrollx1,bg8_scrolly1,
 output wire[24:0]bg15_sdram_word,bg8_0_sdram_word,bg8_1_sdram_word,
 output wire[24:0]bg15_burst_base,bg8_0_burst_base,bg8_1_burst_base,
 output wire[1:0]bg15_lane,bg8_0_lane,bg8_1_lane
);
wire[19:0]a15;
wire[16:0]a80,a81;
kaneko_galpani2_bitmap_address original_mame(
 .x(x),.y(y),.bg8_scrollx0(bg8_scrollx0),.bg8_scrolly0(bg8_scrolly0),
 .bg8_scrollx1(bg8_scrollx1),.bg8_scrolly1(bg8_scrolly1),
 .bg15_word_addr(a15),.bg8_0_word_addr(a80),.bg8_1_word_addr(a81));
assign bg15_sdram_word=25'h1800000+{5'b0,a15};
assign bg8_0_sdram_word=25'h1900000+{8'b0,a80};
assign bg8_1_sdram_word=(BAD_BG8_1_ALIAS ? 25'h1900000 : 25'h1920000)+{8'b0,a81};
assign bg15_burst_base=bg15_sdram_word&25'h1fffffc;
assign bg8_0_burst_base=bg8_0_sdram_word&25'h1fffffc;
assign bg8_1_burst_base=bg8_1_sdram_word&25'h1fffffc;
assign bg15_lane=bg15_sdram_word[1:0];
assign bg8_0_lane=bg8_0_sdram_word[1:0];
assign bg8_1_lane=bg8_1_sdram_word[1:0];
endmodule
