// Copyright (c) 2026 BAZSET. Independent raster counter prototype.
// MAME reference: 6MHz pixel, 390 total H, 258 total V, active H 0..255,
// active V 16..239. HS/VS pulse positions need original-PCB verification;
// intentionally NOT advertising CRT-compliant sync yet.
module toki_raster_counters(
    input  wire       clk,
    input  wire       reset,
    input  wire       ce_pixel,
    output reg [8:0] h_count,
    output reg [8:0] v_count,
    output wire      active_video,
    output wire      hblank,
    output wire      vblank,
    output wire      start_line,
    output wire      start_frame
);
    always @(posedge clk) begin
        if (reset) begin
            h_count <= 9'd0;
            v_count <= 9'd0;
        end else if (ce_pixel) begin
            if (h_count == 9'd389) begin
                h_count <= 9'd0;
                if (v_count == 9'd257) v_count <= 9'd0;
                else v_count <= v_count + 9'd1;
            end else h_count <= h_count + 9'd1;
        end
    end
    assign hblank = (h_count >= 9'd256);
    assign vblank = (v_count < 9'd16) || (v_count >= 9'd240);
    assign active_video = ~hblank && ~vblank;
    assign start_line = ce_pixel && (h_count == 9'd0);
    assign start_frame = start_line && (v_count == 9'd0);
endmodule
