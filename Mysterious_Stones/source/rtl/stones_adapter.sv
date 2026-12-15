module stones_adapter(
 input wire clk,reset,run_enable,begin_load,finish_load,byte_valid,input wire [7:0] byte_data,
 input wire pause,input wire [15:0] p1,p2,output wire ready,fault,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs,
 output wire signed [15:0] audio);
 wire [7:0] profile,dsw0,dsw1,dl_data,dl_index;
 wire [24:0] dl_addr;wire dl_wr,loading,unused;
 family_ingress ingress(.clk(clk),.reset(reset),.begin_load(begin_load),.finish_load(finish_load),.byte_valid(byte_valid),
 .byte_data(byte_data),.ready(ready),.fault(fault),.loading(loading),.game_id(profile),.dsw1(dsw0),.dsw2(dsw1),
 .ioctl_download(unused),.ioctl_wr(dl_wr),.ioctl_index(dl_index),.ioctl_dout(dl_data),.ioctl_addr(dl_addr));
 wire enabled=run_enable&&ready&&!fault;
 wire [7:0] in0=~{p2[14],p1[14],p1[5],p1[4],p1[1],p1[0],p1[2],p1[3]};
 wire [7:0] in1=~{p2[15],p1[15],p2[5],p2[4],p2[1],p2[0],p2[2],p2[3]};
 wire coin=p1[14]||p2[14]; wire ce,hb,vb,hs,vs,paused;
 wire [23:0] rgb;wire [15:0] pcm;
 stones_game game(.clk(clk),.reset(!enabled),.in0(in0),.in1(in1),.dsw0(dsw0),.dsw1(dsw1),
 .coin(coin&&!pause),.pause_req(pause),.paused(paused),.hs_access(1'b0),.hs_write(1'b0),.hs_addr(13'd0),.hs_din(8'd0),.hs_dout(),
 .dl_wr(dl_wr&&dl_index==0),.dl_addr(dl_addr[17:0]),.dl_data(dl_data),
 .ce_pixel(ce),.red(rgb[23:16]),.green(rgb[15:8]),.blue(rgb[7:0]),.hblank(hb),.vblank(vb),.hs(hs),.vs(vs),.audio(pcm),
 .video_overrun(),.pixel_x(),.pixel_y(),.cpu_addr(),.cpu_data(),.cpu_read(),.cpu_sync(),.ce_cpu());
 family_video raster(.clk(clk),.enable(enabled),.ce_pix(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),.scaler_slot(3'd0),
 .rgb(rgb),.video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 assign audio=enabled&&!pause&&!paused?pcm:16'd0;
endmodule
