// Bonk KC002 double-line renderer: display one line while drawing the next.
`timescale 1ns/1ps
`default_nettype none
module kaneko_kc002_line_draw #(parameter int unsigned H_VIS=320,parameter int unsigned SPRITES=1024)(
 input wire clk,input wire rst,input wire ce,input wire start,input wire draw_bank,
 input wire [9:0] line_y,input wire [10:0] sprite_count,output logic busy,output logic done,
 output logic [9:0] tbl_addr,input wire [63:0] tbl_data,
 output logic [24:0] rom_addr,input wire [7:0] rom_data,
 input wire [9:0] clip_x0,input wire [9:0] clip_x1,
 input wire front_bank,input wire [8:0] rd_x,output logic [15:0] rd_word);
 logic bank_q;
 logic mem_we;logic[8:0]mem_waddr;logic[15:0]mem_wdata;wire[15:0]line0_q,line1_q;
 // Full address-space depth is necessary for reliable M10K inference.
 // Native CLEAR/DRAW still only writes x < H_VIS (320).
 kaneko_dp16 #(.AW(9),.DEPTH(1<<9)) u_line0(.clk(clk),.we(mem_we&&!bank_q),.waddr(mem_waddr),.wdata(mem_wdata),.raddr(rd_x),.rdata(line0_q));
 kaneko_dp16 #(.AW(9),.DEPTH(1<<9)) u_line1(.clk(clk),.we(mem_we&& bank_q),.waddr(mem_waddr),.wdata(mem_wdata),.raddr(rd_x),.rdata(line1_q));
 typedef enum logic[2:0]{IDLE,CLEAR,PRIME,SCAN,DRAW,FLUSH} st_t;st_t st;
 logic[8:0]clr_x;logic[10:0]index;logic[3:0]xx;logic last_sprite;
 logic[16:0]code;logic[5:0]colour;logic[1:0]prio;logic flipx,flipy;logic signed[9:0]sx,sy;
 // Blood Warrior has 0x1e000 256-byte KC-002 sprites = 30 MiB.
 function automatic [16:0] bloodwar_code(input [16:0] c);
    bloodwar_code = {(&c[16:13]) ? 4'd0 : c[16:13], c[12:0]};
 endfunction
 wire [16:0] wrapped_tbl_code = bloodwar_code(tbl_data[16:0]);
 // Exact delta range: unsigned line 0..1023 minus signed sprite Y -512..511
 // gives -511..1535. A negative delta wraps above 1536, never into 0..15.
 // One 11-bit subtraction and high-bit reduction replace add+two compares.
 wire [10:0] line_delta={1'b0,line_y}-{tbl_data[46],tbl_data[46:37]};
 wire on_line=~|line_delta[10:4];
 wire signed[10:0]dx=sx+$signed({7'd0,xx});wire[3:0]fy=$unsigned($signed({1'b0,line_y})-sy);
 wire[3:0]px=flipx?~xx:xx,py=flipy?~fy:fy;
 // MAME KC002 layout_16x16x8 is four 8x8 byte blocks: TL,TR,BL,BR.
 // Byte address = py3*128 + px3*64 + py[2:0]*8 + px[2:0].
 wire[7:0]in_tile={py[3],px[3],py[2:0],px[2:0]};
 wire in_x=(dx>=$signed({1'b0,clip_x0}))&&(dx<=$signed({1'b0,clip_x1}))&&(dx>=0)&&(dx<H_VIS);
 // First opaque pixel wins. The bitmap is cleared in complete 8-pixel
 // groups during the already-existing CLEAR pass, so no global RAM reset
 // is necessary. Each draw read/modify/write uses the current x coordinate.
 wire [7:0] used_group;
 wire used_here=used_group[dx[2:0]];
 wire set_used=ce&&st==DRAW&&in_x&&rom_data!=0&&!used_here;
 wire clear_group=(st==CLEAR&&clr_x[2:0]==0);
 wire used_write=!rst&&(clear_group||set_used);
 wire [5:0] used_addr=clear_group?clr_x[8:3]:dx[8:3];
 wire [7:0] used_wdata=clear_group?8'd0:(used_group|(8'b1<<dx[2:0]));
 bw_kc002_used_mlab usedmap(.clk(clk),.rst(rst),.write_en(used_write),.write_addr(used_addr),
   .read_addr(dx[8:3]),.write_data(used_wdata),.read_data(used_group));
 always_comb begin
  rom_addr={code,in_tile};
  // During SCAN prefetch the next descending record while consuming this one.
  tbl_addr=(st==SCAN&&index!=0)?10'(index-1'b1):10'(index);
 end
 always_ff @(posedge clk)begin
  rd_word<=front_bank?line1_q:line0_q;done<=0;mem_we<=0;
  if(rst)begin st<=IDLE;busy<=0;bank_q<=0;last_sprite<=0;code<=0;colour<=0;prio<=0;flipx<=0;flipy<=0;sx<=0;sy<=0;xx<=0;clr_x<=0;index<=0;end else begin
   // port_ready/ce and rom_data describe the CURRENT rom_addr beat. Commit the
   // current pixel directly; staging x/metadata by one cycle shifts sprite data
   // left because xx/rom_addr have already advanced on the following ready beat.
   if(set_used)begin mem_we<=1;mem_waddr<=dx[8:0];mem_wdata<={prio,colour,rom_data};end
   case(st)
    IDLE:if(start)begin busy<=1;bank_q<=draw_bank;clr_x<=0;st<=CLEAR;end
    CLEAR:begin mem_we<=1;mem_waddr<=clr_x;mem_wdata<=0;if(clr_x==H_VIS-1)begin if(sprite_count==0)begin busy<=0;done<=1;st<=IDLE;end else begin index<=sprite_count-1;st<=PRIME;end end else clr_x<=clr_x+1'b1;end
    PRIME:st<=SCAN; // synchronous table read for the last record
    // BONK-099: MAME still parses the 888 unused zero records, but Bonk tile 0
    // is 256 bytes of transparent pen 0.  Drawing those records consumed over
    // 37k clocks on scanlines 0-15 against a 3072-clock line deadline and made
    // the front line buffer repeat stale sprite fragments.  Skip any wrapped
    // code selecting that physically all-zero tile; visible output is identical.
    SCAN:if(on_line&&(wrapped_tbl_code!=17'd0))begin
      code<=wrapped_tbl_code;colour<=tbl_data[22:17];prio<=tbl_data[24:23];flipx<=tbl_data[25];flipy<=tbl_data[26];sx<=tbl_data[36:27];sy<=tbl_data[46:37];xx<=0;last_sprite<=(index==0);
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

// 512 physically addressable bits, 320 used in native draw.
module bw_kc002_used_mlab(input wire clk,rst,write_en,
 input wire [5:0] write_addr,read_addr,input wire [7:0] write_data,
 output wire [7:0] read_data);
 wire [1:0][7:0] ram_q;
 reg [7:0] last_data;
 reg [5:0] last_addr;
 reg last_valid=0;
 always @(posedge clk)begin
  if(rst)last_valid<=0;
  else if(write_en)begin last_data<=write_data;last_addr<=write_addr;last_valid<=1;end
 end
 assign read_data=last_valid&&last_addr==read_addr?last_data:ram_q[read_addr[5]];
 genvar bank;
 generate for(bank=0;bank<2;bank=bank+1)begin: used_banks
  altdpram #(.width(8),.widthad(5),.numwords(32),.intended_device_family("Cyclone V"),
   .ram_block_type("MLAB"),.lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),.outdata_reg("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("DONT_CARE"),.width_byteena(1)) ram(
   .wren(write_en&&!rst&&write_addr[5]==bank),.data(write_data),.wraddress(write_addr[4:0]),.inclock(clk),
   .inclocken(1'b1),.rden(1'b1),.rdaddress(read_addr[4:0]),.wraddressstall(1'b0),
   .rdaddressstall(1'b0),.byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),
   .q(ram_q[bank]));
 end endgenerate
endmodule
