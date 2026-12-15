`default_nettype none
// BAZSET V2 video boundary. This module NEVER changes game clocks or raster.
// RETIME=1: only for a native CE/RGB stream after measuring line size/rate.
// RETIME=0: only if all source signals already share clk_video with fixed CE.
// Clock generation, framework scaler, and CRT geometry remain in owning core.
// Provenance: user-owned Chase HQ donor baz_video_line_retime (2026-10-08).
module bazset_v2_video_adapter #(
    parameter integer H_TOTAL=424,
    parameter integer DOT_DIV=8,
    parameter integer RETIME=1,
    parameter integer STRICT_LINE=1
)(
    input wire clk_native, clk_video, reset,
    input wire ce_native, hs_native, vs_native, de_native,
    input wire [23:0] rgb_native,
    input wire forced_scandoubler,
    output wire clk_video_present,
    output wire ce_pixel, hs, vs, de,
    output wire [23:0] rgb,
    output wire vga_scaler,
    output wire underflow, overflow
);
    assign clk_video_present = clk_video;
    // MiSTer-devel developer interface:
    // VGA_SCALER forces the framework VGA *scaler*; it is NOT the
    // hps_io forced_scandoubler request. The game-specific mixer / arcade_video
    // path must handle scan doubling, or release is BLOCKED for that feature.
    // Do not accidentally request framebuffer VGA scaling when a user only
    // requests a scan doubler. Core-owned force-scaler policies live above
    // this shared presenter and must be qualified separately.
    assign vga_scaler = 1'b0;
    generate if (RETIME != 0) begin : g_retime
        if (STRICT_LINE != 0) begin : g_strict
            bazset_v2_strict_line_retime #(.H_TOTAL(H_TOTAL),.DOT_DIV(DOT_DIV)) retime(
                .clk_native(clk_native),.clk_video(clk_video),.reset(reset),
                .ce_native(ce_native),.hs_native(hs_native),.vs_native(vs_native),
                .de_native(de_native),.rgb_native(rgb_native),
                .ce_video(ce_pixel),.hs_video(hs),.vs_video(vs),
                .de_video(de),.rgb_video(rgb),.underflow(underflow),.overflow(overflow)
            );
        end else begin : g_legacy
            bazset_v2_line_retime #(.H_TOTAL(H_TOTAL), .DOT_DIV(DOT_DIV)) retime (
                .clk_in(clk_native), .reset_in(reset), .ce_in(ce_native),
                .rgb_in(rgb_native), .hs_in(hs_native), .vs_in(vs_native), .de_in(de_native),
                .clk_out(clk_video), .rgb_out(rgb), .hs_out(hs),
                .vs_out(vs), .de_out(de), .ce_out(ce_pixel)
            );
            assign underflow = 1'b0;
            assign overflow = 1'b0;
        end
    end else begin : g_existing_fixed
        assign underflow = 1'b0;
        assign overflow = 1'b0;
        // Use only when native signals are ALREADY output-clock-domain coherent.
        assign ce_pixel = ce_native;
        assign rgb = rgb_native;
        assign hs = hs_native;
        assign vs = vs_native;
        assign de = de_native;
    end endgenerate
endmodule
`default_nettype wire
