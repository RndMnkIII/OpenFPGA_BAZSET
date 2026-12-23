//============================================================================
//
//  pacman_video.sv - Pac-Man board video: tiles, sprites, sprite line buffer, colour lookup, palette
//  Copyright (C) 2026 Rodimus
//
//  Permission is hereby granted, free of charge, to any person obtaining a
//  copy of this software and associated documentation files (the "Software"),
//  to deal in the Software without restriction, including without limitation
//  the rights to use, copy, modify, merge, publish, distribute, sublicense,
//  and/or sell copies of the Software, and to permit persons to whom the
//  Software is furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
//  FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
//  DEALINGS IN THE SOFTWARE.
//
//  The board's 8-pixel cell pipeline, on the 6.144 MHz pixel clock (ce6):
//    hcnt[2:0] = 3  latch the cell: the video RAM byte on the sync bus (tile code, or sprite code + flips in hblank)
//                   and, in hblank, the sprite row compare (vcnt + sprite Y): its row and whether the line hits it
//    then           gfx ROM address from the latched cell; two 4-bit shift registers load at ip (hcnt[1:0] = 3) and
//                   shift out one 2-bit pixel per clock (direction by Y flip)
//    hcnt[2:0] = 7  latch the cell's colour (video RAM byte at hcnt[2] = 1), sprite hit, flip, hblank
//    pixel          colour PROM 4A[{colour, pixel}]; in hblank the sprite pixels are written to the 256 x 6 line
//                   buffer at a counter loaded from the sprite X; in the visible line it is read (and cleared)
//                   and a sprite pen (colour PROM [5:2] != 0) wins over the tile; palette PROM 7F gives the RGB
//  Additions: Jr. Pac-Man / Pengo gfx banks and nibble palettes, S2650 (16 x 2 tile banks), Super ABC (banked gfx),
//  Super Chick (4bpp: planes 2/3 from gfx port A), Ali Baba mystery clock overlay (gfx2 ROM, 24 x 16 at a fixed
//  screen spot).
//
//============================================================================

module pacman_video
(
    input               clk,
    input               ce6,

    input         [8:0] hcnt,
    input         [8:0] vcnt,
    input        [11:0] ab,                 // sync bus address (video RAM / sprite registers)
    input         [7:0] db,                 // sync bus data
    input               hblank,
    input               vblank,
    input               flip,
    input               crt_flip,
    input         [2:0] gfx_dec,            // [0] D4/D6 and A0/A2 swapped, [1] Ponpoko byte order, [2] crush4 split planes
    input               dl_active,
    input               out_hblank,
    input               ovl_en,
    input         [4:0] ovl_clock,
    input               spr_xy_we,

    input               bankgfx,
    input               jr,
    input               pal_nib,
    input               sabc,
    input         [2:0] sabc_bank,
    input               jr_charbank,
    input               jr_spritebank,
    input               jr_palbank,
    input               jr_colbank,
    input               jr_bgpri,
    input         [2:0] jr_line,
    input               s26,
    input         [1:0] s26_bank,
    input               sch,
    input               sch_xbank,

    input        [24:0] ioctl_addr,

    output       [15:0] gfx_a_a,
    input         [7:0] gfx_a_q,
    output       [15:0] gfx_b_a,
    input         [7:0] gfx_b_q,
    output        [7:0] lut_a_a,
    input         [7:0] lut_a_q,
    output        [7:0] lut_b_a,
    input         [7:0] lut_b_q,
    output       [10:0] clk_a_a,
    input         [7:0] clk_a_q,
    output       [10:0] clk_b_a,
    input         [7:0] clk_b_q,
    output        [4:0] pal_a,
    input         [7:0] pal_q,
    output        [4:0] jrpal_a,
    input         [7:0] jrlo_q,
    input         [7:0] jrhi_q,
    output ram_pool_pkg::pram_i_t [1:0] pr_i,   // [0] sprite line buffer (256), [1] sprite X / Y registers (16)
    input  ram_pool_pkg::pram_o_t [1:0] pr_o,

    output        [7:0] rgb,                // palette PROM byte: B[7:6] G[5:3] R[2:0]
    output        [3:0] pen
);

// ---------------------------------------------------------------- sprite X / Y registers (5060-506F)

assign pr_i[1].a_addr = {12'd0, ab[3:0]};
assign pr_i[1].a_d    = db;
assign pr_i[1].a_we   = ce6 & spr_xy_we;
assign pr_i[1].b_addr = {12'd0, ab[3:0]};
assign pr_i[1].b_d    = 8'd0;
assign pr_i[1].b_we   = 1'b0;
wire [7:0] spr_reg = pr_o[1].b_q;

// CRT Flip mirrors the sprites itself: X / Y re-based to the unflipped screen (odd register = X)
wire       x_skew  = ~(ab[1] & ab[2]) ^ ab[3];
wire [7:0] spr_pos = ~crt_flip ? ~spr_reg :
                     ab[0]     ? spr_reg - 8'd19 :
                                 spr_reg - 8'd15 + {6'd0, x_skew, 1'b0};
wire [7:0] cell_pos = hblank ? spr_pos : 8'hFF;

// ---------------------------------------------------------------- cell latch (hcnt[2:0] = 3)

reg  [7:0] cell_code;
reg  [1:0] cell_s26bank;
reg  [3:0] cell_row;                        // [3] sprite half, [2:0] line in the cell
reg        cell_hit;
reg        cell_spr;

always @(posedge clk) begin
    if (ce6 && hcnt[2:0] == 3'd3) begin
        reg [8:0] row;
        row = {vcnt[7:0], 1'b1} + {cell_pos, ~hblank};
        cell_row     <= (jr & ~hblank) ? {row[4], jr_line ^ {3{flip}}} : row[4:1];
        cell_hit     <= row[8:5] == 4'hF;
        cell_spr     <= hblank;
        cell_code    <= db;
        cell_s26bank <= s26_bank;
    end
end

wire cell_xflip = cell_spr ? cell_code[1] ^ crt_flip : flip;
wire cell_yflip = cell_spr ? cell_code[0] ^ crt_flip : flip;
wire spr_on     = cell_hit | hcnt[8];

// gfx ROM address: [12] sprite, [11:6] code, then 8 x 8 (tile) / 16 x 16 (sprite) cell position
wire [12:0] ga;
assign ga[12]   = cell_spr;
assign ga[11:6] = cell_code[7:2];
assign ga[5]    = cell_spr ? cell_row[3] ^ cell_xflip : cell_code[1];
assign ga[4]    = cell_spr ? hcnt[3] : cell_code[0];
assign ga[3]    = hcnt[2] ^ cell_yflip;
assign ga[2:0]  = cell_row[2:0] ^ {3{cell_xflip}};

wire [12:0] ga_ponpoko = ga[12] ? {ga[12:5], ga[4:3] - 2'd1, ga[2:0]} : ga ^ 13'h0008;
wire [12:0] ga_dec     = gfx_dec[1] ? ga_ponpoko : gfx_dec[0] ? {ga[12:3], ga[0], ga[1], ga[2]} : ga;
wire [13:0] ga_bank    = {ga[12], ga[12] ? jr_spritebank : jr_charbank, ga[11:0]};
// Super ABC: gfx[i] = user1[{i12,i13,i14,0,i15,i[11:0]}], i = {region, bank, ga[11:0]}; the MRA loads the A13-clear
// halves at gfx {A16:A14, A12:A0} (tools/gen_mra.py pre_place)
wire [15:0] ga_sabc    = {sabc_bank[0], sabc_bank[1], sabc_bank[2], ga[12], ga[11:0]};
wire [15:0] ga_sch     = {1'b0, sch_xbank, ga[12] ? jr_spritebank : jr_charbank, ga[12], ga[11:0]};

// port A: the download, else planes 2/3 (Super Chick upper half, crush4 split planes); port B: planes 0/1
assign gfx_a_a = dl_active ? ioctl_addr[15:0] : sch ? {1'b1, ga_sch[14:0]} : {3'b001, ga_dec};
assign gfx_b_a = sch     ? ga_sch :
                 s26     ? {1'b0, ga[12], cell_s26bank, ga[11:0]} :
                 sabc    ? ga_sabc :
                 bankgfx ? {2'b00, ga_bank} : {3'b000, ga_dec};

wire [7:0] gfx_lo = gfx_dec[0] ? {gfx_b_q[7], gfx_b_q[4], gfx_b_q[5], gfx_b_q[6], gfx_b_q[3:0]} :
                    gfx_dec[2] ? {gfx_a_q[7:4], gfx_b_q[3:0]} : gfx_b_q;

// ---------------------------------------------------------------- pixel shifters

reg  [3:0] sh_hi, sh_lo, sh2_hi, sh2_lo;    // planes 1 / 0, Super Chick planes 3 / 2
reg        px_spr_on, px_yflip, px_hblank;
reg  [4:0] px_colour;

wire       sh_load = hcnt[0] & hcnt[1];
wire [1:0] sh_op   = px_yflip ? {sh_load, 1'b1} : {1'b1, sh_load};   // 01 right, 10 left, 11 load
wire [1:0] px      = px_yflip ? {sh_hi[0], sh_lo[0]}   : {sh_hi[3], sh_lo[3]};
wire [1:0] px2     = px_yflip ? {sh2_hi[0], sh2_lo[0]} : {sh2_hi[3], sh2_lo[3]};
wire [3:0] sch_px  = {px, px2};

always @(posedge clk) begin
    if (ce6) begin
        case (sh_op)
            2'b01: begin
                sh_hi  <= {1'b0, sh_hi[3:1]};  sh_lo  <= {1'b0, sh_lo[3:1]};
                sh2_hi <= {1'b0, sh2_hi[3:1]}; sh2_lo <= {1'b0, sh2_lo[3:1]};
            end
            2'b10: begin
                sh_hi  <= {sh_hi[2:0], 1'b0};  sh_lo  <= {sh_lo[2:0], 1'b0};
                sh2_hi <= {sh2_hi[2:0], 1'b0}; sh2_lo <= {sh2_lo[2:0], 1'b0};
            end
            2'b11: begin
                sh_hi  <= gfx_lo[7:4];  sh_lo  <= gfx_lo[3:0];
                sh2_hi <= gfx_a_q[7:4]; sh2_lo <= gfx_a_q[3:0];
            end
            default: ;
        endcase

        if (hcnt[2:0] == 3'd7) begin
            px_spr_on <= spr_on;
            px_yflip  <= cell_yflip;
            px_hblank <= hblank;
            px_colour <= db[4:0];
        end
    end
end

// colour PROM 4A: port A = Ali Baba clock colour (entry 7) / download, port B = the pixel's colour
assign lut_a_a = dl_active ? ioctl_addr[7:0] - 8'h20 : 8'h07;
assign lut_b_a = {bankgfx & jr_colbank, px_colour, px};
wire [7:0] lut_px = lut_b_q;

// ---------------------------------------------------------------- sprite line buffer

reg  [7:0] lb_x, lb_x_d;
reg        lb_on_d, lb_hblank_d;
reg  [7:0] lut_px_d;
reg  [3:0] sch_px_d;
reg  [1:0] px_d;

wire lb_load = (hcnt[3:0] == 4'd7) & (px_hblank | hblank | ~px_spr_on);

always @(posedge clk) begin
    if (ce6) begin
        lb_x        <= lb_load ? cell_pos : lb_x + 8'd1;
        lb_x_d      <= lb_x;
        lb_on_d     <= px_spr_on;
        lb_hblank_d <= px_hblank;
        lut_px_d    <= lut_px;
        sch_px_d    <= sch_px;
        px_d        <= px;
    end
end

wire [7:0] lb_q_raw = pr_o[0].b_q;
wire [5:0] lb_q     = lb_on_d ? lb_q_raw[5:0] : 6'd0;
wire       lb_spr   = |lb_q[5:2];
wire [5:0] lb_d     = ~lb_hblank_d ? 6'd0 :                               // visible line: clear behind the read
                      lb_spr       ? lb_q :                               // an earlier sprite's pen stays
                      sch          ? {sch_px_d, 2'b00} : {lut_px_d[3:0], px_d};

assign pr_i[0].a_addr = {8'd0, lb_x_d};
assign pr_i[0].a_d    = {2'b00, lb_d};
assign pr_i[0].a_we   = ce6 & lb_on_d;
assign pr_i[0].b_addr = {8'd0, lb_x_d};
assign pr_i[0].b_d    = 8'd0;
assign pr_i[0].b_we   = 1'b0;

// ---------------------------------------------------------------- Ali Baba mystery clock overlay

reg  [8:0] ov_x = 9'd0;
reg  [7:0] ov_y = 8'd0;
reg        ov_hb = 1'b1;
always @(posedge clk) begin
    if (ce6) begin
        ov_hb <= out_hblank;
        ov_x  <= out_hblank ? 9'd0 : ov_x + 9'd1;
        if (vblank)                   ov_y <= 8'd0;
        else if (out_hblank & ~ov_hb) ov_y <= ov_y + 8'd1;
    end
end

// inactive clock face (code 1F) and the running clock (code = ~clock), each 24 x 16 at its screen spot
wire [8:0] ina_x0  = flip ? 9'd144 : 9'd120;
wire [7:0] ina_y0  = flip ? 8'd96  : 8'd112;
wire [8:0] act_x0  = flip ? 9'd144 : 9'd120;
wire [7:0] act_y0  = flip ? 8'd112 - {3'd0, ovl_clock[4], 4'd0} : 8'd96 + {3'd0, ovl_clock[4], 4'd0};
wire [8:0] ina_dx  = ov_x - ina_x0, act_dx0 = ov_x - act_x0;
wire [7:0] ina_dy  = ov_y - ina_y0, act_dy0 = ov_y - act_y0;
wire       ina_in  = ovl_en && ovl_clock <= 5'd16 && ina_dx < 9'd24 && ina_dy < 8'd16;
wire       act_in  = ovl_en && act_dx0 < 9'd24 && act_dy0 < 8'd16;
wire [4:0] act_dx  = flip ? 5'd23 - act_dx0[4:0] : act_dx0[4:0];
wire [3:0] act_dy  = flip ? 4'd15 - act_dy0[3:0] : act_dy0[3:0];

function [10:0] clock_byte(input [4:0] code, input [4:0] x, input [3:0] y);
    clock_byte = {code, (y < 4'd8 ? 6'd32 + {3'd0, y[2:0]} : {3'd0, y[2:0]} + 6'd8) +
                        (x < 5'd8 ? 6'd16 : x < 5'd16 ? 6'd8 : 6'd0)};
endfunction

reg  [2:0] ina_bit, act_bit;
reg        ina_on, act_on;
always @(posedge clk) begin
    ina_bit <= ina_dx[2:0];
    act_bit <= act_dx[2:0];
    ina_on  <= ina_in;
    act_on  <= act_in;
end

assign clk_a_a = dl_active ? ioctl_addr[10:0] : clock_byte(5'h1F, ina_dx[4:0], ina_dy[3:0]);
assign clk_b_a = clock_byte(ovl_clock ^ 5'h1F, act_dx, act_dy);

wire ov_px = (act_on & clk_b_q[act_bit]) | (ina_on & clk_a_q[ina_bit]);

// ---------------------------------------------------------------- final pen, palette

wire [3:0] pen_out = ov_px                       ? lut_a_q[3:0] :
                     (px_hblank | vblank)        ? 4'd0 :
                     (jr & jr_bgpri & |px)       ? lut_px[3:0] :
                     lb_spr                      ? lb_q[5:2] :
                     sch                         ? sch_px : lut_px[3:0];

assign pal_a   = {bankgfx & jr_palbank, pen_out};
assign jrpal_a = {jr_palbank, pen_out};
assign rgb     = pal_nib ? {jrhi_q[3:0], jrlo_q[3:0]} : pal_q;
assign pen     = pen_out;

endmodule
