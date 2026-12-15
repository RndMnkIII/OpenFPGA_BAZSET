// Standalone generic source-only reset and video boundary probe.
// No actual clock generator, memory bus, or game-specific implementation.
module b64_reset_release (
    input  wire clk,
    input  wire reset_async,
    input  wire pll_locked,
    output wire reset_sync
);
    wire clear_req=reset_async || !pll_locked;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) reg [2:0] pipe=3'b111;
    always @(posedge clk or posedge clear_req) begin
        if(clear_req) pipe<=3'b111;
        else pipe<={pipe[1:0],1'b0};
    end
    // Combinational assertion in addition to synchronized release.
    assign reset_sync=clear_req || pipe[2];
endmodule

module b64_video_boundary (
    input  wire clk,
    input  wire reset_sync,
    input  wire ready_sync,
    input  wire ce_native,
    input  wire hs_native,vs_native,hb_native,vb_native,
    input  wire [23:0] rgb_native,
    input  wire forced_scandoubler,
    output wire clk_video,ce_pixel,hs,vs,de,
    output wire [23:0] rgb,
    output wire vga_scaler,underflow,overflow
);
    // HB and VB are independent same-token sidebands, not reconstructed
    // from DE. Source remains active black while loading, not no-sync.
    wire de_native=!(hb_native || vb_native);
    wire [23:0] qualified_rgb=(ready_sync && !reset_sync && de_native)?rgb_native:24'b0;
    bazset_v2_video_adapter #(.RETIME(0)) binding(
        .clk_native(clk),.clk_video(clk),.reset(reset_sync),
        .ce_native(ce_native && !reset_sync),.hs_native,.vs_native,
        .de_native,.rgb_native(qualified_rgb),.forced_scandoubler,
        .clk_video_present(clk_video),.ce_pixel,.hs,.vs,.de,.rgb,
        .vga_scaler,.underflow,.overflow);
    // Forced scan-doubling is deliberately not implemented in this probe;
    // it is NOT the VGA_SCALER bit. Release remains blocked for that mode.
endmodule
