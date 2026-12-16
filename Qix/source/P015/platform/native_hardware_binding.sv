// Binding for the existing upstream hardware interface. No game logic.
// All inputs below are already synchronized to the native 20 MHz domain.
// APF clock generation, host admission, and data slots remain outside this module.
module native_hardware_binding (
 input wire clk_20m, config_reset, run_allowed,
 input wire [7:0] board_select,
 input wire [3:0] p1_pressed,p2_pressed,service_pressed,
 input wire [1:0] coin_pressed,start_pressed,p1_actions,p2_actions,
 input wire [7:0] axis_x,axis_y,
 input wire pause,
 input wire [24:0] byte_addr,
 input wire [7:0] byte_data,byte_index,
 input wire byte_write,
 output wire pixel_ce,hs,vs,de,
 output wire [23:0] rgb,
 output wire signed [15:0] audio_l,audio_r
);
 wire reset;
 arcade_reset_release reset_guard(clk_20m,config_reset,run_allowed,reset);
 wire [3:0] j1,j2,svc;
 wire [1:0] coins,starts,a1,a2;
 wire hb,vb;
 wire [7:0] r,g,b;
 wire signed [15:0] l,rr;
 arcade_native_boundary native(
  .p1_pressed(p1_pressed),.p2_pressed(p2_pressed),.coin_pressed(coin_pressed),
  .start_pressed(start_pressed),.p1_actions(p1_actions),.p2_actions(p2_actions),
  .service_pressed(service_pressed),.r(r),.g(g),.b(b),
  .hblank(hb),.vblank(vb),.video_enabled(!reset),.audio_enabled(!reset),
  .pcm_l(l),.pcm_r(rr),.p1_n(j1),.p2_n(j2),.service_n(svc),.coin_n(coins),
  .start_n(starts),.p1_actions_n(a1),.p2_actions_n(a2),
  .de(de),.rgb(rgb),.audio_l(audio_l),.audio_r(audio_r));
 qix_dispatcher upstream(
  .clk_20m(clk_20m),.reset(reset),.game_id(board_select),
  .coin(coins),.start_buttons(starts),.p1_joystick(j1),.p2_joystick(j2),
  .trak_x(axis_x),.trak_y(axis_y),.p1_btn1(a1[0]),.p1_btn2(a1[1]),
  .p2_btn1(a2[0]),.p2_btn2(a2[1]),.service(svc[0]),.service2(svc[1]),
  .service3(svc[2]),.service4(svc[3]),.video_hsync(hs),.video_vsync(vs),
  .video_hblank(hb),.video_vblank(vb),.ce_pix(pixel_ce),
  .video_r(r),.video_g(g),.video_b(b),.sound_l(l),.sound_r(rr),
  .ioctl_addr(byte_addr),.ioctl_data(byte_data),.ioctl_index(byte_index),
  .ioctl_wr(byte_write && reset && !config_reset),
  .hs_address(16'd0),.hs_data_in(8'd0),.hs_data_out(),.hs_write(1'b0),
  .pause(pause),.crt_flip(1'b0),.h_center(4'd0),.v_center(4'd0));
endmodule
