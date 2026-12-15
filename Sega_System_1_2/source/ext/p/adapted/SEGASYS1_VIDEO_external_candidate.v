// Copyright (c) 2017,19 MiSTer-X

`define EN_SPRITE (ROMAD[18:17]==2'b01)		// $20000-$3FFFF

`define EN_TILE00 (ROMAD[18:14]==6'b100_00)	// $40000-$43FFF
`define EN_TILE10 (ROMAD[18:14]==6'b100_01)	// $44000-$47FFF
`define EN_TILE01 (ROMAD[18:14]==6'b100_10)	// $48000-$4bFFF
`define EN_TILE11 (ROMAD[18:14]==6'b100_11)	// $4c000-$4fFFF
`define EN_TILE02 (ROMAD[18:14]==6'b101_00)	// $50000-$53FFF
`define EN_TILE12 (ROMAD[18:14]==6'b101_01)	// $54000-$57FFF

`define EN_CLUT	(ROMAD[18:8]==11'b101_1000_0000)// $58000-$580FF


module SEGASYS1_VIDEO_POCKET_EXT
(
	input				RESET,

	input				VCLKx8,

	input		[8:0]	PH,
	input		[8:0]	PV,
	input				VFLP,

	output			VBLK,
	output			PCLK_EN,
	output   [11:0]	RGB,
	output wire color_prom_active,

	input     [1:0] vram_bank,
	input           system2,
	input           rowscroll,
    output wire tile_word_req, output wire [15:0] tile_word_addr,
    input wire tile_word_ready, tile_word_valid, input wire [15:0] tile_word_data,
    output wire tile_fetch_fault,
    output wire sprite_word_req, output wire [15:0] sprite_word_addr,
    input wire sprite_word_ready, sprite_word_valid, input wire [15:0] sprite_word_data,
    output wire sprite_fetch_fault,
	input				PALDSW,
	input	 [15:0]	cpu_ad,
	input				cpu_wr,
	input		[7:0]	cpu_dw,
	output			cpu_rd,
	output	[7:0]	cpu_dr,

	input				ROMCL,		// Downloaded ROM image
	input	 [24:0]	ROMAD,
	input	 [7:0]	ROMDT,
	input				ROMEN,

	input 			PAUSE_N,
	input  [15:0]	HSAD,
	output [7:0]	HSDO,
	input  [7:0]	HSDI,
	input				HSWE
);

reg [2:0] clkdiv = 3'd0; // Pocket candidate: deterministic free-running power-up.
always @(posedge VCLKx8) clkdiv <= clkdiv+1'd1;

wire VCLKx4    = clkdiv[0];
wire VCLK_EN   = !clkdiv;
wire VCLKx4_EN = !clkdiv[0];

assign PCLK_EN = VCLK_EN;

// CPU Interface
wire [10:0] palno;
wire  [7:0] palout;

wire  [9:0] sprad;
wire [15:0] sprdt;

wire [12:0] vram0ad;
wire [15:0] vram0dt;
wire [12:0] vram1ad;
wire [15:0] vram1dt;

wire  [5:0] mixcoll_ad;
wire        mixcoll;
wire  [9:0] sprcoll_ad;
wire 	    sprcoll;

wire [15:0] scrx;
wire  [7:0] scry;
wire  [7:0] scry_flip_src;
// MAME screen_update_system2(_rowscroll): flipped Y source is E784,
// transformed as 1024 - value (equivalent to 8-bit subtraction).
wire  [8:0] scry_display = (system2 && VFLP) ?
                (9'd0 - {1'b0, scry_flip_src}) : {1'b0, scry};
wire [11:0] bg_pages;

VIDCPUINTF intf(
	RESET,
	VCLKx8,
	PH, PV, VFLP,
	cpu_ad, cpu_wr, cpu_dw,
	cpu_rd, cpu_dr,
	palno, palout,
	sprad, sprdt,
	vram0ad, vram0dt,
	vram1ad, vram1dt,
	vram_bank,
	mixcoll_ad, mixcoll,
	sprcoll_ad, sprcoll,
	scrx, scry, scry_flip_src,
	system2, rowscroll,
	bg_pages,
	PAUSE_N,HSAD,HSDO,HSDI,HSWE
);


// HV Coordinate Generator
wire [8:0] HPOS,  VPOS;
wire [8:0] BG0HP, BG0VP;
wire [8:0] BG1HP, BG1VP;
VIDHVGEN hv(
	system2, VFLP,
	PH,    PV,
	scrx,  scry_display,
	HPOS,  VPOS,
	BG0HP, BG0VP,
	BG1HP, BG1VP,
	VBLK
);


// Sprite Engine
wire [10:0] SPRPX;
wire [17:0] sprchad;
wire  [7:0] sprchdt;
// External sprite data, original renderer cadence. The legacy renderer has
// no reset input and keeps progressing while the board is held in reset.
// During reset and until the next first-fetch edge, offer an end-of-sprite
// byte and ignore pre-launch captures; never fault on unfinished old rows.
// This gates only ROM consumption and resynchronizes at a natural new row.
wire sprite_launch_raw,sprite_capture_raw,sprite_data_valid,sprite_busy;
wire [16:0] sprite_launch_addr;
wire [7:0] sprite_fetched_byte;
reg sprite_armed;
always @(posedge VCLKx8) begin
  if(RESET) sprite_armed<=1'b0;
  else if(sprite_launch_raw&&!sprite_capture_raw) sprite_armed<=1'b1;
end
assign sprchdt = sprite_armed && sprite_data_valid ? sprite_fetched_byte : 8'hff;
pocket_sprite_word_fetch sprite_reader(
 .clk(VCLKx8),.reset(RESET),
 .launch(!RESET&&sprite_launch_raw&&(sprite_armed||!sprite_capture_raw)),.launch_addr(sprite_launch_addr),
 .capture(!RESET&&sprite_armed&&sprite_capture_raw),.byte_addr(sprchad[16:0]),
 .byte_data(sprite_fetched_byte),.byte_valid(sprite_data_valid),
 .req(sprite_word_req),.word_addr(sprite_word_addr),.req_ready(sprite_word_ready),
 .rsp_valid(sprite_word_valid),.rsp_data(sprite_word_data),.busy(sprite_busy),.fault(sprite_fetch_fault)
);
SEGASYS1_SPRITE_POCKET sprite(
 .VCLKx8(VCLKx8),
 .VCLKx4(VCLKx4),
 .VCLKx4_EN(VCLKx4_EN), .VCLK_EN(VCLK_EN),
 .system2(system2),
 .VFLP(VFLP),
 .PH(HPOS),.PV(VPOS),
 .sprad(sprad),.sprdt(sprdt),
 .sprchad(sprchad),.sprchdt(sprchdt),
 .sprcoll(sprcoll),.sprcoll_ad(sprcoll_ad),
 .sprpx(SPRPX),.sprite_fetch_launch(sprite_launch_raw),
 .sprite_fetch_addr(sprite_launch_addr),.sprite_capture(sprite_capture_raw)
);

// BG Scanline Generator
wire [10:0] BG0PX, BG1PX;
wire [14:0] tile0ad, tile1ad;
wire [14:0] tilead_fg = system2 ? tile0ad : tile1ad;
wire [14:0] tilead_bg = system2 ? tile1ad : tile0ad;
// Pocket-only tile row scheduling candidate. Retains the legacy 0/4-pixel
// alternating BG/FG launch and capture boundaries; no raster or CPU stalls.
// The external controller must flush all outstanding responses on RESET.
// Late/malformed transactions latch a fault until RESET, rather than reusing
// stale data or silently modifying the original capture edge.
wire tile_boundary = VCLK_EN && (HPOS[2:0]==3'b000 || HPOS[2:0]==3'b100);
wire [14:0] tile_launch_row = (HPOS[2:0]==3'b000) ? tilead_bg : tilead_fg;
wire tile_busy, tile_valid, tile_protocol_fault;
reg tile_issued, tile_received, tile_deadline_fault;
wire tile_fresh = tile_received || tile_valid;
assign tile_fetch_fault = tile_deadline_fault || tile_protocol_fault;
wire tile_launch = tile_boundary && !RESET && !tile_fetch_fault &&
                   !tile_busy && (!tile_issued || tile_fresh);
wire [23:0] tiledt;
pocket_tile_row_fetch packed_rows(
  .clk(VCLKx8), .reset(RESET), .launch(tile_launch), .row(tile_launch_row),
  .req(tile_word_req), .word_addr(tile_word_addr),
  .req_ready(tile_word_ready), .rsp_valid(tile_word_valid), .rsp_data(tile_word_data),
  .busy(tile_busy), .valid(tile_valid), .overrun(tile_protocol_fault), .pixels(tiledt)
);
reg [23:0] tiledt_fg, tiledt_bg, tiledt_r;
wire [23:0] tile0dt = system2 ? tiledt_fg : tiledt_bg;
wire [23:0] tile1dt = system2 ? tiledt_bg : tiledt_fg;
always @(posedge VCLKx8) begin
  if (RESET) begin
    tile_issued<=0; tile_received<=0; tile_deadline_fault<=0;
    tiledt_fg<=0; tiledt_bg<=0; tiledt_r<=0;
  end else if (!tile_fetch_fault) begin
    if(tile_valid) tile_received<=1'b1;
    if(tile_boundary) begin
      // The first boundary after reset has no prior row to consume.
      if(tile_issued) begin
        if (!tile_fresh || tile_busy) tile_deadline_fault<=1'b1;
        else if (HPOS[2:0]==3'b000) begin
          tiledt_fg <= tiledt;
          tiledt_bg <= tiledt_r;
        end else tiledt_r <= tiledt;
      end
      tile_issued <= tile_launch;
      tile_received <= 1'b0;
    end
  end
end

wire [11:0] pages;
assign pages = !system2 ? 12'b001001001001 : bg_pages;


BGGEN bg0(VCLKx8,VCLK_EN,BG0HP,BG0VP,12'd0,vram0ad,vram0dt,tile0ad,tile0dt,BG0PX);
BGGEN bg1(VCLKx8,VCLK_EN,BG1HP,BG1VP,pages,vram1ad,vram1dt,tile1ad,tile1dt,BG1PX);

// Color Mixer & RGB Output
wire [7:0] cltidx,cltval;
wire [7:0] color;

DLROM #(8,8) clut(VCLKx8, cltidx, cltval, ROMCL,ROMAD,ROMDT,ROMEN & `EN_CLUT );
COLMIX cmix(
	VCLKx8, VCLK_EN,
	system2 ? BG1PX : BG0PX,
	system2 ? BG0PX : BG1PX,
	SPRPX,
	PALDSW, HPOS, VPOS,
	cltidx, cltval,
	mixcoll, mixcoll_ad,
	palno, palout,
	color
);

// Palette
`define EN_PALR		(ROMAD[18:8]==11'b101_1000_0001)	// $58100
`define EN_PALG		(ROMAD[18:8]==11'b101_1000_0010)	// $58200
`define EN_PALB		(ROMAD[18:8]==11'b101_1000_0011)	// $58300

wire [3:0] r,g,b;

DLROM #(8,8) pal_r(VCLKx8, color, r, ROMCL,ROMAD,ROMDT,ROMEN & `EN_PALR );
DLROM #(8,8) pal_g(VCLKx8, color, g, ROMCL,ROMAD,ROMDT,ROMEN & `EN_PALG );
DLROM #(8,8) pal_b(VCLKx8, color, b, ROMCL,ROMAD,ROMDT,ROMEN & `EN_PALB );

// The Pocket loader starts each accepted ROM stream at payload byte zero.
// This flag is ROM-session state, not board/soft-reset state.
reg has_color_prom = 0;
always @(posedge ROMCL)
    if (ROMEN) begin
        if (ROMAD == 25'd0)
            has_color_prom <= 1'b0;
        else if (`EN_PALR | `EN_PALG | `EN_PALB)
            has_color_prom <= has_color_prom | (ROMDT != 8'h00);
    end

assign color_prom_active = has_color_prom;
assign RGB = has_color_prom ? {b,g,r} :
                              {color[7:6], color[7:6],
			       color[5:3], color[5],
			       color[2:0], color[2]};

endmodule

