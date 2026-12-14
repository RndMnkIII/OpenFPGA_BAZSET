/* SPDX-FileCopyrightText: 2026 Jose Tejada Gomez
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Date: 1-5-2022 */

// M77 uses the same Irem M72 sample DAC mechanism as Vigilante.
// Kickle-specific sound-register and waveform comparison is still pending.
module jtkick_pcm(
    input             rst,
                      clk,

    input             hi_cs, lo_cs, cnt_up,
    input     [ 7:0]  din,

    output            rom_cs,
    output reg [15:0] rom_addr,
    input      [ 7:0] rom_data,
    input             rom_ok,    

    output reg signed [7:0] snd
);

localparam [7:0] SAMPLE_DONE=0;

reg cntup_l;

assign rom_cs = 1;

function signed [7:0] filter_clip_at_end(input [7:0]sample); begin
    reg signed [7:0] pcm_signed;
    reg is_sample_end;

    pcm_signed         = 8'h80 - sample;
    is_sample_end      = sample==SAMPLE_DONE;
    filter_clip_at_end = is_sample_end ? 8'h0 : pcm_signed;
end endfunction

// MAME m72_audio_device::sample_w(data): the CPU output byte at port 82
// clocks the actual DAC and increments the sample ROM address. Writing
// address ports 80/81 must not emit a DAC sample (M77 Rev 2.21 software).
// Keep the earlier 8bit signed/polarity conversion pending PCB confirmation.
always @(posedge clk) begin
    if( rst ) begin
        rom_addr <= 16'd0;
        cntup_l  <= 1'b0;
        snd      <= 8'sd0;
    end else begin
        cntup_l <= cnt_up;
        if( hi_cs ) rom_addr[15:8] <= din;
        if( lo_cs ) rom_addr[7:0]  <= din;
        if( cnt_up && !cntup_l ) begin
            rom_addr <= rom_addr + 16'd1;
            snd      <= filter_clip_at_end(din);
        end
    end
end

endmodule