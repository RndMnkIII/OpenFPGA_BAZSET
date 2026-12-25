// Space Gun P001. Source-domain APF packet mapper based on Toki P024.
// Start=Start, Coin=Select/R1, Pedal=X/L1, Fire=A, Alt=B.
// Analog coordinates must be normalized to SCREEN 0..255 by the APF front-end;
// physical Dock axis decoding remains a platform contract, not assumed here.
`default_nettype none
module spacegun_pocket_controls (
 input wire host_clk, clk_sys, reset, vblank,
 input wire [31:0] cont1_key, cont2_key,
 input wire service, input wire [1:0] aim_speed,
 input wire p1_analog_valid,p2_analog_valid,
 input wire [7:0] p1_analog_x,p1_analog_y,p2_analog_x,p2_analog_y,
 output wire [7:0] io_in0,io_in2,gun_x1,gun_y1,gun_x2,gun_y2,
 output wire joy_p1_selected,joy_p2_selected
);
function automatic [8:0] decode(input [31:0] packet);
 begin
  if(packet[31:28]>=1&&packet[31:28]<=3)
   decode={packet[14]|packet[9],packet[15],packet[6]|packet[8],packet[5],packet[4],
     packet[0],packet[1],packet[2],packet[3]};
  else decode=0;
 end
endfunction
localparam W=55;
wire [W-1:0] bundle={decode(cont1_key),decode(cont2_key),service,aim_speed,
 p1_analog_valid,p2_analog_valid,p1_analog_x,p1_analog_y,p2_analog_x,p2_analog_y};
reg [W-1:0] mailbox=0,data_sys=0;
reg req=0,ack=0;
(* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] a_sync=0,r_sync=0;
(* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] h_reset=2'b11,s_reset=2'b11;
always @(posedge host_clk or posedge reset)
 if(reset)h_reset<=2'b11;else h_reset<={h_reset[0],1'b0};
always @(posedge clk_sys or posedge reset)
 if(reset)s_reset<=2'b11;else s_reset<={s_reset[0],1'b0};
always @(posedge host_clk)begin
 if(h_reset[1])begin req<=0;mailbox<=0;a_sync<=0;end
 else begin
  a_sync<={a_sync[0],ack};
  if(req==a_sync[1])begin mailbox<=bundle;req<=~req;end
 end
end
always @(posedge clk_sys)begin
 if(s_reset[1])begin r_sync<=0;ack<=0;data_sys<=0;end
 else begin
  r_sync<={r_sync[0],req};
  if(r_sync[1]!=ack)begin data_sys<=mailbox;ack<=r_sync[1];end
 end
end
wire [8:0] p1,p2;
wire svc;wire[1:0] speed;wire a1,a2;wire[7:0] ax1,ay1,ax2,ay2;
assign {p1,p2,svc,speed,a1,a2,ax1,ay1,ax2,ay2}=data_sys;
assign io_in0={~p2[7],~p1[7],1'b1,~svc,~p1[8],~p2[8],~p2[6],~p1[6]};
assign io_in2={4'hf,~p2[5],~p1[5],~p2[4],~p1[4]};
wire[7:0] jx1,jy1,jx2,jy2;
spacegun_joypad_aim aim(.clk(clk_sys),.reset(s_reset[1]),.vblank(vblank),
 .p1_dirs(p1[3:0]),.p2_dirs(p2[3:0]),.speed(speed),.p1_mouse_moved(1'b0),
 .p1_analog_reclaim(a1),.p2_analog_reclaim(a2),
 .p1_selected(joy_p1_selected),.p2_selected(joy_p2_selected),
 .p1_x(jx1),.p1_y(jy1),.p2_x(jx2),.p2_y(jy2));
assign gun_x1=~(a1?ax1:jx1);assign gun_y1=a1?ay1:jy1;
assign gun_x2=~(a2?ax2:jx2);assign gun_y2=a2?ay2:jy2;
endmodule
`default_nettype wire
