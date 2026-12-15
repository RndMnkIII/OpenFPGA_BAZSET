// Pocket platform integration; original BAZSET adapter for licensed arcade hardware.
// P015 independent speech prototype; not hardware qualified.
module gorf_pocket_i2s(input wire mclk,reset,input wire [15:0] pcm,
 output reg lrck=1, output reg dac=0);
 reg [7:0] count=0;
 reg [15:0] sample=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk)begin
  if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)dac<=sample[16-bitnum];
    else dac<=0;
   end
  end
 end
endmodule


// Coherent continuously sampled asynchronous mailbox; payload stays fixed until acknowledged.
module gorf_pocket_mailbox #(parameter W=32,parameter [W-1:0] INIT=0)(
 input wire src_clk,dst_clk,reset,input wire [W-1:0] src_data,output reg [W-1:0] dst_data=INIT
);
 reg [W-1:0] held=INIT;reg req=0,ack=0;
 (* async_reg="true" *) reg [1:0] req_sync=0,ack_sync=0;
 reg settle=0;
 (* async_reg="true" *) reg [1:0] sr=2'b11,dr=2'b11;
 always @(posedge src_clk or posedge reset)
  if(reset)sr<=2'b11;else sr<={sr[0],1'b0};
 always @(posedge dst_clk or posedge reset)
  if(reset)dr<=2'b11;else dr<={dr[0],1'b0};
 always @(posedge src_clk) if(sr[1]) begin
  held<=INIT;req<=0;ack_sync<=0;
 end else begin
  ack_sync<={ack_sync[0],ack};
  if(req==ack_sync[1])begin held<=src_data;req<=~req;end
 end
 always @(posedge dst_clk) if(dr[1]) begin
  dst_data<=INIT;ack<=0;req_sync<=0;settle<=0;
 end else begin
  req_sync<={req_sync[0],req};
  if(req_sync[1]!=ack)begin
   if(settle)begin dst_data<=held;ack<=req_sync[1];settle<=0;end
   else settle<=1;
  end else settle<=0;
 end
endmodule


module gorf_pocket_glue(
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,output wire [31:0] debug_data,dip_read_data,
 output reg [23:0] video_rgb=0,output wire video_rgb_clock,video_rgb_clock_90,
 output reg video_de=0,output reg video_skip=0,output reg video_hs=0,output reg video_vs=0,
 output wire audio_mclk,audio_lrck,audio_dac
);
 wire sys_clk,sys_locked,aud_locked;
 wire [1:0] sys_clocks;
 wire [0:0] aud_clocks;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("14.318 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("14.318 MHz"),.phase_shift1("17460 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 sys_pll(.refclk(host_clk),.rst(1'b0),.outclk(sys_clocks),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General"))
 aud_pll(.refclk(host_clk),.rst(1'b0),.outclk(aud_clocks),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign sys_clk=sys_clocks[0]; assign video_rgb_clock=sys_clk;
 assign video_rgb_clock_90=sys_clocks[1]; assign audio_mclk=aud_clocks[0];
 wire locked=sys_locked&&aud_locked;
 (* async_reg="true" *) reg [1:0] host_lock=0;
 always @(posedge host_clk or negedge locked)
   if(!locked) host_lock<=0; else host_lock<={host_lock[0],1'b1};
 assign boot_done=host_lock[1];
 wire active,rom_valid; wire [31:0] rom_word; wire [15:0] bios_addr;
 reg [1:0] lane=0; reg low_region=0;
 wire tail_reading,tail_done,tail_error,voice_load;
 wire [13:0] tail_index;
 wire [5:0] voice_load_addr;
 wire [47:0] voice_load_data;
 wire voice_loaded,voice_ready,voice_valid,voice_busy,voice_overrun;
 wire [23:0] voice_command;
 wire voice_strobe;
 wire signed [15:0] voice_pcm,mixed_pcm;
 speech_tail_reader tail(.clk(sys_clk),.reset(!locked),.active(active),
   .reading(tail_reading),.index(tail_index),.word_data(rom_word),.word_valid(rom_valid),
   .load_en(voice_load),.load_addr(voice_load_addr),.load_data(voice_load_data),
   .done(tail_done),.error(tail_error));
 // Always fetch, including during reset exit, so first opcode is present.
 apf_external_asset_adapter #(.WORDS(8320),.AW(14),.SLOT_ID(16'h0010),.BASE_ADDR(32'h10000000))
 loader(.bridge_clk(host_clk),.core_clk(sys_clk),.reset_n(host_lock[1]),
  .slot_request(slot_req),.slot_id(slot_id),.slot_bytes(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
  .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),.bridge_little_endian(1'b0),
  .all_complete(allcomplete),.host_reset_n(host_reset_n),.setup_done(setup_done),.core_active(active),
  .core_read(1'b1),.core_index(tail_reading?tail_index:{1'b0,bios_addr[15],bios_addr[13:2]}),.core_data(rom_word),.core_valid(rom_valid));
 always @(posedge sys_clk) begin lane<=bios_addr[1:0]; low_region<=!bios_addr[14]; end
 wire [7:0] bios_data=rom_valid&&low_region ? rom_word >> (lane*8) : 8'd0;
 reg [3:0] startup=0;
 always @(posedge sys_clk) if(!active||!tail_done||!voice_loaded||tail_error) startup<=0; else if(!(&startup)) startup<=startup+1'b1;
 wire game_run=&startup && active && tail_done && voice_loaded && !tail_error;
 sc01_prototype voice(.clk(sys_clk),.reset(!active||!locked),.enabled(game_run),
   .strobe(voice_strobe),.command_data(voice_command[7:0]),.load_en(voice_load),
   .load_addr(voice_load_addr),.load_data(voice_load_data),.loaded(voice_loaded),
   .ready(voice_ready),.valid(voice_valid),.busy(voice_busy),.overrun(voice_overrun),.pcm(voice_pcm));
 reg ena=0;
 always @(posedge sys_clk) if(!game_run) ena<=0; else ena<=~ena;
 wire [31:0] pads;
 gorf_pocket_mailbox #(.W(32)) pad_mail(.src_clk(host_clk),.dst_clk(sys_clk),.reset(!locked),
 .src_data({pad2[15:0],pad1[15:0]}),.dst_data(pads));
 wire [7:0] col,row_value; wire speech_ar;
 gorf_input_matrix inputs(.col(col),.p1_up(pads[0]),.p1_down(pads[1]),.p1_left(pads[2]),.p1_right(pads[3]),
 .p1_fire(pads[4]),.p1_button2(pads[5]),.p1_start(pads[15]),.p1_coin(pads[14]),.p1_slam(1'b0),
 .p2_up(pads[16]),.p2_down(pads[17]),.p2_left(pads[18]),.p2_right(pads[19]),.p2_fire(pads[20]),.p2_button2(pads[21]),
 .p2_start(pads[31]|pads[8]),.p2_coin(pads[30]),.speech_on(1'b1),.upright(1'b1),.service_n(1'b1),
 .frame_advance_n(1'b1),.speech_status(speech_ar),.dip_coin_lives(8'hef),.row_value(row_value));
 wire [7:0] r,g,b; wire [5:0] l_audio,r_audio;
 wire hblank,vblank,hs,vs,ce; wire [8:0] hcount; wire [10:0] vcount;
 BALLY arcade(.GORF1(1'b0),.O_AUDIO_L(l_audio),.O_AUDIO_R(r_audio),.O_SPEECH(),
 .O_VIDEO_R(r),.O_VIDEO_G(g),.O_VIDEO_B(b),.O_CE_PIX(ce),.O_HBLANK_V(hblank),.O_VBLANK_V(vblank),
 .O_HSYNC(hs),.O_VSYNC(vs),.O_COMP_SYNC_L(),.O_FPSYNC(),.O_HCOUNT(hcount),.O_VCOUNT(vcount),
 .I_HIGH_ROM(1'b1),.I_EXTRA_ROM(1'b0),.I_SPARKLE(1'b1),.I_LIGHTPEN(1'b1),.I_GORF(1'b1),
 .I_SEAWOLF(1'b0),.I_WOW(1'b0),.I_BRIGHTSTAR(1'b0),.O_SAMP_L(),.O_SAMP_R(),.O_SAMP_ADDR(voice_command),.O_SAMP_READ(voice_strobe),
 .I_SAMP_DATA(16'd0),.O_SAMP_BUSY(speech_ar),.I_SAMP_READY(voice_ready),
 .O_BIOS_ADDR(bios_addr),.I_BIOS_DATA(bios_data),.O_BIOS_CS_L(),
 .O_SWITCH_COL(col),.I_SWITCH_ROW(row_value),.O_POT(),.I_POT(8'd0),.O_TRACK_S(),.O_LAMPS(),
 .CPU_PAUSE(1'b0),.HS_ADDR(16'd0),.HS_DIN(8'd0),.HS_DOT(),.HS_WR(1'b0),
 .I_RESET_L(game_run),.ENA(ena),.CLK(sys_clk),.CLK_SND(sys_clk));
 // Upstream uses one 7.159 MHz pixel per effective hardware count and
 // corrects interlaced counter fields into progressive 60 Hz.
 wire [10:0] field_y=vcount>=264 ? vcount-263 : vcount;
 reg [8:0] last_h=0; reg [10:0] last_v=0;
 wire fresh=(hcount!=last_h)||(vcount!=last_v);
 wire visible=(hcount>=73 && hcount<=432 && field_y>=25 && field_y<=254);
 always @(posedge sys_clk) begin
   video_hs<=0;video_vs<=0;
   if(!game_run) begin video_de<=0;video_skip<=0;video_rgb<=0;last_h<=0;last_v<=0;end
   else if(fresh) begin
     last_h<=hcount;last_v<=vcount;video_skip<=0;video_de<=visible;
     video_rgb<=visible?{r,g,b}:24'd0;
     video_hs<=hcount==0;
     video_vs<=hcount==0&&(vcount==4||vcount==267);
   end else video_skip<=video_de;
 end
 wire [6:0] mix={1'b0,l_audio}+{1'b0,r_audio};
 wire [15:0] pcm;
 speech_mixer mixer(.enabled(1'b1),.running(game_run),.base_pcm({1'b0,mix,8'd0}),
   .voice_pcm(voice_pcm),.mixed_pcm(mixed_pcm));
 gorf_pocket_mailbox #(.W(16)) audio_mail(.src_clk(sys_clk),.dst_clk(audio_mclk),.reset(!locked),
 .src_data(mixed_pcm),.dst_data(pcm));
 gorf_pocket_i2s audio_ser(.mclk(audio_mclk),.reset(!aud_locked),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
 assign error=tail_error;assign dip_read_data=0;
 (* async_reg="true" *) reg [1:0] debug_active_sync=0, debug_valid_sync=0;
 always @(posedge host_clk) begin
   if(!host_lock[1]) begin debug_active_sync<=0;debug_valid_sync<=0;end
   else begin debug_active_sync<={debug_active_sync[0],active};debug_valid_sync<={debug_valid_sync[0],rom_valid};end
 end
 assign debug_data={28'd0,debug_valid_sync[1],debug_active_sync[1],setup_done,boot_done};
endmodule
