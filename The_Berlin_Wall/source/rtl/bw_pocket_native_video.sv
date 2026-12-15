module bw_pocket_native_video(input wire clk_sys,top_sys_run_q,px_valid,px_de,input wire [7:0] py,input wire [23:0] px_rgb,input wire game_release,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs);
 reg [8:0] h=0;
 always @(posedge clk_sys) begin
  if(!top_sys_run_q) h<=0;
  else if(px_valid) h<=h==319 ? 0 : h+1'b1;
 end
 wire hs_native=px_valid&&h==272;
 wire vs_native=px_valid&&h==272&&py==240;
 gp2_pocket_video_p012 vid(.clk(clk_sys),.reset(!top_sys_run_q),
  .native_ce(px_valid),.native_hs(hs_native),.native_vs(vs_native),
  .native_de(px_de),.native_rgb(game_release?px_rgb:24'd0),
  .rgb(video_rgb),.de(video_de),.skip(video_skip),.hs(video_hs),.vs(video_vs));
endmodule
