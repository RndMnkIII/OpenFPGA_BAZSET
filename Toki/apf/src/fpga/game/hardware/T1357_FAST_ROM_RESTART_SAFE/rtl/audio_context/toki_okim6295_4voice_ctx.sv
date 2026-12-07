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
module toki_okim6295_4voice_T985_ctx(input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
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
    assign sample_table_index=(!pending_sample_command&&command_write&&command[7]&&toki_step_en)?command[6:0]:pending_sample_id;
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
    toki_okim6295_adpcm_voice_T985_ctx v0(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

      .toki_step_en(toki_step_en),
      .clk_sys(clk_sys),.reset(reset),.sample_enable(sample_enable),
      .start(voice_launch[0]),.stop(voice_stop[0]),
      .start_byte_address(sample_start_latched),
      .end_byte_address(sample_end_latched),
      .rom_byte_address(voice_rom_addr0),.rom_data(voice_rom_data0),
      .playing(voice_busy[0]),.pcm_sample(pcm0),.sample_valid(valid0),
      .decoded_samples(),.step_index(),.signal(),.ignored_starts());
    toki_okim6295_adpcm_voice_T985_ctx v1(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

      .toki_step_en(toki_step_en),
      .clk_sys(clk_sys),.reset(reset),.sample_enable(sample_enable),
      .start(voice_launch[1]),.stop(voice_stop[1]),
      .start_byte_address(sample_start_latched),
      .end_byte_address(sample_end_latched),
      .rom_byte_address(voice_rom_addr1),.rom_data(voice_rom_data1),
      .playing(voice_busy[1]),.pcm_sample(pcm1),.sample_valid(valid1),
      .decoded_samples(),.step_index(),.signal(),.ignored_starts());
    toki_okim6295_adpcm_voice_T985_ctx v2(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

      .toki_step_en(toki_step_en),
      .clk_sys(clk_sys),.reset(reset),.sample_enable(sample_enable),
      .start(voice_launch[2]),.stop(voice_stop[2]),
      .start_byte_address(sample_start_latched),
      .end_byte_address(sample_end_latched),
      .rom_byte_address(voice_rom_addr2),.rom_data(voice_rom_data2),
      .playing(voice_busy[2]),.pcm_sample(pcm2),.sample_valid(valid2),
      .decoded_samples(),.step_index(),.signal(),.ignored_starts());
    toki_okim6295_adpcm_voice_T985_ctx v3(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

      .toki_step_en(toki_step_en),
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
    function automatic signed [21:0] attenuate_voice(
        input signed [15:0] pcm, input [5:0] level
    );
        reg signed [22:0] product;
        begin
            product = pcm * $signed({1'b0, level});
            attenuate_voice = ((product + (product < 0 ? 23'sd511 : 23'sd0)) >>> 9) <<< 4;
        end
    endfunction
    wire signed [21:0] amp0=(voice_busy[0]||valid_sample[0])?
         attenuate_voice(pcm0, gain[0]):22'sd0;
    wire signed [21:0] amp1=(voice_busy[1]||valid_sample[1])?
         attenuate_voice(pcm1, gain[1]):22'sd0;
    wire signed [21:0] amp2=(voice_busy[2]||valid_sample[2])?
         attenuate_voice(pcm2, gain[2]):22'sd0;
    wire signed [21:0] amp3=(voice_busy[3]||valid_sample[3])?
         attenuate_voice(pcm3, gain[3]):22'sd0;
    wire signed [23:0] expanded_amp0={{2{amp0[21]}},amp0};
    wire signed [23:0] expanded_amp1={{2{amp1[21]}},amp1};
    wire signed [23:0] expanded_amp2={{2{amp2[21]}},amp2};
    wire signed [23:0] expanded_amp3={{2{amp3[21]}},amp3};
    wire signed [23:0] sum24=expanded_amp0+expanded_amp1+
                              expanded_amp2+expanded_amp3;
    wire signed [15:0] clamped_pcm=(sum24>24'sd32767)?
        16'sd32767 : (sum24< -24'sd32768)? -16'sd32768:
        sum24[15:0];
    integer i;
    always @(posedge clk_sys)begin : ctx_save_block_6153
 logic [$bits(delayed_sample_enable)-1:0] ctx_saved_delayed_sample_enable;
 logic [5:0] ctx_saved_gain [0:3];
 logic [$bits(ignored_busy_starts)-1:0] ctx_saved_ignored_busy_starts;
 logic [$bits(mix_valid)-1:0] ctx_saved_mix_valid;
 logic [$bits(mixed_pcm16)-1:0] ctx_saved_mixed_pcm16;
 logic [$bits(pending_sample_command)-1:0] ctx_saved_pending_sample_command;
 logic [$bits(pending_sample_id)-1:0] ctx_saved_pending_sample_id;
 logic [$bits(rejected_invalid_commands)-1:0] ctx_saved_rejected_invalid_commands;
 logic [$bits(sample_end_latched)-1:0] ctx_saved_sample_end_latched;
 logic [$bits(sample_start_latched)-1:0] ctx_saved_sample_start_latched;
 logic [$bits(voice_launch)-1:0] ctx_saved_voice_launch;
 logic [$bits(voice_stop)-1:0] ctx_saved_voice_stop;
 if(context_capture&&!context_reset)begin
 ctx_saved_delayed_sample_enable <= delayed_sample_enable;
 ctx_saved_gain <= gain;
 ctx_saved_ignored_busy_starts <= ignored_busy_starts;
 ctx_saved_mix_valid <= mix_valid;
 ctx_saved_mixed_pcm16 <= mixed_pcm16;
 ctx_saved_pending_sample_command <= pending_sample_command;
 ctx_saved_pending_sample_id <= pending_sample_id;
 ctx_saved_rejected_invalid_commands <= rejected_invalid_commands;
 ctx_saved_sample_end_latched <= sample_end_latched;
 ctx_saved_sample_start_latched <= sample_start_latched;
 ctx_saved_voice_launch <= voice_launch;
 ctx_saved_voice_stop <= voice_stop;
 end else if(context_restore&&!context_reset)begin
 delayed_sample_enable <= ctx_saved_delayed_sample_enable;
 gain <= ctx_saved_gain;
 ignored_busy_starts <= ctx_saved_ignored_busy_starts;
 mix_valid <= ctx_saved_mix_valid;
 mixed_pcm16 <= ctx_saved_mixed_pcm16;
 pending_sample_command <= ctx_saved_pending_sample_command;
 pending_sample_id <= ctx_saved_pending_sample_id;
 rejected_invalid_commands <= ctx_saved_rejected_invalid_commands;
 sample_end_latched <= ctx_saved_sample_end_latched;
 sample_start_latched <= ctx_saved_sample_start_latched;
 voice_launch <= ctx_saved_voice_launch;
 voice_stop <= ctx_saved_voice_stop;
 end else begin
begin
        if(reset)begin
            pending_sample_command<=0;pending_sample_id<=0;
            sample_start_latched<=0;sample_end_latched<=0;
            voice_launch<=0;voice_stop<=0;
            for(i=0;i<4;i=i+1)gain[i]<=6'd0;
            delayed_sample_enable<=0;
            mixed_pcm16<=0;mix_valid<=0;
            ignored_busy_starts<=0;rejected_invalid_commands<=0;
        end else if(toki_step_en) begin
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
 end
end

endmodule
