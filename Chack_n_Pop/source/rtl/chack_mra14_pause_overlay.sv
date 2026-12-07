// SPDX-License-Identifier: GPL-3.0-or-later
// MRA14 V4 pause: all editable strings originate in the CRC-committed BZM1
// runtime parser. Compact native 256x224 geometry; no baked supporter ROM.
// Game Z80 halted independently of display's 6 MHz raster while paused.
module chack_mra14_pause_overlay(
 input logic clk_sys,ce_pixel,pause,ready,
 input logic [8:0] hpos,
 input logic [7:0] vpos,
 input logic [255:0] title_line,build_line,core_line,
 input logic [255:0] patreon_line,x_line,thanks_line,bug_line,
 input logic [255:0] style_background_line,style_card_line,
 input logic [255:0] style_border_line,style_text_line,
 input logic [255:0] style_dim_line,style_accent_line,
 input logic [255:0] style_layout_line,
 input logic [7:0] marquee_frames,
 input logic [7:0] beta_len,supporters_len,
 output wire [7:0] beta_idx,supporters_idx,
 input logic [7:0] beta_ch,supporters_ch,
 output logic overlay_on,
 output logic [23:0] overlay_rgb
);
 localparam [255:0] SPACES="                                ";
 localparam [255:0] L_DASH="--------------------------------";
 localparam [255:0] L_TEST="          BETA TESTERS          ";
 localparam [255:0] L_SUPPORT="       PATREON SUPPORTERS       ";
 localparam [255:0] L_THANKS="         SPECIAL THANKS         ";
 localparam [255:0] L_BUG="       BUGS? REPORT ON PATREON  ";
 localparam [255:0] L_MISSING="     MRA CREDITS NOT LOADED     ";
 function automatic [4:0] nibble(input logic [7:0] c);
  if(c>=8'h30 && c<=8'h39)nibble={1'b0,c-8'h30};
  else if(c>=8'h41 && c<=8'h46)nibble={1'b0,c-8'h37};
  else if(c>=8'h61 && c<=8'h66)nibble={1'b0,c-8'h57};
  else nibble=5'h10;
 endfunction
 function automatic [23:0] rgbhex(input logic [255:0] s,input logic [23:0] fallback);
  logic [23:0] c;
  logic bad;
  logic [4:0] n;
  integer k;
  begin
   c=0;bad=(s[255-:8]!=8'h23);
   for(k=1;k<=6;k=k+1) begin
    n=nibble(s[255-k*8-:8]);
    if(n[4])bad=1;
    c={c[19:0],n[3:0]};
   end
   rgbhex=bad?fallback:c;
  end
 endfunction
 wire [23:0] c_bg=rgbhex(style_background_line,24'h080b18);
 wire [23:0] c_card=rgbhex(style_card_line,24'h101522);
 wire [23:0] c_gold=rgbhex(style_border_line,24'hd9a441);
 wire [23:0] c_text=rgbhex(style_text_line,24'hf0e9d7);
 wire [23:0] c_dim=rgbhex(style_dim_line,24'h71798a);
 wire [23:0] c_cyan=rgbhex(style_accent_line,24'h5de4ff);
 // 32 cols *6 px =192, 16 rows *8 =128. 208x144 incl border.
 // Active raster x0..255, y16..239, hence box x24..231, y56..199.
 // Two CRT-safe MRA-defined layouts. Neither permits arbitrary edge placement.
 wire wide_layout=(style_layout_line[255-:8]==8'h63 &&
   style_layout_line[247-:8]==8'h6f &&
   style_layout_line[239-:8]==8'h6d &&
   style_layout_line[231-:8]==8'h70 &&
   style_layout_line[223-:8]==8'h61 &&
   style_layout_line[215-:8]==8'h63 &&
   style_layout_line[207-:8]==8'h74 &&
   style_layout_line[199-:8]==8'h2d);
 localparam integer TEXT_X=32,TEXT_Y=64;
 wire in_box=pause && hpos >= (wide_layout?9'd20:9'd24) &&
             hpos < (wide_layout?9'd236:9'd232) &&
             vpos >= (wide_layout?8'd52:8'd56) &&
             vpos < (wide_layout?8'd204:8'd200);
 wire in_border=in_box &&
     (hpos < (wide_layout?9'd22:9'd26) ||
      hpos >= (wide_layout?9'd234:9'd230) ||
      vpos < (wide_layout?8'd54:8'd58) ||
      vpos >= (wide_layout?8'd202:8'd198));
 wire in_text=in_box && hpos>=TEXT_X && hpos<TEXT_X+192 &&
              vpos>=TEXT_Y && vpos<TEXT_Y+128;
 wire [7:0] xx=hpos[7:0]-8'(TEXT_X);
 wire [7:0] yy=vpos-8'(TEXT_Y);
 // Exact strength reduction: floor(xx/6) == (xx*171)>>10, 0..255.
 // The two-stage lookup below replaces the measured 33.854 ns raster->
 // font BRAM critical path while retaining the 6MHz pixel CE cadence.
 wire [15:0] x_by_171={8'd0,xx}*16'd171;
 wire [5:0] cc=x_by_171[15:10];
 wire [2:0] cx=3'({2'b00,xx}-{4'b0,cc,2'b00}-{5'b0,cc,1'b0});
 wire [3:0] rr=yy[6:3];
 wire [2:0] cy=yy[2:0];
 reg [5:0] col_s1=0;
 reg [2:0] cx_s1=0,cy_s1=0;
 reg [3:0] row_s1=0;
 reg box_s1=0,border_s1=0,text_s1=0;
 always_ff @(posedge clk_sys)begin
   col_s1<=cc; cx_s1<=cx;cy_s1<=cy;row_s1<=rr;
   box_s1<=in_box;border_s1<=in_border;text_s1<=in_text;
 end
 logic [7:0] beta_frame=0,patreon_frame=0;
 logic [7:0] beta_shift=0,patreon_shift=0;
 always_ff @(posedge clk_sys) begin
  if(!pause || !ready) begin
   beta_frame<=0;patreon_frame<=0;beta_shift<=0;patreon_shift<=0;
  end else if(ce_pixel && hpos==0 && vpos==0) begin
   if(beta_frame+1 >= (marquee_frames==0?8'd12:marquee_frames)) begin
    beta_frame<=0;
    beta_shift <= (beta_len==0 || beta_shift+1>=beta_len)?0:beta_shift+1;
   end else beta_frame<=beta_frame+1;
   if(patreon_frame+1 >= (marquee_frames==0?8'd12:marquee_frames)) begin
    patreon_frame<=0;
    patreon_shift <= (supporters_len==0 || patreon_shift+1>=supporters_len)?0:patreon_shift+1;
   end else patreon_frame<=patreon_frame+1;
  end
 end
 wire [8:0] bi_sum={1'b0,beta_shift}+{3'b0,col_s1};
 wire [8:0] pi_sum={1'b0,patreon_shift}+{3'b0,col_s1};
 // Bounded six-subtract modulus: correct even for a single-letter tester.
 // Prior donor one-subtraction wraps incorrectly if length < 32.
 function automatic [7:0] ring_index(input logic [8:0] sum,input logic [7:0] len);
   logic [8:0] t;
   logic [13:0] quantum;
   integer k;
   begin
    t=sum;
    if(len==0) ring_index=0;
    else begin
     for(k=5;k>=0;k=k-1) begin
       quantum={6'd0,len}<<k;
       if(t>=quantum) t=t-quantum[8:0];
     end
     ring_index=t[7:0];
    end
   end
 endfunction
 // Separate the variable-length scrolling index from the glyph mux.
 // TimeQuest measured beta_shift[0] -> glyph_s2[6] at 20.272ns;
 // this 48MHz stage splits that path while remaining inside one 6MHz CE.
 reg [7:0] beta_index_s2=0,supporter_index_s2=0;
 reg [5:0] col_prechar_s2=0;
 reg [2:0] cx_prechar_s2=0,cy_prechar_s2=0;
 reg [3:0] row_prechar_s2=0;
 reg box_prechar_s2=0,border_prechar_s2=0,text_prechar_s2=0;
 always_ff @(posedge clk_sys)begin
   beta_index_s2<=ring_index(bi_sum,beta_len);
   supporter_index_s2<=ring_index(pi_sum,supporters_len);
   col_prechar_s2<=col_s1;
   cx_prechar_s2<=cx_s1;cy_prechar_s2<=cy_s1;row_prechar_s2<=row_s1;
   box_prechar_s2<=box_s1;border_prechar_s2<=border_s1;
   text_prechar_s2<=text_s1;
 end
 assign beta_idx=beta_index_s2;
 assign supporters_idx=supporter_index_s2;
 logic [255:0] line;
 always_comb begin
  line=SPACES;
  if(!ready)begin
   if(row_prechar_s2==4'd7)line=L_MISSING;
  end else begin
   case(row_prechar_s2)
    4'd0:line=title_line;
    4'd1:line=L_DASH;
    4'd2:line=build_line;
    4'd3:line=core_line;
    4'd4:line=patreon_line;
    4'd5:line=x_line;
    4'd6:line=L_DASH;
    4'd7:line=L_TEST;
    4'd9:line=L_SUPPORT;
    4'd11:line=L_THANKS;
    4'd12:line=thanks_line;
    4'd13:line=L_BUG;
    4'd14:line=bug_line;
    4'd15:line=patreon_line;
    default:line=SPACES;
   endcase
  end
 end
 wire [7:0] static_char=line[255-{col_prechar_s2[4:0],3'b000}-:8];
 wire [7:0] selected_char=(ready && row_prechar_s2==4'd8)?beta_ch:
                         (ready && row_prechar_s2==4'd10)?supporters_ch:static_char;
 wire [6:0] glyph=(selected_char>=8'h20 && selected_char<=8'h7f)?
    selected_char[6:0]-7'h20:7'd0;
 (* ramstyle="M10K" *) logic [7:0] font_rom[0:767];
 initial $readmemh("rtl/font8x8.hex",font_rom);
 // Stage 2: text-line mux and glyph decode can no longer be in the
 // same setup path as raster division and the synchronous font BRAM.
 reg [6:0] glyph_s2=0;
 reg [2:0] cx_s2=0,cy_s2=0;
 reg [3:0] row_s2=0;
 reg box_s2=0,border_s2=0,text_s2=0;
 always_ff @(posedge clk_sys)begin
   glyph_s2<=glyph;cx_s2<=cx_prechar_s2;cy_s2<=cy_prechar_s2;
   row_s2<=row_prechar_s2;
   box_s2<=box_prechar_s2;border_s2<=border_prechar_s2;
   text_s2<=text_prechar_s2;
 end
 logic [7:0] font_row;
 logic [2:0] cx_d;
 logic [3:0] rr_d;
 logic in_box_d,in_border_d,in_text_d;
 // Stage 3: one synchronous FPGA font BRAM read.
 always_ff @(posedge clk_sys)begin
   font_row<=font_rom[{glyph_s2,cy_s2}];
   cx_d<=cx_s2;rr_d<=row_s2;
   in_box_d<=box_s2;in_border_d<=border_s2;in_text_d<=text_s2;
 end
 wire dot=in_text_d && font_row[7-cx_d];
 wire [23:0] fg=(rr_d==0 || rr_d==7 || rr_d==9 || rr_d==11)?c_gold:
                (rr_d==1 || rr_d==6)?c_dim:
                (rr_d==8 || rr_d==10)?c_text:
                (rr_d==4 || rr_d==5 || rr_d==13 || rr_d==15)?c_cyan:c_text;
 assign overlay_on=in_box_d;
 assign overlay_rgb=in_border_d?c_gold:
                    dot?fg:(!in_text_d?c_bg:c_card);
endmodule
