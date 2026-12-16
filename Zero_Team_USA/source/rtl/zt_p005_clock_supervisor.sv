// SPDX-License-Identifier: GPL-3.0-or-later
// P005 candidate: hardware-independent clock supervision, no arcade logic.
// clk_host MUST remain alive independently of all generated clocks. Defaults
// assume ~74.25MHz host, 96MHz sys, 48MHz video, 12.288MHz audio.
// Single-bit heartbeat toggles every 2^(HB_BITS-1) source edges.
// The maximum source frequency/heartbeat and host frequency must guarantee
// an observable transition (no alias); qualify actual PLL and CDC/STA later.
// A sticky fault requires a NEW cold epoch, never a game reset or PLL relock.
// Main sys/video loss aborts the shared transport epoch; audio loss only mutes.
// Asynchronous assert, local synchronous release; timing and reset tree review
// remains mandatory. No direct gating of any physical clock.
module zt_p005_reset_release #(
    parameter integer STAGES=2
)(
    input wire clk, async_reset,
    output wire reset_local
);
    (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
    reg [STAGES-1:0] rst = {STAGES{1'b1}};
    always @(posedge clk or posedge async_reset)
        if(async_reset) rst <= {STAGES{1'b1}};
        else rst <= {rst[STAGES-2:0],1'b0};
    assign reset_local=rst[STAGES-1];
endmodule

module zt_p005_clock_watch #(
    parameter integer HB_BITS=4,
    parameter integer LOCK_STABLE_CYCLES=32,
    parameter integer TIMEOUT_CYCLES=1024
)(
    input wire clk_host, clk_observed, host_cold, source_cold,
    input wire lock_synced, startup_expired,
    output reg ready=1'b0,
    output reg fault=1'b0
);
    localparam integer LCW=(LOCK_STABLE_CYCLES>1 ? $clog2(LOCK_STABLE_CYCLES) : 1);
    localparam integer WCW=(TIMEOUT_CYCLES>1 ? $clog2(TIMEOUT_CYCLES) : 1);
    localparam [LCW-1:0] LOCK_LAST=LCW'(LOCK_STABLE_CYCLES-1);
    localparam [WCW-1:0] WATCH_LAST=WCW'(TIMEOUT_CYCLES-1);
    wire observed_reset;
    zt_p005_reset_release obs_reset(clk_observed,source_cold,observed_reset);
    reg [HB_BITS-1:0] hb_count=0;
    always @(posedge clk_observed or posedge observed_reset)
        if(observed_reset) hb_count <= 0;
        else hb_count <= hb_count+1'b1;
    wire hb=hb_count[HB_BITS-1];
    (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
    reg [1:0] hb_sync=0;
    always @(posedge clk_host or posedge host_cold)
        if(host_cold) hb_sync <= 0;
        else hb_sync <= {hb_sync[0],hb};
    reg hb_prev=0, seen=0;
    reg [LCW-1:0] lock_age=0;
    reg [WCW-1:0] age=0;
    wire edge_seen=hb_sync[1]!=hb_prev;
    wire lock_stable=lock_age==LOCK_LAST;
    wire stale=age==WATCH_LAST && !edge_seen;
    always @(posedge clk_host or posedge host_cold) begin
        if(host_cold) begin
            hb_prev<=0; seen<=0; lock_age<=0; age<=0;
            ready<=0; fault<=0;
        end else begin
            hb_prev<=hb_sync[1];
            if(!fault) begin
                if(!lock_synced) begin
                    seen<=0; lock_age<=0; age<=0;
                end else begin
                    if(!lock_stable) lock_age<=lock_age+1'b1;
                    if(edge_seen) begin age<=0; seen<=1; end
                    else if(age!=WATCH_LAST) age<=age+1'b1;
                end
                if(ready) begin
                    if(!lock_synced || stale) begin
                        ready<=0; fault<=1;
                    end
                end else if(lock_synced && lock_stable &&
                            (seen || edge_seen) && !stale) begin
                    ready<=1;
                end else if(startup_expired) begin
                    fault<=1;
                end
            end
        end
    end
endmodule

module zt_p005_clock_supervisor #(
    parameter integer HB_BITS=4,
    parameter integer LOCK_STABLE_CYCLES=32,
    parameter integer TIMEOUT_HOST_CYCLES=1024,
    parameter integer STARTUP_HOST_CYCLES=8388608
)(
    input wire clk_host,clk_sys,clk_video,mclk_12m288,
    input wire cold_reset,pll_locked_async,audio_locked_async,
    output wire main_ready_host,main_fault_host,
    output wire main_ready_sys,main_fault_sys,
    output wire epoch_reset,reset_host,reset_sys,reset_video,audio_reset,
    output wire video_safe,audio_safe,audio_ready_host,audio_fault_host
);
    wire host_cold;
    zt_p005_reset_release host_cold_release(clk_host,cold_reset,host_cold);
    (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
    reg [1:0] pll_lock=0,audio_lock=0;
    always @(posedge clk_host or posedge host_cold) begin
        if(host_cold) begin pll_lock<=0; audio_lock<=0; end
        else begin
            pll_lock<={pll_lock[0],pll_locked_async};
            audio_lock<={audio_lock[0],audio_locked_async};
        end
    end
    // One shared startup timer for all three watches. Not used to recover faults.
    localparam integer SCW=STARTUP_HOST_CYCLES>1 ? $clog2(STARTUP_HOST_CYCLES) : 1;
    localparam [SCW-1:0] START_LAST=SCW'(STARTUP_HOST_CYCLES-1);
    reg [SCW-1:0] startup_count=0;
    wire startup_expired=startup_count==START_LAST;
    always @(posedge clk_host or posedge host_cold)
        if(host_cold) startup_count<=0;
        else if(!startup_expired) startup_count<=startup_count+1'b1;

    wire sys_ready,sys_fault,video_ready,video_fault;
    zt_p005_clock_watch #(HB_BITS,LOCK_STABLE_CYCLES,TIMEOUT_HOST_CYCLES) sys_watch(
        clk_host,clk_sys,host_cold,cold_reset,pll_lock[1],startup_expired,sys_ready,sys_fault);
    zt_p005_clock_watch #(HB_BITS,LOCK_STABLE_CYCLES,TIMEOUT_HOST_CYCLES) video_watch(
        clk_host,clk_video,host_cold,cold_reset,pll_lock[1],startup_expired,video_ready,video_fault);
    zt_p005_clock_watch #(HB_BITS,LOCK_STABLE_CYCLES,TIMEOUT_HOST_CYCLES) audio_watch(
        clk_host,mclk_12m288,host_cold,cold_reset,audio_lock[1],startup_expired,audio_ready_host,audio_fault_host);

    assign main_fault_host=sys_fault||video_fault;
    assign main_ready_host=sys_ready&&video_ready&&!main_fault_host&&!host_cold;
    assign epoch_reset=cold_reset||!main_ready_host;
    zt_p005_reset_release epoch_host(clk_host,epoch_reset,reset_host);
    zt_p005_reset_release epoch_sys(clk_sys,epoch_reset,reset_sys);
    zt_p005_reset_release epoch_video(clk_video,epoch_reset,reset_video);
    assign main_ready_sys=!reset_sys;
    // main_fault_sys is valid only with a running sys clock. Reset_sys itself
    // asserts with no sys clock; connect epoch_reset/reset_sys to BOTH endpoints.
    (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
    reg [1:0] fault_sys_sync=0;
    wire fault_sys_cold;
    zt_p005_reset_release fault_sys_cold_release(clk_sys,cold_reset,fault_sys_cold);
    always @(posedge clk_sys or posedge fault_sys_cold)
        if(fault_sys_cold) fault_sys_sync<=0;
        else fault_sys_sync<={fault_sys_sync[0],main_fault_host};
    assign main_fault_sys=fault_sys_sync[1];
    assign audio_reset=epoch_reset||!audio_ready_host||audio_fault_host;
    // Negedge release matches the donor's serial DAC update domain.
    (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
    reg [1:0] audio_release=2'b11;
    always @(negedge mclk_12m288 or posedge audio_reset)
        if(audio_reset) audio_release<=2'b11;
        else audio_release<={audio_release[0],1'b0};
    assign video_safe=reset_video;
    assign audio_safe=audio_release[1];
endmodule

module zt_p005_av_safe(
    input wire video_safe,audio_safe,
    input wire [23:0] raw_video_rgb,
    input wire raw_video_de,raw_video_skip,raw_video_hs,raw_video_vs,
    input wire raw_audio_mclk,raw_audio_lrck,raw_audio_dac,
    output wire [23:0] video_rgb,
    output wire video_de,video_skip,video_hs,video_vs,
    output wire audio_mclk,audio_lrck,audio_dac
);
    assign video_rgb=video_safe ? 24'b0 : raw_video_rgb;
    assign {video_de,video_skip,video_hs,video_vs}=
        video_safe ? 4'b0 : {raw_video_de,raw_video_skip,raw_video_hs,raw_video_vs};
    assign audio_mclk=raw_audio_mclk; // NEVER gate the physical master clock.
    assign audio_lrck=audio_safe ? 1'b1 : raw_audio_lrck;
    assign audio_dac=audio_safe ? 1'b0 : raw_audio_dac;
endmodule
