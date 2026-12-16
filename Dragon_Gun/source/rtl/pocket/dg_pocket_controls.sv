// Host-neutral Pocket controls. Inputs are already synchronized to CPU clock.
// Directions: bit0 right, bit1 left, bit2 down, bit3 up; analog signed 8-bit.
// speed_ui is 1..10 (invalid values use 5). No HPS/mouse/SNAC/calibration logic.
module dg_pocket_controls(
 input wire clk,reset,vblank,input wire [3:0] p1_dirs,p2_dirs,speed_ui,
 input wire [31:0] analog_xy,input wire [1:0] fire,bomb,start,coin,pause,
 input wire service_coin,test_mode,input wire [15:0] dip_switch,
 output reg [7:0] x1,x2,y1,y2,output wire [15:0] port_a,port_b,port_c,
 output wire [31:0] in2,output wire pause_button
);
 wire [3:0] level=(speed_ui>=1&&speed_ui<=10)?speed_ui-4'd1:4'd4;
 wire [7:0] px1,px2,py1,py2;
 dg_b02_velocity_aim aim(.clk(clk),.reset(reset),.vblank(vblank),.enable(1'b1),
 .p1_dirs(p1_dirs),.p2_dirs(p2_dirs),.speed(level),.mouse_mode(2'b0),
 .analog_xy(analog_xy),.p1_selected(),.p2_selected(),.p1_x(px1),.p1_y(py1),.p2_x(px2),.p2_y(py2));
 always @(posedge clk)begin
  if(reset)begin x1<=128;y1<=128;x2<=128;y2<=128;end
  else begin x1<=px1;y1<=py1;x2<=px2;y2<=py2;end
 end
 assign pause_button=|pause;
 deco32_inputs ports(.vblank(vblank),.p1_fire(fire[0]),.p1_reload(bomb[0]),.p1_start(start[0]),.p2_fire(fire[1]),.p2_reload(bomb[1]),.p2_start(start[1]),.coin1(coin[0]),.coin2(coin[1]),.service_coin(service_coin),.test_mode(test_mode),.dip_switch(dip_switch),.port_a(port_a),.port_b(port_b),.port_c(port_c),.in2(in2));
endmodule
