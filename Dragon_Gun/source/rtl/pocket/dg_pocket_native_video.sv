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
