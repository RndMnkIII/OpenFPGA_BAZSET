// BONK-147: before releasing the real 68000, prove SDRAM read capture returns
// the exact 32 ROM bytes just downloaded by HPS. No graphics/CPU clock changes.
// Hardware capture phase is calibrated, not assumed from the edge-aligned model.
`timescale 1ns/1ps
`default_nettype none
module gp2_m1419_sdram_autotrain #(
    parameter integer AW = 25,
    parameter integer BURSTS = 4,
    parameter integer ACK_TIMEOUT = 4096,
    parameter bit USE_ADDR_TABLE = 1'b0
) (
    input wire clk,
    input wire rst,                  // asserted until full ROM download passes
    input wire start,
    input wire [64*BURSTS-1:0] expected,
    input wire [BURSTS*AW-1:0] probe_addrs, // only used when USE_ADDR_TABLE=1
    output logic rd_req,
    output logic [AW:1] rd_addr,
    input wire rd_ack,
    input wire [63:0] rd_data,
    output logic [1:0] capture_sel,
    output logic done,
    output logic failed,
    output logic [3:0] passing_phases
);
    localparam integer BW = (BURSTS<=2)?1:$clog2(BURSTS);
    typedef enum logic [2:0] {IDLE, SELECT_PHASE, SETTLE, ISSUE,
                              WAIT_ACK, DROP_REQ, FINALIZE, FINISHED} state_t;
    state_t state;
    logic [1:0] tap;
    logic [BW-1:0] burst;
    logic [3:0] settle_cycles;
    logic [12:0] wait_cycles;
    logic candidate_ok;
    wire [63:0] wanted = expected[64*burst +:64];

    always_ff @(posedge clk) begin
        if(rst) begin
            state<=IDLE;
            tap<=0;
            burst<=0;
            settle_cycles<=0;
            wait_cycles<=0;
            candidate_ok<=0;
            rd_req<=0;
            rd_addr<='0;
            capture_sel<=2'd2;
            done<=0;
            failed<=0;
            passing_phases<=0;
        end else case(state)
            IDLE: if(start) begin
                tap<=0;
                passing_phases<=0;
                state<=SELECT_PHASE;
            end
            SELECT_PHASE: begin
                capture_sel<=tap;
                burst<=0;
                candidate_ok<=1;
                settle_cycles<=0;
                state<=SETTLE;
            end
            SETTLE: begin
                if(settle_cycles==4'd7) state<=ISSUE;
                else settle_cycles<=settle_cycles+1'b1;
            end
            ISSUE: begin
                // A new probe must never consume an acknowledge belonging
                // to an older memory transaction.
                if(rd_ack) begin
                    rd_req<=0;failed<=1;passing_phases<=0;state<=FINISHED;
                end else begin
                    rd_req<=1'b1;
                    rd_addr <= USE_ADDR_TABLE ? probe_addrs[AW*burst+:AW] : AW'({burst,2'b00});
                    wait_cycles<=0;
                    state<=WAIT_ACK;
                end
            end
            WAIT_ACK: begin
                if(rd_ack) begin
                    if(rd_data!==wanted) candidate_ok<=0;
                    rd_req<=0;wait_cycles<=0;
                    state<=DROP_REQ;
                end else if(wait_cycles>=13'(ACK_TIMEOUT)) begin
                    // Timeout is a transport failure, not simply a bad tap.
                    // A delayed old ACK must not qualify the next probe.
                    candidate_ok<=0;rd_req<=0;failed<=1;passing_phases<=0;
                    state<=FINISHED;
                end else wait_cycles<=wait_cycles+1'b1;
            end
            DROP_REQ: if(!rd_ack) begin
                if(burst==BW'(BURSTS-1)) begin
                    if(candidate_ok) passing_phases[tap]<=1'b1;
                    if(tap==2'd3) state<=FINALIZE;
                    else begin tap<=tap+1'b1;state<=SELECT_PHASE;end
                end else begin burst<=burst+1'b1;state<=ISSUE;end
            end else if(wait_cycles>=13'(ACK_TIMEOUT))begin
                // Missing ACK falling edge previously hung calibration forever.
                rd_req<=0;failed<=1;passing_phases<=0;state<=FINISHED;
            end else wait_cycles<=wait_cycles+1'b1;
            FINALIZE: begin
                // Board's old CL+2 default first, then CL+3 (model), then
                // earlier settings. A single wrong burst invalidates a tap.
                if(passing_phases[2]) begin capture_sel<=2'd2;done<=1;end
                else if(passing_phases[3]) begin capture_sel<=2'd3;done<=1;end
                else if(passing_phases[0]) begin capture_sel<=2'd0;done<=1;end
                else if(passing_phases[1]) begin capture_sel<=2'd1;done<=1;end
                else failed<=1;
                state<=FINISHED;
            end
            FINISHED: begin rd_req<=0;end
            default: state<=IDLE;
        endcase
    end
endmodule
`default_nettype wire
