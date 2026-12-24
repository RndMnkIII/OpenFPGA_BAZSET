// Original board-facing reference seam. External stock APF peripheral, PLL,
// physical pins, timing constraints and memory device controller NOT included.
// The stock-style read mux is combinational BEFORE bridge_rd. Host and pilot
// must share the decoded bridge clock; do not insert a deferred-response CDC.
// Game read/FIFO ownership and audio crossing use explicit contracts.
// Native video source may live on a separate real video clock; its raster
// and physical phase/pin clock are supplied externally, never invented here.
module bf_pocket_board_adapter #(
    parameter integer ADDR_W=20, FIFO_WORDS=4, PAD_W=16,
    parameter bit MSB_FIRST=1,
    parameter [15:0] PRIMARY_SLOT=0,
    parameter [31:0] IMAGE_BASE=32'h10000000, WINDOW_BYTES=32'h00100000,
    parameter [31:0] EXPECTED_BYTES=16, EXPECTED_CRC32=32'hcecee288,
    parameter [31:0] HOST_PARAM=32'h00f40000, HOST_RESP=32'h00f40010,
    parameter [31:0] TARGET_PARAM=32'h00f30000, TRACE_BASE=32'h00f11000,
    parameter bit TRACE_POWER_ON_ENABLE=1,
    parameter integer LOAD_TIMEOUT_CYCLES=480000000, READY_TIMEOUT_CYCLES=48000000,
    parameter integer PIXEL_CE_NUM=1, PIXEL_CE_DEN=8, FILTER_OPPOSITES=0,
    parameter [31:0] DIP_MASK=0, DIP_DEFAULT=0,
    parameter [31:0] BUILD_DATE=0, BUILD_TIME=0, BUILD_ID=0,
    parameter bit VIDEO_HS_ACTIVE_HIGH=1, VIDEO_VS_ACTIVE_HIGH=1,
    parameter integer SCALER_SLOT=0
)(
    input wire arst_n,bridge_clk,video_clk,audio_mclk,
    output wire core_reset_n,video_reset_n,audio_reset_n,
    input wire bridge_wr,bridge_rd,
    input wire [31:0] bridge_addr,bridge_wr_data,
    output wire [31:0] bridge_rd_data,
    output wire bridge_endian_little,
    output reg bridge_access_rejected,bridge_map_fault,
    input wire controller_initialized,abort_load,
    output wire controller_valid,controller_write,
    input wire controller_ready,
    output wire [ADDR_W-1:0] controller_addr,
    output wire [31:0] controller_wdata,
    output wire [3:0] controller_wmask,
    input wire controller_rsp_valid,controller_rsp_error,
    input wire [31:0] controller_rsp_rdata,
    output wire controller_rsp_ready,controller_quiescent,game_draining,controller_quarantined,controller_fault_event,
    output wire [2:0] controller_fault_code,
    input wire game_valid,
    output wire game_ready,
    input wire [ADDR_W-1:0] game_addr,
    output wire game_rsp_valid,
    input wire game_rsp_ready,
    output wire [31:0] game_rsp_data,
    output wire game_rsp_error,
    input wire [4:0] slot_index,
    output wire slot_valid,
    output wire [15:0] slot_id,
    output wire [47:0] slot_bytes,
    output wire slot_write_rejected,
    output wire mem_session_active,mem_draining,mem_quarantined,mem_fault_event,
    output wire [2:0] mem_fault_code,
    output wire game_rst_n,image_ready,image_busy,
    // Exact accepted host Reset Entry edge, not raw bus write.
    output wire reset_entry_accepted,
    output wire [2:0] image_error,
    output wire [31:0] bytes_written,
    output wire host_complete,initial_ready,boot_fault,host_protocol_error,target_protocol_error,load_timeout,
    output wire rtc_valid,in_menu,docked,
    output wire [31:0] rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info,
    output wire word_accepted,ingress_active,ingress_done,ingress_fault_event,
    output wire [2:0] ingress_fault_code,
    output wire [31:0] ingress_bytes_captured,ingress_bytes_emitted,
    output wire image_session_begin,watchdog_abort,load_abort_active,
    output wire pixel_ce,
    // Logical core-domain AV contract (also used to qualify core PCM).
    // External integrator must provide real synchronized frame/timing.
    input wire frame_start,raster_qualified,
    input wire [7:0] rgb_r,rgb_g,rgb_b,
    input wire hs,vs,hblank,vblank,
    input wire sample_valid,
    input wire signed [15:0] left,right,
    input wire mute,safe_boundary,
    input wire [31:0] pad1_key,pad2_key,
    input wire pause_requested,cfg_valid,
    input wire [31:0] cfg_dips,
    output wire native_ce,
    output wire [23:0] native_rgb,
    output wire native_hs,native_vs,native_de,pcm_valid,
    output wire signed [15:0] pcm_l,pcm_r,
    output wire [PAD_W-1:0] p1_core,p2_core,
    output wire pause_core,
    output wire [31:0] desired_dips,active_dips,
    output wire settings_pending,av_active,waiting_frame,
    // Independent video domain. All these source signals must be synchronous
    // to video_clk; no raster CDC, PLL or hardware phase is inferred.
    input wire video_ce,video_hs,video_vs,video_de,video_vblank,video_frame_start,video_raster_qualified,
    input wire [23:0] video_rgb,
    output wire video_active,
    output wire [23:0] vid_rgb,
    output wire vid_hs,vid_vs,vid_de,vid_skip,video_timing_fault,
    output wire [3:0] video_timing_fault_code,
    output wire video_frame_seen,
    // Separate real audio MCLK. Serializer uses this clock as supplied;
    // no sample-rate conversion. Analog output itself remains external.
    output wire aud_dac,aud_lrck,debug_sclk,pcm_accepted,pcm_overrun,audio_mute,
    output wire audio_underrun,audio_sample_missed,
    output reg audio_runtime_underrun
);
    initial if(PAD_W<4 || PAD_W>16)
        $fatal(1,"Invalid Pocket board PAD width");
    bf_reset_sync #(.STAGES(2)) reset_core(.clk(bridge_clk),.arst_n(arst_n),.rst_n(core_reset_n));
    bf_reset_sync #(.STAGES(2)) reset_video(.clk(video_clk),.arst_n(arst_n),.rst_n(video_reset_n));
    bf_reset_sync #(.STAGES(2)) reset_audio(.clk(audio_mclk),.arst_n(arst_n),.rst_n(audio_reset_n));
    wire rst=!core_reset_n;
    assign bridge_endian_little=!MSB_FIRST;

    wire bus_selected,map_conflict,blocked_access;
    wire [31:0] bus_rdata;
    // No use of bridge_rd in the read data path: stock read capture can
    // precede the decoded strobe. Raw unknown addresses return zero.
    assign bridge_rd_data=(!core_reset_n || map_conflict) ? 0 : bus_rdata;
    always @(posedge bridge_clk) begin
        if(rst) begin bridge_access_rejected<=0;bridge_map_fault<=0;end
        else if(bridge_rd||bridge_wr)begin
            if(!bus_selected||blocked_access) bridge_access_rejected<=1;
            if(map_conflict) bridge_map_fault<=1;
        end
    end
    // This is the basic gamepad set only. Keyboard/mouse/unknown types are
    // neutral, not misinterpreted as arcade controls. Other inputs can be
    // bound through separately qualified optional framework modules.
    wire p1_valid=pad1_key[31:28]>=1 && pad1_key[31:28]<=3;
    // Built-in Pocket PAD type 1 is P1 only; P2 is a dock controller.
    wire p2_valid=pad2_key[31:28]>=2 && pad2_key[31:28]<=3;
    wire [PAD_W-1:0] p1_host=pad1_key[PAD_W-1:0],p2_host=pad2_key[PAD_W-1:0];
    wire _unused_pad=&{1'b0,pad1_key[27:PAD_W],pad2_key[27:PAD_W]};
    wire boot_valid,boot_ready,boot_rsp_valid,boot_rsp_ready,boot_rsp_error;
    wire [ADDR_W-1:0] boot_addr;
    wire [31:0] boot_data;
    wire [3:0] boot_mask;
    wire memory_initialized=controller_initialized && !controller_quarantined;
    // Controller faults (including invalid response ownership) invalidate
    // boot qualification; a quarantined controller cannot rearm until cold reset.
    wire pilot_abort=abort_load || controller_fault_event || controller_quarantined || bridge_map_fault;
    bf_pocket_pilot #(.ADDR_W(ADDR_W),.FIFO_WORDS(FIFO_WORDS),.PAD_W(PAD_W),
        .MSB_FIRST(MSB_FIRST),.PRIMARY_SLOT(PRIMARY_SLOT),.IMAGE_BASE(IMAGE_BASE),
        .WINDOW_BYTES(WINDOW_BYTES),.EXPECTED_BYTES(EXPECTED_BYTES),.EXPECTED_CRC32(EXPECTED_CRC32),
        .HOST_PARAM(HOST_PARAM),.HOST_RESP(HOST_RESP),.TARGET_PARAM(TARGET_PARAM),
        .TRACE_BASE(TRACE_BASE),.TRACE_POWER_ON_ENABLE(TRACE_POWER_ON_ENABLE),
        .LOAD_TIMEOUT_CYCLES(LOAD_TIMEOUT_CYCLES),.READY_TIMEOUT_CYCLES(READY_TIMEOUT_CYCLES),
        .PIXEL_CE_NUM(PIXEL_CE_NUM),.PIXEL_CE_DEN(PIXEL_CE_DEN),.FILTER_OPPOSITES(FILTER_OPPOSITES),
        .DIP_MASK(DIP_MASK),.DIP_DEFAULT(DIP_DEFAULT),.BUILD_DATE(BUILD_DATE),
        .BUILD_TIME(BUILD_TIME),.BUILD_ID(BUILD_ID)) pilot(
        .clk(bridge_clk),.bus_write(bridge_wr),.bus_addr(bridge_addr),.bus_wdata(bridge_wr_data),
        .abort_load(pilot_abort),
        .mem_valid(boot_valid),.mem_ready(boot_ready),.mem_addr(boot_addr),.mem_data(boot_data),
        .mem_mask(boot_mask),.mem_rsp_valid(boot_rsp_valid),.mem_rsp_ready(boot_rsp_ready),
        .mem_rsp_error(boot_rsp_error),.*);
    bf_boot_game_mem #(.ADDR_W(ADDR_W)) memory_route(
        .clk(bridge_clk),.cold_rst(rst),.memory_initialized(controller_initialized),
        .boot_session_active(mem_session_active),.game_run(game_rst_n&&!pilot_abort),
        .mem_valid(controller_valid),.mem_ready(controller_ready),.mem_addr(controller_addr),
        .mem_write(controller_write),.mem_wdata(controller_wdata),.mem_wmask(controller_wmask),
        .mem_rsp_valid(controller_rsp_valid),.mem_rsp_ready(controller_rsp_ready),
        .mem_rsp_rdata(controller_rsp_rdata),.mem_rsp_error(controller_rsp_error),
        .quiescent(controller_quiescent),.quarantined(controller_quarantined),
        .fault_event(controller_fault_event),.fault_code(controller_fault_code),.*);
    // Presentation permission crosses as a single level, independently of
    // raster data. Synchronous release, immediate invalidation of permission.
    wire video_game_reset_n;
    bf_reset_sync #(.STAGES(2)) video_game_release(
        .clk(video_clk),.arst_n(arst_n && game_rst_n),.rst_n(video_game_reset_n));
    reg video_allowed;
    always @(posedge video_clk or negedge video_game_reset_n) begin
        if(!video_game_reset_n)video_allowed<=0;
        else if(!video_raster_qualified)video_allowed<=0;
        else if(video_frame_start&&video_vblank)video_allowed<=1;
    end
    assign video_active=video_allowed && video_game_reset_n && video_raster_qualified && !video_timing_fault;
    bf_pocket_video_emit #(.HS_ACTIVE_HIGH(VIDEO_HS_ACTIVE_HIGH),
        .VS_ACTIVE_HIGH(VIDEO_VS_ACTIVE_HIGH),.SCALER_SLOT(SCALER_SLOT)) video_out(
        .clk(video_clk),.rst(!video_reset_n),.native_ce(video_ce),
        .native_rgb(video_active?video_rgb:24'b0),.native_hs(video_hs),.native_vs(video_vs),
        .native_de(video_de),.timing_fault(video_timing_fault),.timing_fault_code(video_timing_fault_code),
        .frame_seen(video_frame_seen),.*);
    wire audio_sample_valid,audio_sample_ready;
    wire signed [15:0] audio_left,audio_right;
    // Coordinated mute/drain uses the common cold reset only. A warm
    // session change cannot asynchronously clear the serializer's input data.
    // Hold the first unmuted pair until it has three MCLKs startup margin.
    // Near a serializer frame edge this deliberately adds one held frame;
    // the existing stage absorbs the next pair without a larger PCM buffer.
    // Actual rate equality and physical clock-domain timing remain required.
    bf_pcm_cdc #(.FLUSH_ON_MUTE(1),.STARTUP_GUARD_CYCLES(3)) samples(
        .arst_n(arst_n),.src_clk(bridge_clk),.src_valid(pcm_valid),.src_mute(!av_active||mute),
        .src_left(pcm_l),.src_right(pcm_r),.src_accepted(pcm_accepted),.src_overrun(pcm_overrun),
        .dst_clk(audio_mclk),.dst_ready(audio_sample_ready),.dst_valid(audio_sample_valid),
        .dst_mute(audio_mute),.dst_left(audio_left),.dst_right(audio_right));
    bf_i2s_tx audio(
        .mclk(audio_mclk),.rst(!audio_reset_n),.sample_valid(audio_sample_valid),
        .sample_ready(audio_sample_ready),.pcm_l(audio_mute?16'sd0:audio_left),
        .pcm_r(audio_mute?16'sd0:audio_right),.underrun(audio_underrun),
        .sample_missed(audio_sample_missed),.*);
    // A release of the coordinated mute fence is not a sample delivery:
    // the producer may still be waiting for its next PCM CE or mailbox ack.
    // Arm on the FIRST actual unmuted serializer acceptance, then report
    // missing pairs at subsequent acceptance edges. Classify mute at that
    // same edge, not a cycle later via the registered raw missed pulse.
    // The raw serializer diagnostics remain available even while disarmed.
    reg audio_runtime_armed;
    always @(posedge audio_mclk) begin
        if(!audio_reset_n)begin audio_runtime_armed<=0;audio_runtime_underrun<=0;end
        else if(audio_mute)audio_runtime_armed<=0;
        else if(audio_sample_ready)begin
            if(audio_sample_valid)audio_runtime_armed<=1;
            else if(audio_runtime_armed)audio_runtime_underrun<=1;
        end
    end
endmodule
