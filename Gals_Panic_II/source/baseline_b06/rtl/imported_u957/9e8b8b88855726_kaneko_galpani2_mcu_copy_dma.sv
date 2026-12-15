// SPDX-License-Identifier: GPL-3.0-only
// Gals Panic II partial MCU byte-copy engine.
// MAME galpani2_mcu_nmi1: command 0x02 copies from RAM2 to RAM1,
// command 0x0a copies RAM1 to RAM2. All other commands are NOT EMULATED.
// This is a verified standalone DMA primitive; no invented success for
// Gals Panic II's still-unknown image/protection MCU commands.
module kaneko_galpani2_mcu_copy_dma(
    input wire        clk,
    input wire        reset,
    input wire        start,
    input wire [7:0]  command,
    input wire [15:0] source_addr,
    input wire [15:0] destination_addr,
    input wire [15:0] byte_count,
    output wire      ram1_req,
    output wire      ram1_we,
    output wire [15:0] ram1_addr,
    output wire [7:0]  ram1_wdata,
    input wire [7:0]   ram1_rdata,
    input wire         ram1_ack,
    output wire      ram2_req,
    output wire      ram2_we,
    output wire [15:0] ram2_addr,
    output wire [7:0]  ram2_wdata,
    input wire [7:0]   ram2_rdata,
    input wire         ram2_ack,
    output wire        busy,
    output reg         done,
    output reg         unsupported_command
);
    localparam [1:0] IDLE=2'd0,READ_REQ=2'd1,WRITE_REQ=2'd2,DONE=2'd3;
    reg [1:0] state;
    reg from_main;
    reg [15:0] srcptr, dstptr, remaining;
    reg [7:0] captured;
    assign busy = (state==READ_REQ) || (state==WRITE_REQ);
    assign ram1_req=busy && (from_main ? state==READ_REQ : state==WRITE_REQ);
    assign ram2_req=busy && (from_main ? state==WRITE_REQ : state==READ_REQ);
    assign ram1_we=ram1_req && !from_main;
    assign ram2_we=ram2_req && from_main;
    assign ram1_addr=from_main ? srcptr : dstptr;
    assign ram2_addr=from_main ? dstptr : srcptr;
    assign ram1_wdata=captured;
    assign ram2_wdata=captured;
    always @(posedge clk) begin
        if(reset) begin
           state<=IDLE;
           srcptr<=16'd0;
           dstptr<=16'd0;
           remaining<=16'd0;
           captured<=8'd0;
           from_main<=1'b0;
           done<=1'b0;
           unsupported_command<=1'b0;
        end else begin
           done<=1'b0;
           case(state)
             IDLE: if(start) begin
                 unsupported_command<=!(command==8'h02 || command==8'h0a);
                 from_main<=command==8'h0a;
                 srcptr<=source_addr;
                 dstptr<=destination_addr;
                 remaining<=byte_count;
                 if(command!=8'h02 && command!=8'h0a)
                    state<=DONE;
                 else if(byte_count==0)
                    state<=DONE;
                 else
                    state<=READ_REQ;
             end
             READ_REQ: begin
                if((from_main && ram1_ack) || (!from_main && ram2_ack)) begin
                   captured<=from_main ? ram1_rdata : ram2_rdata;
                   state<=WRITE_REQ;
                end
             end
             WRITE_REQ: begin
                 if((from_main && ram2_ack) || (!from_main && ram1_ack)) begin
                    srcptr<=srcptr+16'd1;
                    dstptr<=dstptr+16'd1;
                    remaining<=remaining-16'd1;
                    state<=(remaining==16'd1) ? DONE : READ_REQ;
                 end
             end
             DONE: begin done<=1'b1;state<=IDLE;end
             default:state<=IDLE;
           endcase
        end
    end
endmodule
