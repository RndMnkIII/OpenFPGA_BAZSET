// Native APF stereo, 12.288 MHz audio_mclk / 256 = 48 kHz.
// One frame request; coherent sample snapshots from clk_sys, never independently sync L/R.
// reset_n is common async assertion (game/platform reset or audio PLL unlock).
module spacegun_pocket_audio (
    input wire clk_sys,
    input wire audio_mclk,
    input wire reset_n,
    input wire signed [15:0] pcm_l,
    input wire signed [15:0] pcm_r,
    output reg audio_lrck,
    output reg audio_dac
);
    (* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] sys_run;
    (* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] aud_run;
    always @(posedge clk_sys or negedge reset_n)
        if (!reset_n) sys_run <= 2'b00;
        else sys_run <= {sys_run[0], 1'b1};
    always @(negedge audio_mclk or negedge reset_n)
        if (!reset_n) aud_run <= 2'b00;
        else aud_run <= {aud_run[0], 1'b1};

    reg request;
    (* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] req_sync;
    reg ack;
    // Bundled data: held from ack until a later synchronized request.
    (* preserve, dont_retime *) reg [31:0] source_pair;
    always @(posedge clk_sys or negedge reset_n) begin
        if (!reset_n) begin
            req_sync <= 0;
            ack <= 0;
            source_pair <= 0;
        end else if (!sys_run[1]) begin
            req_sync <= 0;
            ack <= 0;
            source_pair <= 0;
        end else begin
            req_sync <= {req_sync[0],request};
            if (req_sync[1] != ack) begin
                source_pair <= {pcm_l,pcm_r};
                ack <= req_sync[1];
            end
        end
    end

    (* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] ack_sync;
    reg delivered;
    (* preserve, dont_retime *) reg [31:0] latest_pair;
    reg [31:0] frame_pair;
    reg [7:0] count;
    wire [4:0] bitnum = count[6:2];
    // Exactly the Toki P024 APF waveform: change data on falling MCLK,
    // every fourth MCLK. LRCK falls one bit BEFORE left MSB; rises
    // one bit BEFORE right MSB. Slots 0 and 17..31 are zero.
    // Audio bit clock is implicit (audio_mclk / 4) in APF.
    always @(negedge audio_mclk or negedge reset_n) begin
        if (!reset_n) begin
            ack_sync <= 0;
            request <= 0;
            delivered <= 0;
            latest_pair <= 0;
            frame_pair <= 0;
            count <= 0;
            audio_lrck <= 1;
            audio_dac <= 0;
        end else if (!aud_run[1]) begin
            ack_sync <= 0;
            request <= 0;
            delivered <= 0;
            latest_pair <= 0;
            frame_pair <= 0;
            count <= 0;
            audio_lrck <= 1;
            audio_dac <= 0;
        end else begin
            ack_sync <= {ack_sync[0], ack};
            if (ack_sync[1] != delivered) begin
                // The pair is stable for two receiving cycles before capture,
                // and remains stable until another request is seen.
                latest_pair <= source_pair;
                delivered <= ack_sync[1];
            end
            // Request close to the end of each frame, with 20 MCLK
            // cycles until the following frame capture. Do not issue
            // a new request until previous data has been safely delivered.
            if (count == 8'd239 && request == delivered)
                request <= ~request;
            count <= count + 1'b1;
            if (count[1:0] == 2'b11) begin
                audio_lrck <= count[7];
                if (count == 8'd3)
                    frame_pair <= latest_pair;
                if (bitnum >= 5'd1 && bitnum <= 5'd16) begin
                    // Left then right, with the slot padding leaving the shift held.
                    audio_dac <= frame_pair[31];
                    frame_pair <= {frame_pair[30:0],1'b0};
                end else
                    audio_dac <= 0;
            end
        end
    end
endmodule
