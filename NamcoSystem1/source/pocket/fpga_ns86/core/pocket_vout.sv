// Pocket video output: one-line double buffer. The board's ce_pix stretches whenever a CPU waits for ROM
// (tick stall), while clk_vid is fixed, so pixels are stored per ce_pix and replayed at a steady rate.
module pocket_vout (
    input  wire        clk, clk_vid,
    input  wire        ce_pix, hblank, vblank, vs,
    input  wire [23:0] rgb,
    input  wire [23:0] slotw,
    output reg  [23:0] o_rgb,
    output reg         o_de, o_hs, o_vs
);
    reg [23:0] lbuf [0:1023];
    reg        wb = 0, rb = 0, go = 0, hb_q = 0, vs_q = 0, vs_pend = 0, vs_line = 0;
    reg  [8:0] wx = 0, len = 0;

    always @(posedge clk) if (ce_pix) begin
        hb_q <= hblank;
        vs_q <= vs;
        if (vs && !vs_q) vs_pend <= 1'b1;
        if (!hblank && !vblank && wx != 9'd511) begin
            lbuf[{wb, wx}] <= rgb;
            wx <= wx + 9'd1;
        end
        if (hblank && !hb_q) begin          // end of the active part of a line: hand it over
            rb <= wb; wb <= !wb;
            len <= wx; wx <= 9'd0;
            vs_line <= vs_pend; vs_pend <= 1'b0;
            go <= !go;
        end
    end

    reg        go_q = 0, go_seen = 0;
    reg  [9:0] cnt = 10'h3FF;
    reg [23:0] q = 0;
    wire [8:0] rx  = cnt[8:0] - 9'd15;
    wire       act = cnt >= 10'd16 && cnt < 10'd16 + {1'b0, len};

    always @(posedge clk_vid) begin
        go_q <= go;
        go_seen <= go_q;
        if (go_q != go_seen)      cnt <= 10'd0;
        else if (cnt != 10'h3FF)  cnt <= cnt + 10'd1;
        q     <= lbuf[{rb, rx}];
        o_vs  <= cnt == 10'd1 && vs_line;
        o_hs  <= cnt == 10'd8;
        o_de  <= act;
        o_rgb <= act ? q : (o_de ? slotw : 24'd0);
    end
endmodule
