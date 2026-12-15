// Original generic raster metadata alignment. Sync windows are configurable
// engineering values, not a validated physical board waveform.
// Metadata is delayed by system clocks, NOT by pixel enables.
module bazset_native_raster_bridge #(
 parameter integer STAGES=5,
 parameter integer H_ACTIVE=256,V_FIRST=16,V_END=240,
 parameter integer H_SYNC_START=304,H_SYNC_END=336,
 parameter integer V_SYNC_START=248,V_SYNC_END=252
)(
 input wire clk,reset,pixel_ce,
 input wire [8:0] hpos,vpos,
 input wire pixel_valid,input wire [7:0] pixel_x,pixel_y,
 input wire [23:0] pixel_rgb,
 output wire sample_ce,sample_de,sample_hs,sample_vs,
 output wire [8:0] sample_x,sample_y,
 output wire [23:0] sample_rgb,
 output reg alignment_fault
);
 reg [STAGES-1:0] ce_pipe,de_pipe,hs_pipe,vs_pipe;
 reg [8:0] x_pipe[0:STAGES-1],y_pipe[0:STAGES-1];
 localparam [8:0] HA=9'(H_ACTIVE),VF=9'(V_FIRST),VE=9'(V_END);
 localparam [8:0] HS=9'(H_SYNC_START),HE=9'(H_SYNC_END),VS=9'(V_SYNC_START),VSE=9'(V_SYNC_END);
 wire active=(hpos<HA)&&(vpos>=VF)&&(vpos<VE);
 integer i;
 assign sample_ce=ce_pipe[STAGES-1]&&!reset;
 assign sample_de=sample_ce&&de_pipe[STAGES-1];
 assign sample_hs=sample_ce&&hs_pipe[STAGES-1];
 assign sample_vs=sample_ce&&vs_pipe[STAGES-1];
 assign sample_x=x_pipe[STAGES-1];
 assign sample_y=y_pipe[STAGES-1];
 wire correct=pixel_valid&&(pixel_x==sample_x[7:0])&&(pixel_y==sample_y[7:0]);
 assign sample_rgb=(sample_de&&correct)?pixel_rgb:24'd0;
 always @(posedge clk)begin
   if(reset)begin
     ce_pipe<=0;de_pipe<=0;hs_pipe<=0;vs_pipe<=0;alignment_fault<=0;
     for(i=0;i<STAGES;i=i+1)begin x_pipe[i]<=0;y_pipe[i]<=0;end
   end else begin
     ce_pipe[0]<=pixel_ce;de_pipe[0]<=active;
     hs_pipe[0]<=hpos>=HS&&hpos<HE;vs_pipe[0]<=vpos>=VS&&vpos<VSE;
     x_pipe[0]<=hpos;y_pipe[0]<=vpos;
     for(i=1;i<STAGES;i=i+1)begin
       ce_pipe[i]<=ce_pipe[i-1];de_pipe[i]<=de_pipe[i-1];
       hs_pipe[i]<=hs_pipe[i-1];vs_pipe[i]<=vs_pipe[i-1];
       x_pipe[i]<=x_pipe[i-1];y_pipe[i]<=y_pipe[i-1];
     end
     if((pixel_valid!=sample_de)||(sample_de&&!correct))alignment_fault<=1;
   end
 end
endmodule
