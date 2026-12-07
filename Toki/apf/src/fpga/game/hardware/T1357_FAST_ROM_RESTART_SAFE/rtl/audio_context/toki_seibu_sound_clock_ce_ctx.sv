// Copyright (c) 2026 BAZSET. Independent Toki sound fractional clocks.
// One 60MHz unified system/video clock. No PLL or asynchronous audio clock.
// MAME original PCB references: Z80 and YM3812 each 14,318,181/4 Hz,
// OKIM6295 input clock 12,000,000/12=1,000,000 Hz, PIN7 HIGH
// sample cadence input /132 = ~7575.758 samples per second.
// All outputs are single-system-cycle enables, not generated clock nets.
// Actual YM3812/OKI chip synthesis and mixer are NOT implemented.
module toki_seibu_sound_clock_ce_T985_ctx(input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
    input  wire clk_sys,
    input  wire reset,
    output reg  ce_z80,
    output wire ce_ym3812,
    output reg  ce_oki_input,
    output reg  ce_oki_sample
);
    // Z80/OPL2 at 14,318,181/240,000,000 of 60MHz sys.
    // The 28-bit accumulator is sufficient for states <240e6.
    // Phase is always <240e6. Precompute the rollover threshold, so
    // carry detection and the two candidate 28-bit updates operate in
    // parallel rather than add -> compare/subtract in series.
    localparam [27:0] SOUND_STEP=28'd14318181;
    localparam [27:0] SOUND_THRESHOLD=28'd225681819;
    reg [27:0] sound_fraction;
    wire sound_wrap=sound_fraction>=SOUND_THRESHOLD;
    wire [27:0] sound_next=sound_fraction+SOUND_STEP;
    wire [27:0] sound_rollover=sound_fraction-SOUND_THRESHOLD;
    assign ce_ym3812=ce_z80;
    reg [5:0] oki_div60;
    reg [7:0] oki_div132;
    always @(posedge clk_sys)begin : ctx_save_block_1420
 logic [$bits(ce_oki_input)-1:0] ctx_saved_ce_oki_input;
 logic [$bits(ce_oki_sample)-1:0] ctx_saved_ce_oki_sample;
 logic [$bits(ce_z80)-1:0] ctx_saved_ce_z80;
 logic [$bits(oki_div132)-1:0] ctx_saved_oki_div132;
 logic [$bits(oki_div60)-1:0] ctx_saved_oki_div60;
 logic [$bits(sound_fraction)-1:0] ctx_saved_sound_fraction;
 if(context_capture&&!context_reset)begin
 ctx_saved_ce_oki_input <= ce_oki_input;
 ctx_saved_ce_oki_sample <= ce_oki_sample;
 ctx_saved_ce_z80 <= ce_z80;
 ctx_saved_oki_div132 <= oki_div132;
 ctx_saved_oki_div60 <= oki_div60;
 ctx_saved_sound_fraction <= sound_fraction;
 end else if(context_restore&&!context_reset)begin
 ce_oki_input <= ctx_saved_ce_oki_input;
 ce_oki_sample <= ctx_saved_ce_oki_sample;
 ce_z80 <= ctx_saved_ce_z80;
 oki_div132 <= ctx_saved_oki_div132;
 oki_div60 <= ctx_saved_oki_div60;
 sound_fraction <= ctx_saved_sound_fraction;
 end else begin
begin
        if(reset)begin
            sound_fraction<=28'd0;
            ce_z80<=1'b0;
            oki_div60<=6'd0;
            oki_div132<=8'd0;
            ce_oki_input<=1'b0;
            ce_oki_sample<=1'b0;
        end else if(toki_step_en) begin
            ce_z80<=1'b0;
            if(sound_wrap)begin
                sound_fraction<=sound_rollover;
                ce_z80<=1'b1;
            end else sound_fraction<=sound_next;
            ce_oki_input<=1'b0;
            ce_oki_sample<=1'b0;
            if(oki_div60==6'd59)begin
                oki_div60<=6'd0;
                ce_oki_input<=1'b1;
                if(oki_div132==8'd131)begin
                    oki_div132<=8'd0;
                    ce_oki_sample<=1'b1;
                end else oki_div132<=oki_div132+8'd1;
            end else oki_div60<=oki_div60+6'd1;
        end
    end
 end
end

endmodule
