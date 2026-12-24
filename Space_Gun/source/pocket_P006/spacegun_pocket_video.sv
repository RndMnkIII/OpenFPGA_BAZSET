// P001 native video CDC candidate. 424x262 timing, 320x240 visible.
// Source bundles captured on native CE, destination emits one APF event per FIFO entry.
// APF video clock must have sustained rate > native pixel rate; overflow is sticky.
`default_nettype none
module spacegun_pocket_video # (parameter AW=4, parameter RGB555_TOKEN=0) (
 input wire sys_clk, video_clk, reset,
 input wire pix_ce, hblank, vblank,
 input wire [8:0] hcount, vcount,
 input wire [23:0] rgb_in,
 output wire [23:0] video_rgb,
 output reg video_de, video_skip, video_hs, video_vs,
`ifndef SYNTHESIS
 output reg overflow
`else
 output wire overflow
`endif
);
`ifdef SYNTHESIS
// Keep simulation observability, retire the physical sticky development flag.
assign overflow=1'b0;
`endif
localparam DEPTH=1<<AW;
localparam COLOR_BITS=RGB555_TOKEN ? 16 : 24;
reg [COLOR_BITS+2:0] fifo[0:DEPTH-1]; // {HS,VS,DE,color token or full RGB}
wire [COLOR_BITS-1:0] color_in;
reg [COLOR_BITS-1:0] video_color;
wire [23:0] color_out;
assign video_rgb=color_out;
generate if (RGB555_TOKEN) begin:g_rgb555_token
 // Closed Pocket path contract: RGB555 expanded by bit replication, plus
 // fixed non-RGB555 player-2 reticle ff45f8. P2's green bit 2 differs
 // from green bit 7; expanded RGB555 always makes those bits equal.
 assign color_in={rgb_in[10]^rgb_in[15],rgb_in[23:19],rgb_in[15:11],rgb_in[7:3]};
 assign color_out=video_color[15] ? 24'hff45f8 :
                  {video_color[14:10],video_color[14:12],
                   video_color[9:5],video_color[9:7],
                   video_color[4:0],video_color[4:2]};
end else begin:g_full_rgb
 assign color_in=rgb_in;
 assign color_out=video_color[23:0];
end endgenerate
reg [AW:0] wp=0,rp=0,wg=0,rg=0;
(* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [AW:0] r1=0,r2=0,w1=0,w2=0;
(* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] sr=2'b11,vr=2'b11;
always @(posedge sys_clk or posedge reset)
 if(reset)sr<=2'b11;else sr<={sr[0],1'b0};
always @(posedge video_clk or posedge reset)
 if(reset)vr<=2'b11;else vr<={vr[0],1'b0};
wire [AW:0] wn=wp+1'b1,rn=rp+1'b1;
wire [AW:0] wgn=(wn>>1)^wn,rgn=(rn>>1)^rn;
wire full=wgn=={~r2[AW:AW-1],r2[AW-2:0]};
wire empty=rg==w2;
wire de_in=!(hblank||vblank);
always @(posedge sys_clk)begin
 if(sr[1])begin wp<=0;wg<=0;r1<=0;r2<=0;
`ifndef SYNTHESIS
   overflow<=0;
`endif
 end
 else begin
  r1<=rg;r2<=r1;
  if(pix_ce)begin
   if(full)
`ifndef SYNTHESIS
    overflow<=1;
`else
    begin end
`endif
   else begin
    fifo[wp[AW-1:0]]<={hcount==9'd336,hcount==9'd0&&vcount==9'd0,de_in,de_in?color_in:{COLOR_BITS{1'b0}}};
    wp<=wn;wg<=wgn;
   end
  end
 end
end
always @(posedge video_clk)begin
 if(vr[1])begin rp<=0;rg<=0;w1<=0;w2<=0;video_color<=0;video_de<=0;video_skip<=0;video_hs<=0;video_vs<=0;end
 else begin
  w1<=wg;w2<=w1;video_hs<=0;video_vs<=0;
  if(!empty)begin
   {video_hs,video_vs,video_de,video_color}<=fifo[rp[AW-1:0]];
   video_skip<=0;rp<=rn;rg<=rgn;
  end else video_skip<=video_de;
 end
end
endmodule
`default_nettype wire
