// Bonk KC002 double-line renderer: display one line while drawing the next.
`timescale 1ns/1ps
`default_nettype none
module kaneko_kc002_line_draw_all16_shared #(parameter int unsigned H_VIS=320,parameter int unsigned SPRITES=1024)(
 input wire clk,input wire rst,input wire gp2_mode,input wire tier_mode,input wire[17:0] sprite_elements,
 input wire ce,input wire start,input wire draw_bank,
 input wire [9:0] line_y,input wire [10:0] sprite_count,output logic busy,output logic done,
 output logic [9:0] tbl_addr,input wire [63:0] tbl_data,
 output logic [24:0] rom_addr,input wire [7:0] rom_data,
 input wire [9:0] clip_x0,input wire [9:0] clip_x1,
 input wire front_bank,input wire [8:0] rd_x,output logic [15:0] rd_word);
 logic bank_q;
 logic v0q,v1q;wire used0,used1,scan0,scan1;wire used_pixel=bank_q?used1:used0;
 logic mem_we;logic[8:0]mem_waddr;logic[15:0]mem_wdata;wire[15:0]line0_q,line1_q;
 kaneko_dp16 #(.AW(9),.DEPTH(H_VIS)) u_line0(.clk(clk),.we(mem_we&&!bank_q),.waddr(mem_waddr),.wdata(mem_wdata),.raddr(rd_x),.rdata(line0_q));
 kaneko_dp16 #(.AW(9),.DEPTH(H_VIS)) u_line1(.clk(clk),.we(mem_we&& bank_q),.waddr(mem_waddr),.wdata(mem_wdata),.raddr(rd_x),.rdata(line1_q));
 typedef enum logic[2:0]{IDLE,CLEAR,PRIME,SCAN,DRAW,FLUSH} st_t;st_t st;
 logic[8:0]clr_x;logic[10:0]index;logic[3:0]xx;logic last_sprite;
 logic[16:0]code;logic[5:0]colour;logic[1:0]prio;logic flipx,flipy;logic signed[9:0]sx,sy;
 // Blood Warrior has 0x1e000 256-byte KC-002 sprites = 30 MiB.
 function automatic [16:0] bloodwar_code(input [16:0] c);
    bloodwar_code = (c>=17'h1e000)?c-17'h1e000:c;
 endfunction
  // Original GP2 0x4800 KC002 gfx elements modulo, not Family 0x1e000.
  // Tile counts are 9*2048 and 10*2048. Preserve the low eleven
  // bits exactly; only the six upper bits participate in the modulo.
  function automatic [16:0] gp2_code_mod_tiles(input [16:0] c);
    reg [5:0] w;
    begin
      w=c[16:11];
      if(sprite_elements==18'h05000)begin
       if(w>=6'd40)w=w-6'd40;
       if(w>=6'd20)w=w-6'd20;
       if(w>=6'd10)w=w-6'd10;
      end else begin
       if(w>=6'd36)w=w-6'd36;
       if(w>=6'd18)w=w-6'd18;
       if(w>=6'd9)w=w-6'd9;
      end
      gp2_code_mod_tiles={w,c[10:0]};
    end
  endfunction
  // Profile is invariant during a loaded game; reset on profile reload.
  wire [16:0] next_code=gp2_mode ? gp2_code_mod_tiles(tbl_data[16:0]) : bloodwar_code(tbl_data[16:0]);
  wire [16:0] selected_code=code;
 wire [10:0] line_delta={1'b0,line_y}-{tbl_data[46],tbl_data[46:37]};
 wire on_line=(line_delta[10:4]==0);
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
  rom_addr=tier_mode?{1'b0,vu_rom_addr}:{selected_code,in_tile};
  // During SCAN prefetch the next descending record while consuming this one.
  tbl_addr=(st==SCAN&&index!=0)?10'(index-1'b1):10'(index);
 end
 // Lazy group clear: 20 validity flags per 320-pixel bank, not 320
 // resettable pixel flags. Two small asynchronous-read word memories
 // preserve independent draw/display addresses. No pixel-clock latency.
 wire valid_set=ce&&st==DRAW&&in_x&&draw_pixel!=0&&!used_pixel;
 gp2_sprite_valid_groups #(.H_VIS(H_VIS)) valid_bank0(
  .clk(clk),.clear(rst||(st==IDLE&&start&&!draw_bank)),
  .draw_x(dx[8:0]),.set_pixel(valid_set&&!bank_q),.scan_x(rd_x),
  .used_pixel(used0),.scan_valid(scan0));
 gp2_sprite_valid_groups #(.H_VIS(H_VIS)) valid_bank1(
  .clk(clk),.clear(rst||(st==IDLE&&start&&draw_bank)),
  .draw_x(dx[8:0]),.set_pixel(valid_set&&bank_q),.scan_x(rd_x),
  .used_pixel(used1),.scan_valid(scan1));
 always_ff @(posedge clk)begin
  v0q<=scan0;v1q<=scan1;
  rd_word<=rst?16'd0:(front_bank?(v1q?line1_q:16'd0):(v0q?line0_q:16'd0));done<=0;mem_we<=0;
  if(rst)begin vu_code_q<=0;vu_invalid_q<=1'b0; st<=IDLE;busy<=0;v0q<=0;v1q<=0;bank_q<=0;last_sprite<=0;code<=0;colour<=0;prio<=0;flipx<=0;flipy<=0;sx<=0;sy<=0;xx<=0;clr_x<=0;index<=0;end else begin
   // port_ready/ce and rom_data describe the CURRENT rom_addr beat. Commit the
   // current pixel directly; staging x/metadata by one cycle shifts sprite data
   // left because xx/rom_addr have already advanced on the following ready beat.
   if(ce&&st==DRAW&&in_x&&draw_pixel!=0&&!used_pixel)begin mem_we<=1;mem_waddr<=dx[8:0];mem_wdata<=tier_mode?{prio,4'b0000,colour,draw_pixel[3:0]}:{prio,colour,draw_pixel};end
   case(st)
    IDLE:if(start)begin
     busy<=1;bank_q<=draw_bank;clr_x<=0;
     if(sprite_count==0)st<=FLUSH;else begin index<=sprite_count-1;st<=PRIME;end
    end
    CLEAR:st<=IDLE;
    PRIME:st<=SCAN; // synchronous table read for the last record
    // BONK-099: MAME still parses the 888 unused zero records, but Bonk tile 0
    // is 256 bytes of transparent pen 0.  Drawing those records consumed over
    // 37k clocks on scanlines 0-15 against a 3072-clock line deadline and made
    // the front line buffer repeat stale sprite fragments.  Skip any wrapped
    // code selecting that physically all-zero tile; visible output is identical.
    SCAN:if(on_line&&(tier_mode||(next_code!=17'd0)))begin
      vu_code_q<=vu_preload_addr[23:7];vu_invalid_q<=vu_preload_invalid;code<=next_code;colour<=tbl_data[22:17];prio<=tbl_data[24:23];flipx<=tbl_data[25];flipy<=tbl_data[26];sx<=tbl_data[36:27];sy<=tbl_data[46:37];xx<=0;last_sprite<=(index==0);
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

// P003: exact lazy-clear pixel occupancy. Group flags invalidate the
// reset-free payload memories; first pixel in any group overwrites stale
// contents. Two separate read copies maintain the original cycle contract.
module gp2_sprite_valid_groups #(parameter integer H_VIS=320)(
 input wire clk,clear,
 input wire [8:0] draw_x,scan_x,
 input wire set_pixel,
 output wire used_pixel,scan_valid
);
 localparam integer GROUPS=(H_VIS+15)/16;
 localparam integer GW=(GROUPS<=1)?1:$clog2(GROUPS);
 reg [GROUPS-1:0] group_valid=0;
 // P011: explicit MLABs because P008 mapped the inferred versions to
 // 640 data registers per bank (unsupported read-during-write mode).
 // Most recent synchronous write bypass restores exact asynchronous-read
 // visibility and avoids vendor mixed-port same-address ambiguity.
 wire [GW-1:0] dg=GW'(draw_x[8:4]),sg=GW'(scan_x[8:4]);
 wire draw_in=draw_x<H_VIS,scan_in=scan_x<H_VIS;
 wire [4:0] draw_addr=5'(dg), scan_addr=5'(sg);
 wire write_en=!clear&&set_pixel&&draw_in;
 wire [15:0] draw_raw,scan_raw;
 reg [15:0] last_data;
 reg [4:0] last_addr;
 reg last_valid=0;
 wire [15:0] draw_data=(last_valid&&last_addr==draw_addr)?last_data:draw_raw;
 wire [15:0] scan_data=(last_valid&&last_addr==scan_addr)?last_data:scan_raw;
 wire [15:0] old_draw=(draw_in&&group_valid[dg])?draw_data:16'd0;
 wire [15:0] old_scan=(scan_in&&group_valid[sg])?scan_data:16'd0;
 wire [15:0] updated=old_draw|(16'd1<<draw_x[3:0]);
 assign used_pixel=draw_in&&old_draw[draw_x[3:0]];
 assign scan_valid=scan_in&&old_scan[scan_x[3:0]];
 always @(posedge clk)begin
  if(clear)begin group_valid<=0;last_valid<=0;end
  else if(write_en)begin
   group_valid[dg]<=1'b1;
   last_valid<=1;
   last_addr<=draw_addr;
   last_data<=updated;
  end
 end
 genvar view;
 generate for(view=0;view<2;view=view+1)begin: payload
  wire [15:0] q;
  altdpram #(.width(16),.widthad(5),.numwords(32),.intended_device_family("Cyclone V"),
   .ram_block_type("MLAB"),.lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),.outdata_reg("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("DONT_CARE"),.width_byteena(1)) ram(
   .wren(write_en),.data(updated),.wraddress(draw_addr),.inclock(clk),
   .inclocken(1'b1),.rden(1'b1),.rdaddress(view==0?draw_addr:scan_addr),
   .wraddressstall(1'b0),.rdaddressstall(1'b0),.byteena(1'b1),
   .outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
  if(view==0)assign draw_raw=q;
  else assign scan_raw=q;
 end endgenerate
endmodule
