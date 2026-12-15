// CRT line serializer for Rainbow Islands.
// Captures the exact logical RGB samples accepted by the HDMI path, then
// replays them on a uniform dot cadence. Fractional input-CE jitter is
// absorbed entirely in horizontal blanking at each source-line boundary.
`default_nettype none
module crt_line_serializer #(
    parameter integer H_VISIBLE = 320,
    parameter integer H_TOTAL   = 424,
    parameter integer HS_START  = 340,
    parameter integer HS_WIDTH  = 33,
    parameter integer DOT_DIV   = 8
) (
    input  wire        clk_in,
    input  wire        reset_in,
    input  wire        ce_in,
    input  wire [8:0]  hpos_in,
    input  wire [23:0] rgb_in,
    input  wire        vs_in,
    input  wire        vb_in,
    input  wire signed [5:0] hshift_in,
    input  wire        clk_out,
    output reg  [23:0] rgb_out,
    output reg         hs_out,
    output reg         vs_out,
    output reg         hb_out,
    output reg         vb_out,
    output reg         ce_out
);
(* ramstyle = "M10K" *) reg [23:0] line0 [0:H_VISIBLE-1];
(* ramstyle = "M10K" *) reg [23:0] line1 [0:H_VISIBLE-1];
reg wr_buf = 1'b0;
reg ready_buf = 1'b0;
reg ready_toggle = 1'b0;
reg ready_valid = 1'b0;
reg meta_vs [0:1];
reg meta_vb [0:1];

// Write exactly the RGB value present on each source CE. This is the same
// sampling contract used by the HDMI scaler; no renderer data is changed.
always @(posedge clk_in) begin
    if (reset_in) begin
        wr_buf       <= 1'b0;
        ready_buf    <= 1'b0;
        ready_toggle <= 1'b0;
        ready_valid  <= 1'b0;
    end else begin
        if (ce_in && (hpos_in < H_VISIBLE)) begin
            if (wr_buf) line1[hpos_in] <= rgb_in;
            else        line0[hpos_in] <= rgb_in;
        end
        if (ce_in && (hpos_in == H_TOTAL-1)) begin
            meta_vs[wr_buf] <= vs_in;
            meta_vb[wr_buf] <= vb_in;
            ready_buf       <= wr_buf;
            ready_toggle    <= ~ready_toggle;
            ready_valid     <= 1'b1;
            wr_buf          <= ~wr_buf;
        end
    end
end
// Cross only line-rate state into the serializer domain. The selected buffer
// and its metadata are stable for a full line before they can be reused.
reg rt1=0, rt2=0, rb1=0, rb2=0, rv1=0, rv2=0;
reg mvs01=0, mvs02=0, mvs11=0, mvs12=0;
reg mvb01=1, mvb02=1, mvb11=1, mvb12=1;
reg signed [5:0] hs1, hs2;
reg [1:0] rst_pipe = 2'b11;
always @(posedge clk_out) begin
    rst_pipe <= {rst_pipe[0], reset_in};
    rt1 <= ready_toggle; rt2 <= rt1;
    rb1 <= ready_buf;    rb2 <= rb1;
    rv1 <= ready_valid;  rv2 <= rv1;
    mvs01 <= meta_vs[0]; mvs02 <= mvs01;
    mvs11 <= meta_vs[1]; mvs12 <= mvs11;
    mvb01 <= meta_vb[0]; mvb02 <= mvb01;
    mvb11 <= meta_vb[1]; mvb12 <= mvb11;
    hs1 <= hshift_in; hs2 <= hs1;
end
wire reset_out = rst_pipe[1];

// Two synchronous read ports (one per ping-pong RAM) avoid a clock-domain
// mux in front of the inferred M10K read address.
reg [8:0] rd_addr = 9'd0;
reg [23:0] q0, q1;
always @(posedge clk_out) begin
    q0 <= line0[rd_addr];
    q1 <= line1[rd_addr];
end

reg seen_toggle = 1'b0;
reg rd_buf = 1'b0;
reg pending_buf = 1'b0;
reg pending_line = 1'b0;
reg [2:0] prefetch = 3'd0;
reg stream_valid = 1'b0;
reg [8:0] pix = 9'd0;
reg [3:0] div = 4'd0;
reg signed [6:0] hshift_latched = 7'sd0;
function automatic hs_for_pixel(input [8:0] p, input signed [6:0] sh);
    integer hp, hs0;
    begin
        hp  = p;
        hs0 = HS_START + sh;
        hs_for_pixel = (hp >= hs0) && (hp < (hs0 + HS_WIDTH));
    end
endfunction

wire [23:0] qsel = rd_buf ? q1 : q0;

// A new ready-buffer toggle is the authoritative source-line boundary. The
// output never free-runs into the next line: any fractional source timing
// difference therefore changes only the length of the back porch.
always @(posedge clk_out) begin
    ce_out <= 1'b0;
    if (reset_out) begin
        seen_toggle   <= rt2;
        rd_buf        <= 1'b0;
        pending_buf   <= 1'b0;
        pending_line  <= 1'b0;
        prefetch      <= 3'd0;
        stream_valid  <= 1'b0;
        rd_addr       <= 9'd0;
        pix           <= 9'd0;
        div           <= 4'd0;
        rgb_out       <= 24'd0;
        hs_out        <= 1'b0;
        vs_out        <= 1'b0;
        hb_out        <= 1'b1;
        vb_out        <= 1'b1;
        hshift_latched<= 7'sd0;
    end else begin
        // Wait one extra serializer clock after the synchronized toggle so
        // the separately synchronized pointer/metadata cannot be sampled on
        // their transition edge.
        if (rv2 && (rt2 != seen_toggle)) begin
            seen_toggle  <= rt2;
            pending_buf  <= rb2;
            pending_line <= 1'b1;
            prefetch     <= 3'd0;
            stream_valid <= 1'b0;
            rgb_out      <= 24'd0;
            hb_out       <= 1'b1;
            hs_out       <= 1'b0;
        end else if (pending_line) begin
            rd_buf         <= pending_buf;
            rd_addr        <= 9'd0;
            pending_line   <= 1'b0;
            prefetch       <= 3'd2;
            hshift_latched <= $signed({hs2[5],hs2});
            vs_out         <= pending_buf ? mvs12 : mvs02;
            vb_out         <= pending_buf ? mvb12 : mvb02;
        end else if (prefetch != 0) begin
            prefetch <= prefetch - 3'd1;
            if (prefetch == 3'd1) begin
                pix      <= 9'd0;
                div      <= 4'd0;
                rgb_out  <= qsel;
                hb_out   <= 1'b0;
                hs_out   <= hs_for_pixel(9'd0, hshift_latched);
                ce_out   <= 1'b1;
                stream_valid <= 1'b1;
                rd_addr  <= 9'd1;
            end
        end else if (!stream_valid) begin
            rgb_out <= 24'd0;
            hb_out  <= 1'b1;
            hs_out  <= 1'b0;
        end else begin
            if (div == DOT_DIV-1) begin
                div <= 4'd0;
                if (pix < H_TOTAL-1) begin
                    pix    <= pix + 9'd1;
                    ce_out <= 1'b1;
                    hs_out <= hs_for_pixel(pix + 9'd1, hshift_latched);
                    if ((pix + 9'd1) < H_VISIBLE) begin
                        rgb_out <= qsel;
                        hb_out  <= 1'b0;
                        if ((pix + 9'd2) < H_VISIBLE)
                            rd_addr <= pix + 9'd2;
                    end else begin
                        rgb_out <= 24'd0;
                        hb_out  <= 1'b1;
                    end
                end else begin
                    // Hold the final blanking pixel until the next source
                    // line arrives. No visible pixel can be stretched here.
                    rgb_out <= 24'd0;
                    hb_out  <= 1'b1;
                    hs_out  <= 1'b0;
                end
            end else begin
                div <= div + 4'd1;
            end
        end
    end
end

endmodule
`default_nettype wire
