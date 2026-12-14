// LEAN ORIGINAL GALAXIAN BOARD specialization; retain only standard 2bpp modes 0..3.
// Do not use with derivative boards; same public ports for migration.
// Shared native eight-entry descriptor scanner. Legacy and Konami/DAM have
// identical four-state fetch/commit timing; only coordinates/pens differ.
// Owner mode held constant on a loaded profile; tReset asserts during loading.
module bazset_shared_bullet_scanline(
 input wire clk,reset,legacy,start,input wire [7:0] line_y,input wire flip_y,flip_x,
 input wire commit,input wire [7:0] commit_line,
 output reg busy,ready,underrun,
 output wire [7:0] object_addr,input wire [7:0] object_data,
 input wire [7:0] pixel_x,pixel_y,output wire shell,missile,
 input wire narrow,second_sprite_bank,dam,square
);
 localparam IDLE=0,YISSUE=1,XISSUE=2,CAPTURE=3;
 reg [1:0] state;reg [2:0] slot;
 reg [7:0] y,yvalue,display_y;
 reg fy,ps,pm,ds,dm;
 reg [7:0] psx,pmx,dsx,dmx;
 wire [7:0] eff_y0=y-((slot<3)?8'd1:8'd0);
 wire [7:0] eff_y=fy?~eff_y0:eff_y0;
 wire [7:0] ysum=yvalue+eff_y;
 assign object_addr={3'b011,slot,(state==XISSUE?2'd3:2'd1)};
 wire [8:0] xp4={1'b0,pixel_x}+9'd4;
 assign shell=ds&&pixel_y==display_y&&pixel_x<dsx&&xp4>={1'b0,dsx};
 assign missile=dm&&pixel_y==display_y&&pixel_x<dmx&&xp4>={1'b0,dmx};
 always @(posedge clk) begin
  if(reset)begin state<=IDLE;busy<=0;ready<=0;underrun<=0;slot<=0;y<=0;fy<=0;yvalue<=0;
   ps<=0;pm<=0;ds<=0;dm<=0;psx<=0;pmx<=0;dsx<=0;dmx<=0;display_y<=0;
  end else begin
   underrun<=0;
   if(commit)begin
    if(ready&&y==commit_line)begin
     ds<=ps;dm<=pm;dsx<=psx;dmx<=pmx;display_y<=y;
    end else begin ds<=0;dm<=0;underrun<=1;end
    ready<=0;busy<=0;state<=IDLE;
   end else case(state)
    IDLE:if(start&&!ready)begin busy<=1;y<=line_y;fy<=flip_y;slot<=0;ps<=0;pm<=0;state<=YISSUE;end
    YISSUE:state<=XISSUE;
    XISSUE:begin yvalue<=object_data;state<=CAPTURE;end
    CAPTURE:begin
     if(ysum==8'hff)begin
      if(slot==7)begin pm<=1;pmx<=~object_data;end
      else begin ps<=1;psx<=~object_data;end
     end
     if(slot==7)begin ready<=1;busy<=0;state<=IDLE;end
     else begin slot<=slot+1'b1;state<=YISSUE;end
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
