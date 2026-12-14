// LEAN ORIGINAL GALAXIAN BOARD specialization; retain only standard 2bpp modes 0..3.
// Do not use with derivative boards; same public ports for migration.
// Original independent two-bank scanline processor for an eight-object board.
// Base geometry/layout reference: BSD-3-Clause MAME galaxian.cpp, galaxian.h,
// galaxian_v.cpp pinned afb4e147df7f6bed9d872664387fe07bf7dbbf4d.
// No game images/programs or restricted HDL. Native unscaled coordinates.
// Object and graphics reads: one clock latency. Prepare next row, then commit
// at line boundary; start and commit must be on distinct clocks.
// Clear the inactive bank during visible time; hold descriptor issue until
// paint_enable (HBLANK in the board integration).
module bazset_shared_sprite_scanline #(parameter integer EXTERNAL_GFX=0)(
 input wire rack_mode,frogger,clk,reset,start,input wire [7:0] line_y,input wire flip_x,flip_y,
 input wire commit,input wire [7:0] commit_line,
 output reg busy,ready,underrun,output reg [7:0] ready_line,
 output wire [7:0] object_addr,input wire [7:0] object_data,
 input wire [3:0] gfx_mode,input wire [4:0] gfx_bank,output wire [14:0] gfx_addr,input wire [7:0] plane0,plane1,
 input wire [7:0] read_x,output wire [4:0] pixel,input wire paint_enable,input wire calipso,input wire three_bpp,input wire [7:0] plane2,input wire harem,ad2083,nam,input wire dual_sprite,input wire wide_bank,input wire board119,output wire gfx_request,input wire gfx_grant
);
 localparam IDLE=0,CLEAR=1,D0=2,D1=3,D2=4,D3=5,D4=6,CHECK=7,G0=8,G1=9,G2=10,DRAW=11,NEXT=12;
 reg [3:0] state;reg left_captured;assign gfx_request=state==G0||state==G1;wire go=EXTERNAL_GFX==0||gfx_grant;
 reg disp_bank,build_bank,display_valid,fx,fy;
 reg [7:0] y,clear_x,d0,d1,d2,d3;
 reg [2:0] sprite;
 reg [3:0] row,dx;
 reg [7:0] l0,l1,r0,r1;


 wire [1:0] off=(state==D1)?2'd1:(state==D2)?2'd2:(state==D3)?2'd3:2'd0;
 assign object_addr={3'b010,sprite,off};
 wire [7:0] sx0=d3+8'd1,sy0=8'd240-d0+((sprite<3)?8'd1:8'd0);
 wire [7:0] sx=fx?(8'd240-sx0):sx0,sy=fy?(8'd240-sy0):sy0;
 wire hflip=d1[6]^fx,vflip=d1[7]^fy;
 wire [8:0] ly={1'b0,y},sy9={1'b0,sy};
 wire visible_row=(ly>=sy9)&&(ly<sy9+9'd16);
 wire [3:0] delta=y[3:0]-sy[3:0];
 wire [7:0] mapped_sprite; bazset_gfx_code_mapper map(gfx_mode,gfx_bank,8'd0,8'd0,d1[5:0],d2,,mapped_sprite); assign gfx_addr={2'd0,mapped_sprite,row[3],(state==G1),row[2:0]};
 wire [3:0] gx=hflip?(4'd15-dx):dx;
 wire [2:0] bitno=3'd7-gx[2:0];
 wire [1:0] pen=gx[3]?{r0[bitno],r1[bitno]}:{l0[bitno],l1[bitno]};
 wire [8:0] px9={1'b0,sx}+{5'd0,dx};
 wire clip_ok=fx?(px9<9'd239):(px9>=9'd17&&px9<9'd256);
 wire [4:0] draw_color={d2[2:0],pen};
 // Read-first synchronous indexed bank combines both line buffers into one 512x8 M10K.
 // Clear/draw writes are exclusive by state; display reads observe prior bank on commit.
 wire store_we=!reset&&!commit&&(state==CLEAR||(state==DRAW&&pen!=0&&clip_ok));
 wire [7:0] store_wa=state==CLEAR?clear_x:px9[7:0];
 wire [7:0] store_wd=state==CLEAR?8'd0:{3'd0,draw_color};
 wire [7:0] store_q;
 reg sample_valid;
 bazset_m10k_sdp8 #(9) line_store(clk,store_we,1'b1,{build_bank,store_wa},{disp_bank,read_x},store_wd,store_q);
 always @(posedge clk) sample_valid<=!reset&&display_valid;
 assign pixel=sample_valid?store_q[4:0]:5'd0;
 always @(posedge clk) begin
   // Synchronous output. Invalid/late rows never expose old pixels.
   if(reset) begin
     state<=IDLE;left_captured<=0;busy<=0;ready<=0;underrun<=0;disp_bank<=0;build_bank<=1;
     display_valid<=0;ready_line<=0;fx<=0;fy<=0;y<=0;
     clear_x<=0;sprite<=0;d0<=0;d1<=0;d2<=0;d3<=0;row<=0;dx<=0;l0<=0;l1<=0;r0<=0;r1<=0;
   end else begin
     underrun<=0;
     if(commit) begin
       display_valid<=ready && ready_line==commit_line;
       if(ready && ready_line==commit_line) disp_bank<=build_bank;
       else underrun<=1;
       // A missed deadline drops the incomplete line; never swap stale data.
       ready<=0;busy<=0;state<=IDLE;
     end else case(state)
       IDLE: if(start && !ready) begin
         busy<=1;build_bank<=!disp_bank;y<=line_y;fx<=flip_x;fy<=flip_y;
         ready_line<=line_y;clear_x<=0;sprite<=3'd7;state<=CLEAR;
       end
       CLEAR: begin
         if(clear_x==8'hff) state<=D0;else clear_x<=clear_x+1'b1;
       end
       D0: if(paint_enable) state<=D1;
       D1: begin d0<=object_data;state<=D2;end
       D2: begin d1<=object_data;state<=D3;end
       D3: begin d2<=object_data;state<=D4;end
       D4: begin d3<=object_data;state<=CHECK;end
       CHECK: begin
         if(visible_row) begin row<=vflip?(4'd15-delta):delta;state<=G0;end
         else state<=NEXT;
       end
       G0: if(go)begin state<=G1;left_captured<=0;end
       G1: begin if(!left_captured)begin l0<=plane0;l1<=plane1;left_captured<=1;end if(go)state<=G2;end
       G2: begin r0<=plane0;r1<=plane1;dx<=0;state<=DRAW;end
       DRAW: begin
         // High-numbered descriptors drawn first; lower number wins overlap.
         // Transparent pen leaves previously written nonzero data untouched.
         if(dx==15) state<=NEXT;else dx<=dx+1'b1;
       end
       NEXT: begin
         if(sprite==0) begin busy<=0;ready<=1;state<=IDLE;end
         else begin sprite<=sprite-1'b1;state<=D0;end
       end
       default: begin state<=IDLE;busy<=0;ready<=0;end
     endcase
   end
 end
endmodule



