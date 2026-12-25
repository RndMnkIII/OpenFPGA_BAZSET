//  Copyright (C) 2026 Rodimus
//  Based on MAME vsnes.cpp (Pierpaolo Prazzoli, Brad Oliver, Fabio Priuli, BSD-3-Clause)

module vsuni_board
(
    input  logic        clk,            // CLK_SYS = 42.954545 MHz = 2 x the 21.47727 MHz master crystal
    input  logic        reset,
    input  logic        pause,
    input  logic        adv,            // the board may advance this clk (raster_pace: board time, up to 2x real time)
    input  logic  [7:0] core_byte,
    input  logic  [7:0] game_flags2,
    output logic        ce_pix,
    input  logic [63:0] in_ports,       // IN0, IN1, COINS1, DSW0 (gen_mra _VS_UNI)
    input  logic [719:0] rom_layout,
    output logic [16:0] rom0_a,         // on-chip PRG store (128 KB): CPU code never from DDR3
    input  logic  [7:0] rom0_d,
    output chip_pool_pkg::rp2a03_i_t  rp2a03_0_i,
    input  chip_pool_pkg::rp2a03_o_t  rp2a03_0_o,
    output chip_pool_pkg::rp2c0x_i_t  ppu_0_i,
    input  chip_pool_pkg::rp2c0x_o_t  ppu_0_o,
    output ram_pool_pkg::pram_i_t [3:0] pr_i,
    input  ram_pool_pkg::pram_o_t [3:0] pr_o,
    // CHR ROM through the dispatcher's ddr_row_cache on PPU slot 0 (pattern address -> index-0 byte)
    output logic        chr_en,
    output logic [24:0] chr_rd_ix,
    output logic [24:0] chr_la_ix,
    input  logic [12:0] chr_sw_addr,
    output logic [24:0] chr_sw_ix,
    input  logic  [7:0] chr_q,
    input  logic        chr_hit,
    output logic        chr_need,           // the board waits on chr_rd_ix: the cache fetches that row first
    // light-gun position in picture pixels (the trigger is an IN0 bit); crosshair on / off
    input  logic  [8:0] gun_x,
    input  logic  [8:0] gun_y,
    input  logic        xhair_en,
    input  logic        crt_flip,
    output logic  [7:0] video_r,
    output logic  [7:0] video_g,
    output logic  [7:0] video_b,
    output logic        video_hs,
    output logic        video_vs,
    output logic        video_hblank,
    output logic        video_vblank,
    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r
);

wire [3:0] mode = core_byte[3:0];
wire is_gun  = mode == 4'd1 || mode == 4'd9 || mode == 4'd12;
wire is_108  = mode >= 4'd5 && mode <= 4'd9;
wire chr_ram = mode == 4'd2;

wire [23:0] prg_base = rom_layout[0*48 +: 24];
wire [23:0] prg_len  = rom_layout[0*48+24 +: 24];
wire [23:0] chr_base = rom_layout[1*48 +: 24];
wire [23:0] chr_len  = rom_layout[1*48+24 +: 24];
wire  [7:0] prg_chunks = prg_len[20:13];                // 8K units (Gumshoe: 5, not a power of 2)
wire  [7:0] prg_mask   = prg_chunks - 8'd1;
wire  [7:0] chr_mask   = chr_len[17:10] - 8'd1;

// ce_m = adv && !chr_wait: a CHR row wait stops every chip at once (nothing inside the machine sees it)
logic       chr_wait;
wire        ce_m = adv && !chr_wait;
assign chr_need = chr_wait;
logic [3:0] mc = 4'd4, rc = 4'd0;                       // mc reset value 4: rp2c0xsv REPORT (all PPU timing tests pass)
always_ff @(posedge clk) begin
    if (reset) begin
        mc <= 4'd4;
        if (ce_m) rc <= (rc == 4'd11) ? 4'd0 : rc + 4'd1;
    end else if (ce_m && !(pause && mc == 4'd0))        // pause: hold at a CPU-cycle boundary (m2 low), PPU runs on
        mc <= (mc == 4'd11) ? 4'd0 : mc + 4'd1;
end
wire run    = !(pause && mc == 4'd0);
wire ce_cpu = ce_m && (reset ? rc == 4'd11 : (mc == 4'd11 && run));
wire m2     = !reset && mc >= 4'd6;

wire [15:0] a  = rp2a03_0_o.ext_a;
wire        rw = rp2a03_0_o.ext_rw;
wire  [7:0] wd = rp2a03_0_o.ext_dout;
wire        wr_cyc = ce_cpu && !rw;
wire        rd_cyc = ce_cpu &&  rw;

wire ppu_cs = a[15:13] == 3'b001;
logic [7:0] ppu_dq = 8'h00;
always_ff @(posedge clk) if (m2) ppu_dq <= ppu_0_o.dout;

wire [2:0] ppu_type = game_flags2[2:0];
assign ppu_0_i.rst_n  = !reset;
assign ppu_0_i.por    = reset;
assign ppu_0_i.model  = ppu_type == 3'd0 ? 3'd2 : (ppu_type <= 3'd4 ? 3'd2 + ppu_type : 3'd2);
assign ppu_0_i.ce_m   = ce_m;
assign ppu_0_i.cs     = ppu_cs;
assign ppu_0_i.a      = a[2:0];
assign ppu_0_i.rw     = rw;
assign ppu_0_i.m2     = m2;
assign ppu_0_i.din    = wd;
assign ppu_0_i.pal_we = 1'b0;
assign ppu_0_i.pal_a  = 8'h00;
assign ppu_0_i.pal_d  = 8'h00;

// zapper photodiode: the 81 pixels within radius 5; light = their r + g + b >= 0xC0 x 81 drawn within the last 22 lines
logic       in_strobe;
logic [7:0] lat0, lat1;
logic [8:0] crop_x = 9'd0, crop_y = 9'd0, vline = 9'd0;
logic       crop_hb = 1'b1, crop_vb = 1'b1, vfirst = 1'b0;
wire  [8:0] pic_x = crop_x - 9'd17;                     // picture x of the pixel on the outputs now
wire        pic_on = !ppu_0_o.hblank && !ppu_0_o.vblank && crop_x >= 9'd17 && crop_x < 9'd273 && crop_y < 9'd240;
logic [8:0] gx = 9'd128, gy = 9'd120;
logic [10*14+13:0] rsum;
wire  signed [9:0] dxs = $signed({1'b0, pic_x}) - $signed({1'b0, gx});
wire  signed [9:0] dys = $signed({1'b0, crop_y}) - $signed({1'b0, gy});
wire  [9:0] adx = dxs[9] ? -dxs : dxs;
wire  [9:0] ady = dys[9] ? -dys : dys;
wire  [9:0] chord = ady == 10'd0 ? 10'd5 : ady <= 10'd2 ? 10'd4 : ady <= 10'd3 ? 10'd4 : ady == 10'd4 ? 10'd3 : ady == 10'd5 ? 10'd0 : 10'd1023;
wire        in_circle = ady <= 10'd5 && adx <= chord;
wire  [3:0] crow = 4'(dys + 10'sd5);
always_ff @(posedge clk) begin
    if (ppu_0_o.pix_ce) begin
        crop_x  <= ppu_0_o.hblank ? 9'd0 : crop_x + 9'd1;
        crop_hb <= ppu_0_o.hblank;
        crop_vb <= ppu_0_o.vblank;
        if (ppu_0_o.vblank) crop_y <= 9'd0;
        else if (ppu_0_o.hblank && !crop_hb) crop_y <= crop_y + 9'd1;
        if (!ppu_0_o.vblank && crop_vb) begin vfirst <= 1'b1; gx <= gun_x; gy <= gun_y; rsum <= '0; end
        if (!ppu_0_o.hblank && crop_x == 9'd17) begin vline <= vfirst ? 9'd0 : vline + 9'd1; vfirst <= 1'b0; end
        if (pic_on && in_circle)
            rsum[crow*14 +: 14] <= rsum[crow*14 +: 14] + 14'(ppu_0_o.r8) + 14'(ppu_0_o.g8) + 14'(ppu_0_o.b8);
    end
end
logic [17:0] lsum;
integer gr;
always_comb begin
    lsum = 18'd0;
    for (gr = 0; gr < 11; gr = gr + 1)
        if ({1'b0, gy} + 10'(gr) >= 10'd5 && {1'b0, gy} + 10'(gr) - 10'd5 <= {1'b0, vline} &&
            {1'b0, gy} + 10'(gr) - 10'd5 + 10'd22 > {1'b0, vline})
            lsum = lsum + 18'(rsum[gr*14 +: 14]);
end
wire light = is_gun && lsum >= 18'd15552;               // 0xC0 x 81

// $4016: bit 0 serial IN0 (+ gun light 0x40 at latch time), coins merged, DSW0 bits 0-1 at bits 3-4, bit 7 = side (0 main)
wire [7:0] in0_now = in_ports[7:0] | (light ? 8'h40 : 8'h00);
wire [7:0] dsw = in_ports[31:24];
wire [7:0] r4016 = {1'b0, 2'b00, dsw[1:0], 2'b00, 1'b0} | in_ports[23:16] | {7'd0, in_strobe ? in0_now[0] : lat0[0]};
wire [7:0] r4017 = (dsw & 8'hFC) | {7'd0, in_strobe ? in_ports[8] : lat1[0]};

logic [7:0] prg_bank [4];                               // 8K chunk per CPU window (1-D: Quartus 17 rule)
logic [7:0] chr_bank [8];
logic [4:0] m1_sr; logic [2:0] m1_n; logic m1_prg16, m1_low, m1_chr4k;
logic [2:0] r108;
logic [4:0] prot_i;
logic [7:0] coin_q, bng_q;

function automatic logic [7:0] lim(input logic [7:0] b, input logic [7:0] m); lim = b & m; endfunction

integer k;
always_ff @(posedge clk) begin
    if (reset) begin
        for (k = 0; k < 4; k = k + 1) prg_bank[k] <= prg_chunks - 8'd4 + 8'(k);   // power-on: the last 32K
        for (k = 0; k < 8; k = k + 1) chr_bank[k] <= 8'(k);
        m1_sr <= 5'd0; m1_n <= 3'd0; m1_prg16 <= 1'b1; m1_low <= 1'b1; m1_chr4k <= 1'b0;
        r108 <= 3'd0; prot_i <= 5'd0; coin_q <= 8'd0; bng_q <= 8'd0;
        in_strobe <= 1'b0; lat0 <= 8'd0; lat1 <= 8'd0;
    end else begin
        if (wr_cyc && a == 16'h4016) begin
            if (in_strobe && !wd[0]) begin lat0 <= in0_now; lat1 <= in_ports[15:8]; end
            in_strobe <= wd[0];
            if (mode <= 4'd1 || mode == 4'd11 || mode == 4'd12)
                for (k = 0; k < 8; k = k + 1) chr_bank[k] <= lim((wd[2] ? 8'd8 : 8'd0) + 8'(k), chr_mask);
            if (mode == 4'd12) prg_bank[0] <= {7'd0, wd[2]};
        end
        if (rd_cyc && a == 16'h4016) lat0 <= in_strobe ? {1'b0, in0_now[7:1]} : {1'b0, lat0[7:1]};
        if (rd_cyc && a == 16'h4017) lat1 <= in_strobe ? {1'b0, in_ports[15:9]} : {1'b0, lat1[7:1]};
        if (wr_cyc && a >= 16'h4020 && a < 16'h6000) coin_q <= wd;
        // ---- bnglngby $0231 latch (bit 1 = main CPU IRQ, the undumped helper's request)
        if (mode == 4'd11 && wr_cyc && a == 16'h0231) bng_q <= wd;
        if (rd_cyc && (mode == 4'd6 || mode == 4'd8)) begin
            if ((mode == 4'd6 && (a == 16'h5600 || a == 16'h5E00)) || (mode == 4'd8 && a == 16'h5E00)) prot_i <= 5'd0;
            if ((mode == 4'd6 && (a == 16'h5601 || a == 16'h5E01)) || (mode == 4'd8 && a == 16'h5E01)) prot_i <= prot_i + 5'd1;
        end
        if (rd_cyc && mode == 4'd7 && a == 16'h54FF) prot_i[0] <= ~prot_i[0];
        if (wr_cyc && a[15]) begin
            case (mode)
                4'd2: begin                                                      // UNROM: prg16(0, d)
                    prg_bank[0] <= lim({wd[6:0], 1'b0}, prg_mask); prg_bank[1] <= lim({wd[6:0], 1'b1}, prg_mask);
                end
                4'd3: begin                                                      // MMC1 (drmario)
                    if (wd[7]) begin m1_n <= 3'd0; m1_prg16 <= 1'b1; m1_low <= 1'b1; end
                    else begin
                        m1_sr <= {wd[0], m1_sr[4:1]};
                        m1_n  <= (m1_n == 3'd4) ? 3'd0 : m1_n + 3'd1;
                        if (m1_n == 3'd4) begin
                            case (a[14:13])
                                2'd0: begin m1_chr4k <= wd[0]; m1_prg16 <= m1_sr[4]; m1_low <= m1_sr[3]; end
                                2'd1: if (m1_chr4k) for (k = 0; k < 4; k = k + 1) chr_bank[k] <= lim({wd[0], m1_sr[4:1], 2'b00} + 8'(k), chr_mask);
                                      else          for (k = 0; k < 8; k = k + 1) chr_bank[k] <= lim({wd[0], m1_sr[4:2], 3'b000} + 8'(k), chr_mask);
                                2'd2: if (m1_chr4k) for (k = 0; k < 4; k = k + 1) chr_bank[4 + k] <= lim({wd[0], m1_sr[4:1], 2'b00} + 8'(k), chr_mask);
                                2'd3: if (m1_prg16) begin
                                          if (m1_low) begin prg_bank[0] <= lim({2'd0, wd[0], m1_sr[4:1], 1'b0}, prg_mask); prg_bank[1] <= lim({2'd0, wd[0], m1_sr[4:1], 1'b1}, prg_mask); end
                                          else        begin prg_bank[2] <= lim({2'd0, wd[0], m1_sr[4:1], 1'b0}, prg_mask); prg_bank[3] <= lim({2'd0, wd[0], m1_sr[4:1], 1'b1}, prg_mask); end
                                      end else for (k = 0; k < 4; k = k + 1) prg_bank[k] <= lim({2'd0, wd[0], m1_sr[4:2], 2'b00} + 8'(k), prg_mask);
                            endcase
                        end
                    end
                end
                4'd4: case (a[14:12])                                            // Konami VRC1
                          3'd0, 3'd2, 3'd4: prg_bank[a[14:13]] <= lim(wd, prg_mask);
                          3'd6: for (k = 0; k < 4; k = k + 1) chr_bank[k]     <= lim({wd[5:0], 2'b00} + 8'(k), chr_mask);
                          3'd7: for (k = 0; k < 4; k = k + 1) chr_bank[4 + k] <= lim({wd[5:0], 2'b00} + 8'(k), chr_mask);
                          default: ;
                      endcase
                4'd10: case (a[14:11])                                           // Sunsoft-3 (offset & 0x7800)
                          4'd1, 4'd3, 4'd5, 4'd7: for (k = 0; k < 2; k = k + 1) chr_bank[3'({a[13:12], 1'b0}) + 3'(k)] <= lim({wd[6:0], 1'b0} + 8'(k), chr_mask);
                          4'd15: begin prg_bank[0] <= lim({wd[6:0], 1'b0}, prg_mask); prg_bank[1] <= lim({wd[6:0], 1'b1}, prg_mask); end
                          default: ;
                      endcase
                default: if (is_108) begin                                       // Namco 108 (offset & 0x6001)
                    if (a[14:13] == 2'd0 && !a[0]) r108 <= wd[2:0];
                    if (a[14:13] == 2'd0 &&  a[0])
                        case (r108)
                            3'd0, 3'd1: for (k = 0; k < 2; k = k + 1) chr_bank[3'({r108[0], 1'b0}) + 3'(k)] <= lim(wd + 8'(k), chr_mask);
                            3'd6, 3'd7: prg_bank[{1'b0, r108[0]}] <= lim(wd, prg_mask);
                            default:    chr_bank[r108 + 3'd2] <= lim(wd, chr_mask);
                        endcase
                end
            endcase
        end
    end
end

wire [7:0] slot_bank = prg_bank[a[14:13]];
assign rom0_a = 17'(18'(prg_base) + {slot_bank[4:0], a[12:0]});

assign pr_i[0].a_addr = 16'(a[10:0]);      assign pr_i[0].a_d = wd; assign pr_i[0].a_we = wr_cyc && a[15:13] == 3'b000;
assign pr_i[0].b_addr = '0;                    assign pr_i[0].b_d = '0; assign pr_i[0].b_we = 1'b0;
assign pr_i[1].a_addr = 16'(a[10:0]);      assign pr_i[1].a_d = wd; assign pr_i[1].a_we = wr_cyc && a[15:13] == 3'b011;
assign pr_i[1].b_addr = '0;                    assign pr_i[1].b_d = '0; assign pr_i[1].b_we = 1'b0;   // NVRAM save / load: top level

logic [7:0] prot_d;
always_comb begin
    prot_d = 8'h00;
    case (mode)
        4'd6: prot_d = (a[0]) ? rbibb_tab(prot_i) : 8'h00;
        4'd7: case (a)
                  16'h54FF: prot_d = 8'h05;
                  16'h5678: prot_d = prot_i[0] ? 8'h01 : 8'h00;
                  16'h578F: prot_d = prot_i[0] ? 8'h89 : 8'hD1;
                  16'h5567: prot_d = prot_i[0] ? 8'h37 : 8'h3E;
                  default:  prot_d = 8'h00;
              endcase
        4'd8: prot_d = (a[0]) ? tko_tab(prot_i) : 8'h00;
        default: prot_d = 8'h00;
    endcase
end
wire prot_sel = (mode == 4'd6 && (a[15:1] == 15'h2B00 || a[15:1] == 15'h2F00)) ||
                (mode == 4'd7 && (a == 16'h54FF || a == 16'h5678 || a == 16'h578F || a == 16'h5567)) ||
                (mode == 4'd8 && a[15:1] == 15'h2F00);

// protection chip answer tables (rbibb '127', tkoboxng '128')
function automatic logic [7:0] rbibb_tab(input logic [4:0] i);
    case (i)
        5'd0: rbibb_tab = 8'hFF; 5'd1: rbibb_tab = 8'hFD; 5'd2: rbibb_tab = 8'hF5; 5'd3: rbibb_tab = 8'hF4;
        5'd4: rbibb_tab = 8'hB4; 5'd5: rbibb_tab = 8'hB4; 5'd6: rbibb_tab = 8'hA6; 5'd7: rbibb_tab = 8'h2E;
        5'd8: rbibb_tab = 8'h2F; 5'd9: rbibb_tab = 8'h6F; 5'd10: rbibb_tab = 8'h6F; 5'd11: rbibb_tab = 8'h7D;
        5'd12: rbibb_tab = 8'hD5; 5'd13: rbibb_tab = 8'hD4; 5'd14: rbibb_tab = 8'h94; 5'd15: rbibb_tab = 8'h94;
        5'd16: rbibb_tab = 8'h86; 5'd17: rbibb_tab = 8'h2E; 5'd18: rbibb_tab = 8'h2F; 5'd19: rbibb_tab = 8'h6F;
        5'd20: rbibb_tab = 8'h6B; 5'd21: rbibb_tab = 8'h79; 5'd22: rbibb_tab = 8'hD1; 5'd23: rbibb_tab = 8'hD0;
        5'd24: rbibb_tab = 8'h92; 5'd25: rbibb_tab = 8'h92; 5'd26: rbibb_tab = 8'h8D; 5'd27: rbibb_tab = 8'h65;
        5'd28: rbibb_tab = 8'h64; 5'd29: rbibb_tab = 8'h34; 5'd30: rbibb_tab = 8'hB0; default: rbibb_tab = 8'hA2;
    endcase
endfunction
function automatic logic [7:0] tko_tab(input logic [4:0] i);
    case (i)
        5'd0: tko_tab = 8'hFF; 5'd1: tko_tab = 8'hBF; 5'd2: tko_tab = 8'hB7; 5'd3: tko_tab = 8'h97;
        5'd4: tko_tab = 8'h97; 5'd5: tko_tab = 8'h17; 5'd6: tko_tab = 8'h57; 5'd7: tko_tab = 8'h4F;
        5'd8: tko_tab = 8'h6F; 5'd9: tko_tab = 8'h6B; 5'd10: tko_tab = 8'hEB; 5'd11: tko_tab = 8'hA9;
        5'd12: tko_tab = 8'hB1; 5'd13: tko_tab = 8'h90; 5'd14: tko_tab = 8'h94; 5'd15: tko_tab = 8'h14;
        5'd16: tko_tab = 8'h56; 5'd17: tko_tab = 8'h4E; 5'd18: tko_tab = 8'h6F; 5'd19: tko_tab = 8'h6B;
        5'd20: tko_tab = 8'hEB; 5'd21: tko_tab = 8'hA9; 5'd22: tko_tab = 8'hB1; 5'd23: tko_tab = 8'h90;
        5'd24: tko_tab = 8'hD4; 5'd25: tko_tab = 8'h5C; 5'd26: tko_tab = 8'h3E; 5'd27: tko_tab = 8'h26;
        5'd28: tko_tab = 8'h87; 5'd29: tko_tab = 8'h83; 5'd30: tko_tab = 8'h13; default: tko_tab = 8'h00;
    endcase
endfunction

// CPU read data (open bus = the last data byte on the bus)
logic [7:0] bus_q = 8'hFF;
logic [7:0] rd;
always_comb begin
    rd = bus_q;
    if (a[15])                                   rd = rom0_d;
    else if (a[15:13] == 3'b000)                 rd = (mode == 4'd11 && a == 16'h0231) ? bng_q : pr_o[0].a_q;
    else if (ppu_cs)                             rd = ppu_dq;
    else if (a == 16'h4016)                      rd = r4016;
    else if (a == 16'h4017)                      rd = r4017;
    else if (prot_sel)                           rd = prot_d;
    else if (a >= 16'h4020 && a < 16'h6000)     rd = coin_q;
    else if (a[15:13] == 3'b011)                 rd = pr_o[1].a_q;
end
always_ff @(posedge clk) if (ce_cpu) bus_q <= rw ? rd : wd;

assign rp2a03_0_i.reset   = reset;
assign rp2a03_0_i.ce      = ce_cpu;
assign rp2a03_0_i.nmi_n   = ppu_0_o.int_n;
assign rp2a03_0_i.ext_din = rd;
// external /IRQ (wired-AND with the APU's): bnglngby $0231 bit 1
assign rp2a03_0_i.irq_n   = !(mode == 4'd11 && bng_q[1]);

wire [13:0] va = ppu_0_o.vaddr;
wire        pa_chr = va[13] == 1'b0;
function automatic logic [24:0] chr_ix(input logic [13:0] p, input logic [7:0] b0, input logic [7:0] b1,
                                       input logic [7:0] b2, input logic [7:0] b3, input logic [7:0] b4,
                                       input logic [7:0] b5, input logic [7:0] b6, input logic [7:0] b7,
                                       input logic [23:0] base);
    logic [7:0] b;
    case (p[12:10]) 3'd0: b = b0; 3'd1: b = b1; 3'd2: b = b2; 3'd3: b = b3; 3'd4: b = b4; 3'd5: b = b5; 3'd6: b = b6; default: b = b7; endcase
    chr_ix = 25'(base) + {7'd0, b, p[9:0]};
endfunction

// nametables: 4K RAM, always four-screen on the Vs. (block 2); CHR RAM (mode 2): block 3
assign pr_i[2].a_addr = 16'(va[11:0]);       assign pr_i[2].a_d = ppu_0_o.vd_o;
assign pr_i[2].a_we   = !ppu_0_o.wr_n && va[13] && va[13:8] != 6'h3F;
assign pr_i[2].b_addr = '0;                     assign pr_i[2].b_d = '0; assign pr_i[2].b_we = 1'b0;
assign pr_i[3].a_addr = 16'(va[12:0]);               assign pr_i[3].a_d = ppu_0_o.vd_o;
assign pr_i[3].a_we   = !ppu_0_o.wr_n && pa_chr && chr_ram;
assign pr_i[3].b_addr = '0;                     assign pr_i[3].b_d = '0; assign pr_i[3].b_we = 1'b0;

assign chr_en    = !chr_ram;
assign chr_rd_ix = chr_ix(va, chr_bank[0], chr_bank[1], chr_bank[2], chr_bank[3],
                          chr_bank[4], chr_bank[5], chr_bank[6], chr_bank[7], chr_base);
assign chr_la_ix = chr_ix(ppu_0_o.la_addr, chr_bank[0], chr_bank[1], chr_bank[2], chr_bank[3],
                          chr_bank[4], chr_bank[5], chr_bank[6], chr_bank[7], chr_base);
assign chr_sw_ix = chr_ix({1'b0, chr_sw_addr}, chr_bank[0], chr_bank[1], chr_bank[2], chr_bank[3],
                          chr_bank[4], chr_bank[5], chr_bank[6], chr_bank[7], chr_base);
assign ppu_0_i.vd_i = pa_chr ? (chr_ram ? pr_o[3].a_q : chr_q) : pr_o[2].a_q;
// chr_hit is one clock behind chr_rd_ix: a changed address waits one clock for its check
logic [24:0] rd_ix_q = 25'd0;
always_ff @(posedge clk) rd_ix_q <= chr_rd_ix;
assign chr_wait = !ppu_0_o.rd_n && pa_chr && !chr_ram && (!chr_hit || chr_rd_ix != rd_ix_q);
`ifdef VERILATOR
integer chr_misses = 0;
integer chr_reads = 0;
always_ff @(posedge clk) if (!reset && !ppu_0_o.rd_n && pa_chr && !chr_ram) begin
    if (ce_m) chr_reads <= chr_reads + 1;
    if (chr_wait) chr_misses <= chr_misses + 1;
end
integer chr_frames = 0;
logic   chr_vb_q = 1'b0;
always_ff @(posedge clk) begin
    chr_vb_q <= ppu_0_o.vblank;
    if (ppu_0_o.vblank && !chr_vb_q) begin
        chr_frames <= chr_frames + 1;
        if (chr_frames % 60 == 59) $display("vsuni frame %0d: CHR ROM read ticks %0d, stall clocks %0d", chr_frames + 1, chr_reads, chr_misses);
    end
end
integer sw_run = 0, sw_max = 0;
always_ff @(posedge clk) begin
    if (chr_wait) sw_run <= sw_run + 1;
    else begin
        if (sw_run > sw_max) begin
            sw_max <= sw_run;
            if (sw_run > 200) $display("chr wait record: frame %0d, %0d clocks, CHR byte %h", chr_frames, sw_run, chr_rd_ix);
        end
        sw_run <= 0;
    end
end
// +bushash: per board frame, a hash of every CPU bus cycle and PPU memory read (+bushash_dump=N prints frame N)
bit          bh_en;
integer      bh_dump = -1;
logic [31:0] bh = 32'd0;
initial begin bh_en = $test$plusargs("bushash") != 0; void'($value$plusargs("bushash_dump=%d", bh_dump)); end
always_ff @(posedge clk) if (bh_en) begin
    if (ce_cpu) begin
        bh <= {bh[30:0], bh[31]} ^ {7'd0, rw, a, rw ? rd : wd};
        if (chr_frames == bh_dump) $display("bh cpu %0d %h %h", rw, a, rw ? rd : wd);
    end else if (ce_m && !ppu_0_o.rd_n) begin
        bh <= {bh[30:0], bh[31]} ^ {10'h2A5, va, ppu_0_i.vd_i};
        if (chr_frames == bh_dump) $display("bh ppu %h %h", va, ppu_0_i.vd_i);
    end
    if (ppu_0_o.vblank && !chr_vb_q) $display("bh frame %0d %h", chr_frames, bh);
end
`endif

wire unused_flip = crt_flip;
// outputs keep the 256 x 240 picture (the RGB PPU's own blanking shows 283 x 243)
wire [8:0] xdx = pic_x - gun_x, xdy = crop_y - gun_y;
wire       xh  = xhair_en && is_gun && pic_on &&
                 ((xdx == 9'd0 && (xdy <= 9'd4 || xdy >= 9'd508)) || (xdy == 9'd0 && (xdx <= 9'd4 || xdx >= 9'd508)));
assign ce_pix       = ppu_0_o.pix_ce;
assign video_r      = xh ? 8'hFF : ppu_0_o.r8;
assign video_g      = xh ? 8'hFF : ppu_0_o.g8;
assign video_b      = xh ? 8'hFF : ppu_0_o.b8;
assign video_hs     = ppu_0_o.hsync;
assign video_vs     = ppu_0_o.vsync;
assign video_hblank = ppu_0_o.hblank || crop_x < 9'd17 || crop_x >= 9'd273;
assign video_vblank = ppu_0_o.vblank || crop_y >= 9'd240;

// MDS-02 sound (main half): R80 / R79, R99 / R98 (3 : 5), LM3900 x-10 + high-pass 31.5 Hz, MFB low-pass poles 1268 / 7397 Hz, x-1.33; Q20 steps per CPU cycle
logic [19:0] snd_x = 20'd0;
always_ff @(posedge clk) snd_x <= {4'd0, rp2a03_0_o.aux_a} * 20'd3 + {4'd0, rp2a03_0_o.aux_b} * 20'd5;
logic signed [47:0] snd_hp = 48'sd0, snd_lp1 = 48'sd0, snd_lp2 = 48'sd0;
wire  signed [47:0] snd_xq = {8'd0, snd_x, 20'd0};
wire  signed [47:0] snd_ac = snd_xq - snd_hp;
always_ff @(posedge clk) begin
    if (reset) begin
        snd_hp <= snd_xq; snd_lp1 <= 48'sd0; snd_lp2 <= 48'sd0;
    end else if (ce_cpu) begin
        snd_hp  <= snd_hp  + (snd_ac >>> 20) * 48'sd116;                     // 31.5 Hz
        snd_lp1 <= snd_lp1 + ((snd_ac - snd_lp1) >>> 20) * 48'sd4659;        // 1268 Hz
        snd_lp2 <= snd_lp2 + ((snd_lp1 - snd_lp2) >>> 20) * 48'sd26878;      // 7397 Hz
    end
end
wire signed [27:0] snd_y = 28'(snd_lp2 >>> 22);
wire signed [15:0] snd_o = (snd_y > 28'sd32767) ? 16'sd32767 : (snd_y < -28'sd32768) ? 16'sh8000 : snd_y[15:0];
assign audio_l = snd_o;
assign audio_r = snd_o;

endmodule
