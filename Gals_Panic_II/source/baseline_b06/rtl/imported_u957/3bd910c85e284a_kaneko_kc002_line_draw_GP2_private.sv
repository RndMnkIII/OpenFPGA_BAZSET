// Bonk KC002 double-line renderer: display one line while drawing the next.
`timescale 1ns/1ps
`default_nettype none
module kaneko_kc002_line_draw_GP2_private #(parameter int unsigned H_VIS=320,parameter int unsigned SPRITES=1024)(
 input wire clk,input wire rst,input wire tier_mode,input wire[17:0] sprite_elements,
 input wire ce,input wire start,input wire draw_bank,
 input wire [9:0] line_y,input wire [10:0] sprite_count,output logic busy,output logic done,
 output logic [9:0] tbl_addr,input wire [63:0] tbl_data,
 output logic [24:0] rom_addr,input wire [7:0] rom_data,
 input wire [9:0] clip_x0,input wire [9:0] clip_x1,
 input wire front_bank,input wire [8:0] rd_x,output logic [15:0] rd_word);
 logic [H_VIS-1:0] used;logic bank_q;
 logic mem_we;logic[8:0]mem_waddr;logic[15:0]mem_wdata;wire[15:0]line0_q,line1_q;
 kaneko_dp16 #(.AW(9),.DEPTH(H_VIS)) u_line0(.clk(clk),.we(mem_we&&!bank_q),.waddr(mem_waddr),.wdata(mem_wdata),.raddr(rd_x),.rdata(line0_q));
 kaneko_dp16 #(.AW(9),.DEPTH(H_VIS)) u_line1(.clk(clk),.we(mem_we&& bank_q),.waddr(mem_waddr),.wdata(mem_wdata),.raddr(rd_x),.rdata(line1_q));
 typedef enum logic[2:0]{IDLE,CLEAR,PRIME,SCAN,DRAW,FLUSH} st_t;st_t st;
 logic[8:0]clr_x;logic[10:0]index;logic[3:0]xx;logic last_sprite;
 logic[16:0]code;logic[5:0]colour;logic[1:0]prio;logic flipx,flipy;logic signed[9:0]sx,sy;
 // Blood Warrior has 0x1e000 256-byte KC-002 sprites = 30 MiB.
 // MAME galpani2.cpp sprite ROM region = 0x480000 bytes,
 // each KC002 16x16x8 tile = 0x100 bytes => 0x4800 gfx elements.
 // kaneko_spr.cpp original MAME get_data(code % gfx->elements()).
 // Binary constant reduction, THREE comparisons, avoids large divider.
 function automatic [16:0] gp2_code_mod_tiles(input [16:0] c);
    reg [16:0] w;
    begin
      w=c;
      if(w>=17'h12000)w=w-17'h12000; // subtract 4*0x4800
      if(w>=17'h09000)w=w-17'h09000; // subtract 2*0x4800
      if(w>=17'h04800)w=w-17'h04800; // subtract 1*0x4800
      gp2_code_mod_tiles=w;
    end
 endfunction
 wire signed[10:0]ty={tbl_data[46],tbl_data[46:37]},ty1=ty+11'sd15;
 wire on_line=($signed({1'b0,line_y})>=ty)&&($signed({1'b0,line_y})<=ty1);
 wire signed[10:0]dx=sx+$signed({7'd0,xx});wire[3:0]fy=$unsigned($signed({1'b0,line_y})-sy);
 wire[3:0]px=flipx?~xx:xx,py=flipy?~fy:fy;
 // MAME KC002 layout_16x16x8 is four 8x8 byte blocks: TL,TR,BL,BR.
 // Byte address = py3*128 + px3*64 + py[2:0]*8 + px[2:0].
 wire[7:0]in_tile={py[3],px[3],py[2:0],px[2:0]};
 // U103 timing experiment: code and sprite ROM size stable for the entire
 // sprite; calculate modulo while accepting descriptor in SCAN, NOT per pixel.
 wire[23:0] vu_preload_addr;
 wire vu_preload_invalid;
 reg[16:0] vu_code_q;
 reg vu_invalid_q;
 kaneko_unified_vu002_sprite_addr u_vu_preload(
   .code(tbl_data[16:0]),.sprite_elements(sprite_elements),
   .fine_x(4'd0),.fine_y(4'd0),.flip_x(1'b0),.flip_y(1'b0),
   .rom_addr(vu_preload_addr),.nibble_hi(),
   .invalid_elements(vu_preload_invalid));
 wire[3:0] vu_x=flipx?~xx:xx,vu_y=flipy?~fy:fy;
 wire[6:0] vu_offset={vu_y[3],vu_x[3],vu_y[2:0],vu_x[2:1]};
 wire[23:0] vu_rom_addr=vu_invalid_q?24'd0:{vu_code_q,vu_offset};
 wire vu_nibble_hi=~vu_x[0];
 wire vu_invalid=vu_invalid_q;
 wire[3:0] vu_nibble=vu_nibble_hi?rom_data[7:4]:rom_data[3:0];
 wire[7:0] draw_pixel=tier_mode?{4'd0,vu_nibble}:rom_data;
 wire in_x=(dx>=$signed({1'b0,clip_x0}))&&(dx<=$signed({1'b0,clip_x1}))&&(dx>=0)&&(dx<H_VIS);
 always_comb begin
  rom_addr=tier_mode?{1'b0,vu_rom_addr}:{gp2_code_mod_tiles(code),in_tile};
  // During SCAN prefetch the next descending record while consuming this one.
  tbl_addr=(st==SCAN&&index!=0)?10'(index-1'b1):10'(index);
 end
 always_ff @(posedge clk)begin
  rd_word<=front_bank?line1_q:line0_q;done<=0;mem_we<=0;
  if(rst)begin vu_code_q<=0;vu_invalid_q<=1'b0; st<=IDLE;busy<=0;used<='0;bank_q<=0;last_sprite<=0;code<=0;colour<=0;prio<=0;flipx<=0;flipy<=0;sx<=0;sy<=0;xx<=0;clr_x<=0;index<=0;end else begin
   // port_ready/ce and rom_data describe the CURRENT rom_addr beat. Commit the
   // current pixel directly; staging x/metadata by one cycle shifts sprite data
   // left because xx/rom_addr have already advanced on the following ready beat.
   if(ce&&st==DRAW&&in_x&&draw_pixel!=0&&!used[dx[8:0]])begin mem_we<=1;mem_waddr<=dx[8:0];mem_wdata<=tier_mode?{prio,4'b0000,colour,draw_pixel[3:0]}:{prio,colour,draw_pixel};used[dx[8:0]]<=1;end
   case(st)
    IDLE:if(start)begin busy<=1;bank_q<=draw_bank;clr_x<=0;st<=CLEAR;end
    CLEAR:begin mem_we<=1;mem_waddr<=clr_x;mem_wdata<=0;used[clr_x]<=0;if(clr_x==H_VIS-1)begin if(sprite_count==0)begin busy<=0;done<=1;st<=IDLE;end else begin index<=sprite_count-1;st<=PRIME;end end else clr_x<=clr_x+1'b1;end
    PRIME:st<=SCAN; // synchronous table read for the last record
    // BONK-099: MAME still parses the 888 unused zero records, but Bonk tile 0
    // is 256 bytes of transparent pen 0.  Drawing those records consumed over
    // 37k clocks on scanlines 0-15 against a 3072-clock line deadline and made
    // the front line buffer repeat stale sprite fragments.  Skip any wrapped
    // code selecting that physically all-zero tile; visible output is identical.
    SCAN:if(on_line&&(tier_mode||(gp2_code_mod_tiles(tbl_data[16:0])!=17'd0)))begin
      vu_code_q<=vu_preload_addr[23:7];vu_invalid_q<=vu_preload_invalid;code<=tbl_data[16:0];colour<=tbl_data[22:17];prio<=tbl_data[24:23];flipx<=tbl_data[25];flipy<=tbl_data[26];sx<=tbl_data[36:27];sy<=tbl_data[46:37];xx<=0;last_sprite<=(index==0);
      if(index!=0)index<=index-1'b1;st<=DRAW;
     end else if(index==0)st<=FLUSH;else index<=index-1'b1;
    DRAW:if(ce)begin if(xx==15)begin if(last_sprite)st<=FLUSH;else st<=SCAN;end else xx<=xx+1'b1;end
    FLUSH:begin busy<=0;done<=1;st<=IDLE;end
    default:st<=IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
