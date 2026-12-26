// Optional single-domain image-session presentation boundary. This is not a
// raster generator, watchdog, scaler, resampler, clock gate or vendor driver.
// The caller supplies a genuinely qualified raster and a one-cycle marker
// during vertical blank, before the next frame's first active pixel. Never
// tie qualification to this module's outputs: it has no boot/reset feedback.
//
// Hold RGB black and PCM zero until an eligible frame marker is sampled with
// the game out of reset. Preserve native CE, sync, DE and PCM valid cadence
// exactly, including while black/muted. If the source stops its native timing
// during reset, this boundary does not fabricate replacement timing.
//
// All inputs share clk; game_rst_n asserts asynchronously and releases
// synchronously, remaining low across at least one sampled edge. Raster
// qualification and platform_rst are synchronous. Logical controls are
// neutral during session reset, independent of raster qualification. DIPs
// survive image reload, committing only on caller-owned safe_boundary.
module bf_native_session_guard #(
    parameter integer PAD_W=16,
    parameter integer FILTER_OPPOSITES=0,
    parameter [31:0] DIP_MASK=0, DIP_DEFAULT=0
)(
    input wire clk, platform_rst, game_rst_n,
    input wire frame_start, raster_qualified,
    input wire pixel_ce,
    input wire [7:0] r,g,b,
    input wire hs,vs,hblank,vblank,
    input wire sample_valid,
    input wire signed [15:0] left,right,
    input wire mute,
    input wire safe_boundary,p1_valid,p2_valid,
    input wire [PAD_W-1:0] p1_host,p2_host,
    input wire pause_requested,cfg_valid,
    input wire [31:0] cfg_dips,
    output wire native_ce,
    output wire [23:0] native_rgb,
    output wire native_hs,native_vs,native_de,
    output wire pcm_valid,
    output wire signed [15:0] pcm_l,pcm_r,
    output wire [PAD_W-1:0] p1_core,p2_core,
    output wire pause_core,
    output wire [31:0] desired_dips,active_dips,
    output wire settings_pending,
    output wire av_active,waiting_frame
);
    wire game_active=game_rst_n && !platform_rst;
    // A registered presentation grant starts only on a qualified vertical
    // blank marker. Loss of qualification masks immediately; a fresh marker
    // is required to re-open. Reset/invalidation takes precedence over start.
    reg frame_granted;
    always @(posedge clk) begin
        if(!game_active || !raster_qualified)frame_granted<=1'b0;
        else if(frame_start && vblank)frame_granted<=1'b1;
    end
    assign av_active=game_active && raster_qualified && frame_granted;
    assign waiting_frame=game_active && !av_active;
    wire [23:0] raw_rgb;
    bf_video_boundary video(
        .pixel_ce(pixel_ce),.r(r),.g(g),.b(b),
        .hs(hs),.vs(vs),.hblank(hblank),.vblank(vblank),
        .native_ce(native_ce),.native_rgb(raw_rgb),
        .native_hs(native_hs),.native_vs(native_vs),.native_de(native_de)
    );
    assign native_rgb=av_active?raw_rgb:24'b0;
    bf_audio_boundary audio(
        .sample_valid(sample_valid),.left(left),.right(right),
        .mute(mute || !av_active),.pcm_valid(pcm_valid),
        .pcm_l(pcm_l),.pcm_r(pcm_r)
    );
    wire [PAD_W-1:0] p1_unmasked,p2_unmasked;
    wire pause_unmasked;
    bf_portable_controls #(
        .PAD_W(PAD_W),.FILTER_OPPOSITES(FILTER_OPPOSITES),
        .DIP_MASK(DIP_MASK),.DIP_DEFAULT(DIP_DEFAULT)
    ) controls(
        .clk(clk),.platform_rst(platform_rst),.safe_boundary(safe_boundary),
        .p1_valid(p1_valid),.p2_valid(p2_valid),
        .p1_host(p1_host),.p2_host(p2_host),.pause_requested(pause_requested),
        .cfg_valid(cfg_valid),.cfg_dips(cfg_dips),
        .p1_core(p1_unmasked),.p2_core(p2_unmasked),.pause_core(pause_unmasked),
        .desired_dips(desired_dips),.active_dips(active_dips),
        .settings_pending(settings_pending)
    );
    assign p1_core=game_active?p1_unmasked:{PAD_W{1'b0}};
    assign p2_core=game_active?p2_unmasked:{PAD_W{1'b0}};
    assign pause_core=game_active && pause_unmasked;
endmodule
