// ---- BAZFRAME Pocket: Sega System 16 multicore (__HALF__) ----
assign bridge_endian_little = 0;
assign user1 = 1'bZ;

wire clk_sys, clk_vid, clk_vid90, clk_ram, clk_aud, sys_locked, aud_locked;
wire pll_locked = sys_locked && aud_locked;
altera_pll #(
    .fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"), .operation_mode("normal"),
    .number_of_clocks(4),
    .output_clock_frequency0("50.349600 MHz"), .phase_shift0("0 ps"),     .duty_cycle0(50),
    .output_clock_frequency1("6.293700 MHz"),  .phase_shift1("0 ps"),     .duty_cycle1(50),
    .output_clock_frequency2("6.293700 MHz"),  .phase_shift2("39722 ps"), .duty_cycle2(50),
    .output_clock_frequency3("50.349600 MHz"), .phase_shift3("4965 ps"), .duty_cycle3(50),   // SDRAM clock
    .pll_type("General"), .pll_subtype("General")
) sys_pll (.rst(1'b0), .refclk(clk_74a), .outclk({clk_ram, clk_vid90, clk_vid, clk_sys}), .locked(sys_locked), .fboutclk(), .fbclk(1'b0));
altera_pll #(
    .fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"), .operation_mode("normal"),
    .number_of_clocks(1), .output_clock_frequency0("12.288000 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
    .pll_type("General"), .pll_subtype("General")
) aud_pll (.rst(1'b0), .refclk(clk_74a), .outclk(clk_aud), .locked(aud_locked), .fboutclk(), .fbclk(1'b0));

assign video_rgb_clock    = clk_vid;
assign video_rgb_clock_90 = clk_vid90;
assign audio_mclk         = clk_aud;

// ---- APF commands + menu registers ----
wire reset_n, allcomplete, osnotify_inmenu, slot_req;
wire [31:0] cmd_bridge_rd_data;
wire        sdram_ready;
reg   [2:0] s_ramrdy = 0;
always @(posedge clk_74a) s_ramrdy <= {s_ramrdy[1:0], sdram_ready};
reg  [7:0] dip0 = 8'h00, dip1 = 8'h00;    // XOR over the game's default DIPs
reg        m_flip = 0;
reg  [3:0] m_hadj = 0, m_vadj = 0;
always @(posedge clk_74a) if (bridge_wr) case (bridge_addr)
    32'h11000000: dip0   <= bridge_wr_data[7:0];
    32'h11000004: dip1   <= bridge_wr_data[7:0];
    32'h11000010: m_flip <= bridge_wr_data[0];
    32'h11000014: m_hadj <= bridge_wr_data[3:0];
    32'h11000018: m_vadj <= bridge_wr_data[3:0];
    default: ;
endcase
always @* begin
    case (bridge_addr)
        32'h11000000: bridge_rd_data = {24'd0, dip0};
        32'h11000004: bridge_rd_data = {24'd0, dip1};
        32'h11000010: bridge_rd_data = {31'd0, m_flip};
        32'h11000014: bridge_rd_data = {28'd0, m_hadj};
        32'h11000018: bridge_rd_data = {28'd0, m_vadj};
        default:      bridge_rd_data = (bridge_addr[31:24] == 8'hF8) ? cmd_bridge_rd_data : 32'd0;
    endcase
end
core_bridge_cmd icb (
    .clk(clk_74a), .reset_n(reset_n),
    .bridge_endian_little(bridge_endian_little), .bridge_addr(bridge_addr),
    .bridge_rd(bridge_rd), .bridge_rd_data(cmd_bridge_rd_data),
    .bridge_wr(bridge_wr), .bridge_wr_data(bridge_wr_data),
    .status_boot_done(pll_locked), .status_setup_done(pll_locked && s_ramrdy[2]), .status_running(reset_n),
    .dataslot_requestread(), .dataslot_requestread_id(), .dataslot_requestread_ack(1'b1), .dataslot_requestread_ok(1'b0),
    .dataslot_requestwrite(slot_req), .dataslot_requestwrite_id(), .dataslot_requestwrite_size(),
    .dataslot_requestwrite_ack(slot_req), .dataslot_requestwrite_ok(1'b1), .dataslot_allcomplete(allcomplete),
    .savestate_supported(1'b0), .savestate_addr(32'd0), .savestate_size(32'd0), .savestate_maxloadsize(32'd0),
    .savestate_start_ack(1'b0), .savestate_start_busy(1'b0), .savestate_start_ok(1'b0), .savestate_start_err(1'b1),
    .savestate_load_ack(1'b0), .savestate_load_busy(1'b0), .savestate_load_ok(1'b0), .savestate_load_err(1'b1),
    .osnotify_inmenu(osnotify_inmenu),
    .target_dataslot_read(1'b0), .target_dataslot_write(1'b0), .target_dataslot_getfile(1'b0), .target_dataslot_openfile(1'b0),
    .target_dataslot_id(16'd0), .target_dataslot_slotoffset(32'd0), .target_dataslot_bridgeaddr(32'd0), .target_dataslot_length(32'd0),
    .target_buffer_param_struct(32'd0), .target_buffer_resp_struct(32'd0),
    .datatable_addr(10'd0), .datatable_wren(1'b0), .datatable_data(32'd0)
);

// ---- host -> clk_sys ----
wire CLK_SYS = clk_sys;
reg [2:0] s_reset_n = 0, s_done = 0, s_menu = 0;
reg [31:0] k1a = 0, k1 = 0, k2a = 0, k2 = 0, k3a = 0, k3 = 0, k4a = 0, k4 = 0, a1a = 0, a1 = 0, a2a = 0, a2 = 0;
reg [15:0] dipa = 0, dips = 0;
reg  [8:0] crt_a = 0, crt = 0;
always @(posedge clk_sys) begin
    s_reset_n <= {s_reset_n[1:0], reset_n};
    s_done    <= {s_done[1:0], allcomplete};
    s_menu    <= {s_menu[1:0], osnotify_inmenu};
    k1a <= cont1_key; k1 <= k1a; k2a <= cont2_key; k2 <= k2a;
    k3a <= cont3_key; k3 <= k3a; k4a <= cont4_key; k4 <= k4a;
    a1a <= cont1_joy; a1 <= a1a; a2a <= cont2_joy; a2 <= a2a;
    dipa <= {dip1, dip0}; dips <= dipa;
    crt_a <= {m_flip, m_hadj, m_vadj}; crt <= crt_a;
end

// ---- ROM loader: .rom = 91 config bytes (MRA index 1), DIP defaults at 96, index-0 image at 128 ----
wire        lf_empty;
wire [54:0] lf_q;
reg         lf_rd = 0;
dcfifo #(.lpm_width(55), .lpm_numwords(512), .lpm_widthu(9), .lpm_showahead("ON"), .lpm_type("dcfifo"),
         .overflow_checking("ON"), .underflow_checking("ON"), .rdsync_delaypipe(4), .wrsync_delaypipe(4),
         .use_eab("ON"), .intended_device_family("Cyclone V")) loadfifo (
    .wrclk(clk_74a), .wrreq(bridge_wr && bridge_addr[31:28] == 4'h0), .data({bridge_addr[22:0], bridge_wr_data}),
    .rdclk(clk_sys), .rdreq(lf_rd), .q(lf_q), .rdempty(lf_empty), .aclr(1'b0));

reg         ioctl_wr = 0;
reg  [24:0] ioctl_addr = 0;
reg   [7:0] ioctl_dout = 0, ioctl_index = 0;
reg   [1:0] bn = 0;
reg   [2:0] gap = 0;
wire        ddr_wait;
wire [22:0] lf_a = lf_q[54:32] + {21'd0, bn};
wire  [7:0] lf_b = lf_q[31 - 8*bn -: 8];
always @(posedge clk_sys) begin
    ioctl_wr <= 0;
    lf_rd    <= 0;
    if (gap != 0) gap <= gap - 3'd1;
    else if (!lf_empty && !ddr_wait && sdram_ready) begin
        ioctl_dout <= lf_b;
        ioctl_wr   <= 1;
        if (lf_a >= 23'd128)     begin ioctl_index <= 8'd0;   ioctl_addr <= {2'd0, lf_a - 23'd128}; end
        else if (lf_a >= 23'd96) begin ioctl_index <= 8'd254; ioctl_addr <= {2'd0, lf_a - 23'd96};
                                       if (lf_a >= 23'd104) ioctl_wr <= 0; end
        else                     begin ioctl_index <= 8'd1;   ioctl_addr <= {2'd0, lf_a};
                                       if (lf_a >= 23'd91) ioctl_wr <= 0; end
        bn  <= bn + 2'd1;
        gap <= 3'd3;
        if (bn == 2'd3) lf_rd <= 1;
    end
end
wire ioctl_download = !s_done[2] || !lf_empty;
reg [15:0] boot_cnt = 0;
always @(posedge clk_sys)
    if (ioctl_download) boot_cnt <= 0; else if (!(&boot_cnt)) boot_cnt <= boot_cnt + 16'd1;
reg reset = 1;
always @(posedge clk_sys) reset <= !s_reset_n[2] || ioctl_download || !(&boot_cnt);

// ---- controls in MiSTer joystick bit order ----
function automatic [15:0] joy(input [31:0] k);
    joy = 16'd0;
    joy[0] = k[3]; joy[1] = k[2]; joy[2] = k[1]; joy[3] = k[0];
    joy[4] = k[4]; joy[5] = k[5]; joy[6] = k[6]; joy[7] = k[7];   // A B X Y
    joy[8] = k[14]; joy[9] = k[15]; joy[10] = k[8];               // Coin=Select, 1P=Start, 2P start=L
    joy[12] = k[10]; joy[13] = k[11];                             // L2 / R2 (dock pads)
endfunction
function automatic [15:0] stick(input [31:0] k, input [15:0] a);  // signed {y, x}; 0 without an analog pad
    stick = k[31:28] == 4'h3 ? {a[15] ^ 1'b1, a[14:8], a[7] ^ 1'b1, a[6:0]} : 16'd0;
endfunction
wire [15:0] joystick_0 = joy(k1), joystick_1 = joy(k2), joystick_2 = joy(k3), joystick_3 = joy(k4);
// registered: controller type -> stick -> board data bus was the critical path on the 16B bitstream
reg  [15:0] joystick_l_analog_0 = 0, joystick_l_analog_1 = 0, joystick_r_analog_0 = 0, joystick_r_analog_1 = 0;
always @(posedge clk_sys) begin
    joystick_l_analog_0 <= stick(k1, a1[15:0]);  joystick_l_analog_1 <= stick(k2, a2[15:0]);
    joystick_r_analog_0 <= stick(k1, a1[31:16]); joystick_r_analog_1 <= stick(k2, a2[31:16]);
end
wire [15:0] joystick_r_analog_2 = 16'd0, joystick_r_analog_3 = 16'd0;
wire [12:0] kb = 13'd0;
wire [28:0] mahjong = 29'd0;
wire  [7:0] paddle_0 = 8'd0;
wire  [8:0] spinner_0 = 9'd0;
wire [24:0] ps2_mouse = 25'd0;

// Pause: R toggles, cleared by reset; the Pocket menu also pauses
reg pause_t = 0, r_q = 0;
always @(posedge clk_sys) begin
    r_q <= k1[9];
    if (reset) pause_t <= 0;
    else if (k1[9] && !r_q) pause_t <= !pause_t;
end
wire pause_cpu = s_menu[2] || pause_t;
wire bhbl, bvbl;

// ---- from Arcade-SegaSystem16.sv, unchanged: game config ----
__CONFIG__
// ---- from Arcade-SegaSystem16.sv: controls and port map ----
__CONTROLS__

// ---- ROM + 16B work RAM in SDRAM (upstream ddr_rom unchanged, DDR3 replaced by ddram_sdram) ----
wire        rom_req, rom_rdy, rom_b_en, rom_b_rdy, ram_we, ram_wbusy;
wire [24:0] rom_addr, rom_b_addr, ram_addr;
wire [63:0] rom_q, ram_din;
wire  [7:0] rom_b_q, ram_be;
wire        g_rd, g_we, g_busy, g_dout_ready;
wire [28:0] g_addr;
wire [63:0] g_din, g_dout;
wire  [7:0] g_be;
ddr_rom #(.ROW_INFL(8), .RAM_WR(1'b1)) rom (
    .clk(clk_sys), .ioctl_download(ioctl_download), .ioctl_wr0(ioctl_wr & (ioctl_index == 8'd0)), .ioctl_addr(ioctl_addr),
    .ioctl_dout(ioctl_dout), .ioctl_wait(ddr_wait),
    .row_req(rom_req), .row_addr(rom_addr), .row_q(rom_q), .row_rdy(rom_rdy),
    .byte_en(rom_b_en), .byte_addr(rom_b_addr), .byte_q(rom_b_q), .byte_rdy(rom_b_rdy),
    .ram_we(ram_we), .ram_addr(ram_addr), .ram_din(ram_din), .ram_be(ram_be), .ram_wbusy(ram_wbusy),
    .sr_we(1'b0), .sr_addr(29'd0), .sr_din(64'd0), .sr_be(8'd0),
    .DDRAM_CLK(), .DDRAM_BUSY(g_busy), .DDRAM_BURSTCNT(), .DDRAM_ADDR(g_addr), .DDRAM_DOUT(g_dout),
    .DDRAM_DOUT_READY(g_dout_ready), .DDRAM_RD(g_rd), .DDRAM_DIN(g_din), .DDRAM_BE(g_be), .DDRAM_WE(g_we)
);
ddram_sdram sdram (
    .clk(clk_sys), .init(!pll_locked), .busy(g_busy), .rd(g_rd), .we(g_we), .addr(g_addr), .din(g_din), .be(g_be),
    .dout(g_dout), .dout_ready(g_dout_ready), .ready(sdram_ready),
    .dram_a(dram_a), .dram_ba(dram_ba), .dram_dq(dram_dq), .dram_dqm(dram_dqm), .dram_cke(dram_cke),
    .dram_ras_n(dram_ras_n), .dram_cas_n(dram_cas_n), .dram_we_n(dram_we_n)
);
altddio_out #(.width(1), .intended_device_family("Cyclone V")) sdclk (
    .datain_h(1'b1), .datain_l(1'b0), .outclock(clk_ram), .dataout(dram_clk),
    .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0), .oe_out());

// ---- board ----
wire ce_pix, hs, vs;
wire [7:0] r, g, b;
wire signed [15:0] audio_l, audio_r;
segasystem16_dispatcher board (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .variant(game_var), .core_byte(core_byte), .game_flags2(game_flags2),
    .game_cfg({game_cfg[6], game_cfg[5], game_cfg[4], game_cfg[3], game_cfg[2], game_cfg[1], game_cfg[0]}),
    .ce_pix(ce_pix), .in_ports(in_ports), .analog(analog), .mahjong(mahjong),
    .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_wr0(ioctl_wr & (ioctl_index == 8'd0)),
    .rom_req(rom_req), .rom_addr(rom_addr), .rom_q(rom_q), .rom_rdy(rom_rdy),
    .rom_b_en(rom_b_en), .rom_b_addr(rom_b_addr), .rom_b_q(rom_b_q), .rom_b_rdy(rom_b_rdy),
    .ram_we(ram_we), .ram_addr(ram_addr), .ram_din(ram_din), .ram_be(ram_be), .ram_wbusy(ram_wbusy),
    .crt_flip(crt[8]), .h_adj(crt[7:4]), .v_adj(crt[3:0]),
    .video_r(r), .video_g(g), .video_b(b), .video_hs(hs), .video_vs(vs), .video_hblank(bhbl), .video_vblank(bvbl),
    .audio_l(audio_l), .audio_r(audio_r),
    .ioctl_wr4(1'b0), .nv_addr(14'd0), .nv_q()
);

// ---- video (clk_vid is phase-aligned with clk_sys, same PLL) ----
reg [23:0] p_rgb = 0;
reg p_de = 0, p_hs = 0, p_vs = 0, hs_q = 0, vs_q = 0;
reg [3:0] hs_dly = 0;
always @(posedge clk_sys) if (ce_pix) begin
    hs_q <= hs; vs_q <= vs;
    p_de  <= !bhbl && !bvbl;
    p_rgb <= (!bhbl && !bvbl) ? {r, g, b} : 24'd0;
    p_vs  <= vs && !vs_q;
    hs_dly <= {hs_dly[2:0], hs && !hs_q};
    p_hs  <= hs_dly[3];
end
reg [23:0] o_rgb; reg o_de, o_hs, o_vs;
wire [2:0]  slot  = !game_flags[4] ? 3'd0 : game_flags[7] ? 3'd2 : 3'd1;
wire [23:0] slotw = {8'd0, slot, 13'd0};   // end-of-line: set scaler slot
always @(posedge clk_vid) begin o_rgb <= (o_de && !p_de) ? slotw : p_rgb; o_de <= p_de; o_hs <= p_hs; o_vs <= p_vs; end
assign video_rgb = o_rgb;
assign video_de  = o_de;
assign video_hs  = o_hs;
assign video_vs  = o_vs;
assign video_skip = 1'b0;

// ---- audio: I2S, 48 kHz from 12.288 MHz ----
reg [15:0] al1, al2, ar1, ar2;
reg [7:0] acnt = 0;
reg [31:0] sh = 0;
always @(posedge clk_aud) begin
    al1 <= pause_cpu ? 16'd0 : audio_l; al2 <= al1;
    ar1 <= pause_cpu ? 16'd0 : audio_r; ar2 <= ar1;
    acnt <= acnt + 8'd1;
    if (acnt[1:0] == 2'd3) begin
        if (acnt[6:2] == 5'd0) sh <= {(acnt[7] ? ar2 : al2), 16'd0};
        else sh <= {sh[30:0], 1'b0};
    end
end
assign audio_lrck = acnt[7];
assign audio_dac  = sh[31];
endmodule
`default_nettype wire
