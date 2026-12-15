// Original combinational helpers for generic packed/planar tile row data.
// Input byte order: byte at lowest memory address occupies bits [63:56].
// Output pixel order: leftmost pixel occupies bits [63:60].
module mug_sprite_row_unpack (
    input  logic [63:0] raw_row,
    input  logic flip_x,
    output logic [63:0] pixels
);
    logic [63:0] ordered;
    integer i;
    always_comb begin
        // Exchange 16-bit halves within each 32-bit source group.
        ordered = {raw_row[47:32], raw_row[63:48],
                   raw_row[15:0], raw_row[31:16]};
        for (i = 0; i < 16; i = i + 1)
            pixels[63-4*i -: 4] = flip_x ? ordered[4*i +: 4] : ordered[63-4*i -: 4];
    end
endmodule

module mug_bg_row_unpack (
    // Four planes, each containing first 8 then second 8 pixels in
    // a pair of bytes; low address -> bits [15:8] of each plane.
    input logic [15:0] p0, p1, p2, p3,
    input logic flip_x,
    output logic [63:0] pixels
);
    integer i;
    always_comb begin
        for (i = 0; i < 16; i = i + 1) begin
            pixels[63-4*i -: 4] = flip_x ?
                {p3[i], p2[i], p1[i], p0[i]} :
                {p3[15-i], p2[15-i], p1[15-i], p0[15-i]};
        end
    end
endmodule
