// Diamond Run original MAME gng.cpp native 6MHz video geometry.
// set_raw(6MHz, 384,0,256,262,16,240), documented original sync edges
// horizontal 306..333, vertical 251..253 (inclusive).
// Source-only phase/polarity candidate. CRT V3.3, MiSTer VSync and
// physical analog timing STILL require real integrated hardware testing.
module diamrun_native_sync (
  input wire [8:0] hpos, vpos,
  output wire visible, hblank, vblank,
  output wire hsync_n, vsync_n,
  output wire blank
);
  assign hblank=(hpos>=9'd256);
  assign vblank=(vpos<9'd16 || vpos>=9'd240);
  assign visible=~hblank & ~vblank;
  assign blank=hblank | vblank;
  assign hsync_n=!(hpos>=9'd306 && hpos<=9'd333);
  assign vsync_n=!(vpos>=9'd251 && vpos<=9'd253);
endmodule
