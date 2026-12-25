`default_nettype none
// BAZSET same-clock output pixel retimer.
// Native raster/rendering remains untouched. Input samples are queued exactly
// as produced; visible output samples are emitted at one fixed host-clock
// period, while backlog is drained only during blanking.
module baz_pixel_retime #(
    parameter integer W = 27,
    parameter integer ACTIVE_PERIOD = 12,
    parameter integer BLANK_PERIOD = 8,
    parameter integer DEPTH = 64
)(
    input  wire          clk,
    input  wire          reset,
    input  wire          clear_debug,
    input  wire          ce_in,
    input  wire [W-1:0]  d_in,
    input  wire          hb_in,
    output logic         ce_out,
    output logic [W-1:0] d_out,
    output logic         hb_out,
    output wire [7:0]    debug_level,
    output logic [7:0]   debug_highwater,
    output logic         debug_nearfull,
    output logic         debug_starve,
    output logic         debug_overflow
);
localparam integer AW = $clog2(DEPTH);
localparam integer PW = AW + 1;
logic [W:0] fifo [0:DEPTH-1];
logic [PW-1:0] wr_ptr = '0, rd_ptr = '0;
// Only threshold comparisons observe the elapsed-clock counter. Saturate
// at the larger threshold; preserve the original 8-bit behavior outside
// the ordinary positive 8-bit parameter range.
localparam integer GAP_LIMIT = (ACTIVE_PERIOD >= 1 && ACTIVE_PERIOD <= 255 &&
                                BLANK_PERIOD >= 1 && BLANK_PERIOD <= 255) ?
                               ((ACTIVE_PERIOD > BLANK_PERIOD ? ACTIVE_PERIOD : BLANK_PERIOD)-1) : 255;
localparam integer GW = (GAP_LIMIT == 0) ? 1 : $clog2(GAP_LIMIT+1);
localparam logic [GW-1:0] GAP_SAT = GAP_LIMIT[GW-1:0];
logic [GW-1:0] gap = GAP_SAT;
logic seen_input = 1'b0;
wire [PW-1:0] level = wr_ptr - rd_ptr;
wire full = (level >= DEPTH);
wire near_full = (level >= (DEPTH-2));
wire [7:0] period = hb_out ? BLANK_PERIOD[7:0] : ACTIVE_PERIOD[7:0];
wire [7:0] period_last8 = period - 8'd1;
wire [GW-1:0] period_last = period_last8[GW-1:0];
wire emit = (level != 0) && ((gap >= period_last) || near_full);
// A full FIFO may accept a new sample when one is emitted on the same edge.
wire push_ok = ce_in && (!full || emit);
assign debug_level = level;

always_ff @(posedge clk) begin
    if(push_ok) fifo[wr_ptr[AW-1:0]] <= {hb_in,d_in};
end

always_ff @(posedge clk) begin
    if(reset) begin
        wr_ptr <= '0; rd_ptr <= '0; gap <= GAP_SAT;
        ce_out <= 1'b0; d_out <= '0; hb_out <= 1'b1;
        debug_highwater <= 8'd0;
        debug_nearfull <= 1'b0;
        debug_starve <= 1'b0;
        debug_overflow <= 1'b0;
        seen_input <= 1'b0;
    end else begin
        if(push_ok) wr_ptr <= wr_ptr + 1'b1;
        if(ce_in) seen_input <= 1'b1;
        ce_out <= emit;
        if(emit) begin
            {hb_out,d_out} <= fifo[rd_ptr[AW-1:0]];
            rd_ptr <= rd_ptr + 1'b1;
            gap <= 0;
        end else if(gap != GAP_SAT) begin
            gap <= gap + 1'b1;
        end

        if(clear_debug) begin
            debug_highwater <= debug_level;
            debug_nearfull <= 1'b0;
            debug_starve <= 1'b0;
            debug_overflow <= 1'b0;
        end else begin
            if(debug_level > debug_highwater) debug_highwater <= debug_level;
            if(near_full) debug_nearfull <= 1'b1;
            if(ce_in && !push_ok) debug_overflow <= 1'b1;
            if(seen_input && !hb_out && (level == 0) && (gap >= ACTIVE_PERIOD-1))
                debug_starve <= 1'b1;
        end
    end
end

`ifdef SIMULATION
always @(posedge clk) begin
    if(!reset && debug_overflow)
        $fatal(1,"baz_pixel_retime FIFO overflow: level=%0d",level);
end
`endif
endmodule
`default_nettype wire
