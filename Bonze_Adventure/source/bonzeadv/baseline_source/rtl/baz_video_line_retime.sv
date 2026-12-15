`default_nettype none
// BAZSET output-only video retimer.
// Capture the exact native RGB/sync/DE pixel sequence, then replay each
// completed line at a fixed physical dot cadence. The output clock is chosen
// slightly faster than the source average, so the surplus time is absorbed
// only after the final (blanking) sample of each line.
module baz_video_line_retime #(
    parameter integer H_TOTAL = 424,
    parameter integer DOT_DIV = 8
)(
    input  wire        clk_in,
    input  wire        reset_in,
    input  wire        ce_in,
    input  wire [23:0] rgb_in,
    input  wire        hs_in,
    input  wire        vs_in,
    input  wire        de_in,
    input  wire        clk_out,
    output reg  [23:0] rgb_out,
    output reg         hs_out,
    output reg         vs_out,
    output reg         de_out,
    output reg         ce_out
);
localparam integer AW = $clog2(H_TOTAL);
localparam [AW-1:0] H_LAST = AW'(H_TOTAL-1);
localparam [AW-1:0] H_PRELAST = AW'(H_TOTAL-2);
localparam [7:0] DIV_LAST = 8'(DOT_DIV-1);
(* ramstyle = "M10K" *) reg [26:0] line0 [0:H_TOTAL-1];
(* ramstyle = "M10K" *) reg [26:0] line1 [0:H_TOTAL-1];
reg [AW-1:0] wr_pos = '0;
reg wr_buf = 1'b0, ready_toggle = 1'b0, ready_valid = 1'b0;always @(posedge clk_in) begin
    if(reset_in) begin
        wr_pos <= '0; wr_buf <= 1'b0;
        ready_toggle <= 1'b0; ready_valid <= 1'b0;
    end else if(ce_in) begin
        if(wr_buf) line1[wr_pos] <= {rgb_in,hs_in,vs_in,de_in};
        else       line0[wr_pos] <= {rgb_in,hs_in,vs_in,de_in};
        if(wr_pos == H_LAST) begin
            wr_pos <= '0;
            wr_buf <= ~wr_buf;
            ready_toggle <= ~ready_toggle;
            ready_valid <= 1'b1;
        end else wr_pos <= wr_pos + 1'b1;
    end
end

reg rt1=0, rt2=0, rv1=0, rv2=0;
reg [1:0] rst_pipe = 2'b11;
always @(posedge clk_out) begin
    rst_pipe <= {rst_pipe[0],reset_in};
    rt1 <= ready_toggle; rt2 <= rt1;
    rv1 <= ready_valid;  rv2 <= rv1;
end
wire reset_out = rst_pipe[1];
reg [AW-1:0] rd_addr = '0;
reg [26:0] q0, q1;
always @(posedge clk_out) begin
    q0 <= line0[rd_addr];
    q1 <= line1[rd_addr];
end
reg seen_toggle=0, rd_buf=0, pending_buf=0, pending_line=0;
reg [2:0] prefetch=0;
reg stream_valid=0;
reg [AW-1:0] pix='0;
reg [7:0] div=0;
wire [26:0] qsel = rd_buf ? q1 : q0;
always @(posedge clk_out) begin
    ce_out <= 1'b0;
    if(reset_out) begin
        seen_toggle<=rt2; rd_buf<=0; pending_buf<=0; pending_line<=0;
        prefetch<=0; stream_valid<=0; rd_addr<='0; pix<='0; div<=0;
        rgb_out<=0; hs_out<=0; vs_out<=0; de_out<=0;
    end else if(rv2 && (rt2 != seen_toggle)) begin
        seen_toggle<=rt2; pending_buf<=~rt2; pending_line<=1'b1;
        prefetch<=0; stream_valid<=0; de_out<=1'b0;
    end else if(pending_line) begin
        rd_buf<=pending_buf; rd_addr<='0; pending_line<=0; prefetch<=3'd2;
    end else if(prefetch != 0) begin
        prefetch <= prefetch - 1'b1;
        if(prefetch == 1) begin
            pix<='0; div<=0; {rgb_out,hs_out,vs_out,de_out}<=qsel;
            ce_out<=1'b1; stream_valid<=1'b1;
            rd_addr <= {{(AW-1){1'b0}},1'b1};
        end
    end else if(stream_valid) begin
        if(div == DIV_LAST) begin
            div<=0;
            if(pix < H_LAST) begin
                pix<=pix+1'b1;
                {rgb_out,hs_out,vs_out,de_out}<=qsel;
                ce_out<=1'b1;
                if(pix < H_PRELAST) rd_addr<=pix+{{(AW-2){1'b0}},2'b10};
            end
        end else div<=div+1'b1;
    end else begin
        de_out<=1'b0;
    end
end

`ifdef SIMULATION
reg [31:0] out_gap=0;
always @(posedge clk_out) begin
    if(reset_out) out_gap<=0;
    else if(ce_out) begin
        if(stream_valid && de_out && out_gap!=0 && out_gap!=DOT_DIV)
            $fatal(1,"baz_video_line_retime active gap=%0d expected=%0d",out_gap,DOT_DIV);
        out_gap<=1;
    end else if(out_gap!=0) out_gap<=out_gap+1'b1;
end
`endif
endmodule
`default_nettype wire