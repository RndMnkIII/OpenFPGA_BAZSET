// BAZSET original line renderer for Markham / Strength & Skill / BanBam.
// Hardware reference: MAME 0.289 markham.cpp (Uki, BSD-3-Clause).
// No ROM content or alternate FPGA HDL embedded. 40 MHz clock, 5 MHz pixel CE.
module family_markham_video(
 input clk,reset,ce_pix,input [1:0] profile,input flip,input [7:0] scroll0,scroll1,input [2:0] scroll_ctrl,
 output reg [10:0] vram_addr,input [7:0] vram_q,
 output reg [10:0] spr_addr,input [7:0] spr_q,
 output reg [15:0] tile_addr,sprite_addr,input [7:0] tile_q,sprite_q,
 output [9:0] lut_addr,input [7:0] lut_q,output [7:0] pal_addr,input [7:0] pal_r_q,pal_g_q,pal_b_q,
 output reg [8:0] attr_addr,input [7:0] attr_q,
 output reg [5:0] spr_trans_addr,input [7:0] spr_trans_q,
 output hs,vs,hblank,vblank,output [3:0] r,g,b,
 output [8:0] vcnt_o,output irq_vblank,irq_mid,output reg overrun=0
);
 reg [8:0] h=0,v=0;
 assign vcnt_o=v;assign hs=h>=260&&h<284;assign vs=v>=245&&v<248;
 assign hblank=h<8||h>=248;assign vblank=v<16||v>=240;
 assign irq_vblank=v==240;assign irq_mid=v==109;
 always @(posedge clk)if(reset)begin h<=0;v<=0;end else if(ce_pix)begin
 if(h==319)begin h<=0;v<=v==261?0:v+1'b1;end else h<=h+1'b1;end
 (* ramstyle="M10K,no_rw_check" *) reg [9:0] linebuf[0:511];
 reg [9:0] pen=0; reg [8:0] write_addr; reg [9:0] write_pen; reg write_en=0;
 always @(posedge clk)begin pen<=linebuf[{v[0],h[7:0]}];if(write_en)linebuf[write_addr]<=write_pen;end
 assign lut_addr=pen;assign pal_addr=lut_q;assign r=pal_r_q[3:0];assign g=pal_g_q[3:0];assign b=pal_b_q[3:0];
 localparam IDLE=0,SCROLL_WAIT=1,SCROLL_READ=2,TILE_A=3,TILE_AWAIT=4,TILE_ATTR=5,TILE_CWAIT=6,TILE_CODE=7,
 P0WAIT=8,P0=9,P1WAIT=10,P1=11,P2WAIT=12,P2=13,BG_DRAW=14,
 SPR_YWAIT=15,SPR_Y=16,SPR_CWAIT=17,SPR_CODE=18,SPR_COLWAIT=19,SPR_COL=20,SPR_XWAIT=21,SPR_X=22,
 S0WAIT=23,S0=24,S1WAIT=25,S1=26,S2WAIT=27,S2=28,SP_DRAW=29,NEXT_SPR=30;
 reg [4:0] st=IDLE;reg [8:0] target;reg [7:0] map_y,scroll;reg [4:0] col;reg [7:0] attr,tcode;
 reg [7:0] a0,a1,a2;reg [15:0] base;reg [3:0] pix;reg [7:0] sy,sx,scode;reg [5:0] scol;reg [7:0] spr_off;
 reg [3:0] sp_row;reg half;reg signed [9:0] spr_x;
 wire [7:0] next_y=v==261?8'd0:v[7:0]+8'd1;
 wire [7:0] src_y=flip?8'hff-next_y:next_y;
 wire [7:0] bg_x=flip?8'hff-({col,3'b000}+{4'd0,pix}-scroll):({col,3'b000}+{4'd0,pix}-scroll);
 wire [2:0] bg_pen={a0[pix[2:0]],a1[pix[2:0]],a2[pix[2:0]]};
 wire [2:0] sp_pen={a2[pix[2:0]],a1[pix[2:0]],a0[pix[2:0]]};
 wire signed [9:0] sprite_y=flip?$signed({2'b0,sy}):10'sd240-$signed({2'b0,sy});
 wire signed [9:0] diff=$signed({1'b0,target})-sprite_y;
 wire signed [9:0] dx=spr_x+$signed({5'b0,(flip?(4'd15-{half,pix[2:0]}):{half,pix[2:0]})});
 wire [7:0] sprite_x_raw=flip?(8'd240-spr_q):(spr_q-8'd2);
 always @(posedge clk)begin
 write_en<=0;
 if(reset)begin st<=IDLE;overrun<=0;write_en<=0;end
 else begin
 if(ce_pix&&h==0)begin
 if(st!=IDLE)overrun<=1;
 st<=SCROLL_WAIT;target<=v==261?9'd0:v+1'b1;map_y<=src_y;col<=0;
 attr_addr<={1'b0,scroll_ctrl,src_y[7:3]};
 end else case(st)
 IDLE:;
 SCROLL_WAIT:st<=SCROLL_READ;
 SCROLL_READ:begin
 if(profile==1)scroll<=map_y[7:3]<4?0:map_y[7:3]<16?scroll0:scroll1;
 else scroll<=attr_q==2?scroll1+1'b1:attr_q==4?scroll0+1'b1:0;
 st<=TILE_A;
 end
 TILE_A:begin vram_addr<={col,map_y[7:3],1'b0};st<=TILE_AWAIT;end
 TILE_AWAIT:st<=TILE_ATTR;
 TILE_ATTR:begin attr<=vram_q;vram_addr[0]<=1;st<=TILE_CWAIT;end
 TILE_CWAIT:st<=TILE_CODE;
 TILE_CODE:begin tcode<=vram_q;base<={3'd0,attr[6:5],vram_q, map_y[2:0]};tile_addr<={3'd0,attr[6:5],vram_q,map_y[2:0]};st<=P0WAIT;end
 P0WAIT:st<=P0;
 P0:begin a0<=tile_q;tile_addr<=base+16'h2000;st<=P1WAIT;end
 P1WAIT:st<=P1;
 P1:begin a1<=tile_q;tile_addr<=base+16'h4000;st<=P2WAIT;end
 P2WAIT:st<=P2;
 P2:begin a2<=tile_q;pix<=0;st<=BG_DRAW;end
 BG_DRAW:begin
 write_en<=1;write_addr<={target[0],bg_x};write_pen<={1'b1,attr[7],attr[4:0],bg_pen};
 if(pix==7)begin if(col==31)begin spr_off<=8'h60;spr_addr<=11'h060;st<=SPR_YWAIT;end else begin col<=col+1'b1;st<=TILE_A;end end else pix<=pix+1'b1;
 end
 SPR_YWAIT:st<=SPR_Y;
 SPR_Y:begin sy<=spr_q;spr_addr<={3'd0,spr_off}+1'b1;st<=SPR_CWAIT;end
 SPR_CWAIT:st<=SPR_CODE;
 SPR_CODE:begin scode<=spr_q;spr_addr<={3'd0,spr_off}+2'd2;st<=SPR_COLWAIT;end
 SPR_COLWAIT:st<=SPR_COL;
 SPR_COL:begin scol<=spr_q[5:0];spr_trans_addr<=spr_q[5:0];spr_addr<={3'd0,spr_off}+2'd3;st<=SPR_XWAIT;end
 SPR_XWAIT:st<=SPR_X;
 SPR_X:begin
 if(diff<0||diff>=16||target>=256)st<=NEXT_SPR;
 else begin
 spr_x<=sprite_x_raw>248?$signed({2'b0,sprite_x_raw})-10'sd256:$signed({2'b0,sprite_x_raw});
 sp_row<=flip?4'd15-diff[3:0]:diff[3:0];half<=0;
 base<={3'd0,scode,1'b0,(flip?4'd15-diff[3:0]:diff[3:0])};
 sprite_addr<={3'd0,scode,1'b0,(flip?4'd15-diff[3:0]:diff[3:0])};st<=S0WAIT;
 end end
 S0WAIT:st<=S0;
 S0:begin a0<=sprite_q;sprite_addr<=base+16'h2000;st<=S1WAIT;end
 S1WAIT:st<=S1;
 S1:begin a1<=sprite_q;sprite_addr<=base+16'h4000;st<=S2WAIT;end
 S2WAIT:st<=S2;
 S2:begin a2<=sprite_q;pix<=0;st<=SP_DRAW;end
 SP_DRAW:begin
 if(dx>=0&&dx<256&&!spr_trans_q[sp_pen])begin write_en<=1;write_addr<={target[0],dx[7:0]};write_pen<={1'b0,scol,sp_pen};end
 if(pix==7)begin if(!half)begin half<=1;base<=base+16; sprite_addr<=base+16;st<=S0WAIT;end else st<=NEXT_SPR;end else pix<=pix+1'b1;
 end
 NEXT_SPR:begin if(spr_off==8'hfc)st<=IDLE;else begin spr_off<=spr_off+4;spr_addr<={3'd0,spr_off}+4;st<=SPR_YWAIT;end end
 default:st<=IDLE;
 endcase
 end
 end
endmodule
