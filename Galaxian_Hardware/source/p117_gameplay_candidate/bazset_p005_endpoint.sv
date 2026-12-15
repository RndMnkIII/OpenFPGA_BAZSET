module bazset_p005_endpoint(
 input wire clk_74a,sys_clk,video_phase_clk,audio_mclk,async_reset,clocks_locked,
 input wire bridge_wr,bridge_rd,input wire [31:0] bridge_addr,bridge_wr_data,
 output wire [31:0] bridge_rd_data,output wire bridge_endian_little,
 input wire [31:0] cont1_key,cont2_key,input wire [7:0] board_config,
 input wire audio_mute,
 output wire video_rgb_clock,video_rgb_clock_90,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_vs,video_hs,
 output wire audio_dac,audio_lrck,audio_debug_bclk,
 output wire run_permission,pause_active,execution_hold,
 output wire bus_error,board_failed,alignment_fault,audio_overrun,audio_underflow
);
 wire hr,sr;wire rst=async_reset||!clocks_locked;
 bazset_reset_release rh(clk_74a,rst,hr);
 bazset_reset_release rs(sys_clk,rst,sr);
 assign video_rgb_clock=sys_clk;assign video_rgb_clock_90=video_phase_clk;assign bridge_endian_little=0;
 wire begin_load,seal,abort_load,wv,busy,host_loaded;
 wire [31:0] len,off,word,words;
 wire ls,lf,la,bv,br,fr,ll,hold;wire direct_hold;wire [16:0] direct_main_addr;wire direct_main_ce;wire [7:0] direct_main_data;wire [13:0] direct_audio_addr,direct_voice_addr;wire direct_voice_ce;wire [7:0] direct_audio_data,direct_voice_data;wire [14:0] direct_gfx_addr;wire [11:0] direct_web_addr;wire [7:0] direct_g0,direct_g1,direct_g2,direct_gweb,direct_prom_data;wire [9:0] direct_prom_addr;wire [7:0] bd;
 wire [31:0] boot_rd,dip_rd,dip_raw;wire dip_select,dip_override;
 assign bridge_rd_data=dip_select?dip_rd:boot_rd;
 bazset_dip_host dip_config(clk_74a,sys_clk,rst,hr,begin_load,bridge_wr,bridge_addr,bridge_wr_data,dip_select,dip_rd,dip_override,dip_raw);

 bazset_p005_boot #(.MAX_BYTES(32'd82016),.SYNC_SIZES(1)) boot(clk_74a,hr,clocks_locked,bridge_wr,bridge_rd,bridge_addr,bridge_wr_data,boot_rd,begin_load,seal,abort_load,wv,len,off,word,host_loaded,busy,bus_error,words,run_permission);
 bazset_direct_main_ingress host(.hclk(clk_74a),.sclk(sys_clk),.hreset(hr),.sreset(sr),.begin_load(begin_load),.seal(seal),.abort_load(abort_load),.expected_bytes(len),.word_valid(wv),.word_offset(off),.word_data(word),.busy(busy),.loaded(host_loaded),.error(bus_error),.captured_words(words),.execution_hold(direct_hold),.main_addr(direct_main_addr),.main_rd_en(direct_main_ce),.gfx_addr(16'd0),.audio_addr({2'b00,direct_audio_addr}),.prom_addr(direct_prom_addr),.voice_addr(direct_voice_addr),.voice_rd_en(direct_voice_ce),.main_data(direct_main_data),.graphics_row_addr(direct_gfx_addr),.graphics_web_addr(direct_web_addr),.graphics0(direct_g0),.graphics1(direct_g1),.graphics2(direct_g2),.graphics_web(direct_gweb),.prom_data(direct_prom_data),.audio_data(direct_audio_data),.voice_data(direct_voice_data),.loader_start(ls),.loader_finish(lf),.loader_abort(la),.byte_valid(bv),.byte_data(bd),.byte_ready(br),.finish_ready(fr),.loader_loaded(ll),.loader_failed(board_failed));
 (* async_reg="true" *) reg run_m,run_s;
 always @(posedge sys_clk)if(sr)begin run_m<=0;run_s<=0;end else begin run_m<=run_permission;run_s<=run_m;end
 assign execution_hold=hold||!run_s;
 wire [71:0] pad_data,snapshot;wire pad_valid,pad_ready;
 bazset_decoded_pad_source producer(clk_74a,hr,{board_config,cont2_key,cont1_key},pad_ready,pad_valid,pad_data);
 bazset_panel_snapshot panel(clk_74a,sys_clk,rst,pad_valid,pad_data,pad_ready,snapshot,);
 wire [31:0] p1=snapshot[31:0],p2=snapshot[63:32];
 wire p1ok=(p1[31:28]==1||p1[31:28]==2||p1[31:28]==3);
 wire p2ok=(p2[31:28]==2||p2[31:28]==3);
 wire [15:0] k1=p1ok&&run_s?p1[15:0]:16'd0,k2=p2ok&&run_s?p2[15:0]:16'd0;
 reg rprev;
 always @(posedge sys_clk)if(sr)rprev<=0;else rprev<=p1ok&&p1[9];
 wire fs,pv,under,wd;wire [8:0] h,v;wire [7:0] x,y,sound,pitch;
 wire [23:0] rgb;wire [4:0] bank;wire [3:0] lfo;wire [7:0] ctl;wire [2:0] profile;
 wire signed [15:0] konami_pcm;wire konami_valid;
 wire [11:0] a0,b0,c0,a1,b1,c1,a2,b2,c2;
 wire [7:0] speech_ctrl,speech_cmd,speech_pins,speech_rom_data,speech_prom_data;
 wire speech_ctrl_we,speech_intr,speech_rom_req,speech_rom_valid,speech_pcm_valid,speech_unsupported,speech_underrun;
 wire [13:0] speech_rom_addr;wire [4:0] speech_prom_addr;wire signed [15:0] speech_pcm;wire ay_mute,ay_irq,pce,ce;
 bazset_board_clock_enables enables(sys_clk,sr,pce,ce);
 bazset_frame_pause pause(sys_clk,sr||execution_hold,k1[9]&&!rprev,fs,pause_active);
 wire active_run=run_s&&!pause_active;
 wire service_credit=ctl==71&&k1[8]&&k1[14];
 wire service_mode=ctl==71&&k1[8]&&k1[15];
 wire [4:0] moon_buttons={k2[6],k2[5],k2[4],k1[7],k1[6]};

 bazset_p005_endpoint_runtime #(.EXTERNAL_MAIN(1),.EXTERNAL_AUDIO(1),.EXTERNAL_GFX(1), .EXTERNAL_BOARD_RAM(1)) board(sys_clk,sr,ce&&active_run,pce,ls,la,lf,bv,bd,
   {k1[1],k1[0],k1[3],k1[2]},((ctl==28||ctl==40||ctl==41)&&!p2ok?{k1[5],k1[7],k1[4],k1[6]}:{k2[1],k2[0],k2[3],k2[2]}),((ctl==28||ctl==40||ctl==41)?{1'b0,k1[8]}:{k1[5],k1[4]}),(ctl==74?{1'b0,k1[6]}:((ctl>=43&&ctl<=45)&&!p2ok?{k1[7],k1[6]}:{k2[5],k2[4]})),
   {k2[14],k1[14]&&!service_credit},{k2[15],k1[15]&&!service_mode},br,ll,board_failed,hold,h,v,fs,pv,under,wd,x,y,rgb,bank,lfo,sound,pitch,a0,b0,c0,a1,b1,c1,ay_mute,ay_irq,fr,profile,ctl,speech_ctrl,speech_ctrl_we,speech_cmd,speech_pins,a2,b2,c2,speech_intr,speech_rom_req,speech_rom_addr,speech_rom_valid,speech_rom_data,speech_prom_addr,speech_prom_data,!active_run,konami_pcm,konami_valid,dip_override,dip_raw,direct_main_addr,direct_main_ce,direct_main_data,direct_hold,direct_audio_addr,direct_voice_addr,direct_voice_ce,direct_audio_data,direct_voice_data,direct_gfx_addr,direct_web_addr,direct_g0,direct_g1,direct_g2,direct_gweb,direct_prom_addr,direct_prom_data,moon_buttons,1'b1,service_credit,service_mode);
 assign speech_intr=1'b0;assign speech_rom_req=1'b0;assign speech_rom_addr=14'd0;assign speech_prom_addr=5'd0;assign speech_pcm=16'sd0;assign speech_pcm_valid=1'b0;
 wire sc,de,hs,vs;wire [23:0] sample_rgb;
 bazset_native_raster_bridge raster(sys_clk,sr||hold,pce,h,v,pv,x,y,rgb,sc,de,hs,vs,,,sample_rgb,alignment_fault);
 wire [23:0] raw_video_rgb;
 bazset_video_event_out video(sys_clk,sr||hold,sc,de,hs,vs,sample_rgb,video_de,video_skip,video_hs,video_vs,raw_video_rgb);
 // APF scaler slot 1 is ROT270, slot 0 is ROT90. Endline parameter on
 // exactly the DE falling edge; keep all other blank samples zero.
 wire rot270=(ctl==8'd8||ctl==8'd9||ctl==8'd13||ctl==8'd31);
 reg previous_video_de;
 always @(posedge sys_clk) if(sr||hold)previous_video_de<=0;else previous_video_de<=video_de;
 assign video_rgb=(!video_de&&previous_video_de&&!sr&&!hold&&rot270)?24'h002000:raw_video_rgb;
 wire pcm_valid,pcm_ready;wire signed [15:0] pcm;wire audio_reset=rst||hold;
 bazset_p005_audio_interface audio(sys_clk,audio_mclk,audio_reset,pce,audio_mute||!active_run,lfo,sound,pitch,1'b0,1'b0,12'd0,12'd0,12'd0,12'd0,12'd0,12'd0,1'b0,16'sd0,,,,,pcm_valid,pcm,pcm_ready,audio_overrun,1'b0,12'd0,12'd0,12'd0,16'sd0,1'b0,1'b0,1'b0,ctl==1||ctl==18||ctl==23||ctl==30,1'b0);
 wire ar;
 bazset_reset_release ars(audio_mclk,audio_reset,ar);
 bazset_i2s_mono_tx serializer(audio_mclk,ar,pcm_valid,pcm,pcm_ready,audio_debug_bclk,audio_lrck,audio_dac,,audio_underflow);
endmodule





