// Native platform adapter; original game RTL unchanged.
module krull_pocket_board (
    input wire clk_sys50, clk_video40, clk_cpu100,
    input wire reset, pause, loading, rom_wr,
    input wire [17:0] rom_addr,
    input wire [7:0] rom_data,
    input wire [7:0] dips,
    input wire start1, start2, coin, service, service_select,
    input wire move_up, move_down, move_left, move_right,
    input wire shoot_up, shoot_down, shoot_left, shoot_right,
    input wire column_bug, cpu_square, clean_nvram,
    output wire [23:0] rgb,
    output wire pixel_clk, hblank, vblank, hs, vs,
    output wire signed [15:0] speech, dac,
    output wire [19:0] cpu_addr,
    output wire cpu_rd, cpu_wr,
    output wire [31:0] write_seq
);
    reg [3:0] cpu_div = 0;
    reg cpu_ce = 0;
    reg cpu_sq = 1;
    reg [5:0] sound_div = 0;
    reg sound_ce = 0;
    reg [1:0] video_div = 0;
    reg vclk = 0;
    wire clk10 = video_div[1];
    always @(posedge clk_sys50) begin
        cpu_ce <= 0;
        sound_ce <= 0;
        if (cpu_div == 9) begin cpu_div <= 0; cpu_ce <= 1; cpu_sq <= ~pause; end
        else begin cpu_div <= cpu_div + 1'b1; if (cpu_div == 4) cpu_sq <= 0; end
        if (sound_div == 55) begin sound_div <= 0; sound_ce <= 1; end
        else sound_div <= sound_div + 1'b1;
    end
    always @(posedge clk_video40) video_div <= video_div + 1'b1;
    always @(posedge clk10) vclk <= ~vclk;
    assign pixel_clk = vclk;
    wire board_reset = reset | loading;
    wire [7:0] ip1 = {start2,start1,3'b000,coin,service_select,~service};
    wire [7:0] ip4 = {move_left,move_down,move_right,move_up,shoot_left,shoot_down,shoot_right,shoot_up};
    wire [5:0] sound_command;
    wire [7:0] red,green,blue;
    mylstar_board game(
        .clk_sys(clk_sys50), .reset(board_reset), .CLK(clk10), .CLK5(vclk),
        .CPU_CORE_CLK(clk_cpu100), .CPU_CLK((cpu_square ? cpu_sq : (cpu_ce & ~pause))),
        .red(red), .green(green), .blue(blue),
        .IP1710(ip1), .IP4740(ip4), .IPA1J2(8'b0), .IPA1J2_Y(8'b0),
        .OP2720(sound_command), .dip_switch(dips),
        .rom_init(loading & rom_wr), .rom_init_address(rom_addr),
        .rom_init_data(rom_data), .rom_index(8'b0),
        .nvram_init(clean_nvram & loading & rom_wr & (rom_addr < 18'h01000)), .nvram_init_address(rom_addr[11:0]), .nvram_init_data(8'hff),
        .game_mod(8'd3), .reactor(1'b0), .vflip(1'b0), .hflip(1'b0),
        .debug_cpu_addr(cpu_addr), .debug_cpu_rd(cpu_rd), .debug_cpu_wr(cpu_wr), .debug_write_seq(write_seq)
    );
    ma216_board sound(
        .clk(sound_ce), .clk_sys(clk_sys50), .reset(board_reset),
        .IP2720(sound_command), .audio_votrax(speech), .audio_dac(dac),
        .rom_init(loading & rom_wr), .rom_init_address(rom_addr), .rom_init_data(rom_data)
    );
    // Preserve the existing MiSTer native HVGEN raster and optional column blanking.
    reg [8:0] hcnt = 0;
    reg [7:0] vcnt = 0;
    reg hb = 1, vb = 1, hsync = 1, vsync = 1;
    always @(posedge vclk) begin
        hcnt <= hcnt + 1'b1;
        case(hcnt)
          0: hb <= ~column_bug;
          5: hb <= 0;
          255: hb <= 1;
          283: hsync <= 0;
          303: hsync <= 1;
          317: begin
            hcnt <= 0; vcnt <= vcnt + 1'b1;
            case(vcnt)
              239: vb <= 1;
              251: vsync <= 0;
              254: vsync <= 1;
              255: begin vcnt <= 0; vb <= 0; end
            endcase
          end
        endcase
    end
    assign hblank=hb; assign vblank=vb; assign hs=hsync; assign vs=vsync;
    assign rgb=(hb|vb)?24'b0:{red,green,blue};
endmodule



