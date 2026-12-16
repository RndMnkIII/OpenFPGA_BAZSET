// Copyright (c) 2026 BAZSET. Original Toki World OKIM6295 four-voice
// command + ADPCM source-only candidate. All 4 voice decoders use new
// independent toki_okim6295_adpcm_voice.sv; NO Jotego/JTFRAME HDL.
// Original command protocol:
//  0x80|ID followed by [voice_mask_high_nibble][volume_low_nibble];
//  stop command has voice select in bits6:3. Read status=F0|busy bits.
//  Gain table is nominal -3dB/step values normalized to 0x20.
//  Sample table start/end come from original 9.m1 at 8*ID in 24bit
//  big-endian pairs (masked to 18 bits); lookup must be supplied by
//  an ORIGINAL ROM table cache, NOT hard-coded proprietary bytes.
//  Four simultaneous ZERO-WAIT sample ROM byte reads for unit test:
//  production MiSTer must provide scheduled shared ROM/SDRAM cache
//  with explicit acknowledgement before claiming 7.575kHz deadlines.
//  YM3812 FM/analog mix and audio stream resampling still NOT present.
module toki_okim6295_4voice(
    input wire clk_sys,reset,
    input wire sample_enable,
    input wire command_write,
    input wire [7:0] command,
    output wire [6:0] sample_table_index,
    input wire [17:0] sample_table_start,sample_table_end,
    output wire [17:0] voice_rom_addr0,voice_rom_addr1,
                        voice_rom_addr2,voice_rom_addr3,
    input wire [7:0] voice_rom_data0,voice_rom_data1,
                     voice_rom_data2,voice_rom_data3,
    output wire [7:0] status,
    output reg signed [15:0] mixed_pcm16,
    output reg mix_valid,
    output wire [3:0] voice_busy,
    output reg [15:0] ignored_busy_starts,
    output reg [15:0] rejected_invalid_commands
);
    reg pending_sample_command;
    reg [6:0] pending_sample_id;
    assign sample_table_index=pending_sample_id;
    reg [17:0] sample_start_latched,sample_end_latched;
    reg [3:0] voice_launch,voice_stop;
    reg [5:0] gain [0:3];
    wire signed [15:0] pcm0,pcm1,pcm2,pcm3;
    wire valid0,valid1,valid2,valid3;
    reg delayed_sample_enable;
    wire [3:0] valid_sample={valid3,valid2,valid1,valid0};
    assign status={4'hf,voice_busy};
    // Explicit scalar ports avoid accidental extra ROM read lanes in
    // synthesis. Each port is still a zero-wait candidate.
    toki_okim6295_adpcm_voice v0(
      .clk_sys(clk_sys),.reset(reset),.sample_enable(sample_enable),
      .start(voice_launch[0]),.stop(voice_stop[0]),
      .start_byte_address(sample_start_latched),
      .end_byte_address(sample_end_latched),
      .rom_byte_address(voice_rom_addr0),.rom_data(voice_rom_data0),
      .playing(voice_busy[0]),.pcm_sample(pcm0),.sample_valid(valid0),
      .decoded_samples(),.step_index(),.signal(),.ignored_starts());
    toki_okim6295_adpcm_voice v1(
      .clk_sys(clk_sys),.reset(reset),.sample_enable(sample_enable),
      .start(voice_launch[1]),.stop(voice_stop[1]),
      .start_byte_address(sample_start_latched),
      .end_byte_address(sample_end_latched),
      .rom_byte_address(voice_rom_addr1),.rom_data(voice_rom_data1),
      .playing(voice_busy[1]),.pcm_sample(pcm1),.sample_valid(valid1),
      .decoded_samples(),.step_index(),.signal(),.ignored_starts());
    toki_okim6295_adpcm_voice v2(
      .clk_sys(clk_sys),.reset(reset),.sample_enable(sample_enable),
      .start(voice_launch[2]),.stop(voice_stop[2]),
      .start_byte_address(sample_start_latched),
      .end_byte_address(sample_end_latched),
      .rom_byte_address(voice_rom_addr2),.rom_data(voice_rom_data2),
      .playing(voice_busy[2]),.pcm_sample(pcm2),.sample_valid(valid2),
      .decoded_samples(),.step_index(),.signal(),.ignored_starts());
    toki_okim6295_adpcm_voice v3(
      .clk_sys(clk_sys),.reset(reset),.sample_enable(sample_enable),
      .start(voice_launch[3]),.stop(voice_stop[3]),
      .start_byte_address(sample_start_latched),
      .end_byte_address(sample_end_latched),
      .rom_byte_address(voice_rom_addr3),.rom_data(voice_rom_data3),
      .playing(voice_busy[3]),.pcm_sample(pcm3),.sample_valid(valid3),
      .decoded_samples(),.step_index(),.signal(),.ignored_starts());
    function automatic [5:0] volume_gain(input [3:0] vol);
    begin
        case(vol)
          4'd0:volume_gain=6'd32; // original volume0 is unity gain 32/32
          4'd1:volume_gain=6'd22;
          4'd2:volume_gain=6'd16;
          4'd3:volume_gain=6'd11;
          4'd4:volume_gain=6'd8;
          4'd5:volume_gain=6'd6;
          4'd6:volume_gain=6'd4;
          4'd7:volume_gain=6'd3;
          4'd8:volume_gain=6'd2;
          default:volume_gain=6'd0;
        endcase
    end
    endfunction
    // MAME's integer stream contribution truncates the attenuated 12-bit
    // signal toward zero before it is expanded to the 16-bit output scale.
    // ADPCM PCM always has four zero fractional bits. Gain is 0..32.
    // Work at native 12-bit precision and restore the output scale once.
    function automatic signed [11:0] attenuate_voice(
        input signed [15:0] pcm, input [5:0] level
    );
        reg signed [16:0] product;
        reg signed [11:0] quotient;
        begin
            product = $signed(pcm[15:4]) * $signed({1'b0,level});
            quotient = $signed(product[16:5]);
            // Arithmetic shift rounds down; compensate only when negative
            // and fractional bits are nonzero, yielding truncation to zero.
            attenuate_voice = quotient + $signed({11'b0,(product[16] && (|product[4:0]))});
        end
    endfunction
    wire signed [11:0] amp0=(voice_busy[0]||valid_sample[0])?
         attenuate_voice(pcm0,gain[0]):12'sd0;
    wire signed [11:0] amp1=(voice_busy[1]||valid_sample[1])?
         attenuate_voice(pcm1,gain[1]):12'sd0;
    wire signed [11:0] amp2=(voice_busy[2]||valid_sample[2])?
         attenuate_voice(pcm2,gain[2]):12'sd0;
    wire signed [11:0] amp3=(voice_busy[3]||valid_sample[3])?
         attenuate_voice(pcm3,gain[3]):12'sd0;
    wire signed [13:0] sum14={{2{amp0[11]}},amp0}+{{2{amp1[11]}},amp1}+
                             {{2{amp2[11]}},amp2}+{{2{amp3[11]}},amp3};
    wire signed [15:0] clamped_pcm=(sum14>14'sd2047)?
        16'sd32767 : (sum14< -14'sd2048)? -16'sd32768:
        {sum14[11:0],4'b0};
    integer i;
    always @(posedge clk_sys)begin
        if(reset)begin
            pending_sample_command<=0;pending_sample_id<=0;
            sample_start_latched<=0;sample_end_latched<=0;
            voice_launch<=0;voice_stop<=0;
            for(i=0;i<4;i=i+1)gain[i]<=6'd0;
            delayed_sample_enable<=0;
            mixed_pcm16<=0;mix_valid<=0;
            ignored_busy_starts<=0;rejected_invalid_commands<=0;
        end else begin
            voice_launch<=0;
            voice_stop<=0;
            delayed_sample_enable<=sample_enable;
            mix_valid<=0;
            if(delayed_sample_enable)begin
                mixed_pcm16<=clamped_pcm;
                mix_valid<=1;
            end
            if(command_write)begin
                if(pending_sample_command)begin
                    pending_sample_command<=0;
                    for(i=0;i<4;i=i+1)begin
                        if(command[4+i])begin
                            if(!voice_busy[i])begin
                                voice_launch[i]<=1;
                                gain[i]<=volume_gain(command[3:0]);
                            end else ignored_busy_starts<=ignored_busy_starts+1;
                        end
                    end
                    if(command[7:4]==4'd0)
                        rejected_invalid_commands<=rejected_invalid_commands+1;
                    sample_start_latched<=sample_table_start;
                    sample_end_latched<=sample_table_end;
                end else if(command[7])begin
                    pending_sample_command<=1;
                    pending_sample_id<=command[6:0];
                end else begin
                    for(i=0;i<4;i=i+1)
                        if(command[3+i])voice_stop[i]<=1;
                end
            end
        end
    end
endmodule
