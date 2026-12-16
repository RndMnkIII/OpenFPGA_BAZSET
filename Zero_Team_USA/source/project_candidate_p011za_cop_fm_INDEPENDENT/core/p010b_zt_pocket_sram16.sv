`timescale 1ns/1ps
// Pocket 96 MHz asynchronous SRAM transport (generic word requests).
// Timing profile derived from BAZSET UPL P001 upl_sram_bank.sv and
// docs/SRAM_HARDWARE_TIMING.md (AS6C2016-55BIN: 55 ns access, 45 ns WE).
// New implementation: 16-bit words, lane masks, registered pin controls,
// explicit request/response retirement. No board or game content.
// Reset asserts asynchronously: pins become inactive; in-flight writes
// may be interrupted and contents MUST be treated as invalid by caller.
// Deassert reset synchronously. HOLD and turn-around are physical budgets,
// not exceptions to routed FPGA timing constraints.
module zt_pocket_sram16 #(
    parameter integer READ_CYCLES=8,
    parameter integer ISO_CYCLES=4,
    parameter integer SETUP_CYCLES=2,
    parameter integer WE_CYCLES=6,
    parameter integer HOLD_CYCLES=2,
    parameter integer DEAD_CYCLES=2
)(
    input wire clk, reset,
    input wire req_valid,
    output wire req_ready,
    input wire req_write,
    input wire [16:0] req_addr,
    input wire [15:0] req_wdata,
    input wire [1:0] req_be,
    output wire resp_valid,
    input wire resp_ready,
    output reg resp_write,
    output reg resp_error,
    output reg [15:0] resp_rdata,
    output wire [16:0] sram_a,
    inout wire [15:0] sram_dq,
    output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
    localparam [3:0] IDLE=0, READ_ACTIVE=1, READ_HOLD=2,
                     WRITE_ISO=3, WRITE_SETUP=4, WRITE_ACTIVE=5,
                     WRITE_HOLD=6, WRITE_DEAD=7, RESPONSE=8;
    reg [3:0] state=IDLE;
    reg [7:0] ticks=0;
    reg [16:0] address_q=0;
    reg [15:0] data_q=0;
    reg [1:0] lanes_q=0;
    reg oe_n_q=1, we_n_q=1, ub_n_q=1, lb_n_q=1, drive_q=0;
    // Pin input register: no reset, mux, clock-enable or consumer except
    // the existing READ_HOLD stage. Samples at original A+READ_CYCLES;
    // values outside active read are unqualified, never published.
    reg [15:0] dq_capture;
    always @(posedge clk) dq_capture <= sram_dq;

    assign req_ready=(state==IDLE) && !reset;
    assign resp_valid=(state==RESPONSE) && !reset;
    assign sram_a=address_q;
    assign sram_dq=drive_q ? data_q : 16'hzzzz;
    assign sram_oe_n=oe_n_q;
    assign sram_we_n=we_n_q;
    assign sram_ub_n=ub_n_q;
    assign sram_lb_n=lb_n_q;

`ifndef SYNTHESIS
    initial begin
        if(READ_CYCLES<1 || READ_CYCLES>255 || ISO_CYCLES<1 || ISO_CYCLES>255 ||
           SETUP_CYCLES<1 || SETUP_CYCLES>255 || WE_CYCLES<1 || WE_CYCLES>255 ||
           HOLD_CYCLES<1 || HOLD_CYCLES>255 || DEAD_CYCLES<1 || DEAD_CYCLES>255)
            $fatal(1,"Unsupported SRAM transport cycle parameter");
    end
`endif

    always @(posedge clk or posedge reset) begin
        if(reset) begin
            state<=IDLE; ticks<=0; address_q<=0; data_q<=0; lanes_q<=0;
            oe_n_q<=1; we_n_q<=1; ub_n_q<=1; lb_n_q<=1; drive_q<=0;
            resp_write<=0; resp_error<=0; resp_rdata<=0;
        end else begin
            case(state)
                IDLE: if(req_valid) begin
                    address_q<=req_addr; data_q<=req_wdata; lanes_q<=req_be;
                    resp_write<=req_write; resp_error<=0; resp_rdata<=0;
                    if(req_write) begin
                        if(req_be==0) begin
                            resp_error<=1; state<=RESPONSE;
                        end else begin
                            // Isolate prior memory output before enabling FPGA DQ.
                            ticks<=8'(ISO_CYCLES); state<=WRITE_ISO;
                        end
                    end else begin
                        // Address, OE and both lane controls launch at this edge.
                        oe_n_q<=0; ub_n_q<=0; lb_n_q<=0;
                        ticks<=8'(READ_CYCLES); state<=READ_ACTIVE;
                    end
                end
                READ_ACTIVE: if(ticks==1) begin
                    // Exactly READ_CYCLES complete clock periods after address launch.
                    state<=READ_HOLD;
                end else ticks<=ticks-1'b1;
                READ_HOLD: begin
                    // Publish the pin-register sample at the original response edge.
                    resp_rdata<=dq_capture;
                    // Keep address/control stable for one additional clock after capture.
                    oe_n_q<=1; ub_n_q<=1; lb_n_q<=1;
                    state<=RESPONSE;
                end
                WRITE_ISO: if(ticks==1) begin
                    drive_q<=1; lb_n_q<=!lanes_q[0]; ub_n_q<=!lanes_q[1];
                    ticks<=8'(SETUP_CYCLES); state<=WRITE_SETUP;
                end else ticks<=ticks-1'b1;
                WRITE_SETUP: if(ticks==1) begin
                    we_n_q<=0; ticks<=8'(WE_CYCLES); state<=WRITE_ACTIVE;
                end else ticks<=ticks-1'b1;
                WRITE_ACTIVE: if(ticks==1) begin
                    we_n_q<=1; ticks<=8'(HOLD_CYCLES); state<=WRITE_HOLD;
                end else ticks<=ticks-1'b1;
                WRITE_HOLD: if(ticks==1) begin
                    drive_q<=0; ub_n_q<=1; lb_n_q<=1;
                    ticks<=8'(DEAD_CYCLES); state<=WRITE_DEAD;
                end else ticks<=ticks-1'b1;
                WRITE_DEAD: if(ticks==1) begin
                    // No successful response before write pulse + hold + turn-around retire.
                    state<=RESPONSE;
                end else ticks<=ticks-1'b1;
                RESPONSE: if(resp_ready) state<=IDLE;
                default: begin
                    state<=IDLE; oe_n_q<=1; we_n_q<=1;
                    ub_n_q<=1; lb_n_q<=1; drive_q<=0;
                end
            endcase
        end
    end
endmodule
