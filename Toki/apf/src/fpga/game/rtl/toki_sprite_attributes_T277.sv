// Copyright (c) 2026 BAZSET. Original combinational sprite attributes.
// Draw ordering, buffering and custom hardware are separate future work.
// Original MAME toki_state::draw_sprites explicitly uses flipy=0,
// changed to1 only when flip_screen(). w0[9] is NOT a flipY bit.
// This is pinned MAME parity; future actual PCB validation may differ.
module toki_sprite_attributes_T277(
    input  wire [15:0] w0, w1, w2, w3,
    input  wire        screen_flip,
    output wire       valid,
    output wire [12:0] tile_index,
    output wire [3:0]  palette_bank,
    output wire signed [9:0] sprite_x,
    output wire signed [9:0] sprite_y,
    output wire       flip_x,
    output wire       flip_y
);
    wire [8:0] xcoord = (w2[8:0] + {1'b0,w0[7:4],4'b0000}) & 9'h1ff;
    wire [8:0] ycoord = (w3[8:0] + {1'b0,w0[3:0],4'b0000}) & 9'h1ff;
    wire signed [9:0] xraw = (xcoord > 9'd256) ? ($signed({1'b0,xcoord}) - 10'sd512) : $signed({1'b0,xcoord});
    wire signed [9:0] yraw = (ycoord > 9'd256) ? ($signed({1'b0,ycoord}) - 10'sd512) : $signed({1'b0,ycoord});
    assign valid = (w2 != 16'hf000) && (w0 != 16'hffff);
    assign tile_index = {w2[15],w1[11:0]};
    assign palette_bank = w1[15:12];
    assign sprite_x = screen_flip ? (10'sd240 - xraw) : xraw;
    assign sprite_y = screen_flip ? (10'sd240 - yraw) : yraw;
    assign flip_x = w0[8] ^ screen_flip;
    assign flip_y = screen_flip;
endmodule
