
module pc090oj_renderer #(
	parameter [9:0] H_LAST = 10'd423,  // = video.sv H_TOTAL-1 (424)

	parameter int COLBANK_W = 7,

	parameter [8:0] Y_OFFSET = 9'd16
	,
	parameter [8:0] V_LAST = 9'd262
	,
	parameter PREFETCH_ENABLE = 1'b0
	,
	parameter GFX_REVERSE_NIBBLES = 1'b0
)
(
	input         clk_sys,
	input         reset,

	input   [9:0] hc,
	input   [9:0] vc,

	input  [15:0] sprite_ctrl,   // pc090oj_sprite_ctrl (rbisland_top.sv)
	input         ctrl_flip,     // word 0xdff bit0

	output reg [12:0] sp_rd_addr,
	input      [15:0] sp_rd_dout,

	output reg        gfx_rd_req,
	output reg [23:1] gfx_rd_addr,
	input             gfx_rd_ready,
	input      [15:0] gfx_rd_dout,
	output            gfx_rd_burst,
	input      [63:0] gfx_rd_dout4,

	output            pixel_valid,
	output     [12:0] pixel_pal_addr,
	output reg        dbg_row_event,
	output reg        dbg_commit_event,
	output reg [63:0] dbg_row_words,
	output reg [15:0] dbg_row_meta,
	output reg [8:0]  dbg_commit_x,
	output reg [3:0]  dbg_commit_pen
);

localparam H_VISIBLE = 320;

localparam int PAL_W = COLBANK_W + 4;
localparam int LB_W  = PAL_W;
reg [LB_W-1:0] linebuf0 [0:319];
reg [LB_W-1:0] linebuf1 [0:319];
reg [LB_W-1:0] q0, q1;
reg        disp_buf_q;
reg        disp_buf;
reg        work_buf;
reg        line_expired;
wire       line_start;
reg [H_VISIBLE-1:0] valid0, valid1;
reg v0_q, v1_q;

reg        lb_we;
reg [8:0]  lb_addr;
reg [LB_W-1:0] lb_data;

always @(posedge clk_sys) begin
	if (reset) q0 <= '0;
	else q0 <= linebuf0[(hc < 10'd320) ? hc[8:0] : 9'd0];
end
always @(posedge clk_sys) begin
	if (reset) begin q1 <= '0; disp_buf_q <= 1'b0; end
	else begin q1 <= linebuf1[(hc < 10'd320) ? hc[8:0] : 9'd0]; disp_buf_q <= disp_buf; end
end

assign pixel_valid    = disp_buf_q ? v1_q : v0_q;
assign pixel_pal_addr = disp_buf_q ? {{(13-PAL_W){1'b0}}, q1[PAL_W-1:0]}
                                 : {{(13-PAL_W){1'b0}}, q0[PAL_W-1:0]};

wire [COLBANK_W-1:0] sprite_colbank;
generate
  if (COLBANK_W == 9) begin : gen_vf_colbank
    assign sprite_colbank = {1'b1, sprite_ctrl[5:2], 4'd0};
  end else if (COLBANK_W == 8) begin : gen_bonze_colbank
    // Bonze/Asuka fixed PC0900J rule: (sprite_ctrl & 0x3c) << 2.
    assign sprite_colbank = {sprite_ctrl[5:2], 4'd0};
  end else begin : gen_ri_colbank
    assign sprite_colbank = {sprite_ctrl[7:5], 4'd0};
  end
endgenerate

reg gfx_rd_ready_d;
always @(posedge clk_sys) begin
	if (reset) gfx_rd_ready_d <= 1'b0;
	else       gfx_rd_ready_d <= gfx_rd_ready;
end
wire gfx_rd_ready_re = gfx_rd_ready & ~gfx_rd_ready_d;

reg hc_was_last;
always @(posedge clk_sys) begin
	if (reset) hc_was_last <= 1'b0;
	else       hc_was_last <= (hc == H_LAST);
end
wire swap_now = (hc == H_LAST) && !hc_was_last;

reg hc_was_zero;
always @(posedge clk_sys) begin
	if (reset) hc_was_zero <= 1'b0;
	else       hc_was_zero <= (hc == 10'd0);
end
assign line_start = (hc == 10'd0) && !hc_was_zero;

reg [8:0] sp_i;
wire [H_VISIBLE-1:0] valid_bk = work_buf ? valid1 : valid0;
always @(posedge clk_sys) begin
	v0_q <= valid0[(hc < 10'd320) ? hc[8:0] : 9'd0];
	v1_q <= valid1[(hc < 10'd320) ? hc[8:0] : 9'd0];
end

reg [4:0] fstate;
reg       req_outstanding = 1'b0;
wire request_still_live = req_outstanding && !gfx_rd_ready_re;
localparam FS_IDLE      = 5'd0;
localparam FS_DRAIN     = 5'd20;
localparam FS_Y_ADDR    = 5'd1;   // Y address issued, wait for BRAM
localparam FS_Y_CAP     = 5'd2;   // capture Y, test overlap
localparam FS_W0        = 5'd3;
localparam FS_W1        = 5'd4;
localparam FS_W2        = 5'd14;
localparam FS_W3        = 5'd15;
localparam FS_W0_W      = 5'd16;
localparam FS_W2_W      = 5'd17;
localparam FS_W3_W      = 5'd18;
localparam FS_DECIDE    = 5'd5;
localparam FS_GFX_START = 5'd6;
localparam FS_GFX_WAIT  = 5'd7;
localparam FS_WRITE     = 5'd11;
localparam FS_NEXT      = 5'd12;

assign gfx_rd_burst = 1'b1;

reg        fetching;
reg [8:0]  target_line;
reg [15:0] raw_w0, raw_w1, raw_w2, raw_w3;

reg        pf_active, pf_ready, pf_overlap;
reg [3:0]  pf_state;
reg [8:0]  pf_i;
reg [15:0] pf_w0, pf_w1, pf_w2, pf_w3;
localparam PF_IDLE    = 4'd0;
localparam PF_Y_ADDR  = 4'd1;
localparam PF_Y_WAIT  = 4'd2;
localparam PF_W0_ADDR = 4'd3;
localparam PF_W0_WAIT = 4'd4;
localparam PF_W2_ADDR = 4'd5;
localparam PF_W2_WAIT = 4'd6;
localparam PF_W3_ADDR = 4'd7;
localparam PF_W3_WAIT = 4'd8;
localparam PF_READY   = 4'd9;

reg signed [9:0] final_sx;
reg        final_xflip;
reg [3:0]  row_in_sprite;
reg [3:0]  px [0:15];

function automatic [3:0] gfx_px(input [63:0] row, input integer n);
	begin
		gfx_px = row[63 - n*4 -: 4];
	end
endfunction

reg [3:0] q_px [0:1][0:15];
reg signed [9:0] q_sx [0:1];
reg q_xflip [0:1];
reg [COLBANK_W-1:0] q_pal [0:1];
reg q_buf [0:1];
reg [8:0] q_line [0:1];
reg [1:0] q_full_count;
reg q_wr, q_rd, q_writer_active;
reg [4:0] q_wr_k;
reg [3:0] pending_px [0:15];
reg signed [9:0] pending_sx;
reg pending_xflip, pending_buf, pending_valid;
reg [8:0] pending_line;
reg [COLBANK_W-1:0] pending_pal;

reg [4:0] wr_k;
reg [3:0] wr_px;
reg signed [9:0] dest_index;
reg signed [9:0] ry, rx, sy, sx;
reg yfl, xfl;
reg signed [9:0] line_off;
reg signed [9:0] ry_e, sy_e, loff_e;   // early-reject temporaries

wire pending_drain = pending_valid && (q_full_count < 2) &&
                     !line_expired && !swap_now;
wire gfx_enqueue = (fstate == FS_GFX_WAIT) && gfx_rd_ready_re &&
                   (q_full_count < 2) && !pending_valid &&
                   !line_expired && !swap_now;
wire q_enqueue = pending_drain || gfx_enqueue;
wire q_dequeue = q_writer_active && (q_wr_k == 5'd15) &&
                 !line_start && !swap_now && !line_expired;

function signed [9:0] unwrap9(input [8:0] v);
	unwrap9 = (v > 9'h140) ? $signed({1'b1,v})
	                       : $signed({1'b0,v});
endfunction

always @(posedge clk_sys) begin
	if (reset) begin
		fstate      <= FS_IDLE;
		fetching    <= 1'b0;
		disp_buf    <= 1'b0;
		work_buf    <= 1'b1;
		gfx_rd_req  <= 1'b0;
		req_outstanding <= 1'b0;
		sp_rd_addr  <= 13'd0;
		gfx_rd_addr <= 23'd0;
		pf_active  <= 1'b0;
		pf_ready   <= 1'b0;
		dbg_row_event <= 1'b0;
		dbg_commit_event <= 1'b0;
		dbg_row_words <= 64'd0;
		dbg_row_meta <= 16'd0;
		dbg_commit_x <= 9'd0;
		dbg_commit_pen <= 4'd0;
		pf_overlap <= 1'b0;
		pf_state   <= PF_IDLE;
		pf_i       <= 9'd0;
		wr_k        <= 5'd0;
		q_full_count <= 2'd0;
		q_wr        <= 1'b0;
		q_rd        <= 1'b0;
		q_writer_active <= 1'b0;
		q_wr_k      <= 5'd0;
		pending_valid <= 1'b0;
		line_expired <= 1'b0;
		lb_we       <= 1'b0;
		valid0      <= {H_VISIBLE{1'b0}};
		valid1      <= {H_VISIBLE{1'b0}};
	end else begin
		dbg_row_event <= 1'b0;
		dbg_commit_event <= 1'b0;
		lb_we <= 1'b0;
		if (swap_now) begin
			disp_buf     <= ~disp_buf;
			line_expired <= 1'b1;
		end
		if (gfx_rd_ready_re) req_outstanding <= 1'b0;

		if (line_start) begin
			target_line <= (vc[8:0] == V_LAST) ? Y_OFFSET
			                                   : (vc[8:0] + 9'd1 + Y_OFFSET);
			fetching    <= 1'b1;
			wr_k        <= 5'd0;
			work_buf   <= ~disp_buf;
			q_full_count <= 2'd0;
			q_wr        <= 1'b0;
			q_rd        <= 1'b0;
			q_writer_active <= 1'b0;
			q_wr_k      <= 5'd0;
			pending_valid <= 1'b0;
			pf_active   <= 1'b0;
			pf_ready    <= 1'b0;
			pf_state    <= PF_IDLE;
			line_expired <= 1'b0;
			if (disp_buf) valid0 <= {H_VISIBLE{1'b0}};
			else          valid1 <= {H_VISIBLE{1'b0}};
			sp_i       <= 9'd255;
			sp_rd_addr <= {2'd0, 9'd255, 2'd1};
			fstate      <= request_still_live ? FS_DRAIN : FS_Y_ADDR;
		end else begin
			if (!line_expired && !swap_now && !q_writer_active && (q_full_count != 0)) begin
				q_writer_active <= 1'b1;
				q_wr_k <= 5'd0;
			end
			if (q_writer_active && !line_expired && !swap_now) begin
				wr_px = q_xflip[q_rd] ? q_px[q_rd][4'd15 - q_wr_k[3:0]]
				                     : q_px[q_rd][q_wr_k[3:0]];
				dest_index = q_sx[q_rd] + $signed({6'd0, q_wr_k[3:0]});
				if (q_line[q_rd] == target_line &&
				    dest_index >= 0 && dest_index < H_VISIBLE && wr_px != 4'd0) begin
					if (q_buf[q_rd]) linebuf1[dest_index[8:0]] <= {q_pal[q_rd], wr_px};
					else             linebuf0[dest_index[8:0]] <= {q_pal[q_rd], wr_px};
					if (q_buf[q_rd]) valid1[dest_index[8:0]] <= 1'b1;
					else             valid0[dest_index[8:0]] <= 1'b1;
				end
				if (q_wr_k != 5'd15) q_wr_k <= q_wr_k + 5'd1;
				else begin
					q_wr_k <= 5'd0;
					q_writer_active <= 1'b0;
				end
			end
			case ({q_enqueue, q_dequeue})
				2'b10: q_full_count <= q_full_count + 2'd1;
				2'b01: q_full_count <= q_full_count - 2'd1;
				default: q_full_count <= q_full_count;
			endcase
			if (pending_drain) begin
				q_sx[q_wr]    <= pending_sx;
				q_xflip[q_wr] <= pending_xflip;
				q_pal[q_wr]   <= pending_pal;
				q_buf[q_wr]   <= pending_buf;
				q_line[q_wr]  <= pending_line;
				for (integer qi=0; qi<16; qi=qi+1) q_px[q_wr][qi] <= pending_px[qi];
				q_wr <= q_wr + 1'b1;
				pending_valid <= 1'b0;
			end else if (gfx_enqueue) begin
				dbg_row_event  <= 1'b1;
				dbg_row_words  <= gfx_rd_dout4;
				dbg_row_meta   <= {work_buf, final_xflip, sprite_colbank[6:0], final_sx[5:0]};
				q_sx[q_wr]    <= final_sx;
				q_xflip[q_wr] <= final_xflip;
				q_pal[q_wr]   <= sprite_colbank | {{(COLBANK_W-4){1'b0}}, raw_w0[3:0]};
				q_buf[q_wr]   <= work_buf;
				q_line[q_wr]  <= target_line;
				for (integer qi=0; qi<16; qi=qi+1) q_px[q_wr][qi] <= gfx_px(gfx_rd_dout4, qi);
				q_wr <= q_wr + 1'b1;
			end
			if ((fstate == FS_GFX_WAIT) && gfx_rd_ready_re &&
				(q_full_count >= 2) && !pending_valid && !line_expired && !swap_now) begin
				for (integer qi=0; qi<16; qi=qi+1) pending_px[qi] <= gfx_px(gfx_rd_dout4, qi);
				pending_sx <= final_sx;
				pending_xflip <= final_xflip;
				pending_pal <= sprite_colbank | {{(COLBANK_W-4){1'b0}}, raw_w0[3:0]};
				pending_buf <= work_buf;
				pending_line <= target_line;
				pending_valid <= 1'b1;
			end
			if (q_dequeue) q_rd <= q_rd + 1'b1;

			if (pf_active) begin
				case (pf_state)
					PF_Y_ADDR: begin
						pf_state <= PF_Y_WAIT;
					end
					PF_Y_WAIT: begin
						pf_w1 <= sp_rd_dout;
						ry_e = unwrap9(sp_rd_dout[8:0]);
						sy_e = ctrl_flip ? ry_e : ($signed(10'sd256) - ry_e - 10'sd16);
						loff_e = $signed({1'b0,target_line}) - sy_e;
						pf_overlap <= (loff_e >= 0 && loff_e < 10'sd16);
						if (loff_e >= 0 && loff_e < 10'sd16) begin
							sp_rd_addr <= {2'd0, pf_i, 2'd0};
							pf_state <= PF_W0_ADDR;
						end else begin
							pf_ready <= 1'b1;
							pf_state <= PF_READY;
						end
					end
					PF_W0_ADDR: begin
						pf_state <= PF_W0_WAIT;
					end
					PF_W0_WAIT: begin
						pf_w0 <= sp_rd_dout;
						sp_rd_addr <= {2'd0, pf_i, 2'd2};
						pf_state <= PF_W2_ADDR;
					end
					PF_W2_ADDR: begin
						pf_state <= PF_W2_WAIT;
					end
					PF_W2_WAIT: begin
						pf_w2 <= sp_rd_dout;
						sp_rd_addr <= {2'd0, pf_i, 2'd3};
						pf_state <= PF_W3_ADDR;
					end
					PF_W3_ADDR: begin
						pf_state <= PF_W3_WAIT;
					end
					PF_W3_WAIT: begin
						pf_w3 <= sp_rd_dout;
						pf_ready <= 1'b1;
						pf_state <= PF_READY;
					end
					default: begin end
				endcase
			end

		case (fstate)
			FS_IDLE: begin
			end

		FS_DRAIN: if (gfx_rd_ready_re) fstate <= FS_Y_ADDR;

			FS_Y_ADDR: fstate <= FS_Y_CAP;      // BRAM latency

			FS_Y_CAP: begin
				raw_w1 <= sp_rd_dout;           // Y word
   sp_rd_addr <= {2'd0, sp_i, 2'd0};     // speculatively queue word0
				fstate <= FS_W0_W;
			end

			FS_W0_W: begin
				ry_e = unwrap9(raw_w1[8:0]);
				sy_e = ctrl_flip ? ry_e : ($signed(10'sd256) - ry_e - 10'sd16);
				loff_e = $signed({1'b0,target_line}) - sy_e;
				if (loff_e >= 0 && loff_e < 10'sd16) begin
					fstate <= FS_W0;            // overlaps: read the rest
				end else begin
					fstate <= FS_NEXT;          // skip -- 3 cycles total
				end
			end

			FS_W0: begin
				raw_w0     <= sp_rd_dout;       // word0 (flip/colour)
                sp_rd_addr <= {2'd0, sp_i, 2'd2};
				fstate     <= FS_W2_W;
			end
			FS_W2_W: fstate <= FS_W2;
			FS_W2: begin
				raw_w2     <= sp_rd_dout;       // tile code
                sp_rd_addr <= {2'd0, sp_i, 2'd3};
				fstate     <= FS_W3_W;
			end
			FS_W3_W: fstate <= FS_W3;
			FS_W3: begin
				raw_w3 <= sp_rd_dout;           // X
				fstate <= FS_DECIDE;
			end

			FS_DECIDE: begin
				ry = unwrap9(raw_w1[8:0]);
				rx = unwrap9(raw_w3[8:0]);
				yfl = ctrl_flip ? raw_w0[15] : ~raw_w0[15];
				xfl = ctrl_flip ? raw_w0[14] : ~raw_w0[14];
				sy = ctrl_flip ? ry : ($signed(10'sd256) - ry - 10'sd16);
				sx = ctrl_flip ? rx : ($signed(10'sd320) - rx - 10'sd16);
				final_xflip <= xfl;
				final_sx    <= sx;
				line_off = $signed({1'b0,target_line}) - sy;
				if (line_off >= 0 && line_off < 10'sd16) begin
					row_in_sprite <= yfl ? (4'd15 - line_off[3:0]) : line_off[3:0];
					fstate <= FS_GFX_START;
				end else begin
					fstate <= FS_NEXT;
				end
			end

			FS_GFX_START: begin
				if (q_full_count == 2 || pending_valid) begin
					fstate <= FS_GFX_START;
				end else begin
				gfx_rd_addr <= {4'd0, raw_w2[12:0], 6'd0} +
                              ({19'd0, row_in_sprite} * 23'd4);
				gfx_rd_req  <= ~gfx_rd_req; req_outstanding <= 1'b1;
				if (PREFETCH_ENABLE && sp_i != 9'd0) begin
					pf_i      <= sp_i - 9'd1;
					pf_active <= 1'b1;
					pf_ready  <= 1'b0;
					pf_state  <= PF_Y_ADDR;
					sp_rd_addr <= {2'd0, sp_i - 9'd1, 2'd1};
				end else begin
					pf_active <= 1'b0;
					pf_ready  <= 1'b0;
				end
				fstate      <= FS_GFX_WAIT;
				end
			end

			FS_GFX_WAIT: if (gfx_rd_ready_re && (q_full_count < 2)) begin
				for (integer pi=0; pi<16; pi=pi+1) px[pi] = gfx_px(gfx_rd_dout4, pi);
				if (PREFETCH_ENABLE && pf_ready && pf_overlap) begin
					sp_i   <= pf_i;
					raw_w0 <= pf_w0;
					raw_w1 <= pf_w1;
					raw_w2 <= pf_w2;
					raw_w3 <= pf_w3;
					fstate <= FS_DECIDE;
				end else if (PREFETCH_ENABLE && pf_ready && !pf_overlap) begin
					sp_i   <= pf_i;
					fstate <= FS_NEXT;
				end else begin
					fstate <= FS_NEXT;
				end
				pf_active <= 1'b0;
				pf_ready  <= 1'b0;
			end

			FS_WRITE: begin
				wr_px = final_xflip ? px[4'd15 - wr_k[3:0]] : px[wr_k[3:0]];
				dest_index = final_sx + $signed({6'd0, wr_k[3:0]});
				if (dest_index >= 0 && dest_index < H_VISIBLE && wr_px != 4'd0
				    && !valid_bk[dest_index[8:0]]) begin
					lb_we   <= 1'b1;
					lb_addr <= dest_index[8:0];
					lb_data <= {sprite_colbank | {{(COLBANK_W-4){1'b0}}, raw_w0[3:0]},
					            wr_px};
					if (work_buf) linebuf1[dest_index[8:0]] <=
						{sprite_colbank | {{(COLBANK_W-4){1'b0}}, raw_w0[3:0]}, wr_px};
					else          linebuf0[dest_index[8:0]] <=
						{sprite_colbank | {{(COLBANK_W-4){1'b0}}, raw_w0[3:0]}, wr_px};
					if (work_buf) valid1[dest_index[8:0]] <= 1'b1;
					else          valid0[dest_index[8:0]] <= 1'b1;
					dbg_commit_event <= 1'b1;
					dbg_commit_x <= dest_index[8:0];
					dbg_commit_pen <= wr_px;
				end
				if (wr_k != 5'd15) begin
					wr_k <= wr_k + 5'd1;
				end else begin
					wr_k   <= 5'd0;
					fstate <= FS_NEXT;
				end
			end

			FS_NEXT: begin
				pf_active <= 1'b0;
				pf_ready  <= 1'b0;
				if (sp_i == 9'd0) begin
					fetching <= 1'b0;
					fstate   <= FS_IDLE;
				end else begin
					sp_i       <= sp_i - 9'd1;
					sp_rd_addr <= {2'd0, sp_i - 9'd1, 2'd1};  // next sprite's Y
					fstate     <= FS_Y_ADDR;
				end
			end

			default: fstate <= FS_IDLE;
		endcase
	end
end
end

endmodule
