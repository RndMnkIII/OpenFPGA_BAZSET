// Original ROM-free decoded smoke reference. Not a physical APF shell,
// game core, PLL, phase generator or external SDRAM controller.
module bf_pocket_smoke_top #(
    parameter integer LOGICAL_PIXEL_NUM=4454, LOGICAL_PIXEL_DEN=61875,
    parameter integer VIDEO_PIXEL_NUM=2227, VIDEO_PIXEL_DEN=6250,
    parameter integer PCM_NUM=8, PCM_DEN=12375,
    parameter integer H_FRONT=4,H_SYNC=8,H_BACK=8,H_ACTIVE=320,
    parameter integer V_SYNC=2,V_BACK=18,V_ACTIVE=240,V_FRONT=2,
    parameter integer LOAD_TIMEOUT_CYCLES=480000000,READY_TIMEOUT_CYCLES=48000000,
    parameter integer LOCK_STABLE_CYCLES=3
)(
    input wire arst_n,bridge_clk,video_clk,video_clk_90,audio_mclk,
    input wire video_pll_locked,audio_pll_locked,
    input wire bridge_wr,bridge_rd,
    input wire [31:0] bridge_addr,bridge_wr_data,
    output wire [31:0] bridge_rd_data,
    output wire bridge_endian_little,
    input wire [31:0] pad1_key,pad2_key,
    output wire [23:0] vid_rgb,
    output wire vid_hs,vid_vs,vid_de,vid_skip,
    output wire video_rgb_clock,video_rgb_clock_90,aud_mclk,aud_dac,aud_lrck,
    output wire clocks_ready,clock_fault,game_rst_n,image_ready,
    output reg fixture_verified,fixture_fault
);
    localparam [31:0] STATUS_BASE=32'h00f12000,SMOKE_BASE=32'h00f12020;
    assign video_rgb_clock=video_clk;
    assign video_rgb_clock_90=video_clk_90;
    assign aud_mclk=audio_mclk;
    wire core_reset_n,video_reset_n,audio_reset_n;
    wire bridge_access_rejected,bridge_map_fault;
    wire controller_valid,controller_write,controller_ready,controller_rsp_valid,controller_rsp_error;
    wire [3:0] controller_addr,controller_wmask;
    wire [31:0] controller_wdata,controller_rsp_rdata;
    wire controller_rsp_ready,controller_quiescent,game_draining,controller_quarantined,controller_fault_event;
    wire [2:0] controller_fault_code;
    wire game_ready,game_rsp_valid,game_rsp_error;
    wire [31:0] game_rsp_data;
    wire slot_valid,slot_write_rejected;
    wire [15:0] slot_id;
    wire [47:0] slot_bytes;
    wire mem_session_active,mem_draining,mem_quarantined,mem_fault_event;
    wire [2:0] mem_fault_code;
    wire image_busy,reset_entry_accepted;
    wire [2:0] image_error;
    wire [31:0] bytes_written,rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info;
    wire host_complete,initial_ready,boot_fault,host_protocol_error,target_protocol_error,load_timeout,rtc_valid,in_menu,docked;
    wire word_accepted,ingress_active,ingress_done,ingress_fault_event,image_session_begin,watchdog_abort,load_abort_active;
    wire [2:0] ingress_fault_code;
    wire [31:0] ingress_bytes_captured,ingress_bytes_emitted;
    wire pixel_ce;
    wire frame_start,raster_qualified,hs,vs,hblank,vblank,sample_valid;
    wire [23:0] logical_rgb;
    wire signed [15:0] left,right;
    wire native_ce,native_hs,native_vs,native_de,pcm_valid,pause_core,settings_pending,av_active,waiting_frame;
    wire [23:0] native_rgb;
    wire signed [15:0] pcm_l,pcm_r;
    wire [15:0] p1_core,p2_core;
    wire [31:0] desired_dips,active_dips;
    wire video_ce,video_hs,video_vs,video_de,video_vblank,video_frame_start,video_source_qualified,video_hblank;
    wire [23:0] video_rgb;
    wire video_active,video_timing_fault,video_frame_seen;
    wire [3:0] video_timing_fault_code;
    wire debug_sclk,pcm_accepted,pcm_overrun,audio_mute,audio_underrun,audio_sample_missed,audio_runtime_underrun;
    wire mem_initialized,video_locked_sync,audio_locked_sync;
    wire controller_initialized=mem_initialized && clocks_ready && !fixture_fault;
    wire abort_load=clock_fault || fixture_fault;
    wire fixture_ok=fixture_verified && game_rst_n && !abort_load;
    reg [1:0] word_index;
    reg pending;
    localparam integer READBACK_AGE_W=(READY_TIMEOUT_CYCLES<=1)?1:$clog2(READY_TIMEOUT_CYCLES);
    localparam [READBACK_AGE_W-1:0] READBACK_LAST=READBACK_AGE_W'(READY_TIMEOUT_CYCLES-1);
    reg [READBACK_AGE_W-1:0] readback_age;
    wire [3:0] game_addr={word_index,2'b00};
    wire game_valid=game_rst_n && !abort_load && !fixture_verified && !pending;
    reg [31:0] expected;
    always @* case(word_index)
        0:expected=32'h5ca9e217;
        1:expected=32'h01f38d40;
        2:expected=32'h2ec4b67b;
        3:expected=32'h0fd06895;
        default:expected=0;
    endcase
    // Independently read the committed load via the game-facing seam.
    // The normal boot handshake/CRC must pass first. AV remains black/muted
    // until all four reads agree. A second, separate READY_TIMEOUT_CYCLES
    // bridge-clock budget starts when the session becomes runnable, and is
    // bounded across request stalls and responses (not refreshed per word).
    // Completion on the final allowed edge wins; errors and timeout are sticky
    // through warm reset. Abort invalidates ownership but never resets the
    // memory controller: the route continues to drain accepted work.
    always @(posedge bridge_clk) begin
        if(!core_reset_n)begin
            word_index<=0;pending<=0;fixture_verified<=0;fixture_fault<=0;readback_age<=0;
        end else if(!game_rst_n || abort_load)begin
            word_index<=0;pending<=0;fixture_verified<=0;readback_age<=0;
        end else if(!fixture_verified)begin
            if(game_valid && game_ready)pending<=1;
            if(pending && game_rsp_valid)begin
                pending<=0;
                // A delivered old response can retire on the exact host
                // Reset Entry edge. Its data verdict is cancelled, not a
                // transport fault. Keep actual owned response errors sticky.
                // The old clean nonfinal bookkeeping is cleared by game reset
                // on the next edge, preserving the existing drain contract.
                if(game_rsp_error !== 1'b0)begin
                    fixture_fault<=1;fixture_verified<=0;
                end else if(game_rsp_data !== expected)begin
                    if(!reset_entry_accepted)begin
                        fixture_fault<=1;fixture_verified<=0;
                    end
                end else if(word_index==3)begin
                    if(!reset_entry_accepted) fixture_verified<=1;
                end else word_index<=word_index+1'b1;
            end
            if(pending && game_rsp_valid && word_index==3)
                readback_age<=0;
            else if(readback_age==READBACK_LAST)begin
                // Accepted game Reset Entry cancels the old deadline.
                if(!reset_entry_accepted)begin
                    fixture_fault<=1;fixture_verified<=0;
                end
            end else readback_age<=readback_age+1'b1;
        end
    end
    bf_board_clock_guard #(.STABLE_CYCLES(LOCK_STABLE_CYCLES)) clocks(
        .bridge_clk(bridge_clk),.rst(!core_reset_n),.*);
    bf_smoke_fixture_mem scratch(
        .clk(bridge_clk),.rst(!core_reset_n),.initialized(mem_initialized),
        .mem_valid(controller_valid),.mem_ready(controller_ready),.mem_write(controller_write),
        .mem_addr(controller_addr),.mem_wdata(controller_wdata),.mem_wmask(controller_wmask),
        .mem_rsp_valid(controller_rsp_valid),.mem_rsp_ready(controller_rsp_ready),
        .mem_rsp_error(controller_rsp_error),.mem_rsp_rdata(controller_rsp_rdata));
    wire logical_heartbeat,logical_tick,video_heartbeat,video_unused_sample;
    wire signed [15:0] video_unused_l,video_unused_r;
    bf_board_smoke_core #(.PIXEL_NUM(LOGICAL_PIXEL_NUM),.PIXEL_DEN(LOGICAL_PIXEL_DEN),
        .H_FRONT(H_FRONT),.H_SYNC(H_SYNC),.H_BACK(H_BACK),.H_ACTIVE(H_ACTIVE),
        .V_SYNC(V_SYNC),.V_BACK(V_BACK),.V_ACTIVE(V_ACTIVE),.V_FRONT(V_FRONT),
        .ENABLE_PCM(1),.PCM_NUM(PCM_NUM),.PCM_DEN(PCM_DEN)) logical_source(
        .clk(bridge_clk),.rst(!core_reset_n),.button_pressed(p1_core[4]),
        .pixel_ce(logical_tick),.rgb(logical_rgb),.frame_heartbeat(logical_heartbeat),
        .frame_start(frame_start),.raster_qualified(raster_qualified),.hs(hs),.vs(vs),
        .hblank(hblank),.vblank(vblank),.sample_valid(sample_valid),.left(left),.right(right));
    // Single-bit button marker and presentation permission only; no raster
    // bus crossing. Async revoke, synchronous release of fixture permission.
    (* async_reg = "true" *) reg button_meta,button_video;
    always @(posedge video_clk)begin
        if(!video_reset_n)begin button_meta<=0;button_video<=0;end
        else begin button_meta<=p1_core[4];button_video<=button_meta;end
    end
    wire fixture_video_allowed;
    bf_reset_sync permission(.clk(video_clk),.arst_n(arst_n && fixture_ok),.rst_n(fixture_video_allowed));
    wire video_raster_qualified=video_source_qualified && fixture_video_allowed;
    assign video_de=!video_hblank && !video_vblank;
    bf_board_smoke_core #(.PIXEL_NUM(VIDEO_PIXEL_NUM),.PIXEL_DEN(VIDEO_PIXEL_DEN),
        .H_FRONT(H_FRONT),.H_SYNC(H_SYNC),.H_BACK(H_BACK),.H_ACTIVE(H_ACTIVE),
        .V_SYNC(V_SYNC),.V_BACK(V_BACK),.V_ACTIVE(V_ACTIVE),.V_FRONT(V_FRONT)) video_source(
        .clk(video_clk),.rst(!video_reset_n),.button_pressed(button_video),
        .pixel_ce(video_ce),.rgb(video_rgb),.frame_heartbeat(video_heartbeat),
        .frame_start(video_frame_start),.raster_qualified(video_source_qualified),
        .hs(video_hs),.vs(video_vs),.hblank(video_hblank),.vblank(video_vblank),
        .sample_valid(video_unused_sample),.left(video_unused_l),.right(video_unused_r));
    wire status_aperture=bridge_addr[31:4]==STATUS_BASE[31:4];
    wire smoke_aperture=bridge_addr[31:4]==SMOKE_BASE[31:4];
    wire private_aperture=status_aperture || smoke_aperture;
    wire [31:0] pilot_rdata,status_rdata;
    reg [31:0] smoke_rdata;
    always @* begin
        smoke_rdata=0;
        if(core_reset_n)case(bridge_addr)
            SMOKE_BASE: smoke_rdata={28'b0,fixture_fault,fixture_ok,clock_fault,clocks_ready};
            SMOKE_BASE+4:smoke_rdata=32'hdbf7ea2d;
            SMOKE_BASE+8:smoke_rdata=32'd16;
            SMOKE_BASE+12:smoke_rdata=32'h42534d01;
            default:begin end
        endcase
    end
    assign bridge_rd_data=status_aperture?status_rdata:smoke_aperture?smoke_rdata:pilot_rdata;
    wire status_selected,status_enabled,status_rejected;
    wire [15:0] status_seen;
    bf_board_status_regs status(
        .clk(bridge_clk),.rst(!core_reset_n),.bus_write(bridge_wr&&status_aperture),
        .bus_addr(bridge_addr),.bus_wdata(bridge_wr_data),.bus_selected(status_selected),
        .bus_rdata(status_rdata),.bridge_faults({pcm_overrun,ingress_fault_event,
        load_timeout,target_protocol_error,host_protocol_error,boot_fault,mem_fault_event,
        mem_quarantined,controller_fault_event,controller_quarantined,bridge_map_fault,bridge_access_rejected}),
        .aux_faults_async({2'b0,audio_runtime_underrun,video_timing_fault}),
        .bridge_state({waiting_frame,av_active,ingress_done,ingress_active,mem_draining,mem_session_active,
        initial_ready,host_complete,controller_quiescent,image_busy,image_ready,game_rst_n}),
        .aux_state_async({1'b0,audio_mute,video_frame_seen,video_active}),
        .enabled(status_enabled),.fault_seen(status_seen),.write_rejected(status_rejected));
    bf_pocket_board_adapter #(.ADDR_W(4),.WINDOW_BYTES(16),.EXPECTED_BYTES(16),
        .EXPECTED_CRC32(32'hdbf7ea2d),.LOAD_TIMEOUT_CYCLES(LOAD_TIMEOUT_CYCLES),
        .READY_TIMEOUT_CYCLES(READY_TIMEOUT_CYCLES),
        .PIXEL_CE_NUM(LOGICAL_PIXEL_NUM),.PIXEL_CE_DEN(LOGICAL_PIXEL_DEN)) adapter(
        .bridge_wr(bridge_wr&&!private_aperture),.bridge_rd(bridge_rd&&!private_aperture),
        .bridge_rd_data(pilot_rdata),.game_rsp_ready(1'b1),.slot_index(5'b0),
        .rgb_r(logical_rgb[23:16]),.rgb_g(logical_rgb[15:8]),.rgb_b(logical_rgb[7:0]),
        .mute(!fixture_ok),.safe_boundary(frame_start),.pause_requested(1'b0),
        .cfg_valid(1'b0),.cfg_dips(32'b0),.*);
    wire _unused=&{1'b0,audio_reset_n,video_locked_sync,audio_locked_sync,game_draining,
        controller_fault_code,slot_valid,slot_id,slot_bytes,slot_write_rejected,mem_fault_code,image_error,
        bytes_written,rtc_epoch,rtc_date,rtc_time,cartridge_info,display_info,rtc_valid,in_menu,docked,
        word_accepted,ingress_fault_code,image_session_begin,watchdog_abort,load_abort_active,
        ingress_bytes_captured,ingress_bytes_emitted,pixel_ce,logical_tick,logical_heartbeat,
        video_heartbeat,video_unused_sample,video_unused_l,video_unused_r,native_ce,native_hs,native_vs,
        native_de,native_rgb,pcm_valid,pcm_l,pcm_r,pause_core,settings_pending,p1_core[15:5],p1_core[3:0],
        p2_core,desired_dips,active_dips,video_timing_fault_code,debug_sclk,pcm_accepted,audio_underrun,
        audio_sample_missed,status_selected,status_enabled,status_seen,status_rejected};
endmodule
