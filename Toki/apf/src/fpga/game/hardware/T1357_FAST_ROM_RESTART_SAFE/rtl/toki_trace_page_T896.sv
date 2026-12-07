// V3-255 passive overlay, normal gameplay path unchanged when disabled.
module toki_trace_page_T896(input wire clk,reset,frame_tick,enable,
 input wire [8:0] x,y,input wire [1087:0] live,
 output wire active,output reg [23:0] rgb);
reg [31:0] snap[0:33]; integer i;
always @(posedge clk)begin
 if(reset)for(i=0;i<34;i=i+1)snap[i]<=0;
 else if(frame_tick)for(i=0;i<34;i=i+1)snap[i]<=live[i*32+:32];
end
function automatic [63:0] hex8(input [31:0] n);
 integer k;reg [3:0] v;
 begin for(k=0;k<8;k=k+1)begin v=n[k*4+:4];hex8[k*8+:8]=(v<10)?(8'h30+v):(8'h41+v-10);end end
endfunction
function automatic [34:0] glyph(input [7:0] c);
 begin case(c)
8'h41: glyph=35'b01110100011000111111100011000110001;
8'h42: glyph=35'b11110100011000111110100011000111110;
8'h43: glyph=35'b01110100011000010000100001000101110;
8'h44: glyph=35'b11110100011000110001100011000111110;
8'h45: glyph=35'b11111100001000011110100001000011111;
8'h46: glyph=35'b11111100001000011110100001000010000;
8'h47: glyph=35'b01110100011000010111100011000101111;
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
8'h30: glyph=35'b01110100011001110101110011000101110;
8'h31: glyph=35'b00100011000010000100001000010001110;
8'h32: glyph=35'b01110100010000100010001000100011111;
8'h33: glyph=35'b11110000010000100110000010000111110;
8'h34: glyph=35'b00010001100101010010111110001000010;
8'h35: glyph=35'b11111100001111000001000010000111110;
8'h36: glyph=35'b01110100001000011110100011000101110;
8'h37: glyph=35'b11111000010001000100010000100001000;
8'h38: glyph=35'b01110100011000101110100011000101110;
8'h39: glyph=35'b01110100011000101111000010000101110;
8'h3a: glyph=35'b00000001000000000000001000000000000;
8'h2d: glyph=35'b00000000000000011111000000000000000;
8'h20: glyph=35'b00000000000000000000000000000000000;
 default:glyph=0;endcase end
endfunction
wire [8:0] yy=y-9'd16;
wire [4:0] row=yy[7:3],col=x[7:3];
wire [2:0] gx=x[2:0],gy=yy[2:0];
assign active=enable && x<256 && y>=16 && y<160;
reg [255:0] line;reg [7:0] ch;reg [34:0] g;reg ink;
always @* begin
 case(row)
0: line="TOKI T900 VIDEO TRACE HEX       ";
1: line={"FG CRC  ",hex8(snap[0]),"SPR CRC ",hex8(snap[1])};
2: line={"TXT CRC ",hex8(snap[2]),"PAL CRC ",hex8(snap[3])};
3: line={"CMP CRC ",hex8(snap[4]),"GFX CRC ",hex8(snap[5])};
4: line={"OAM CRC ",hex8(snap[6]),"PIXELS  ",hex8(snap[7])};
5: line={"COMMITS ",hex8(snap[8]),"INVALID ",hex8(snap[9])};
6: line={"BAD FRM ",hex8(snap[10]),"BAD XY  ",hex8(snap[11])};
7: line={"BG CRC  ",hex8(snap[12]),"RGB CRC ",hex8(snap[13])};
8: line={"FRAME   ",hex8(snap[14]),"FAULT   ",hex8(snap[15])};
9: line={"GFX REQ ",hex8(snap[16]),"GFX ACK ",hex8(snap[17])};
10: line={"SPR REQ ",hex8(snap[18]),"RGB REQ ",hex8(snap[19])};
11: line={"BG X    ",hex8(snap[20]),"BG Y    ",hex8(snap[21])};
12: line={"FG X    ",hex8(snap[22]),"FG Y    ",hex8(snap[23])};
13: line={"OAM ACK ",hex8(snap[24]),"OAM COPY",hex8(snap[25])};
14: line={"POST PCM",hex8(snap[26]),"CDC PCM ",hex8(snap[27])};
15: line={"GFX ADDR",hex8(snap[28]),"GFX DATA",hex8(snap[29])};
16: line={"BG SEEN ",hex8(snap[30]),"FG SEEN ",hex8(snap[31])};
17: line={"SPR SEEN",hex8(snap[32]),"ROM FLAG",hex8(snap[33])};
 default:line=0;endcase
 ch=line[255-col*8-:8];g=glyph(ch);ink=0;
 if(gx>=1 && gx<=5 && gy<7)ink=g[34-gy*5-(gx-1)];
 rgb=ink?(row==0?24'hffff60:24'he8ffff):24'h101b26;
end
endmodule
