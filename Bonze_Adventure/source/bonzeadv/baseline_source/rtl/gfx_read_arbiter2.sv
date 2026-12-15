//============================================================================
// gfx_read_arbiter2.sv - shares one gfx_rom_loader read port between two
// independent clients (PC080SN's BG and FG layers both read the same
// physical tile ROM, but only one SDRAM port/gfx_rom_loader instance is
// wired to it).
//
// Each client (a/b) uses the same protocol gfx_rom_loader itself exposes
// to a single consumer: toggle req to start a new request, poll ready
// (a level that's low while that client's own request is outstanding,
// high otherwise) with rising-edge detection. a_ready/b_ready mirror
// that per-client via a_pending/b_pending, NOT a raw toggle. Toggling the
// ready outputs directly produces a rising edge on only every *other*
// completion -- the other half falls 1->0, invisible to a rising-edge
// detector.
//
// Each client only ever has one outstanding request at a time (its own
// state machine blocks on the ready edge before issuing the next), so
// simple mutual exclusion is sufficient: whichever client's request
// edge is seen first while idle gets forwarded to the shared loader.
//============================================================================

module gfx_read_arbiter2
(
	input             clk,
	input             reset,

	input             a_req,
	input      [23:1] a_addr,
	output            a_ready,
	output     [15:0] a_dout,

	input             b_req,
	input      [23:1] b_addr,
	output            b_ready,
	output     [15:0] b_dout,

	output reg        req,
	output reg [23:1] addr,
	input             ready,
	input      [15:0] dout
);

reg a_req_d, b_req_d;
always @(posedge clk) begin
	a_req_d <= a_req;
	b_req_d <= b_req;
end
wire a_edge = (a_req != a_req_d);
wire b_edge = (b_req != b_req_d);

reg ready_d;
always @(posedge clk) ready_d <= ready;
wire ready_re = ready & ~ready_d;

reg servicing_a, servicing_b;
reg a_pending, b_pending;

// A request that arrives while the arbiter is busy must be REMEMBERED and
// forwarded later. The original version forwarded only on the request
// EDGE, so an edge landing during the other client's transfer was lost
// permanently: `pending` was set (dropping that client's ready) but no
// request ever went out, and the client waited forever.
//
// In the real core BG and FG fetch continuously and overlap constantly, so
// one of them starved immediately -- the FG line buffer was never written
// at all, leaving its transparency bit undefined and blanking the whole
// composite. sim/tb_gfx_read_arbiter2.sv issued strictly sequential
// requests and so never exercised contention at all.
reg a_want, b_want;
reg [23:1] a_addr_l, b_addr_l;

assign a_ready = ~a_pending;
assign b_ready = ~b_pending;

always @(posedge clk) begin
	if (reset) begin
		req <= 1'b0;
		servicing_a <= 1'b0;
		servicing_b <= 1'b0;
		a_pending   <= 1'b0;
		b_pending   <= 1'b0;
		a_want      <= 1'b0;
		b_want      <= 1'b0;
	end else begin
		// Latch the request and its address the moment it appears.
		if (a_edge) begin a_pending <= 1'b1; a_want <= 1'b1; a_addr_l <= a_addr; end
		if (b_edge) begin b_pending <= 1'b1; b_want <= 1'b1; b_addr_l <= b_addr; end

		// Forward whenever idle, from the latched request -- not only on
		// the cycle the edge happens to arrive.
		if (!servicing_a && !servicing_b) begin
			if (a_want) begin
				addr <= a_addr_l;
				req  <= ~req;
				servicing_a <= 1'b1;
				a_want <= 1'b0;
			end else if (b_want) begin
				addr <= b_addr_l;
				req  <= ~req;
				servicing_b <= 1'b1;
				b_want <= 1'b0;
			end
		end else if (ready_re) begin
			if (servicing_a) a_pending <= 1'b0;
			if (servicing_b) b_pending <= 1'b0;
			servicing_a <= 1'b0;
			servicing_b <= 1'b0;
		end
	end
end

assign a_dout = dout;
assign b_dout = dout;

endmodule
