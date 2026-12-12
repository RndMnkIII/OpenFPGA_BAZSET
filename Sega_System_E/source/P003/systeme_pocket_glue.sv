// Pocket wrapper, retains original 53.693175 MHz System E system/video timing.
module systeme_pocket_glue(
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
 wire [2:0] clocks;wire locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(3),
 .output_clock_frequency0("53.693175 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("53.693175 MHz"),.phase_shift1("4656 ps"),.duty_cycle1(50),
 .output_clock_frequency2("53.693175 MHz"),.phase_shift2("9312 ps"),.duty_cycle2(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(clocks),.locked(locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),
 .phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(host_clk),.rst(1'b0),.outclk(audio_mclk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 wire clk=clocks[0];
 assign video_rgb_clock=clk;assign video_rgb_clock_90=clocks[1];assign dram_clk=clocks[2];
 wire mem_ready;
 (* async_reg="true" *) reg [1:0] host_lock=0;
 always @(posedge host_clk or negedge locked)
  if(!locked)host_lock<=0;else host_lock<={host_lock[0],mem_ready&&aud_locked};
 assign boot_done=host_lock[1];
 wire begin_image,end_image,byte_valid,byte_ready,complete,load_err,idle,running;
 wire [7:0] byte_data;
 systeme_apf_stream #(.WORDS(75777),.AB(11)) stream(.host_clk(host_clk),.board_clk(clk),
 .reset_n(boot_done),.host_reset_n(host_reset_n),.slot_req(slot_req),.slot_id(slot_id),
 .slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),.allcomplete(allcomplete),
 .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
 .begin_image(begin_image),.end_image(end_image),.byte_valid(byte_valid),.byte_ready(byte_ready),
 .byte_data(byte_data),.image_complete(complete),.image_error(load_err),.sink_idle(idle),
 .setup_done(setup_done),.running(running),.error(error));
 wire [33:0] controls;
 m62_pocket_mailbox #(.W(34)) pad_mail(.src_clk(host_clk),.dst_clk(clk),.reset(!boot_done),
 .src_data({running,in_menu,pad2[15:0],pad1[15:0]}),.dst_data(controls));
 wire [7:0] p1={controls[14],controls[15],controls[5:4],controls[0],controls[1],controls[2],controls[3]};
 wire [7:0] p2={controls[30],controls[31],controls[21:20],controls[16],controls[17],controls[18],controls[19]};
 wire ce,hb,vb,hs,vs,vertical_game;wire [11:0] color;wire [15:0] al,ar;
 // Digital paddle fallback. Final control feel is a hardware acceptance gate.
 reg [7:0] steer1=8'h80,steer2=8'h80;
 reg [15:0] steer_div=0;
 always @(posedge clk)begin
  steer_div<=steer_div+1'b1;
  if(!controls[33])begin steer1<=8'h80;steer2<=8'h80;end
  else if(steer_div==0)begin
   if(p1[1]&&!p1[0]&&steer1>8'h20)steer1<=steer1-1'b1;
   else if(p1[0]&&!p1[1]&&steer1<8'he0)steer1<=steer1+1'b1;
   else if(!p1[0]&&!p1[1])begin
    if(steer1>8'h80)steer1<=steer1-1'b1;else if(steer1<8'h80)steer1<=steer1+1'b1;
   end
   if(p2[1]&&!p2[0]&&steer2!=0)steer2<=steer2-1'b1;
   else if(p2[0]&&!p2[1]&&steer2!=255)steer2<=steer2+1'b1;
  end
 end
 systeme_memory_bridge board(.clk(clk),.locked(locked),.run_enable(controls[33]),
 .begin_image(begin_image),.end_image(end_image),.byte_valid(byte_valid),.byte_data(byte_data),
 .byte_ready(byte_ready),.image_complete(complete),.image_error(load_err),.sink_idle(idle),.mem_ready(mem_ready),
 .p1(p1),.p2(p2),.paddle1(vertical_game?(p1[1]&&!p1[0]?8'hfc:p1[0]&&!p1[1]?8'h03:8'h00):steer1),.paddle2(vertical_game?(p2[1]&&!p2[0]?8'h80:p2[0]&&!p2[1]?8'h7f:8'h00):steer2),.pedal(p1[4]?8'hff:8'h00),
 .pause_btn(controls[9]),.menu_pause(controls[32]),.pixel_ce(ce),.hsync(hs),.vsync(vs),
 .hblank(hb),.vblank(vb),.vertical_game(vertical_game),.color(color),.audio_l(al),.audio_r(ar),
 .dram_dq(dram_dq),.dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),
 .dram_cke(dram_cke),.dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n));
 reg ce_d=0,hs_d=0,vs_d=0;reg [1:0] hs_after_vs=0;
 always @(posedge clk)begin
  ce_d<=ce;video_hs<=0;video_vs<=0;
  if(!controls[33])begin video_rgb<=0;video_de<=0;video_skip<=0;hs_d<=0;vs_d<=0;hs_after_vs<=0;end
  else begin
   if(hs_after_vs!=0)begin hs_after_vs<=hs_after_vs-1'b1;if(hs_after_vs==1)video_hs<=1;end
   if(ce_d)begin
    hs_d<=hs;vs_d<=vs;video_vs<=vs&&!vs_d;
    if(hs&&!hs_d)begin if(vs&&!vs_d)hs_after_vs<=3;else video_hs<=1;end
    video_skip<=0;video_de<=!hb&&!vb;
    video_rgb<=!hb&&!vb?{color[3:0],color[3:0],color[7:4],color[7:4],color[11:8],color[11:8]}:(video_de?{10'd0,vertical_game,13'd0}:24'd0);
   end else begin video_skip<=video_de;if(!video_de)video_rgb<=0;end
  end
 end
 wire signed [16:0] mix=$signed(al)+$signed(ar);
 wire [15:0] pcm;
 m62_pocket_mailbox #(.W(16)) audio_mail(.src_clk(clk),.dst_clk(audio_mclk),
 .reset(!boot_done),.src_data(mix[16:1]),.dst_data(pcm));
 m62_pocket_i2s serializer(.mclk(audio_mclk),.reset(!aud_locked),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
endmodule
