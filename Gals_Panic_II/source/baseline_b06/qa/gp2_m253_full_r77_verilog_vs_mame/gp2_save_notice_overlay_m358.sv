// M355 GP2 native in-game SAVE feedback: no CPU/audio/timing intervention.
// Render native 320x240 pixel-position popup; visible only while score timer > 0.
// Graphics are original source-only generated glyphs, NOT ROM assets.
module gp2_save_notice_overlay_m355(
 input wire [9:0] sx,sy,
 input wire [1:0] notice,
 input wire visible,
 output reg pixel_covered,
 output reg [23:0] pixel_rgb
);
 reg [3:0] ch;
 reg [9:0] ch_start;
 reg [2:0] glyph_x,glyph_y;
 reg [7:0] symbol;
 reg [4:0] font_bits;
 always @* begin
   pixel_covered=0;pixel_rgb=24'd0;ch=0;ch_start=107;
   glyph_x=0;glyph_y=0;symbol=" ";font_bits=0;
   if(visible&&notice!=0 && sx>=96&&sx<224&&sy>=8&&sy<32)begin
     pixel_covered=1;
     pixel_rgb=(notice==2'd1)?24'h081d20:24'h281505;
     if(sx==96||sx==223||sy==8||sy==31)
       pixel_rgb=(notice==2'd1)?24'h22d8b5:24'hffad40;
     if(sx>=107&&sx<203&&sy>=13&&sy<27)begin
       if(sx<119)begin ch=0;ch_start=107;end
       else if(sx<131)begin ch=1;ch_start=119;end
       else if(sx<143)begin ch=2;ch_start=131;end
       else if(sx<155)begin ch=3;ch_start=143;end
       else if(sx<167)begin ch=4;ch_start=155;end
       else if(sx<179)begin ch=5;ch_start=167;end
       else if(sx<191)begin ch=6;ch_start=179;end
       else begin ch=7;ch_start=191;end
       glyph_x=(sx-ch_start)>>1;
       glyph_y=(sy-13)>>1;
       case(ch)
         0:symbol="S";1:symbol="A";2:symbol="V";3:symbol="E";
         4:symbol=" ";
         5:if(notice==2'd1)symbol=8'h4f;else symbol=8'h45;
         6:if(notice==2'd1)symbol=8'h4b;else symbol=8'h52;
         7:if(notice==2'd1)symbol=8'h20;else symbol=8'h52;
       endcase
       case(symbol)
         "S":case(glyph_y)
           0:font_bits=5'b01111;1:font_bits=5'b10000;2:font_bits=5'b10000;
           3:font_bits=5'b01110;4:font_bits=5'b00001;5:font_bits=5'b00001;
           6:font_bits=5'b11110;default:font_bits=0;endcase
         "A":case(glyph_y)
           0:font_bits=5'b01110;1,2,4,5,6:font_bits=5'b10001;
           3:font_bits=5'b11111;default:font_bits=0;endcase
         "V":case(glyph_y)
           0,1,2,3,4:font_bits=5'b10001;5:font_bits=5'b01010;
           6:font_bits=5'b00100;default:font_bits=0;endcase
         "E":case(glyph_y)
           0,6:font_bits=5'b11111;3:font_bits=5'b11110;
           1,2,4,5:font_bits=5'b10000;default:font_bits=0;endcase
         "O":case(glyph_y)
           0,6:font_bits=5'b01110;
           1,2,3,4,5:font_bits=5'b10001;default:font_bits=0;endcase
         "K":case(glyph_y)
           0,6:font_bits=5'b10001;1,5:font_bits=5'b10010;
           2,4:font_bits=5'b10100;3:font_bits=5'b11000;
           default:font_bits=0;endcase
         "R":case(glyph_y)
           0,3:font_bits=5'b11110;1,2:font_bits=5'b10001;
           4:font_bits=5'b10100;5:font_bits=5'b10010;
           6:font_bits=5'b10001;default:font_bits=0;endcase
         default:font_bits=0;
       endcase
       if(glyph_x<5&&font_bits[4-glyph_x])
         pixel_rgb=24'hffffff;
     end
   end
 end
endmodule
