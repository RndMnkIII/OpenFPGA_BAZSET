module pocket_io_boundary(
 input wire host_clk,sys_clk,mclk,config_reset,run_reset,
 input wire [31:0] key1,key2,
 input wire pixel_ce,native_hs,native_vs,native_de,
 input wire [23:0] native_rgb,
 input wire [15:0] pcm_l,pcm_r,
 output wire [15:0] pressed1,pressed2,
 output wire connected1,connected2,
 output wire video_hs,video_vs,video_de,video_skip,
 output wire [23:0] video_rgb,
 output wire lrck,dac,video_fault
);
 wire sys_reset;
 arcade_reset_release sys_por(sys_clk,config_reset,1'b1,sys_reset);
 wire hold=sys_reset|run_reset;
 wire [15:0] p1,p2;
 wire c1,c2;
 arcade_pad_pair pad(host_clk,sys_clk,config_reset,key1,key2,p1,p2,c1,c2);
 assign pressed1=hold?16'b0:p1;
 assign pressed2=hold?16'b0:p2;
 assign connected1=!hold&&c1;
 assign connected2=!hold&&c2;
 arcade_video_native video(sys_clk,hold,pixel_ce,native_hs,native_vs,native_de,native_rgb,
 video_hs,video_vs,video_de,video_skip,video_rgb,video_fault);
 arcade_pcm_bridge audio(sys_clk,mclk,config_reset,!hold,pcm_l,pcm_r,lrck,dac);
endmodule
