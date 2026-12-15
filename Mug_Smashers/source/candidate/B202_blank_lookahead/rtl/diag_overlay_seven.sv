// B176 generic same-clock diagnostic renderer. Five registered pixel stages, seven pages.
// Caller must delay CE/HS/VS/DE five SYS clocks alongside RGB.
// All telemetry pages are same-clock; capture one coherent selected page per frame.
module diag_overlay_seven #(
 parameter [31:0] BUILD_ID=32'h0, parameter integer VIS_Y_START=8, CELL_W=8, CELL_H=8, LEFT_MARGIN=16, VIS_X_START=0,
 parameter [7*24*20*8-1:0] LABELS=0
)(
 input wire clk,cold_reset,ce,de,input wire [8:0] x,y,
 input wire [23:0] game_rgb,input wire [2:0] page_req,input wire freeze_req,
 input wire [6:0] src_clk,src_reset,input wire [7*816-1:0] live_pages,
 output reg [23:0] rgb,output reg [2:0] active_page,
 output reg snapshot_valid,output reg [31:0] snapshot_seq
);
 reg [815:0] screen;
 reg frozen;
 wire frame_start=ce&&x==0&&y==0;
 wire [2:0] wanted=page_req;
 always @(posedge clk) begin
  if(cold_reset)begin active_page<=0;screen<=0;snapshot_valid<=0;snapshot_seq<=0;frozen<=0;end
  else if(frame_start)begin
   active_page<=wanted;frozen<=freeze_req;
   if(wanted==0)snapshot_valid<=0;
   else if(wanted!=active_page||!freeze_req||!snapshot_valid)begin
    case(wanted)
     1:screen<=live_pages[0*816+:816];
     2:screen<=live_pages[1*816+:816];
     3:screen<=live_pages[2*816+:816];
     4:screen<=live_pages[3*816+:816];
     5:screen<=live_pages[4*816+:816];
     6:screen<=live_pages[5*816+:816];
     7:screen<=live_pages[6*816+:816];
     default:screen<=0;
    endcase
    snapshot_valid<=1;snapshot_seq<=snapshot_seq+1'b1;
   end
  end
 end
 function automatic [7:0] hexchar(input [3:0] n);hexchar=n<10?8'h30+n:8'h41+n-10;endfunction
 function automatic [34:0] glyph(input [7:0] c);
 begin case(c)
 8'h30: glyph=35'b01110100011001110101110011000101110;
8'h31: glyph=35'b00100011000010000100001000010001110;
8'h32: glyph=35'b01110100010000100010001000100011111;
8'h33: glyph=35'b11110000010000101110000010000111110;
8'h34: glyph=35'b00010001100101010010111110001000010;
8'h35: glyph=35'b11111100001000011110000010000111110;
8'h36: glyph=35'b01110100001000011110100011000101110;
8'h37: glyph=35'b11111000010001000100010000100001000;
8'h38: glyph=35'b01110100011000101110100011000101110;
8'h39: glyph=35'b01110100011000101111000010000101110;
8'h41: glyph=35'b01110100011000111111100011000110001;
8'h42: glyph=35'b11110100011000111110100011000111110;
8'h43: glyph=35'b01111100001000010000100001000001111;
8'h44: glyph=35'b11110100011000110001100011000111110;
8'h45: glyph=35'b11111100001000011110100001000011111;
8'h46: glyph=35'b11111100001000011110100001000010000;
8'h47: glyph=35'b01111100001000010111100011000101111;
8'h48: glyph=35'b10001100011000111111100011000110001;
8'h49: glyph=35'b01110001000010000100001000010001110;
8'h4a: glyph=35'b00111000100001000010100101001001100;
8'h4b: glyph=35'b10001100101010011000101001001010001;
8'h4c: glyph=35'b10000100001000010000100001000011111;
8'h4d: glyph=35'b10001110111010110101100011000110001;
8'h4e: glyph=35'b10001110011010110011100011000110001;
8'h4f: glyph=35'b01110100011000110001100011000101110;
8'h50: glyph=35'b11110100011000111110100001000010000;
8'h51: glyph=35'b01110100011000110001101011001001101;
8'h52: glyph=35'b11110100011000111110101001001010001;
8'h53: glyph=35'b01111100001000001110000010000111110;
8'h54: glyph=35'b11111001000010000100001000010000100;
8'h55: glyph=35'b10001100011000110001100011000101110;
8'h56: glyph=35'b10001100011000110001100010101000100;
8'h57: glyph=35'b10001100011000110101101011101110001;
8'h58: glyph=35'b10001100010101000100010101000110001;
8'h59: glyph=35'b10001100010101000100001000010000100;
8'h5a: glyph=35'b11111000010001000100010001000011111;
8'h2d: glyph=35'b00000000000000011111000000000000000;
8'h3a: glyph=35'b00000001000010000000001000010000000;
8'h2f: glyph=35'b00001000010001000100010001000010000;
8'h21: glyph=35'b00100001000010000100001000000000100;
 default:glyph=0;endcase end endfunction

 // ROM indexed by page, text row and column. Static dimensions avoid
 // runtime multiplication and a huge variable-width LABELS barrel shifter.
 (* ramstyle = "M10K" *) reg [7:0] label_rom[0:5599];
 integer i,p,r,c;
 reg [287:0] title_line;
 initial begin
  if(CELL_W!=8||CELL_H!=8||VIS_X_START!=0||LEFT_MARGIN!=16||VIS_Y_START!=8)
   $fatal(1,"B167 fixed 8x8 geometry required");
  for(i=0;i<2800;i=i+1)label_rom[i]=8'h20;
  for(i=2800;i<5600;i=i+1)label_rom[i]=8'h20;
  for(p=1;p<=7;p=p+1)begin
   case(p)
    1:title_line="BAZSET DIAG 1 BOOT                  ";
    2:title_line="BAZSET DIAG 2 GRAPHICS              ";
    3:title_line="BAZSET DIAG 3 SPRITES               ";
    4:title_line="BAZSET DIAG 4 SOUND                 ";
    5:title_line="BAZSET DIAG 5 MEMORY                ";
    6:title_line="BAZSET DIAG 6 CPU PROGRESS          ";
    7:title_line="BAZSET DIAG 7 MEMORY INTEGRITY      ";
   endcase
   for(c=0;c<32;c=c+1)label_rom[(p-1)*800+c]=title_line[(35-c)*8+:8];
   for(r=0;r<24;r=r+1)for(c=0;c<20;c=c+1)
    label_rom[(p-1)*800+(r+1)*32+c]=LABELS[((p-1)*24+r)*160+(19-c)*8+:8];
  end
 end
 // Stage 1: coordinates, page, status and source pixel.
 reg [5:0] col1,row1;reg [2:0] gx1,gy1;
 reg [7:0] label_row1;
 reg [7:0] page_base;
 wire [6:0] row_offset=(y[8:3]==6'd2)?7'd0:({1'b0,y[8:3]}-7'd4);
 always @* case(active_page)
  1:page_base=0;2:page_base=25;3:page_base=50;4:page_base=75;5:page_base=100;6:page_base=125;7:page_base=150;
  default:page_base=0;
 endcase
 reg show1,inside1,v1,f1;reg [31:0] seq1;reg [23:0] game1;
 always @(posedge clk)begin
  if(cold_reset)begin col1<=0;row1<=0;gx1<=0;gy1<=0;label_row1<=0;show1<=0;inside1<=0;v1<=0;f1<=0;seq1<=0;game1<=0;end
  else begin
   col1<=x[8:3]-6'd2;row1<=y[8:3]-6'd1;gx1<=x[2:0];gy1<=y[2:0];label_row1<=page_base+row_offset;
   show1<=active_page!=0&&de; inside1<=x>=16&&x<304&&y>=16&&y<232;
   v1<=snapshot_valid;f1<=frozen;seq1<=snapshot_seq;game1<=game_rgb;
  end
 end
 // Stage 2: synchronous label ROM and a bounded 24-to-one field mux.
 reg [7:0] label2;reg [33:0] field2;
 reg [5:0] col2,row2;reg [2:0] gx2,gy2;
 reg show2,inside2,v2,f2;reg [31:0] seq2;reg [23:0] game2;
 always @(posedge clk)begin
  if ({label_row1,col1[4:0]} < 13'd5600) label2<=label_rom[{label_row1,col1[4:0]}];
  else label2<=8'h20;
  case(row1)
   4:field2<=screen[0*34+:34];
   5:field2<=screen[1*34+:34];
   6:field2<=screen[2*34+:34];
   7:field2<=screen[3*34+:34];
   8:field2<=screen[4*34+:34];
   9:field2<=screen[5*34+:34];
   10:field2<=screen[6*34+:34];
   11:field2<=screen[7*34+:34];
   12:field2<=screen[8*34+:34];
   13:field2<=screen[9*34+:34];
   14:field2<=screen[10*34+:34];
   15:field2<=screen[11*34+:34];
   16:field2<=screen[12*34+:34];
   17:field2<=screen[13*34+:34];
   18:field2<=screen[14*34+:34];
   19:field2<=screen[15*34+:34];
   20:field2<=screen[16*34+:34];
   21:field2<=screen[17*34+:34];
   22:field2<=screen[18*34+:34];
   23:field2<=screen[19*34+:34];
   24:field2<=screen[20*34+:34];
   25:field2<=screen[21*34+:34];
   26:field2<=screen[22*34+:34];
   27:field2<=screen[23*34+:34];
   default:field2<=0;
  endcase
  if(cold_reset)begin col2<=0;row2<=0;gx2<=0;gy2<=0;show2<=0;inside2<=0;v2<=0;f2<=0;seq2<=0;game2<=0;end
  else begin col2<=col1;row2<=row1;gx2<=gx1;gy2<=gy1;show2<=show1;inside2<=inside1;v2<=v1;f2<=f1;seq2<=seq1;game2<=game1;end
 end
 // Stage 3: character and color.
 reg [7:0] ch3;reg [23:0] ink3,game3;reg show3,inside3;reg [2:0] gx3,gy3;
 reg [7:0] ch_next;reg [23:0] ink_next;reg [287:0] line_text;
 always @*begin
  ch_next=8'h20;ink_next=24'hE8F0FF;line_text=0;
  if(row2==1)begin ch_next=col2<32?label2:8'h20;ink_next=24'h70E0FF;end
  else if(row2==2)begin
   line_text="BUILD:          SEQ:                ";
   if(col2<36)ch_next=line_text[(35-col2)*8+:8];
   if(col2>=6&&col2<14)ch_next=hexchar(BUILD_ID[(13-col2)*4+:4]);
   if(col2>=20&&col2<28)ch_next=hexchar(seq2[(27-col2)*4+:4]);
  end else if(row2==3)begin
   if(!v2)line_text="WAIT SNAPSHOT - NO DATA             ";
   else if(f2)line_text="FROZEN  HEX  ! FAULT  - UNAVAILABLE ";
   else line_text="LIVE    HEX  ! FAULT  - UNAVAILABLE ";
   if(col2<36)ch_next=line_text[(35-col2)*8+:8];ink_next=24'hFFD070;
  end else if(row2>=4&&row2<28)begin
   if(col2<20)ch_next=label2;
   else if(col2==22)ch_next=v2&&field2[32]&&field2[33]?8'h21:8'h20;
   else if(col2>=24&&col2<32)ch_next=v2&&field2[32]?hexchar(field2[(31-col2)*4+:4]):8'h2d;
   if(!v2||!field2[32])ink_next=24'h8290A0;
   else if(field2[33])ink_next=24'hFF7070;
  end
 end
 always @(posedge clk)begin
  if(cold_reset)begin ch3<=0;ink3<=0;game3<=0;show3<=0;inside3<=0;gx3<=0;gy3<=0;end
  else begin ch3<=ch_next;ink3<=ink_next;game3<=game2;show3<=show2;inside3<=inside2;gx3<=gx2;gy3<=gy2;end
 end
 // Stage 4: character glyph. Stage 5: pixel selection.
 reg [34:0] bits4;reg [23:0] ink4,game4;reg show4,inside4;reg [2:0] gx4,gy4;
 always @(posedge clk)begin
  if(cold_reset)begin bits4<=0;ink4<=0;game4<=0;show4<=0;inside4<=0;gx4<=0;gy4<=0;end
  else begin bits4<=glyph(ch3);ink4<=ink3;game4<=game3;show4<=show3;inside4<=inside3;gx4<=gx3;gy4<=gy3;end
 end
 always @(posedge clk)begin
  if(cold_reset)rgb<=0;
  else if(!show4)rgb<=game4;
  else if(inside4&&gx4>=1&&gx4<=5&&gy4<7&&bits4[34-gy4*5-(gx4-1)])rgb<=ink4;
  else rgb<=24'h081020;
 end
endmodule
