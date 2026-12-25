//============================================================================
//  toaplan_vctrl - Toaplan video controller: raster, palette access, tile / sprite mix, vblank interrupt enable
//  Copyright (C) 2026 Rodimus
//
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/mame/toaplan/toaplan_video_controller.cpp (Darren Olafson, Quench, BSD-3-Clause)
//  No schematic: sync positions are ours, mid-blanking.
//
//  Raster htot x vtot, 320 x 240 shown; ce_pix = one clk in DIV (>= 8). Host h_a = A14-A1; byte address 0 = {vblank},
//  3 = interrupt enable, 4000-5FFF tile palette, 6000-7FFF sprite palette (1K x 16 each, xBGR555, RAM outside).
//  ls / ly: start drawing the line shown next, in game coordinates (mirrored when flip). lb_a / lb_bank = the pixel shown
//  (buffer lb_bank; the drawing side uses the other one); lb_clr = clear that sprite pixel.
//============================================================================
module toaplan_vctrl #(parameter int DIV = 10)
(
    input  logic        clk,
    input  logic        reset,

    input  logic        h_stb,
    input  logic        h_we,
    input  logic [14:1] h_a,
    input  logic  [1:0] h_be,
    input  logic [15:0] h_d,
    output logic [15:0] h_q,
    output logic        inten,

    output logic [10:0] pa_a,                       // palette RAM {sprite, index}: host side
    output logic  [1:0] pa_we,
    output logic [15:0] pa_d,
    input  logic [15:0] pa_q,
    output logic [10:0] pb_a,                       // palette RAM: display side
    input  logic [14:0] pb_q,

    input  logic  [8:0] htot,                       // pixels per line (450, twincobr 446)
    input  logic  [8:0] vtot,                       // lines per frame
    input  logic  [8:0] vtop,                       // game line shown first (0 or 16)
    input  logic        flip,                       // mirror 180 degrees
    input  logic  [3:0] h_adj,
    input  logic  [3:0] v_adj,

    output logic        ce_pix,
    output logic        ls,
    output logic  [8:0] ly,
    output logic        vblank,
    output logic        vbl_start,                  // one clock

    output logic  [8:0] lb_a,
    output logic        lb_bank,
    output logic        lb_clr,
    input  logic [13:0] lt_q,                       // tile line buffer
    input  logic [14:0] ls_q,                       // sprite line buffer

    output logic  [7:0] r, g, b,
    output logic        hs, vs, hbl, vbl
);

localparam logic [8:0] HVIS = 9'd320, VVIS = 9'd240;

logic [4:0] dv;
logic [8:0] h, v;
wire        tick  = dv == 5'(DIV - 1);
wire        h_end = h == htot - 9'd1;
wire  [8:0] vn    = v == vtot - 9'd1 ? 9'd0 : v + 9'd1;
wire  [8:0] vn2   = vn == vtot - 9'd1 ? 9'd0 : vn + 9'd1;

always_ff @(posedge clk) begin
    ls        <= 1'b0;
    vbl_start <= 1'b0;
    dv        <= tick ? 5'd0 : dv + 5'd1;
    if (tick) begin
        h <= h_end ? 9'd0 : h + 9'd1;
        if (h_end) begin
            v       <= vn;
            lb_bank <= !lb_bank;
            if (vn == VVIS) vbl_start <= 1'b1;
            // line vn starts to show now: draw the one after it
            if (vn2 < VVIS) begin
                ls <= 1'b1;
                ly <= vtop + (flip ? VVIS - 9'd1 - vn2 : vn2);
            end
        end
    end
    if (reset) begin h <= 9'd0; v <= 9'd0; dv <= 5'd0; lb_bank <= 1'b0; end
end
assign vblank = v >= VVIS;

//--------------------------------------------------------------------------- host
wire h_pal = h_a[14];
assign pa_a  = {h_a[13], h_a[10:1]};
assign pa_d  = h_d;
assign pa_we = (h_stb && h_we && h_pal) ? h_be : 2'b00;
assign h_q   = h_pal ? pa_q : h_a == 14'd0 ? {15'd0, vblank} : 16'd0;
always_ff @(posedge clk) begin
    if (h_stb && h_we && h_a == 14'd1 && h_be[0]) inten <= h_d[0] | (|h_d[7:1]);
    if (reset) inten <= 1'b0;
end

//--------------------------------------------------------------------------- display: buffers, mix, palette, output
wire        show  = h < HVIS && v < VVIS;
wire        spr   = ls_q[14] && ls_q[13:10] > lt_q[13:10];
logic       show_q;
assign lb_a   = flip ? HVIS - 9'd1 - h : h;
assign lb_clr = dv == 5'd3 && show;
always_ff @(posedge clk) begin
    ce_pix <= 1'b0;
    if (dv == 5'd2) begin
        pb_a   <= spr ? {1'b1, ls_q[9:0]} : {1'b0, lt_q[9:0]};
        show_q <= show;
    end
    if (dv == 5'd5) begin
        ce_pix <= 1'b1;
        r   <= show_q ? {pb_q[4:0],   pb_q[4:2]}   : 8'd0;
        g   <= show_q ? {pb_q[9:5],   pb_q[9:7]}   : 8'd0;
        b   <= show_q ? {pb_q[14:10], pb_q[14:12]} : 8'd0;
        hbl <= h >= HVIS;
        vbl <= v >= VVIS;
        hs  <= h >= 9'd361 + {{5{h_adj[3]}}, h_adj} && h < 9'd393 + {{5{h_adj[3]}}, h_adj};
        vs  <= v >= 9'd250 + {{5{v_adj[3]}}, v_adj} && v < 9'd253 + {{5{v_adj[3]}}, v_adj};
    end
end

endmodule
