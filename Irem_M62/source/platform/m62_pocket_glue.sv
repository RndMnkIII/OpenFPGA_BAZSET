// BAZSET M62 APF candidate. 40 MHz shared board/video, 80 MHz SDRAM; exact original pixel enables.
module m62_pocket_glue (
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,
 output reg [23:0] video_rgb=0,output wire video_rgb_clock,video_rgb_clock_90,
 output reg video_de,video_skip,video_hs,video_vs,
 output wire audio_mclk,audio_lrck,audio_dac,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 wire [3:0] clocks;wire locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(4),
 .output_clock_frequency0("40.000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("40.000 MHz"),.phase_shift1("6250 ps"),.duty_cycle1(50),
 .output_clock_frequency2("80.000 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
 .output_clock_frequency3("1788617 Hz"),.phase_shift3("0 ps"),.duty_cycle3(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(clocks),.locked(locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),
 .phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(host_clk),.rst(1'b0),.outclk(audio_mclk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 // Cyclone V PLL output minimum is 1.25 MHz; divide a legal 2x clock.
 reg sound_clk=0;
 always @(posedge clocks[3]) if(!locked)sound_clk<=0;else sound_clk<=~sound_clk;
 wire board_clk=clocks[0];assign video_rgb_clock=clocks[0];assign video_rgb_clock_90=clocks[1];
 wire mem_ready;
 (* async_reg="true" *) reg [1:0] host_lock=0;
 always @(posedge host_clk or negedge locked)if(!locked)host_lock<=0;else host_lock<={host_lock[0],mem_ready&&aud_locked};
 assign boot_done=host_lock[1];
 wire begin_image,end_image,byte_valid,byte_ready,complete,load_err,idle,running;
 wire [7:0] byte_data;
 m62_apf_stream stream(.host_clk(host_clk),.board_clk(board_clk),.reset_n(boot_done),.host_reset_n(host_reset_n),
 .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .allcomplete(allcomplete),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
 .begin_image(begin_image),.end_image(end_image),.byte_valid(byte_valid),.byte_ready(byte_ready),.byte_data(byte_data),
 .image_complete(complete),.image_error(load_err),.sink_idle(idle),.setup_done(setup_done),.running(running),.error(error));
 wire [33:0] controls;
 m62_pocket_mailbox #(.W(34)) pad_mail(.src_clk(host_clk),.dst_clk(board_clk),.reset(!boot_done),
 .src_data({running,in_menu,pad2[15:0],pad1[15:0]}),.dst_data(controls));
 wire ce,hb,vb,hs,vs;wire [3:0] r,g,b,game_id;wire [11:0] audio;
 m62_board board(.board_clk(board_clk),.mem_clk(clocks[2]),.sound_clk(sound_clk),.pll_locked(locked),
 .reset(!controls[33]),.begin_image(begin_image),.end_image(end_image),.byte_valid(byte_valid),.byte_data(byte_data),
 .byte_ready(byte_ready),.player1(controls[15:0]),.player2(controls[31:16]),.pause(controls[32]),.service(1'b0),
 .image_complete(complete),.image_error(load_err),.sink_idle(idle),.mem_ready(mem_ready),.game_id(game_id),
 .pixel_ce(ce),.hblank(hb),.vblank(vb),.hs(hs),.vs(vs),.r(r),.g(g),.b(b),.audio(audio),
 .dram_a(dram_a),.dram_ba(dram_ba),.dram_dq(dram_dq),.dram_dqm(dram_dqm),.dram_clk(dram_clk),.dram_cke(dram_cke),
 .dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n));
 // Explicit APF scaler selection, sampled at end-of-active-line.
 // No fake pixels: all games retain their native raster dimensions.
 reg ce_d=0,hs_d=0,vs_d=0;
 reg [1:0] hs_after_vs=0;
 wire [2:0] scaler_slot = game_id==6 ? 3'd2 :
                          game_id==11 ? 3'd3 :
                          (game_id==4 || game_id==5) ? 3'd0 : 3'd1;
 always @(posedge board_clk)begin
  ce_d<=ce;video_hs<=0;video_vs<=0;
  if(!controls[33])begin
   video_rgb<=0;video_de<=0;video_skip<=0;hs_d<=0;vs_d<=0;hs_after_vs<=0;
  end else begin
   // The native raster asserts VS and HS together; APF requires a
   // three-board-clock gap after VS. Active pixels are unchanged.
   if(hs_after_vs!=0)begin
    hs_after_vs<=hs_after_vs-1'b1;
    if(hs_after_vs==1)video_hs<=1;
   end
   if(ce_d)begin
   hs_d<=hs;vs_d<=vs;video_vs<=vs&&!vs_d;
   if(hs&&!hs_d)begin
    if(vs&&!vs_d)hs_after_vs<=3;
    else video_hs<=1;
   end
   video_skip<=0;
   if(!hb&&!vb)begin
    video_de<=1;video_rgb<={r,r,g,g,b,b};
   end else begin
    // APF endline function 000 (Set Scaler Slot), parameter [23:13].
    // Zero in all other blank cycles; each active line repeats the slot.
    video_rgb<=video_de?{8'd0,scaler_slot,13'd0}:24'd0;
    video_de<=0;
   end
  end else begin
   video_skip<=video_de;
   if(!video_de)video_rgb<=0;
   end
  end
 end
 wire [15:0] pcm;
 // Original MiSTer audio is unsigned; center before I2S.
 (* async_reg="true" *) reg [1:0] audio_run_sync=0;
 always @(posedge sound_clk) audio_run_sync<={audio_run_sync[0],controls[33]};
 m62_pocket_mailbox #(.W(16)) audio_mail(.src_clk(sound_clk),.dst_clk(audio_mclk),.reset(!boot_done),
 .src_data(audio_run_sync[1]?{~audio[11],audio[10:0],4'b0}:16'd0),.dst_data(pcm));
 m62_pocket_i2s serializer(.mclk(audio_mclk),.reset(!aud_locked),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
endmodule



