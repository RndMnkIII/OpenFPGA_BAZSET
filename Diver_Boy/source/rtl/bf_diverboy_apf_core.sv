// Diver Boy on BAZFRAME: Analogue Pocket pin-level core wrapper.
module bf_diverboy_apf_core(
    input wire clk_74a,
    input wire clk_74b,
    inout wire [7:0] cart_tran_bank2,
    output wire cart_tran_bank2_dir,
    inout wire [7:0] cart_tran_bank3,
    output wire cart_tran_bank3_dir,
    inout wire [7:0] cart_tran_bank1,
    output wire cart_tran_bank1_dir,
    inout wire [7:4] cart_tran_bank0,
    output wire cart_tran_bank0_dir,
    inout wire cart_tran_pin30,
    output wire cart_tran_pin30_dir,
    output wire cart_pin30_pwroff_reset,
    inout wire cart_tran_pin31,
    output wire cart_tran_pin31_dir,
    input wire port_ir_rx,
    output wire port_ir_tx,
    output wire port_ir_rx_disable,
    inout wire port_tran_si,
    output wire port_tran_si_dir,
    inout wire port_tran_so,
    output wire port_tran_so_dir,
    inout wire port_tran_sck,
    output wire port_tran_sck_dir,
    inout wire port_tran_sd,
    output wire port_tran_sd_dir,
    output wire [21:16] cram0_a,
    inout wire [15:0] cram0_dq,
    input wire cram0_wait,
    output wire cram0_clk,
    output wire cram0_adv_n,
    output wire cram0_cre,
    output wire cram0_ce0_n,
    output wire cram0_ce1_n,
    output wire cram0_oe_n,
    output wire cram0_we_n,
    output wire cram0_ub_n,
    output wire cram0_lb_n,
    output wire [21:16] cram1_a,
    inout wire [15:0] cram1_dq,
    input wire cram1_wait,
    output wire cram1_clk,
    output wire cram1_adv_n,
    output wire cram1_cre,
    output wire cram1_ce0_n,
    output wire cram1_ce1_n,
    output wire cram1_oe_n,
    output wire cram1_we_n,
    output wire cram1_ub_n,
    output wire cram1_lb_n,
    output wire [12:0] dram_a,
    output wire [1:0] dram_ba,
    inout wire [15:0] dram_dq,
    output wire [1:0] dram_dqm,
    output wire dram_clk,
    output wire dram_cke,
    output wire dram_ras_n,
    output wire dram_cas_n,
    output wire dram_we_n,
    output wire [16:0] sram_a,
    inout wire [15:0] sram_dq,
    output wire sram_oe_n,
    output wire sram_we_n,
    output wire sram_ub_n,
    output wire sram_lb_n,
    input wire vblank,
    output wire dbg_tx,
    input wire dbg_rx,
    output wire user1,
    input wire user2,
    inout wire aux_sda,
    output wire aux_scl,
    output wire vpll_feed,
    output wire [23:0] video_rgb,
    output wire video_rgb_clock,
    output wire video_rgb_clock_90,
    output wire video_de,
    output wire video_skip,
    output wire video_vs,
    output wire video_hs,
    output wire audio_mclk,
    input wire audio_adc,
    output wire audio_dac,
    output wire audio_lrck,
    output wire bridge_endian_little,
    input wire [31:0] bridge_addr,
    input wire bridge_rd,
    output wire [31:0] bridge_rd_data,
    input wire bridge_wr,
    input wire [31:0] bridge_wr_data,
    input wire [31:0] cont1_key,
    input wire [31:0] cont2_key,
    input wire [31:0] cont3_key,
    input wire [31:0] cont4_key,
    input wire [31:0] cont1_joy,
    input wire [31:0] cont2_joy,
    input wire [31:0] cont3_joy,
    input wire [31:0] cont4_joy,
    input wire [15:0] cont1_trig,
    input wire [15:0] cont2_trig,
    input wire [15:0] cont3_trig,
    input wire [15:0] cont4_trig,
    input wire board_cold_arst_n
);
    wire game_clk,pixel_clk,pixel_clk_90,audio_clock,game_lock,audio_lock;
    bf_diverboy_clocks clocks(.ref_a(clk_74a),.board_cold_arst_n(board_cold_arst_n),
        .game_clk(game_clk),.pixel_clk(pixel_clk),.pixel_clk_90(pixel_clk_90),.audio_mclk(audio_clock),
        .game_pll_locked(game_lock),.audio_pll_locked(audio_lock));
    // Forwarded SDRAM clock, inverted so the chip samples mid-cycle (C194 topology).
    altddio_out #(.extend_oe_disable("OFF"),.intended_device_family("Cyclone V"),
        .invert_output("OFF"),.lpm_hint("UNUSED"),.lpm_type("altddio_out"),
        .oe_reg("UNREGISTERED"),.power_up_high("OFF"),.width(1)) forwarded_clock(
        .datain_h(1'b0),.datain_l(1'b1),.outclock(game_clk),.dataout(dram_clk),
        .aclr(1'b0),.aset(1'b0),.oe(1'b1),.outclocken(1'b1),.sclr(1'b0),.sset(1'b0));
    bf_diverboy_guest game(
        .arst_n(board_cold_arst_n),.bridge_clk(clk_74a),
        .game_clk(game_clk),.pixel_clk(pixel_clk),.pixel_clk_90(pixel_clk_90),.audio_mclk(audio_clock),
        .game_pll_locked(game_lock),.audio_pll_locked(audio_lock),
        .bridge_wr(bridge_wr),.bridge_rd(bridge_rd),.bridge_addr(bridge_addr),
        .bridge_wr_data(bridge_wr_data),.bridge_rd_data(bridge_rd_data),
        .bridge_endian_little(bridge_endian_little),
        .pad1_key(cont1_key),.pad2_key(cont2_key),
        .vid_rgb(video_rgb),.vid_hs(video_hs),.vid_vs(video_vs),.vid_de(video_de),.vid_skip(video_skip),
        .video_rgb_clock(video_rgb_clock),.video_rgb_clock_90(video_rgb_clock_90),
        .aud_mclk(audio_mclk),.aud_dac(audio_dac),.aud_lrck(audio_lrck),
        .dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_cke(dram_cke),
        .dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n),.dram_dq(dram_dq),
        .clocks_ready(),.clock_fault(),.game_rst_n(),.image_ready(),
        .video_timing_fault(),.pcm_overrun());
    assign cart_tran_bank2 = 8'bzzzzzzzz;
    assign cart_tran_bank2_dir = 1'b0;
    assign cart_tran_bank3 = 8'bzzzzzzzz;
    assign cart_tran_bank3_dir = 1'b0;
    assign cart_tran_bank1 = 8'bzzzzzzzz;
    assign cart_tran_bank1_dir = 1'b0;
    assign cart_tran_bank0 = 4'b1111;
    assign cart_tran_bank0_dir = 1'b1;
    assign cart_tran_pin30 = 1'b0;
    assign cart_tran_pin30_dir = 1'bz;
    assign cart_pin30_pwroff_reset = 1'b0;
    assign cart_tran_pin31 = 1'bz;
    assign cart_tran_pin31_dir = 1'b0;
    assign port_ir_tx = 1'b0;
    assign port_ir_rx_disable = 1'b1;
    assign port_tran_si = 1'bz;
    assign port_tran_si_dir = 1'b0;
    assign port_tran_so = 1'bz;
    assign port_tran_so_dir = 1'b0;
    assign port_tran_sck = 1'bz;
    assign port_tran_sck_dir = 1'b0;
    assign port_tran_sd = 1'bz;
    assign port_tran_sd_dir = 1'b0;
    assign cram0_a = 6'b000000;
    assign cram0_dq = 16'bzzzzzzzzzzzzzzzz;
    assign cram0_clk = 1'b0;
    assign cram0_adv_n = 1'b1;
    assign cram0_cre = 1'b0;
    assign cram0_ce0_n = 1'b1;
    assign cram0_ce1_n = 1'b1;
    assign cram0_oe_n = 1'b1;
    assign cram0_we_n = 1'b1;
    assign cram0_ub_n = 1'b1;
    assign cram0_lb_n = 1'b1;
    assign cram1_a = 6'b000000;
    assign cram1_dq = 16'bzzzzzzzzzzzzzzzz;
    assign cram1_clk = 1'b0;
    assign cram1_adv_n = 1'b1;
    assign cram1_cre = 1'b0;
    assign cram1_ce0_n = 1'b1;
    assign cram1_ce1_n = 1'b1;
    assign cram1_oe_n = 1'b1;
    assign cram1_we_n = 1'b1;
    assign cram1_ub_n = 1'b1;
    assign cram1_lb_n = 1'b1;
    assign sram_a = 17'b00000000000000000;
    assign sram_dq = 16'bzzzzzzzzzzzzzzzz;
    assign sram_oe_n = 1'b1;
    assign sram_we_n = 1'b1;
    assign sram_ub_n = 1'b1;
    assign sram_lb_n = 1'b1;
    assign dbg_tx = 1'bz;
    assign user1 = 1'bz;
    assign aux_sda = 1'bz;
    assign aux_scl = 1'bz;
    assign vpll_feed = 1'bz;
endmodule
