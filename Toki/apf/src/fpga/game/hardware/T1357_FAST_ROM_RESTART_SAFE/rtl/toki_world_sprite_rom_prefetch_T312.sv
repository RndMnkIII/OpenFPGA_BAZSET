// Copyright (c) 2026 BAZSET. Original 1989 Toki World.
// T312 replace synthetic sprite-row word array with real original
// MAME sprite ROM 4-word cache fill through SDRAM port3 owner=3.
// Consumes verified T311 descending original CPU OAM scanline
// hit-list T294 and T306 real shared physical graphics mux.
// All tile byte addresses same as original MAME sprite layout:
// tile*128 + row*4 + ((wordsel>=2)?64:0) + 2*(wordsel&1).
// No external source fixtures or copyrighted hardcoded ROM data.
module toki_world_sprite_rom_prefetch_T312(
 input wire clk_sys,reset,start,
 input wire [8:0] target_line,
 input wire screen_flip,
 input wire row_ready,
 input wire [8:0] row_line,
 input wire [8:0] row_count,
 output reg [8:0] row_read_index,
 output wire [8:0] row_ahead_index,
 input wire row_read_valid,
 input wire [15:0] row_word0,row_word1,row_word2,row_word3,
 output reg clear_row_cache,
 output reg cache_fill_valid,
 output reg [7:0] cache_fill_slot,
 output reg [1:0] cache_fill_word_select,
 output reg [15:0] cache_fill_word,
 output wire sprite_gfx_req_valid,
 input wire sprite_gfx_req_ready,
 output wire [19:0] sprite_gfx_req_byte_addr,
 input wire sprite_gfx_reply_valid,
 input wire [15:0] sprite_gfx_reply_word,
 output reg busy,
 output reg done,
 output reg error,
 output reg [31:0] total_prefetch_words,
 output reg [31:0] elapsed_clocks
);
 localparam [2:0] IDLE=0,PREP=1,REQ=2,WAIT_GFX=3,ADV=4;
 reg [2:0] state=IDLE;
 reg [1:0] wordsel=0;
 wire valid,fx,fy;
 wire [12:0] tile;
 wire [3:0] palette;
 wire signed [9:0] sx,sy;
 toki_sprite_attributes_T277 attrs(
  .w0(row_word0),.w1(row_word1),.w2(row_word2),
  .w3(row_word3),.screen_flip(screen_flip),
  .valid(valid),.tile_index(tile),.palette_bank(palette),
  .sprite_x(sx),.sprite_y(sy),.flip_x(fx),.flip_y(fy)
 );
 wire signed [10:0] y_offset =
      $signed({2'b00,target_line})-$signed({sy[9],sy});
 // Capture both orientations during existing PREP cycle so a live
 // screen_flip transition during a row keeps the original behavior.
 wire signed [9:0] raw_sx,raw_sy;
 toki_sprite_attributes_T277 raw_attrs(
  .w0(row_word0),.w1(row_word1),.w2(row_word2),.w3(row_word3),
  .screen_flip(1'b0),.valid(),.tile_index(),.palette_bank(),
  .sprite_x(raw_sx),.sprite_y(raw_sy),.flip_x(),.flip_y());
 reg [12:0] row_tile;
 reg [3:0] row_y_normal,row_y_flip;
 reg [1:0] row_off_normal,row_off_flip;
 wire signed [9:0] flipped_x=10'sd240-raw_sx;
 wire normal_left_off=(raw_sx < -10'sd7)||(raw_sx>=10'sd256);
 wire normal_right_off=(raw_sx < -10'sd15)||(raw_sx>=10'sd248);
 wire flipped_left_off=(flipped_x < -10'sd7)||(flipped_x>=10'sd256);
 wire flipped_right_off=(flipped_x < -10'sd15)||(flipped_x>=10'sd248);
 wire [3:0] source_y=screen_flip?row_y_flip:row_y_normal;
 // Fully invisible screen-space halves have no observable ROM pens.
 // Preserve four ordered cache fills; use all-one transparent words for
 // the skipped half, accounting for local and global horizontal flip.
 wire [1:0] row_off=screen_flip?row_off_flip:row_off_normal;
 wire low_off=row_off[0],high_off=row_off[1];
 wire [1:0] next_sel=wordsel+2'd1;
 wire current_off=wordsel[1]?high_off:low_off;
 wire next_off=next_sel[1]?high_off:low_off;
 wire local_fill=(state==REQ)&&current_off;
 wire bus_fill=(state==WAIT_GFX)&&sprite_gfx_reply_valid;
 wire retiring=local_fill||bus_fill;
 assign row_ahead_index=(state==IDLE&&start) ? 9'd0 :
  (retiring&&wordsel==3&&{1'b0,row_read_index}+10'd1<{1'b0,row_count}) ? row_read_index+9'd1 : row_read_index;
 // Retire the current word and offer the next word of the SAME row
 // simultaneously. The row descriptor stays stable until word 3 retires.
 wire advance_word=bus_fill&&(wordsel!=2'd3)&&!next_off;
 wire [1:0] offered_word=advance_word?wordsel+2'd1:wordsel;
 assign sprite_gfx_req_valid=((state==REQ)&&!current_off)||advance_word;
 // Four disjoint address fields: no adders in the request cone.
 assign sprite_gfx_req_byte_addr={row_tile,offered_word[1],source_y,offered_word[0],1'b0};
 always @(posedge clk_sys) begin
  if(reset)begin
   state<=IDLE;row_read_index<=0;wordsel<=0;
   cache_fill_slot<=0;cache_fill_word_select<=0;
   cache_fill_word<=0;clear_row_cache<=0;
   cache_fill_valid<=0;busy<=0;done<=0;error<=0;
   total_prefetch_words<=0;elapsed_clocks<=0;
  end else begin
   cache_fill_valid<=0;clear_row_cache<=0;done<=0;
   if(busy)elapsed_clocks<=elapsed_clocks+1'b1;
   case(state)
    IDLE:if(start)begin
     if(!row_ready || row_line!=target_line || row_count>9'd256)
       error<=1;
     else begin
       clear_row_cache<=1;
       row_read_index<=0;wordsel<=0;elapsed_clocks<=0;
       if(row_count==0)done<=1;
       else begin busy<=1;state<=PREP;end
     end
    end
    PREP:begin
     if(!row_read_valid || !valid || y_offset<0 || y_offset>=16)
       error<=1;
     else begin
       row_tile<=tile;
       row_y_normal<=target_line[3:0]-raw_sy[3:0];
       row_y_flip<=4'd15-target_line[3:0]-raw_sy[3:0];
       row_off_normal<=row_word0[8]?{normal_left_off,normal_right_off}:{normal_right_off,normal_left_off};
       row_off_flip<=row_word0[8]?{flipped_right_off,flipped_left_off}:{flipped_left_off,flipped_right_off};
       state<=REQ;
     end
    end
    REQ,WAIT_GFX:if(retiring)begin
      cache_fill_valid<=1;
      cache_fill_slot<=row_read_index[7:0];
      cache_fill_word_select<=wordsel;
      cache_fill_word<=local_fill?16'hffff:sprite_gfx_reply_word;
      total_prefetch_words<=total_prefetch_words+1'b1;
      if(wordsel<2'd3)begin wordsel<=wordsel+1'b1;state<=(advance_word&&sprite_gfx_req_ready)?WAIT_GFX:REQ;end
      else if({1'b0,row_read_index}+10'd1 < {1'b0,row_count})begin
        row_read_index<=row_read_index+1'b1;wordsel<=0;state<=PREP;
      end else state<=ADV;
    end else if(state==REQ&&sprite_gfx_req_ready)state<=WAIT_GFX;
    ADV:begin done<=1;busy<=0;state<=IDLE;end
    default:begin error<=1;state<=IDLE;busy<=0;end
   endcase
  end
 end
endmodule
