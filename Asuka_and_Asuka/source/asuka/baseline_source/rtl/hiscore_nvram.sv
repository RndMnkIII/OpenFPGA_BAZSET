//============================================================================
// hiscore_nvram.sv - high score save/restore over the MiSTer NVRAM path.
//
// Addresses come from `CFG_HS_*` in game_config.svh, which quotes MAME's
// hiscore.dat verbatim. Read that block before changing anything here --
// notably that Rainbow Islands and Rainbow Islands EXTRA have DIFFERENT
// windows, and that the Rainbow sets have TWO discontiguous blocks.
//
//----------------------------------------------------------------------------
// WHY THIS IS NOT JUST "COPY 54 BYTES IN AT RESET"
//
// The game writes its own default high score table during boot. Restore
// before that and the game overwrites the restored data seconds later; the
// save file is then correct on disk and invisible in game, which reads as a
// broken save path rather than a race.
//
// hiscore.dat carries the fix in fields 5 and 6 of each line:
//
//   @<cputag>,<space>,<address>,<length>,<wait for in first byte>,<wait for
//   in last byte>
//
//   rbisland:  @:maincpu,program,10d0cc,32,00,32
//                                          ^^ ^^  first = 0x00, last = 0x32
//
// Those are the values the table holds ONCE THE GAME HAS INITIALISED IT.
// This module polls the two boundary bytes of every block and only injects
// when all of them match. That is the same gate MAME's own hiscore plugin
// uses, and it is why those fields are carried through game_config.svh
// instead of being dropped as noise.
//
//----------------------------------------------------------------------------
// THE BLOB IS PACKED, NOT SPANNED
//
// Rainbow's two blocks are ~4.3KB apart. The NVRAM file is block0 ++ block1
// with nothing between:
//
//   file offset 0x00..0x31   <- 0x10D0CC..0x10D0FD   (50 bytes)
//   file offset 0x32..0x35   <- 0x10E1F2..0x10E1F5   ( 4 bytes)
//
// Saving the whole span would also work; RESTORING it would stamp 4.3KB of
// stale work RAM over a running game.
//
//----------------------------------------------------------------------------
// WORK RAM IS 16 BITS WIDE AND THE ADDRESSES ARE BYTES
//
// work_ram_mem is `reg [1:0][7:0] [0:8191]`, indexed by cpu_a[13:1], with
// [1] the HIGH byte. The 68000 is big-endian, so an EVEN byte address is the
// high byte -- the same convention sdram_arbiter.sv documents for downloads.
// This module emits a word index plus a byte select rather than making the
// caller re-derive it.
//============================================================================

`include "game_config.svh"

module hiscore_nvram #(
	parameter int GAME_ID = `GAME_RAINBOW,

	// Byte base of work RAM, so byte addresses can be turned into indices.
	parameter [23:0] WORK_RAM_BASE = 24'h10C000,

	// ioctl_index the framework uses for the <nvram> region.
	parameter [7:0]  NVRAM_INDEX   = 8'd2
)
(
	input             clk,
	input             reset,

	//---- manual save -----------------------------------------------------
	//
	// LOAD IS AUTOMATIC AND UNCONDITIONAL. SAVE IS MANUAL ONLY.
	//
	// There is no enable input any more, and there is no autosave. Both went
	// for good reasons rather than to simplify:
	//
	//   LOADING was gated behind an OSD toggle that defaulted OFF, so out of
	//   the box the framework streamed the .nv in and this module never
	//   injected it -- the user's scores sat in `blob` untouched and the
	//   feature looked broken. Restoring your own save file is not something
	//   to opt into. If there is no file the injection gate never opens
	//   anyway, because `loaded` is only set by a real index-2 download.
	//
	//   AUTOSAVE wrote to the SD card on a timer for the whole session. Even
	//   with the checksum guard that removed most redundant writes, it is
	//   still unattended flash wear on a card the user did not choose to
	//   spend, on a schedule they cannot see. Saving is now exactly as often
	//   as the user asks and never otherwise. The checksum walk that existed
	//   to decide "did anything change" is gone with it, which also stops
	//   this module periodically stealing work-RAM cycles from the 68000.
	//
	// Momentary "SAVE HIGHSCORE" request from the OSD. Rising edge triggers
	// one unconditional write. Ignored until the table has actually been
	// restored, so a press during boot cannot put a half-initialised table
	// over a good save file.
	input             save_req,

	// High while a load or save is actually in flight, for the OSD toast in
	// the wrapper. Two separate strobes rather than one busy flag, because
	// the toast has to say WHICH is happening.
	output            busy_load,
	output            busy_save,

	//---- HPS ioctl -------------------------------------------------------
	input             ioctl_download,
	input             ioctl_upload,
	input             ioctl_wr,
	input      [24:0] ioctl_addr,
	input       [7:0] ioctl_dout,
	output reg  [7:0] ioctl_din,
	input       [7:0] ioctl_index,
	output reg        ioctl_upload_req,

	//---- work RAM, CYCLE-STOLEN from the 68000's single port -------------
	// There is no second port. rbisland_top.sv muxes these onto the ONE
	// port work_ram_mem has, during cycles the 68000 is not using it, and
	// raises wram_grant on those cycles.
	//
	// A second port was tried and measured: byte enables on both ports
	// defeat altsyncram inference, and the array came back as 131,072
	// flip-flops (total registers 16,525 -> 147,764). See the block comment
	// over work_ram_mem in rbisland_top.sv.
	//
	// GRANT TIMING, which is what the extra states below exist for. The RAM
	// read is registered, so the word this module asked for is captured at
	// the END of the cycle in which the address is presented AND granted,
	// and is readable on wram_rdata the cycle after that. So a read is
	// three states -- present, wait-for-grant, sample -- not two. Writes
	// hold their strobes until a granted cycle actually consumes them.
	input             wram_grant,    // 1 = the port is ours this cycle
	output reg [12:0] wram_addr,     // WORD index into work_ram_mem
	output reg  [7:0] wram_wdata,
	output reg        wram_wr_hi,    // even byte address -> high lane
	output reg        wram_wr_lo,
	input      [15:0] wram_rdata,    // registered read of wram_addr

	//---- status ----------------------------------------------------------
	output            restored       // the table has been injected this run
);

//----------------------------------------------------------------------------
// Per-game constants, all folded at elaboration.
//----------------------------------------------------------------------------
localparam [23:0] B0_BASE  = `CFG_HS_BLK0_BASE(GAME_ID);
localparam [15:0] B0_LEN   = `CFG_HS_BLK0_LEN(GAME_ID);
localparam  [7:0] B0_FIRST = `CFG_HS_BLK0_FIRST(GAME_ID);
localparam  [7:0] B0_LAST  = `CFG_HS_BLK0_LAST(GAME_ID);
localparam [23:0] B1_BASE  = `CFG_HS_BLK1_BASE(GAME_ID);
localparam [15:0] B1_LEN   = `CFG_HS_BLK1_LEN(GAME_ID);
localparam  [7:0] B1_FIRST = `CFG_HS_BLK1_FIRST(GAME_ID);
localparam  [7:0] B1_LAST  = `CFG_HS_BLK1_LAST(GAME_ID);
localparam [15:0] TOTAL    = `CFG_HS_TOTAL(GAME_ID);

localparam        HAS_B1   = (B1_LEN != 16'd0);

// The saved blob. 64 bytes covers both games' 54 and 38 with room, and is
// small enough to be LUT RAM without troubling the M10K budget.
reg [7:0] nvram [0:63];

// Map a blob offset onto its work-RAM BYTE address: block 0 then block 1,
// packed end to end.
function automatic [23:0] byte_addr_of(input [15:0] off);
	return (off < B0_LEN) ? (B0_BASE + 24'(off))
	                      : (B1_BASE + 24'(off - B0_LEN));
endfunction

//----------------------------------------------------------------------------
// LOAD: the framework streams the .nvm in as an ordinary ioctl download on
// NVRAM_INDEX. Captured into nvram[], NOT written to work RAM yet -- the
// game has not booted, so the injection gate below has not opened.
//----------------------------------------------------------------------------
reg loaded;
always @(posedge clk) begin
	if (reset) loaded <= 1'b0;
	else if (ioctl_download && (ioctl_index == NVRAM_INDEX) && ioctl_wr) begin
		if (ioctl_addr < 25'(TOTAL)) nvram[ioctl_addr[5:0]] <= ioctl_dout;
		// The last byte of the region marks a complete file. A short file
		// (or none at all) leaves this clear and nothing is ever injected,
		// which is the correct behaviour for a first run.
		if (ioctl_addr == 25'(TOTAL - 16'd1)) loaded <= 1'b1;
	end
end

//----------------------------------------------------------------------------
// The check / inject / save state machine.
//----------------------------------------------------------------------------
localparam S_WAIT     = 4'd0;   // game booting; poll the boundary bytes
localparam S_CHK_ADDR = 4'd1;
localparam S_CHK_DATA = 4'd2;
localparam S_INJ_ADDR = 4'd3;
localparam S_INJ_DATA = 4'd4;
localparam S_IDLE     = 4'd5;   // restored; watching for changes to save
localparam S_SAVE     = 4'd6;
// 4'd7..4'd9 and 4'd12 are RETIRED. They were the periodic checksum walk that
// decided whether an autosave was worth doing; saving is manual-only now, so
// there is nothing to compare against and nothing to walk. Numbers are left
// unused rather than renumbered so any stale waveform or note still lines up.
localparam S_WAIT_UP  = 4'd10;
// Grant-handshake states. See the wram_grant port comment.
localparam S_CHK_WAIT = 4'd11;  // hold the address until a granted cycle
localparam S_INJ_WR   = 4'd13;  // hold the write strobes until consumed

reg  [3:0] state;
reg [15:0] idx;                 // blob offset being checked / injected
reg  [1:0] chk_i;               // which of the 4 boundary bytes
reg        restored_r;
reg [21:0] poll_div;            // ~87ms between polls at 48MHz

assign restored = restored_r;

// SAVE read path addressing. While ioctl_upload is high the framework
// presents the blob offset on ioctl_addr and expects that byte on ioctl_din;
// these translate the offset into the same word-index/byte-lane pair the
// state machine uses. Declared here, ahead of the always block that reads
// them, because the upload service lives INSIDE that block (see the
// "SERVING THE HPS WINS" note).
wire [23:0] up_byte_addr = byte_addr_of(ioctl_addr[15:0]);
wire [12:0] up_word_idx  = (up_byte_addr - WORK_RAM_BASE) >> 1;

// The four boundary bytes to test, as blob offsets. For a one-block game the
// block-1 pair repeats block 0's, so the same loop works without a special
// case and simply tests block 0 twice.
function automatic [15:0] chk_off(input [1:0] i);
	case (i)
		2'd0: return 16'd0;
		2'd1: return B0_LEN - 16'd1;
		2'd2: return HAS_B1 ? B0_LEN            : 16'd0;
		default: return HAS_B1 ? (TOTAL - 16'd1) : (B0_LEN - 16'd1);
	endcase
endfunction

function automatic [7:0] chk_val(input [1:0] i);
	case (i)
		2'd0: return B0_FIRST;
		2'd1: return B0_LAST;
		2'd2: return HAS_B1 ? B1_FIRST : B0_FIRST;
		default: return HAS_B1 ? B1_LAST : B0_LAST;
	endcase
endfunction

wire [23:0] cur_byte_addr = byte_addr_of((state == S_CHK_ADDR || state == S_CHK_WAIT ||
                                          state == S_CHK_DATA)
                                          ? chk_off(chk_i) : idx);
wire [12:0] cur_word_idx  = (cur_byte_addr - WORK_RAM_BASE) >> 1;
wire        cur_is_even   = ~cur_byte_addr[0];
// Big-endian: even byte address selects the HIGH lane.
wire  [7:0] cur_rd_byte   = cur_is_even ? wram_rdata[15:8] : wram_rdata[7:0];

//----------------------------------------------------------------------------
// Manual save request, and the busy strobes the OSD toast reads.
//
// save_req is a MOMENTARY OSD bit ("R" entry in CONF_STR), so it is latched on
// its rising edge into manual_pending and consumed by the state machine. Held
// off until restored_r, so a press during boot cannot write a half-built table
// over a good save file.
//
// busy_load is high for the whole restore walk, busy_save for the whole
// checksum/upload sequence. They are levels, not pulses: the toast wants to
// know "is this happening now", and the overlay does its own minimum-display
// timing so a fast save still produces a readable message.
//----------------------------------------------------------------------------
reg  manual_pending;
reg  save_req_d;

assign busy_load = (state == S_CHK_ADDR) || (state == S_CHK_WAIT) ||
                   (state == S_CHK_DATA) || (state == S_INJ_ADDR) ||
                   (state == S_INJ_DATA) || (state == S_INJ_WR);
// manual_pending is included so the toast appears the instant the button is
// pressed, not only once the framework picks the request up.
assign busy_save = manual_pending || (state == S_WAIT_UP) || (state == S_SAVE);

// ONLY save_req_d is driven here. manual_pending is set and cleared inside the
// state machine block below -- splitting it across two always blocks would be
// a multiple-driver error that Quartus rejects at elaboration and a simulator
// resolves to X.
always @(posedge clk) save_req_d <= reset ? 1'b0 : save_req;

always @(posedge clk) begin
	if (reset) begin
		state            <= S_WAIT;
		idx              <= 16'd0;
		chk_i            <= 2'd0;
		manual_pending   <= 1'b0;
		restored_r       <= 1'b0;
		wram_wr_hi       <= 1'b0;
		wram_wr_lo       <= 1'b0;
		ioctl_upload_req <= 1'b0;
		poll_div         <= 22'd0;
	end else begin
		// Latch the OSD's momentary SAVE HIGHSCORE press. Set here, cleared in
		// S_IDLE, both inside this one block -- see the note above.
		// Gated on restored_r so a press during boot cannot write a
		// half-initialised table over a good save file.
		if (save_req && !save_req_d && restored_r) manual_pending <= 1'b1;

		// NOTE: the write strobes are NOT cleared here any more. They must
		// stay asserted until a cycle in which wram_grant is high actually
		// performs the write; clearing them every cycle would drop the
		// write whenever the 68000 happened to own the port.
		case (state)
		S_WAIT: begin
			// Poll slowly. The gate can only open once, and checking it
			// every clock would contend with the 68000 for the work-RAM
			// port for no benefit.
			poll_div <= poll_div + 22'd1;
			// `enable` is GONE from this condition on purpose -- see the
			// save_req port comment. `loaded` is the real gate: it is only
			// set by an actual index-2 download, so with no save file on the
			// SD card nothing is ever injected regardless.
			if (&poll_div && loaded && !restored_r) begin
				chk_i <= 2'd0;
				state <= S_CHK_ADDR;
			end
		end

		S_CHK_ADDR: begin
			wram_addr <= cur_word_idx;
			state     <= S_CHK_WAIT;
		end

		S_CHK_WAIT: begin
			// The mux only routes wram_addr to the RAM on granted cycles, so
			// the capture happens at the end of THIS cycle if granted. If
			// the 68000 owns the port, sit here; the address is already
			// stable on wram_addr so nothing has to be re-issued.
			if (wram_grant) state <= S_CHK_DATA;
		end

		S_CHK_DATA: begin
			if (cur_rd_byte != chk_val(chk_i)) begin
				// Not initialised yet. Back off and try again later rather
				// than spinning.
				state <= S_WAIT;
			end else if (chk_i == 2'd3) begin
				idx   <= 16'd0;
				state <= S_INJ_ADDR;
			end else begin
				chk_i <= chk_i + 2'd1;
				state <= S_CHK_ADDR;
			end
		end

		S_INJ_ADDR: begin
			wram_addr  <= cur_word_idx;
			wram_wdata <= nvram[idx[5:0]];
			wram_wr_hi <=  cur_is_even;   // big-endian: even byte -> high lane
			wram_wr_lo <= ~cur_is_even;
			state      <= S_INJ_WR;
		end

		S_INJ_WR: begin
			// Strobes are already high. The mux ANDs them with wram_grant,
			// so the write lands on the first granted cycle and not before.
			if (wram_grant) begin
				wram_wr_hi <= 1'b0;
				wram_wr_lo <= 1'b0;
				if (idx == TOTAL - 16'd1) begin
					restored_r <= 1'b1;
					state      <= S_IDLE;
				end else begin
					idx   <= idx + 16'd1;
					state <= S_INJ_ADDR;
				end
			end
		end

		S_IDLE: begin
			// NOTHING HAPPENS HERE UNLESS THE USER ASKS.
			//
			// This state used to run a periodic checksum walk and request an
			// upload whenever the bytes changed. That is gone: no timer, no
			// work-RAM traffic, no SD card write the user did not initiate.
			// The only way out is the SAVE HIGHSCORE button.
			//
			// The manual path deliberately does not wait for any timer -- a
			// button that takes up to ~87ms to visibly respond reads as
			// broken.
			if (manual_pending) begin
				ioctl_upload_req <= 1'b1;
				manual_pending   <= 1'b0;
				state            <= S_WAIT_UP;
			end
		end

		S_WAIT_UP: begin
			if (ioctl_upload) begin
				ioctl_upload_req <= 1'b0;
				state            <= S_SAVE;
			end else if (!ioctl_upload_req) begin
				// Request was never picked up (no <nvram> in the .mra, so the
				// framework has no file to write). Go back and wait rather
				// than sit here with a raised request forever.
				state <= S_IDLE;
			end
		end

		S_SAVE: begin
			if (!ioctl_upload) state <= S_IDLE;
		end

		default: state <= S_WAIT;
		endcase

		// SERVING THE HPS WINS, and this sits AFTER the case on purpose so
		// its assignment to wram_addr overrides whatever the state machine
		// asked for. Both must be in this one always block: driving
		// wram_addr from a second block is a multiple-driver error that
		// Quartus reports at elaboration and a simulator resolves to X.
		if (ioctl_upload) begin
			wram_addr <= up_word_idx;
			ioctl_din <= ~up_byte_addr[0] ? wram_rdata[15:8] : wram_rdata[7:0];
		end
	end
end

// (the SAVE read path is served inside the main always block above -- see the
// "SERVING THE HPS WINS" note there for why it cannot live in its own block.
// up_byte_addr / up_word_idx are declared near the top, ahead of that block.)

endmodule
