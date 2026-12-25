//============================================================================
//  bl_board - Battle Lane! Vol. 5
//  Copyright (C) 2026 Rodimus
//  Based on MAME battlane.cpp (BSD-3-Clause, Paul Leaman)
//
//  Two 1.5 MHz 6809Es half a cycle apart on one bus. RAM pool: 0 work (B hiscore), 1-3 bitmap planes 0-2 (B picture),
//  4 bitmap read-back, 5 tiles (B picture), 6 sprites (B picture), 7 palette + blue low bit at 40 (B picture), 8 line
//  buffers: 000 sprites, 200 tiles. ROM readers: 0 main, 1 sub.
//============================================================================

module bl_board
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    output logic        ce_pix,
    input  logic [47:0] in_ports,

    output chip_pool_pkg::m6809_i_t m6809_0_i,
    input  chip_pool_pkg::m6809_o_t m6809_0_o,
    output chip_pool_pkg::m6809_i_t m6809_1_i,
    input  chip_pool_pkg::m6809_o_t m6809_1_o,
    output chip_pool_pkg::ym3526_i_t ym3526_0_i,
    input  chip_pool_pkg::ym3526_o_t ym3526_0_o,

    output logic  [3:0][17:0] rom_a,
    input  logic  [3:0] [7:0] rom_d,
    output logic  [3:0]       rr_req,
    output logic  [3:0][24:0] rr_addr,
    input  logic  [3:0]       rr_gnt,
    input  logic  [3:0]       rr_rdy,
    input  logic [63:0]       rr_q,

    input  logic        crt_flip,
    input  logic  [3:0] h_adj,
    input  logic  [3:0] v_adj,
    output logic  [7:0] video_r,
    output logic  [7:0] video_g,
    output logic  [7:0] video_b,
    output logic        video_hs,
    output logic        video_vs,
    output logic        video_hblank,
    output logic        video_vblank,

    output logic signed [15:0] audio,

    input  logic [15:0] hs_address,
    input  logic  [7:0] hs_data_in,
    output logic  [7:0] hs_data_out,
    input  logic        hs_write,

    output ram_pool_pkg::pram_i_t [9:0] pr_i,
    input  ram_pool_pkg::pram_o_t [9:0] pr_o
);

logic [4:0] div;
wire        run  = !pause;
wire        ce3m = run && div[3:0] == 4'd15;
always_ff @(posedge clk) begin
    if (reset)    div <= '0;
    else if (run) div <= div + 5'd1;
end

// ------------------------------------------------------------------ bus: the sub CPU has it in clocks 0-15, the main CPU in 16-31
logic  [7:0] vctl, cctl;
logic  [8:0] scx, scy;
logic        nmi, m_irq, s_irq, vb_q, vblank;
logic  [7:0] bq, m_d, s_d;
wire         mainb = div[4];
wire  [15:0] ba  = mainb ? m6809_0_o.a : m6809_1_o.a;
wire   [7:0] bd  = mainb ? m6809_0_o.dout : m6809_1_o.dout;
wire         brw = mainb ? m6809_0_o.rw || !m6809_0_o.drive : m6809_1_o.rw || !m6809_1_o.drive;
wire         bwr = run && div[3:0] == 4'd12 && !brw;
wire         io  = ba[15:4] == 12'h1C0;
assign m6809_0_i.reset_n   = !reset;
assign m6809_0_i.halt_n    = 1'b1;
assign m6809_0_i.cen4      = 1'b0;
assign m6809_0_i.e         = div[4];
assign m6809_0_i.q         = div[4] ^ div[3];
assign m6809_0_i.nmi_n     = !nmi;
assign m6809_0_i.firq_n    = ym3526_0_o.irq_n;
assign m6809_0_i.irq_n     = !m_irq;
assign m6809_0_i.mrdy      = 1'b1;
assign m6809_0_i.dmabreq_n = 1'b1;
assign m6809_0_i.tsc       = 1'b0;
assign m6809_0_i.d         = m_d;
assign m6809_1_i.reset_n   = !reset;
assign m6809_1_i.halt_n    = 1'b1;
assign m6809_1_i.cen4      = 1'b0;
assign m6809_1_i.e         = !div[4];
assign m6809_1_i.q         = !div[4] ^ div[3];
assign m6809_1_i.nmi_n     = !nmi;
assign m6809_1_i.firq_n    = 1'b1;
assign m6809_1_i.irq_n     = !s_irq;
assign m6809_1_i.mrdy      = 1'b1;
assign m6809_1_i.dmabreq_n = 1'b1;
assign m6809_1_i.tsc       = 1'b0;
assign m6809_1_i.d         = s_d;

assign rom_a[0] = {2'b00, !m6809_0_o.a[15], m6809_0_o.a[15] & m6809_0_o.a[14], m6809_0_o.a[13:0]};
assign rom_a[1] = {2'b01, !m6809_1_o.a[15], m6809_1_o.a[15] & m6809_1_o.a[14], m6809_1_o.a[13:0]};
assign rom_a[2] = '0;
assign rom_a[3] = '0;

wire m_ack = !m6809_0_o.ba && m6809_0_o.bs && m6809_0_o.a == 16'hFFF8;
wire s_ack = !m6809_1_o.ba && m6809_1_o.bs && m6809_1_o.a == 16'hFFF8;
always_ff @(posedge clk) begin
    vb_q <= vblank;
    if (vblank && !vb_q && !cctl[3]) nmi <= 1'b1;
    if (!vblank) nmi <= 1'b0;
    if (m_ack) m_irq <= 1'b0;
    if (s_ack) s_irq <= 1'b0;
    if (bwr && io) begin
        case (ba[3:0])
            4'h0:    vctl <= bd;
            4'h1:    scx  <= {vctl[0], bd};
            4'h2:    scy  <= {cctl[0], bd};
            4'h3:    begin cctl <= bd; m_irq <= !bd[2]; s_irq <= !bd[1]; end
            default: ;
        endcase
    end
    if (div == 5'd31) m_d <= bq;
    if (div == 5'd15) s_d <= bq;
    if (reset) begin
        {vctl, scx, scy, nmi, m_irq, s_irq} <= '0;
        cctl <= '0;
    end
end

wire cs_ram = ba[15:12] == 4'd0;
wire cs_til = ba[15:11] == 5'b0001_0;
wire cs_spr = ba[15:8] == 8'h18;
wire cs_pal = ba[15:6] == 10'b0001_1110_00;
wire cs_bmp = ba[15:13] == 3'b001;
wire cs_ym  = ba[15:1] == 15'h0E02;
always_comb begin
    if      (ba[15:14] != 2'd0) bq = rom_d[mainb ? 0 : 1];
    else if (cs_ram)  bq = pr_o[0].a_q;
    else if (cs_til)  bq = pr_o[5].a_q;
    else if (cs_spr)  bq = pr_o[6].a_q;
    else if (cs_bmp)  bq = pr_o[4].a_q;
    else if (cs_ym)   bq = ym3526_0_o.dout;
    else if (io) begin
        case (ba[3:0])
            4'h0:    bq = in_ports[7:0];
            4'h1:    bq = {!vblank, in_ports[14:8]};
            4'h2:    bq = in_ports[23:16];
            4'h3:    bq = in_ports[31:24];
            default: bq = 8'hFF;
        endcase
    end
    else bq = 8'hFF;
end

assign ym3526_0_i.rst     = reset;
assign ym3526_0_i.ce      = ce3m;
assign ym3526_0_i.cs_n    = !(bwr && cs_ym);
assign ym3526_0_i.we_n    = !(bwr && cs_ym);
assign ym3526_0_i.rd_n    = 1'b1;
assign ym3526_0_i.a0      = ba[0];
assign ym3526_0_i.din     = bd;
assign ym3526_0_i.ic_n    = 1'b1;
assign ym3526_0_i.opl2    = 1'b0;
assign ym3526_0_i.mem_ack = 1'b0;
assign ym3526_0_i.mem_rd  = 8'hFF;
assign ym3526_0_i.kb_in   = 8'hFF;
assign ym3526_0_i.io_in   = 4'hF;
always_ff @(posedge clk) audio <= ym3526_0_o.snd;

// ------------------------------------------------------------------ raster: 384 x 272, picture 8-247 x 0-255
logic [2:0] pph;
logic [8:0] hc, vc;
logic       bank, start;
wire        flip = cctl[7] ^ crt_flip;
wire        eol  = pph == 3'd7 && hc == 9'd383;
wire  [8:0] vc_n = vc == 9'd271 ? 9'd0 : vc + 9'd1;
assign ce_pix = pph == 3'd7;
assign vblank = vc[8];
always_ff @(posedge clk) begin
    start <= eol;
    pph   <= pph + 3'd1;
    if (pph == 3'd7) hc <= hc == 9'd383 ? 9'd0 : hc + 9'd1;
    if (eol) begin
        vc   <= vc_n;
        bank <= !bank;
    end
    if (reset) begin
        pph   <= '0;
        hc    <= '0;
        vc    <= '0;
        bank  <= 1'b0;
        start <= 1'b0;
    end
end

// ------------------------------------------------------------------ line engine: 17 tiles, then the 64 sprites, into the hidden buffers
typedef enum logic [3:0] { L_IDLE, T_A, T_B, T_C, T_REQ, T_WAIT, T_DRAW, S_A, S_B, S_C, S_D, S_E, S_REQ, S_WAIT, S_DRAW, S_NEXT } ls_t;
ls_t         ls;
logic  [7:0] ln;
logic  [8:0] ty;
logic  [4:0] tile;
logic  [5:0] ent;
logic  [7:0] b0, attr, sxv, code;
logic  [2:0] got;
logic [63:0] p0, p1, p2;
logic [24:0] ra0, ra1, ra2;
logic  [3:0] pc;
logic        hcol;
wire   [4:0] tc   = scx[8:4] + tile;
wire   [9:0] ti   = {ty[8], tc[4], ty[7:4], tc[3:0]};
wire  [13:0] tofs = {code, ty[3:0], 2'b00};
wire   [3:0] tx   = pc;
wire   [8:0] twx  = {tile, 4'd0} - {5'd0, scx[3:0]} + {5'd0, pc};
wire   [7:0] tlo  = p0[{ty[0], tx[3:2], 3'b000} +: 8];
wire   [7:0] thi  = p1[{ty[0], tx[3:2], 3'b000} +: 8];
wire   [2:0] tpix = {attr[0] ? thi[{1'b1, tx[1:0]}] : thi[{1'b0, tx[1:0]}], tlo[{1'b0, tx[1:0]}], tlo[{1'b1, tx[1:0]}]};
wire   [8:0] ssy  = 9'd240 - {1'b0, b0};
wire   [8:0] sdy  = {1'b0, ln} - ssy;
wire         s_lo = sdy[8:4] == 5'd0;
wire         s_hi = attr[4] && sdy[8:4] == 5'h1F;
wire         sfy  = !attr[1];
wire         sfx  = !attr[2];
wire   [9:0] scode = {attr[7], attr[5], code} + {9'd0, attr[4] && (s_lo ? sfy : !sfy)};
wire   [3:0] srow = sfy ? sdy[3:0] : ~sdy[3:0];     // the ROM rows run upwards
wire   [8:0] ssx  = 9'd240 - {1'b0, sxv};
wire   [2:0] spc  = sfx ? ~pc[2:0] : pc[2:0];
wire   [8:0] swx  = ssx + {5'd0, sfx ? !hcol : hcol, pc[2:0]};
wire   [2:0] spix = {p0[{srow[2:0], spc}], p1[{srow[2:0], spc}], p2[{srow[2:0], spc}]};
wire         sprm = ls == S_DRAW;

always_ff @(posedge clk) begin
    rr_req <= '0;
    if (rr_rdy[0]) p0 <= rr_q;
    if (rr_rdy[1]) p1 <= rr_q;
    if (rr_rdy[2]) p2 <= rr_q;
    got <= got | rr_rdy[2:0];
    case (ls)
        T_A: ls <= T_B;
        T_B: begin code <= pr_o[5].b_q; ls <= T_C; end
        T_C: begin attr <= pr_o[5].b_q; ls <= T_REQ; end
        T_REQ: begin
            rr_req     <= 4'b0011;
            ra0 <= 25'h0080000 + {10'd0, attr[0], tofs[13:3], 3'b000};
            ra1 <= 25'h0088000 + {11'd0, tofs[13:3], 3'b000};
            got        <= 3'b100;
            ls         <= T_WAIT;
        end
        T_WAIT: begin
            pc <= '0;
            if (&(got | rr_rdy[2:0])) ls <= T_DRAW;
        end
        T_DRAW: begin
            pc <= pc + 4'd1;
            if (pc == 4'd15) begin
                tile <= tile + 5'd1;
                ls   <= tile == 5'd16 ? S_A : T_A;
            end
        end
        S_A: ls <= S_B;
        S_B: begin attr <= pr_o[6].b_q; ls <= S_C; end
        S_C: begin b0   <= pr_o[6].b_q; ls <= attr[0] ? S_D : S_NEXT; end
        S_D: begin sxv  <= pr_o[6].b_q; hcol <= 1'b0; ls <= s_lo || s_hi ? S_E : S_NEXT; end
        S_E: begin code <= pr_o[6].b_q; ls <= S_REQ; end
        S_REQ: begin
            rr_req     <= 4'b0111;
            ra0 <= 25'h0100000 + {10'd0, scode, hcol, srow[3], 3'b000};
            ra1 <= 25'h0108000 + {10'd0, scode, hcol, srow[3], 3'b000};
            ra2 <= 25'h0110000 + {10'd0, scode, hcol, srow[3], 3'b000};
            got        <= '0;
            ls         <= S_WAIT;
        end
        S_WAIT: begin
            pc <= '0;
            if (&(got | rr_rdy[2:0])) ls <= S_DRAW;
        end
        S_DRAW: begin
            pc <= pc + 4'd1;
            if (pc == 4'd7) begin
                hcol <= 1'b1;
                ls   <= hcol ? S_NEXT : S_REQ;
            end
        end
        S_NEXT: begin
            ent <= ent + 6'd1;
            ls  <= ent == 6'd63 ? L_IDLE : S_A;
        end
        default: ;
    endcase
    if (start && ls == L_IDLE) begin
        ln   <= vc_n[7:0] ^ {8{flip}};
        ty   <= scy + {1'b0, vc_n[7:0] ^ {8{flip}}};
        tile <= '0;
        ent  <= '0;
        ls   <= T_A;
    end
    if (reset) ls <= L_IDLE;
end
assign rr_addr = {25'd0, ra2, ra1, ra0};

// ------------------------------------------------------------------ picture
wire  [7:0] dx    = hc[7:0] ^ {8{flip}};
wire        shown = !hc[8];
logic [7:0] sp, tp;
logic [2:0] bm;
logic [5:0] ci;
logic [7:0] pal;
wire  [2:0] fg = {pr_o[3].b_q[dx[2:0]], pr_o[2].b_q[dx[2:0]], pr_o[1].b_q[dx[2:0]]};
function automatic logic [7:0] dac(input logic [2:0] v);
    dac = (v[0] ? 8'h21 : 8'h00) + (v[1] ? 8'h47 : 8'h00) + (v[2] ? 8'h97 : 8'h00);
endfunction
wire [8:0] hs_at = 9'd296 + {{5{h_adj[3]}}, h_adj};
wire [8:0] vs_at = 9'd262 + {{5{v_adj[3]}}, v_adj};
always_ff @(posedge clk) begin
    case (pph)
        3'd1: sp <= pr_o[8].b_q;
        3'd2: begin tp <= pr_o[8].b_q; bm <= fg; end
        3'd3: ci <= bm != 3'd0 ? {3'd0, bm} : sp[2:0] != 3'd0 ? {2'd0, sp[3:0]} : {1'b1, tp[4:0]};
        3'd5: pal <= ~pr_o[7].b_q;
        3'd6: begin
            video_r <= dac(pal[2:0]);
            video_g <= dac(pal[5:3]);
            video_b <= dac({pal[7:6], !pr_o[7].b_q[0]});
            video_hblank <= hc < 9'd8 || hc > 9'd247;
            video_vblank <= vblank;
            video_hs     <= hc >= hs_at && hc < hs_at + 9'd28;
            if (hc == hs_at) video_vs <= vc >= vs_at && vc < vs_at + 9'd3;
        end
        default: ;
    endcase
end

// ------------------------------------------------------------------ RAM pool
wire  [2:0] pl    = ~vctl[3:1] == 3'd0 ? 3'd7 : ~vctl[3:1];
wire        pal2  = run && div[3:0] == 4'd13 && !brw && cs_pal;
always_comb begin
    pr_i = '0;
    pr_i[0].a_addr = {4'd0, ba[11:0]};
    pr_i[0].a_d    = bd;
    pr_i[0].a_we   = bwr && cs_ram;
    pr_i[0].b_addr = {4'd0, hs_address[11:0]};
    pr_i[0].b_d    = hs_data_in;
    pr_i[0].b_we   = hs_write;
    for (int k = 0; k < 3; k = k + 1) begin
        pr_i[k + 1].a_addr = {3'd0, ba[12:0]};
        pr_i[k + 1].a_d    = bd;
        pr_i[k + 1].a_we   = bwr && cs_bmp && pl[k];
        pr_i[k + 1].b_addr = {3'd0, dx[7:3], vc[7:0] ^ {8{flip}}};
    end
    pr_i[4].a_addr = {3'd0, ba[12:0]};
    pr_i[4].a_d    = bd;
    pr_i[4].a_we   = bwr && cs_bmp;
    pr_i[5].a_addr = {5'd0, ba[10:0]};
    pr_i[5].a_d    = bd;
    pr_i[5].a_we   = bwr && cs_til;
    pr_i[5].b_addr = {5'd0, ls != T_A, ti};
    pr_i[6].a_addr = {8'd0, ba[7:0]};
    pr_i[6].a_d    = bd;
    pr_i[6].a_we   = bwr && cs_spr;
    pr_i[6].b_addr = {8'd0, ent, ls == S_A ? 2'd1 : ls == S_B ? 2'd0 : ls == S_C ? 2'd2 : 2'd3};
    pr_i[7].a_addr = {9'd0, pal2, ba[5:0]};
    pr_i[7].a_d    = pal2 ? {7'd0, vctl[7]} : bd;
    pr_i[7].a_we   = (bwr && cs_pal) || pal2;
    pr_i[7].b_addr = {9'd0, pph == 3'd5, ci};
    pr_i[8].a_addr = {6'd0, sprm ? {1'b0, bank, swx[7:0]} : {1'b1, bank, twx[7:0]}};
    pr_i[8].a_d    = sprm ? {4'd0, attr[3], spix} : {3'd0, attr[2:1], tpix};
    pr_i[8].a_we   = (ls == S_DRAW && !swx[8] && spix != 3'd0) || (ls == T_DRAW && !twx[8]);
    pr_i[8].b_addr = {6'd0, pph == 3'd1, !bank, dx};
    pr_i[8].b_we   = pph == 3'd2 && shown;
    if (pph == 3'd2) pr_i[8].b_addr = {6'd0, 1'b0, !bank, dx};
end
assign hs_data_out = pr_o[0].b_q;

endmodule
