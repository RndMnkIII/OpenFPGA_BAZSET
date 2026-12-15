module sunsoft_adapter(
 input wire clk,reset,run_enable,begin_load,finish_load,byte_valid,input wire [7:0] byte_data,
 input wire pause,input wire [15:0] p1,p2,output wire ready,fault,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs,
 output wire signed [15:0] audio);
 wire [7:0] profile,dsw1,dsw2,dl_data,dl_index;wire [24:0] dl_addr;
 wire dl_wr,loading,dl;
 sunsoft_ingress ingress(.clk(clk),.reset(reset),.begin_load(begin_load),.finish_load(finish_load),.byte_valid(byte_valid),.byte_data(byte_data),
 .ready(ready),.fault(fault),.loading(loading),.game_id(profile),.dsw1(dsw1),.dsw2(dsw2),.ioctl_download(dl),.ioctl_wr(dl_wr),
 .ioctl_index(dl_index),.ioctl_dout(dl_data),.ioctl_addr(dl_addr));
 wire enabled=run_enable&&ready&&!fault&&!begin_load&&!loading;
 wire [15:0] joy1={6'd0,p1[6],p1[14],p1[15],p1[8],p1[5],p1[4],p1[0],p1[1],p1[2],p1[3]};
 wire [15:0] joy2={6'd0,p2[6],p2[14],p2[15],1'b0,p2[5],p2[4],p2[0],p2[1],p2[2],p2[3]};
 wire ce,hb,vb,hs,vs;wire [3:0] r,g,b;wire signed [15:0] pcm;
 ikki_core game(.profile(profile[1:0]),.clk_sys(clk),.clk_vid(clk),.reset(!enabled),
 .ioctl_download(dl),.ioctl_wr(dl_wr&&dl_index==0),.ioctl_addr(dl_addr),.ioctl_dout(dl_data),.ioctl_index(dl_index),
 .joystick_0(joy1),.joystick_1(joy2),.dip_sw1(dsw1),.dip_sw2(dsw2),.pause(pause),
 .ce_pix(ce),.r(r),.g(g),.b(b),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),.audio_l(pcm),.audio_r(),.spr_overflow());
 family_video raster(.clk(clk),.enable(enabled),.ce_pix(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),
 .scaler_slot(3'd0),.rgb({r,r,g,g,b,b}),.video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 assign audio=enabled&&!pause?pcm:16'd0;
endmodule
