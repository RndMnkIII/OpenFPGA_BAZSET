/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    Video timing for the two CPS3 15-kHz modes.

    The PPU horizontal total always counts 455 clocks at XTAL/6.  The DAC uses
    XTAL/5 in normal mode and XTAL/4 in SFIII2 wide mode:

        normal:  8.5909 MHz, 384 active, 546 pixels/line
        wide:   10.7386 MHz, 496 active, 682.5 pixels/line

    A digital counter cannot express the half pixel.  Wide mode therefore uses
    683 pixels/line with the exact fractional pixel enable.  Keeping one
    integer line length is important to JTFRAME's downstream video pipeline.

    CPS3_CLEAN_PXL deliberately uses uniform /11 and /9 pixel enables.  Their
    pixel rates differ from the crystal DAC, so the blanking-only totals are
    compensated to keep the frame cadence close to the PCB without reintroducing
    the per-pixel jitter which was visible on physical video outputs:

        normal: 96 MHz / 11 / (555*264) = 59.563696 Hz (-0.0601%)
        wide:   96 MHz /  9 / (678*264) = 59.592980 Hz (-0.0109%)

    Active width and all visible pixel positions remain unchanged.
*/

module jtcps3_vtimer #(
    parameter [9:0] HTOTAL   = 10'd546,
                    HB_START = 10'd384,
                    HS_START = 10'd422,
                    HS_END   = 10'd458,
                    W_HTOTAL   = 10'd683,
                    W_HB_START = 10'd496,
                    W_HS_START = 10'd540,
                    W_HS_END   = 10'd585,
                    VTOTAL   = 10'd264,
                    VB_START = 10'd224,
                    VS_START = 10'd240,
                    VS_END   = 10'd244
)(
    input            rst,
    input            clk,
    input            pxl_cen,
    input            wide_mode,
    output reg [9:0] hdump,
    output reg [9:0] vdump,
    output reg       LHBL,
    output reg       LVBL,
    output reg       HS,
    output reg       VS
);

// Keep legacy standalone benches deterministic when the new port is omitted.
tri0 wide_mode_i;
assign wide_mode_i = wide_mode;

`ifdef CPS3_CLEAN_PXL
wire [9:0] htotal   = wide_mode_i ? 10'd678 : 10'd555;
`else
wire [9:0] htotal   = wide_mode_i ? W_HTOTAL   : HTOTAL;
`endif
wire [9:0] hb_start = wide_mode_i ? W_HB_START : HB_START;
wire [9:0] hs_start = wide_mode_i ? W_HS_START : HS_START;
wire [9:0] hs_end   = wide_mode_i ? W_HS_END   : HS_END;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        hdump <= 0;
        vdump <= 0;
        LHBL  <= 0;
        LVBL  <= 0;
        HS    <= 0;
        VS    <= 0;
    end else if( pxl_cen ) begin
        if( hdump == htotal-10'd1 ) begin
            hdump <= 0;
            LHBL  <= 1;
            if( vdump == VTOTAL-10'd1 ) begin
                vdump <= 0;
                LVBL  <= 1;
            end else begin
                vdump <= vdump + 10'd1;
                if( vdump == VB_START-10'd1 ) LVBL <= 0;
                if( vdump == VS_START-10'd1 ) VS   <= 1;
                if( vdump == VS_END  -10'd1 ) VS   <= 0;
            end
        end else begin
            hdump <= hdump + 10'd1;
            if( hdump == hb_start-10'd1 ) LHBL <= 0;
            if( hdump == hs_start-10'd1 ) HS   <= 1;
            if( hdump == hs_end  -10'd1 ) HS   <= 0;
        end
    end
end

endmodule

/*
    Safe CRTC mode latch and CPS3 pixel enables.

    MAME documents the SS CRTC horizontal scroll as -101 in 384 mode and -107
    in wide mode.  Flip-screen adds 128, so bits [6:0] remain respectively
    0x1b and 0x15.  This is the real, already exposed CRTC state and avoids a
    game-name/header heuristic.  Mode changes are committed only when active
    display opens, after software has programmed the CRTC during vblank.

    The fractional generator uses one 2x-pixel accumulator:
        normal  2*8.590909/96 = 504/2816
        wide    2*10.738636/96 = 630/2816
    Every second 2x enable is the 1x pixel enable, keeping both outputs phase
    related.  CPS3_CLEAN_PXL retains the board-proven integer clock option and
    changes its divider from /11 to /9 in wide mode.
*/
module jtcps3_vmode #(
    parameter WIDE_EN = 1
)(
    input             rst,
    input             clk,
    input             LVBL,
    input      [15:0] ss_hscroll,
    output reg        wide_mode,
    output reg        pxl_cen,
    output reg        pxl2_cen,
    output            pxl_pre
);

wire wide_req = WIDE_EN && ss_hscroll[6:0] == 7'h15;
reg  lvbl_l;
wire mode_change = !rst && !lvbl_l && LVBL && wide_mode!=wide_req;

`ifdef CPS3_CLEAN_PXL
reg [3:0] pxl_div;
wire [3:0] div_last = wide_mode ? 4'd8 : 4'd10;
wire [3:0] div_half = wide_mode ? 4'd4 : 4'd5;
assign pxl_pre=!mode_change&&(pxl_div==div_last);
`else
reg [12:0] pxl_acc;
reg        pxl_half;
wire [10:0] pxl_step = wide_mode ? 11'd630 : 11'd504;
wire [13:0] pxl_sum  = {1'b0,pxl_acc} + {3'd0,pxl_step};
assign pxl_pre=!mode_change&&(pxl_sum>=14'd2816)&&pxl_half;
`endif

// JTFRAME releases game reset by shifting rst_rom on pxl_cen.  Therefore the
// pixel-enable generator must remain free-running while the game reset itself
// is asserted; resetting pxl_cen here creates the closed loop
// game_rst -> pxl_cen=0 -> rst_rom cannot shift -> game_rst.
initial begin
    wide_mode = 0;
    lvbl_l    = 0;
    pxl_cen  = 0;
    pxl2_cen = 0;
`ifdef CPS3_CLEAN_PXL
    pxl_div  = 0;
`else
    pxl_acc  = 0;
    pxl_half = 0;
`endif
end

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        wide_mode <= 0;
        lvbl_l    <= 0;
    end else begin
        lvbl_l <= LVBL;

        // Rising LVBL is the first active line of the new frame.
        if( mode_change )
            wide_mode <= wide_req;
    end
end

always @(posedge clk) begin
    pxl_cen  <= 0;
    pxl2_cen <= 0;

    if( mode_change ) begin
`ifdef CPS3_CLEAN_PXL
        pxl_div <= 0;
`else
        pxl_acc  <= 0;
        pxl_half <= 0;
`endif
    end else begin
`ifdef CPS3_CLEAN_PXL
        if( pxl_div==div_last ) begin
            pxl_div  <= 0;
            pxl_cen  <= 1;
            pxl2_cen <= 1;
        end else begin
            pxl_div <= pxl_div + 1'b1;
            if( pxl_div==div_half ) pxl2_cen <= 1;
        end
`else
        if( pxl_sum >= 14'd2816 ) begin
            pxl_acc  <= pxl_sum - 14'd2816;
            pxl2_cen <= 1;
            pxl_half <= ~pxl_half;
            if( pxl_half ) pxl_cen <= 1;
        end else begin
            pxl_acc <= pxl_sum[12:0];
        end
`endif
    end
end

endmodule
