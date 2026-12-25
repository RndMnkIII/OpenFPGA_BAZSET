// Pocket transport/native boundary; original board remains in donor RTL.
module kyugo_adapter(
 input wire clk,reset,run_enable,begin_load,finish_load,byte_valid,
 input wire [7:0] byte_data,input wire pause,input wire [15:0] p1,p2,
 output reg ready=0,output wire fault,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs,
 output wire signed [15:0] audio
);
 wire ingress_ready,loading,ioctl_wr,ioctl_download;
 wire [7:0] config_id,dsw1,dsw2,ioctl_index,ioctl_dout;
 wire [24:0] ioctl_addr;
 kyugo_ingress ingress(.clk(clk),.reset(reset),.begin_load(begin_load),.finish_load(finish_load),.byte_valid(byte_valid),
 .byte_data(byte_data),.ready(ingress_ready),.fault(fault),.loading(loading),.game_id(config_id),.dsw1(dsw1),.dsw2(dsw2),
 .ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),.ioctl_index(ioctl_index),.ioctl_dout(ioctl_dout),.ioctl_addr(ioctl_addr));
 reg clear_ram=0;reg [10:0] clear_addr=0;
 reg [5:0] reset_settle=0;
 always @(posedge clk)begin
   if(reset||begin_load||fault)begin ready<=0;clear_ram<=0;clear_addr<=0;reset_settle<=0;end
   else if(!ingress_ready)begin ready<=0;clear_ram<=0;clear_addr<=0;reset_settle<=0;end
   else if(!ready) begin
     if(!clear_ram&&reset_settle==0)begin clear_ram<=1;clear_addr<=0;end
     else if(clear_ram)begin
       if(&clear_addr)begin clear_ram<=0;reset_settle<=1;end
       else clear_addr<=clear_addr+1'b1;
     end else if(&reset_settle)ready<=1;
     else reset_settle<=reset_settle+1'b1;
   end
 end
 wire running=run_enable&&ready&&!fault&&!begin_load&&!loading&&!reset;
 // APF ID bits are logical remappable actions: 0..3 direction, 4 A,5 B,8 L,9 R,14 select,15 start.
 // The native board numbers left/right/up/down in bits 0..3.
 wire [7:0] p1_controls={2'b00,p1[5],p1[4],p1[1],p1[0],p1[3],p1[2]};
 wire [7:0] p2_controls={2'b00,p2[5],p2[4],p2[1],p2[0],p2[3],p2[2]};
 wire [7:0] sys_controls={3'b000,(p1[8]||p2[15]),p1[15],1'b0,p2[14],p1[14]};
 // System controls bit 4=Start2, bit 3=Start1, bit 1=Coin2, bit 0=Coin1.
 wire hs,vs,hb,vb,ce;
 wire [4:0] r,g,b;
 wire signed [15:0] pcm;
 kyugo_dispatcher game(.reset(running),.clear_ram(clear_ram),.clear_addr(clear_addr),.clk_49m(clk),
 .p1_controls(p1_controls),.p2_controls(p2_controls),.sys_controls(sys_controls),.dip_sw({dsw2,dsw1}),
 .rot_flip(1'b0),.crt_flip(1'b0),.video_hsync(hs),.video_vsync(vs),.video_csync(),
 .video_hblank(hb),.video_vblank(vb),.ce_pix(ce),.video_r(r),.video_g(g),.video_b(b),.sound(pcm),
 .h_center(4'd0),.v_center(4'd0),.ioctl_addr(ioctl_addr),.ioctl_data(ioctl_dout),.ioctl_wr(ioctl_wr),.ioctl_index(ioctl_index),
 .pause(pause),.hs_address(16'd0),.hs_data_in(8'd0),.hs_data_out(),.hs_write(1'b0));
 function automatic [7:0] gun8(input [4:0] c);
   // Original RGB444 PROM resistor ladder: low duplicated bit is not a fifth analogue bit.
   gun8=(c[1]?8'h0e:8'h00)+(c[2]?8'h1f:8'h00)+(c[3]?8'h43:8'h00)+(c[4]?8'h8f:8'h00);
 endfunction
 // All three native modes have identical 288x224 geometry; Pocket scaler chooses orientation.
 wire [2:0] mode=config_id[4]?3'd0:(config_id[3]?3'd2:3'd1);
 family_video video(.clk(clk),.enable(running),.ce_pix(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),
 .scaler_slot(mode),.rgb({gun8(r),gun8(g),gun8(b)}),.video_rgb(video_rgb),.video_de(video_de),
 .video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 family_audio_guard mute(.clk(clk),.enable(running),.pause(pause),.video_vs(video_vs),.castle_profile(1'b0),.pcm(pcm),.audio(audio));
endmodule

