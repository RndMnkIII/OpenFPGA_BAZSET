// SPDX-License-Identifier: GPL-3.0-or-later
// Generic Pocket VIDEO bus producer; no arcade rendering logic.
// Contract: cold_reset is common to both domains. src_run and source video
// pins are synchronous to src_clk (96 MHz). src_ce is one pulse per native
// pixel, spaced >=12 src clocks; hold/deliver every event. video_clk is 48 MHz.
// The sender holds the complete bundle for >=125 ns; destination sees an
// event through two synchronizers, then deliberately waits another clock
// before capture. Both domains must use one common cold reset, not separately
// reset the event counter on a game soft-reset. Qualify bundle max delay and
// synchronizer constraints in the real APF integration, not blanket CDC waivers.
// Output DE begins only at a complete frame after src_run, but sync is retained
// while disabled. SCALER_SLOT corresponds to the reviewed video.json entry.
module zt_pocket_video_transport #(
    parameter [2:0] SCALER_SLOT = 3'd0
)(
    input wire src_clk, video_clk, cold_reset,
    input wire src_ce, src_run, src_de, src_hs, src_vs,
    input wire [23:0] src_rgb,
    output reg [23:0] video_rgb,
    output reg video_de, video_skip, video_hs, video_vs
);
    (* async_reg="true" *) reg [1:0] src_reset=2'b11, dst_reset=2'b11;
    always @(posedge src_clk or posedge cold_reset)
        if(cold_reset) src_reset<=2'b11;
        else src_reset<={src_reset[0],1'b0};
    always @(posedge video_clk or posedge cold_reset)
        if(cold_reset) dst_reset<=2'b11;
        else dst_reset<={dst_reset[0],1'b0};

    reg [27:0] held=0;
    reg src_event=0;
    always @(posedge src_clk or posedge src_reset[1]) begin
        if(src_reset[1]) begin held<=0; src_event<=0; end
        else if(src_ce) begin
            held<={src_run,src_de,src_hs,src_vs,src_rgb};
            src_event<=~src_event;
        end
    end

    (* async_reg="true" *) reg [1:0] event_sync=0;
    reg event_seen=0, settle=0;
    reg hs_prev=0,vs_prev=0,frame_run=0;
    reg [1:0] hs_delay=0;
    wire held_run=held[27],held_de=held[26];
    wire held_hs=held[25],held_vs=held[24];
    wire hs_new=held_hs && !hs_prev,vs_new=held_vs && !vs_prev;
    wire visible=held_run && frame_run && held_de;

    always @(posedge video_clk or posedge dst_reset[1]) begin
        if(dst_reset[1]) begin
            event_sync<=0;event_seen<=0;settle<=0;
            hs_prev<=0;vs_prev<=0;frame_run<=0;hs_delay<=0;
            video_rgb<=0;video_de<=0;video_skip<=0;video_hs<=0;video_vs<=0;
        end else begin
            event_sync<={event_sync[0],src_event};
            video_hs<=0;video_vs<=0;
            video_skip<=video_de;
            if(!video_de) video_rgb<=0;
            // The native event spacing is six VIDEO clocks, so HS can
            // collide with VS only on one event. Delay simultaneous HS by
            // three VIDEO clocks, preserving one pulse per native line.
            if(hs_delay!=0) begin
                hs_delay<=hs_delay-1'b1;
                if(hs_delay==1) video_hs<=1;
            end
            if(event_sync[1]!=event_seen) begin
                if(!settle) settle<=1;
                else begin
                    settle<=0;
                    event_seen<=event_sync[1];
                    hs_prev<=held_hs;vs_prev<=held_vs;
                    video_vs<=vs_new;
                    if(hs_new) begin
                        if(vs_new) hs_delay<=2'd3;
                        else video_hs<=1;
                    end
                    if(!held_run) frame_run<=0;
                    else if(vs_new) frame_run<=1;
                    video_skip<=0;
                    video_de<=visible;
                    if(visible) video_rgb<=held[23:0];
                    else if(video_de) video_rgb<={8'd0,SCALER_SLOT,13'd0};
                    else video_rgb<=0;
                end
            end else settle<=0;
        end
    end
endmodule
