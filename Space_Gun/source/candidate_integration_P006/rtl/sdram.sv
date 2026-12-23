//
// sdram.sv
//
// sdram controller implementation
// Copyright (c) 2018 Sorgelig
//
// This source file is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published
// by the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This source file is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <http://www.gnu.org/licenses/>.
//
// ----------------------------------------------------------------------
// Originally pulled in verbatim from MiSTer-devel/Arcade-Jackal_MiSTer
// (rtl/ram_rom/sdram.sv), the canonical Sorgelig 3-port SDRAM controller
// used across most MiSTer arcade cores, targeting a single MT48LC16M16
// (or compatible) SDRAM chip on the DE10-Nano/MiSTer main board.
//
// Three independent request/ack ports (0/1/2), each byte-maskable
// (wrl/wrh) and word-addressed (addr[24:1], i.e. a 24-bit word address ->
// 32MB of byte-addressable space).
//
// ======================================================================
// BURST EXTENSION (Volfied) -- what changed and why
// ======================================================================
//
// Volfied's playfield is a 512KB bitmap that cannot fit in block RAM, so it
// lives in SDRAM and has to be scanned out in real time: 320 words per line
// x 240 lines x 60Hz = 4.61M reads/s. The stock controller retires ONE
// access every 7 clocks, so at the 48MHz clk_sys this core runs SDRAM at
// that is 6.86M accesses/s TOTAL. Scanout alone would take 67% of the whole
// memory system, on top of 68000 program fetches, 68000 bitmap read/write
// and PC090OJ sprite fetches. It does not fit. Hence bursts.
//
// THE BLOCKER NOBODY WROTE DOWN. Setting BURST_LENGTH in the mode register
// is NOT sufficient and on its own is actively wrong here, because of how
// the vendored controller wires the address:
//
//     STATE_START: SDRAM_A <= a[13:1];                 // ROW  = LOW  bits
//     STATE_CONT:  SDRAM_A <= {dqm, 2'b10, a[22:14]};  // COL  = HIGH bits
//
// The row comes from the LOW 13 bits of the word address and the column
// from the HIGH 9. A burst -- of any kind, mode-register or page-mode --
// increments the COLUMN, so consecutive burst beats would return words
// 8192 apart. Word 0 and word 1 are not even in the same row, they are in
// the same column of two different rows. Any burst work that does not fix
// this first produces a controller that bursts perfectly and returns
// garbage.
//
// So LINEAR_MAP was added:
//
//     LINEAR_MAP = 0   row = a[13:1],  col = a[22:14]   legacy, bit-identical
//     LINEAR_MAP = 1   row = a[22:10], col = a[9:1]     512 consecutive words
//                                                       share one row
//
// The mapping is purely internal -- it is the only place a word address is
// translated to (bank,row,col), and it is used for both writes and reads --
// so it is a bijection change that no client can observe, EXCEPT that
// sim/tb_rom_path.sv's chip_key() models it and must agree. Rainbow Islands
// builds keep LINEAR_MAP = 0 and are unaffected down to the pin.
//
// THE SECOND TRAP: BURST TERMINATE. The obvious design -- mode register
// BURST_LENGTH = 8, then CMD_BURST_TERMINATE to cut short the single-word
// accesses ports 0-2 make -- is ILLEGAL on this part. JEDEC and the Micron
// datasheet both state BURST TERMINATE may not be applied to a burst with
// auto-precharge, and every access this controller issues sets A10 = 1.
// The fix would be to drop auto-precharge and precharge explicitly, which
// costs states on the single-access path that ports 0-2 use for everything.
//
// This implementation instead leaves the mode register at BURST_LENGTH = 1
// and does PAGE-MODE reads: one ACTIVE followed by N back-to-back READ
// commands walking the column, A10 = 0 on all but the last and A10 = 1 on
// the last so the bank auto-precharges when the burst finishes. That is
// legal, needs no BURST TERMINATE anywhere, and leaves ports 0 and 1
// executing the exact command sequence they execute today.
//
//   8-word page-mode burst: ~16 clocks -> 2.0 clocks/word
//   8 single accesses:       56 clocks -> 7.0 clocks/word
//
// Scanout therefore drops from 67% of the memory system to ~19%.
//
// PORT SUMMARY after this change:
//   port 0   single access, r/w   68000 program ROM + bitmap r/w  (unchanged)
//   port 1   single access, r/w   PC080SN tile ROM               (unchanged)
//   port 2   single access OR burst read, len2 = 1 is bit-identical to before
//   port 3   burst read only      NEW -- Volfied bitmap scanout
//
// Burst data does NOT come out on dout0/1/2. It streams on burst_dout with
// burst_dout_valid, one word per beat, in address order. Only one burst can
// be in flight at a time, so the two burst-capable ports share that bus and
// each knows the data is its own because it is waiting on its own ack.
//
// REFRESH IS UNCHANGED AND STILL WINS. The refresh request is still tested
// first in the IDLE chain, so a pending refresh preempts a new burst; only
// an already-running burst delays it, by at most ~16 clocks. This core runs
// at 96MHz, so the request interval is 425 clocks (4.43us), safely below the
// SDRAM's 7.8us refresh limit. Keep that interval explicit: the old
// 850/425 split was written for a 48MHz deployment and left the 96MHz top
// with an 8.85us fallback interval.
// ----------------------------------------------------------------------

module sdram
#(
	// See the BURST EXTENSION block above. 0 = legacy Sorgelig row/column
	// split, bit-identical to the vendored controller. 1 = burst-friendly
	// linear mapping, REQUIRED for any port that issues len > 1.
	parameter bit LINEAR_MAP  = 1'b0,

	// IDLE arbitration order after refresh.
	//   0  port 3 (burst), then 0, 1, 2      -- legacy order for 0/1/2
	//   1  port 3 (burst), then 2, 1, 0      -- real-time first:
	//                                           scanout > sprites > CPU
	// Volfied needs 1: scanout and sprite fetch both have a hard scanline
	// deadline and the 68000 does not -- it just waits on DTACK.
	parameter bit RT_PRIORITY = 1'b0,

	// Bounded-latency guard for port 0 under RT_PRIORITY. Strict priority gives
	// the real-time ports what they need but leaves port 0 with UNBOUNDED wait:
	// volfied_bitmap.sv issues 41 back-to-back bursts of 8 at line start, and
	// sim/tb_volfied_boot.sv measured AS_n low for 669 clocks against a 656-clock
	// prefetch window -- i.e. a 68000 access that arrives during a prefetch waits
	// out the WHOLE prefetch. The 68000 ran at ~1/3 speed as a result (226 clocks
	// per MOVE.W (A0)+,(A1)+ iteration against its native 72 at 8 MHz).
	//
	// After this many consecutive grants to other ports while port 0 is waiting,
	// port 0 is promoted ahead of everything except refresh, for one access.
	//
	// This is a LATENCY fix, not a bandwidth one: the real-time ports use well
	// under half of each 3051-clock line, so there was always room for the CPU --
	// strict priority simply never handed it over. At the default of 2 the CPU
	// gets one single access per two bursts, costing scanout ~8 clocks per pair
	// and pushing a line's prefetch from ~656 to ~820 clocks. Still ample.
	//
	// Only has effect when RT_PRIORITY = 1. Rainbow Islands builds with
	// RT_PRIORITY = 0, where every reference below folds away at elaboration and
	// the netlist is unchanged.
	parameter [2:0] STARVE_LIMIT = 3'd2,
	parameter POCKET_FIXED_LENGTHS = 1'b0,
 parameter POCKET_CL3_CAPTURE = 1'b0,
 parameter POCKET_COLD_INIT = 1'b0
)
(

	// interface to the MT48LC16M16 chip
	inout  wire[15:0] SDRAM_DQ,   // 16 bit bidirectional data bus
	output reg [12:0] SDRAM_A,    // 13 bit multiplexed address bus
	output reg        SDRAM_DQML, // byte mask
	output reg        SDRAM_DQMH, // byte mask
	output reg  [1:0] SDRAM_BA,   // two banks
	output            SDRAM_nCS,  // a single chip select
	output reg        SDRAM_nWE,  // write enable
	output reg        SDRAM_nRAS, // row address select
	output reg        SDRAM_nCAS, // columns address select
	output            SDRAM_CLK,
	output            SDRAM_CKE,

	// cpu/chipset interface
	input             init,			// init signal after FPGA config to initialize RAM
	input             clk,			// 96 MHz controller clock
	`ifdef SDRAM_PHASE_CAPTURE
	input             clk_mem,		// 96 MHz 180-degree PLL clock forwarded to SDRAM_CLK
	input             clk_cap,		// retained for interface compatibility; DQ uses negedge clk_mem
	input             clk_mid,		// P077: retiming edge between clk_cap and clk (6.8 ns phase)
	`endif

	input      [24:1] addr0,
	input             wrl0,
	input             wrh0,
	input      [15:0] din0,
	output     [15:0] dout0,
	input             req0,
	// EXPLICIT POWER-UP VALUE on all four acks. The vendored controller left
	// these uninitialised, which is invisible on hardware (Cyclone V
	// registers power up to 0, and the req/ack toggle protocol only cares
	// that the two start EQUAL) but is not invisible in simulation: a 4-state
	// simulator starts them at X, `ack != req` evaluates to X, `if (X)` is
	// false, and the controller never accepts the first request from that
	// port. A bench then hangs or -- worse -- a `wait (ack == req)` falls
	// straight through and the test measures nothing while reporting a pass.
	// Costs nothing, and makes the simulation agree with the hardware.
	output reg        ack0 = 1'b0,

	input      [24:1] addr1,
	input             wrl1,
	input             wrh1,
	input      [15:0] din1,
	output     [15:0] dout1,
	input             req1,
	output reg        ack1 = 1'b0,

	input      [24:1] addr2,
	input             wrl2,
	input             wrh2,
	input      [15:0] din2,
	output     [15:0] dout2,
	input             req2,
	output reg        ack2 = 1'b0,
	// Words to read in this access, 1..8. Tie to 4'd1 for the legacy
	// single-access behaviour, which is then bit-identical to the vendored
	// controller. Ignored when the access is a write.
	input       [3:0] len2,

	// ---- port 3: burst read only (Volfied bitmap scanout) ----------------
	// addr3 must be aligned to len3 so the column walk cannot leave the row
	// (512 columns / 8 = 64 exactly, so an 8-aligned start is always safe).
	input      [24:1] addr3,
	input       [3:0] len3,       // 1..8
	input             req3,
	output reg        ack3 = 1'b0,

	// ---- streaming burst data (ports 2 and 3) -----------------------------
	// One word per beat, in ascending address order, starting the cycle
	// burst_dout_valid first rises. ack for the port is toggled on the beat
	// that carries the LAST word, so a client may use either the last valid
	// or the ack edge as its completion signal.
	output reg [15:0] burst_dout,
	output reg        burst_dout_valid,

	// WHICH PORT THE CURRENT BURST BELONGS TO. 0 = port 2, 1 = port 3.
	// The burst bus is shared, so a client that keys off burst_dout_valid
	// alone will consume the other port's beats: with a tile fetch pending
	// and a sample fetch winning arbitration, the sprite engine eats ADPCM
	// data. Valid from the first beat of a burst until the next one starts.
	output reg        burst_owner = 1'b0,

	// High only after the JEDEC initialization sequence has completed.
	// MiSTer ROM streaming must be backpressured until this is asserted or
	// the first downloaded bytes (including 68000 reset vectors) can be lost.
	output wire       ready, output wire pocket_quiescent
);

assign SDRAM_nCS = 0;
assign SDRAM_CKE = 1;


localparam RASCAS_DELAY   = 3'd2; // tRCD=20ns -> 2 cycles@85MHz
localparam BURST_LENGTH   = 3'd0; // 0=1, 1=2, 2=4, 3=8, 7=full page
                                  // DELIBERATELY LEFT AT 1. Bursts here are
                                  // page-mode (N back-to-back READ commands),
                                  // not mode-register bursts -- see the header
                                  // for why the mode-register route needs an
                                  // illegal BURST TERMINATE.
localparam ACCESS_TYPE    = 1'd0; // 0=sequential, 1=interleaved
localparam CAS_LATENCY    = (POCKET_FIXED_LENGTHS && POCKET_CL3_CAPTURE) ? 3'd3 : 3'd2; // 2/3 allowed
localparam OP_MODE        = 2'd0; // only 0 (standard operation) allowed
localparam NO_WRITE_BURST = 1'd1; // 0=write burst enabled, 1=only single access write

localparam MODE = { 3'b000, NO_WRITE_BURST, OP_MODE, CAS_LATENCY, ACCESS_TYPE, BURST_LENGTH};

// State counter widened from 3 to 4 bits: a full 8-word page-mode burst
// runs to state 15 (see BURST_TAIL below). States 0..6 are unchanged, so a
// single access still occupies exactly the same states it always did.
localparam STATE_IDLE  = 4'd0;             // state to check the requests
localparam STATE_START = STATE_IDLE+1'd1;  // state in which a new command is started
localparam STATE_CONT  = STATE_START+RASCAS_DELAY;
localparam STATE_READY = STATE_CONT+CAS_LATENCY+1'd1;
`ifdef SDRAM_PHASE_CAPTURE
// DQ is captured by clk_cap, re-registered into clk_sys, then consumed.
// P077: JEDEC CL3 data is launched by edge n+2 (not n+3 as the P076 model had).
// With fitted pad delays the window is 8.4..9.8 ns of clk_cap phase. dq_cap
// samples mid-window, dq_mid retimes on clk_mid; read latency is unchanged.
localparam STATE_CAPTURE = STATE_READY + 4'd1;
localparam STATE_LAST  = STATE_CAPTURE;
`else
localparam STATE_LAST  = STATE_READY;      // last state of a SINGLE access
`endif

// Extra states after the final beat of a burst, covering tRP for the
// auto-precharge the last READ triggered. tRP is 20ns = 1 clock at 48MHz;
// 2 is carried for margin and costs nothing measurable (2 clocks on a
// ~16-clock burst that moves 8 words).
localparam BURST_TAIL  = 4'd2;

reg  [3:0] state;
reg [22:1] a;
reg [15:0] data;
reg        we;
reg  [1:0] ba = 0;
reg  [1:0] dqm;
reg        active = 0;
reg  [3:0] ram_req = 0;
wire [2:0] wr = {wrl2|wrh2,wrl1|wrh1,wrl0|wrh0};

reg [15:0] dout;
assign dout0 = dout;
assign dout1 = dout;
assign dout2 = dout;


// LOCAL DEVIATION FROM UPSTREAM (MiSTer-devel/Arcade-Jackal_MiSTer). Upstream
// declares these AFTER the access manager below, which reads all three. Quartus
// tolerates that by creating implicit nets and merging them with the real
// declarations, but ModelSim rejects the file outright, so it cannot be
// compiled into a testbench as-is. `mode` is [1:0] and `reset` is [4:0], so an
// implicit 1-bit net is not merely cosmetic -- a tool resolving the merge the
// other way would truncate both. Only the declarations moved; no logic changed.
// Keep this move when syncing from upstream.
localparam MODE_NORMAL = 2'b00;
localparam MODE_RESET  = 2'b01;
localparam MODE_LDM    = 2'b10;
localparam MODE_PRE    = 2'b11;

reg [1:0] mode;
reg [4:0] reset=5'h1f;
/* Pocket-specific staged initialization, requiring the separate CL3 experiment.
 * init must stay asserted until the system PLL is locked, as in exact runtime.
 * Counter measures >200 us of continued 96 MHz clocks AFTER init deassertion.
 * Commands registered on clk; forwarded rising SDRAM CK half-cycle later. */
localparam COLD_ENABLE = POCKET_FIXED_LENGTHS && POCKET_CL3_CAPTURE && POCKET_COLD_INIT;
localparam [14:0] COLD_PRE   = 15'd20480;
localparam [14:0] COLD_REF1  = 15'd20483;
localparam [14:0] COLD_REF2  = 15'd20492;
localparam [14:0] COLD_MRS   = 15'd20501;
localparam [14:0] COLD_EMRS  = 15'd20504;
localparam [14:0] COLD_DONE  = 15'd20507;
reg [14:0] cold_time = 0;
reg cold_ready = 0;
generate if (COLD_ENABLE) begin:g_pocket_init
 always @(posedge clk) begin
   if(init) begin cold_time <= 0; cold_ready <= 0; end
   else if(!cold_ready) begin
     if(cold_time == COLD_DONE) cold_ready <= 1;
     else cold_time <= cold_time + 1'b1;
   end
 end
end endgenerate
// P077: pin-only DQM registers, same schedule as SDRAM_A[12:11]. Held high
// through cold init, released one clock later than before (bus is NOP there).
(* preserve, dont_merge *) reg [1:0] dqm_pin = 2'b11;
assign {SDRAM_DQMH,SDRAM_DQML} = dqm_pin;
assign pocket_quiescent = ready && state == STATE_IDLE && mode == MODE_NORMAL && !active && (ram_req == 0) && !burst_dout_valid && ({req3,req2,req1,req0} == {ack3,ack2,ack1,ack0});
assign ready = !init && (COLD_ENABLE ? cold_ready : ((reset == 0) && (mode == MODE_NORMAL)));

// ---- burst bookkeeping -------------------------------------------------
// burst_n   : total words this access will read (1 = plain single access,
//             which takes the ordinary 0..6 path and never sets bursting)
// bursting  : this access is a multi-word page-mode read
// The selected address a owns the next column during a burst; row/bank stay fixed.
// Final capture follows the fixed capture-state schedule, so a second beat counter is unnecessary.
reg  [3:0] burst_n;
reg        bursting;

// ---- port 0 starvation guard (see STARVE_LIMIT) ------------------------
// starve_cnt counts consecutive grants to OTHER ports taken while port 0 had
// a request outstanding. It saturates rather than wraps: wrapping would drop
// it back under the limit and hand the CPU straight back into starvation,
// which is the exact failure this exists to stop.
reg  [2:0] starve_cnt;
// Persistent refresh state is module-level so its cadence is explicit and
// directly observable in synthesis and simulation.
// Reset-reachable counts are 0..424 inclusive; bit 9 was never set.
reg  [8:0] rfs_cnt;
reg        rfs, rfs2;
wire       port0_pending = (ack0 != req0);
wire       port0_urgent  = RT_PRIORITY && port0_pending &&
                           (starve_cnt >= STARVE_LIMIT);

// Last state of the current access. A single access ends at STATE_LAST
// exactly as before; a burst of N ends N-1 beats later plus the tRP tail.
// Pocket fixed 1/2/4-word endpoint selector. Generic default retains math.
wire [3:0] end_state, end_issue, end_read, end_span, end_capture;
generate if (POCKET_FIXED_LENGTHS) begin:g_fixed_endpoints
 reg [19:0] endpoints;
 always @* begin
  case (burst_n)
   4'd1: endpoints = {4'(STATE_READY + 4'd1 - 4'd1 + BURST_TAIL), 4'(STATE_CONT + 4'd1), 4'(STATE_CONT + 4'd1 - 4'd1), 4'(STATE_LAST + 4'd1), 4'(STATE_LAST + 4'd1 - 4'd1)};
   4'd2: endpoints = {4'(STATE_READY + 4'd2 - 4'd1 + BURST_TAIL), 4'(STATE_CONT + 4'd2), 4'(STATE_CONT + 4'd2 - 4'd1), 4'(STATE_LAST + 4'd2), 4'(STATE_LAST + 4'd2 - 4'd1)};
   4'd4: endpoints = {4'(STATE_READY + 4'd4 - 4'd1 + BURST_TAIL), 4'(STATE_CONT + 4'd4), 4'(STATE_CONT + 4'd4 - 4'd1), 4'(STATE_LAST + 4'd4), 4'(STATE_LAST + 4'd4 - 4'd1)};
   default:
`ifdef SYNTHESIS
    endpoints = 20'bx;
`else
    endpoints = {4'(STATE_READY + burst_n - 4'd1 + BURST_TAIL), 4'(STATE_CONT + burst_n), 4'(STATE_CONT + burst_n - 4'd1), 4'(STATE_LAST + burst_n), 4'(STATE_LAST + burst_n - 4'd1)};
`endif
  endcase
 end
 assign {end_state,end_issue,end_read,end_span,end_capture}=endpoints;
end else begin:g_generic_endpoints
 assign {end_state,end_issue,end_read,end_span,end_capture}={4'(STATE_READY + burst_n - 4'd1 + BURST_TAIL), 4'(STATE_CONT + burst_n), 4'(STATE_CONT + burst_n - 4'd1), 4'(STATE_LAST + burst_n), 4'(STATE_LAST + burst_n - 4'd1)};
end endgenerate
wire [3:0] state_last = bursting ? end_state : STATE_LAST;

// The READ command is repeated on states STATE_CONT .. STATE_CONT+burst_n-1.
wire       issue_read  = active && !we && (state >= STATE_CONT) &&
                         (state < end_issue);
// ...and it is the final one (the one that carries auto-precharge) here.
wire       last_read   = active && !we && (state == end_read);
// Data for the READ issued at state k lands at state k+3, matching the
// single-access controller's STATE_READY = STATE_CONT+CAS_LATENCY+1.
// The shared burst return channel also carries one-word reads. Graphics
// clients are arbitrated through chasehq_burst_mux and deliberately use the
// same adapter for WORDS=1 and WORDS>1; suppressing the return pulse for a
// one-word transaction makes those clients see an immediate ack with stale
// data. The ordinary dout path remains active below for CPU/single-port users.
`ifdef SDRAM_PHASE_CAPTURE
wire       capture_win_base = active && !we &&
							  ((bursting && (state >= STATE_CAPTURE) &&
								(state <= end_capture)) ||
							   (!bursting && state == STATE_CAPTURE));
`else
wire       capture_win_base = active && !we &&
							  ((bursting && (state >= STATE_READY) &&
								(state < end_span)) ||
							   (!bursting && state == STATE_READY));
`endif
// The offline graphics trace found that the first returned SDRAM beat can
// still be present at the controller capture edge, causing the next beat to
// be captured twice.  The port-3 experiment changed colours but did not
// change disappearing sprites, so restore its baseline burst schedule here.
wire       capture_win = capture_win_base;
// For supported burst lengths 1..8, each capture state consumes exactly one word.
// The terminal state is STATE_LAST + burst_n - 1 in both capture modes.
wire       last_capture = state == end_capture;

// Hardware-proven Chase H.Q. Meathax capture path: sample DQ on the
// falling edge of the SAME 180-degree clock forwarded to SDRAM_CLK.
// Sharing that clock network avoids an independent capture-clock skew.
`ifdef SDRAM_PHASE_CAPTURE
reg [15:0] dq_cap;
wire [15:0] dq_rx;
generate if (POCKET_FIXED_LENGTHS && POCKET_CL3_CAPTURE) begin:g_cl3_experimental
 reg [15:0] dq_mid;
 always @(posedge clk_cap) dq_cap <= SDRAM_DQ;
 always @(posedge clk_mid) dq_mid <= dq_cap;
 assign dq_rx = dq_mid;
 end else begin:g_legacy_capture
 always @(negedge clk_mem) dq_cap <= SDRAM_DQ;
 assign dq_rx = dq_cap;
 end endgenerate
`endif

// Row and column extraction. See the LINEAR_MAP note in the header -- this
// is the ONLY place a word address becomes (row, column), which is why
// changing it is invisible to every client.
wire [12:0] row_addr = LINEAR_MAP ? a[22:10] : a[13:1];
wire  [8:0] col_addr = LINEAR_MAP ? a[9:1]   : a[22:14];

// Share the grant decision with an explicit onehot address select. The original
// ordered grant manager below still controls data, request, ACK, and timing.
// Do not use a parallel priority decoder with different X handling.
reg [3:0] addr_grant;
always @* begin
	addr_grant = 4'b0000;
	if (state == STATE_IDLE && mode == MODE_NORMAL && (!COLD_ENABLE || cold_ready)) begin
		if (rfs) addr_grant = 4'b0000;
		else if (port0_urgent) addr_grant = 4'b0001;
		else if (ack3 != req3) addr_grant = 4'b1000;
		else if (RT_PRIORITY ? (ack2 != req2) : (ack0 != req0))
			addr_grant = RT_PRIORITY ? 4'b0100 : 4'b0001;
		else if (ack1 != req1) addr_grant = 4'b0010;
		else if (RT_PRIORITY ? (ack0 != req0) : (ack2 != req2))
			addr_grant = RT_PRIORITY ? 4'b0001 : 4'b0100;
	end
end
// Reverse onehot case expresses mutually exclusive select intent without
// bitwise-OR corruption of a selected Z (which would turn Z into X).
reg [24:1] granted_addr;
always @* begin
 unique case (1'b1)
  addr_grant[0]: granted_addr=addr0;
  addr_grant[1]: granted_addr=addr1;
  addr_grant[2]: granted_addr=addr2;
  addr_grant[3]: granted_addr=addr3;
  default: granted_addr=24'd0;
 endcase
end

// Port 3 is read-only and never updates the old data latch.
reg [15:0] granted_data;
always @* begin
 unique case (1'b1)
  addr_grant[0]: granted_data=din0;
  addr_grant[1]: granted_data=din1;
  addr_grant[2]: granted_data=din2;
  default: granted_data=16'd0;
 endcase
end

// access manager
always @(posedge clk) begin
	if (init || (COLD_ENABLE && !cold_ready)) begin
		rfs_cnt <= 9'd0;
		rfs     <= 1'b0;
		rfs2    <= 1'b0;
		state    <= STATE_IDLE;
		active   <= 1'b0;
		ram_req <= 4'd0;
		we       <= 1'b0;
		dqm      <= 2'b00;
		bursting <= 1'b0;
		burst_n  <= 4'd1;
		starve_cnt <= 3'd0;
		ba       <= 2'd0;
		a        <= 22'd0;
		data     <= 16'd0;
		dout     <= 16'd0;
		burst_dout <= 16'd0;
		burst_dout_valid <= 1'b0;
		burst_owner <= 1'b0;
		ack0 <= 1'b0;
		ack1 <= 1'b0;
		ack2 <= 1'b0;
		ack3 <= 1'b0;
	end else begin
	rfs_cnt <= rfs_cnt + 1'd1;
	if (rfs_cnt == 9'd424) begin
		rfs <= 1;
		rfs_cnt <= 0;
	end

	if (rfs_cnt == 9'd212) rfs2 <= 1;

	if (|addr_grant) {ba,a} <= granted_addr;
	if (|addr_grant[2:0]) data <= granted_data;

	if(state == STATE_IDLE && mode == MODE_NORMAL) begin
		if (rfs) begin
			rfs <= 0;
			rfs2 <= 0;
			rfs_cnt <= 0;
			we <= 0;
			dqm <= 2'b00;
			active <= 0;
			bursting <= 0;
			burst_n <= 4'd1;
			state <= STATE_START;
		end
		// PORT 0 promoted, but ONLY after it has been passed over
		// STARVE_LIMIT times in a row. Refresh still outranks it -- a missed
		// refresh loses the whole array, which no latency argument beats.
		// One single access, then the counter clears and normal priority
		// resumes, so the real-time ports never lose two slots running.
		//
		// Safe to interleave: grants happen only at STATE_IDLE, so a burst has
		// always fully retired by the time we get here. Slipping a CPU access
		// between two bursts just delays the next one, and volfied_bitmap.sv
		// already waits on sc_ack before issuing it.
		else if (port0_urgent) begin
			we <= wr[0];
			dqm <= wr[0] ? ~{wrh0,wrl0} : 2'b00;
			ram_req[0] <= 1;
			burst_n <= 4'd1;
			bursting <= 0;
			starve_cnt <= 3'd0;
			active <= 1;
			rfs <= rfs2;
			state <= STATE_START;
		end
		// PORT 3 (burst read) leads the normal chain in both priority modes:
		// it is the only client with a hard real-time deadline it cannot
		// recover from -- a late scanline is a visibly torn line, whereas a
		// late 68000 just spends longer in DTACK. (That argument holds per
		// access but not without limit, which is what the guard above caps.)
		else if (ack3 != req3) begin
			if (RT_PRIORITY && port0_pending && starve_cnt != 3'd7)
				starve_cnt <= starve_cnt + 3'd1;
			we <= 0;
			dqm <= 2'b00;
			active <= 1;
			ram_req[3] <= 1;
			burst_n <= (len3 == 4'd0) ? 4'd1 : len3;
			// Port 3 ALWAYS takes the burst path, even at len3 = 1, so its
			// data always arrives on burst_dout and never on the shared
			// dout. A one-word "burst" costs 2 extra clocks for the tRP
			// tail; port 3 is scanout, which always asks for 8, so that
			// case exists only to keep the interface from having two modes.
			bursting <= 1'b1;
			rfs <= rfs2;
			state <= STATE_START;
		end
		else if (RT_PRIORITY ? (ack2 != req2) : (ack0 != req0)) begin
			if (RT_PRIORITY) begin
				we <= wr[2];
				dqm <= wr[2] ? ~{wrh2,wrl2} : 2'b00;
				ram_req[2] <= 1;
				burst_n <= (wr[2] || len2 == 4'd0) ? 4'd1 : len2;
				bursting <= !wr[2] && (len2 > 4'd1);
				if (port0_pending && starve_cnt != 3'd7)
					starve_cnt <= starve_cnt + 3'd1;
			end else begin
				we <= wr[0];
				dqm <= wr[0] ? ~{wrh0,wrl0} : 2'b00;
				ram_req[0] <= 1;
				burst_n <= 4'd1;
				bursting <= 0;
			end
			active <= 1;
			rfs <= rfs2;
			state <= STATE_START;
		end
		else if (ack1 != req1) begin
			if (RT_PRIORITY && port0_pending && starve_cnt != 3'd7)
				starve_cnt <= starve_cnt + 3'd1;
			we <= wr[1];
			dqm <= wr[1] ? ~{wrh1,wrl1} : 2'b00;
			active <= 1;
			ram_req[1] <= 1;
			burst_n <= 4'd1;
			bursting <= 0;
			rfs <= rfs2;
			state <= STATE_START;
		end
		else if (RT_PRIORITY ? (ack0 != req0) : (ack2 != req2)) begin
			if (RT_PRIORITY) begin
				we <= wr[0];
				dqm <= wr[0] ? ~{wrh0,wrl0} : 2'b00;
				ram_req[0] <= 1;
				burst_n <= 4'd1;
				bursting <= 0;
				// Served by normal priority, so the guard was not needed --
				// clear it either way, or the count would carry across into
				// the next contention and fire early.
				starve_cnt <= 3'd0;
			end else begin
				we <= wr[2];
				dqm <= wr[2] ? ~{wrh2,wrl2} : 2'b00;
				ram_req[2] <= 1;
				burst_n <= (wr[2] || len2 == 4'd0) ? 4'd1 : len2;
				bursting <= !wr[2] && (len2 > 4'd1);
			end
			active <= 1;
			rfs <= rfs2;
			state <= STATE_START;
		end
	end

	// Walk the column for the NEXT read command in the burst. Aligned starts
	// mean this can never carry out of the 9-bit column into a different row
	// (see the addr3 port comment).
	// Use the existing address latch's column slice, not a second latch/mux.
	// READ consumes the pre-edge column. Grant and issue never coincide.
	if (issue_read && bursting) begin
		if (LINEAR_MAP) a[9:1] <= a[9:1] + 9'd1;
		else            a[22:14] <= a[22:14] + 9'd1;
	end

	// ---- burst data streaming -------------------------------------------
	// One beat per capture state. ack is toggled on the LAST beat, so a
	// client that only watches ack still sees completion exactly once, and a
	// client that consumes burst_dout gets every word.
	burst_dout_valid <= 1'b0;
	if (capture_win) begin
		`ifdef SDRAM_PHASE_CAPTURE
		burst_dout       <= dq_rx;
		`else
		burst_dout       <= SDRAM_DQ;
		`endif
		// Space Gun production uses port 3 as the ONLY graphics/sample burst port.
		// Ports 1/2 are the two 68000 program-ROM readers. If their single-read
		// completion pulses leak onto this channel after the port-3 arbiter has
		// granted a waiting renderer, the CPU word is consumed as graphics beat 0.
		// Chase H.Q. fixed the same class of cross-port leak; gate it at the source.
		burst_dout_valid <= ram_req[3];
		// OWNER IS DERIVED PER BEAT, NOT AT GRANT TIME. ram_req is the
		// controller's own record of whose access is being served, and it is
		// what the ack toggle below keys off, so it cannot disagree with the
		// data on the bus. Setting the owner when a burst is granted instead
		// lets it flip while the previous burst's tail beats are still being
		// captured - which simulates fine and misattributes a beat on real
		// hardware, stalling whichever client loses it.
		burst_owner      <= ram_req[3];
		if (bursting) begin
			if (last_capture) begin
				if (ram_req[3]) ack3 <= req3;
				else if (ram_req[2]) ack2 <= req2;
			end
		end
	end

	// Single-access completion. Unchanged from the vendored controller
	// except for being held off while a burst is running -- a burst reports
	// through the terminal capture state above instead.
	`ifdef SDRAM_PHASE_CAPTURE
	if(state == STATE_CAPTURE && ram_req && !bursting) begin
		dout <= dq_rx;
	`else
	if(state == STATE_READY && ram_req && !bursting) begin
		dout <= SDRAM_DQ;
	`endif
		active <= 0;
		ram_req <= 0;
		if (ram_req[0]) ack0 <= req0;
		else if (ram_req[1]) ack1 <= req1;
		else if (ram_req[2]) ack2 <= req2;
		else if (ram_req[3]) ack3 <= req3;
	end

	// A burst releases the bus only after its tRP tail.
	if (bursting && state == state_last) begin
		active   <= 0;
		ram_req  <= 0;
		bursting <= 0;
	end

	if(mode != MODE_NORMAL || state != STATE_IDLE || reset) begin
		state <= state + 1'd1;
		if(state == state_last) state <= STATE_IDLE;
	end
	end
end


// initialization
// (MODE_* / mode / reset are declared above the access manager -- see the
// local-deviation note there.)
always @(posedge clk) begin
	reg init_old=0;
	init_old <= init;
	if(COLD_ENABLE) begin
		reset <= 0;
		mode <= MODE_NORMAL;
	end else if(init) begin
		reset <= 5'h1f;
		mode  <= MODE_RESET;
	end else if(init_old & ~init) reset <= 5'h1f;
	else if(state == STATE_LAST) begin
		if(reset != 0) begin
			reset <= reset - 5'd1;
			if(reset == 14)     mode <= MODE_PRE;
			else if(reset == 3) mode <= MODE_LDM;
			else                mode <= MODE_RESET;
		end
		else mode <= MODE_NORMAL;
	end
end

localparam CMD_NOP             = 3'b111;
localparam CMD_ACTIVE          = 3'b011;
localparam CMD_READ            = 3'b101;
localparam CMD_WRITE           = 3'b100;
localparam CMD_BURST_TERMINATE = 3'b110;   // never issued -- see header
localparam CMD_PRECHARGE       = 3'b010;
localparam CMD_AUTO_REFRESH    = 3'b001;
localparam CMD_LOAD_MODE       = 3'b000;

// Explicit tri-state output-enable. This is hardware-equivalent to the old
// procedural inout-reg form, but it is unambiguous to Quartus and Verilator.
reg [15:0] dq_out;
reg        dq_oe = 1'b0;
assign SDRAM_DQ = dq_oe ? dq_out : 16'hzzzz;

// SDRAM state machines
always @(posedge clk) begin
 if(COLD_ENABLE && (init || !cold_ready)) begin
  // Inhibit commands and DQ output throughout the stable-clock wait.
  {SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE} <= CMD_NOP;
  SDRAM_BA <= 2'b00;
  SDRAM_A <= 13'd0;
  dqm_pin <= 2'b11;
  dq_oe <= 1'b0;
  if(!init) case(cold_time)
   COLD_PRE: begin
    {SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE} <= CMD_PRECHARGE;
    SDRAM_A <= 13'b0010000000000; // A10 high: all banks
   end
   COLD_REF1,COLD_REF2:
    {SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE} <= CMD_AUTO_REFRESH;
   COLD_MRS: begin
    {SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE} <= CMD_LOAD_MODE;
    SDRAM_A <= MODE; // normal MRS, BA=00, BL1, CL3
   end
   COLD_EMRS: begin
    {SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE} <= CMD_LOAD_MODE;
    SDRAM_BA <= 2'b10;
    SDRAM_A <= 13'd0; // all-bank PASR coverage, full driver strength; board qualification pending
   end
   default: ;
  endcase
 end else begin
	if(state == STATE_START) SDRAM_BA <= (mode == MODE_NORMAL) ? ba : 2'b00;

	dq_oe <= 1'b0;

	// Command. The single-access cases are exactly the vendored ones; the
	// read case is now driven by issue_read so it repeats for a burst
	// instead of firing once at STATE_CONT.
	if (mode == MODE_NORMAL) begin
		if (state == STATE_START)
			{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= active ? CMD_ACTIVE : CMD_AUTO_REFRESH;
		else if (active && we && state == STATE_CONT) begin
			{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_WRITE;
			dq_out <= data;
			dq_oe  <= 1'b1;
		end
		else if (issue_read)
			{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_READ;
		else
			{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_NOP;
	end
	else if (mode == MODE_LDM && state == STATE_START)
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_LOAD_MODE;
	else if (mode == MODE_PRE && state == STATE_START)
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_PRECHARGE;
	else
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_NOP;

	// Address.
	//   STATE_START            row
	//   read/write command     {DQM, A10 = auto-precharge, A9 = 0, column}
	//
	// A10 CARRIES AUTO-PRECHARGE and that is the whole reason a burst can be
	// done at all without BURST TERMINATE: it is 0 for every READ but the
	// last, keeping the row open for the next column, and 1 on the last so
	// the bank closes itself. A single access sets it on its only READ and
	// so behaves exactly as before.
	if(mode == MODE_NORMAL) begin
		if (state == STATE_START)
			begin SDRAM_A <= row_addr; dqm_pin <= row_addr[12:11]; end
		else if (active && we && state == STATE_CONT)
			begin SDRAM_A <= {dqm, 2'b10, col_addr}; dqm_pin <= dqm; end
		else if (issue_read)
			begin SDRAM_A <= {dqm, last_read, 1'b0, col_addr}; dqm_pin <= dqm; end
	end
	else if(mode == MODE_LDM && state == STATE_START) begin SDRAM_A <= MODE; dqm_pin <= MODE[12:11]; end
	else if(mode == MODE_PRE && state == STATE_START) begin SDRAM_A <= 13'b0010000000000; dqm_pin <= 2'b00; end
	else begin SDRAM_A <= 0; dqm_pin <= 2'b00; end
 end
end

// synthesis translate_off
// A burst whose column walk leaves the row returns data from the START of
// the same row instead of the next row -- silently, and only for the beats
// past the boundary. Clients are required to align; this catches one that
// does not, in simulation, where it is cheap to find.
always @(posedge clk) begin
	if (POCKET_COLD_INIT && !COLD_ENABLE) $fatal(1,"cold init requires fixed Pocket CL3");
	if (POCKET_CL3_CAPTURE && !POCKET_FIXED_LENGTHS) $fatal(1,"CL3 experiment requires fixed Pocket lengths");
 if (mode == MODE_NORMAL && state == STATE_START && bursting) begin
 if (POCKET_CL3_CAPTURE && !(burst_n == 1 || burst_n == 2 || burst_n == 4)) $fatal(1,"Unsupported Pocket CL3 burst length");
		if (!LINEAR_MAP)
			$fatal(1, "sdram: burst requested with LINEAR_MAP=0 -- consecutive words are in different rows");
		// Widened deliberately: a 9-bit add would WRAP instead of exceeding
		// 0x1FF, so the check would pass on exactly the case it exists to
		// catch.
		if (({1'b0, a[9:1]} + {6'd0, burst_n} - 10'd1) > 10'h1FF)
			$fatal(1, "sdram: burst at col %0d len %0d crosses the row boundary", a[9:1], burst_n);
	end
end
// synthesis translate_on

// Hardware-proven Chase H.Q. Meathax forwarded-clock path. Keep the
// 180-degree memory clock on the dedicated DDR output clock network rather
// than routing clk_mem through the general output data path.
altddio_out
#(
	.extend_oe_disable("OFF"),
	.intended_device_family("Cyclone V"),
	.invert_output("OFF"),
	.lpm_hint("UNUSED"),
	.lpm_type("altddio_out"),
	.oe_reg("UNREGISTERED"),
	.power_up_high("OFF"),
	.width(1)
)
sdramclk_ddr
(
`ifdef SDRAM_PHASE_CAPTURE
	.datain_h(1'b1),
	.datain_l(1'b0),
	.outclock(clk_mem),
`else
	.datain_h(1'b0),
	.datain_l(1'b1),
	.outclock(clk),
`endif
	.dataout(SDRAM_CLK),
	.aclr(1'b0),
	.aset(1'b0),
	.oe(1'b1),
	.outclocken(1'b1),
	.sclr(1'b0),
	.sset(1'b0)
);

endmodule