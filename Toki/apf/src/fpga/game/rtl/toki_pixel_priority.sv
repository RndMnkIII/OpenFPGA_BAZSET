// Copyright (c) 2026 BAZSET. Original, independent palette priority mux.
// Behavioral draw order from pinned MAME toki_state::screen_update:
// chosen opaque BG/FG base, other playfield transparent pen F,
// sprites over both, text over sprites.
// Original PCB custom priority PROM still requires bench verification.
module toki_pixel_priority(
    input  wire       bg_is_opaque_base,
    input  wire [3:0] bg_pixel,bg_bank,
    input  wire [3:0] fg_pixel,fg_bank,
    input  wire       sprite_present,
    input  wire [3:0] sprite_pixel,sprite_bank,
    input  wire       text_present,
    input  wire [3:0] text_pixel,text_bank,
    output reg  [9:0] palette_index,
    output reg  [1:0] source
);
    // 0 sprite palette pages, 1 text, 2 BG, 3 FG
    always_comb begin
        if (bg_is_opaque_base) begin
            palette_index={2'b10,bg_bank,bg_pixel};
            source=2'd0; // background
            if (fg_pixel!=4'hf) begin
                palette_index={2'b11,fg_bank,fg_pixel};
                source=2'd1;
            end
        end else begin
            palette_index={2'b11,fg_bank,fg_pixel};
            source=2'd1; // foreground
            if (bg_pixel!=4'hf) begin
                palette_index={2'b10,bg_bank,bg_pixel};
                source=2'd0;
            end
        end
        if(sprite_present && sprite_pixel!=4'hf) begin
            palette_index={2'b00,sprite_bank,sprite_pixel};
            source=2'd2;
        end
        if(text_present && text_pixel!=4'hf) begin
            palette_index={2'b01,text_bank,text_pixel};
            source=2'd3;
        end
    end
endmodule
