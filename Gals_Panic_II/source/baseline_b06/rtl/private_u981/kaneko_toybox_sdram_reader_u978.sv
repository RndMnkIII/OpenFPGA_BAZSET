// PRIVATE U978 experiment. NOT integrated or timing/fit verified.
// Replaces the 64-KiB TOYBOX M10K read-only image with HPS index0 SDRAM.
// HPS loader identity maps byte 0x2910000 to SDRAM; original M10K
// returned the opposite byte lane within each 16-bit ioctl word.
// This bridge is 48MHz-side only: a verified 48->96 CDC, profile/epoch
// arbitration, and outstanding-beat drain are REQUIRED before top integration.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_sdram_reader_u978 #(
    parameter integer AW=25,
    parameter [AW:0] BASE_BYTE=26'h2910000
)(
    input wire clk,reset,rom_loaded,
    input wire req,input wire [15:0] addr,
    output reg ready=0,output reg [7:0] data=0,
    output reg s_req=0,output reg [AW:1] s_addr=0,
    input wire s_ack,input wire [63:0] s_data
);
    reg busy=0, served=0,cache_valid=0;
    reg [15:0] pending_addr=0,served_addr=0;
    reg [2:0] pending_lane=0;
    reg [AW:1] cache_addr=0;
    reg [63:0] cache_data=0;
    // MAME/TOYBOX word-swap: logical even reads physical odd, vice versa.
`ifdef U978_MUTANT_NO_LANE_SWAP
    wire [15:0] raw_offset=addr; // NEGATIVE CONTROL: deliberately wrong
`else
    wire [15:0] raw_offset=addr ^ 16'h0001;
`endif
    wire [AW:0] byte_addr=BASE_BYTE+{{(AW+1-16){1'b0}},raw_offset};
    wire [AW:1] burst_addr={byte_addr[AW:3],2'b00};
    wire [2:0] lane=byte_addr[2:0];
    always @(posedge clk) begin
        ready<=0;
        if(reset || !rom_loaded) begin
            busy<=0;served<=0;cache_valid<=0;
            s_req<=0;data<=0;
        end else if(busy) begin
            if(s_ack) begin
                s_req<=0;busy<=0;
                cache_addr<=s_addr;cache_data<=s_data;cache_valid<=1;
                if(req && addr==pending_addr) begin
                    data<=s_data[{pending_lane,3'b000}+:8];
                    ready<=1;served<=1;served_addr<=pending_addr;
                end
            end
        end else if(!req) begin
            served<=0;
        end else if((!served || addr!=served_addr) && !s_ack) begin
            if(cache_valid && cache_addr==burst_addr) begin
                data<=cache_data[{lane,3'b000}+:8];
                ready<=1;served<=1;served_addr<=addr;
            end else begin
                s_req<=1;s_addr<=burst_addr;pending_lane<=lane;
                pending_addr<=addr;busy<=1;
            end
        end
    end
endmodule
`default_nettype wire
