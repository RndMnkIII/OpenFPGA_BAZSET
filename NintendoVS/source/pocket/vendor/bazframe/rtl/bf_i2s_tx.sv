// Original stereo I2S formatter for an externally clocked 16-bit PCM source.
// Reference interface: https://www.analogue.co/developer/docs/openfpga/bus-communication#audio
// mclk must be a real, continuously supplied clock at 256 * sample rate
// (12.288 MHz for the documented Pocket 48 kHz interface). The internal
// phase counter uses no generated clock: debug_sclk is only a divider output,
// with serial data/LRCK updated at its falling edge. Receiver samples the
// rising edge: 32 SCLK per LRCK half-period, LRCK=0 left, 1 right. MSB is one
// SCLK after each LRCK transition, 16 signed PCM bits MSB first then zero
// padding. No MCLK PLL, rate conversion, CDC or physical I/O is implied.
//
// sample_valid, pcm_l/r synchronous to mclk and obey ready/valid. One complete
// pair is accepted on the exact frame boundary (sample_ready pulse); if
// missing, transmit both channels zero for that entire frame and latch
// underrun; sample_missed pulses for one MCLK so a caller can mask expected
// boot-silence underflow in its own diagnostics. No stale samples or channel mixing. A source in another clock
// domain or at another rate needs a qualified upstream buffer/resampler.
// Synchronous reset keeps serial outputs idle, resets phase and diagnostics.
module bf_i2s_tx(
    input wire mclk,rst,sample_valid,
    input wire signed [15:0] pcm_l,pcm_r,
    output wire sample_ready,
    output reg aud_dac,aud_lrck,
    output wire debug_sclk,
    output reg underrun,sample_missed
);
    reg [7:0] phase;
    reg [15:0] left_shift,right_shift;
    // Slot number that begins on the next falling SCLK edge.
    wire [5:0] next_slot=phase[7:2]+6'd1;
    assign debug_sclk=phase[1];
    assign sample_ready=!rst && phase==8'hff;
    always @(posedge mclk) begin
        if(rst) begin
            phase<=8'hff;
            left_shift<=0;right_shift<=0;
            aud_dac<=0;aud_lrck<=1;underrun<=0;sample_missed<=0;
        end else begin
            phase<=phase+1'b1;
            sample_missed<=0;
            if(phase[1:0]==2'b11) begin
                // Change metadata and data only on the falling edge.
                aud_lrck<=next_slot[5];
                aud_dac<=0;
                if(next_slot==0) begin
                    // LRCK low starts with one I2S delay bit. Snapshot both
                    // channels now, even if upstream changes next cycle.
                    if(sample_valid) begin
                        left_shift<=pcm_l;right_shift<=pcm_r;
                    end else begin
                        left_shift<=0;right_shift<=0;underrun<=1;sample_missed<=1;
                    end
                end else if(next_slot>=1 && next_slot<=16) begin
                    aud_dac<=left_shift[15];
                    left_shift<={left_shift[14:0],1'b0};
                end else if(next_slot>=33 && next_slot<=48) begin
                    aud_dac<=right_shift[15];
                    right_shift<={right_shift[14:0],1'b0};
                end
            end
        end
    end
endmodule
