// Pocket native presentation candidate: no scaler, CRT controls, OSD or diagnostics.
// Retains the donor pixel phase, blanking and sync even during reset/upload.
module dg_pocket_native_video(
 input wire clk,reset,ce_pixel,input wire [8:0] h,v,
 input wire game_ready,scan_strobe,scan_valid,input wire [8:0] scan_x,scan_y,
 input wire [23:0] scan_rgb,
 output reg ce_out,hs,vs,hb,vb,de,output reg [23:0] rgb,
 output reg [8:0] x_out,y_out
);
 reg ce_q;
 reg [8:0] x_q,y_q;
 wire active_pixel=x_q<9'd320&&y_q>=9'd8&&y_q<9'd248;
 wire aligned=scan_strobe&&scan_x==x_q&&scan_y==y_q;
 always @(posedge clk)begin
  ce_out<=0;
  if(reset)begin
   ce_q<=0;x_q<=0;y_q<=0;hs<=0;vs<=0;hb<=1;vb<=1;de<=0;
   rgb<=0;x_out<=0;y_out<=0;
  end else begin
   ce_q<=ce_pixel;
   if(ce_pixel)begin x_q<=h;y_q<=v;end
   if(ce_q)begin
    ce_out<=1;x_out<=x_q;y_out<=y_q;
    hs<=x_q>=9'd350&&x_q<9'd382;
    vs<=y_q>=9'd252&&y_q<9'd256;
    hb<=x_q>=9'd320;vb<=y_q<9'd8||y_q>=9'd248;de<=active_pixel;
    rgb<=active_pixel&&game_ready&&aligned&&scan_valid?scan_rgb:24'b0;
   end
  end
 end
endmodule

// L002 output-only reticle: verbatim owner-tested MiSTer B01 modules.
module dg620_reticle_pipeline(input wire clk,reset,input wire [33:0] aim,
 output reg [1:0] valid,output reg [8:0] gun1_x,gun1_y,gun2_x,gun2_y);
 initial begin valid=0;gun1_x=0;gun1_y=0;gun2_x=0;gun2_y=0;end
 (* preserve *) reg [33:0] sample=0;
 wire [7:0] x1,y1,x2,y2;
 wire [1:0] v;
 assign {v,x1,y1,x2,y2}=sample;
 always @(posedge clk)begin
  if(reset)begin sample<=0;valid<=0;gun1_x<=0;gun1_y<=0;gun2_x<=0;gun2_y<=0;end
  else begin
   sample<=aim;
   valid<=v;
   gun1_x<=((11'(x1)*11'd5)+11'd2)>>2;gun2_x<=((11'(x2)*11'd5)+11'd2)>>2;
   gun1_y<=9'd8+((12'(y1)*12'd15)>>4);gun2_y<=9'd8+((12'(y2)*12'd15)>>4);
  end
 end
endmodule

module dg1119_frame_aim_latch(input wire clk,reset,frame_start,input wire [37:0] live_aim,output reg [37:0] frame_aim);
 always @(posedge clk)begin
  if(reset)frame_aim<=0;
  else if(frame_start)frame_aim<=live_aim;
 end
endmodule

module deco32_osd_video_tools(
 input wire de,input wire [8:0] x,y,input wire [23:0] game_rgb,
 input wire [1:0] pattern,input wire crosshair,border,input wire [1:0] gun_valid,
 input wire [8:0] gun1_x,gun1_y,gun2_x,gun2_y,output reg [23:0] rgb
);
 // Use a single full-width signed difference per axis. Unlike a
 // modulo-512 difference, this cannot wrap at coordinate boundaries.
 wire signed [9:0] dx1=$signed({1'b0,x})-$signed({1'b0,gun1_x});
 wire signed [9:0] dy1=$signed({1'b0,y})-$signed({1'b0,gun1_y});
 wire signed [9:0] dx2=$signed({1'b0,x})-$signed({1'b0,gun2_x});
 wire signed [9:0] dy2=$signed({1'b0,y})-$signed({1'b0,gun2_y});
 function automatic near(input signed [9:0] d);
 begin near=d>=-10'sd6&&d<=10'sd6;end
 endfunction
 wire mark1=gun_valid[0]&&((x==gun1_x&&near(dy1))||(y==gun1_y&&near(dx1)));
 wire mark2=gun_valid[1]&&((x==gun2_x&&near(dy2))||(y==gun2_y&&near(dx2)));
 always @*begin
 rgb=game_rgb;
 if(de)begin
 // Development patterns retired; preserve legacy input for compatibility.
 if(crosshair&&mark1)rgb=24'hff4040;
 if(crosshair&&mark2)rgb=24'h40ff40;
 if(border&&(x<4||x>=316||y<12||y>=244))rgb=24'hffffff;
 end
 end
endmodule

// Registered CPU aim (related clocks) -> native pixel presentation, with
// frame-coherent coordinates and the exact MiSTer crosshair renderer.
module lnl_pocket_reticle(
 input wire clk,reset,frame_start,de,
 input wire [33:0] aim,
 input wire [8:0] x,y,
 input wire [23:0] game_rgb,
 output wire [23:0] rgb
);
 wire [1:0] valid;
 wire [8:0] x1,y1,x2,y2;
 wire [37:0] frame_aim;
 dg620_reticle_pipeline reticle_pipe(.clk(clk),.reset(reset),.aim(aim),.valid(valid),.gun1_x(x1),.gun1_y(y1),.gun2_x(x2),.gun2_y(y2));
 dg1119_frame_aim_latch reticle_frame(.clk(clk),.reset(reset),.frame_start(frame_start),.live_aim({valid,x1,y1,x2,y2}),.frame_aim(frame_aim));
 deco32_osd_video_tools tools(.de(de),.x(x),.y(y),.game_rgb(game_rgb),.pattern(2'b00),.crosshair(1'b1),.border(1'b0),.gun_valid(frame_aim[37:36]),.gun1_x(frame_aim[35:27]),.gun1_y(frame_aim[26:18]),.gun2_x(frame_aim[17:9]),.gun2_y(frame_aim[8:0]),.rgb(rgb));
endmodule
