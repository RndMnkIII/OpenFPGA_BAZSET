// C355 clipped tile pixel stream. One outstanding packed ROM read.
// Geometry and source steps are latched; no combinational division.
// Pixel writes use absolute board coordinates and hold until accepted.
module deco32_sprite_line_pixels_pair(
 input wire clk,reset,start,
 input wire signed [15:0] tile_x,tile_y,
 input wire [9:0] width,height,
 input wire flip_x,flip_y,
 input wire [7:0] line_y,input wire [20:0] dx_pre,dy_pre,
 input wire [15:0] tile,tile_offset,sprite_ctrl,
 input wire [4:0] color,
 input wire [9:0] clip_l,clip_r,clip_t,clip_b,
 output reg busy,done,
 output wire rom_req,
 output wire [22:0] rom_addr,
 input wire rom_valid,
 input wire [63:0] rom_data,
 output wire pixel_valid,pixel_valid2,
 input wire pixel_ready,covered_current,covered_next,
 output reg [8:0] pixel_x,
 output reg [7:0] pixel_y,
 output wire [8:0] pixel_pen,pixel_pen2
);
 reg [3:0] state;
 localparam IDLE=0,DX_START=1,DX_WAIT=2,DY_START=3,DY_WAIT=4,PREP=5,FETCH=6,EMIT=7,ADVANCE=8;
 reg [9:0] w,h;
 reg fx,fy;
 reg [15:0] sprite_code;
 reg [4:0] color_q;
 reg signed [16:0] tx,ty;
 reg [8:0] left,right;
 reg [7:0] top,bottom;
 reg [20:0] dx,dy;
 // Only phase bits [19:16] are consumed. Modulo 2^20 is exact.
 reg [19:0] xphase,yphase,step_x;
 reg [3:0] pen_q,pen2_q;reg pair_q;
 wire signed [16:0] ex=$signed(tile_x)+$signed({1'b0,width})-17'sd1;
 wire signed [16:0] ey=$signed(tile_y)+$signed({1'b0,height})-17'sd1;
 wire signed [16:0] cl=$signed({7'b0,clip_l}),cr=$signed({7'b0,clip_r});
 wire signed [16:0] ct=$signed({7'b0,clip_t}),cb=$signed({7'b0,clip_b});
 wire signed [16:0] lx=$signed(tile_x)>cl?$signed(tile_x):cl;
 wire signed [16:0] rx=ex<cr?ex:cr;
 wire signed [16:0] uy=$signed(tile_y)>ct?$signed(tile_y):ct;
 wire signed [16:0] by=ey<cb?ey:cb;
 wire signed [16:0] final_l=lx; // clip_l is unsigned, hence lx >= 0.
 wire signed [16:0] final_r=rx>319?17'sd319:rx;
 wire signed [16:0] line_s=$signed({9'b0,line_y});
 wire line_inside=(uy<=line_s)&&(by>=line_s);
 wire [9:0] xclip=left-tx,yclip=top-ty;
 wire [9:0] src_xoff=fx?w-1'b1-xclip:xclip;
 wire [9:0] src_yoff=fy?h-1'b1-yclip:yclip;
 // Immutable packed ROM byte cache: one 16-byte source row, per-byte valid.
 // Cache hits can consume a pen without issuing a backend transaction.
 reg [18:0] cache_tag;
 reg [1:0] cache_valid;
 reg [7:0] cache_bytes[0:15];
 wire [22:0] raw_addr;
 wire cache_hit=(cache_tag==raw_addr[22:4])&&cache_valid[raw_addr[3]];
 assign rom_addr={raw_addr[22:3],3'b0};
 wire [7:0] selected_byte=cache_hit?cache_bytes[raw_addr[3:0]]:rom_data[raw_addr[2:0]*8+:8];
 wire [3:0] decoded_pen;
 assign raw_addr={sprite_code[14:0],yphase[19:16],xphase[19:16]};
 assign decoded_pen=sprite_code[15]?selected_byte[3:0]:selected_byte[7:4];
 wire [19:0] phase2=xphase+step_x;
 wire [22:0] addr2;wire [3:0] pen2;
 wire [7:0] byte2=cache_hit?cache_bytes[addr2[3:0]]:rom_data[addr2[2:0]*8+:8];
 // Both pixels share the decoded tile code and source row.
 assign addr2={raw_addr[22:4],phase2[19:16]};
 wire [3:0] sprite_bank=sprite_ctrl[{tile[13:12],2'b00}+:4];
 wire [3:0] sprite_mapped=(sprite_bank[3:2]==2'b00 || sprite_bank[3:2]==2'b11)?(sprite_bank^4'hc):sprite_bank;
 wire [15:0] sprite_code_in={sprite_mapped,tile[11:0]}+tile_offset;
 assign pen2=sprite_code[15]?byte2[3:0]:byte2[7:4];
 wire pair_ok=pixel_x<right&&raw_addr[22:3]==addr2[22:3];
 wire fetched=state==FETCH&&!covered_current&&(cache_hit||rom_valid);
 assign rom_req=state==FETCH&&!covered_current&&!cache_hit;
 assign pixel_valid=(state==EMIT&&pen_q!=15)||(fetched&&decoded_pen!=15);
 assign pixel_valid2=(state==EMIT&&pair_q&&pen2_q!=15)||(fetched&&pair_ok&&pen2!=15);
 assign pixel_pen={color_q,state==EMIT?pen_q:decoded_pen};
 assign pixel_pen2={color_q,state==EMIT?pen2_q:pen2};
 task advance_pixel(input bit pair_step);
 begin
  if(pixel_x==right||(pair_step&&pixel_x+1'b1==right))begin busy<=0;done<=1;state<=IDLE;end
  else begin
   pixel_x<=pixel_x+(pair_step?9'd2:9'd1);
   xphase<=xphase+(pair_step?{step_x[18:0],1'b0}:step_x);
   state<=FETCH;
  end
 end endtask
 always @(posedge clk) begin
  done<=0;
  if(reset)begin state<=IDLE;busy<=0;done<=0;pixel_x<=0;pixel_y<=0;cache_valid<=0;cache_tag<=0;end
  else case(state)
   IDLE:if(start)begin
    if(width==0||height==0||tile[15]||final_l>final_r||!line_inside||line_y<8||line_y>247)done<=1;
    else begin
     w<=width;h<=height;fx<=flip_x;fy<=flip_y;tx<=tile_x;ty<=tile_y;
     left<=final_l;right<=final_r;top<=line_y;bottom<=line_y;
     sprite_code<=sprite_code_in;color_q<=color;
     busy<=1;dx<=dx_pre;dy<=dy_pre;step_x<=flip_x?-dx_pre[19:0]:dx_pre[19:0];state<=PREP;
    end
   end
   PREP:begin xphase<=src_xoff*dx;yphase<=src_yoff*dy;pixel_x<=left;pixel_y<=top;state<=FETCH;end
   FETCH:if(covered_current)advance_pixel(pixel_x<right&&covered_next);else if(cache_hit || rom_valid)begin
     if(!cache_hit)begin
      for(integer lane=0;lane<8;lane=lane+1)cache_bytes[{raw_addr[3],3'b0}+lane]<=rom_data[lane*8+:8];
      cache_tag<=raw_addr[22:4];
      if(cache_tag==raw_addr[22:4])cache_valid<=cache_valid | (2'b01 << raw_addr[3]);
      else cache_valid<=2'b01 << raw_addr[3];
     end
     pen_q<=decoded_pen;pen2_q<=pen2;pair_q<=pair_ok;if((decoded_pen==15&&(!pair_ok||pen2==15))||pixel_ready)advance_pixel(pair_ok);else state<=EMIT;end
   EMIT:if(pixel_ready)advance_pixel(pair_q);
   default:state<=IDLE;
  endcase
 end
endmodule


