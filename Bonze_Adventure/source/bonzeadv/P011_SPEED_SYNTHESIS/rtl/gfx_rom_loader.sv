
module gfx_rom_loader #(parameter [24:1] BASE = 24'h000000,
                        parameter [24:0] SWAP_BELOW = 25'h000000)
(
	input             clk,
	input             reset,

	input             dl_en,     // ioctl_download && ioctl_index == <this ROM's index>
	input             dl_wr,     // one-cycle pulse per downloaded byte
	input      [24:0] dl_addr,   // byte address (ioctl_addr)
	input       [7:0] dl_data,
	output            dl_busy,   // HPS backpressure while SDRAM transfer is in flight

	input             rd_req,    // toggle to request a new word
	input      [23:1] rd_addr,   // word address
	output            rd_ready,  // level, true once rd_dout is valid for this access
	output     [15:0] rd_dout,

	input             rd_burst,
	output     [63:0] rd_dout4,  // {word0, word1, word2, word3}

	output reg [24:1] sdram_addr,
	output reg        sdram_wrl,
	output reg        sdram_wrh,
	output reg [15:0] sdram_din,
	input      [15:0] sdram_dout,
	output reg        sdram_req,
	output reg [3:0]  sdram_len,
	output            sdram_lock, // asserted while a burst-style row is in flight
	input             sdram_ack,
	input      [15:0] sdram_burst_dout,
	input             sdram_burst_valid
);

wire swap_byte = (SWAP_BELOW != 25'd0) && (dl_addr < SWAP_BELOW);

reg rd_req_d;
// Producer and consumer hard reset together. Clear the edge history to
// the producer's reset value, not the old pre-reset producer level.
always @(posedge clk) begin
    if (reset) rd_req_d <= 1'b0;
    else rd_req_d <= rd_req;
end
wire rd_req_edge = (rd_req != rd_req_d);

reg req_pending;   // set the instant a request is issued; cleared only once
assign dl_busy = req_pending;
reg req_was_read;

reg        rd_want;
reg [23:1] rd_addr_l;

reg [1:0]  beat;
reg        burst_l;
reg        rd_done;
reg        rd_complete_pending;
reg [15:0] rd_w0, rd_w1, rd_w2, rd_w3;

always @(posedge clk) begin
	if (reset) begin
			sdram_req    <= 1'b0;
			sdram_len    <= 4'd1;
		req_pending  <= 1'b0;
		req_was_read <= 1'b0;
		sdram_wrl    <= 1'b0;
		sdram_wrh    <= 1'b0;
		rd_want      <= 1'b0;
		beat         <= 2'd0;
		burst_l      <= 1'b0;
		rd_done      <= 1'b0;
		rd_complete_pending <= 1'b0;
	end else begin
		if (rd_complete_pending) begin
			rd_done <= 1'b1;
			rd_complete_pending <= 1'b0;
		end
		if (!req_pending) begin
			if (dl_en) begin
				if (dl_wr) begin
					sdram_addr   <= BASE + dl_addr[24:1];
					sdram_din    <= {dl_data, dl_data}; // only the selected lane is actually written
					sdram_wrh    <= swap_byte ?  dl_addr[0] : ~dl_addr[0];
					sdram_wrl    <= swap_byte ? ~dl_addr[0] :  dl_addr[0];
					sdram_req    <= ~sdram_req;
					req_pending  <= 1'b1;
					req_was_read <= 1'b0;
				end
			end else if (rd_want) begin
				sdram_addr   <= BASE + {1'b0, rd_addr_l} + {22'd0, beat};
				sdram_wrl    <= 1'b0;
				sdram_wrh    <= 1'b0;
				sdram_req    <= ~sdram_req;
				sdram_len    <= burst_l ? 4'd4 : 4'd1;
				req_pending  <= 1'b1;
				req_was_read <= 1'b1;
				rd_want      <= 1'b0;
			end
		end else if (sdram_ack == sdram_req && (!burst_l || beat == 2'd3)) begin
			req_pending <= 1'b0;
			if (req_was_read) begin
				if (!burst_l) rd_done <= 1'b1;
				else rd_complete_pending <= 1'b1;
			end
		end

		if (req_was_read && req_pending && !burst_l && (sdram_ack == sdram_req)) begin
			case (beat)
				2'd0: rd_w0 <= sdram_dout;
				2'd1: rd_w1 <= sdram_dout;
				2'd2: rd_w2 <= sdram_dout;
				2'd3: rd_w3 <= sdram_dout;
			endcase
		end
		if (req_was_read && req_pending && burst_l &&
			(sdram_burst_valid || (sdram_ack == sdram_req && beat == 2'd3))) begin
			case (beat)
				2'd0: rd_w0 <= sdram_burst_dout;
				2'd1: rd_w1 <= sdram_burst_dout;
				2'd2: rd_w2 <= sdram_burst_dout;
				2'd3: rd_w3 <= sdram_burst_dout;
			endcase
			if (beat != 2'd3) beat <= beat + 2'd1;
			else begin
				rd_complete_pending <= 1'b1;
			end
		end

		if (rd_req_edge) begin
			rd_want   <= 1'b1;
			rd_addr_l <= rd_addr;
			burst_l   <= rd_burst;
			beat      <= 2'd0;
			rd_done   <= 1'b0;
			rd_complete_pending <= 1'b0;
		end


	end
end

assign rd_ready = rd_done;
assign rd_dout  = rd_w0;
assign rd_dout4 = {rd_w0, rd_w1, rd_w2, rd_w3};
assign sdram_lock = burst_l && req_pending;

endmodule
