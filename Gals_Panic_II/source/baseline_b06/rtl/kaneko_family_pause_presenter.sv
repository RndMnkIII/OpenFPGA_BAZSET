`timescale 1ns/1ps
`default_nettype none
// Output-only 4-clock phase delay for Credits V2 text; RGB, CE, HS/VS, DE
// are clocked together on the ORIGINAL 48MHz MiSTer video clock.
module kaneko_family_pause_presenter(
 input wire clk,reset,ce_in,hs_in,vs_in,de_in,
 input wire [23:0] rgb_in,
 input wire overlay_on,input wire [23:0] overlay_rgb,
 output wire ce_out,hs_out,vs_out,de_out,
 output wire [23:0] rgb_out
);
 reg [3:0] ce_pipe=0,hs_pipe=0,vs_pipe=0,de_pipe=0;
 reg [23:0] rgb_pipe[0:3];
 integer i;
 always @(posedge clk) begin
  if(reset)begin
   ce_pipe<=0;hs_pipe<=0;vs_pipe<=0;de_pipe<=0;
   for(i=0;i<4;i=i+1)rgb_pipe[i]<=0;
  end else begin
   ce_pipe<={ce_pipe[2:0],ce_in};
   hs_pipe<={hs_pipe[2:0],hs_in};
   vs_pipe<={vs_pipe[2:0],vs_in};
   de_pipe<={de_pipe[2:0],de_in};
   rgb_pipe[0]<=rgb_in;
   for(i=1;i<4;i=i+1)rgb_pipe[i]<=rgb_pipe[i-1];
  end
 end
 assign ce_out=ce_pipe[3];
 assign hs_out=hs_pipe[3];
 assign vs_out=vs_pipe[3];
 assign de_out=de_pipe[3];
 assign rgb_out=overlay_on?overlay_rgb:rgb_pipe[3];
endmodule
`default_nettype wire
