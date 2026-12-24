// P004 structural game-side APF shell candidate. Not a physical core_top.

// Inputs are normalized verified host command pulses; no SPI or PLL in this module.

// Native five lanes exported untouched for real cache/memory integration.

module p008_qos_game_batch_shell #(parameter bit HOST_TIMING_SPLIT=0,ENABLE_STREAM=0,ENABLE_LANE3_STREAM=0) (

 output wire [16:0] sram_a,

 input wire [15:0] sram_dq_in,

 output wire [15:0] sram_dq_out,

 output wire sram_dq_oe,

 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,

 input logic palette_cold_reset,palette_allow,

 output wire palette_initialized,palette_terminal,

 input logic host_clk,sys_clk,clk24,vid_clk,vid_clk90,mclk,

 input logic reset,host_reset,pll_locked,audio_ready,memory_ready,runtime_release,terminal_hold,

 input logic begin_valid,

 input logic [15:0] begin_slot,

 input logic [47:0] begin_size,

 input logic bridge_valid,bridge_payload_select,

 input logic [31:0] bridge_addr,bridge_data,

 input logic host_finish,reset_enter,reset_exit,clear_session,

 output logic host_online,host_fault,host_setup,host_running,begin_response,

 output logic [1:0] begin_status,

 output logic bridge_endian_little,

 input logic [31:0] cont1_key,cont2_key,

 output logic asset_wr,

 output logic [1:0] asset_bank,

 output logic [25:0] asset_addr,

 output logic [127:0] asset_data,

 input logic asset_done,

 output logic stream_retire,

 output logic [31:0] stream_addr,stream_data,

 output logic verify_req,header_ready,
 output wire sd_sys_si,

 output logic [1:0] profile,

 output logic [31:0] session_expected_bytes,profile_size,profile_crc,

 input logic verify_valid,verify_ok,

 output logic game_reset,header_bad,sys_fault,sys_setup,
 output wire runtime_identity_allow,

 output logic [31:0] accepted_bytes,issued_bytes,retired_bytes,

 output logic [23:0] video_rgb,

 output logic video_rgb_clock,video_rgb_clock_90,video_de,video_skip,video_hs,video_vs,

 output logic audio_mclk,audio_bclk,audio_lrck,audio_dac,audio_fault,

         input wire sd_enable,
     output wire sd_request,
     output wire [18:0] sd_line_addr,
     input wire sd_valid,sd_resp_error,
     input wire [127:0] sd_data,
     output wire sd_fault,sd_active,
     output wire runtime_side_req,

    output wire [23:0] runtime_side_pa,

    input wire runtime_side_done,

    input wire [127:0] runtime_side_dout,

    output wire runtime_req,runtime_wr,runtime_stream,
    input wire runtime_stream_valid,runtime_stream_retired,runtime_stream_fault,
    input wire [15:0] runtime_stream_data,
    output wire runtime_stream_take,

    output wire [1:0] runtime_bank,

    output wire [25:0] runtime_addr,

    output wire [127:0] runtime_din,

    input wire runtime_done,

    input wire [127:0] runtime_dout,runtime_dout_hi,

 output wire gfx_wait,cpu_wait,

    output wire runtime_fault,

    output logic [6:0] native_progress,

    output wire [7:0] ingress_fault_diag,

    output wire diag_line,diag_frame,diag_miss,

    output wire [2:0] diag_owner, output wire diag_strict,diag_cpu_ce,diag_cpu_stall,

    output wire [15:0] diag_qos,

    output wire diag_pcm_source_valid,diag_pcm_deadline_miss,
    output wire diag_shadow_source_valid,diag_shadow_overflow,
    output wire [10:0] diag_shadow_used,
    output wire diag_shadow_fault,diag_shadow_fault_wr,
    output wire [26:0] diag_shadow_fault_addr,
    output wire [2:0] diag_shadow_fault_owner,diag_shadow_fault_status,

    input wire [31:0] selection_stream_crc,selection_total_bytes,selection_readback_bytes,
 input wire [1:0] id_total_match,id_crc_match,
 input wire id_readback_match,

    output wire selection_identity_verified,sel_monitor_active,

    output wire sel_profile_valid,

    output wire [1:0] sel_profile_id,

    output wire sel_locked,

    output wire [7:0] sel_picked1,sel_picked2,sel_picked_aux

);

 wire hard_reset=reset;

wire [127:0] rdchar_data,rdtile_data,vdma_data,rdmap_data;

wire rdchar_rd,rdtile_rd,vdma_rd,rdmap_rd;

wire [26:4] rdchar_addr,rdtile_addr,vdma_addr,rdmap_addr;

wire rdchar_ok,rdtile_ok,vdma_ok,rdmap_ok;

wire vdma_we;

wire [127:0] vdma_din;

wire [15:0] vdma_dsn;

wire vdma_flushing,vdma_flush_done;

wire vdma_flush;

wire [31:0] main_data;

wire main_rd;

wire [26:2] main_addr;

wire main_ok;

wire main_we;

wire [31:0] main_din;

wire [3:0] main_dsn;

wire main_flushing,main_flush_done;

wire main_flush;

 logic [2:0] selected_title;
 assign sd_sys_si=header_ready && (selected_title==3'd3||selected_title==3'd1);

 logic mem_req,mem_retire,header_we;

 logic [31:0] mem_addr,mem_data;

 logic [127:0] mem_line;logic [2:0] mem_count;

 logic [23:0] header_addr;

 logic [7:0] header_data;

 logic ingress_reset,ingress_fault,host_link_fault;

 logic [6:0] host_high_water;

 logic [5:0] loader_high_water;

 logic [3:0] loader_fault_code;

 assign bridge_endian_little=0;

 assign sys_fault=ingress_fault||header_bad;

 wire [1:0] id_session_match,id_accepted_match,id_issued_match,id_retired_match;
 p006_batch_ingress #(.HOST_TIMING_SPLIT(HOST_TIMING_SPLIT)) u_ingress(

 .host_clk,.sys_clk,.reset(hard_reset),.memory_ready,.host_reset_source(host_reset),.bridge_payload_select,.begin_valid,.begin_slot,.begin_size,

 .bridge_valid,.bridge_addr,.bridge_data,.host_finish,.reset_enter,.reset_exit,.clear_session,

 .host_online,.host_fault,.host_setup,.host_running,.begin_response,.begin_status,.host_link_fault,.host_high_water,

 .mem_req,.mem_addr,.mem_data,.mem_line,.mem_count,.mem_retire,.verify_req,.verify_valid,.verify_ok(verify_ok&&!header_bad),

 .sys_game_reset(ingress_reset),.sys_setup,.sys_fault(ingress_fault),.loader_fault_code,.accepted_bytes,.issued_bytes,.retired_bytes,.session_expected_bytes,.id_session_match,.id_accepted_match,.id_issued_match,.id_retired_match,.loader_high_water);

 p025_batch_mapper u_mapper(.clk(sys_clk),.rst(hard_reset),.req(mem_req),.addr(mem_addr),.line_data(mem_line),.count(mem_count),.session_expected_bytes,.header_ready,.title_id(selected_title),.profile,.profile_size,.profile_crc,

 .retire(mem_retire),.header_bad,.header_we,.header_addr,.header_data,.asset_wr,.asset_bank,.asset_addr,.asset_data,.asset_done,.stream_retire,.stream_addr,.stream_data);

 // Asynchronous assertion, locally synchronized release. External backend must

 // independently quiesce/abort outstanding runtime and load operations on reset.

 // Never feed combinational FSM/health signals directly into async reset pins.

 // Sample in their own system domain; only the independent hard reset is asynchronous.

 // Profile3 interlock remains HARD LOW while physical pin/runtime qualification outstanding.

 wire profile3_qualified_enable=1'b1;
 wire profile3_runtime_ready=profile3_qualified_enable&&selection_identity_verified;

 wire cow_epoch_mode=profile==3&&header_ready;

 // P521 isolated candidate: runtime preprocessing mode is frozen only after
 // the exact validated header; runtime is held until the sampled config exists.
 (* preserve *) logic pp_enable_q,pp_config_ready;
 (* preserve *) logic [2:0] pp_mib_q;
 wire [2:0] pp_mib_decode=profile==3?3'd1:(selected_title==3'd3&&profile_size==32'd73924640)?3'd6:(selected_title==3'd1&&profile_size==32'd50855968)?3'd4:3'd2;
 // Snapshot the immutable size with existing admission config, not each DMA request.
 // Retain it on rejected/post-boot header loss; the old metadata also remains committed.
 always_ff @(posedge sys_clk or posedge hard_reset) begin
   if(hard_reset) pp_mib_q<=3'd1;
   else if(header_ready&&!pp_config_ready) pp_mib_q<=pp_mib_decode;
 end
 wire pp_decode=header_ready && ((profile==0 && (profile_size==32'd48758816||profile_size==32'd50855968))||(profile==2 && (profile_size==32'd69730336||profile_size==32'd73924640))||(profile==1 && profile_size==32'd57147424)||(profile==3 && profile_size==32'd85458976));
 always_ff @(posedge sys_clk or posedge hard_reset) begin
   if(hard_reset)begin pp_enable_q<=0;pp_config_ready<=0;end
   else if(!header_ready)begin pp_enable_q<=0;pp_config_ready<=0;end
   else if(!pp_config_ready)begin pp_enable_q<=pp_decode;pp_config_ready<=1;end
 end
 wire pp_enable=pp_enable_q&&header_ready;
 wire base_hold_reset_request=!pll_locked||ingress_reset||header_bad||!header_ready||!pp_config_ready||!memory_ready||!palette_initialized||!runtime_release||terminal_hold;

 logic epoch_hold_reset,epoch_ready_sys;

 wire shadow_init_done,cow_epoch_ready;

 logic [1:0] epoch_rst_sync;

 wire shadow_epoch_reset=epoch_rst_sync[1];

 // This independent epoch path deliberately excludes profile3 runtime interlock.

 always_ff @(posedge sys_clk or posedge hard_reset)

 if(hard_reset)epoch_hold_reset<=1'b1;else epoch_hold_reset<=base_hold_reset_request||!cow_epoch_mode||!selection_identity_verified;

 always_ff @(posedge sys_clk or posedge epoch_hold_reset)

 if(epoch_hold_reset)epoch_rst_sync<=2'b11;else epoch_rst_sync<={epoch_rst_sync[0],1'b0};

 always_ff @(posedge sys_clk or posedge epoch_hold_reset)

 if(epoch_hold_reset)epoch_ready_sys<=1'b0;else epoch_ready_sys<=shadow_init_done&&cow_epoch_ready;

 // Use original registered final hold for every sys/video/24/audio release.

 // Future qualified enable requires epoch_ready_sys; a false enable never releases native runtime.

 wire hold_reset_request=base_hold_reset_request||(profile==3&&(!profile3_runtime_ready||!epoch_ready_sys));

 logic hold_reset;

 always_ff @(posedge sys_clk or posedge hard_reset)

   if(hard_reset) hold_reset<=1'b1;else hold_reset<=hold_reset_request;

 assign ingress_fault_diag={ingress_fault,host_link_fault,header_bad,hold_reset,loader_fault_code};

 (* async_reg="true" *) logic [1:0] sys_rst,vid_rst,r24;

 always_ff @(posedge sys_clk or posedge hold_reset)

   if(hold_reset)sys_rst<=2'b11;else sys_rst<={sys_rst[0],1'b0};

 always_ff @(posedge clk24 or posedge hold_reset)

   if(hold_reset)r24<=2'b11;else r24<={r24[0],1'b0};

 always_ff @(posedge vid_clk or posedge hold_reset)

   if(hold_reset)vid_rst<=2'b11;else vid_rst<={vid_rst[0],1'b0};

 assign game_reset=sys_rst[1];

 wire cow_epoch_reset=cow_epoch_mode?shadow_epoch_reset:game_reset;

 // P617 experiment: local high-fanout runtime permit is sampled ahead of
 // game reset release; unregistered identity is retained at final admissions.
 wire shadow_runtime_active;
 p617_identity_fence runtime_identity_fence(.clk(sys_clk),.rst(hard_reset),.profile,.raw_ready(profile3_runtime_ready),.cow_epoch_mode,.epoch_ready(epoch_ready_sys),.game_reset,.admit(runtime_identity_allow),.active(shadow_runtime_active));
 wire [10:0] shadow_used_count;

 wire shadow_fault,shadow_fault_wr;

 wire [26:0] shadow_fault_addr;

 wire [2:0] shadow_fault_owner,shadow_fault_status;

 // Host-synchronous stable two-player packet mailbox, unchanged until ack.

 logic [63:0] keys_mail,keys_sys;

 logic key_toggle,key_ack;

 (* async_reg="true" *) logic ka1,ka2,kt1,kt2;

 always_ff @(posedge host_clk or posedge host_reset)

   if(host_reset)begin keys_mail<=0;key_toggle<=0;ka1<=0;ka2<=0;end

   else begin ka1<=key_ack;ka2<=ka1;

     if(ka2==key_toggle)begin keys_mail<={cont2_key,cont1_key};key_toggle<=~key_toggle;end

   end

 always_ff @(posedge sys_clk or posedge hard_reset)

   if(hard_reset)begin keys_sys<=0;key_ack<=0;kt1<=0;kt2<=0;end

   else begin kt1<=key_toggle;kt2<=kt1;

     if(kt2!=key_ack)begin keys_sys<=keys_mail;key_ack<=kt2;end

   end

 function automatic logic [9:0] joy(input logic [31:0] k);

   if(k[31:28]==0)return 10'h3ff;

   // bit [0]right [1]left [2]down [3]up, buttons Y/X/R1/B/A/L1

   return ~{k[8],k[4],k[5],k[9],k[6],k[7],k[0],k[1],k[2],k[3]};

 endfunction

 wire [3:0] coin={2'b11,!(|keys_sys[63:60]&&keys_sys[46]),!(|keys_sys[31:28]&&keys_sys[14])};

 wire [3:0] cab={2'b11,!(|keys_sys[63:60]&&keys_sys[47]),!(|keys_sys[31:28]&&keys_sys[15])};

 logic [1:0] cen;

 jtframe_gated_cen #(.W(2),.NUM(63),.DEN(352),.MFREQ(96000)) u_cen(.rst(game_reset),.clk(sys_clk),.busy(1'b0),.cen,.fave(),.fworst());

 wire [4:0] red,green,blue;

 wire LHBL,LVBL,HS,VS,pxl_cen,pxl2_cen;

 wire signed [15:0] pcm_l,pcm_r,mixed_l,mixed_r;

 wire qos_cen,qos_busy,bound_fault,phase_fault,diag_underrun;

 wire [11:0] diag_bound_first;

 logic diag_underrun_seen;

 always @(posedge sys_clk) if(game_reset)diag_underrun_seen<=0;else if(diag_underrun)diag_underrun_seen<=1;

 assign diag_qos={bound_fault,phase_fault,diag_underrun_seen,rate_fault,diag_bound_first};

 wire [3:0] qos_voice,qos_budget_voice;
 wire qos_sparse_profile=1'b1;

 wire pal_video_ce,pal_video_lhbl,pal_video_lvbl,pal_video_hs,pal_video_vs;

 // Immutable exact-size header contract; runtime remains reset until readback passes.

 // P521: validated pp_enable is declared beside the reset admission interlock.

 wire [23:0] pp_image_bytes={1'b0,pp_mib_q,20'd0};

 // P464 verified raw-ROM identity: report from real drained supervisor,

 // computed stream CRC, complete byte counters and 8 physical readback samples.

 // The verifier's expected_crc output is the COMPUTED stream CRC, not header.

 p464_selection_identity u_selection_identity(

   .clk(sys_clk),.rst(hard_reset),.header_ready,.header_bad,

   .selected_title,.profile,.profile_size,.profile_crc,.session_expected_bytes,

   .computed_crc(selection_stream_crc),.total_stream_bytes(selection_total_bytes),

   .readback_bytes(selection_readback_bytes),.id_total_match,.id_crc_match,.id_readback_match,.accepted_bytes,.issued_bytes,.retired_bytes,.id_session_match,.id_accepted_match,.id_issued_match,.id_retired_match,

   .verify_req,.verify_valid,.verify_ok,.setup_done(sys_setup),.runtime_release,

   .stream_retire,.healthy(memory_ready&&pll_locked&&!ingress_fault&&!terminal_hold),

   .identity_verified(selection_identity_verified));

 // Explicit runtime interlock remains authoritative. There is no preload consumer.

 wire sel_rom_identity_ok=selection_identity_verified&&profile3_runtime_ready&&!game_reset;

 assign sel_monitor_active=sel_rom_identity_ok;

 // Real native sample overlap: prior PCM mixer still busy at next native sample CE.

 assign diag_pcm_source_valid=sel_rom_identity_ok;

 assign diag_pcm_deadline_miss=qos_cen&&qos_busy;
 // Passive taps only. Initialized allocator is not equivalent to active runtime.
 // The gate retains the exact rejected logical request until epoch reset.
 assign diag_shadow_source_valid=selection_identity_verified&&shadow_runtime_active&&shadow_init_done&&!shadow_epoch_reset;
 assign diag_shadow_used=shadow_used_count;
 assign diag_shadow_overflow=shadow_fault&&shadow_fault_status==3'd2;
 assign diag_shadow_fault=shadow_fault;
 assign diag_shadow_fault_wr=shadow_fault_wr;
 assign diag_shadow_fault_addr=shadow_fault_addr;
 assign diag_shadow_fault_owner=shadow_fault_owner;
 assign diag_shadow_fault_status=shadow_fault_status;




 jtcps3_game u_game(.si_scalar(header_ready && selected_title==3'd3),.pcb_zoom_origin(header_ready && selected_title==3'd1),.cow_epoch_mode,.cow_epoch_reset,.cow_epoch_ready,.pp_enable(pp_enable),.pp_image_bytes(pp_image_bytes),.sel_rom_identity_ok(sel_rom_identity_ok),.sel_profile_valid,.sel_profile_id,.sel_locked,.sel_picked1,.sel_picked2,.sel_picked_aux,.diag_line,.diag_frame,.diag_miss,.diag_underrun,.diag_cpu_ce,.diag_cpu_stall,.pal_cold_reset(palette_cold_reset),.pal_allow(palette_allow),.pal_initialized(palette_initialized),.pal_terminal(palette_terminal),.sram_a,.sram_dq_in,.sram_dq_out,.sram_dq_oe,.sram_oe_n,.sram_we_n,.sram_ub_n,.sram_lb_n,.pal_video_ce,.pal_video_lhbl,.pal_video_lvbl,.pal_video_hs,.pal_video_vs,.qos_cen,.qos_busy,.qos_voice,.qos_budget_voice,.rst(game_reset),.clk(sys_clk),.rst24(r24[1]),.clk24,

 .rst96(game_reset),.clk96(sys_clk),.pxl_cen,.pxl2_cen,.red,.green,.blue,.LHBL,.LVBL,.HS,.VS,

 .cab_1p(cab),.coin,.joystick1(joy(keys_sys[31:0])),.joystick2(joy(keys_sys[63:32])),.joystick3(10'h3ff),.joystick4(10'h3ff),

 .dial_x(2'b0),.dial_y(2'b0),.joyana_l1(16'b0),.joyana_l2(16'b0),.joyana_l3(16'b0),.joyana_l4(16'b0),

 .joyana_r1(16'b0),.joyana_r2(16'b0),.joyana_r3(16'b0),.joyana_r4(16'b0),

 .snd_en(6'h3f),.snd_vol(8'h80),.status(32'b0),.dipsw(32'hffffffff),.dip_pause(1'b1),.dip_test(1'b1),.service(1'b1),.tilt(1'b1),.dip_flip(),.dip_fxlevel(2'b0),

 .gfx_en(4'hf),.debug_bus(8'b0),.debug_view(),.v1_cen(cen[1]),.v0_cen(cen[0]),.pcm_l,.pcm_r,

 .prog_addr(header_addr),.prog_data(header_data),.prog_we(header_we),.prog_ba(2'b0),.ioctl_addr(27'b0),.prom_we(1'b0),.header(header_we),.ioctl_ram(1'b0),.ioctl_cart(1'b0),

 .rdchar_data,.rdchar_rd,.rdchar_addr,.rdchar_ok,.rdtile_data,.rdtile_rd,.rdtile_addr,.rdtile_ok,

 .vdma_data,.vdma_rd,.vdma_addr,.vdma_ok,.vdma_we,.vdma_din,.vdma_dsn,.vdma_flushing,.vdma_flush_done,.vdma_flush,

 .main_data,.main_rd,.main_addr,.main_ok,.main_we,.main_din,.main_dsn,.main_flushing,.main_flush_done,.main_flush,

 .rdmap_data,.rdmap_rd,.rdmap_addr,.rdmap_ok);

 p003_apf_video u_video(.clk_sys(sys_clk),.clk_vid(vid_clk),.rst_sys(game_reset),.rst_vid(vid_rst[1]),

 .pxl_cen(pal_video_ce),.red,.green,.blue,.LHBL(pal_video_lhbl),.LVBL(pal_video_lvbl),.HS(pal_video_hs),.VS(pal_video_vs),.rgb(video_rgb),.de(video_de),.skip(video_skip),.hs(video_hs),.vs(video_vs));

 assign video_rgb_clock=vid_clk;assign video_rgb_clock_90=vid_clk90;

 wire sample,valid,ready,rate_fault,underflow;

 wire signed [15:0] sample_l,sample_r;

 jtframe_rcmix #(.W0(16),.FIR0("tda1306_192k.hex"),.FIR0_KMAX(127),.STEREO0(1),.STEREO1(0),.STEREO2(0),

 .STEREO3(0),.STEREO4(0),.STEREO5(0),.DCRM0(0),.DCRM1(0),.DCRM2(0),.DCRM3(0),.DCRM4(0),.DCRM5(0),

 .STEREO(1),.FRACW(10),.FRACN(1),.FRACM(500)) u_mix(

 .clk(sys_clk),.rst(game_reset),.mute(1'b0),.sample,.ch_en(6'h3f),.gpole(15'h0),

 .ch0({pcm_l,pcm_r}),.ch1(16'b0),.ch2(16'b0),.ch3(16'b0),.ch4(16'b0),.ch5(16'b0),

 .p0(30'b0),.p1(30'b0),.p2(30'b0),.p3(30'b0),.p4(30'b0),.p5(30'b0),

 .g0(8'h80),.g1(8'b0),.g2(8'b0),.g3(8'b0),.g4(8'b0),.g5(8'b0),.gain(8'h80),.mixed({mixed_l,mixed_r}),.peak(),.vu());

 wire audio_hold_reset=hold_reset||!audio_ready;

 p004_audio_rate_match u_rate(.source_clk(sys_clk),.mclk,.rst(audio_hold_reset),.mix_sample(sample),.mixed_l,.mixed_r,

 .out_ready(ready),.out_valid(valid),.out_l(sample_l),.out_r(sample_r),.fault(rate_fault));

 p003_audio_i2s u_i2s(.sample_clk(sys_clk),.mclk,.rst(audio_hold_reset),.sample_valid(valid),.sample_l,.sample_r,

 .sample_ready(ready),.bclk(audio_bclk),.lrck(audio_lrck),.sdata(audio_dac),.underflow);

 assign audio_mclk=mclk;

 assign audio_fault=rate_fault||bound_fault||phase_fault; // underflow signal in mclk, startup one frame expected

wire [4:0] native_ok,native_flushing,native_fdone;

wire [4:0][26:0] native_a;

// Diagnostic only: sticky native client activity; never drives game control.

always_ff @(posedge sys_clk) begin

 if(hard_reset) native_progress<=0;

 else if(!game_reset) native_progress<=native_progress|{main_ok&&main_we,rdmap_ok,vdma_ok,rdtile_ok,rdchar_ok,main_ok,main_rd};

end

assign native_a[0]={rdchar_addr,4'b0};

assign native_a[1]={rdtile_addr,4'b0};

assign native_a[2]={vdma_addr,4'b0};

assign native_a[3]={main_addr,2'b0};

assign native_a[4]={rdmap_addr,4'b0};

assign {rdmap_ok,main_ok,vdma_ok,rdtile_ok,rdchar_ok}=native_ok;

assign vdma_flushing=native_flushing[2];

assign main_flushing=native_flushing[3];

assign vdma_flush_done=native_fdone[2];

assign main_flush_done=native_fdone[3];

p008_qos_shell_adapter #(.ENABLE_STREAM(ENABLE_STREAM),.ENABLE_LANE3_STREAM(ENABLE_LANE3_STREAM)) runtime_adapter(

 .shadow_epoch_reset,.shadow_runtime_active,.shadow_admission_abort(game_reset),.shadow_init_done,.shadow_used_count,.shadow_fault,.shadow_fault_addr,.shadow_fault_owner,.shadow_fault_status,.shadow_fault_wr,

 .sd_enable,.sd_request,.sd_line_addr,.sd_valid,.sd_resp_error,.sd_data,.sd_fault,.sd_active,.pp_enable(pp_enable),.hot_upper(selected_title==3'd4),.side_enable(1'b1),.side_req(runtime_side_req),.side_pa(runtime_side_pa),.side_done(runtime_side_done),.side_dout(runtime_side_dout),

 .profile,.p2_si(sd_sys_si),

 .sample_cen(qos_cen),.mixer_busy(qos_busy),.mixer_voice(qos_sparse_profile?qos_budget_voice:qos_voice),.bound_fault,.phase_fault,

 .pcm_guard(),.pcm_budget_valid(),.pcm_remaining(),.pcm_slack(),

 .clk(sys_clk),.rst(game_reset),

 .rd({rdmap_rd,main_rd,vdma_rd,rdtile_rd,rdchar_rd}),

 .wr({1'b0,main_we,vdma_we,2'b0}),.flush({1'b0,main_flush,vdma_flush,2'b0}),

 .a(native_a),.in2(vdma_din),.in3(main_din),.mask2(vdma_dsn),.mask3(main_dsn),

 .ok(native_ok),.flushing(native_flushing),.fdone(native_fdone),

 .q0(rdchar_data),.q1(rdtile_data),.q2(vdma_data),.q3(main_data),.q4(rdmap_data),

 .phys_req(runtime_req),.phys_wr(runtime_wr),.phys_stream(runtime_stream),.stream_valid(runtime_stream_valid),.stream_retired(runtime_stream_retired),.stream_fault(runtime_stream_fault),.stream_data(runtime_stream_data),.stream_take(runtime_stream_take),.phys_bank(runtime_bank),.phys_addr(runtime_addr),

 .phys_din(runtime_din),.phys_done(runtime_done),.phys_dout(runtime_dout),.phys_dout_hi(runtime_dout_hi),.gfx_wait,.cpu_wait,.diag_owner,.diag_strict,.diag_bound_first,.fault(runtime_fault));



endmodule



// Exact local permit stage; raw proof failure denies new physical admissions
// immediately even on the last cycle before registered runtime shutdown.
module p617_identity_fence(input logic clk,rst,input logic [1:0] profile,
 input logic raw_ready,cow_epoch_mode,epoch_ready,game_reset,
 output wire admit, active);
 (* preserve *) logic ready_q;
 always @(posedge clk or posedge rst) if(rst)ready_q<=0;else ready_q<=raw_ready;
 assign admit=(profile!=3)||raw_ready;
 assign active=cow_epoch_mode&&ready_q&&epoch_ready&&!game_reset;
endmodule
