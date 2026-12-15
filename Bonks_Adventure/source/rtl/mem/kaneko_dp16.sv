`timescale 1ns/1ps
`default_nettype none
module kaneko_dp16 #(parameter int AW=9,parameter int DEPTH=320)(
 input wire clk,input wire we,input wire[AW-1:0]waddr,input wire[15:0]wdata,
 input wire[AW-1:0]raddr,output logic[15:0]rdata);
 (* ramstyle="M10K, no_rw_check" *) logic[15:0] mem[0:DEPTH-1];
 always_ff @(posedge clk)begin if(we)mem[waddr]<=wdata;rdata<=mem[raddr];end
endmodule
`default_nettype wire
