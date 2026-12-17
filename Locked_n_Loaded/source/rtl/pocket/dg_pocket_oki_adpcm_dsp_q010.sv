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
module toki_okim6295_adpcm_voice(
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
    // Q010: only one live address adder; stop after consuming
    // the low nibble at an inclusive latched end-byte address.
    // The public counters and byte address on the final nibble are unchanged.
    reg [17:0] byte_address;
    reg low_nibble;
    reg [17:0] last_byte_address;
    assign rom_byte_address=byte_address;
    wire [3:0] nibble=low_nibble ? rom_data[3:0] : rom_data[7:4];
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
    // S = 8H+L, exact OKI magnitude:
    // H*(1+2*b0+4*b1+8*b2) + b0*(L>>2)+b1*(L>>1)+b2*L.
    // One small DSP and four-bit residual replace three full-width adders.
    // Largest table entry is 1552; H<=194 and magnitude<=2910.
    (* multstyle="dsp" *) wire [11:0] magnitude_major=step_size[10:3]*{nibble[2:0],1'b1};
    wire [3:0] residual=(nibble[0]?{3'b0,step_size[2]}:4'd0)+
        (nibble[1]?{2'b0,step_size[2:1]}:4'd0)+
        (nibble[2]?{1'b0,step_size[2:0]}:4'd0);
    wire [11:0] magnitude12=magnitude_major+{8'b0,residual};
    wire [12:0] magnitude={1'b0,magnitude12};
    // Fold addition/subtraction into one signed carry-in addition.
    // The full reachable sum is -4958..4957, so 14 signed bits suffice.
    wire [13:0] delta_bits={2'b0,magnitude12}^{14{nibble[3]}};
    wire signed [13:0] sum_unclamped=$signed({{2{signal[11]}},signal})+
      $signed(delta_bits)+$signed({13'b0,nibble[3]});
    wire out_of_range=(sum_unclamped[13:11]!=3'b000&&sum_unclamped[13:11]!=3'b111);
    wire signed [11:0] next_signal=out_of_range?
      $signed({sum_unclamped[13],{11{!sum_unclamped[13]}}}):sum_unclamped[11:0];
    // The seven-bit addition wraps the subtract-one only at index zero.
    // Explicit underflow check preserves clamp behavior even for index>48.
    wire [3:0] index_increment={1'b0,nibble[1:0],1'b0}+4'd2;
    wire [6:0] index_sum={1'b0,step_index}+
      (nibble[2]?{3'b0,index_increment}:7'h7f);
    wire [5:0] next_index=(!nibble[2]&&step_index==0)?6'd0:
      (index_sum>7'd48)?6'd48:index_sum[5:0];
    always @(posedge clk_sys)begin
        if(reset)begin
            playing<=0;pcm_sample<=16'sd0;sample_valid<=0;
            decoded_samples<=0;step_index<=0;signal<=0;
            byte_address<=0;low_nibble<=0;last_byte_address<=0;
            ignored_starts<=0;
        end else begin
            sample_valid<=0;
            if(stop)begin
                playing<=0;
            end else if(start)begin
                if(playing) ignored_starts<=ignored_starts+16'd1;
                else if(start_byte_address<end_byte_address)begin
                    byte_address<=start_byte_address;
                    low_nibble<=0;
                    last_byte_address<=end_byte_address;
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
                low_nibble<=!low_nibble;
                if(low_nibble) byte_address<=byte_address+18'd1;
                decoded_samples<=decoded_samples+20'd1;
                if(low_nibble&&byte_address==last_byte_address) playing<=0;
            end
        end
    end
endmodule
