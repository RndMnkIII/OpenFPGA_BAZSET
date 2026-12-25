//  Copyright (C) 2026 Rodimus

module nintendovs_dispatcher #(
    parameter int CFG_AT = 84
)
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic  [7:0] variant,
    input  logic  [7:0] core_byte,
    input  logic  [7:0] game_flags2,
    output logic        ce_pix,

    input  logic [63:0] in_ports,

    input  logic [24:0] ioctl_addr,
    input  logic  [7:0] ioctl_dout,
    input  logic        ioctl_wr0,
    input  logic        ioctl_wr1,

    output logic        ddr_row_req,
    output logic [24:0] ddr_row_addr,
    input  logic [63:0] ddr_row_q,
    input  logic        ddr_row_rdy,
    output logic        ddr_byte_en,
    output logic [24:0] ddr_byte_addr,
    input  logic  [7:0] ddr_byte_q,
    input  logic        ddr_byte_rdy,

    input  logic        crt_flip,
    input  logic  [8:0] gun_x,          // light-gun position in picture pixels (top level ctl_gun_cursor)
    input  logic  [8:0] gun_y,
    input  logic  [8:0] gun2_x,         // second light gun (DualSystem twin gun sets: screen 2)
    input  logic  [8:0] gun2_y,
    input  logic        xhair_en,
    // board NVRAM (flags2[4] sets): index-4 download / nvram.v save through port B of RAM block 1 (battery RAM)
    input  logic        nv_sel,
    input  logic [12:0] nv_addr,
    input  logic  [7:0] nv_din,
    input  logic        nv_we,
    output logic  [7:0] nv_q,
    input  logic        nv_clear,       // index-0 download: battery RAM starts at 0 (a set without a save file)
    input  logic  [3:0] h_adj,
    input  logic  [3:0] v_adj,

    output logic  [7:0] video_r,
    output logic  [7:0] video_g,
    output logic  [7:0] video_b,
    output logic  [7:0] video2_r,       // second screen (DualSystem sub half), same raster as video_*
    output logic  [7:0] video2_g,
    output logic  [7:0] video2_b,
    output logic        video_hs,
    output logic        video_vs,
    output logic        video_hblank,
    output logic        video_vblank,

    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r,

    input  logic [15:0] hs_address,
    input  logic  [7:0] hs_data_in,
    output logic  [7:0] hs_data_out,
    input  logic        hs_write,

    // the top's dual_screen_layout line store, borrowed by the SMB bootleg (sprite frame buffers; one screen)
    output logic        fb_borrow,
    output logic [15:0] fb_a_addr,
    output logic [11:0] fb_a_d,
    output logic        fb_a_we,
    input  logic [11:0] fb_a_q,
    output logic [15:0] fb_b_addr,
    output logic [11:0] fb_b_d,
    output logic        fb_b_we,
    input  logic [11:0] fb_b_q
);

wire is_tc  = variant == 8'd0;
wire is_vsu = variant == 8'd1;
wire is_bl  = is_vsu && core_byte == 8'd13;          // SMB bootleg (its own board)
wire is_vsd = variant == 8'd2;

/////////////////////////////  ROM layout (game-ID block core bytes)  /////////////////////////////
//   15 roles x 6 bytes from CFG_AT (tools/gen_mra.py ROLES): base[23:0] LE, length[23:0] LE; absent = base FFFFFF

localparam int LAYOUT_BYTES = 90;

logic [LAYOUT_BYTES*8-1:0] rom_layout;
wire  [24:0] cfg_off = ioctl_addr - CFG_AT[24:0];

always_ff @(posedge clk) begin
    if (ioctl_wr1 && ioctl_addr >= CFG_AT[24:0] && cfg_off < LAYOUT_BYTES[24:0])
        rom_layout[cfg_off[6:0]*8 +: 8] <= ioctl_dout;
end

/////////////////////////////  Shared CPU / sound chip pool  /////////////////////////////

// t65 slot 0: Vs. UniSystem main 2A03 core, DualSystem main 2A03 core (through rp2a03 slot 0);
//             Vs. SMB bootleg plain 6502 (driven directly by the board, no APU)
// t65 slot 1: Vs. DualSystem sub 2A03 core (through rp2a03 slot 1)
chip_pool_pkg::t65_i_t t65_0_i, t65_1_i, rp0_t65_i, rp1_t65_i;
chip_pool_pkg::t65_o_t t65_0_o, t65_1_o;

wire t65_0_direct = is_vsu && core_byte == 8'd13;

chip_pool_pkg::t65_i_t vsu_t65_0_i, t65_idle;

assign t65_idle.res_n  = 1'b0;
assign t65_idle.enable = 1'b0;
assign t65_idle.rdy    = 1'b1;
assign t65_idle.irq_n  = 1'b1;
assign t65_idle.nmi_n  = 1'b1;
assign t65_idle.di     = 8'hFF;

assign t65_0_i = t65_0_direct ? vsu_t65_0_i : rp0_t65_i;
assign t65_1_i = rp1_t65_i;

t65sv_t65 t65_0 (.clk(clk), .i(t65_0_i), .o(t65_0_o), .sync());
t65sv_t65 t65_1 (.clk(clk), .i(t65_1_i), .o(t65_1_o), .sync());

// rp2a03 slot 0 (APU + glue on t65 slot 0): Vs. UniSystem main, Vs. DualSystem main
// rp2a03 slot 1 (APU + glue on t65 slot 1): Vs. DualSystem sub (only user, wired straight; the board holds reset while idle)
chip_pool_pkg::rp2a03_i_t rp2a03_0_i, rp2a03_1_i, rp_idle;
chip_pool_pkg::rp2a03_o_t rp2a03_0_o, rp2a03_1_o;
chip_pool_pkg::rp2a03_i_t vsu_rp2a03_0_i, vsd_rp2a03_0_i, vsd_rp2a03_1_i;

assign rp_idle.reset   = 1'b1;
assign rp_idle.ce      = 1'b0;
assign rp_idle.nmi_n   = 1'b1;
assign rp_idle.ext_din = 8'hFF;
assign rp_idle.irq_n   = 1'b1;

assign rp2a03_0_i = is_vsu ? vsu_rp2a03_0_i : is_vsd ? vsd_rp2a03_0_i : rp_idle;
assign rp2a03_1_i = vsd_rp2a03_1_i;

logic [15:0] rp0_ext_a, rp0_aux_a, rp0_aux_b, rp1_ext_a, rp1_aux_a, rp1_aux_b;
logic  [7:0] rp0_ext_dout, rp1_ext_dout;
logic        rp0_ext_rw, rp1_ext_rw;

// EXT_IRQ: the /IRQ pin (bnglngby helper, DualSystem cross IRQ)
rp2a03 #(.PUT_INIT(1'b1), .FC_IRQ_EARLY(1'b1), .DMC_DMA_DOC(1'b1), .EXT_IRQ(1'b1)) rp2a03_0
(
    .clk(clk), .reset(rp2a03_0_i.reset), .ce(rp2a03_0_i.ce), .nmi_n(rp2a03_0_i.nmi_n),
    .t65_i(rp0_t65_i), .t65_o(t65_0_o),
    .ext_a(rp0_ext_a), .ext_rw(rp0_ext_rw), .ext_dout(rp0_ext_dout), .ext_din(rp2a03_0_i.ext_din),
    .aux_a(rp0_aux_a), .aux_b(rp0_aux_b), .irq_n(rp2a03_0_i.irq_n)
);
assign rp2a03_0_o.ext_a    = rp0_ext_a;
assign rp2a03_0_o.ext_rw   = rp0_ext_rw;
assign rp2a03_0_o.ext_dout = rp0_ext_dout;
assign rp2a03_0_o.aux_a    = rp0_aux_a;
assign rp2a03_0_o.aux_b    = rp0_aux_b;

rp2a03 #(.PUT_INIT(1'b1), .FC_IRQ_EARLY(1'b1), .DMC_DMA_DOC(1'b1), .EXT_IRQ(1'b1)) rp2a03_1
(
    .clk(clk), .reset(rp2a03_1_i.reset), .ce(rp2a03_1_i.ce), .nmi_n(rp2a03_1_i.nmi_n),
    .t65_i(rp1_t65_i), .t65_o(t65_1_o),
    .ext_a(rp1_ext_a), .ext_rw(rp1_ext_rw), .ext_dout(rp1_ext_dout), .ext_din(rp2a03_1_i.ext_din),
    .aux_a(rp1_aux_a), .aux_b(rp1_aux_b), .irq_n(rp2a03_1_i.irq_n)
);
assign rp2a03_1_o.ext_a    = rp1_ext_a;
assign rp2a03_1_o.ext_rw   = rp1_ext_rw;
assign rp2a03_1_o.ext_dout = rp1_ext_dout;
assign rp2a03_1_o.aux_a    = rp1_aux_a;
assign rp2a03_1_o.aux_b    = rp1_aux_b;

// z80 slot 0: Vs. SMB bootleg sound Z80 (2 MHz)
chip_pool_pkg::z80r_i_t z80_0_i, z80_idle, vsu_z80_0_i;
chip_pool_pkg::z80r_o_t z80_0_o;

assign z80_idle.reset_n = 1'b0;
assign z80_idle.ce      = 1'b0;
assign z80_idle.wait_n  = 1'b1;
assign z80_idle.int_n   = 1'b1;
assign z80_idle.nmi_n   = 1'b1;
assign z80_idle.di      = 8'hFF;

assign z80_0_i = is_vsu ? vsu_z80_0_i : z80_idle;

t80sv_z80r z80_0 (.clk(clk), .i(z80_0_i), .o(z80_0_o));

// sn76489 slots 0 / 1 (SN76489): Vs. SMB bootleg (2 MHz and 4 MHz)
chip_pool_pkg::sn76489_i_t sn76489_0_i, sn76489_1_i, sn_idle, vsu_sn76489_0_i, vsu_sn76489_1_i;
chip_pool_pkg::sn76489_o_t sn76489_0_o, sn76489_1_o;

assign sn_idle.rst  = 1'b1;
assign sn_idle.ce   = 1'b0;
assign sn_idle.wr_n = 1'b1;
assign sn_idle.cs_n = 1'b1;
assign sn_idle.din  = 8'h00;

assign sn76489_0_i = is_vsu ? vsu_sn76489_0_i : sn_idle;
assign sn76489_1_i = is_vsu ? vsu_sn76489_1_i : sn_idle;

logic [10:0] sn0_sound, sn1_sound;
logic        sn0_ready, sn1_ready;

sn76489sv #(.VARIANT(0)) sn76489_0
(
    .rst(sn76489_0_i.rst), .clk(clk), .ce(sn76489_0_i.ce), .wr_n(sn76489_0_i.wr_n), .cs_n(sn76489_0_i.cs_n),
    .din(sn76489_0_i.din), .sound(sn0_sound), .ready(sn0_ready)
);
assign sn76489_0_o.sound = sn0_sound;
assign sn76489_0_o.ready = sn0_ready;

sn76489sv #(.VARIANT(0)) sn76489_1
(
    .rst(sn76489_1_i.rst), .clk(clk), .ce(sn76489_1_i.ce), .wr_n(sn76489_1_i.wr_n), .cs_n(sn76489_1_i.cs_n),
    .din(sn76489_1_i.din), .sound(sn1_sound), .ready(sn1_ready)
);
assign sn76489_1_o.sound = sn1_sound;
assign sn76489_1_o.ready = sn1_ready;

// PPU slots 0 / 1 (rp2c0xsv: RP2C03 / RP2C04-0001..0004 / RC2C05-01..04; MODEL_RT = 1, the type per game in i.model,
// latched in reset). Slot 0: Vs. UniSystem, DualSystem main; slot 1: DualSystem sub (only user, wired straight).
// Palette PROMs: captured from the download (index 0 bytes of roles pal -> slot 0, pal2 -> slot 1); boards drive 0.
chip_pool_pkg::rp2c0x_i_t ppu_0_i, ppu_1_i, ppu_idle, vsu_ppu_0_i, vsd_ppu_0_i, vsd_ppu_1_i, ppu_0_b, ppu_1_b;
chip_pool_pkg::rp2c0x_o_t ppu_0_o, ppu_1_o;

assign ppu_idle.rst_n  = 1'b0;
assign ppu_idle.por    = 1'b1;
assign ppu_idle.model  = 3'd1;
assign ppu_idle.ce_m   = 1'b0;
assign ppu_idle.cs     = 1'b0;
assign ppu_idle.a      = 3'd0;
assign ppu_idle.rw     = 1'b1;
assign ppu_idle.m2     = 1'b0;
assign ppu_idle.din    = 8'h00;
assign ppu_idle.vd_i   = 8'hFF;
assign ppu_idle.pal_we = 1'b0;
assign ppu_idle.pal_a  = 8'h00;
assign ppu_idle.pal_d  = 8'h00;

assign ppu_0_b = is_vsu ? vsu_ppu_0_i : is_vsd ? vsd_ppu_0_i : ppu_idle;
assign ppu_1_b = vsd_ppu_1_i;

function automatic logic [23:0] role_base(input logic [LAYOUT_BYTES*8-1:0] l, input int r); role_base = l[r*48 +: 24];      endfunction
function automatic logic [23:0] role_len (input logic [LAYOUT_BYTES*8-1:0] l, input int r); role_len  = l[r*48 + 24 +: 24]; endfunction
localparam int R_PAL = 8, R_PAL2 = 9;     // gen_mra ROLES
wire [24:0] pal_off  = ioctl_addr - 25'(role_base(rom_layout, R_PAL));
wire [24:0] pal2_off = ioctl_addr - 25'(role_base(rom_layout, R_PAL2));
wire        pal_hit  = ioctl_wr0 && role_base(rom_layout, R_PAL)  != 24'hFFFFFF && pal_off  < 25'(role_len(rom_layout, R_PAL));
wire        pal2_hit = ioctl_wr0 && role_base(rom_layout, R_PAL2) != 24'hFFFFFF && pal2_off < 25'(role_len(rom_layout, R_PAL2));

// SMB bootleg colour PROM pair (palnhi / palnlo nibbles): the one downloaded first waits in nib_buf, the second writes
// the merged bytes
localparam int R_PALNHI = 10, R_PALNLO = 11;
wire [24:0] nhi_off = ioctl_addr - 25'(role_base(rom_layout, R_PALNHI));
wire [24:0] nlo_off = ioctl_addr - 25'(role_base(rom_layout, R_PALNLO));
wire        nhi_hit = ioctl_wr0 && role_base(rom_layout, R_PALNHI) != 24'hFFFFFF && nhi_off < 25'(role_len(rom_layout, R_PALNHI));
wire        nlo_hit = ioctl_wr0 && role_base(rom_layout, R_PALNLO) != 24'hFFFFFF && nlo_off < 25'(role_len(rom_layout, R_PALNLO));
wire        hi_first = role_base(rom_layout, R_PALNHI) < role_base(rom_layout, R_PALNLO);
wire        nib_1st  = hi_first ? nhi_hit : nlo_hit;
wire        nib_2nd  = hi_first ? nlo_hit : nhi_hit;
wire  [7:0] nib_off  = hi_first ? (nhi_hit ? nhi_off[7:0] : nlo_off[7:0]) : (nlo_hit ? nlo_off[7:0] : nhi_off[7:0]);
logic [3:0] nib_buf [0:127];
always_ff @(posedge clk) if (nib_1st && nib_off[7]) nib_buf[nib_off[6:0]] <= ioctl_dout[3:0];
wire  [3:0] nib_q    = nib_buf[nib_off[6:0]];
wire  [7:0] nib_pal  = hi_first ? {nib_q, ioctl_dout[3:0]} : {ioctl_dout[3:0], nib_q};

always_comb begin
    ppu_0_i = ppu_0_b;
    ppu_0_i.pal_we = pal_hit;  ppu_0_i.pal_a = pal_off[7:0];  ppu_0_i.pal_d = ioctl_dout;
    ppu_1_i = ppu_1_b;
    ppu_1_i.pal_we = pal2_hit; ppu_1_i.pal_a = pal2_off[7:0]; ppu_1_i.pal_d = ioctl_dout;
end

rp2c0xsv_fleet #(.MODEL_RT(1)) ppu_0 (.clk(clk), .i(ppu_0_i), .o(ppu_0_o));
rp2c0xsv_fleet #(.MODEL_RT(1)) ppu_1 (.clk(clk), .i(ppu_1_i), .o(ppu_1_o));

/////////////////////////////  Shared ROM blocks  /////////////////////////////
//   ONE packed store, index 0 at its linear address; per-set region bases / lengths in rom_layout.
//   Port A = loader during reset, then read port rom1; port B = read port rom0.
//   DDR3 rows (top level ROM_DDR = 1): rom_rows clients 0 / 1 board (spare), 2 / 3 ddr_row_cache of PPU slot 0 / 1.

localparam int ROM_AW = 17;   // on-chip PRG store 128 KB = gen_mra ONCHIP (CPU code never from DDR3)

logic [ROM_AW-1:0] tc_rom_a, rom0_a, rom1_a, vsu_rom0_a, vsu_rom1_a, vsd_rom0_a, vsd_rom1_a;
logic  [7:0] rom0_d, rom1_d;

assign rom0_a = is_tc ? tc_rom_a : is_vsu ? vsu_rom0_a : is_vsd ? vsd_rom0_a : '0;
assign rom1_a = is_vsu ? vsu_rom1_a : is_vsd ? vsd_rom1_a : '0;

logic [3:0]       rr_req, rr_gnt, rr_rdy;
logic [3:0][24:0] rr_addr;
logic [63:0]      rr_q;
logic [1:0]       vsu_rr_req, vsd_rr_req;
logic [1:0][24:0] vsu_rr_addr, vsd_rr_addr;
logic [1:0]       cc_req;
logic [1:0][24:0] cc_addr;

assign rr_req  = {cc_req, is_vsu ? vsu_rr_req : is_vsd ? vsd_rr_req : 2'd0};
assign rr_addr = {cc_addr, is_vsu ? vsu_rr_addr : is_vsd ? vsd_rr_addr : '0};

rom_rows #(.N(4), .INFL(4)) rows
(
    .clk(clk), .reset(reset),
    .req(rr_req), .addr(rr_addr), .gnt(rr_gnt), .rdy(rr_rdy), .q(rr_q),
    .row_req(ddr_row_req), .row_addr(ddr_row_addr), .row_q(ddr_row_q), .row_rdy(ddr_row_rdy)
);

dpram_dc #(.widthad_a(ROM_AW)) rom
(
    .clock_a(clk), .address_a(reset ? ioctl_addr[ROM_AW-1:0] : rom1_a), .data_a(ioctl_dout),
    .wren_a(ioctl_wr0 && ioctl_addr[24:ROM_AW] == '0),
    .q_a(rom1_d),
    .clock_b(clk), .address_b(rom0_a), .data_b(8'd0), .wren_b(1'b0),
    .q_b(rom0_d)
);

/////////////////////////////  Shared RAM pool  /////////////////////////////
//   block  size  Vs. UniSystem (+ SMB bootleg mode)                 Vs. DualSystem
//   0      2K    work RAM $0000 (bootleg: B = hiscore)               main work RAM $0000
//   1      2K    battery RAM $6000 (NVRAM; bootleg: plain, B = hiscore) shared battery RAM 8L (A = main, B = sub)
//   2      4K    PPU nametable RAM                                   main PPU nametable RAM
//   3      8K    CHR RAM (UNROM: cstlevna, topgun; bootleg: readback) sub PPU nametable RAM (4K)
//   4      2K    SMB bootleg Z80 RAM                                 sub work RAM $0000
//   5      256   SMB bootleg OAM (A = sprite blitter, B = CPU $2004)    -
//   6      128   SMB bootleg colour PROMs 0x80-0xFF (A = pixels, B = load) -
//   Private: none in boards. PPU OAM (256 B) / palette RAM (32 x 6) live inside the PPU chip model.
localparam int RAM_BLOCKS = 7;

ram_pool_pkg::pram_i_t [RAM_BLOCKS-1:0] pool_i, vsu_pr_i, vsd_pr_i;
ram_pool_pkg::pram_o_t [RAM_BLOCKS-1:0] pool_o;
ram_pool_pkg::pram_i_t [0:0] tc_pr_i;

ram_pool_pkg::pram_i_t [RAM_BLOCKS-1:0] pool_b;
assign pool_b = is_tc  ? {{(RAM_BLOCKS-1)*$bits(ram_pool_pkg::pram_i_t){1'b0}}, tc_pr_i} :
                is_vsu ? vsu_pr_i : is_vsd ? vsd_pr_i : '0;

// NVRAM blocks: port B belongs to the NVRAM path while nv_sel (CPU paused / download in reset) or while clearing
logic [13:0] nv_clr = 14'h2000;
logic        nv_clear_q = 1'b0;
always_ff @(posedge clk) begin
    nv_clear_q <= nv_clear;
    if (nv_clear && !nv_clear_q) nv_clr <= 14'd0;
    else if (!nv_clr[13])        nv_clr <= nv_clr + 14'd1;
end
// SMB bootleg: the CPU-readback CHR ROM (the upper 8K of the chr role) is copied into block 3 during the download
localparam int R_CHR = 1;
wire [24:0] rb_off = ioctl_addr - 25'(role_base(rom_layout, R_CHR)) - 25'h2000;
wire        rb_hit = is_bl && ioctl_wr0 && rb_off < 25'h2000;
always_comb begin
    pool_i = pool_b;
    if (rb_hit) begin pool_i[3].b_addr = 16'(rb_off[12:0]); pool_i[3].b_d = ioctl_dout; pool_i[3].b_we = 1'b1; end
    // SMB bootleg colour PROM pair (palnhi / palnlo), merged bytes 0x80-0xFF -> block 6 (the board reads port A)
    if (is_bl && nib_2nd && nib_off[7]) begin
        pool_i[6].b_addr = 16'(nib_off[6:0]); pool_i[6].b_d = nib_pal; pool_i[6].b_we = 1'b1;
    end
    if (!nv_clr[13]) begin
        pool_i[1].b_addr = 16'(nv_clr[12:0]); pool_i[1].b_d = 8'd0; pool_i[1].b_we = 1'b1;
    end else if (nv_sel) begin
        pool_i[1].b_addr = 16'(nv_addr); pool_i[1].b_d = nv_din; pool_i[1].b_we = nv_we;
    end else if (is_bl) begin
        // SMB bootleg: its $6000-$7FFF RAM is plain (no battery), so the hiscore port reaches it too (block 1, mirrored)
        pool_i[1].b_addr = 16'(hs_address[10:0]); pool_i[1].b_d = hs_data_in;
        pool_i[1].b_we   = hs_write && hs_address[15:13] == 3'b011;
    end
    // hiscore port: main work RAM (block 0) on every Vs. board; the battery RAM goes in the NVRAM part of the same file
    if (is_vsu || is_vsd) begin
        pool_i[0].b_addr = 16'(hs_address[10:0]); pool_i[0].b_d = hs_data_in;
        pool_i[0].b_we   = hs_write && hs_address[15:13] == 3'b000;
    end
end
assign nv_q = pool_o[1].b_q;
logic hs_hi = 1'b0;                                     // the hiscore read data is block 1's (address registered)
always_ff @(posedge clk) hs_hi <= is_bl && hs_address[15:13] == 3'b011;
wire  [7:0] vs_hs_d = hs_hi ? pool_o[1].b_q : pool_o[0].b_q;

function automatic int ram_aw(input int n);
    case (n)
        2:       ram_aw = 12;
        3:       ram_aw = 13;
        5:       ram_aw = 8;
        6:       ram_aw = 7;
        default: ram_aw = 11;
    endcase
endfunction

genvar pn;
generate
    for (pn = 0; pn < RAM_BLOCKS; pn = pn + 1) begin : rpool
        localparam int AW = ram_aw(pn);
        dpram_dc #(.widthad_a(AW)) ram
        (
            .clock_a(clk), .address_a(pool_i[pn].a_addr[AW-1:0]), .data_a(pool_i[pn].a_d), .wren_a(pool_i[pn].a_we),
            .q_a(pool_o[pn].a_q),
            .clock_b(clk), .address_b(pool_i[pn].b_addr[AW-1:0]), .data_b(pool_i[pn].b_d), .wren_b(pool_i[pn].b_we),
            .q_b(pool_o[pn].b_q)
        );
    end
endgenerate

/////////////////////////////  CHR caches (one per PPU slot)  /////////////////////////////
//   PPU pattern reads never wait on DDR3: ddr_row_cache keeps the rows on chip (demand fills from the PPU look-ahead,
//   background sweep through the board's bank mapping). Own pool blocks: data 16 KB + tags 2 KB per slot.
//   The board running on the slot supplies its address mapping (rd / la / sw -> index-0 byte address).

localparam int CC_IW = 11;

ram_pool_pkg::pram_i_t [1:0] cc0_pr_i, cc1_pr_i;
ram_pool_pkg::pram_o_t [1:0] cc0_pr_o, cc1_pr_o;
ram_pool_pkg::pram_i_t [3:0] cc_pr_i;
ram_pool_pkg::pram_o_t [3:0] cc_pr_o;
assign cc_pr_i = {cc1_pr_i, cc0_pr_i};
assign {cc1_pr_o, cc0_pr_o} = cc_pr_o;

genvar cn;
generate
    for (cn = 0; cn < 4; cn = cn + 1) begin : ccram
        localparam int AW = (cn % 2 == 0) ? CC_IW + 3 : CC_IW;
        dpram_dc #(.widthad_a(AW)) ram
        (
            .clock_a(clk), .address_a(cc_pr_i[cn].a_addr[AW-1:0]), .data_a(cc_pr_i[cn].a_d), .wren_a(cc_pr_i[cn].a_we),
            .q_a(cc_pr_o[cn].a_q),
            .clock_b(clk), .address_b(cc_pr_i[cn].b_addr[AW-1:0]), .data_b(cc_pr_i[cn].b_d), .wren_b(cc_pr_i[cn].b_we),
            .q_b(cc_pr_o[cn].b_q)
        );
    end
endgenerate

logic        cc0_en, cc1_en, vsu_chr_en, vsu_chr_need, vsd_chr0_need, vsd_chr1_need, bl_chr_need, bl_spr_need, bl_ann;
logic [24:0] bl_rd_ix, bl_la_ix, bl_sw_ix, bl_srd_ix, bl_ssw_ix;
logic [24:0] cc0_rd_ix, cc0_la_ix, cc0_sw_ix, cc1_rd_ix, cc1_la_ix, cc1_sw_ix, vsu_rd_ix, vsu_la_ix, vsu_sw_ix;
logic [24:0] vsd_rd_ix0, vsd_la_ix0, vsd_sw_ix0, vsd_rd_ix1, vsd_la_ix1, vsd_sw_ix1;
logic [12:0] cc0_sw_addr, cc1_sw_addr;
logic  [7:0] cc0_q, cc1_q;
logic        cc0_hit, cc1_hit;

assign cc0_en    = (is_vsu && (is_bl || vsu_chr_en)) || is_vsd;
assign cc0_rd_ix = is_vsd ? vsd_rd_ix0 : is_bl ? bl_rd_ix : vsu_rd_ix;
assign cc0_la_ix = is_vsd ? vsd_la_ix0 : is_bl ? bl_la_ix : vsu_la_ix;
assign cc0_sw_ix = is_vsd ? vsd_sw_ix0 : is_bl ? bl_sw_ix : vsu_sw_ix;
assign cc1_en    = is_vsd || is_bl; // DualSystem sub PPU; SMB bootleg sprite pixel ROM
assign cc1_rd_ix = is_bl ? bl_srd_ix : vsd_rd_ix1;
assign cc1_la_ix = vsd_la_ix1;
assign cc1_sw_ix = is_bl ? bl_ssw_ix : vsd_sw_ix1;

logic [9:0] cc0_sw_row;
assign cc0_sw_addr = {cc0_sw_row, 3'b000};
ddr_row_cache #(.IW(CC_IW), .RB(18), .SWB(10)) cc_0
(
    .clk(clk), .reset(reset), .en(cc0_en),
    .ann_valid(is_bl ? bl_ann : ppu_0_o.la_valid && !ppu_0_o.la_addr[13]), .ann_ix(cc0_la_ix), .rd_ix(cc0_rd_ix),
    .rd_need((is_vsu && (is_bl ? bl_chr_need : vsu_chr_need)) || (is_vsd && vsd_chr0_need)),
    .sw_row(cc0_sw_row), .sw_ix(cc0_sw_ix), .rd_q(cc0_q), .rd_hit(cc0_hit),
    .rr_req(cc_req[0]), .rr_addr(cc_addr[0]), .rr_gnt(rr_gnt[2]), .rr_rdy(rr_rdy[2]), .rr_q(rr_q),
    .pr_i(cc0_pr_i), .pr_o(cc0_pr_o)
);
logic [9:0] cc1_sw_row;
assign cc1_sw_addr = {cc1_sw_row, 3'b000};
ddr_row_cache #(.IW(CC_IW), .RB(18), .SWB(10)) cc_1
(
    .clk(clk), .reset(reset), .en(cc1_en),
    .ann_valid(!is_bl && ppu_1_o.la_valid && !ppu_1_o.la_addr[13]), .ann_ix(cc1_la_ix), .rd_ix(cc1_rd_ix),
    .rd_need((is_vsd && vsd_chr1_need) || (is_bl && bl_spr_need)),
    .sw_row(cc1_sw_row), .sw_ix(cc1_sw_ix), .rd_q(cc1_q), .rd_hit(cc1_hit),
    .rr_req(cc_req[1]), .rr_addr(cc_addr[1]), .rr_gnt(rr_gnt[3]), .rr_rdy(rr_rdy[3]), .rr_q(rr_q),
    .pr_i(cc1_pr_i), .pr_o(cc1_pr_o)
);

/////////////////////////////  Boards  /////////////////////////////

// variant 0: test card (delete with rtl/boards/testcard/ when the first real board lands)
logic        tc_ce, tc_hs, tc_vs, tc_hb, tc_vb;
logic  [7:0] tc_r, tc_g, tc_b, tc_hs_d;
logic signed [15:0] tc_audio;
logic [11:0] tc_rom_a12;

assign tc_rom_a = {{(ROM_AW-12){1'b0}}, tc_rom_a12};

testcard_board testcard
(
    .clk(clk),
    .reset(reset | ~is_tc),
    .pause(pause),
    .ce_pix(tc_ce),
    .in_ports(in_ports[47:0]),
    .rom_a(tc_rom_a12),
    .rom_d(rom0_d),
    .crt_flip(crt_flip),
    .h_adj(h_adj),
    .v_adj(v_adj),
    .video_r(tc_r),
    .video_g(tc_g),
    .video_b(tc_b),
    .video_hs(tc_hs),
    .video_vs(tc_vs),
    .video_hblank(tc_hb),
    .video_vblank(tc_vb),
    .audio(tc_audio),
    .hs_address(hs_address),
    .hs_data_in(hs_data_in),
    .hs_data_out(tc_hs_d),
    .hs_write(hs_write),
    .pr_i(tc_pr_i),
    .pr_o(pool_o[0:0])
);

// variant 1: Vs. UniSystem (core byte = mapper / protection mode, 13 = SMB bootleg; flags2[2:0] = PPU type).
// rp2a03 slot 0, PPU slot 0, RAM blocks 0-3, rom_rows client 2 (CHR rows)
logic        vsu_ce, vsu_hs, vsu_vs, vsu_hb, vsu_vb;
logic  [7:0] vsu_r, vsu_g, vsu_b, vsu_hs_d;
logic signed [15:0] vsu_audio, vsu_audio_r;
logic        vsu_bce, vsu_bhs, vsu_bvs, vsu_bhb, vsu_bvb;
logic  [7:0] vsu_br, vsu_bg, vsu_bb;
logic signed [15:0] vsu_baudio, vsu_baudio_r;
// SMB bootleg board side (variant 1, core byte 13; declared here: the shared pacer below takes its dots)
logic        bl_bce, bl_bhs, bl_bvs, bl_bhb, bl_bvb;
logic  [7:0] bl_br, bl_bg, bl_bb;
logic signed [15:0] bl_baudio_l, bl_baudio_r;
chip_pool_pkg::rp2c0x_i_t   vsuni_ppu_0_i;
chip_pool_pkg::t65_i_t      bl_t65_0_i;
chip_pool_pkg::z80r_i_t     bl_z80_0_i;
chip_pool_pkg::sn76489_i_t  bl_sn76489_0_i, bl_sn76489_1_i;
ram_pool_pkg::pram_i_t [6:0] bl_pr_i;
ram_pool_pkg::pram_i_t [3:0] vsuni_pr_i;
logic [ROM_AW-1:0] bl_rom0_a, bl_rom1_a, vsuni_rom0_a;

assign vsu_t65_0_i      = is_bl ? bl_t65_0_i : t65_idle;
assign vsu_z80_0_i      = is_bl ? bl_z80_0_i : z80_idle;
assign vsu_sn76489_0_i  = is_bl ? bl_sn76489_0_i : sn_idle;
assign vsu_sn76489_1_i  = is_bl ? bl_sn76489_1_i : sn_idle;
assign vsu_rom0_a       = is_bl ? bl_rom0_a : vsuni_rom0_a;
assign vsu_rom1_a       = is_bl ? bl_rom1_a : '0;
assign vsu_ppu_0_i      = vsuni_ppu_0_i;             // the SMB bootleg has no PPU (its board is the video circuit)
assign vsu_rr_req       = 2'd0;
assign vsu_rr_addr      = '0;
assign vsu_pr_i[6:4]    = is_bl ? bl_pr_i[6:4] : '0;
assign vsu_pr_i[3:0]    = is_bl ? bl_pr_i[3:0] : vsuni_pr_i;
assign vsu_hs_d         = vs_hs_d;

// variant 2 board side (declared here: the shared pacer below takes its dots)
logic        vsd_bce, vsd_bhs, vsd_bvs, vsd_bhb, vsd_bvb;
logic  [7:0] vsd_br, vsd_bg, vsd_bb, vsd_br2, vsd_bg2, vsd_bb2;
logic signed [15:0] vsd_baudio_l, vsd_baudio_r;

// board time vs real time: a board may stall (DDR3 rows) or run up to 2x; raster_pace shows its dots at the real dot clock
logic       pace_run, pace_don;
logic [2:0] dot_div = 3'd0;
always_ff @(posedge clk) dot_div <= dot_div + 3'd1;
wire        dot_vs = dot_div == 3'd7;                      // Vs.: 21.47727 MHz / 4 = CLK_SYS / 8
logic [11:0] dot_acc = 12'd0;                             // SMB bootleg: 16 / 3 MHz = 352 / 2835 of CLK_SYS (472.5 / 11 MHz)
wire         dot_bl = dot_acc >= 12'd2835 - 12'd352;
always_ff @(posedge clk) dot_acc <= dot_bl ? dot_acc - (12'd2835 - 12'd352) : dot_acc + 12'd352;
wire        dot_ce = is_bl ? dot_bl : dot_vs;
logic [83:0] pace_dot;
logic [15:0] pace_underflows;
localparam int PACE_AW = 11;
logic [PACE_AW:0] pace_level;
wire  [83:0] pace_bd = is_vsd ? {vsd_br, vsd_bg, vsd_bb, vsd_br2, vsd_bg2, vsd_bb2, vsd_bhs, vsd_bvs, vsd_bhb, vsd_bvb,
                                 vsd_baudio_l, vsd_baudio_r}
                     : is_bl  ? {bl_br, bl_bg, bl_bb, 24'd0, bl_bhs, bl_bvs, bl_bhb, bl_bvb, bl_baudio_l, bl_baudio_r}
                              : {vsu_br, vsu_bg, vsu_bb, 24'd0, vsu_bhs, vsu_bvs, vsu_bhb, vsu_bvb, vsu_baudio, vsu_baudio_r};
raster_pace #(.DW(84), .AW(PACE_AW), .HIGH((1 << PACE_AW) - 192), .START(1 << (PACE_AW - 1))) pace
(
    .clk(clk), .reset(reset | ~(is_vsu | is_vsd)), .b_ce(is_vsd ? vsd_bce : is_bl ? bl_bce : vsu_bce), .b_d(pace_bd),
    .run(pace_run), .d_ce(dot_ce), .d_q(pace_dot), .d_on(pace_don), .underflows(pace_underflows), .level(pace_level)
);
assign vsu_ce = dot_ce;
`ifdef VERILATOR
integer pd_fr = 0, pd_min = 1 << 20;
logic   pd_vb = 1'b1;
always_ff @(posedge clk) if (pace_don && dot_ce && pd_fr >= 10 && int'(pace_level) < pd_min) pd_min <= int'(pace_level);
always_ff @(posedge clk) if (dot_ce && pace_don) begin
    pd_vb <= pace_dot[32];
    if (pace_dot[32] && !pd_vb) begin
        pd_fr <= pd_fr + 1;
        if (pd_fr % 300 == 299) $display("display frame %0d: raster_pace underflows %0d, lowest level %0d of %0d (deepest dip %0d dots)", pd_fr + 1, pace_underflows, pd_min, (1 << PACE_AW) - 192, (1 << PACE_AW) - 192 - pd_min);
    end
end
`endif
assign {vsu_r, vsu_g, vsu_b} = pace_dot[83:60];
assign {vsu_hs, vsu_vs}      = pace_don ? pace_dot[35:34] : 2'b00;
assign {vsu_hb, vsu_vb}      = pace_don ? pace_dot[33:32] : 2'b11;
assign vsu_audio             = pace_dot[31:16];
assign vsu_audio_r           = pace_dot[15:0];

vsuni_board vsuni
(
    .clk(clk),
    .reset(reset | ~is_vsu | is_bl),
    .pause(pause),
    .adv(pace_run),
    .core_byte(core_byte),
    .game_flags2(game_flags2),
    .ce_pix(vsu_bce),
    .in_ports(in_ports),
    .rom_layout(rom_layout),
    .rom0_a(vsuni_rom0_a),
    .rom0_d(rom0_d),
    .rp2a03_0_i(vsu_rp2a03_0_i),
    .rp2a03_0_o(rp2a03_0_o),
    .ppu_0_i(vsuni_ppu_0_i),
    .ppu_0_o(ppu_0_o),
    .pr_i(vsuni_pr_i),
    .pr_o(pool_o[3:0]),
    .chr_en(vsu_chr_en),
    .chr_rd_ix(vsu_rd_ix),
    .chr_la_ix(vsu_la_ix),
    .chr_sw_addr(cc0_sw_addr),
    .chr_sw_ix(vsu_sw_ix),
    .chr_q(cc0_q),
    .chr_hit(cc0_hit),
    .chr_need(vsu_chr_need),
    .gun_x(gun_x),
    .gun_y(gun_y),
    .xhair_en(xhair_en),
    .crt_flip(crt_flip),
    .video_r(vsu_br),
    .video_g(vsu_bg),
    .video_b(vsu_bb),
    .video_hs(vsu_bhs),
    .video_vs(vsu_bvs),
    .video_hblank(vsu_bhb),
    .video_vblank(vsu_bvb),
    .audio_l(vsu_baudio),
    .audio_r(vsu_baudio_r)
);

// SMB bootleg (variant 1, core byte 13): t65 slot 0 direct, z80 slot 0, sn76489 slots 0 / 1, RAM blocks 0-6,
// caches 0 (tile ROM) / 1 (sprite pixels), the borrowed layout line store (frame buffers)
assign fb_borrow = is_bl;
vssmbbl_board vssmbbl
(
    .clk(clk),
    .reset(reset | ~is_bl),
    .pause(pause),
    .adv(pace_run),
    .ce_pix(bl_bce),
    .in_ports(in_ports),
    .rom_layout(rom_layout),
    .rom0_a(bl_rom0_a),
    .rom0_d(rom0_d),
    .rom1_a(bl_rom1_a),
    .rom1_d(rom1_d),
    .t65_0_i(bl_t65_0_i),
    .t65_0_o(t65_0_o),
    .z80_0_i(bl_z80_0_i),
    .z80_0_o(z80_0_o),
    .sn76489_0_i(bl_sn76489_0_i),
    .sn76489_0_o(sn76489_0_o),
    .sn76489_1_i(bl_sn76489_1_i),
    .sn76489_1_o(sn76489_1_o),
    .pr_i(bl_pr_i),
    .pr_o(pool_o[6:0]),
    .chr_ann(bl_ann),
    .chr_ann_ix(bl_la_ix),
    .chr_rd_ix(bl_rd_ix),
    .chr_sw_addr(cc0_sw_addr),
    .chr_sw_ix(bl_sw_ix),
    .chr_q(cc0_q),
    .chr_hit(cc0_hit),
    .chr_need(bl_chr_need),
    .spr_rd_ix(bl_srd_ix),
    .spr_sw_addr(cc1_sw_addr),
    .spr_sw_ix(bl_ssw_ix),
    .spr_q(cc1_q),
    .spr_hit(cc1_hit),
    .spr_need(bl_spr_need),
    .fb_a_addr(fb_a_addr),
    .fb_a_d(fb_a_d),
    .fb_a_we(fb_a_we),
    .fb_a_q(fb_a_q),
    .fb_b_addr(fb_b_addr),
    .fb_b_d(fb_b_d),
    .fb_b_we(fb_b_we),
    .fb_b_q(fb_b_q),
    .video_r(bl_br),
    .video_g(bl_bg),
    .video_b(bl_bb),
    .video_hs(bl_bhs),
    .video_vs(bl_bvs),
    .video_hblank(bl_bhb),
    .video_vblank(bl_bvb),
    .audio_l(bl_baudio_l),
    .audio_r(bl_baudio_r)
);

// variant 2: Vs. DualSystem (two halves: rp2a03 slots 0 / 1, PPU slots 0 / 1, caches 0 / 1; two screens on one
// raster through the shared pacer). RAM blocks 0-4.
logic        vsd_ce, vsd_hs, vsd_vs, vsd_hb, vsd_vb;
logic  [7:0] vsd_r, vsd_g, vsd_b, vsd_r2, vsd_g2, vsd_b2, vsd_hs_d;
logic signed [15:0] vsd_audio_l, vsd_audio_r;
assign vsd_rr_req       = 2'd0;
assign vsd_rr_addr      = '0;
assign vsd_pr_i[RAM_BLOCKS-1:5] = '0;
assign vsd_hs_d         = vs_hs_d;
assign vsd_ce           = dot_ce;
assign {vsd_r, vsd_g, vsd_b}    = pace_dot[83:60];
assign {vsd_r2, vsd_g2, vsd_b2} = pace_dot[59:36];
assign {vsd_hs, vsd_vs}         = pace_don ? pace_dot[35:34] : 2'b00;
assign {vsd_hb, vsd_vb}         = pace_don ? pace_dot[33:32] : 2'b11;
assign vsd_audio_l              = pace_dot[31:16];
assign vsd_audio_r              = pace_dot[15:0];

vsdual_board vsdual
(
    .clk(clk),
    .reset(reset | ~is_vsd),
    .pause(pause),
    .adv(pace_run),
    .game_flags2(game_flags2),
    .gun_x(gun_x),
    .gun_y(gun_y),
    .gun2_x(gun2_x),
    .gun2_y(gun2_y),
    .xhair_en(xhair_en),
    .ce_pix(vsd_bce),
    .in_ports(in_ports),
    .rom_layout(rom_layout),
    .rom0_a(vsd_rom0_a),
    .rom0_d(rom0_d),
    .rom1_a(vsd_rom1_a),
    .rom1_d(rom1_d),
    .rp2a03_0_i(vsd_rp2a03_0_i),
    .rp2a03_0_o(rp2a03_0_o),
    .rp2a03_1_i(vsd_rp2a03_1_i),
    .rp2a03_1_o(rp2a03_1_o),
    .ppu_0_i(vsd_ppu_0_i),
    .ppu_0_o(ppu_0_o),
    .ppu_1_i(vsd_ppu_1_i),
    .ppu_1_o(ppu_1_o),
    .pr_i(vsd_pr_i[4:0]),
    .pr_o(pool_o[4:0]),
    .chr0_rd_ix(vsd_rd_ix0),
    .chr0_la_ix(vsd_la_ix0),
    .chr0_sw_addr(cc0_sw_addr),
    .chr0_sw_ix(vsd_sw_ix0),
    .chr0_q(cc0_q),
    .chr0_hit(cc0_hit),
    .chr0_need(vsd_chr0_need),
    .chr1_rd_ix(vsd_rd_ix1),
    .chr1_la_ix(vsd_la_ix1),
    .chr1_sw_addr(cc1_sw_addr),
    .chr1_sw_ix(vsd_sw_ix1),
    .chr1_q(cc1_q),
    .chr1_hit(cc1_hit),
    .chr1_need(vsd_chr1_need),
    .video_r(vsd_br),
    .video_g(vsd_bg),
    .video_b(vsd_bb),
    .video2_r(vsd_br2),
    .video2_g(vsd_bg2),
    .video2_b(vsd_bb2),
    .video_hs(vsd_bhs),
    .video_vs(vsd_bvs),
    .video_hblank(vsd_bhb),
    .video_vblank(vsd_bvb),
    .audio_l(vsd_baudio_l),
    .audio_r(vsd_baudio_r)
);

assign ce_pix       = is_tc ? tc_ce : is_vsu ? vsu_ce : is_vsd ? vsd_ce : 1'b0;
assign video_r      = is_tc ? tc_r  : is_vsu ? vsu_r  : is_vsd ? vsd_r  : 8'd0;
assign video_g      = is_tc ? tc_g  : is_vsu ? vsu_g  : is_vsd ? vsd_g  : 8'd0;
assign video_b      = is_tc ? tc_b  : is_vsu ? vsu_b  : is_vsd ? vsd_b  : 8'd0;
assign video2_r     = is_vsd ? vsd_r2 : 8'd0;
assign video2_g     = is_vsd ? vsd_g2 : 8'd0;
assign video2_b     = is_vsd ? vsd_b2 : 8'd0;
assign video_hs     = is_tc ? tc_hs : is_vsu ? vsu_hs : is_vsd ? vsd_hs : 1'b0;
assign video_vs     = is_tc ? tc_vs : is_vsu ? vsu_vs : is_vsd ? vsd_vs : 1'b0;
assign video_hblank = is_tc ? tc_hb : is_vsu ? vsu_hb : is_vsd ? vsd_hb : 1'b1;
assign video_vblank = is_tc ? tc_vb : is_vsu ? vsu_vb : is_vsd ? vsd_vb : 1'b1;
assign audio_l      = is_tc ? tc_audio : is_vsu ? vsu_audio : is_vsd ? vsd_audio_l : 16'sd0;
assign audio_r      = is_tc ? tc_audio : is_vsu ? vsu_audio : is_vsd ? vsd_audio_r : 16'sd0;
assign hs_data_out  = is_tc ? tc_hs_d : is_vsu ? vsu_hs_d : is_vsd ? vsd_hs_d : 8'd0;
assign ddr_byte_en   = 1'b0;
assign ddr_byte_addr = 25'd0;

endmodule
