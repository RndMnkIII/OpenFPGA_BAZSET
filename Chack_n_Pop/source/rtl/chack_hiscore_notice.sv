// SPDX-License-Identifier: GPL-3.0-or-later
// CRT-safe inline confirmation after actual hps_io NVRAM upload completes.
// Never announce success on merely pressing the button.
module chack_hiscore_notice(
 input logic clk_sys,ce_pixel,
 input logic [8:0] hpos,
 input logic [7:0] vpos,
 input logic saved,refused,
 output logic active,
 output logic [23:0] rgb
);
 logic [7:0] frames=0;
 logic is_error=0;
 always_ff @(posedge clk_sys) begin
  if(saved || refused)begin
   frames<=8'd120;
   is_error<=refused;
  end else if(ce_pixel && hpos==0 && vpos==0 && frames!=0)
   frames<=frames-1'b1;
 end
 localparam [127:0] OK="  SCORES SAVED  ";
 localparam [127:0] BAD=" SCORE NOT READY";
 wire in_box=frames!=0 && hpos>=9'd70 && hpos<9'd186 &&
             vpos>=8'd214 && vpos<8'd230;
 wire border=in_box && (hpos<9'd72 || hpos>=9'd184 || vpos<8'd216 || vpos>=8'd228);
 wire in_text=in_box && hpos>=9'd79 && hpos<9'd175 && vpos>=8'd218 && vpos<8'd226;
 wire [7:0] x=hpos-9'd79;
 // 8-bit unsigned strength reduction matches x/6 and x%6 exactly.
 wire [15:0] x_by_171={8'd0,x}*16'd171;
 wire [5:0] quotient=x_by_171[15:10];
 wire [4:0] col=quotient[4:0];
 wire [2:0] px=3'({2'b00,x}-{4'b0,quotient,2'b00}-{5'b0,quotient,1'b0});
 wire [2:0] py=3'(vpos-8'd218);
 reg [4:0] col_s1=0;
 reg [2:0] px_s1=0,py_s1=0;
 reg box_s1=0,border_s1=0,text_s1=0,error_s1=0;
 always_ff @(posedge clk_sys)begin
   col_s1<=col;px_s1<=px;py_s1<=py;
   box_s1<=in_box;border_s1<=border;text_s1<=in_text;error_s1<=is_error;
 end
 wire [127:0] line=is_error?BAD:OK;
 wire [7:0] ch=line[127-{col_s1[3:0],3'b0}-:8];
 wire [6:0] glyph=((ch>=8'h20)&&(ch<=8'h7f))?ch[6:0]-7'h20:0;
 (* ramstyle="M10K" *) logic [7:0] fontrom[0:767];
 initial $readmemh("rtl/font8x8.hex",fontrom);
 reg [6:0] glyph_s2=0;
 reg [2:0] px_s2=0,py_s2=0;
 reg box_s2=0,border_s2=0,text_s2=0,error_s2=0;
 always_ff @(posedge clk_sys)begin
   glyph_s2<=glyph;px_s2<=px_s1;py_s2<=py_s1;
   box_s2<=box_s1;border_s2<=border_s1;text_s2<=text_s1;error_s2<=error_s1;
 end
 logic [7:0] fontrow;
 logic [2:0] pxq;
 logic boxq,borderq,textq,errorq;
 always_ff @(posedge clk_sys) begin
  fontrow<=fontrom[{glyph_s2,py_s2}];
  pxq<=px_s2;boxq<=box_s2;borderq<=border_s2;
  textq<=text_s2;errorq<=error_s2;
 end
 assign active=boxq;
 assign rgb=borderq?(errorq?24'hff6666:24'hd9a441):
            (textq && fontrow[7-pxq])?(errorq?24'hffffff:24'h5de4ff):24'h080b18;
endmodule
