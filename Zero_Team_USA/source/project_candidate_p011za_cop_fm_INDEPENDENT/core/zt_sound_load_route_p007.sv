// SPDX-License-Identifier: GPL-3.0-or-later
// P005 optional one-word router between P004 loader and native ROM bridge.
// AUDIO range goes exclusively to dedicated SRAM; other addresses preserve
// native bridge handling (including ignored padding). Sound completion is
// tied to physical SRAM write retirement, not acceptance. No game data.
// FIRST_ADDRESS defaults to 0 for production; a nonzero start is solely for
// isolated synthetic aperture tests with an externally rebased stream.
module zt_p005_sound_load_route #(
    parameter [26:0] FIRST_ADDRESS=27'd0,
    parameter integer TOTAL_WORDS=0 // exact qualified image length; 0 blocks admission
)(
    input wire clk,epoch_reset,
    input wire admitted_begin,word_wr,loader_asset_valid,loader_fault,
    input wire [26:0] word_address,
    input wire [15:0] word_data,
    input wire native_wait_raw,native_busy_raw,
    output wire native_word_wr,download_wait,download_busy,
    output wire sound_begin,sound_load_valid,
    output wire [26:0] sound_load_addr,
    output wire [15:0] sound_load_data,
    input wire sound_load_ready,sound_load_retired,sound_online,sound_fatal,
    output wire asset_qualified,route_fault
);
    localparam [27:0] END_EXCLUSIVE={1'b0,FIRST_ADDRESS}+(28'(TOTAL_WORDS)<<1);
    localparam [26:0] LAST_ADDRESS=FIRST_ADDRESS+27'(2*(TOTAL_WORDS-1));
    localparam CONFIG_OK=TOTAL_WORDS>0 && TOTAL_WORDS<=67108864 && !FIRST_ADDRESS[0] && END_EXCLUSIVE<=28'h8000000;
    reg began=0,pending=0,issued=0,sticky=0,final_seen=0;
    reg [25:0] expected_word=FIRST_ADDRESS[26:1];
    wire [26:0] expected_addr={expected_word,FIRST_ADDRESS[0]};
    reg [26:0] saved_addr=0;
    reg [15:0] saved_word=0;
    wire audio_region=word_address>=27'h560000 && word_address<27'h570000;
    wire valid_word=began && !pending && !final_seen &&
                    word_address==expected_addr && !word_address[0];
    assign route_fault=sticky||loader_fault||sound_fatal;
    wire allow=!epoch_reset&&!route_fault;
    assign sound_begin=admitted_begin&&!began&&!word_wr&&allow&&CONFIG_OK;
    assign native_word_wr=word_wr&&valid_word&&!audio_region&&allow;
    assign sound_load_valid=pending&&!issued&&allow;
    assign sound_load_addr=saved_addr;
    assign sound_load_data=saved_word;
    // Raw native wait/busy already include native_word_wr. Sound pulses are
    // withheld until their physical response, even during SRAM backpressure.
    // Never gate native_word_wr using raw native wait (combinational loop).
    assign download_wait=epoch_reset||route_fault||word_wr||pending||native_wait_raw;
    assign download_busy=epoch_reset||route_fault||word_wr||pending||native_busy_raw;
    assign asset_qualified=began && final_seen && loader_asset_valid && sound_online && !pending && allow;

    always @(posedge clk or posedge epoch_reset) begin
        if(epoch_reset) begin
            began<=0;pending<=0;issued<=0;sticky<=0;final_seen<=0;
            expected_word<=FIRST_ADDRESS[26:1];saved_addr<=0;saved_word<=0;
        end else if(!sticky) begin
            if((admitted_begin&&!sound_begin) ||
               (word_wr&&(!valid_word||admitted_begin)) ||
               (loader_asset_valid&&(!sound_online||!final_seen)) ||
               (sound_load_retired&&(!pending||!issued))) sticky<=1;
            else begin
                if(sound_begin) began<=1;
                if(word_wr&&valid_word&&allow) begin
                    if(expected_addr==LAST_ADDRESS) final_seen<=1;
                    else expected_word<=expected_word+26'd1;
                    if(audio_region) begin
                        saved_addr<=word_address;saved_word<=word_data;
                        pending<=1;issued<=0;
                    end
                end
                if(sound_load_valid&&sound_load_ready) issued<=1;
                if(sound_load_retired&&pending&&issued) begin
                    pending<=0;issued<=0;
                end
            end
        end
    end
endmodule
