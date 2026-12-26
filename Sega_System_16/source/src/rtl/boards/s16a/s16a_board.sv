//  Copyright (C) 2026 Rodimus
//  Based on MAME sega/segas16a.cpp (Aaron Giles, BSD-3-Clause)

module s16a_board
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic [55:0] game_cfg,
    output logic        ce_pix,

    input  logic [63:0] in_ports,
    input  logic [63:0] analog,             // {ACCEL, STEER, Z2, Z1, P2 Y, P2 X, P1 Y, P1 X} (top level, controllers.sv)
    input  logic [28:0] mahjong,            // mahjong panel keys, 1 = held (top level, controllers.sv ctl_mahjong)

    output chip_pool_pkg::m68k_i_t         m68k_0_i,
    input  chip_pool_pkg::m68k_o_t         m68k_0_o,
    output logic                           m68k_0_cen_p,
    output logic                           m68k_0_cen_n,
    output logic [22:0]                    m68k_0_dec_a,
    output logic                           m68k_0_dec_op,
    output logic [15:0]                    m68k_0_dec_din,
    output logic  [1:0]                    m68k_0_dec_mode,
    input  logic [15:0]                    m68k_0_dec_dout,
    input  logic                           m68k_0_dec_ready,

    output chip_pool_pkg::z80r_i_t         z80_0_i,
    input  chip_pool_pkg::z80r_o_t         z80_0_o,
    output chip_pool_pkg::sega_decrypt_i_t sega_decrypt_0_i,
    input  chip_pool_pkg::sega_decrypt_o_t sega_decrypt_0_o,
    output chip_pool_pkg::ym2151_i_t         ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t         ym2151_0_o,
    output chip_pool_pkg::mcs48_i_t        mcs48_0_i,
    input  chip_pool_pkg::mcs48_o_t        mcs48_0_o,
    output chip_pool_pkg::t8243_i_t        t8243_0_i,
    input  chip_pool_pkg::t8243_o_t        t8243_0_o,
    output chip_pool_pkg::i8255_i_t        i8255_0_i,
    input  chip_pool_pkg::i8255_o_t        i8255_0_o,
    output chip_pool_pkg::mcs51_i_t        mcs51_0_i,
    input  chip_pool_pkg::mcs51_o_t        mcs51_0_o,

    output logic [14:0] rom0_a,
    input  logic  [7:0] rom0_d,
    output logic  [9:0] rom1_a,
    input  logic  [7:0] rom1_d,

    output logic        rc_req,
    output logic  [2:0] rc_bank,
    output logic [17:0] rc_a,
    input  logic  [7:0] rc_d,
    input  logic        rc_ack,
    output logic        til_req,
    output logic [17:0] til_a,
    input  logic        til_take,
    input  logic        til_rdy,
    output logic        spr_req,
    output logic [18:0] spr_a,
    input  logic        spr_take,
    input  logic        spr_rdy,
    input  logic [63:0] drom_q,
    output logic        smp_en,
    output logic [16:0] smp_a,
    input  logic  [7:0] smp_q,
    input  logic        smp_rdy,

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

    output ram_pool_pkg::pram_i_t [27:0] pr_i,
    input  ram_pool_pkg::pram_o_t [27:0] pr_o
);

localparam [16:0] F_MOD = 17'd62937, PH_INC = 17'd25000, MCU_INC = 17'd10000;
logic [16:0] ph_acc = 17'd0, mcu_acc = 17'd0;
logic        ph_sel = 1'b0, cen_p = 1'b0, cen_n = 1'b0, mcu_ce = 1'b0;
wire         run = ~pause;

always_ff @(posedge clk) begin
    cen_p  <= 1'b0;
    cen_n  <= 1'b0;
    mcu_ce <= 1'b0;
    if (run) begin
        if (ph_acc + PH_INC >= F_MOD) begin
            ph_acc <= ph_acc + PH_INC - F_MOD;
            ph_sel <= ~ph_sel;
            cen_p  <= ~ph_sel;
            cen_n  <= ph_sel;
        end
        else ph_acc <= ph_acc + PH_INC;
        if (mcu_acc + MCU_INC >= F_MOD) begin
            mcu_acc <= mcu_acc + MCU_INC - F_MOD;
            mcu_ce  <= 1'b1;
        end
        else mcu_acc <= mcu_acc + MCU_INC;
    end
end

assign m68k_0_cen_p = cen_p;
assign m68k_0_cen_n = cen_n;

localparam [27:0] WD_TIME = 28'd151048800;
logic [27:0] wd_cnt = 28'd0;
logic        wd_on = 1'b0, wd_fire = 1'b0, wd_kick;
logic  [3:0] wd_hold = 4'd0;
wire         brd_rst = reset | wd_fire;

always_ff @(posedge clk) begin
    if (reset) begin
        wd_on   <= 1'b0;
        wd_cnt  <= 28'd0;
        wd_fire <= 1'b0;
    end
    else if (wd_fire) begin
        wd_hold <= wd_hold + 4'd1;
        if (&wd_hold) begin
            wd_fire <= 1'b0;
            wd_on   <= 1'b0;
        end
    end
    else if (wd_kick) begin
        wd_on  <= 1'b1;
        wd_cnt <= 28'd0;
    end
    else if (wd_on && run) begin
        if (wd_cnt == WD_TIME - 28'd1) begin
            wd_fire <= 1'b1;
            wd_hold <= 4'd0;
        end
        else wd_cnt <= wd_cnt + 28'd1;
    end
end

localparam int WC_W = 15;
localparam int WT_B = 17 - WC_W;
logic [WC_W-3:0] wc_clr_a = '0;
logic            wc_clr = 1'b1;
always_ff @(posedge clk) begin
    if (brd_rst) begin
        wc_clr   <= 1'b1;
        wc_clr_a <= '0;
    end
    else if (wc_clr) begin
        wc_clr_a <= wc_clr_a + 1'b1;
        if (&wc_clr_a) wc_clr <= 1'b0;
    end
end

logic vid_vblank;
logic vbr_q = 1'b1, st_wait = 1'b1;
wire  vb_rise = vid_vblank && !vbr_q;
always_ff @(posedge clk) begin
    vbr_q <= vid_vblank;
    if (brd_rst) st_wait <= 1'b1;
    else if (!wc_clr && vb_rise) st_wait <= 1'b0;
end
wire sys_rst = brd_rst | wc_clr | st_wait;

wire mcu_en  = game_cfg[24];
wire cpu_rst = sys_rst | (mcu_en & mcs51_0_o.p1[6]);

localparam [3:0] R_NONE = 4'd0, R_ROM = 4'd1, R_TILE = 4'd2, R_TEXT = 4'd3, R_SPR = 4'd4, R_PAL = 4'd5, R_IO = 4'd6,
                 R_WDOG = 4'd7, R_WORK = 4'd8;
function automatic [3:0] decode(input [23:16] a);
    decode = R_NONE;
    if (!a[23] && !a[22]) begin
        if (!a[18]) decode = R_ROM;
    end
    else if (a[22] && !a[18]) begin
        if (a[17:16] == 2'b00)      decode = R_TILE;
        else if (a[17:16] == 2'b01) decode = R_TEXT;
    end
    else if (!a[23] && a[22])       decode = R_SPR;
    else if (a[23] && !a[22]) begin
        if (a[18]) decode = R_PAL;
    end
    else begin
        if (!a[17])                  decode = R_IO;
        else if (a[16])              decode = R_WORK;
        else if (a[21:19] == 3'b000) decode = R_WDOG;
    end
endfunction

logic        disp_en;
logic        vid_overrun;
ram_pool_pkg::pram_i_t [27:0] vid_pr_i;
ram_pool_pkg::pram_i_t        snd_pr_i;
logic        snd_ack;

s16a_video video
(
    .clk(clk), .rst(brd_rst),
    .ppi_flip(i8255_0_o.pb_out[7]), .ppi_disp_en(disp_en), .ppi_pc1(i8255_0_o.pc_out[1]),
    .ppi_pc2(i8255_0_o.pc_out[2]), .crt_flip(crt_flip), .spr_numbanks(game_cfg[43:40]),
    .gfx_code_mask({game_cfg[52:48], 8'hFF}), .h_adj(h_adj), .v_adj(v_adj),
    .ce_pix(ce_pix), .video_r(video_r), .video_g(video_g), .video_b(video_b), .video_hs(video_hs),
    .video_vs(video_vs), .video_hblank(video_hblank), .video_vblank(vid_vblank), .vid_overrun(vid_overrun),
    .pr_i(vid_pr_i), .pr_o(pr_o),
    .til_req(til_req), .til_a(til_a), .til_take(til_take), .til_rdy(til_rdy),
    .spr_req(spr_req), .spr_a(spr_a), .spr_take(spr_take), .spr_rdy(spr_rdy), .drom_q(drom_q)
);
assign video_vblank = vid_vblank;

s16a_sound #(.DAC_RESET_FF(1'b0)) sound
(
    .clk(clk), .reset(sys_rst), .pause(pause), .game_cfg(game_cfg[39:0]),
    .latch(i8255_0_o.pa_out), .nmi(~i8255_0_o.pc_out[7]), .ack(snd_ack),
    .z80_0_i(z80_0_i), .z80_0_o(z80_0_o), .sega_decrypt_0_i(sega_decrypt_0_i), .sega_decrypt_0_o(sega_decrypt_0_o),
    .ym2151_0_i(ym2151_0_i), .ym2151_0_o(ym2151_0_o), .mcs48_0_i(mcs48_0_i), .mcs48_0_o(mcs48_0_o),
    .t8243_0_i(t8243_0_i), .t8243_0_o(t8243_0_o),
    .rom0_a(rom0_a), .rom0_d(rom0_d), .rom1_a(rom1_a), .rom1_d(rom1_d),
    .smp_en(smp_en), .smp_a(smp_a), .smp_q(smp_q), .smp_rdy(smp_rdy),
    .ram_i(snd_pr_i), .ram_o(pr_o[10]),
    .audio(audio)
);

wire [23:1] ca     = m68k_0_o.a[23:1];
wire        c_as   = !m68k_0_o.as_n;
wire        c_uds  = !m68k_0_o.uds_n;
wire        c_lds  = !m68k_0_o.lds_n;
wire        c_ds   = c_uds | c_lds;
wire        c_rw   = m68k_0_o.rw;
wire        c_iack = m68k_0_o.fc == 3'b111;
wire        c_prog = m68k_0_o.fc[1:0] == 2'b10;

logic        x_own = 1'b0;
logic [23:0] x_ba = 24'd0;
logic        x_wrq = 1'b0;
logic  [7:0] x_dq = 8'd0;
logic        x_rom = 1'b0;
logic [17:0] x_ro = 18'd0;
logic        x_go = 1'b0;

wire [23:1] ba    = x_own ? x_ba[23:1] : ca;
wire        b_uds = x_own ? !x_ba[0]   : c_uds;
wire        b_lds = x_own ? x_ba[0]    : c_lds;
wire [15:0] bd    = x_own ? {x_dq, x_dq} : m68k_0_o.d[15:0];
wire  [3:0] b_reg = decode(ba[23:16]);

wire [7:0] in_svc = in_ports[7:0],   in_p1   = in_ports[15:8],  in_unu = in_ports[23:16], in_p2 = in_ports[31:24];
wire [7:0] in_ds1 = in_ports[39:32], in_ds2  = in_ports[47:40], in_p3  = in_ports[55:48], in_p4 = in_ports[63:56];

wire [7:0] io_var = game_cfg[39:32];
wire [7:0] an_x1 = analog[7:0],   an_y1 = analog[15:8], an_x2 = analog[23:16], an_y2 = analog[31:24];
wire [7:0] an_z1 = analog[39:32], an_z2 = analog[47:40];
wire [7:0] mj_btn1 = in_ports[55:48], mj_btn2 = in_ports[63:56];
wire [7:0] af_steer = analog[55:48], af_accel = analog[63:56];
wire [7:0] mj_r0 = ~{3'b000, mahjong[28], mahjong[3:0]};
wire [7:0] mj_r1 = ~{4'b0000, mahjong[7:4]};
wire [7:0] mj_r2 = ~{4'b0000, mahjong[11:8]};
wire [7:0] mj_r3 = ~{3'b000, mahjong[22], mahjong[18], mahjong[19], mahjong[13:12]};
wire [7:0] mj_r4 = ~{6'b000000, mahjong[23], mahjong[24]};
wire [7:0] mj_r5 = ~{5'b00000, mahjong[21], mahjong[20], mahjong[17]};
logic [1:0] pp_rd = 2'd0;
logic [1:0] mj_last1 = 2'd0, mj_last2 = 2'd0;
logic [2:0] mj_num = 3'd0;
logic [7:0] mj_row;
always_comb begin
    case (mj_num)
        3'd0:    mj_row = mj_r0;
        3'd1:    mj_row = mj_r1;
        3'd2:    mj_row = mj_r2;
        3'd3:    mj_row = mj_r3;
        3'd4:    mj_row = mj_r4;
        3'd5:    mj_row = mj_r5;
        default: mj_row = 8'hFF;
    endcase
end

wire        vc_sel = i8255_0_o.pb_out[2];
wire  [7:0] an1 = vc_sel ? an_y1 : an_x1, an2 = vc_sel ? an_y2 : an_x2;

function automatic [7:0] onehot8(input [2:0] n);
    onehot8 = 8'd1 << n;
endfunction
wire  [3:0] af_sn = af_steer[7:4];
wire  [7:0] af_left  = af_sn[3] ? 8'h00 : onehot8(3'd7 - af_sn[2:0]);
wire  [7:0] af_right = af_sn[3] ? onehot8(af_sn[2:0]) : 8'h00;
wire  [2:0] af_acc   = af_accel[7:6] == 2'd0 ? 3'b000 : 3'b001 << (af_accel[7:6] - 2'd1);

logic [7:0] in_slot;
always_comb begin
    case (ba[2:1])
        2'd0:    in_slot = in_svc;
        2'd1:    in_slot = in_p1;
        2'd2:    in_slot = in_unu;
        default: in_slot = in_p2;
    endcase
    case (io_var)
        8'd2: case (ba[2:1])
                  2'd0: in_slot = in_svc | {an2[7], an1[7], 6'd0};
                  2'd1: in_slot = {mj_btn1[7], an1[6:0]};
                  2'd2: in_slot = vc_sel ? {an_z2[7:4], an_z1[7:4]} : {2'b00, mj_last2, 2'b00, mj_last1};
                  default: in_slot = {mj_btn2[7], an2[6:0]};
              endcase
        8'd3: if (ba[2:1] == 2'd1)
                  case (pp_rd)
                      2'd0: in_slot = in_p1;
                      2'd1: in_slot = in_p2;
                      2'd2: in_slot = in_p3;
                      default: in_slot = in_p4;
                  endcase
        8'd4: if (ba[1]) in_slot = ba[2] ? an2 : an1;
        8'd5: if (ba[2:1] == 2'd1)      in_slot = mj_row != 8'hFF ? ~onehot8(mj_num) : 8'hFF;
              else if (ba[2:1] == 2'd2) in_slot = mj_row;
        8'd6: case (ba[2:1])
                  2'd1: in_slot = {in_p1[7:4], 1'b1, ~af_acc};
                  2'd2: in_slot = ~af_right;
                  2'd3: in_slot = ~af_left;
                  default: ;
              endcase
        default: ;
    endcase
end

logic [15:0] io_rd;
always_comb begin
    case (ba[13:12])
        2'd0:    io_rd = {8'h00, i8255_0_o.dout};
        2'd1:    io_rd = {8'h00, in_slot};
        2'd2:    io_rd = {8'h00, ba[1] ? in_ds2 : in_ds1};
        default: io_rd = 16'hFFFF;
    endcase
end

localparam [3:0] B_IDLE = 4'd0, B_PC = 4'd1, B_ROMHI = 4'd2, B_ROMGAP = 4'd3, B_ROMLO = 4'd4, B_DEC1 = 4'd5,
                 B_DEC2 = 4'd6, B_RD = 4'd7, B_DONE = 4'd8, B_XROM = 4'd9, B_XROMW = 4'd10;
logic  [3:0] bst = B_IDLE;
logic        mq = 1'b0;
logic  [3:0] r_reg = R_NONE;
logic        r_uds = 1'b0, r_lds = 1'b0;
logic [15:0] mrd = 16'hFFFF;
logic        w_go = 1'b0;
logic        x_done = 1'b0;
logic  [7:0] x_rdat = 8'hFF;
logic        rd_kick = 1'b0;

logic        wc_we = 1'b0;
logic [15:0] wc_d = 16'd0;
logic  [7:0] wc_t = 8'd0;
wire   [7:0] wc_tq  = pr_o[15].a_q;
wire  [15:0] wc_q   = {pr_o[13].a_q, pr_o[14].a_q};
wire   [3:0] wc_wb  = 4'd1 << ca[2:1];
wire         wc_tok = wc_tq[WT_B-1:0] == ca[17:WC_W+1];
wire         wc_hit = wc_tok && |(wc_tq[WT_B+3:WT_B] & wc_wb);

always_ff @(posedge clk) begin
    w_go    <= 1'b0;
    wc_we   <= 1'b0;
    x_done  <= 1'b0;
    rd_kick <= 1'b0;
    if (brd_rst) begin
        bst    <= B_IDLE;
        rc_req <= 1'b0;
        pp_rd  <= 2'd0;
        mj_last1 <= 2'd0;
        mj_last2 <= 2'd0;
    end
    else case (bst)
        B_IDLE:
            if (x_go) begin
                mq    <= 1'b1;
                r_reg <= b_reg;
                r_uds <= b_uds;
                r_lds <= b_lds;
                if (x_rom)      bst <= B_XROM;
                else if (x_wrq) begin w_go <= 1'b1; bst <= B_DONE; end
                else            bst <= B_RD;
            end
            else if (!x_own && !cpu_rst && c_as && c_ds && !c_iack) begin
                mq    <= 1'b0;
                r_reg <= b_reg;
                r_uds <= c_uds;
                r_lds <= c_lds;
                if (b_reg == R_ROM && c_rw) begin
                    if (m68k_0_dec_ready) bst <= B_PC;
                end
                else if (!c_rw) begin w_go <= 1'b1; bst <= B_DONE; end
                else bst <= B_RD;
            end
        B_PC:
            if (wc_hit) bst <= B_DEC1;
            else begin
                rc_bank <= 3'd0;
                rc_a    <= {1'b0, ca[17:1]};
                rc_req  <= 1'b1;
                wc_t    <= wc_tok ? (wc_tq | {{(4-WT_B){1'b0}}, wc_wb, {WT_B{1'b0}}})
                                  : {{(4-WT_B){1'b0}}, wc_wb, ca[17:WC_W+1]};
                bst     <= B_ROMHI;
            end
        B_ROMHI:
            if (rc_ack) begin
                mrd[15:8] <= rc_d;
                rc_req    <= 1'b0;
                bst       <= B_ROMGAP;
            end
        B_ROMGAP: begin
            rc_bank <= 3'd1;
            rc_a    <= {1'b1, ca[17:1]};
            rc_req  <= 1'b1;
            bst     <= B_ROMLO;
        end
        B_ROMLO:
            if (rc_ack) begin
                rc_req <= 1'b0;
                wc_we  <= 1'b1;
                wc_d   <= {mrd[15:8], rc_d};
                bst    <= B_DEC1;
            end
        B_DEC1: bst <= B_DEC2;
        B_DEC2: begin
            mrd <= m68k_0_dec_dout;
            bst <= B_DONE;
        end
        B_RD: begin
            case (r_reg)
                R_WORK: mrd <= {pr_o[0].a_q, pr_o[1].a_q};
                R_TILE: mrd <= {pr_o[2].a_q, pr_o[3].a_q};
                R_TEXT: mrd <= {pr_o[4].a_q, pr_o[5].a_q};
                R_PAL:  mrd <= {pr_o[6].a_q, pr_o[7].a_q};
                R_SPR:  mrd <= {pr_o[8].a_q, pr_o[9].a_q};
                R_IO:   mrd <= io_rd;
                default: mrd <= 16'hFFFF;
            endcase
            if (r_reg == R_WDOG) rd_kick <= 1'b1;
            if (r_reg == R_IO && ba[13:12] == 2'd1) begin
                if (io_var == 8'd3) begin
                    if (ba[2:1] == 2'd0) pp_rd <= 2'd0;
                    if (ba[2:1] == 2'd1) pp_rd <= pp_rd + 2'd1;
                end
                if (io_var == 8'd2 && ba[2:1] == 2'd2 && !vc_sel) begin
                    if (!mj_btn1[0])      mj_last1 <= 2'd0;
                    else if (!mj_btn1[1]) mj_last1 <= 2'd1;
                    else if (!mj_btn1[2]) mj_last1 <= 2'd2;
                    else if (!mj_btn1[3]) mj_last1 <= 2'd3;
                    if (!mj_btn2[0])      mj_last2 <= 2'd0;
                    else if (!mj_btn2[1]) mj_last2 <= 2'd1;
                    else if (!mj_btn2[2]) mj_last2 <= 2'd2;
                    else if (!mj_btn2[3]) mj_last2 <= 2'd3;
                end
            end
            bst <= B_DONE;
        end
        B_XROM: begin
            rc_bank <= {2'b00, ~x_ro[0]};
            rc_a    <= {~x_ro[0], x_ro[17:1]};
            rc_req  <= 1'b1;
            bst     <= B_XROMW;
        end
        B_XROMW:
            if (rc_ack) begin
                rc_req <= 1'b0;
                mrd    <= {rc_d, rc_d};
                bst    <= B_DONE;
            end
        B_DONE:
            if (mq) begin
                x_done <= 1'b1;
                x_rdat <= r_lds ? mrd[7:0] : mrd[15:8];
                bst    <= B_IDLE;
            end
            else if (!c_as || !c_ds) bst <= B_IDLE;
        default: bst <= B_IDLE;
    endcase
end

assign m68k_0_dec_mode = game_cfg[1:0];
assign m68k_0_dec_a    = {6'd0, ca[17:1]};
assign m68k_0_dec_op   = c_prog;
assign m68k_0_dec_din  = bst == B_ROMLO ? {mrd[15:8], rc_d} : wc_q;

logic vb_ok = 1'b0, irq4 = 1'b0;
wire  vblank = vid_vblank & vb_ok;
always_ff @(posedge clk) begin
    if (sys_rst) vb_ok <= 1'b0;
    else if (vb_rise) vb_ok <= 1'b1;
    if (sys_rst) irq4 <= 1'b0;
    else if (c_as && c_iack && ca[3:1] == 3'd4) irq4 <= 1'b0;
    else if (vb_rise && !mcu_en) irq4 <= 1'b1;
end

logic x_br = 1'b0, x_bgack = 1'b0;

always_comb begin
    m68k_0_i         = '0;
    m68k_0_i.d       = {16'd0, mrd};
    m68k_0_i.dtack_n = !(bst == B_DONE && !mq);
    m68k_0_i.dsack_n = 2'b11;
    m68k_0_i.sterm_n = 1'b1;
    m68k_0_i.berr_n  = 1'b1;
    m68k_0_i.halt_n  = ~cpu_rst;
    m68k_0_i.reset_n = ~cpu_rst;
    m68k_0_i.vpa_n   = ~(c_iack && c_as);
    m68k_0_i.avec_n  = 1'b1;
    m68k_0_i.cdis_n  = 1'b1;
    m68k_0_i.ipl_n   = mcu_en ? mcs51_0_o.p1[2:0] : irq4 ? 3'b011 : 3'b111;
    m68k_0_i.br_n    = ~x_br;
    m68k_0_i.bgack_n = ~x_bgack;
    m68k_0_i.mode    = 1'b1;
end

wire ppi_sel = r_reg == R_IO && ba[13:12] == 2'd0;
wire ppi_wr  = w_go && ppi_sel && r_lds;

always_comb begin
    i8255_0_i         = '0;
    i8255_0_i.reset   = brd_rst;
    i8255_0_i.cs      = ppi_sel && (bst == B_RD || w_go);
    i8255_0_i.rd      = bst == B_RD;
    i8255_0_i.wr      = ppi_wr;
    i8255_0_i.a       = ba[2:1];
    i8255_0_i.din     = bd[7:0];
    i8255_0_i.stb_a_n = 1'b1;
    i8255_0_i.ack_a_n = ~snd_ack;
    i8255_0_i.pc2_n   = 1'b1;
end

logic ppi_pbw = 1'b0;
logic       pb2_prev = 1'b0;
always_ff @(posedge clk) begin
    ppi_pbw <= ppi_wr && (ba[2:1] == 2'd1 || (ba[2:1] == 2'd3 && bd[7]));
    if (brd_rst) begin
        disp_en <= 1'b0;
        pb2_prev <= 1'b0;
        mj_num  <= 3'd0;
    end
    else begin
        if (ppi_pbw) begin
            disp_en <= i8255_0_o.pb_out[4];
            pb2_prev <= i8255_0_o.pb_out[2];
            if (io_var == 8'd5 && !pb2_prev && i8255_0_o.pb_out[2]) mj_num <= mj_num == 3'd5 ? 3'd0 : mj_num + 3'd1;
        end
        if (mcu_en && mcs51_0_o.p_wr[1] && mcs51_0_o.p1[6]) disp_en <= 1'b1;
    end
end

localparam [1:0] K_FF = 2'd0, K_WDOG = 2'd1, K_BUS = 2'd2, K_ROM = 2'd3;
wire        x_req = mcs51_0_o.x_rd || mcs51_0_o.x_wr;
wire [15:0] xa    = mcs51_0_o.x_a;
logic [1:0]  xk;
logic [23:0] xk_ba;
logic [17:0] xk_ro;
always_comb begin
    xk    = K_FF;
    xk_ba = 24'd0;
    xk_ro = 18'd0;
    case (mcs51_0_o.p1[5:3])
        3'd0:
            if (xa < 16'h3FFF) xk = mcs51_0_o.x_rd ? K_WDOG : K_FF;
            else if (xa[15:14] == 2'b01) begin xk = K_BUS; xk_ba = 24'hC70001 ^ {10'd0, xa[13:0]}; end
            else if (xa[15:14] == 2'b10) begin xk = K_BUS; xk_ba = 24'hC40001 ^ {10'd0, xa[13:0]}; end
        3'd1:
            if (!xa[15])                begin xk = K_BUS; xk_ba = 24'h400001 ^ {9'd0, xa[14:0]}; end
            else if (xa[14:12] == 3'd0) begin xk = K_BUS; xk_ba = 24'h410001 ^ {12'd0, xa[11:0]}; end
        3'd3: begin xk = K_BUS; xk_ba = 24'h840001 ^ {8'd0, xa}; end
        3'd5: if (mcs51_0_o.x_rd) begin xk = K_ROM; xk_ro = {2'b00, xa}; end
        3'd6: if (mcs51_0_o.x_rd) begin xk = K_ROM; xk_ro = {2'b01, xa}; end
        3'd7: if (mcs51_0_o.x_rd) begin xk = K_ROM; xk_ro = {2'b10, xa}; end
        default: ;
    endcase
end

localparam [2:0] X_IDLE = 3'd0, X_REQ = 3'd1, X_RUN = 3'd2, X_WAIT = 3'd3, X_END = 3'd4;
logic [2:0] xst = X_IDLE;
logic       x_ack_r = 1'b0, x_kick = 1'b0;
logic [7:0] x_di_r = 8'hFF;

always_ff @(posedge clk) begin
    x_go    <= 1'b0;
    x_ack_r <= 1'b0;
    x_kick  <= 1'b0;
    if (sys_rst || !mcu_en) begin
        xst     <= X_IDLE;
        x_own   <= 1'b0;
        x_br    <= 1'b0;
        x_bgack <= 1'b0;
    end
    else case (xst)
        X_IDLE:
            if (x_req) begin
                x_ba  <= xk_ba;
                x_ro  <= xk_ro;
                x_wrq <= mcs51_0_o.x_wr;
                x_dq  <= mcs51_0_o.x_do;
                x_rom <= xk == K_ROM;
                if (xk == K_FF || xk == K_WDOG) begin
                    x_kick  <= xk == K_WDOG;
                    x_di_r  <= xk == K_WDOG ? 8'h00 : 8'hFF;
                    x_ack_r <= 1'b1;
                    xst     <= X_END;
                end
                else if (cpu_rst && bst == B_IDLE) begin
                    x_own <= 1'b1;
                    xst   <= X_RUN;
                end
                else begin
                    x_br <= 1'b1;
                    xst  <= X_REQ;
                end
            end
        X_REQ:
            if ((!m68k_0_o.bg_n || cpu_rst) && m68k_0_o.as_n && bst == B_IDLE) begin
                x_bgack <= !cpu_rst;
                x_br    <= 1'b0;
                x_own   <= 1'b1;
                xst     <= X_RUN;
            end
        X_RUN: begin
            x_go <= 1'b1;
            xst  <= X_WAIT;
        end
        X_WAIT:
            if (x_done) begin
                x_di_r  <= x_rdat;
                x_ack_r <= 1'b1;
                x_own   <= 1'b0;
                x_bgack <= 1'b0;
                xst     <= X_END;
            end
        X_END: if (!x_req && !x_ack_r) xst <= X_IDLE;
        default: xst <= X_IDLE;
    endcase
end

assign wd_kick = rd_kick | x_kick;

always_comb begin
    mcs51_0_i        = '0;
    mcs51_0_i.rst    = sys_rst | ~mcu_en;
    mcs51_0_i.por    = reset;
    mcs51_0_i.osc_ce = mcu_en & mcu_ce;
    mcs51_0_i.x_di   = x_di_r;
    mcs51_0_i.x_ack  = x_ack_r;
    mcs51_0_i.p0_in  = 8'hFF;
    mcs51_0_i.p1_in  = 8'hFF;
    mcs51_0_i.p2_in  = 8'hFF;
    mcs51_0_i.p3_in  = {4'hF, i8255_0_o.pb_out[6], ~vblank, 2'b11};
end

wire w_hi = w_go && r_uds;
wire w_lo = w_go && r_lds;

always_comb begin
    pr_i = '0;
    for (int n = 2; n <= 9; n++) begin
        pr_i[n].b_addr = vid_pr_i[n].b_addr;
        pr_i[n].b_d    = vid_pr_i[n].b_d;
        pr_i[n].b_we   = vid_pr_i[n].b_we;
    end
    pr_i[10] = snd_pr_i;
    pr_i[11] = vid_pr_i[11];
    pr_i[12] = vid_pr_i[12];
    for (int n = 16; n <= 27; n++) pr_i[n] = vid_pr_i[n];

    pr_i[0].a_addr = {3'd0, ba[13:1]};
    pr_i[0].a_d    = bd[15:8];
    pr_i[0].a_we   = w_hi && r_reg == R_WORK;
    pr_i[1].a_addr = {3'd0, ba[13:1]};
    pr_i[1].a_d    = bd[7:0];
    pr_i[1].a_we   = w_lo && r_reg == R_WORK;
    pr_i[2].a_addr = {2'd0, ba[14:1]};
    pr_i[2].a_d    = bd[15:8];
    pr_i[2].a_we   = w_hi && r_reg == R_TILE;
    pr_i[3].a_addr = {2'd0, ba[14:1]};
    pr_i[3].a_d    = bd[7:0];
    pr_i[3].a_we   = w_lo && r_reg == R_TILE;
    pr_i[4].a_addr = {5'd0, ba[11:1]};
    pr_i[4].a_d    = bd[15:8];
    pr_i[4].a_we   = w_hi && r_reg == R_TEXT;
    pr_i[5].a_addr = {5'd0, ba[11:1]};
    pr_i[5].a_d    = bd[7:0];
    pr_i[5].a_we   = w_lo && r_reg == R_TEXT;
    pr_i[6].a_addr = {5'd0, ba[11:1]};
    pr_i[6].a_d    = bd[15:8];
    pr_i[6].a_we   = w_hi && r_reg == R_PAL;
    pr_i[7].a_addr = {5'd0, ba[11:1]};
    pr_i[7].a_d    = bd[7:0];
    pr_i[7].a_we   = w_lo && r_reg == R_PAL;
    pr_i[8].a_addr = {6'd0, ba[10:1]};
    pr_i[8].a_d    = bd[15:8];
    pr_i[8].a_we   = w_hi && r_reg == R_SPR;
    pr_i[9].a_addr = {6'd0, ba[10:1]};
    pr_i[9].a_d    = bd[7:0];
    pr_i[9].a_we   = w_lo && r_reg == R_SPR;

    pr_i[13].a_addr = {{(16-WC_W){1'b0}}, ca[WC_W:1]};
    pr_i[13].a_d    = wc_d[15:8];
    pr_i[13].a_we   = wc_we;
    pr_i[14].a_addr = {{(16-WC_W){1'b0}}, ca[WC_W:1]};
    pr_i[14].a_d    = wc_d[7:0];
    pr_i[14].a_we   = wc_we;
    pr_i[15].a_addr = {{(18-WC_W){1'b0}}, wc_clr ? wc_clr_a : ca[WC_W:3]};
    pr_i[15].a_d    = wc_clr ? 8'd0 : wc_t;
    pr_i[15].a_we   = wc_clr || wc_we;
end

/* verilator lint_off UNUSED */
wire unused = &{1'b0, game_cfg[23:2], game_cfg[31:25], game_cfg[47:44], game_cfg[55:53], vid_overrun,
                m68k_0_o, mcs51_0_o, pr_o, in_p3, in_p4, an_z1[3:0],
                an_z2[3:0], mj_btn1[6:4], mj_btn2[6:4], af_steer[3:0], af_accel[5:0], vid_pr_i, x_ba[0], ba[15],
                mahjong[16:14], mahjong[27:25]};
/* verilator lint_on UNUSED */

endmodule
