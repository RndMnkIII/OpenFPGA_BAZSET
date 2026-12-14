// Profile-exclusive RAMs under a common loader hold: physical runtime only.
// 4k shared work, 1k mirrored CPU/render video. Separate same-clock ports preserve read-first behavior.
// During global hold owner-specific writes are replaced by a common zero scrub.
// Every admitted loader header requires at least 65,536 payload bytes plus header,
// hence at least 65,600 clocks while held. All 4,096 locations clear before release.
module bazset_shared_board_ram(input wire clk,hold,input wire [33:0] work_req,
 input wire [39:0] video_req,output wire [23:0] resp);
 reg [12:0] scrub=0;
 always @(posedge clk) if(!hold)scrub<=0;else if(scrub<13'd4096)scrub<=scrub+1'b1;
 wire work_clear=hold&&scrub<13'd4096,video_clear=hold&&scrub<13'd1024;
 wire work_we=work_clear||(!hold&&work_req[33]),video_we=video_clear||(!hold&&video_req[39]);
 wire [11:0] work_wa=work_clear?scrub[11:0]:work_req[31:20];
 wire [9:0] video_wa=video_clear?scrub[9:0]:video_req[37:28];
 wire [7:0] work_wd=work_clear?8'd0:work_req[7:0],video_wd=video_clear?8'd0:video_req[7:0];
 bazset_m10k_sdp8 #(12) work_store(clk,work_we,work_req[32],work_wa,work_req[19:8],work_wd,resp[23:16]);
 bazset_m10k_sdp8 #(10) video_cpu_store(clk,video_we,video_req[38],video_wa,video_req[27:18],video_wd,resp[15:8]);
 bazset_m10k_sdp8 #(10) video_render_store(clk,video_we,1'b1,video_wa,video_req[17:8],video_wd,resp[7:0]);
endmodule
