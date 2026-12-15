//============================================================================
// ym2151_wrapper.sv - YM2151 sound chip wrapper for MiSTer
//
// Wraps JT51 (Jose Tejada, GPLv3 -- see rtl/jt51/LICENSE, kept
// verbatim as required) as the Rainbow Islands YM2151. Confirmed against
// the reference driver (src/mame/taito/rbisland.cpp): YM2151 clock is
// 4.000MHz exactly (XTAL(16MHz)/4, "verified on PCB" per the driver's own
// comment -- the same 4MHz the Z80 itself runs at, not the ~3.58MHz NTSC
// colorburst rate JT51's own example testbench happens to use for a
// different host system). This wrapper:
//   - generates JT51's cen (4.000MHz) and cen_p1 (2.000MHz, "half the
//     speed" per JT51's own port comment) clock enables from clk_sys
//   - adapts the register/data/status bus to z80_bus_decoder.sv's split
//     ym_reg_cs/ym_data_cs chip-selects
//   - exposes ct1/ct2 (JT51's port-output pins) as the 2-bit rom_bank
//     value z80_bus_decoder.sv needs for the sound ROM's banked window,
//     matching the reference driver's
//     "ymsnd.port_write_handler().set_membank(\"soundbank\").mask(0x03)"
//   - exposes irq_n as an active-high z80_int_req, matching
//     "ymsnd.irq_handler().set_inputline(m_audiocpu, 0)"
//============================================================================

module ym2151_wrapper
(
	input        clk_sys,     // 48.000 MHz system clock
	input        reset,

	// ---- Z80 bus, matches z80_bus_decoder.sv naming ---------------------
	input        ym_reg_cs,   // 0x9000 (JT51 a0=0: register select / status)
	input        ym_data_cs,  // 0x9001 (JT51 a0=1: data)
	input        cpu_wr_n,    // from the Z80 core directly (already active-low)
	input  [7:0] din,         // data from the Z80
	output [7:0] dout,        // data to the Z80 (status register)

	output       irq_req,     // active-high -> z80_sound_wrapper.int_req
	output [1:0] rom_bank,    // -> z80_bus_decoder.rom_bank (CT1/CT2)

	// Diagnostic: when high, ignore the Z80 and program the chip from RTL to
	// hold one note. See the sequencer at the bottom of this file.
	input        snd_test,

	// ---- PAUSE ------------------------------------------------------------
	// Freezes JT51 by suppressing both of its clock enables, so its timers
	// stop and no envelope advances while the game is paused. Without this a
	// held FM note keeps decaying (or worse, the timer IRQ keeps firing at a
	// stopped Z80) for as long as the pause lasts.
	//
	// This does NOT silence the output on its own -- JT51's last sample stays
	// on audio_l/audio_r as a DC level. The mixer-side fade in rbisland_top.sv
	// is what actually mutes it, and it is a fade rather than a hard gate
	// precisely because cutting a DC level to zero is an audible click.
	input        pause,

	// ---- ym_script_player.sv bus (the sound workaround) ------------------
	// When scr_en is high the script player owns the chip and the Z80's bus is
	// ignored. In that build there is no Z80 at all -- see the SOUND_SCRIPTS
	// generate block in rbisland_top.sv -- so this is not arbitration, just a
	// clean way to keep both paths in one file.
	input        scr_en,
	input        scr_cs_n,
	input        scr_wr_n,
	input        scr_a0,
	input  [7:0] scr_din,
	output       cen_o,      // the 4MHz enable, so the player can pace itself

	output signed [15:0] audio_l,
	output signed [15:0] audio_r
);

//------------------------------------------------------------------------
// Clock enables: cen at exactly 4.000MHz (clk_sys/12, same ratio as the
// Z80's own enable), cen_p1 at exactly half that (2.000MHz), per JT51's
// documented "clock enable at half the speed" requirement.
//------------------------------------------------------------------------
// Explicit power-up value. This counter is deliberately free-running (see
// the note below), but with no reset AND no initialiser it stays X forever
// in a 4-state simulator, since X+1 is X -- which silently makes every
// block clocked by it unsimulatable. On Altera devices an initialiser like
// this synthesises to a genuine power-up value, so it costs nothing and
// keeps simulation and hardware in agreement.
reg [3:0] div_cnt = 4'd0;
// FREE-RUNNING -- deliberately not gated by reset. The enable below fires
// on count 0, so holding the counter at 0 during reset asserted the enable
// EVERY clk_sys cycle rather than at the intended rate. Free-running keeps
// the divided rate correct at all times and guarantees the core sees a
// clean, properly-spaced enable the instant reset releases. (See
// cpu68k_wrapper.sv, where the equivalent gating stopped FX68K's phi
// enables entirely and hung the CPU.)
always @(posedge clk_sys) begin
	div_cnt <= (div_cnt == 4'd11) ? 4'd0 : div_cnt + 4'd1;
end
wire cen = (div_cnt == 4'd0);

reg cen_p1_toggle = 1'b0;
always @(posedge clk_sys) begin
	if (reset) cen_p1_toggle <= 1'b0;
	else if (cen) cen_p1_toggle <= ~cen_p1_toggle;
end
wire cen_p1 = cen & cen_p1_toggle;

//------------------------------------------------------------------------
// Bus adaptation. Real YM2151 hardware (and JT51) has no separate read
// strobe: dout continuously reflects the status register whenever the
// chip is selected, regardless of a0.
//------------------------------------------------------------------------
//------------------------------------------------------------------------
// Z80 WRITE STRETCHER
//
// Why this exists, traced through both sources rather than inferred:
//
//   T80s.vhd:148,180 -- the bus process reasserts WR_n <= '1' as its default
//   on EVERY CEN pulse, and only pulls it low again while TState = 1 (with
//   T2Write = 1 and Wait_n = '1'). So our Z80's write strobe is exactly ONE
//   cen period wide: 250 ns at 4 MHz.
//
//   jt51.v:271,278 -- the register interface is
//       wire write = !cs_n && !wr_n;
//       jt51_mmr u_mmr( ... .cen( cen_p1 ) ... )
//   and jt51_mmr.v:162 consumes it as a LEVEL, `if( write )`, inside a block
//   clocked on that cen -- which jt51.v drives with cen_p1, every SECOND cen.
//
// A one-cen strobe against a two-cen sampling grid is decided purely by
// parity: land on a cen that carries cen_p1 and the write is taken, land on
// the other and it is never seen at all. Roughly half of every register write
// vanishes. YM2151 register writes are pairs -- address to 0x9000 then data
// to 0x9001 -- so losing either half corrupts the pair. The timer control
// register never completes, the timer never runs, and the IRQ the sound
// driver sequences music from never fires. That is the observed behaviour
// exactly: the Z80 hammers the chip select continuously while the IRQ line
// stays dead.
//
// The fix is to hold the level long enough to span a cen_p1 whatever the
// parity. Sampling the same write more than once is harmless -- `if( write )`
// simply rewrites the same register with the same data. The reference
// Operation Wolf core (jlrh/taito-fpga, opwolf_snd.v:219) relies on precisely
// that property, wiring JT51 to raw Z80 wr_n with no stretcher at all,
// because the Z80 it uses holds the strobe across two cen pulses already.
//
// NO QUEUE AND NO RECOVERY GAP. The previous version here buffered one write
// and then blocked new ones for 11 cen_p1 periods (~5.5 us) while a Z80
// register pair arrives roughly every 2 us, so the data half of nearly every
// pair was dropped on the floor by its own back-pressure. Stretching in place
// cannot drop anything: consecutive Z80 writes are at least 7 T-states apart,
// far longer than the hold below.
// Three cen periods of hold. Two would be enough to guarantee a cen_p1
// lands inside regardless of parity; three costs nothing and leaves margin.
localparam [1:0] YM_HOLD = 2'd3;

wire ym_sel    = ym_reg_cs | ym_data_cs;
wire z80_ym_wr = ym_sel & ~cpu_wr_n;

// A Z80 READ of the chip, i.e. chip selected with WR_n high.
//
// This exists because the stretcher below drives the SHARED BUS, not just the
// write strobe -- see the cs_n_z80 / wr_n_z80 / a0_z80 assignments further
// down. If the Z80 reads the YM2151 while a stretch is still running, JT51
// sees cs_n = 0 AND wr_n = 0, which is its definition of `write`
// (jt51.v:271), at the LATCHED a0 and data. The read is silently turned into
// a spurious repeat write to the wrong register.
//
// That matters here specifically because the game's timer-IRQ handler is a
// read spin loop. From b22-14.43 at 0x0263 (disassembled with MAME's unidasm,
//
//     0263: 3a 01 90   ld   a,($9001)   ; read YM2151 status
//     0266: e6 03      and  $03         ; mask Timer A | Timer B
//     0268: 28 f9      jr   z,$0263     ; SPIN until a flag is set
//
// so the driver hammers this exact path, and it does so inside an ISR with
// interrupts disabled -- a corrupted register write there is expensive.
wire z80_ym_rd = ym_sel & cpu_wr_n;

reg [1:0] wr_hold = 2'd0;
reg       lat_a0  = 1'b0;
reg [7:0] lat_din = 8'd0;

always @(posedge clk_sys) begin
	if (reset) begin
		wr_hold <= 2'd0;
	end else if (z80_ym_wr) begin
		// Refreshed on every clk_sys cycle the Z80 holds WR_n low. DO is
		// stable for the whole strobe, so repeated capture is harmless.
		lat_a0  <= ym_data_cs;
		lat_din <= din;
		wr_hold <= YM_HOLD;
	end else if (z80_ym_rd) begin
		// A NEW ACCESS ABANDONS THE STRETCH.
		//
		// Safe, because the stretch is always finished by the time a read can
		// arrive: YM_HOLD is 3 cen periods = 3 Z80 clocks, while consecutive
		// Z80 memory accesses are at least 7 T-states apart. The stretch has
		// therefore already spanned a cen_p1 and been consumed long before any
		// following read starts, so this can only ever cancel a hold that has
		// done its job.
		//
		// It is cleared rather than merely masked so the stretch cannot resume
		// after the read ends and land a duplicate write later.
		wr_hold <= 2'd0;
	end else if (cen && wr_hold != 2'd0) begin
		wr_hold <= wr_hold - 2'd1;
	end
end

// Deliberately does NOT include z80_ym_wr. On the first clk_sys cycle of the
// Z80's strobe the latches still hold the previous write's address and data,
// so presenting the bus that cycle could hand JT51 a stale pair if a cen_p1
// happened to fall there. Driving it purely from the registered counter means
// the level only rises once lat_a0/lat_din are valid.
// The `& ~z80_ym_rd` term is belt-and-braces alongside the wr_hold clear
// above: the clear lands on the NEXT clk_sys edge, so without this the very
// first cycle of a read would still present wr_n = 0 to JT51. One cycle is
// enough if a cen_p1 falls in it.
wire wr_active = (wr_hold != 2'd0) & ~z80_ym_rd;

// jt51.v:271 forms its write as `write = !cs_n && !wr_n`, and reads need only
// cs_n low since dout follows the status register continuously.
//   write in progress : cs_n=0 wr_n=0, address and data from the latches
//   Z80 reading       : cs_n=0 wr_n=1, a0 straight off the decoder
//   idle              : cs_n=1 wr_n=1
wire cs_n_z80 = ~(ym_sel | wr_active);
wire wr_n_z80 = ~wr_active;
wire a0_z80   = wr_active ? lat_a0 : ym_data_cs;

// Declared here rather than beside the sequencer that drives them, further
// down: ModelSim rejects a reg used before its declaration, and the mux below
// is the first reference. (Quartus infers an implicit net and elaborates
// anyway, which is why this only ever showed up in simulation.)
reg        tst_cs_n = 1'b1, tst_wr_n = 1'b1, tst_a0 = 1'b0;
reg  [7:0] tst_din  = 8'd0;

// Test tone multiplexes onto the same JT51 bus the Z80 normally drives; the
// script player sits between them, above the Z80 and below the test tone so
// the tone stays usable as a known-good reference in either build.
wire       cs_n_i = snd_test ? tst_cs_n : scr_en ? scr_cs_n : cs_n_z80;
wire       wr_n_i = snd_test ? tst_wr_n : scr_en ? scr_wr_n : wr_n_z80;
wire       a0_i   = snd_test ? tst_a0   : scr_en ? scr_a0   : a0_z80;
wire [7:0] din_i  = snd_test ? tst_din  : scr_en ? scr_din  : lat_din;

assign cen_o = cen;

wire ct1, ct2, irq_n;

jt51 jt51_inst
(
	.rst     (reset),
	.clk     (clk_sys),
	// Gated at the CHIP, not at the divider: div_cnt and cen_p1_toggle keep
	// free-running so cen/cen_p1 resume in the right phase relationship
	// (cen_p1 must remain exactly every second cen, which is the whole
	// premise of the write stretcher above).
	.cen     (cen    & ~pause),
	.cen_p1  (cen_p1 & ~pause),
	.cs_n    (cs_n_i),
	.wr_n    (wr_n_i),
	.a0      (a0_i),
	.din     (din_i),
	.dout    (dout),

	.ct1     (ct1),
	.ct2     (ct2),
	.irq_n   (irq_n),

	.sample  (),
	.left    (audio_l),
	.right   (audio_r),
	.xleft   (),
	.xright  ()
);

assign irq_req  = ~irq_n;
assign rom_bank = {ct2, ct1};

//------------------------------------------------------------------------
// DIAGNOSTIC TEST TONE
//
// Programs the YM2151 directly from RTL, bypassing the Z80 completely, and
// holds a single note on channel 0.
//
// WHY: simulation proved JT51 RUNS (sample strobe measured at exactly
// 62.5 kHz = 4MHz/64, and cen/cen_p1 at 4/2 MHz), and proved the Z80 issues
// register writes after a sound command. What no simulation could prove is
// whether those writes LAND INSIDE the chip -- our counter sits on our own
// bus, not on JT51's register file. This splits that:
//
//   tone audible -> JT51's write interface, the mixer and MiSTer's audio
//                   output all work. Fault is upstream of the chip.
//   silence      -> the write handshake or the output path is broken, and
//                   the Z80 is not the problem at all.
//
// Register sequence (YM2151):
//   08 00  key off, channel 0
//   20 C7  ch0: both outputs enabled, feedback 0, connection 7 (all
//          operators are carriers -- loudest, simplest, no modulation to
//          get wrong)
//   40/48/50/58  DT1=0 MUL=1 for the four operator slots of ch0
//   60/68/70/78  TL=0, maximum volume on every slot
//   80/88/90/98  KS=0 AR=31, instant attack
//   A0../C0..    D1R=0, D2R=0 -- no decay, the note simply sustains
//   E0/E8/F0/F8  D1L=0 RR=15
//   28 4A  key code: A4-ish
//   30 00  key fraction 0
//   08 78  key ON, all four slots of channel 0
//
// Writes are paced at one per 64 cen pulses. The real chip needs recovery
// time between writes and JT51 models that; hammering it back to back is a
// good way to have writes silently ignored and conclude the wrong thing.
//------------------------------------------------------------------------
localparam int TST_N = 25;
reg [15:0] tst_rom [0:TST_N-1];
initial begin
	tst_rom[ 0] = 16'h0800; tst_rom[ 1] = 16'h20C7;
	tst_rom[ 2] = 16'h4001; tst_rom[ 3] = 16'h4801;
	tst_rom[ 4] = 16'h5001; tst_rom[ 5] = 16'h5801;
	tst_rom[ 6] = 16'h6000; tst_rom[ 7] = 16'h6800;
	tst_rom[ 8] = 16'h7000; tst_rom[ 9] = 16'h7800;
	tst_rom[10] = 16'h801F; tst_rom[11] = 16'h881F;
	tst_rom[12] = 16'h901F; tst_rom[13] = 16'h981F;
	tst_rom[14] = 16'hA000; tst_rom[15] = 16'hA800;
	tst_rom[16] = 16'hB000; tst_rom[17] = 16'hB800;
	tst_rom[18] = 16'hE00F; tst_rom[19] = 16'hE80F;
	tst_rom[20] = 16'hF00F; tst_rom[21] = 16'hF80F;
	tst_rom[22] = 16'h284A; tst_rom[23] = 16'h3000;
	tst_rom[24] = 16'h0878;
end

// tst_cs_n / tst_wr_n / tst_a0 / tst_din are declared above, next to the bus
// mux that reads them.
reg  [4:0] tst_idx  = 5'd0;
reg  [6:0] tst_wait = 7'd0;
reg  [1:0] tst_ph   = 2'd0;      // 0 addr, 1 gap, 2 data, 3 gap
reg        tst_done = 1'b0;
reg        snd_test_d = 1'b0;

always @(posedge clk_sys) begin
	snd_test_d <= snd_test;
	// Restart the sequence whenever the switch is turned on, so the tone can
	// be retriggered without a reset.
	if (snd_test && !snd_test_d) begin
		tst_idx <= 5'd0; tst_ph <= 2'd0; tst_wait <= 7'd0; tst_done <= 1'b0;
	end else if (!snd_test && snd_test_d) begin
		// Switch just turned OFF: run the sequence again from the key-off
		// entry so the note actually stops. The envelope is programmed with
		// no decay (D1R=0, D2R=0) so it sustains indefinitely otherwise --
		// releasing the bus is not enough, the chip has to be told.
		tst_idx  <= 5'd0;      // entry 0 is "08 00", key off channel 0
		tst_ph   <= 2'd0;
		tst_wait <= 7'd0;
		tst_done <= 1'b0;
	end else if (cen && !tst_done) begin
		if (tst_wait != 7'd0) begin
			tst_wait <= tst_wait - 7'd1;
			tst_cs_n <= 1'b1;
			tst_wr_n <= 1'b1;
		end else begin
			case (tst_ph)
				2'd0: begin                       // write register number
					tst_a0   <= 1'b0;
					tst_din  <= tst_rom[tst_idx][15:8];
					tst_cs_n <= 1'b0;
					tst_wr_n <= 1'b0;
					tst_ph   <= 2'd1;
				end
				2'd1: begin
					tst_cs_n <= 1'b1; tst_wr_n <= 1'b1;
					tst_wait <= 7'd64;
					tst_ph   <= 2'd2;
				end
				2'd2: begin                       // write the value
					tst_a0   <= 1'b1;
					tst_din  <= tst_rom[tst_idx][7:0];
					tst_cs_n <= 1'b0;
					tst_wr_n <= 1'b0;
					tst_ph   <= 2'd3;
				end
				2'd3: begin
					tst_cs_n <= 1'b1; tst_wr_n <= 1'b1;
					tst_wait <= 7'd64;
					tst_ph   <= 2'd0;
					// When switching off, entry 0 (key off) is all we need.
					if (tst_idx == TST_N-1 || !snd_test) tst_done <= 1'b1;
					else                                 tst_idx  <= tst_idx + 5'd1;
				end
			endcase
		end
	end
end

endmodule

