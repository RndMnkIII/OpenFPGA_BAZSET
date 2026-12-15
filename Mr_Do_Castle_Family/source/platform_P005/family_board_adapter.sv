// Private platform integration. Original board files remain unmodified.
module family_board_adapter(
 input wire clk,reset,run_enable,begin_load,finish_load,byte_valid,input wire [7:0] byte_data,
 input wire pause,input wire [3:0] p1_dir,p2_dir,p1_second,p2_second,
 input wire [1:0] p1_action,p2_action,input wire start1,start2,coin1,coin2,service,test_mode,
 output wire ready,fault,output wire [7:0] game_id,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs,
 output wire signed [15:0] audio
);
 wire loading, download, wr; wire [7:0] idx,din,d1,d2; wire [24:0] addr;
 family_ingress ingress(.clk(clk),.reset(reset),.begin_load(begin_load),.finish_load(finish_load),
 .byte_valid(byte_valid),.byte_data(byte_data),.ready(ready),.fault(fault),.loading(loading),
 .game_id(game_id),.dsw1(d1),.dsw2(d2),.ioctl_download(download),.ioctl_wr(wr),
 .ioctl_index(idx),.ioctl_addr(addr),.ioctl_dout(din));
 wire enable=run_enable&&ready&&!fault&&!loading&&!begin_load&&!reset;
 wire [7:0] joys,joys2,buttons,system;
 family_controls controls(.soccer(game_id==7||game_id==8),.p1_dir(p1_dir),.p2_dir(p2_dir),
 .p1_second(p1_second),.p2_second(p2_second),.p1_action(p1_action),.p2_action(p2_action),
 .start1(start1),.start2(start2),.coin1(coin1),.coin2(coin2),.service(service),.test_mode(test_mode),
 .joys(joys),.joys2(joys2),.buttons(buttons),.system(system));
 wire ce,hs,vs,hb,vb; wire [7:0] r,g,b; wire signed [15:0] pcm;
 docastle_core board(.clk(clk),.reset(!enable),.pause(pause),
 .pcb_fidelity(1'b1),.pcb_audio_filter(1'b1),.pcb_framebuffer(1'b0),.pcb_cursor_irq(1'b0),
 .exact_pixel_clock(1'b0),.ioctl_download(download),.ioctl_wr(wr),.ioctl_index(idx),
 .ioctl_addr(addr),.ioctl_dout(din),.dsw1(d1),.dsw2(d2),.joys(joys),.joys2(joys2),
 .buttons(buttons),.system(system),.ce_pix(ce),.r(r),.g(g),.b(b),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),.audio(pcm));
 wire [2:0] scaler_slot=(game_id==0||game_id==1||game_id==4)?3'd1:3'd0;
 family_video video(.clk(clk),.enable(enable),.scaler_slot(scaler_slot),.ce_pix(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),
 .rgb({r,g,b}),.video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 family_audio_guard startup_audio(.clk(clk),.enable(enable),.pause(pause),.video_vs(video_vs),.castle_profile(game_id<=1),.pcm(pcm),.audio(audio));
endmodule


