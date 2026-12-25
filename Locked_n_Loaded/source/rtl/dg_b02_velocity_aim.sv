// Relative analog stick + D-pad, frame-clocked, independent P1/P2.
// Four fractional bits prevent low-speed motion from disappearing.
module dg_b02_velocity_aim(
 input wire clk,reset,vblank,enable,input wire [3:0] p1_dirs,p2_dirs,speed,
 input wire [1:0] mouse_mode,input wire [31:0] analog_xy,
 output wire p1_selected,p2_selected,output wire [7:0] p1_x,p1_y,p2_x,p2_y);
 reg vd;
 reg [11:0] pos[0:3];
 assign p1_selected=enable&&!mouse_mode[0];
 assign p2_selected=enable&&!mouse_mode[1];
 assign {p2_y,p2_x,p1_y,p1_x}={pos[3][11:4],pos[2][11:4],pos[1][11:4],pos[0][11:4]};
 function automatic [5:0] rate(input [3:0] s);
 case(s)
 0:rate=3;1:rate=5;2:rate=7;3:rate=10;4:rate=14;
 5:rate=18;6:rate=23;7:rate=29;8:rate=36;default:rate=44;
 endcase
 endfunction
 function automatic [11:0] advance(input [11:0] p,input signed [7:0] a,input left,right,input [5:0] r);
 reg signed [8:0] v;
 reg signed [15:0] d,t;
 begin
 v = left&&right ? 9'sd0 : left ? -9'sd128 : right ? 9'sd127 :
     (a>=-8'sd16&&a<=8'sd16) ? 9'sd0 : {{1{a[7]}},a};
 d=($signed(v)*$signed({1'b0,r}))>>>3;
 t=$signed({1'b0,p})+d;
 advance=t<0?12'd0:t>4095?12'd4095:t[11:0];
 end endfunction
 always @(posedge clk) begin
  vd<=vblank;
  if(reset)begin vd<=vblank;for(integer i=0;i<4;i++)pos[i]<=2048;end
  else if(vblank&&!vd)begin
   if(p1_selected)begin pos[0]<=advance(pos[0],$signed(analog_xy[7:0]),p1_dirs[1],p1_dirs[0],rate(speed));pos[1]<=advance(pos[1],$signed(analog_xy[15:8]),p1_dirs[3],p1_dirs[2],rate(speed));end
   if(p2_selected)begin pos[2]<=advance(pos[2],$signed(analog_xy[23:16]),p2_dirs[1],p2_dirs[0],rate(speed));pos[3]<=advance(pos[3],$signed(analog_xy[31:24]),p2_dirs[3],p2_dirs[2],rate(speed));end
  end
 end
endmodule
