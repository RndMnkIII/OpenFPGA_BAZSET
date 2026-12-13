// Diamond Run MAME gng.cpp set_raw(6MHz,384,0,256,262,16,240).
// Output is source-native raster + one IRQ request per vblank-start.
// Pending IRQ remains asserted until caller supplies genuine CPU acknowledge.
// The KH physical IRQ latch topology is UNVERIFIED; this models MAME's
// set_vblank_int(... irq0_line_hold), not a claim about a traced PCB.
module diamrun_raster_irq #(
    parameter integer VBLANK_START=240  // Test-only configurable fault injection
) (
    input wire clk_sys,
    input wire reset,
    input wire ce_pixel_6m,
    input wire irq_ack,
    output reg [8:0] hpos,
    output reg [8:0] vpos,
    output wire hblank,
    output wire vblank,
    output wire vblank_rise,
    output wire irq_n,
    output reg [31:0] frame_count,
    output reg [31:0] irq_event_count
);
    localparam integer HTOTAL=384, VTOTAL=262;
    reg irq_pending;
    assign hblank = hpos >= 9'd256;
    assign vblank = vpos >= VBLANK_START || vpos < 9'd16;
    // The event occurs as the raster transitions from line 239 to 240.
    assign vblank_rise = ce_pixel_6m && hpos == HTOTAL-1 &&
                         vpos == VBLANK_START-1;
    assign irq_n = ~irq_pending;
    always @(posedge clk_sys) begin
        if (reset) begin
            hpos<=0;
            vpos<=0;
            irq_pending<=0;
            frame_count<=0;
            irq_event_count<=0;
        end else begin
            if (ce_pixel_6m) begin
                if (hpos==HTOTAL-1) begin
                    hpos<=0;
                    if (vpos==VTOTAL-1) begin
                        vpos<=0;
                        frame_count<=frame_count+1'b1;
                    end else vpos<=vpos+1'b1;
                end else hpos<=hpos+1'b1;
            end
            if (vblank_rise) begin
                irq_pending<=1;
                irq_event_count<=irq_event_count+1'b1;
            end else if (irq_ack) irq_pending<=0;
        end
    end
endmodule
