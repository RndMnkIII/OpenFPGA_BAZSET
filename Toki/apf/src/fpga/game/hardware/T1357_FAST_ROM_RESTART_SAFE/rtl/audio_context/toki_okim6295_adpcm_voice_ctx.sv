// Copyright (c) 2026 BAZSET. Independent original OKIM6295 ADPCM VOICE.
// T022 source-only single-voice candidate, algorithm from original
// OKI MSM6295 nibble specification (MAME0.289 BSD-3 behavioural oracle
// used as secondary technical cross-check). NO Jotego/JTFRAME HDL.
// Toki original World 9.m1 sample ROM 128KiB, per-voice 4-bit ADPCM.
// Caller supplies sample start/end (24-bit table entries masked18bit),
// chip sample_enable from 1MHz /132 PIN7-high (=7575.76 Hz).
// Combinational ROM read is a TESTBENCH/BRAM candidate; FPGA SDRAM
// bus must supply tagged one-cycle response before production use.
// Output PCM is sign 12bit *16 into signed16, held until next tick.
// Sound command byte parser, 4voice mix, YM3812, analog filtering,
// SDL/HDMI/audio transport still missing. NOT yet game sound parity.
module toki_okim6295_adpcm_voice_T985_ctx(input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
    input wire clk_sys,reset,
    input wire sample_enable,
    input wire start,
    input wire stop,
    input wire [17:0] start_byte_address,end_byte_address,
    output wire [17:0] rom_byte_address,
    input wire [7:0] rom_data,
    output reg playing,
    output reg signed [15:0] pcm_sample,
    output reg sample_valid,
    output reg [19:0] decoded_samples,
    output reg [5:0] step_index,
    output reg signed [11:0] signal,
    output reg [15:0] ignored_starts
);
    reg [17:0] sample_start;
    reg [19:0] nibble_pos;
    reg [19:0] nibble_total;
    assign rom_byte_address=sample_start+nibble_pos[18:1];
    wire [3:0] nibble=nibble_pos[0] ? rom_data[3:0] : rom_data[7:4];
    reg [11:0] step_size;
    always @* begin
        case(step_index)
            6'd0: step_size=12'd16;
            6'd1: step_size=12'd17;
            6'd2: step_size=12'd19;
            6'd3: step_size=12'd21;
            6'd4: step_size=12'd23;
            6'd5: step_size=12'd25;
            6'd6: step_size=12'd28;
            6'd7: step_size=12'd31;
            6'd8: step_size=12'd34;
            6'd9: step_size=12'd37;
            6'd10: step_size=12'd41;
            6'd11: step_size=12'd45;
            6'd12: step_size=12'd50;
            6'd13: step_size=12'd55;
            6'd14: step_size=12'd60;
            6'd15: step_size=12'd66;
            6'd16: step_size=12'd73;
            6'd17: step_size=12'd80;
            6'd18: step_size=12'd88;
            6'd19: step_size=12'd97;
            6'd20: step_size=12'd107;
            6'd21: step_size=12'd118;
            6'd22: step_size=12'd130;
            6'd23: step_size=12'd143;
            6'd24: step_size=12'd157;
            6'd25: step_size=12'd173;
            6'd26: step_size=12'd190;
            6'd27: step_size=12'd209;
            6'd28: step_size=12'd230;
            6'd29: step_size=12'd253;
            6'd30: step_size=12'd279;
            6'd31: step_size=12'd307;
            6'd32: step_size=12'd337;
            6'd33: step_size=12'd371;
            6'd34: step_size=12'd408;
            6'd35: step_size=12'd449;
            6'd36: step_size=12'd494;
            6'd37: step_size=12'd544;
            6'd38: step_size=12'd598;
            6'd39: step_size=12'd658;
            6'd40: step_size=12'd724;
            6'd41: step_size=12'd796;
            6'd42: step_size=12'd876;
            6'd43: step_size=12'd963;
            6'd44: step_size=12'd1060;
            6'd45: step_size=12'd1166;
            6'd46: step_size=12'd1282;
            6'd47: step_size=12'd1411;
            6'd48: step_size=12'd1552;
            default: step_size=12'd16;
        endcase
    end
    wire [12:0] magnitude={1'b0,step_size>>3}
         +(nibble[0] ? {1'b0,(step_size>>2)} : 13'd0)
         +(nibble[1] ? {1'b0,(step_size>>1)} : 13'd0)
         +(nibble[2] ? {1'b0,step_size} : 13'd0);
    wire signed [14:0] delta_signed=nibble[3] ?
       -$signed({2'b00,magnitude}):$signed({2'b00,magnitude});
    wire signed [14:0] sum_unclamped=$signed({{3{signal[11]}},signal})+delta_signed;
    wire signed [11:0] next_signal=(sum_unclamped>15'sd2047)?
        12'sd2047 : (sum_unclamped< -15'sd2048)? -12'sd2048 :
        sum_unclamped[11:0];
    wire signed [7:0] shift_index=
        (!nibble[2]) ? -8'sd1 :
        (nibble[1:0]==2'b00)? 8'sd2 :
        (nibble[1:0]==2'b01)? 8'sd4 :
        (nibble[1:0]==2'b10)? 8'sd6 : 8'sd8;
    wire signed [8:0] unclamped_index=$signed({3'd0,step_index})+
                                                  $signed(shift_index);
    wire [5:0] next_index=(unclamped_index<9'sd0)?6'd0:
                        (unclamped_index>9'sd48)?6'd48:
                        unclamped_index[5:0];
    always @(posedge clk_sys)begin : ctx_save_block_4598
 logic [$bits(decoded_samples)-1:0] ctx_saved_decoded_samples;
 logic [$bits(ignored_starts)-1:0] ctx_saved_ignored_starts;
 logic [$bits(nibble_pos)-1:0] ctx_saved_nibble_pos;
 logic [$bits(nibble_total)-1:0] ctx_saved_nibble_total;
 logic [$bits(pcm_sample)-1:0] ctx_saved_pcm_sample;
 logic [$bits(playing)-1:0] ctx_saved_playing;
 logic [$bits(sample_start)-1:0] ctx_saved_sample_start;
 logic [$bits(sample_valid)-1:0] ctx_saved_sample_valid;
 logic [$bits(signal)-1:0] ctx_saved_signal;
 logic [$bits(step_index)-1:0] ctx_saved_step_index;
 if(context_capture&&!context_reset)begin
 ctx_saved_decoded_samples <= decoded_samples;
 ctx_saved_ignored_starts <= ignored_starts;
 ctx_saved_nibble_pos <= nibble_pos;
 ctx_saved_nibble_total <= nibble_total;
 ctx_saved_pcm_sample <= pcm_sample;
 ctx_saved_playing <= playing;
 ctx_saved_sample_start <= sample_start;
 ctx_saved_sample_valid <= sample_valid;
 ctx_saved_signal <= signal;
 ctx_saved_step_index <= step_index;
 end else if(context_restore&&!context_reset)begin
 decoded_samples <= ctx_saved_decoded_samples;
 ignored_starts <= ctx_saved_ignored_starts;
 nibble_pos <= ctx_saved_nibble_pos;
 nibble_total <= ctx_saved_nibble_total;
 pcm_sample <= ctx_saved_pcm_sample;
 playing <= ctx_saved_playing;
 sample_start <= ctx_saved_sample_start;
 sample_valid <= ctx_saved_sample_valid;
 signal <= ctx_saved_signal;
 step_index <= ctx_saved_step_index;
 end else begin
begin
        if(reset)begin
            playing<=0;pcm_sample<=16'sd0;sample_valid<=0;
            decoded_samples<=0;step_index<=0;signal<=0;
            sample_start<=0;nibble_pos<=0;nibble_total<=0;
            ignored_starts<=0;
        end else if(toki_step_en) begin
            sample_valid<=0;
            if(stop)begin
                playing<=0;
            end else if(start)begin
                if(playing) ignored_starts<=ignored_starts+16'd1;
                else if(start_byte_address<end_byte_address)begin
                    sample_start<=start_byte_address;
                    nibble_pos<=0;
                    nibble_total<=({2'b0,end_byte_address}-{2'b0,start_byte_address}+20'd1)<<1;
                    playing<=1;
                    signal<=0;
                    step_index<=0;
                    pcm_sample<=0;
                    decoded_samples<=0;
                end
            end else if(sample_enable && playing)begin
                signal<=next_signal;
                step_index<=next_index;
                pcm_sample<={next_signal,4'b0000};
                sample_valid<=1;
                nibble_pos<=nibble_pos+20'd1;
                decoded_samples<=decoded_samples+20'd1;
                if(nibble_pos+20'd1>=nibble_total) playing<=0;
            end
        end
    end
 end
end

endmodule
