//============================================================================
//  tn_video - raster and picture of the Double Dragon, Double Dragon II, China Gate and Xain'd Sleena boards
//  Copyright (C) 2026 Rodimus
//
//  12 MHz board crystal: 6 MHz dots, 384 x 272. The vertical counter runs 08-FF, then E8-FF; picture = 08-F7.
//  RAM pool port B: blocks 3 text, 4 background, 2 second background (Xain), 6 sprite list, 7 palette, 8 sprite line buffers.
//============================================================================
module tn_video
(
    input  logic        clk,
    input  logic        reset,
    input  logic        en,
    input  logic  [1:0] kind,           // 0 Double Dragon, 1 Double Dragon II, 2 China Gate, 3 Xain'd Sleena
    input  logic        gfx1k,          // 1024 tiles / sprites, 2048 characters (toffy, ddungeon)
    input  logic        half,           // sprite codes 512-1023 empty
    input  logic        swap,           // toffy data line swaps
    input  logic        flip,
    input  logic  [2:0] pri,
    input  logic  [8:0] sx0, sy0, sx1, sy1,
    input  logic  [3:0] h_adj, v_adj,

    output logic        ce_pix,
    output logic  [2:0] pph,            // clock within the dot
    output logic  [8:0] hc,
    output logic  [8:0] vc,             // bit 8: the second pass (E8-FF)
    output logic        line_tick,      // last clock of a line

    output logic  [3:0]       rr_req,
    output logic  [3:0][24:0] rr_addr,
    input  logic  [3:0]       rr_gnt,
    input  logic  [3:0]       rr_rdy,
    input  logic [63:0]       rr_q,

    output logic [12:0] txt_a, bg0_a, bg1_a,
    output logic  [7:0] txt_d, bg0_d, bg1_d,
    output logic        txt_we, bg0_we, bg1_we,
    input  logic  [7:0] txt_q, bg0_q, bg1_q,
    output logic [10:0] spr_a,
    input  logic  [7:0] spr_q,
    output logic  [9:0] pal_a,
    input  logic  [7:0] pal_q,
    output logic  [8:0] lw_a, lr_a,
    output logic  [7:0] lw_d,
    output logic        lw_we, lr_we,
    input  logic  [7:0] lr_q,

    output logic  [7:0] r, g, b,
    output logic        hs, vs, hblank, vblank,
    output logic  [3:0] late
);

wire xain = kind == 2'd3;

// ------------------------------------------------------------------ raster
logic [8:0] idx;                        // 0-271
assign vc        = idx < 9'd248 ? {1'b0, idx[7:0] + 8'd8} : {1'b1, idx[7:0] - 8'd16};
assign ce_pix    = pph == 3'd7;
assign line_tick = ce_pix && hc == 9'd383;
always_ff @(posedge clk) begin
    if (reset) begin
        pph <= '0;
        hc  <= '0;
        idx <= '0;
    end else begin
        pph <= pph + 3'd1;
        if (ce_pix) begin
            hc <= hc == 9'd383 ? 9'd0 : hc + 9'd1;
            if (hc == 9'd383) idx <= idx == 9'd271 ? 9'd0 : idx + 9'd1;
        end
    end
end

// ------------------------------------------------------------------ layers: line n + 1 is drawn while line n is shown
wire  [8:0] idx_n  = idx == 9'd271 ? 9'd0 : idx + 9'd1;
wire  [7:0] line_u = idx_n[7:0] + 8'd8;             // 248-271 count up into 08
wire  [7:0] line_n = (idx_n < 9'd248 ? line_u : line_u - 8'd16) ^ {8{flip}};
logic       start, bank;
always_ff @(posedge clk) begin
    start <= line_tick;
    if (line_tick) bank <= ~bank;
    if (reset) begin
        start <= 1'b0;
        bank  <= 1'b0;
    end
end
wire       dslot = pph == 3'd0 && !hc[8];
wire [7:0] dx    = hc[7:0] ^ {8{flip}};

logic [7:0] txt_p, bg0_p, bg1_p;
logic [6:0] spr_p;

tn_layer txt
(
    .clk(clk), .reset(reset), .en(en), .text(1'b1), .split(xain), .wide(kind == 2'd2), .d43(swap), .d52(1'b0),
    .mask(11'h7FF), .tmask(kind == 2'd2 ? 12'hFFF : kind == 2'd1 || gfx1k ? 12'h7FF : 12'h3FF), .base(25'h0060000),
    .start(start), .up(flip), .line(line_n), .sx(9'd0), .sy(9'd0), .wbank(bank), .dslot(dslot), .dx(dx), .dpix(txt_p), .late(late[0]),
    .rr_req(rr_req[0]), .rr_addr(rr_addr[0]), .rr_gnt(rr_gnt[0]), .rr_rdy(rr_rdy[0]), .rr_q(rr_q),
    .ra(txt_a), .rd(txt_d), .rwe(txt_we), .rq(txt_q)
);
tn_layer bg0
(
    .clk(clk), .reset(reset), .en(en), .text(1'b0), .split(xain), .wide(1'b0), .d43(1'b0), .d52(swap),
    .mask(gfx1k ? 11'h3FF : 11'h7FF), .tmask(12'h7FF), .base(xain ? 25'h00C0000 : 25'h0080000),
    .start(start), .up(flip), .line(line_n), .sx(sx0), .sy(sy0), .wbank(bank), .dslot(dslot), .dx(dx), .dpix(bg0_p), .late(late[1]),
    .rr_req(rr_req[1]), .rr_addr(rr_addr[1]), .rr_gnt(rr_gnt[1]), .rr_rdy(rr_rdy[1]), .rr_q(rr_q),
    .ra(bg0_a), .rd(bg0_d), .rwe(bg0_we), .rq(bg0_q)
);
tn_layer bg1
(
    .clk(clk), .reset(reset), .en(en && xain), .text(1'b0), .split(1'b1), .wide(1'b0), .d43(1'b0), .d52(1'b0),
    .mask(11'h7FF), .tmask(12'h7FF), .base(25'h0080000),
    .start(start), .up(flip), .line(line_n), .sx(sx1), .sy(sy1), .wbank(bank), .dslot(dslot), .dx(dx), .dpix(bg1_p), .late(late[2]),
    .rr_req(rr_req[2]), .rr_addr(rr_addr[2]), .rr_gnt(rr_gnt[2]), .rr_rdy(rr_rdy[2]), .rr_q(rr_q),
    .ra(bg1_a), .rd(bg1_d), .rwe(bg1_we), .rq(bg1_q)
);
tn_sprites spr
(
    .clk(clk), .reset(reset), .en(en), .xain(xain), .hw2(kind == 2'd1), .wrap(kind == 2'd2), .d10(swap),
    .mask(gfx1k ? 13'h03FF : xain ? 13'h07FF : kind == 2'd1 ? 13'h1FFF : 13'h0FFF), .blank512(half),
    .last(xain ? 11'd380 : kind == 2'd2 ? 11'd375 : 11'd2040), .base(25'h0100000),
    .start(start), .line(line_n), .wbank(bank), .dslot(dslot), .dx(dx), .dpix(spr_p), .late(late[3]),
    .rr_req(rr_req[3]), .rr_addr(rr_addr[3]), .rr_gnt(rr_gnt[3]), .rr_rdy(rr_rdy[3]), .rr_q(rr_q),
    .la(spr_a), .lq(spr_q), .wa(lw_a), .wd(lw_d), .wwe(lw_we), .da(lr_a), .dwe(lr_we), .dq(lr_q)
);

// ------------------------------------------------------------------ priority: IC59 PROM order on Xain'd Sleena
wire t = txt_p[3:0] != 4'd0;
wire s = spr_p[3:0] != 4'd0;
wire o = bg0_p[3:0] != 4'd0;
wire i = bg1_p[3:0] != 4'd0;
localparam logic [1:0] T = 2'd0, S = 2'd1, B0 = 2'd2, B1 = 2'd3;
logic [1:0] sel;
always_comb begin
    if (!xain) sel = t ? T : s ? S : B0;
    else case (pri)
        3'd0:    sel = t ? T : s ? S : i ? B1 : B0;
        3'd1:    sel = t ? T : s ? S : o ? B0 : B1;
        3'd2:    sel = i ? B1 : s ? S : o ? B0 : T;
        3'd3:    sel = o ? B0 : s ? S : i ? B1 : T;
        3'd4:    sel = i ? B1 : s ? S : t ? T : B0;
        3'd5:    sel = o ? B0 : s ? S : t ? T : B1;
        3'd6:    sel = t ? T : i ? B1 : s ? S : B0;
        default: sel = t ? T : o ? B0 : s ? S : B1;
    endcase
end

logic [8:0] ci;
logic [7:0] lo;
assign pal_a = {pph == 3'd4, ci};
always_ff @(posedge clk) begin
    if (pph == 3'd2)
        ci <= sel == T ? {1'b0, txt_p} : sel == S ? {2'b01, spr_p} : sel == B0 ? {1'b1, xain, bg0_p[6:0]} : {2'b10, bg1_p[6:0]};
    if (pph == 3'd4) lo <= pal_q;
    if (pph == 3'd5) begin
        r <= {2{lo[3:0]}};
        g <= {2{lo[7:4]}};
        b <= {2{pal_q[3:0]}};
    end
end

wire [8:0] hs_at = 9'd296 + {{5{h_adj[3]}}, h_adj};
wire [8:0] vs_at = 9'd254 + {{5{v_adj[3]}}, v_adj};
always_ff @(posedge clk) if (pph == 3'd5) begin
    hblank <= hc[8];
    vblank <= idx >= 9'd240;
    hs     <= hc >= hs_at && hc < hs_at + 9'd28;
    if (hc == hs_at) vs <= idx >= vs_at && idx < vs_at + 9'd3;
end

endmodule
