// Native M62 board interface (no MiSTer HPS, scaler or OSD).
// ROM transport operates on board_clk; memory and audio clocks originate from
// a common Pocket PLL. SDRAM writes are held until the corresponding ack.
module m62_board (
 input wire board_clk, mem_clk, sound_clk, pll_locked,
 input wire reset, begin_image,end_image,byte_valid,
 input wire [7:0] byte_data,output wire byte_ready,
 input wire [15:0] player1,player2,input wire pause,service,
 output wire image_complete,image_error,sink_idle,mem_ready,
 output wire [3:0] game_id,
 output wire pixel_ce, hblank,vblank,hs,vs,
 output wire [3:0] r,g,b,output wire [11:0] audio,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,
 inout wire [15:0] dram_dq,output wire [1:0] dram_dqm,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 wire valid, cpuw, sndw, gfxw, promw;
 wire [19:0] addr;
 wire [7:0] data,dip_a,dip_b;
 wire req1,req2,ack1,ack2,writer_idle,external_ack;
 wire [22:0] word_addr;wire [15:0] word_data;
 assign sink_idle=!valid&&writer_idle;
 wire local_write=valid&&writer_idle&&(sndw||promw);
 m62_rom_sdram_writer writer(.clk(board_clk),.mem_clk(mem_clk),.reset(!pll_locked),.valid(valid),
 .cpuw(cpuw),.gfxw(gfxw),.addr(addr),.data(data),.ack1(ack1),.ack2(ack2),
 .req1(req1),.req2(req2),.byte_ack(external_ack),.idle(writer_idle),
 .word_addr(word_addr),.word_data(word_data));
 m62_rom_router router(.clk(board_clk),.reset(!pll_locked),.begin_image(begin_image),.end_image(end_image),
 .byte_valid(byte_valid),.byte_ready(byte_ready),.byte_data(byte_data),
 .write_valid(valid),.write_ack(external_ack||local_write),.write_addr(addr),.write_data(data),
 .cpu_write(cpuw),.sound_write(sndw),.gfx_write(gfxw),.prom_write(promw),
 .hwsel(game_id),.dip_a(dip_a),.dip_b(dip_b),.complete(image_complete),.error(image_error));
 wire [16:0] cpu_addr;
 wire [15:0] cpu_data,sound_addr;
 wire snd_vma;
 wire [15:0] chr1,chr2,sprite;
 wire [31:0] chr1_data,chr2_data,sprite_data;
 // The MiSTer controller uses banks 0/1 for program and 2/3 for graphics.
 // Neither APF nor the core runs cartridge / PSRAM transactions.
 sdram memory(.SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_DQML(dram_dqm[0]),
 .SDRAM_DQMH(dram_dqm[1]),.SDRAM_BA(dram_ba),.SDRAM_nCS(),.SDRAM_nWE(dram_we_n),
 .SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_CKE(dram_cke),.SDRAM_CLK(dram_clk),
 .init_n(pll_locked),.clk(mem_clk),.clkref(pixel_ce),.load_mode(!image_complete),.ready(mem_ready),
 .port1_req(req1),.port1_ack(ack1),.port1_we(1'b1),.port1_a(word_addr),
 .port1_ds(2'b11),.port1_d(word_data),.port1_q(),
 .cpu1_addr({1'b0,cpu_addr[16:1]}),.cpu1_q(cpu_data),.cpu2_addr(17'd0),.cpu2_q(),
 .port2_req(req2),.port2_ack(ack2),.port2_we(1'b1),.port2_a(word_addr),
 .port2_ds(2'b11),.port2_d(word_data),.port2_q(),
 .chr1_addr({2'b0,chr1}),.chr1_q(chr1_data),
 .chr2_addr(18'h18000+{2'b0,chr2}),.chr2_q(chr2_data),
 .sp_addr(18'h08000+{2'b0,sprite}),.sp_q(sprite_data));
 reg [15:0] snd_hold=0;
 always @(posedge sound_clk)if(snd_vma)snd_hold<=sound_addr;
 wire [7:0] snd_data;
 dpram #(.init_file(""),.widthad_a(16),.width_a(8),.widthad_b(16),.width_b(8)) sound_rom
 (.clock_a(sound_clk),.address_a(snd_vma?sound_addr:snd_hold),.data_a(8'd0),.wren_a(1'b0),.q_a(snd_data),
  .clock_b(board_clk),.address_b(addr[15:0]),.wren_b(local_write&&sndw),.data_b(data),.q_b());
 wire board_reset=reset||!image_complete||image_error||!pll_locked;
 target_top arcade(.clock_sys(board_clk),.vid_clk_en(pixel_ce),.clk_aud(sound_clk),.reset_in(board_reset),
 .hwsel({4'b0,game_id}),.palmode(1'b0),.audio_out(audio),.switches_i({10'b0,dip_a}),.switches_2({10'b0,dip_b}),
 .usr_coin1(player1[14]),.usr_coin2(player2[14]),.usr_service(service),
 .usr_start1(player1[15]),.usr_start2(player2[15]|player1[6]),.p1_up(player1[0]),.p1_dw(player1[1]),
 .p1_lt(player1[2]),.p1_rt(player1[3]),.p1_f1(player1[4]),.p1_f2(player1[5]),
 .p2_up(player2[0]),.p2_dw(player2[1]),.p2_lt(player2[2]),.p2_rt(player2[3]),.p2_f1(player2[4]),.p2_f2(player2[5]),
 .hblank(hblank),.vblank(vblank),.VGA_VS(vs),.VGA_HS(hs),.VGA_R(r),.VGA_G(g),.VGA_B(b),
 .hs_offset(4'd0),.vs_offset(4'd0),.dl_addr(addr[11:0]),.dl_data(data),.dl_wr(local_write&&promw),
 .cpu_rom_addr(cpu_addr),.cpu_rom_do(cpu_addr[0]?cpu_data[15:8]:cpu_data[7:0]),
 .snd_rom_addr(sound_addr),.snd_rom_do(snd_data),.snd_vma(snd_vma),
 .gfx1_addr(chr1),.gfx1_do(chr1_data),.gfx3_addr(chr2),.gfx3_do(chr2_data),
 .gfx2_addr(sprite),.gfx2_do(sprite_data),.pause(pause),.hs_address(12'd0),.hs_data_in(8'd0),.hs_data_out(),.hs_write(1'b0));
endmodule

