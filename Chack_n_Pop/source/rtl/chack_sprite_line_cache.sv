// SPDX-License-Identifier: GPL-3.0-or-later
// Original Taito A04 scanline sprite compositor PRE-INTEGRATION SOURCE.
// One client ROM byte/8 clk_sys (6MHz at 48MHz fabric), not 48-way ROM.
// For target raw y: clear 256 pixels, scan 48 sprite records in ascending
// order, fetch only intersecting 16x16 rows (4 bytes/row, two ROM planes),
// paint transparent pen0 as NO write; later sprite IDs overwrite earlier.
// Worst case within 396 native pixel clocks = 3168 sys clocks:
// 256 clear + 48*(1 select+4*8 ROM ticks+16 paint) ~2608 cycles.
// Caller must start PREVIOUS raster line for next active line; banked
// double buffering/output video integration remains pending.
// Reference MAME 0.289 chaknpop.cpp::draw_sprites and spritelayout.
module chack_sprite_line_cache(
 input logic clk_sys,
 input logic reset,
 input logic line_start,
 input logic [7:0] target_raw_y,
 input logic flip_x,flip_y,
 output logic [5:0] sprite_index,
 output logic [5:0] sprite_prefetch_index,
 input logic [31:0] sprite_record, // {x,color,tile,y}
 output logic [13:0] sprite_rom_addr, // 0-1fff plane0,2000-3fff plane1
 input logic [7:0] sprite_rom_data,
 input logic sprite_rom_strobe,     // ONE accepted byte every 8 sys clocks
 input logic [7:0] query_x,
 input logic [7:0] query_raw_y, // separate current-line read from next-line build
 output logic [5:0] query_pen, // 0x20 means no opaque sprite pixel
 output logic line_ready,
 output logic busy
);
 localparam logic [2:0] S_IDLE=0,S_CLEAR=1,S_NEXT=2,
                        S_ROM=3,S_PAINT=4,S_DONE=5;
 logic [2:0] state=S_IDLE;
 logic [7:0] clear_x;
 logic [3:0] paint_x;
 logic [1:0] fetch_sel;
 logic [2:0] rom_addr_age; // reject stale TDM byte after address change
 logic [7:0] sprite_bytes[0:3];
 logic signed [10:0] current_sx;
 logic [7:0] current_tile;
 logic [2:0] current_color;
 logic [3:0] current_py;
 logic current_flipx;
 (* ramstyle="M10K" *) logic [5:0] line_pen [0:511];

 wire signed [10:0] selected_sx,selected_sy;
 wire [8:0] selected_code;
 wire [2:0] selected_color;
 wire selected_fx,selected_fy;
 chack_sprite_select select_sprite(
   .sprite_y(sprite_record[7:0]),
   .sprite_tile(sprite_record[15:8]),
   .sprite_color(sprite_record[23:16]),
   .sprite_x(sprite_record[31:24]),
   .flip_x(flip_x),.flip_y(flip_y),
   .sx(selected_sx),.sy(selected_sy),
   .tile_code(selected_code),.color(selected_color),
   .do_flip_x(selected_fx),.do_flip_y(selected_fy));
 wire signed [11:0] row_distance =
     $signed({4'b0,target_raw_y}) - $signed(selected_sy);
 wire visible_row=(row_distance>=0 && row_distance<12'sd16);
 // Ask registered RAM for the index that will be current after this edge.
 // In visible or unchanged states keep current index, allowing live writes
 // to propagate on the exact following edge via board-side forwarding.
 always_comb begin
   sprite_prefetch_index=sprite_index;
   if(reset || line_start)sprite_prefetch_index=0;
   else if(sprite_index!=6'd47 &&
           ((state==S_NEXT && !visible_row) || (state==S_PAINT && paint_x==4'd15)))
     sprite_prefetch_index=sprite_index+6'd1;
 end
 wire [3:0] selected_row=selected_fy
     ? 4'd15-row_distance[3:0] : row_distance[3:0];

 // Use physical graphics ROM plane order verified from original MAME.
 // MAME spritelayout tile address wraps to 8-bit tile index for 8KiB/plane.
 wire [4:0] y_byte_row=current_py[3]
     ? {1'b0,current_py}+5'd8 : {1'b0,current_py};
 always_comb begin
   sprite_rom_addr={1'b0,current_tile,5'b0}
       + {9'd0,y_byte_row}
       + (fetch_sel[0] ? 14'd8 : 14'd0)
       + (fetch_sel[1] ? 14'h2000 : 14'd0);
 end
 wire [3:0] source_x=current_flipx ? (4'd15-paint_x) : paint_x;
 wire [2:0] source_bit=3'd7-source_x[2:0];
 wire [7:0] byte_plane0=source_x[3] ? sprite_bytes[1] : sprite_bytes[0];
 wire [7:0] byte_plane1=source_x[3] ? sprite_bytes[3] : sprite_bytes[2];
 wire [1:0] sprite_pen={byte_plane0[source_bit],byte_plane1[source_bit]};
 wire signed [11:0] write_x=$signed(current_sx)+$signed({8'd0,paint_x});
 always_ff @(posedge clk_sys) query_pen<=line_pen[{query_raw_y[0],query_x}];
 assign busy=(state!=S_IDLE && state!=S_DONE);
 always_ff @(posedge clk_sys) begin
   if(reset) begin
     state<=S_IDLE;clear_x<=0;sprite_index<=0;paint_x<=0;
     fetch_sel<=0;rom_addr_age<=0;line_ready<=0;
     current_sx<=0;current_tile<=0;current_color<=0;
     current_py<=0;current_flipx<=0;
   end else if(line_start) begin
     state<=S_CLEAR;
     clear_x<=0;sprite_index<=0;line_ready<=0;
   end else case(state)
     S_IDLE: ;
     S_CLEAR:begin
       line_pen[{target_raw_y[0],clear_x}]<=6'h20;
       if(clear_x==8'hff)state<=S_NEXT;
       else clear_x<=clear_x+8'd1;
     end
     S_NEXT:begin
       if(visible_row)begin
         current_sx<=selected_sx;
         current_tile<=selected_code[7:0];
         current_color<=selected_color;
         current_py<=selected_row;
         current_flipx<=selected_fx;
         fetch_sel<=0;
         rom_addr_age<=0;
         state<=S_ROM;
       end else if(sprite_index==6'd47)begin
         line_ready<=1;state<=S_DONE;
       end else sprite_index<=sprite_index+6'd1;
     end
     S_ROM:begin
       if(rom_addr_age<3'd3)rom_addr_age<=rom_addr_age+3'd1;
       if(sprite_rom_strobe && rom_addr_age>=3'd3)begin
       sprite_bytes[fetch_sel]<=sprite_rom_data;
       if(fetch_sel==2'd3)begin
         paint_x<=0;state<=S_PAINT;
       end else begin fetch_sel<=fetch_sel+2'd1;rom_addr_age<=0;end
       end
     end
     S_PAINT:begin
       if(write_x>=0 && write_x<12'sd256 && sprite_pen!=0)
         line_pen[{target_raw_y[0],write_x[7:0]}]<={1'b0,current_color,sprite_pen};
       if(paint_x==4'd15)begin
         if(sprite_index==6'd47)begin
           line_ready<=1;state<=S_DONE;
         end else begin
           sprite_index<=sprite_index+6'd1;
           state<=S_NEXT;
         end
       end else paint_x<=paint_x+4'd1;
     end
     S_DONE: ;
     default:state<=S_IDLE;
   endcase
 end
endmodule
