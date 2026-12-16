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
// REFRESH HAS PRIORITY. An in-flight burst can delay a pending refresh
// by up to ~16 clocks. Old 850-clock idle cadence measured 852 clocks at
// 96MHz (8.875us), exceeding the 8192/64ms SDRAM requirement (7.813us).
// CHQM-019 source-level Verilator RED/GREEN: CLK-derived 7us interval gives
// at most 673 idle clocks (96MHz) or 561 (80MHz) in tested simulations;
// loaded modeled-port cases both passed. rfs2 requests an earlier refresh
// if traffic is served after half the counter period. This changes refresh
// cadence only; physical SDRAM and TimeQuest qualification remain separate.
// ----------------------------------------------------------------------

module zt_sdram_toki_p024_cl3_96_safe_p005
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

	// Chase HQ has deadline-bearing video on BOTH burst ports. Strict
	// 3 > 0 > 1 > 2 priority can starve the tilemap while sprite/road and
	// dual-CPU requests keep arriving. Rotate after each complete access;
	// refresh retains precedence and a burst is never interrupted.
	parameter bit FAIR_ARBITRATION = 1'b0,

	// Train the phase-capture pipeline before accepting client accesses.
	// The reserved words are outside every Chase HQ download/read region.
	parameter integer CTRL_CLK_HZ = 96_000_000,
	parameter bit CALIBRATE_READS = 1'b0
)
(

	// interface to the MT48LC16M16 chip
	inout  wire[15:0] SDRAM_DQ,   // 16 bit bidirectional data bus
	output reg [12:0] SDRAM_A,    // 13 bit multiplexed address bus
	output reg        SDRAM_DQML = 1'b1, // byte mask
	output reg        SDRAM_DQMH = 1'b1, // byte mask
	output reg  [1:0] SDRAM_BA,   // two banks
	output            SDRAM_nCS,  // a single chip select
	output reg        SDRAM_nWE = 1'b1,  // write enable
	output reg        SDRAM_nRAS = 1'b1, // row address select
	output reg        SDRAM_nCAS = 1'b1, // columns address select
	output            SDRAM_CLK,
	output reg        SDRAM_CKE = 1'b0,
    output wire       ready,
    // Independently asserted stable host fault; no clock needed for DQ release.
    input wire independent_host_fault,

	// cpu/chipset interface
	input             init,			// init signal after FPGA config to initialize RAM
	input             clk,        // actual 60MHz system/controller
    input             clk_fwd,    // actual 60MHz PLL +5ns
    input             clk_input_capture_T265, // 60MHz +2.5ns sample clock
	`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
	input             clk_mem,		// 96 MHz 180-degree PLL clock forwarded to SDRAM_CLK
	input             clk_cap,		// phase-shifted clock for DQ input capture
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
	output reg        burst_owner = 1'b0
);

// 8192 refresh commands / 64ms for the identified non-automotive SDRAM.
// Request every <=7us at the nominal controller clock, leaving >0.8us
// for completion of an in-flight access before the refresh command.
// If the actual PLL clock changes, CTRL_CLK_HZ must match that new clock.
localparam integer REFRESH_PERIOD_CYCLES = (CTRL_CLK_HZ / 1_000_000) * 7;
localparam integer REFRESH_LIMIT = REFRESH_PERIOD_CYCLES - 1;
localparam integer REFRESH_HALF = (REFRESH_PERIOD_CYCLES / 2) - 1;

assign SDRAM_nCS = 0;
// CKE is driven by a dedicated asynchronously clamped register.
// P002: expose completed mobile init, not a speculative timer.
assign ready = !init && mode == MODE_NORMAL;
// Pocket mobile SDRAM: DQM high throughout power-up/MRS/EMRS.
// DQM is registered in lockstep with the effective address and mode.

localparam RASCAS_DELAY   = 3'd2; // tRCD <= 20 ns (MT48LC16M16/-6 SDRAM); 2 cycles at 96 MHz
localparam BURST_LENGTH   = 3'd0; // 0=1, 1=2, 2=4, 3=8, 7=full page
                                  // DELIBERATELY LEFT AT 1. Bursts here are
                                  // page-mode (N back-to-back READ commands),
                                  // not mode-register bursts -- see the header
                                  // for why the mode-register route needs an
                                  // illegal BURST TERMINATE.
localparam ACCESS_TYPE    = 1'd0; // 0=sequential, 1=interleaved
localparam CAS_LATENCY    = 3'd3; // CL3 required for AS4C32M16MSA at 96MHz
localparam OP_MODE        = 2'd0; // only 0 (standard operation) allowed
localparam NO_WRITE_BURST = 1'd1; // 0=write burst enabled, 1=only single access write

localparam MODE = { 3'b000, NO_WRITE_BURST, OP_MODE, CAS_LATENCY, ACCESS_TYPE, BURST_LENGTH};

// A full eight-word page-mode transaction completes at state 15.
localparam STATE_IDLE  = 4'd0;             // state to check the requests
localparam STATE_START = STATE_IDLE+1'd1;  // state in which a new command is started
localparam STATE_CONT  = STATE_START+RASCAS_DELAY;
localparam STATE_READY = STATE_CONT+CAS_LATENCY+1'd1;
`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
// DQ is captured on the falling edge of the forwarded-memory clock,
// then transferred into clk_sys by the output registers.
localparam STATE_CAPTURE = STATE_READY + 4'd2;
localparam STATE_LAST  = STATE_CAPTURE;

localparam [15:0] CAL_WORD0 = 16'h1357, CAL_WORD1 = 16'hECA8;
typedef enum logic [2:0] {
	CAL_WRITE0, CAL_WRITE1, CAL_READ, CAL_VERIFY, CAL_READY, CAL_FAILED
} cal_state_t;
cal_state_t cal_state;
reg cal_access, read_capture_early;
reg [15:0] cal_early0, cal_early1, cal_late0, cal_late1;
wire calibration_done = cal_state == CAL_READY;
`else
// T264 experimental later DDR DQ read capture. No physical signoff.
localparam STATE_LAST  = STATE_READY + 4'd1;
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
localparam [2:0] MODE_NORMAL  = 3'd0;
localparam [2:0] MODE_RESET   = 3'd1;
localparam [2:0] MODE_LDM     = 3'd2;
localparam [2:0] MODE_PRE     = 3'd3;
localparam [2:0] MODE_REFRESH = 3'd4;
localparam [2:0] MODE_EMR = 3'd5; // mobile SDRAM extended mode register
localparam integer POWERUP_CYCLES = (CTRL_CLK_HZ + 4999) / 5000;
localparam integer POWERUP_WIDTH = $clog2(POWERUP_CYCLES + 1);
reg [2:0] mode = MODE_RESET;
reg [POWERUP_WIDTH-1:0] powerup_wait = POWERUP_WIDTH'(POWERUP_CYCLES);
reg [2:0] init_steps = 3'd6;

// ---- burst bookkeeping -------------------------------------------------
// burst_n   : total words this access will read (1 = plain single access,
//             which takes the ordinary 0..6 path and never sets bursting)
// bursting  : this access is a multi-word page-mode read
// burst_col : column presented on the NEXT READ command
// beats     : words still to be delivered on burst_dout
reg  [3:0] burst_n;
reg        bursting;
reg  [8:0] burst_col;
reg  [3:0] beats;

// ---- port 0 starvation guard (see STARVE_LIMIT) ------------------------
// starve_cnt counts consecutive grants to OTHER ports taken while port 0 had
// a request outstanding. It saturates rather than wraps: wrapping would drop
// it back under the limit and hand the CPU straight back into starvation,
// which is the exact failure this exists to stop.
reg  [2:0] starve_cnt;
wire       port0_pending = (ack0 != req0);
wire       port0_urgent  = RT_PRIORITY && port0_pending &&
                           (starve_cnt >= STARVE_LIMIT);

reg [1:0] fair_next;
wire [3:0] pending_ports = {ack3 != req3, ack2 != req2,
                            ack1 != req1, ack0 != req0};
reg [3:0] fair_grant;
always @* begin
	fair_grant = 4'b0000;
	for (integer i = 0; i < 4; i = i + 1)
		if (fair_grant == 0 && pending_ports[2'(fair_next + i)])
			fair_grant[2'(fair_next + i)] = 1'b1;
end

// Last state of the current access. A single access ends at STATE_LAST
// exactly as before; a burst of N ends N-1 beats later plus the tRP tail.
`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
wire spaced_pair=1'b0;
wire [3:0] read_span=burst_n-4'd1;
wire [3:0] state_last = bursting ? (STATE_CAPTURE + burst_n - 4'd1) : STATE_LAST;
`else
// Test-only spaced length-two port3 page reads. NOP between READs
// keeps the proven single-word sample cycle distinct from next word.
wire spaced_pair=bursting && ram_req[3] && burst_n==4'd2;
wire [3:0] read_span=spaced_pair?4'd2:burst_n-4'd1;
wire [3:0] state_last = bursting ? (STATE_READY + read_span + BURST_TAIL + 4'd1) : ((active && !we) ? STATE_LAST + 4'd1 : STATE_LAST);
`endif

// The READ command is repeated on states STATE_CONT .. STATE_CONT+burst_n-1.
wire issue_read=active&&!we &&
 (spaced_pair ? (state==STATE_CONT || state==STATE_CONT+4'd2) :
 ((state>=STATE_CONT)&&(state<STATE_CONT+burst_n)));
// ...and it is the final one (the one that carries auto-precharge) here.
wire last_read=active&&!we&&(state==STATE_CONT+read_span);
// Data for the READ issued at state k lands at state k+3, matching the
// single-access controller's STATE_READY = STATE_CONT+CAS_LATENCY+1.
// The shared burst return channel also carries one-word reads. Graphics
// clients are arbitrated through chasehq_burst_mux and deliberately use the
// same adapter for WORDS=1 and WORDS>1; suppressing the return pulse for a
// one-word transaction makes those clients see an immediate ack with stale
// data. The ordinary dout path remains active below for CPU/single-port users.
`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
// DQ can reach the input register one system cycle earlier than the
// previous fixed-delay model assumed. Train the word identity, not merely
// successful single reads: a late two-word read is {word1,word1} on hardware.
wire [3:0] burst_capture_start = read_capture_early
                                 ? STATE_READY + 4'd1 : STATE_CAPTURE;
wire       capture_win_base = active && !we &&
							  ((bursting && (state >= burst_capture_start) &&
								(state <= (burst_capture_start + burst_n - 4'd1))) ||
							   (!bursting && state == burst_capture_start));
`else
wire       capture_win_base = active && !we &&
                              ((bursting && (spaced_pair ?
                              (state==STATE_READY+4'd2 || state==STATE_READY+4'd4) :
                              ((state>=STATE_READY+4'd2)&&(state<STATE_READY+burst_n+4'd2)))) ||
                              (!bursting && state == STATE_READY+4'd2));
`endif
wire       capture_win = capture_win_base;
// T264 physical DQ output sampled on alternate edge of 60MHz sys.
reg [15:0] t264_native_negedge_data;
always @(posedge clk_input_capture_T265) t264_native_negedge_data <= SDRAM_DQ;
// Pocket mobile CL2 launches data from the edge AFTER READ, so sample
// +2.5ns sys / 2.5ns before the next forwarded edge. Delay the captured
// word by one sys clock to PRESERVE original request/ACK/beat cadence.
reg [15:0] pocket_capture_delayed;
// P010 phase trial: transfer on the following falling SYS edge, then
// register on the rising SYS edge. Preserve one word per clock; capture
// window delayed one cycle to keep request/response word identity exact.
reg [15:0] pocket_capture_mid;
always @(negedge clk) pocket_capture_mid <= t264_native_negedge_data;
always @(posedge clk) pocket_capture_delayed <= pocket_capture_mid;


// Phase-capture hardware path: a DDR output cell forwards the 180-degree
// PLL clock. DQ is sampled +0.521 ns from clk_sys, in the cycle after its
// pin-clock launch. The output registers perform the clk_sys transfer;
// a redundant intermediate register would add an extra service cycle.
// The input setup AND next-word hold boundaries are checked on every beat.
`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
reg [15:0] dq_cap;
// Sharing the forwarded-clock network removes the independent capture
// counter's clock skew and lets TimeQuest remove common clock pessimism.
always @(negedge clk_mem) dq_cap <= SDRAM_DQ;
`endif

// Row and column extraction. See the LINEAR_MAP note in the header -- this
// is the ONLY place a word address becomes (row, column), which is why
// changing it is invisible to every client.
wire [12:0] row_addr = LINEAR_MAP ? a[22:10] : a[13:1];
wire  [8:0] col_addr = LINEAR_MAP ? a[9:1]   : a[22:14];

// access manager
always @(posedge clk) begin
	reg [9:0] rfs_cnt;
	reg rfs, rfs2;
	if (init) begin
		rfs_cnt <= 10'd0;
		rfs     <= 1'b0;
		rfs2    <= 1'b0;
		state    <= STATE_IDLE;
		active   <= 1'b0;
		ram_req <= 4'd0;
		we       <= 1'b0;
		dqm      <= 2'b00;
		bursting <= 1'b0;
		burst_n  <= 4'd1;
		beats    <= 4'd0;
		burst_col <= 9'd0;
		starve_cnt <= 3'd0;
		fair_next <= 2'd0;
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
		`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
		cal_state <= CALIBRATE_READS ? CAL_WRITE0 : CAL_READY;
		cal_access <= 1'b0;
		read_capture_early <= 1'b0;
		cal_early0 <= 16'd0; cal_early1 <= 16'd0;
		cal_late0 <= 16'd0; cal_late1 <= 16'd0;
		`endif
	end else begin
	rfs_cnt <= rfs_cnt + 1'd1;
	if (rfs_cnt == REFRESH_LIMIT) begin
		rfs <= 1;
		rfs_cnt <= 0;
	end

	if (rfs_cnt == REFRESH_HALF) rfs2 <= 1;

	`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
	if (cal_access && cal_state == CAL_READ) begin
		if (state == STATE_READY + 4'd1) cal_early0 <= dq_cap;
		if (state == STATE_CAPTURE) begin
			cal_early1 <= dq_cap;
			cal_late0 <= dq_cap;
		end
		if (state == STATE_CAPTURE + 4'd1) cal_late1 <= dq_cap;
	end
	if (cal_state == CAL_VERIFY) begin
		if (cal_early0 == CAL_WORD0 && cal_early1 == CAL_WORD1) begin
			read_capture_early <= 1'b1;
			cal_state <= CAL_READY;
		end else if (cal_late0 == CAL_WORD0 && cal_late1 == CAL_WORD1) begin
			read_capture_early <= 1'b0;
			cal_state <= CAL_READY;
		end else cal_state <= CAL_FAILED;
	end
	// Internal accesses never acknowledge or publish data to a client.
	if (cal_access && state == state_last) begin
		cal_access <= 1'b0;
		active <= 1'b0;
		bursting <= 1'b0;
		case (cal_state)
			CAL_WRITE0: cal_state <= CAL_WRITE1;
			CAL_WRITE1: cal_state <= CAL_READ;
			CAL_READ:   cal_state <= CAL_VERIFY;
			default: ;
		endcase
	end
	`endif

	if(state == STATE_IDLE && mode == MODE_NORMAL) begin
		if (FAIR_ARBITRATION && !rfs) begin
			if (port0_urgent) fair_next <= 2'd1;
			else case (fair_grant)
				4'b0001: fair_next <= 2'd1;
				4'b0010: fair_next <= 2'd2;
				4'b0100: fair_next <= 2'd3;
				4'b1000: fair_next <= 2'd0;
				default: ;
			endcase
		end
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
		`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
		else if (!calibration_done) begin
			if (cal_state == CAL_WRITE0 || cal_state == CAL_WRITE1 || cal_state == CAL_READ) begin
				// Bank 3, final row, columns 510/511: word addresses
				// FFFFFE/FFFFFF. Chase HQ's last ROM word is 417FFF.
				ba <= 2'd3;
				a <= (cal_state == CAL_WRITE1) ? 22'h3FFFFF : 22'h3FFFFE;
				data <= (cal_state == CAL_WRITE1) ? CAL_WORD1 : CAL_WORD0;
				we <= cal_state != CAL_READ;
				dqm <= 2'b00;
				active <= 1'b1;
				ram_req <= 4'd0;
				burst_n <= (cal_state == CAL_READ) ? 4'd2 : 4'd1;
				beats <= 4'd2;
				bursting <= cal_state == CAL_READ;
				burst_col <= 9'd510;
				cal_access <= 1'b1;
				state <= STATE_START;
			end
		end
		`endif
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
			{ba,a} <= addr0;
			data <= din0;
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
		else if (FAIR_ARBITRATION ? fair_grant[3] : (ack3 != req3)) begin
			if (RT_PRIORITY && port0_pending && starve_cnt != 3'd7)
				starve_cnt <= starve_cnt + 3'd1;
			{ba,a} <= addr3;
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
			burst_col <= LINEAR_MAP ? addr3[9:1] : addr3[22:14];
			beats <= (len3 == 4'd0) ? 4'd1 : len3;
			rfs <= rfs2;
			state <= STATE_START;
		end
		else if (FAIR_ARBITRATION ? (RT_PRIORITY ? fair_grant[2] : fair_grant[0]) :
		                          (RT_PRIORITY ? (ack2 != req2) : (ack0 != req0))) begin
			if (RT_PRIORITY) begin
				{ba,a} <= addr2;
				data <= din2;
				we <= wr[2];
				dqm <= wr[2] ? ~{wrh2,wrl2} : 2'b00;
				ram_req[2] <= 1;
				burst_n <= (wr[2] || len2 == 4'd0) ? 4'd1 : len2;
				bursting <= !wr[2] && (len2 > 4'd1);
				burst_col <= LINEAR_MAP ? addr2[9:1] : addr2[22:14];
				beats <= (wr[2] || len2 == 4'd0) ? 4'd1 : len2;
				if (port0_pending && starve_cnt != 3'd7)
					starve_cnt <= starve_cnt + 3'd1;
			end else begin
				{ba,a} <= addr0;
				data <= din0;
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
		else if (FAIR_ARBITRATION ? fair_grant[1] : (ack1 != req1)) begin
			if (RT_PRIORITY && port0_pending && starve_cnt != 3'd7)
				starve_cnt <= starve_cnt + 3'd1;
			{ba,a} <= addr1;
			data <= din1;
			we <= wr[1];
			dqm <= wr[1] ? ~{wrh1,wrl1} : 2'b00;
			active <= 1;
			ram_req[1] <= 1;
			burst_n <= 4'd1;
			bursting <= 0;
			rfs <= rfs2;
			state <= STATE_START;
		end
		else if (FAIR_ARBITRATION ? (RT_PRIORITY ? fair_grant[0] : fair_grant[2]) :
		                          (RT_PRIORITY ? (ack0 != req0) : (ack2 != req2))) begin
			if (RT_PRIORITY) begin
				{ba,a} <= addr0;
				data <= din0;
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
				{ba,a} <= addr2;
				data <= din2;
				we <= wr[2];
				dqm <= wr[2] ? ~{wrh2,wrl2} : 2'b00;
				ram_req[2] <= 1;
				burst_n <= (wr[2] || len2 == 4'd0) ? 4'd1 : len2;
				bursting <= !wr[2] && (len2 > 4'd1);
				burst_col <= LINEAR_MAP ? addr2[9:1] : addr2[22:14];
				beats <= (wr[2] || len2 == 4'd0) ? 4'd1 : len2;
			end
			active <= 1;
			rfs <= rfs2;
			state <= STATE_START;
		end
	end

	// Walk the column for the NEXT read command in the burst. Aligned starts
	// mean this can never carry out of the 9-bit column into a different row
	// (see the addr3 port comment).
	if (issue_read) burst_col <= burst_col + 9'd1;

	// ---- burst data streaming -------------------------------------------
	// One beat per capture state. ack is toggled on the LAST beat, so a
	// client that only watches ack still sees completion exactly once, and a
	// client that consumes burst_dout gets every word.
	burst_dout_valid <= 1'b0;
	if (capture_win) begin
		`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
		burst_dout       <= dq_cap;
		`else
		burst_dout       <= pocket_capture_delayed;
		`endif
		// Only ports 2/3 own the graphics burst return channel. CPU/port0/1
		// single reads use dout0/dout1 and must never look like graphics beats.
		// Leaking those pulses can wrap chasehq_gfx_adapter words_received and
		// strand it permanently in A_WAIT after its real ACK.
		burst_dout_valid <= ram_req[2] || ram_req[3];
		// OWNER IS DERIVED PER BEAT, NOT AT GRANT TIME. ram_req is the
		// controller's own record of whose access is being served, and it is
		// what the ack toggle below keys off, so it cannot disagree with the
		// data on the bus. Setting the owner when a burst is granted instead
		// lets it flip while the previous burst's tail beats are still being
		// captured - which simulates fine and misattributes a beat on real
		// hardware, stalling whichever client loses it.
		burst_owner      <= ram_req[3];
		if (bursting) begin
			beats <= beats - 4'd1;
			if (beats == 4'd1) begin
				if (ram_req[3]) ack3 <= req3;
				else if (ram_req[2]) ack2 <= req2;
			end
		end
	end

	// Single-access completion. Unchanged from the vendored controller
	// except for being held off while a burst is running -- a burst reports
	// through the beat counter above instead.
	`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
	if(state == burst_capture_start && ram_req && !bursting) begin
		dout <= dq_cap;
	`else
	if(state == STATE_READY+(we?4'd1:4'd2) && ram_req && !bursting) begin
		dout <= pocket_capture_delayed;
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

	if(mode != MODE_NORMAL || state != STATE_IDLE) begin
		state <= state + 1'd1;
		if(state == state_last) state <= STATE_IDLE;
	end
	end
end


// initialization
// (MODE_* and mode are declared above the access manager -- see the
// local-deviation note there.)
always @(posedge clk) begin
	if (init) begin
		powerup_wait <= POWERUP_WIDTH'(POWERUP_CYCLES);
		init_steps <= 3'd6;
		mode <= MODE_RESET;
	end else if (powerup_wait != 0) begin
		// Keep NOP on the pins for 200 us after the memory clock is stable.
		powerup_wait <= powerup_wait - 1'b1;
	end else if (state == STATE_LAST && mode != MODE_NORMAL) begin
		// Each command gets a complete access slot for tRP, tRFC, or tMRD.
		case (init_steps)
			3'd6: mode <= MODE_PRE;
			3'd5, 3'd4: mode <= MODE_REFRESH;
			3'd3: mode <= MODE_LDM;
			3'd2: mode <= MODE_EMR; // BA=2, full array refresh, full drive
			3'd0: mode <= MODE_NORMAL;
			default: mode <= MODE_RESET;
		endcase
		if (init_steps != 0) init_steps <= init_steps - 1'b1;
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

// Data bus tri-state. This used to be `inout reg SDRAM_DQ` driven procedurally
// with `SDRAM_DQ <= 'Z`. Quartus infers a real tri-state buffer from that, so
// hardware was fine -- but Verilator does not model a procedural 'Z on an inout
// reg: the reg simply keeps the last written word and the controller goes on
// driving the bus forever. The chip model's read data then loses the conflict
// and every read returns the last byte pair written during the ROM download.
// That is why a full download made the 68000 read ffff for its reset vector and
// double-fault, while a short download (whose last write happened to be 0000)
// booted. Explicit oe + continuous assign is the standard tri-state idiom,
// synthesises to the identical buffer, and models correctly in both tools.
reg [15:0] dq_out;
reg        dq_oe = 1'b0;
// Separate pin OE: identical healthy drive interval to dq_oe, with the
// immediate sticky fault moved to its async-clear, not the OE routing cone.
reg dq_pin_oe=1'b0;
wire dq_drive_next=!init && mode==MODE_NORMAL && active && we &&
                   (state==STATE_CONT-4'd1 || state==STATE_CONT);
always @(posedge clk or posedge independent_host_fault)
    if(independent_host_fault) dq_pin_oe<=1'b0;
    else dq_pin_oe<=dq_drive_next;
assign SDRAM_DQ = dq_pin_oe ? dq_out : 16'hzzzz;
always @(posedge clk or posedge independent_host_fault)
    if(independent_host_fault) SDRAM_CKE<=1'b0;
    else SDRAM_CKE<=1'b1;
always @(posedge clk or posedge independent_host_fault) begin
    if(independent_host_fault) {SDRAM_DQMH,SDRAM_DQML}<=2'b11;
    else if(init) {SDRAM_DQMH,SDRAM_DQML}<=2'b11;
    else if(mode!=MODE_NORMAL) begin
        // Same cycle as the mode transition to NORMAL; preceding A is zero.
        if(state==STATE_LAST && powerup_wait==0 && init_steps==0)
            {SDRAM_DQMH,SDRAM_DQML}<=2'b00;
        else {SDRAM_DQMH,SDRAM_DQML}<=2'b11;
    end else if(state==STATE_START) {SDRAM_DQMH,SDRAM_DQML}<=row_addr[12:11];
    else if((active && we && state==STATE_CONT) || issue_read)
        {SDRAM_DQMH,SDRAM_DQML}<=dqm;
end

// SDRAM state machines
always @(posedge clk) begin
	if(state == STATE_START) SDRAM_BA <= (mode == MODE_NORMAL) ? ba : (mode == MODE_EMR ? 2'b10 : 2'b00);

	// T295 isolated early write-data / output-enable setup experiment:
	// set FPGA data one 60MHz controller clock BEFORE WRITE command.
	// The physical SDRAM pins only accept it on following WRITE strobe.
	// Keep DQ driven through WRITE strobe and release one clk later.
	// Original SDRAM_CMD, BA, A, SDRAM_CLK and read sampling unchanged.
	dq_oe <= 1'b0;
	if(!init && mode == MODE_NORMAL && active && we &&
	   (state == (STATE_CONT - 4'd1))) begin
		dq_out <= data;
		dq_oe <= 1'b1;
	end

	if(!init && mode==MODE_NORMAL && active && we && state==STATE_CONT)
        dq_oe<=1'b1;
end
// Direct pin command FFs, safe with stopped clock, no combinational clamp.
always @(posedge clk or posedge independent_host_fault) begin
    if(independent_host_fault)
        {SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE}<=CMD_NOP;
    else begin
	// Command. The single-access cases are exactly the vendored ones; the
	// read case is now driven by issue_read so it repeats for a burst
	// instead of firing once at STATE_CONT.
	if (init)
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_NOP;
	else if (mode == MODE_NORMAL) begin
		if (state == STATE_START)
			{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= active ? CMD_ACTIVE : CMD_AUTO_REFRESH;
		else if (active && we && state == STATE_CONT)
			begin
				{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_WRITE;
				// Physical DQ data registered before WRITE clock;
				// hold DQ through chip's WRITE sampling setup/hold.
			end
		else if (issue_read)
			{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_READ;
		else
			{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_NOP;
	end
	else if ((mode == MODE_LDM || mode == MODE_EMR) && state == STATE_START)
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_LOAD_MODE;
	else if (mode == MODE_PRE && state == STATE_START)
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_PRECHARGE;
	else if (mode == MODE_REFRESH && state == STATE_START)
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_AUTO_REFRESH;
	else
		{SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} <= CMD_NOP;

    end
end
always @(posedge clk) begin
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
			SDRAM_A <= row_addr;
		else if (active && we && state == STATE_CONT)
			SDRAM_A <= {dqm, 2'b10, col_addr};
		else if (issue_read)
			SDRAM_A <= {dqm, last_read, 1'b0, bursting ? burst_col : col_addr};
	end
	else if(mode == MODE_LDM && state == STATE_START) SDRAM_A <= MODE;
	else if(mode == MODE_EMR && state == STATE_START) SDRAM_A <= 13'd0;
	else if(mode == MODE_PRE && state == STATE_START) SDRAM_A <= 13'b0010000000000;
	else SDRAM_A <= 0;
end

// synthesis translate_off
// A burst whose column walk leaves the row returns data from the START of
// the same row instead of the next row -- silently, and only for the beats
// past the boundary. Clients are required to align; this catches one that
// does not, in simulation, where it is cheap to find.
always @(posedge clk) begin
	if (mode == MODE_NORMAL && state == STATE_START && bursting) begin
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

// Keep the forwarded clock on the dedicated I/O clock path. A direct
// assignment from clk_mem routes the clock through the general data input
// of the output buffer, adding several ns to the SDRAM read round trip.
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
`ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
	.datain_h(1'b1),
	.datain_l(1'b0),
	.outclock(clk_mem),
`else
    // T856: advance original physical DDR SDRAM clock by 3.333ns.
    // Original rising was on falling clk_sys edge (8.333ns delay).
    // New rising at clk_sys+5ns, all 60MHz game clocks unchanged.
    .datain_h(1'b1),
    .datain_l(1'b0),
    .outclock(clk_fwd),
`endif
	.dataout(SDRAM_CLK),
	.aclr(1'b0),
	.aset(1'b0),
	.oe(1'b1),
	.oe_out(),
	.outclocken(1'b1),
	.sclr(1'b0),
	.sset(1'b0)
);

endmodule
