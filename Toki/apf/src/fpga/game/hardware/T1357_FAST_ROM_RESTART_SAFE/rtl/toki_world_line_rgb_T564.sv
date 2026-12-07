// T700 16Way verified original RAM palette + native single M10K wait cycles. Source-only.
// Copyright (c) 2026 BAZSET.
// T231 original TAD World game pixel producer, FIRST PHYSICAL-SDRAM VIDEO
// candidate: original CPU-written, nonshadow dual-bank palette/tilemap
// snapshot T225; original HPS MAME BG/FG gfx via port3 T200/T230;
// original 1.c5/2.c3 text via SDRAM-loaded T229 char cache.
// One scanline computed ahead into TWO 256*12b RGB line buffers.
// World tile bitplane nibble/pair correction per T197/T014.
// Later: sprites, per-scanline scroll changes, actual Seibu audio, CRT
// sync and TimeQuest STILL REQUIRE verification before playable release.
module toki_world_line_rgb_T305 #(parameter integer FRAME_PALETTE_CACHE=0) (
 input wire clk_sys,reset,
 input wire [3:0] diagnostic_mode,
 input wire memory_ready,
 input wire palette_publish,
 input wire char_ready,
 input wire line_start,
 input wire [8:0] scan_v,
 input wire [7:0] display_x,
 input wire [8:0] bg_scroll_x,bg_scroll_y,fg_scroll_x,fg_scroll_y,
 input wire bg_opaque_base,flip_screen,
 // Corrected T295 original World sprite layer must be ready for
 // current line BEFORE RGB renderer accesses the sprite pixel.
 input wire sprite_present,
 input wire [3:0] sprite_pen,sprite_bank,
 output wire [7:0] sprite_lookup_x,
 output wire [8:0] sprite_lookup_y,
 output wire rgb_vram_busy,
 output reg [14:0] video_ram_word,
 input wire [15:0] video_ram_data,
 output reg [15:0] text_byte_addr,
 input wire [7:0] text_lower_byte,text_upper_byte,
 output wire gfx_request_valid,
 input wire gfx_request_ready,
 output wire [2:0] gfx_request_owner,
 output wire [19:0] gfx_request_byte_addr,
 input wire gfx_response_valid,
 input wire [15:0] gfx_response_word,
 output wire [11:0] pixel_xbgr444,
 output wire pixel_line_valid,
 output reg [31:0] completed_lines,overrun_lines,
 output reg [31:0] deadline_misses,
 output reg [31:0] graphics_reads,video_cache_reads,
 output reg diag_commit=0,
 output reg [56:0] diag_data=0
);

 reg [8:0] line_bx=0,line_by=0,line_fx=0,line_fy=0;
 reg line_flip=0,line_opaque=0;
 always @(posedge clk_sys) begin
   if(reset) begin line_bx<=0;line_by<=0;line_fx<=0;line_fy<=0;line_flip<=0;line_opaque<=0;end
   else if(line_start) begin line_bx<=bg_scroll_x;line_by<=bg_scroll_y;line_fx<=fg_scroll_x;line_fy<=fg_scroll_y;line_flip<=flip_screen;line_opaque<=bg_opaque_base;end
 end
 localparam [5:0]
 IDLE=0,BG_CHECK=1,BG_RAM0=2,BG_RAM1=3,BG_RAM2=4,
 BG_GFX_CHECK=5,BG_GFX_REQ=6,BG_GFX_WAIT=7,
 FG_CHECK=8,FG_RAM0=9,FG_RAM1=10,FG_RAM2=11,
 FG_GFX_CHECK=12,FG_GFX_REQ=13,FG_GFX_WAIT=14,
 TXT_CHECK=15,TXT_RAM0=16,TXT_RAM1=17,TXT_RAM2=18,
 TXT_CHAR0=19,TXT_CHAR1=20,PAL_RAM0=21,PAL_RAM1=22,
 PAL_RAM2=23,NEXT_PIXEL=24;
 reg [5:0] state=IDLE;
 assign rgb_vram_busy=(state!=IDLE);
 (* ramstyle="M10K" *) reg [11:0] line_a[0:255];
 (* ramstyle="M10K" *) reg [11:0] line_b[0:255];
 reg display_bank=0,write_bank=1;
 reg pixel_line_valid_q=0;
 reg line_done=0;
 // A deadline exists only for a row whose inputs were ready when launched.
 reg row_expected=0;
 reg [8:0] prepared_line=0;
 reg [7:0] target_y=0,draw_x=0;
  // T685: 16 exact RGB444 palette words sampled from actual
  // original 1989 World 68000 palette RAM via coherent video snapshot.
  // Small scanline-only reuse FIFO; invalidate at native line start.
  reg [15:0] t685_palette_valid=0;
  reg [3:0] t685_replacement=0;
  reg [9:0] t685_tag0=0;
  reg [9:0] t685_tag1=0;
  reg [9:0] t685_tag2=0;
  reg [9:0] t685_tag3=0;
  reg [9:0] t685_tag4=0;
  reg [9:0] t685_tag5=0;
  reg [9:0] t685_tag6=0;
  reg [9:0] t685_tag7=0;
  reg [9:0] t685_tag8=0;
  reg [9:0] t685_tag9=0;
  reg [9:0] t685_tag10=0;
  reg [9:0] t685_tag11=0;
  reg [9:0] t685_tag12=0;
  reg [9:0] t685_tag13=0;
  reg [9:0] t685_tag14=0;
  reg [9:0] t685_tag15=0;
  reg [11:0] t685_rgb0=0;
  reg [11:0] t685_rgb1=0;
  reg [11:0] t685_rgb2=0;
  reg [11:0] t685_rgb3=0;
  reg [11:0] t685_rgb4=0;
  reg [11:0] t685_rgb5=0;
  reg [11:0] t685_rgb6=0;
  reg [11:0] t685_rgb7=0;
  reg [11:0] t685_rgb8=0;
  reg [11:0] t685_rgb9=0;
  reg [11:0] t685_rgb10=0;
  reg [11:0] t685_rgb11=0;
  reg [11:0] t685_rgb12=0;
  reg [11:0] t685_rgb13=0;
  reg [11:0] t685_rgb14=0;
  reg [11:0] t685_rgb15=0;
  wire t685_hit0=t685_palette_valid[0] && t685_tag0==palette_index;
  wire t685_hit1=t685_palette_valid[1] && t685_tag1==palette_index;
  wire t685_hit2=t685_palette_valid[2] && t685_tag2==palette_index;
  wire t685_hit3=t685_palette_valid[3] && t685_tag3==palette_index;
  wire t685_hit4=t685_palette_valid[4] && t685_tag4==palette_index;
  wire t685_hit5=t685_palette_valid[5] && t685_tag5==palette_index;
  wire t685_hit6=t685_palette_valid[6] && t685_tag6==palette_index;
  wire t685_hit7=t685_palette_valid[7] && t685_tag7==palette_index;
  wire t685_hit8=t685_palette_valid[8] && t685_tag8==palette_index;
  wire t685_hit9=t685_palette_valid[9] && t685_tag9==palette_index;
  wire t685_hit10=t685_palette_valid[10] && t685_tag10==palette_index;
  wire t685_hit11=t685_palette_valid[11] && t685_tag11==palette_index;
  wire t685_hit12=t685_palette_valid[12] && t685_tag12==palette_index;
  wire t685_hit13=t685_palette_valid[13] && t685_tag13==palette_index;
  wire t685_hit14=t685_palette_valid[14] && t685_tag14==palette_index;
  wire t685_hit15=t685_palette_valid[15] && t685_tag15==palette_index;
  wire t685_hit=t685_hit0 | t685_hit1 | t685_hit2 | t685_hit3 | t685_hit4 | t685_hit5 | t685_hit6 | t685_hit7 | t685_hit8 | t685_hit9 | t685_hit10 | t685_hit11 | t685_hit12 | t685_hit13 | t685_hit14 | t685_hit15;
  // T990: masked one-hot palette mux. Valid tags cannot duplicate.
  wire [11:0] t685_colour =
    ({12{t685_hit0}} & t685_rgb0) |
    ({12{t685_hit1}} & t685_rgb1) |
    ({12{t685_hit2}} & t685_rgb2) |
    ({12{t685_hit3}} & t685_rgb3) |
    ({12{t685_hit4}} & t685_rgb4) |
    ({12{t685_hit5}} & t685_rgb5) |
    ({12{t685_hit6}} & t685_rgb6) |
    ({12{t685_hit7}} & t685_rgb7) |
    ({12{t685_hit8}} & t685_rgb8) |
    ({12{t685_hit9}} & t685_rgb9) |
    ({12{t685_hit10}} & t685_rgb10) |
    ({12{t685_hit11}} & t685_rgb11) |
    ({12{t685_hit12}} & t685_rgb12) |
    ({12{t685_hit13}} & t685_rgb13) |
    ({12{t685_hit14}} & t685_rgb14) |
    ({12{t685_hit15}} & t685_rgb15);
 reg [9:0] bg_tile_addr_hold=0,fg_tile_addr_hold=0,
            text_tile_addr_hold=0;
 reg bg_tile_valid=0,fg_tile_valid=0,text_tile_valid=0;
 reg [15:0] bg_tile=0,fg_tile=0,text_tile=0;
 reg [19:0] bg_gfx_address=0,fg_gfx_address=0;
 reg [15:0] bg_gfx_word=0,fg_gfx_word=0;
 reg bg_gfx_valid=0,fg_gfx_valid=0;
 reg char_half_valid=0;
 reg [15:0] char_half_hold=0;
 wire [7:0] lookup_x = line_flip ? (8'd255-draw_x):draw_x;
 wire [7:0] lookup_y = line_flip ? (8'd255-target_y):target_y;
 wire [9:0] bg_tile_index,fg_tile_index,text_tile_index;
 wire [3:0] bg_lx,bg_ly,fg_lx,fg_ly;
 wire [2:0] text_lx,text_ly;
 toki_tilemap_address tile_lookup(
  .x_screen(lookup_x),.y_raster(lookup_y),
  .bg_scroll_x(line_bx),.bg_scroll_y(line_by),
  .fg_scroll_x(line_fx),.fg_scroll_y(line_fy),
  .bg_tile_addr(bg_tile_index),.fg_tile_addr(fg_tile_index),
  .text_tile_addr(text_tile_index),
  .bg_local_x(bg_lx),.bg_local_y(bg_ly),
  .fg_local_x(fg_lx),.fg_local_y(fg_ly),
  .text_local_x(text_lx),.text_local_y(text_ly)
 );
 wire [19:0] bg_addr,fg_addr;
 wire [3:0] bg_pen,fg_pen,text_pen;
 toki_tile_rom_fetch #(.SWAP_PLANE_PAIRS(1),.REVERSE_NIBBLE_BITS(1)) bg_tile_pix(
 .tile({1'b0,bg_tile[11:0]}),.x(bg_lx),.y(bg_ly),
 .rom16(bg_gfx_word),.rom_byte_addr(bg_addr),.pixel(bg_pen));
 toki_tile_rom_fetch #(.SWAP_PLANE_PAIRS(1),.REVERSE_NIBBLE_BITS(1)) fg_tile_pix(
 .tile({1'b0,fg_tile[11:0]}),.x(fg_lx),.y(fg_ly),
 .rom16(fg_gfx_word),.rom_byte_addr(fg_addr),.pixel(fg_pen));
 wire [15:0] char_half_addr;
 toki_text_rom_fetch #(.SWAP_PLANE_PAIRS(1),.REVERSE_NIBBLE_BITS(1)) text_tile_pix(
 .tile(text_tile[11:0]),.x(text_lx),.y(text_ly),
 .lower_half_byte(text_lower_byte),.upper_half_byte(text_upper_byte),
 .rom_byte_addr_in_half(char_half_addr),.pixel(text_pen));
 // Zero extra read clocks: sprite-line buffer lookup is fully
 // combinational in T295 and source palette index is chosen before
 // registered palette RAM read. Sprite graphics are below text layer.
 assign sprite_lookup_x=(state==NEXT_PIXEL)?draw_x+8'd1:draw_x;
 assign sprite_lookup_y={1'b0,target_y};
 wire [9:0] palette_index;
 wire [1:0] pixel_source;
 // T857: raw source pens are shown at full intensity, bypassing every
 // palette RAM read result. Mode zero always selects the original colour.
 wire [11:0] t857_pen_rgb =
   (diagnostic_mode==4'd2) ? {3{bg_pen}} :
   (diagnostic_mode==4'd3) ? {3{fg_pen}} :
   (diagnostic_mode==4'd4) ? (sprite_present ? {3{sprite_pen}} : 12'h000) :
   (diagnostic_mode==4'd5) ? (text_pen!=4'hf ? {3{text_pen}} : 12'h000) :
   (diagnostic_mode==4'd6) ? (
       pixel_source==2'd0 ? 12'h00f :
       pixel_source==2'd1 ? 12'h0f0 :
       pixel_source==2'd2 ? 12'hf00 : 12'hfff) :
   (diagnostic_mode==4'd7) ?
       {palette_index[9:6],palette_index[5:2],palette_index[3:0]} :
       12'h000;
 wire t857_probe_pixel=diagnostic_mode>=4'd2 &&
                       diagnostic_mode<=4'd7;
 wire [11:0] t857_palette_cache_pixel =
       t857_probe_pixel ? t857_pen_rgb : t685_colour;
 wire [11:0] t857_palette_ram_pixel =
       t857_probe_pixel ? t857_pen_rgb : video_ram_data[11:0];
 toki_pixel_priority select_color(
  .bg_is_opaque_base(line_opaque),
  .bg_pixel(bg_pen),.bg_bank(bg_tile[15:12]),
  .fg_pixel(fg_pen),.fg_bank(fg_tile[15:12]),
  .sprite_present(sprite_present),.sprite_pixel(sprite_pen),.sprite_bank(sprite_bank),
  .text_present(1'b1),.text_pixel(text_pen),
  .text_bank(text_tile[15:12]),
  .palette_index(palette_index),.source(pixel_source)
 );
 assign gfx_request_valid=(state==BG_GFX_REQ || state==FG_GFX_REQ);
 assign gfx_request_owner=(state==BG_GFX_REQ)?3'd1:3'd2;
 assign gfx_request_byte_addr=(state==BG_GFX_REQ)?bg_addr:fg_addr;
 // Publish the already completed next row on the first pixel sampling edge,
 // not one sysclk after it. No change to stored pixels or raster geometry.
 wire publish_current=line_start && line_done && (prepared_line==scan_v);
 wire selected_display_bank=publish_current ? write_bank : display_bank;
 assign pixel_line_valid=reset ? 1'b0 :
   ((line_start && scan_v>=9'd16 && scan_v<=9'd239) ? publish_current : pixel_line_valid_q);
 assign pixel_xbgr444=selected_display_bank ? line_b[display_x] : line_a[display_x];
 always @*begin
  video_ram_word=15'h0000;
  case(state)
   BG_RAM0,BG_RAM1,BG_RAM2:video_ram_word=15'h7400+{5'd0,bg_tile_index};
   FG_RAM0,FG_RAM1,FG_RAM2:video_ram_word=15'h7800+{5'd0,fg_tile_index};
   TXT_RAM0,TXT_RAM1,TXT_RAM2:video_ram_word=15'h7c00+{5'd0,text_tile_index};
   PAL_RAM0,PAL_RAM1,PAL_RAM2:video_ram_word=15'h7000+{5'd0,palette_index};
   default:video_ram_word=15'h0000;
  endcase
  text_byte_addr=char_half_addr;
 end
 always @(posedge clk_sys)begin
  diag_commit<=0;
  if(reset)begin
   diag_data<=0;
   state<=IDLE;
   display_bank<=0;write_bank<=1;line_done<=0;
   pixel_line_valid_q<=0;prepared_line<=0;target_y<=0;draw_x<=0;
   bg_tile_valid<=0;fg_tile_valid<=0;text_tile_valid<=0;
   t685_palette_valid<=0; t685_replacement<=0;
   bg_gfx_valid<=0;fg_gfx_valid<=0;char_half_valid<=0;char_half_hold<=0;
   bg_tile<=0;fg_tile<=0;text_tile<=0;
   bg_gfx_word<=0;fg_gfx_word<=0;
   completed_lines<=0;overrun_lines<=0;deadline_misses<=0;row_expected<=0;
   graphics_reads<=0;video_cache_reads<=0;
  end else begin
   if(line_start)begin
    if(line_done && prepared_line==scan_v)begin
      display_bank<=write_bank;
      pixel_line_valid_q<=1;
    end else if(scan_v>=9'd16 && scan_v<=9'd239)begin
      pixel_line_valid_q<=0;
      overrun_lines<=overrun_lines+1'b1;
      if(row_expected)deadline_misses<=deadline_misses+1'b1;
    end
    row_expected<=scan_v>=9'd15 && scan_v<9'd239 && memory_ready && char_ready;
    if(scan_v>=9'd15 && scan_v<9'd239 &&
       memory_ready && char_ready)begin
       state<=NEXT_PIXEL;
       target_y<=scan_v[7:0]+8'd1;
       prepared_line<=scan_v+9'd1;
       draw_x<=8'hff;
       write_bank<=~(line_done&&prepared_line==scan_v ?
                      write_bank:display_bank);
       line_done<=0;
       bg_tile_valid<=0;fg_tile_valid<=0;text_tile_valid<=0;
       if(FRAME_PALETTE_CACHE==0 || scan_v==9'd15)begin t685_palette_valid<=0; t685_replacement<=0;end
       bg_gfx_valid<=0;fg_gfx_valid<=0;char_half_valid<=0;
    end else state<=IDLE;
   end else begin
    case(state)
     IDLE:;
     NEXT_PIXEL:begin draw_x<=draw_x+8'd1;state<=BG_CHECK;end
     // T564 safe cached BG+FG+TEXT fast path:
     // Every predicate is same exact hit/tag test as the original
     // individual BG_CHECK, FG_CHECK, TXT_CHECK states. Only the
     // redundant pipeline clock states are skipped when ALL THREE
     // tile+graphics+character byte words already valid.
     // A miss takes the exact original downstream path.
     BG_CHECK:begin
       if(bg_tile_valid && bg_tile_addr_hold==bg_tile_index)begin
         if(bg_gfx_valid && bg_gfx_address==bg_addr)begin
           if(fg_tile_valid && fg_tile_addr_hold==fg_tile_index &&
              fg_gfx_valid && fg_gfx_address==fg_addr)begin
             if(text_tile_valid && text_tile_addr_hold==text_tile_index &&
                char_half_valid && char_half_hold==char_half_addr) begin
               // T604 no extra pipeline state or frame-latency penalty on miss.
               // BG/FG/TXT ROM/tag values are already stable here. Same
               // selected palette index means same 12-bit pixel as last
               // completed physical VRAM palette read within this scanline.
               if(t685_hit)begin
                 diag_commit<=1;diag_data<={target_y,draw_x,t685_colour,palette_index,pixel_source,bg_pen,fg_pen,sprite_pen,text_pen,sprite_present};
                 if(write_bank)line_b[draw_x]<=t857_palette_cache_pixel;
                 else line_a[draw_x]<=t857_palette_cache_pixel;
                 if(draw_x==8'd255)begin
                   line_done<=1;
                   completed_lines<=completed_lines+1'b1;
                   state<=IDLE;
                 end else begin
                   state<=NEXT_PIXEL;
                 end
               end else state<=PAL_RAM0;
             end else state<=TXT_CHECK;
           end else state<=FG_CHECK;
         end else state<=BG_GFX_REQ;
       end else state<=BG_RAM0;
     end
     BG_RAM0:state<=BG_RAM2;
     BG_RAM1:state<=BG_RAM2;
     BG_RAM2:begin
       bg_tile<=video_ram_data;
       bg_tile_addr_hold<=bg_tile_index;bg_tile_valid<=1;
       video_cache_reads<=video_cache_reads+1'b1;
       state<=BG_GFX_CHECK;
     end
     BG_GFX_CHECK:begin
       if(bg_gfx_valid && bg_gfx_address==bg_addr)
         state<=FG_CHECK;
       else state<=BG_GFX_REQ;
     end
     BG_GFX_REQ:if(gfx_request_ready)state<=BG_GFX_WAIT;
     BG_GFX_WAIT:if(gfx_response_valid)begin
       bg_gfx_word<=gfx_response_word;
       bg_gfx_address<=bg_addr;
       bg_gfx_valid<=1;
       graphics_reads<=graphics_reads+1'b1;
       state<=FG_CHECK;
     end
     FG_CHECK:begin
       if(fg_tile_valid && fg_tile_addr_hold==fg_tile_index)begin
         if(fg_gfx_valid && fg_gfx_address==fg_addr)begin
           if(text_tile_valid && text_tile_addr_hold==text_tile_index &&
              char_half_valid && char_half_hold==char_half_addr)
             state<=PAL_RAM0;
           else state<=TXT_CHECK;
         end else state<=FG_GFX_REQ;
       end else state<=FG_RAM0;
     end
     FG_RAM0:state<=FG_RAM2;
     FG_RAM1:state<=FG_RAM2;
     FG_RAM2:begin
       fg_tile<=video_ram_data;
       fg_tile_addr_hold<=fg_tile_index;fg_tile_valid<=1;
       video_cache_reads<=video_cache_reads+1'b1;
       state<=FG_GFX_CHECK;
     end
     FG_GFX_CHECK:begin
       if(fg_gfx_valid && fg_gfx_address==fg_addr)
         state<=TXT_CHECK;
       else state<=FG_GFX_REQ;
     end
     FG_GFX_REQ:if(gfx_request_ready)state<=FG_GFX_WAIT;
     FG_GFX_WAIT:if(gfx_response_valid)begin
       fg_gfx_word<=gfx_response_word;
       fg_gfx_address<=fg_addr;
       fg_gfx_valid<=1;
       graphics_reads<=graphics_reads+1'b1;
       state<=TXT_CHECK;
     end
     TXT_CHECK:begin
       if(text_tile_valid && text_tile_addr_hold==text_tile_index)begin
         if(char_half_valid && char_half_hold==char_half_addr)
           state<=PAL_RAM0;
         else state<=TXT_CHAR0;
       end else state<=TXT_RAM0;
     end
     TXT_RAM0:state<=TXT_RAM2;
     TXT_RAM1:state<=TXT_RAM2;
     TXT_RAM2:begin
       text_tile<=video_ram_data;
       text_tile_addr_hold<=text_tile_index;
       text_tile_valid<=1;
       char_half_valid<=0;
       video_cache_reads<=video_cache_reads+1'b1;
       state<=TXT_CHAR0;
     end
     TXT_CHAR0:state<=TXT_CHAR1;
     TXT_CHAR1:begin
       char_half_hold<=char_half_addr;
       char_half_valid<=1;
       state<=PAL_RAM0;
     end
     PAL_RAM0:begin
       if(t685_hit)begin
         // Safe after any BG/FG/TEXT tile or ROM miss, not just the
         // fast BG_CHECK path; tags only from this same native line.
         diag_commit<=1;diag_data<={target_y,draw_x,t685_colour,palette_index,pixel_source,bg_pen,fg_pen,sprite_pen,text_pen,sprite_present};
                 if(write_bank)line_b[draw_x]<=t857_palette_cache_pixel;
         else line_a[draw_x]<=t857_palette_cache_pixel;
         if(draw_x==8'd255)begin
           line_done<=1;
           completed_lines<=completed_lines+1'b1;
           state<=IDLE;
         end else begin
           state<=NEXT_PIXEL;
         end
       end else state<=PAL_RAM2;
     end
     PAL_RAM1:state<=PAL_RAM2;
     PAL_RAM2:begin
       t685_palette_valid[t685_replacement]<=1'b1;
       t685_replacement<=t685_replacement+4'd1;
       // A 4-entry FIFO of exact original physical SDRAM palette words.
       case(t685_replacement)
          4'd0:begin t685_tag0<=palette_index; t685_rgb0<=video_ram_data[11:0];end
          4'd1:begin t685_tag1<=palette_index; t685_rgb1<=video_ram_data[11:0];end
          4'd2:begin t685_tag2<=palette_index; t685_rgb2<=video_ram_data[11:0];end
          4'd3:begin t685_tag3<=palette_index; t685_rgb3<=video_ram_data[11:0];end
          4'd4:begin t685_tag4<=palette_index; t685_rgb4<=video_ram_data[11:0];end
          4'd5:begin t685_tag5<=palette_index; t685_rgb5<=video_ram_data[11:0];end
          4'd6:begin t685_tag6<=palette_index; t685_rgb6<=video_ram_data[11:0];end
          4'd7:begin t685_tag7<=palette_index; t685_rgb7<=video_ram_data[11:0];end
          4'd8:begin t685_tag8<=palette_index; t685_rgb8<=video_ram_data[11:0];end
          4'd9:begin t685_tag9<=palette_index; t685_rgb9<=video_ram_data[11:0];end
          4'd10:begin t685_tag10<=palette_index; t685_rgb10<=video_ram_data[11:0];end
          4'd11:begin t685_tag11<=palette_index; t685_rgb11<=video_ram_data[11:0];end
          4'd12:begin t685_tag12<=palette_index; t685_rgb12<=video_ram_data[11:0];end
          4'd13:begin t685_tag13<=palette_index; t685_rgb13<=video_ram_data[11:0];end
          4'd14:begin t685_tag14<=palette_index; t685_rgb14<=video_ram_data[11:0];end
          4'd15:begin t685_tag15<=palette_index; t685_rgb15<=video_ram_data[11:0];end
        endcase
       diag_commit<=1;diag_data<={target_y,draw_x,video_ram_data[11:0],palette_index,pixel_source,bg_pen,fg_pen,sprite_pen,text_pen,sprite_present};
       if(write_bank)
         line_b[draw_x]<=t857_palette_ram_pixel;
       else
         line_a[draw_x]<=t857_palette_ram_pixel;
       video_cache_reads<=video_cache_reads+1'b1;
       if(draw_x==8'd255)begin
         line_done<=1;
         completed_lines<=completed_lines+1'b1;
         state<=IDLE;
       end else begin
         state<=NEXT_PIXEL;
       end
     end
     default:state<=IDLE;
    endcase
   end
   if(FRAME_PALETTE_CACHE!=0 && (palette_publish || !memory_ready))begin
     t685_palette_valid<=0;t685_replacement<=0;
   end
  end
 end
endmodule
