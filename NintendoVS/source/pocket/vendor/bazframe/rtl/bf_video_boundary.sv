// Native RGB/video timing is passed unmodified. Optional display backends tap
// these signals separately; this module has no buffering, scaling, or rotation.
module bf_video_boundary (
    input wire pixel_ce, input wire [7:0] r,g,b,
    input wire hs,vs,hblank,vblank,
    output wire native_ce, output wire [23:0] native_rgb,
    output wire native_hs,native_vs,native_de
);
    assign native_ce = pixel_ce;
    assign native_rgb = {r,g,b};
    assign native_hs=hs; assign native_vs=vs;
    assign native_de=!(hblank || vblank);
endmodule
