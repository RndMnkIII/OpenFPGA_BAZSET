// Original progressive video bus formatter for a same-clock native raster.
// Reference interface: https://www.analogue.co/developer/docs/openfpga/bus-communication#video
// All timing and RGB inputs must be stable when native_ce is asserted. Native
// sync levels may have either configured polarity and may span multiple CE
// ticks. Outputs are registered on the *actual* video bus clock (clk); this
// module supplies no PLL, phase-shifted clock, DDR pin mapping or CDC.
//
// Native CE=0 while DE is active emits SKIP=1, not a duplicate pixel or a
// shortened DE interval. HS/VS are single physical-clock pulses on sampled
// active edges; VS starts a progressive frame (zero feature bits). The first
// blank sample after each active line carries a static scaler-slot index;
// every other non-pixel cycle is RGB zero. Static slot selection is an
// integration choice, not a dynamic scaler interface.
//
// Wait for an observed sync transition after reset (a reset during an already
// active VS level does not create a false marker). Enforce a conservative
// complete idle cycle between HS and a DE rise, and between DE fall and HS;
// HS may occur no earlier than the third clock after VS. Faults latch and
// suppress further output pulses/pixels until reset: this cannot repair a
// malformed raster, generate missing sync, certify physical timing or
// qualify a particular LCD. Keep this fault independent of boot/reset logic.
module bf_pocket_video_emit #(
    parameter bit HS_ACTIVE_HIGH=1,
    parameter bit VS_ACTIVE_HIGH=1,
    parameter integer SCALER_SLOT=0
)(
    input wire clk,rst,native_ce,
    input wire [23:0] native_rgb,
    input wire native_hs,native_vs,native_de,
    output reg [23:0] vid_rgb,
    output reg vid_hs,vid_vs,vid_de,vid_skip,
    output reg timing_fault,
    output reg [3:0] timing_fault_code,
    output wire frame_seen
);
    initial if(SCALER_SLOT<0 || SCALER_SLOT>7)
        $fatal(1,"Scaler slot index must be 0..7");
    localparam [2:0] SLOT_CODE=3'(SCALER_SLOT);
    localparam [3:0] F_VS_OVERLAP=1,F_HS_OVERLAP=2,
        F_HS_VS_GAP=3,F_DE_HS_GAP=4,F_DE_REPEAT=5;
    reg sampled,prev_h,prev_v,seen_frame,line_started,active_seen;
    reg [1:0] vs_gap;
    reg hs_gap,fall_gap;
    wire sync_h=(native_hs==HS_ACTIVE_HIGH);
    wire sync_v=(native_vs==VS_ACTIVE_HIGH);
    wire h_edge=native_ce && sampled && sync_h && !prev_h;
    wire v_edge=native_ce && sampled && sync_v && !prev_v;
    wire next_de=native_ce?native_de:vid_de;
    wire de_rise=next_de && !vid_de;
    wire de_fall=!next_de && vid_de;
    wire enabled_frame=seen_frame || v_edge;
    reg [3:0] fault_now;
    always @* begin
        fault_now=0;
        if(enabled_frame) begin
            if(v_edge && (h_edge || vid_de || next_de))
                fault_now=F_VS_OVERLAP;
            else if(h_edge && (vid_de || next_de || fall_gap))
                fault_now=F_HS_OVERLAP;
            else if(h_edge && vs_gap!=0)
                fault_now=F_HS_VS_GAP;
            else if(de_rise && (!line_started || hs_gap || v_edge))
                fault_now=F_DE_HS_GAP;
            else if(de_rise && active_seen)
                fault_now=F_DE_REPEAT;
        end
    end
    assign frame_seen=seen_frame;
    always @(posedge clk) begin
        if(rst) begin
            sampled<=0;prev_h<=0;prev_v<=0;seen_frame<=0;
            line_started<=0;active_seen<=0;vs_gap<=0;hs_gap<=0;fall_gap<=0;
            vid_rgb<=0;vid_hs<=0;vid_vs<=0;vid_de<=0;vid_skip<=0;
            timing_fault<=0;timing_fault_code<=0;
        end else begin
            if(native_ce) begin
                sampled<=1;prev_h<=sync_h;prev_v<=sync_v;
            end
            // All default inactive. Once a sticky fault is latched there is
            // no permissive fallback or stale active interval.
            vid_rgb<=0;vid_hs<=0;vid_vs<=0;vid_de<=0;vid_skip<=0;
            if(!timing_fault && fault_now!=0) begin
                timing_fault<=1;timing_fault_code<=fault_now;
            end else if(!timing_fault && enabled_frame) begin
                vid_hs<=h_edge;
                vid_vs<=v_edge;
                vid_de<=next_de;
                vid_skip<=next_de && !native_ce;
                if(next_de && native_ce) vid_rgb<=native_rgb;
                else if(de_fall) vid_rgb<={8'b0,SLOT_CODE,13'b0};
                hs_gap<=h_edge;
                fall_gap<=de_fall;
                if(vs_gap!=0) vs_gap<=vs_gap-1'b1;
                if(v_edge) begin
                    seen_frame<=1;
                    line_started<=0;active_seen<=0;
                    vs_gap<=2;
                end else if(h_edge) begin
                    line_started<=1;active_seen<=0;
                end else if(de_rise) active_seen<=1;
            end
        end
    end
endmodule
