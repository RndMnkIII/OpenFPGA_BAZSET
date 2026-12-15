// Candidate APF output boundary for a related 20-master-tick native pixel clock.
// Register data on the falling pixel edge and shift the forwarded clock by 5 ticks.
// Physical generated-clock routing and STA remain mandatory.
module arcade_apf_video_phase #(parameter integer ACTIVE_LIMIT=0, FRAME_INSET=0)(
 input wire master, pixel,reset,
 input wire [23:0] rgb_in,input wire de_in,hs_in,vs_in,
 output wire pixel_out,pixel_90,
 output reg [23:0] rgb_out,output reg de_out,hs_out,vs_out);
 initial begin rgb_out=0;de_out=0;hs_out=0;vs_out=0;end
 reg [4:0] delayed=0;
 always @(posedge master or posedge reset)
  if(reset)delayed<=0;else delayed<={delayed[3:0],pixel};
 assign pixel_out=pixel;
 assign pixel_90=delayed[4];
 localparam CW=(ACTIVE_LIMIT>0)?$clog2(ACTIVE_LIMIT+1):1;
 reg [CW-1:0] active_count=0;
 // APF consumes one-cycle sync events, not CRT-level sync.
 // Delay line events four samples to separate coincident frame/line edges.
 reg hs_prev=0,vs_prev=0;
 reg [3:0] hs_pipe=0;
 always @(negedge pixel or posedge reset)
  if(reset)begin hs_prev<=0;vs_prev<=0;hs_pipe<=0;end
  else begin hs_prev<=hs_in;vs_prev<=vs_in;hs_pipe<={hs_pipe[2:0],hs_in&&!hs_prev};end
  // Optional 272x208 portrait presentation. Native raster is 256x192;
 // preserve the entire native active width including the HUD edges. Use
 // a balanced eight-pixel safety border on each edge without clipping
 // native pixels. Counters use the original raw sync, not delayed APF HS.
 reg [8:0] frame_x=0,frame_y=0;
 reg frame_valid=0;
 wire hs_edge=hs_in&&!hs_prev,vs_edge=vs_in&&!vs_prev;
 wire [8:0] sample_x=hs_edge?9'd0:frame_x+1'b1;
 wire [8:0] sample_y=vs_edge?9'd0:(hs_edge?frame_y+1'b1:frame_y);
 always @(negedge pixel or posedge reset)
  if(reset)begin frame_x<=0;frame_y<=0;frame_valid<=0;end
  else begin frame_x<=sample_x;frame_y<=sample_y;if(vs_edge)frame_valid<=1;end
 wire inset_window=frame_valid && sample_x>=31 && sample_x<303 && sample_y>=35 && sample_y<243;
 wire inset_content=de_in && sample_x>=39 && sample_x<295 && sample_y>=43 && sample_y<235;
 wire cropped_de=FRAME_INSET?inset_window:(de_in && ((ACTIVE_LIMIT==0)||(active_count<ACTIVE_LIMIT)));
 wire show_rgb=FRAME_INSET?(inset_window&&inset_content):cropped_de;
 always @(negedge pixel or posedge reset)
  if(reset)active_count<=0;
  else if(!de_in)active_count<=0;
  else if(ACTIVE_LIMIT>0 && active_count<ACTIVE_LIMIT)active_count<=active_count+1'b1;
 always @(negedge pixel or posedge reset)
  if(reset)begin rgb_out<=0;de_out<=0;hs_out<=0;vs_out<=0;end
  else begin rgb_out<=show_rgb?rgb_in:0;de_out<=cropped_de;hs_out<=hs_pipe[3];vs_out<=vs_in&&!vs_prev;end
endmodule




