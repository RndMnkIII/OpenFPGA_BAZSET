module family_pocket_glue(
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,output wire [31:0] debug_data,dip_read_data,
 output wire [23:0] video_rgb,output wire video_rgb_clock,video_rgb_clock_90,
 output wire video_de,video_skip,video_hs,video_vs,output wire audio_mclk,audio_lrck,audio_dac
);
 wire [1:0] game_clocks;wire game_locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("49.152 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("49.152 MHz"),.phase_shift1("5086 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(game_clocks),.locked(game_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General"))
 aud_pll(.refclk(host_clk),.rst(1'b0),.outclk(audio_mclk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 wire clk=game_clocks[0];assign video_rgb_clock=clk;assign video_rgb_clock_90=game_clocks[1];
 wire locked=game_locked&&aud_locked;
 (* async_reg="true" *) reg [1:0] host_lock=0,game_lock=0,run_sync=0;
 always @(posedge host_clk or negedge locked) if(!locked)host_lock<=0;else host_lock<={host_lock[0],1'b1};
 always @(posedge clk or negedge locked) if(!locked)game_lock<=0;else game_lock<={game_lock[0],1'b1};
 assign boot_done=host_lock[1];
 wire bstart,bfinish,bvalid;wire [7:0] bdata;wire board_ready,board_fault;
 family_word_bridge stream(.host_clk(host_clk),.game_clk(clk),.reset_n(boot_done),.game_reset_n(game_lock[1]),.host_reset_n(host_reset_n),
 .request(slot_req),.slot_id(slot_id),.slot_size(slot_size),.bridge_wr(bridge_wr),
 .bridge_addr(bridge_addr),.bridge_data(bridge_data),.allcomplete(allcomplete),
 .game_ready(board_ready),.game_fault(board_fault),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .ready(setup_done),.fault(error),.begin_load(bstart),.finish_load(bfinish),.byte_valid(bvalid),.byte_data(bdata));
 reg run_host=0; always @(posedge host_clk) if(!boot_done) run_host<=0; else run_host<=host_reset_n&&setup_done&&!error;
 always @(posedge clk or negedge locked) if(!locked)run_sync<=0;else run_sync<={run_sync[0],run_host};
 wire [32:0] inputs;
 family_pocket_mailbox #(.W(33)) controls(.src_clk(host_clk),.dst_clk(clk),.reset(!locked),
 .src_data({in_menu,pad2[15:0],pad1[15:0]}),.dst_data(inputs));
 wire [15:0] p1=inputs[15:0],p2=inputs[31:16];
 wire signed [15:0] audio;
 wire paused; family_pause_latch pcontrol(.clk(clk),.enabled(run_sync[1]&&board_ready&&!board_fault),.menu(inputs[32]),.pressed(p1[9]||p2[9]),.paused(paused));
 family_board_adapter board(.clk(clk),.reset(!game_lock[1]),.run_enable(run_sync[1]),.begin_load(bstart),.finish_load(bfinish),
 .byte_valid(bvalid),.byte_data(bdata),.pause(paused),
 .p1_dir({p1[1],p1[2],p1[0],p1[3]}),.p2_dir({p2[1],p2[2],p2[0],p2[3]}),
 .p1_second({p1[5],p1[7],p1[4],p1[6]}),.p2_second({p2[5],p2[7],p2[4],p2[6]}),
 .p1_action({p1[5],p1[4]}),.p2_action({p2[5],p2[4]}),
 .start1(p1[15]),.start2(p2[15]),.coin1(p1[14]),.coin2(p2[14]),.service(1'b0),.test_mode(1'b0),
 .ready(board_ready),.fault(board_fault),.game_id(),.video_rgb(video_rgb),.video_de(video_de),
 .video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs),.audio(audio));
 wire [15:0] pcm;
 family_pocket_mailbox #(.W(16)) snd(.src_clk(clk),.dst_clk(audio_mclk),.reset(!locked),.src_data(audio),.dst_data(pcm));
 family_pocket_i2s serializer(.mclk(audio_mclk),.reset(!aud_locked),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
 assign debug_data=0;assign dip_read_data=0;
endmodule

