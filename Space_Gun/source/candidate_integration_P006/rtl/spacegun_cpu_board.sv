// =============================================================================
// spacegun_cpu_board.sv — Space Gun (Taito C57) arcade board implementation
// =============================================================================
// Twin FX68K @12 MHz with the MAME-derived memory map, HOLD-style vblank IRQ4,
// TC0510NIO/EEPROM/ADC controls, TC0100SCN + TC0110PCR video, Space Gun's
// 16x8 sprite engine, YM2610 audio with board FILTER_VOLUME panning, and
// production SDRAM interfaces. Bus and renderer behavior are regression-checked
// against captured MAME execution/state.
//
// All decode below uses the WORD address wa = eab[23:1].
// CPU A: ROM wa<040000 | RAM 186000-187FFF | shared 188000-18FFFF
//        spr 280000-2802FF | SCN ram 480000-487FFF | SCN ctrl 490000-490007
//        palette 580000-580003
// CPU B: ROM wa<020000 | RAM 106000-107FFF | shared 108000-10FFFF (same array)
//        NIO 400000-400007 | YM 600000-600003 | pan 610000-610003
//        gun 700000 | ADC 780000-780007
// Device windows are umask16(0x00ff) on the real board; MAME's trace shows
// CPU B performing WORD reads there with 00 in the upper lane.
// =============================================================================
`default_nettype none

module spacegun_cpu_board #(
	parameter DTACK_DELAY = 2,    // phi2 ticks after ASn fall before DTACKn
	parameter USE_SDRAM_ROM = 1'b0,
	parameter USE_SDRAM_GFX = 1'b0,
	parameter USE_SDRAM_SPRITEMAP = 1'b0,
	parameter USE_SDRAM_SAMPLES = 1'b0,
	parameter USE_SDRAM_SPRITE_GFX = 1'b0,
	parameter USE_EXTERNAL_RAM = 1'b0
)(
	input  wire        clk,          // 96 MHz system clock; CPU/video/audio use enables
	input  wire        extReset,
	input  wire        pwrUp,
	input  wire        enPhi1,
	input  wire        enPhi2,
	input  wire        irq4_pulse,   // one-clk vblank pulse, both CPUs
    input wire video_diag_clear,
    input tri0 direct_video, // unconnected legacy simulation defaults to HDMI
	input  wire [7:0]  io_dswa, io_dswb, io_in0, io_in2,
	input  wire [7:0]  gun_x1, gun_y1, gun_x2, gun_y2,

	output wire [23:1] a_eab,
	output wire        a_asn,
	output wire        a_uds_n,
	output wire        a_lds_n,
	output wire        a_rwn,        // 1 = read (fx68k eRWn polarity)
	output wire [2:0]  a_fc,
	output wire [15:0] a_din,     // read-data tap
	output wire [15:0] a_dout,
	output wire        a_vpa_n,
	output wire        a_dtack_n,

	output wire [23:1] b_eab,
	output wire        b_asn,
	output wire        b_uds_n,
	output wire        b_lds_n,
	output wire        b_rwn,
	output wire [2:0]  b_fc,
	output wire [15:0] b_din,     // read-data tap
	output wire [15:0] b_dout,
	output wire        b_vpa_n,
	output wire        b_dtack_n,

	output wire [7:0]  dbg_a_iack_level,   // IRQ level sampled at each IACK
	output wire [7:0]  dbg_b_iack_level,
	output wire        dbg_a_iack_stb,
	output wire        dbg_b_iack_stb,
    output wire dbg_bg_build_miss, dbg_sprite_line_overrun,
	output wire [15:0] dbg_gfx_fetches,     // positive control: SCN tile fetches
	output wire [8:0] video_hcount_o, video_vcount_o,
    output wire video_ce, video_hblank_o, video_vblank_o,
	output wire video_hsync_o, video_vsync_o,
	output wire [7:0] video_r_o, video_g_o, video_b_o
	,output wire signed [15:0] sound_l_o, sound_r_o
	,output wire recoil1_o, recoil2_o
	,output wire a_rom_req, output wire [26:0] a_rom_addr,
	 output wire b_rom_req, output wire [26:0] b_rom_addr,
	 input wire a_rom_ack, input wire [15:0] a_rom_sdram_data,
	 input wire b_rom_ack, input wire [15:0] b_rom_sdram_data
	,output wire sprite_map_req_o, output wire [26:0] sprite_map_addr_o,
	 input wire sprite_map_ack_i, input wire [15:0] sprite_map_sdram_data
	,output wire scn_gfx_req_o, output wire [24:1] scn_gfx_addr_o,
	 input wire scn_gfx_ack_i, input wire [31:0] scn_gfx_sdram_data
	,output wire sprite_gfx_req_o, output wire [26:0] sprite_gfx_addr_o,
	 input wire sprite_gfx_ack_i, input wire [31:0] sprite_gfx_sdram_data
	,output wire sprite_gfx_pair_req_o,output wire [26:0] sprite_gfx_pair_addr_o,
	 input wire sprite_gfx_pair_ack_i,input wire [63:0] sprite_gfx_pair_data_i
	,output wire adpcma_req_o, output wire [18:0] adpcma_addr_o,
	 input wire adpcma_ack_i, input wire adpcma_ready_i, input wire [7:0] adpcma_sdram_data,
	 output wire adpcmb_req_o, output wire [18:0] adpcmb_addr_o,
	 input wire adpcmb_ack_i, input wire adpcmb_ready_i, input wire [7:0] adpcmb_sdram_data,
	 input wire eeprom_host_load, input wire eeprom_host_we, input wire [6:0] eeprom_host_addr,
	 input wire [7:0] eeprom_host_data,
	 output wire [7:0] eeprom_host_q_o, output wire eeprom_host_busy_o, output wire eeprom_wrote_o
	,output wire a_ram_req_o, output wire [15:0] a_ram_addr_o,a_ram_wdata_o, output wire [1:0] a_ram_mask_o, output wire a_ram_read_active_o,
	 input wire a_ram_accept_i,a_ram_done_i, input wire [15:0] a_ram_rdata_i
	,output wire b_ram_req_o, output wire [15:0] b_ram_addr_o,b_ram_wdata_o, output wire [1:0] b_ram_mask_o, output wire b_ram_read_active_o,
	 input wire b_ram_accept_i,b_ram_done_i, input wire [15:0] b_ram_rdata_i
);

	// ------------------------------------------------------------------
	// IRQ: level 4 held from vblank pulse until IACK (HOLD_LINE semantics)
	// ------------------------------------------------------------------
	reg a_irq4_pend, b_irq4_pend;
	reg a_iack_seen, b_iack_seen;   // IACK cycle in progress (FC=7 && ASn low)
	reg b_iack_irq4_seen;           // true only when the acknowledged sub IRQ was level 4
	always @(posedge clk) begin
		if (extReset) begin
			a_irq4_pend <= 1'b0;
			b_irq4_pend <= 1'b0;
			a_iack_seen <= 1'b0;
			b_iack_seen <= 1'b0;
			b_iack_irq4_seen <= 1'b0;
		end else begin
			if (irq4_pulse) begin
				a_irq4_pend <= 1'b1;
				b_irq4_pend <= 1'b1;
			end
			// The IRQ source must HOLD the level until the IACK cycle
			// TERMINATES: clearing at IACK detection drops IPL to level 0
			// mid-cycle, fx68k samples the vanished line and takes the
			// spurious-interrupt vector (24 @ $60) - the canary signature.
			// Clear on ASn rising at the end of the IACK cycle instead.
			a_iack_seen <= (!a_asn_w && a_fc_w == 3'b111) ? 1'b1 :
			               a_asn_w                         ? 1'b0 : a_iack_seen;
			b_iack_seen <= (!b_asn_w && b_fc_w == 3'b111) ? 1'b1 :
			               b_asn_w                         ? 1'b0 : b_iack_seen;
			if (!b_iack_seen && !b_asn_w && b_fc_w == 3'b111)
				b_iack_irq4_seen <= !adc_irq && b_irq4_pend;
			if (a_iack_seen && a_asn_w)
				a_irq4_pend <= 1'b0;
			if (b_iack_seen && b_asn_w) begin
				if (b_iack_irq4_seen)
					b_irq4_pend <= 1'b0;
				b_iack_irq4_seen <= 1'b0;
			end
		end
	end

	// IACK logger is foundation-test instrumentation only. The HOLD/IACK
	// state above remains production logic; these history registers do not.
`ifdef SYNTHESIS
	assign dbg_a_iack_level = 8'd0;
	assign dbg_b_iack_level = 8'd0;
	assign dbg_a_iack_stb   = 1'b0;
	assign dbg_b_iack_stb   = 1'b0;
`elsif SPACEGUN_SIM_DIAGNOSTICS
	reg [7:0] a_iack_lvl, b_iack_lvl;
	reg a_iack_stb, b_iack_stb;
	always @(posedge clk) begin
		a_iack_stb <= 1'b0;
		b_iack_stb <= 1'b0;
		// count cycle STARTS: an IACK cycle lasts ~8 clks and the per-clk
		// version inflated the counts ~8x (probe lesson #3)
		if (!a_iack_seen && !a_asn_w && a_fc_w == 3'b111) begin
			a_iack_stb <= 1'b1;
			a_iack_lvl  <= a_irq4_pend ? 8'd4 : 8'd0;   // 0 = spurious canary
		end
		if (!b_iack_seen && !b_asn_w && b_fc_w == 3'b111) begin
			b_iack_stb <= 1'b1;
			b_iack_lvl  <= adc_irq ? 8'd5 : (b_irq4_pend ? 8'd4 : 8'd0);
		end
	end
	assign dbg_a_iack_level = a_iack_lvl;
	assign dbg_b_iack_level = b_iack_lvl;
	assign dbg_a_iack_stb   = a_iack_stb;
	assign dbg_b_iack_stb   = b_iack_stb;
`else
	assign dbg_a_iack_level = 8'd0;
	assign dbg_b_iack_level = 8'd0;
	assign dbg_a_iack_stb   = 1'b0;
	assign dbg_b_iack_stb   = 1'b0;
`endif

	// IPL lines (active low): level 4 = IPL2=0, IPL1=1, IPL0=1
	wire a_ipl2 = !a_irq4_pend;
	wire a_ipl1 = 1'b1;
	wire a_ipl0 = 1'b1;
	wire [2:0] b_ipln;
	spacegun_irq_encode u_b_irq_encode(.irq4(b_irq4_pend), .irq5(adc_irq), .ipln(b_ipln));
	wire b_ipl2 = b_ipln[2];
	wire b_ipl1 = b_ipln[1];
	wire b_ipl0 = b_ipln[0];

	// IACK cycles: release DTACK, assert VPA from cycle start (Chase HQ
	// convention) so fx68k autovectors cleanly.
	wire a_int_ack = (a_fc_w == 3'b111) && (a_asn_w == 1'b0);
	wire b_int_ack = (b_fc_w == 3'b111) && (b_asn_w == 1'b0);

	// ------------------------------------------------------------------
	// CPUs
	// ------------------------------------------------------------------
	wire [23:1] a_eab_w, b_eab_w;
	wire        a_asn_w, b_asn_w, a_uds_w, b_uds_w, a_lds_w, b_lds_w;
	wire        a_rwn_w, b_rwn_w;
	wire [2:0]  a_fc_w, b_fc_w;
	wire [15:0] a_dout_w, b_dout_w;
	wire [15:0] a_din_w,  b_din_w;
	reg         a_dtack_r, b_dtack_r;

    wire [9:0] rom_micro_addr_a,rom_micro_addr_b;
    wire [8:0] rom_nano_addr_a,rom_nano_addr_b;
    wire [16:0] rom_micro_data_a,rom_micro_data_b;
    wire [67:0] rom_nano_data_a,rom_nano_data_b;
    fx68kSharedControlRom u_shared_control_rom (
        .clk(clk),
        .microAddrA(rom_micro_addr_a),.microAddrB(rom_micro_addr_b),
        .nanoAddrA(rom_nano_addr_a),.nanoAddrB(rom_nano_addr_b),
        .microOutputA(rom_micro_data_a),.microOutputB(rom_micro_data_b),
        .nanoOutputA(rom_nano_data_a),.nanoOutputB(rom_nano_data_b)
    );
	fx68k #(.EXTERNAL_CONTROL_ROM(1'b1)) u_cpuA (
		.clk(clk), .HALTn(1'b1),
		.extReset(extReset), .pwrUp(pwrUp),
		.enPhi1(enPhi1), .enPhi2(enPhi2),
		.eRWn(a_rwn_w), .ASn(a_asn_w), .LDSn(a_lds_w), .UDSn(a_uds_w),
		.E(), .VMAn(),
		.FC0(a_fc_w[0]), .FC1(a_fc_w[1]), .FC2(a_fc_w[2]),
		.BGn(), .oRESETn(), .oHALTEDn(),
		.DTACKn(a_int_ack ? 1'b1 : a_dtack_r), .VPAn(a_int_ack ? 1'b0 : 1'b1),
		.BERRn(1'b1), .BRn(1'b1), .BGACKn(1'b1),
		.IPL0n(a_ipl0), .IPL1n(a_ipl1), .IPL2n(a_ipl2),
		.iEdb(a_din_w), .oEdb(a_dout_w),
		.eab(a_eab_w),
        .rom_micro_addr(rom_micro_addr_a),.rom_nano_addr(rom_nano_addr_a),
        .rom_micro_data(rom_micro_data_a),.rom_nano_data(rom_nano_data_a)
	);

	fx68k #(.EXTERNAL_CONTROL_ROM(1'b1)) u_cpuB (
		.clk(clk), .HALTn(1'b1),
		.extReset(extReset), .pwrUp(pwrUp),
		.enPhi1(enPhi1), .enPhi2(enPhi2),
		.eRWn(b_rwn_w), .ASn(b_asn_w), .LDSn(b_lds_w), .UDSn(b_uds_w),
		.E(), .VMAn(),
		.FC0(b_fc_w[0]), .FC1(b_fc_w[1]), .FC2(b_fc_w[2]),
		.BGn(), .oRESETn(), .oHALTEDn(),
		.DTACKn(b_int_ack ? 1'b1 : b_dtack_r), .VPAn(b_int_ack ? 1'b0 : 1'b1),
		.BERRn(1'b1), .BRn(1'b1), .BGACKn(1'b1),
		.IPL0n(b_ipl0), .IPL1n(b_ipl1), .IPL2n(b_ipl2),
		.iEdb(b_din_w), .oEdb(b_dout_w),
		.eab(b_eab_w),
        .rom_micro_addr(rom_micro_addr_b),.rom_nano_addr(rom_nano_addr_b),
        .rom_micro_data(rom_micro_data_b),.rom_nano_data(rom_nano_data_b)
	);

	assign a_eab   = a_eab_w;
	assign a_asn   = a_asn_w;
	assign a_uds_n = a_uds_w;
	assign a_lds_n = a_lds_w;
	assign a_rwn   = a_rwn_w;
	assign a_dout  = a_dout_w;
	assign a_din   = a_din_w;
	assign a_fc    = a_fc_w;

	assign b_eab   = b_eab_w;
	assign b_asn   = b_asn_w;
	assign b_uds_n = b_uds_w;
	assign b_lds_n = b_lds_w;
	assign b_rwn   = b_rwn_w;
	assign b_dout  = b_dout_w;
	assign b_din   = b_din_w;
	assign b_fc    = b_fc_w;

	// Autovector on IACK (MAME irq4_line_hold + autovector path)
	assign a_vpa_n = (a_asn_w == 1'b0 && a_fc_w == 3'b111) ? 1'b0 : 1'b1;
	assign b_vpa_n = (b_asn_w == 1'b0 && b_fc_w == 3'b111) ? 1'b0 : 1'b1;

	// ------------------------------------------------------------------
	// Memories
	// ------------------------------------------------------------------
	// Simulation-only local ROMs are compiled out of production synthesis.
	// All MiSTer production instances set USE_SDRAM_* = 1, so keeping the
	// multi-megabyte $readmemh arrays in Quartus only wastes mapper memory.
	logic [15:0] local_rom_a_data, local_rom_b_data;
	reg a_rom_pending, b_rom_pending, a_rom_valid, b_rom_valid;
	reg a_rom_toggle, b_rom_toggle;
	// ROM request decode restricts all captured upper address bits to zero.
	reg [17:0] a_rom_word;
	reg [16:0] b_rom_word;
	wire [26:0] a_rom_addr_r = {8'b0,a_rom_word,1'b0};
	wire [26:0] b_rom_addr_r = {9'b0,b_rom_word,1'b0};
	assign a_rom_req = a_rom_pending;
	assign b_rom_req = b_rom_pending;
	assign a_rom_addr = a_rom_addr_r;
	assign b_rom_addr = b_rom_addr_r;
	// Cyclone-V M10K-friendly byte-lane RAMs.  Quartus 17 cannot infer the
	// former asynchronous 16-bit arrays with byte writes efficiently; the
	// working Chase H.Q. donor proved that shape explodes into discrete logic.
	// Registered reads are available many 96-MHz clocks before our existing
	// phi2-qualified DTACK, so this changes implementation, not 68000-visible timing.
	logic [15:0] ram_a_q, ram_b_q, shram_a_q, shram_b_q;

	generate if (!USE_EXTERNAL_RAM) begin : g_internal_ram
	(* ramstyle = "no_rw_check" *) logic [7:0] ram_a_lo [0:8191];
	(* ramstyle = "no_rw_check" *) logic [7:0] ram_a_hi [0:8191];
	(* ramstyle = "no_rw_check" *) logic [7:0] ram_b_lo [0:8191];
	(* ramstyle = "no_rw_check" *) logic [7:0] ram_b_hi [0:8191];
	(* ramstyle = "no_rw_check" *) logic [7:0] shram_lo [0:32767];
	(* ramstyle = "no_rw_check" *) logic [7:0] shram_hi [0:32767];
	always @(posedge clk) begin
		if (!a_asn_w && a_ram_sel && !a_rwn_w && !a_lds_w) ram_a_lo[a_eab_w[13:1]] <= a_dout_w[7:0];
		ram_a_q[7:0] <= ram_a_lo[a_eab_w[13:1]];
	end
	always @(posedge clk) begin
		if (!a_asn_w && a_ram_sel && !a_rwn_w && !a_uds_w) ram_a_hi[a_eab_w[13:1]] <= a_dout_w[15:8];
		ram_a_q[15:8] <= ram_a_hi[a_eab_w[13:1]];
	end
	always @(posedge clk) begin
		if (!b_asn_w && b_ram_sel && !b_rwn_w && !b_lds_w) ram_b_lo[b_eab_w[13:1]] <= b_dout_w[7:0];
		ram_b_q[7:0] <= ram_b_lo[b_eab_w[13:1]];
	end
	always @(posedge clk) begin
		if (!b_asn_w && b_ram_sel && !b_rwn_w && !b_uds_w) ram_b_hi[b_eab_w[13:1]] <= b_dout_w[15:8];
		ram_b_q[15:8] <= ram_b_hi[b_eab_w[13:1]];
	end
	// True dual-port shared RAM: one synchronous port per 68000, one block per byte lane.
	always @(posedge clk) begin
		if (!a_asn_w && a_share_sel && !a_rwn_w && !a_lds_w) shram_lo[a_eab_w[15:1]] <= a_dout_w[7:0];
		shram_a_q[7:0] <= shram_lo[a_eab_w[15:1]];
	end
	always @(posedge clk) begin
		if (!a_asn_w && a_share_sel && !a_rwn_w && !a_uds_w) shram_hi[a_eab_w[15:1]] <= a_dout_w[15:8];
		shram_a_q[15:8] <= shram_hi[a_eab_w[15:1]];
	end
	always @(posedge clk) begin
		if (!b_asn_w && b_share_sel && !b_rwn_w && !b_lds_w) shram_lo[b_eab_w[15:1]] <= b_dout_w[7:0];
		shram_b_q[7:0] <= shram_lo[b_eab_w[15:1]];
	end
	always @(posedge clk) begin
		if (!b_asn_w && b_share_sel && !b_rwn_w && !b_uds_w) shram_hi[b_eab_w[15:1]] <= b_dout_w[15:8];
		shram_b_q[15:8] <= shram_hi[b_eab_w[15:1]];
	end
	end endgenerate
	// Sprite RAM lives in spacegun_sprites; CPU reads/writes use that same
	// storage so renderer state and 68000 readback cannot diverge.
	logic [15:0] sprite_cpu_dout;
	logic [15:0] sprite_map_data;
	logic [31:0] sprite_gfx_data;
	logic [15:0] local_sprite_map_data;
	logic [31:0] local_sprite_gfx_data;
	logic sprite_map_req, sprite_map_ack, sprite_gfx_req, sprite_gfx_ack;
	logic [17:0] sprite_map_addr;
	logic [19:0] sprite_gfx_addr;
	logic sprite_gfx_pair_req;
	logic [19:0] sprite_gfx_pair_addr;
	logic [11:0] sprite_pix_index;
	logic sprite_pix_pri, sprite_pix_opaque;
	logic [7:0] adc_data;
`ifndef SYNTHESIS
	logic adc_busy, adc_eoc, adc_irq;
`else
	logic adc_irq;
`endif
	logic [7:0] eeprom_ctrl;
	logic recoil1, recoil2;
	logic eeprom_do;
	logic [7:0] eeprom_host_q;
	logic eeprom_wrote;
	assign eeprom_host_q_o = eeprom_host_q;
	assign eeprom_wrote_o = eeprom_wrote;
	logic signed [15:0] jt_sound_l, jt_sound_r;
	logic signed [15:0] jt_chip1, jt_chip2;
	logic [9:0] jt_psg;
	logic [19:0] jt_adpcma_addr;
	logic [23:0] jt_adpcmb_addr;
`ifndef SYNTHESIS
	logic [4:0] jt_adpcma_bank;
`endif
	logic jt_adpcma_roe_n, jt_adpcmb_roe_n;
	logic [7:0] local_adpcma_data, local_adpcmb_data;
	assign sprite_map_req_o = sprite_map_req;
	assign sprite_map_addr_o = {8'd0, sprite_map_addr, 1'b0};
	assign scn_gfx_req_o = scn_gfx_req;
	assign scn_gfx_addr_o = {5'd0, scn_gfx_addr, 1'b0};
	assign scn_gfx_ack = USE_SDRAM_GFX ? scn_gfx_ack_i : scn_gfx_ack_local;
	assign sprite_gfx_req_o = sprite_gfx_req;
	assign sprite_gfx_addr_o = {5'd0, sprite_gfx_addr, 2'b0};
	assign sprite_gfx_pair_req_o = sprite_gfx_pair_req;
	assign sprite_gfx_pair_addr_o = {5'd0, sprite_gfx_pair_addr, 2'b0};
	assign sprite_gfx_ack = USE_SDRAM_SPRITE_GFX ? sprite_gfx_ack_i : sprite_gfx_req;
	assign adpcma_req_o = !jt_adpcma_roe_n;
	assign adpcma_addr_o = jt_adpcma_addr[18:0];
	assign adpcmb_req_o = !jt_adpcmb_roe_n;
	assign adpcmb_addr_o = jt_adpcmb_addr[18:0];
	// TC0100SCN / TC0110PCR (donor modules, hardware-proven in Chase_HQ)
`ifndef SYNTHESIS
	logic scn_ram_dout, scn_ctrl_dout_dummy;
`endif
	logic [15:0] scn_ram_dout_w, scn_ctrl_dout_w, pal_dout_w;
`ifndef SYNTHESIS
	logic scn_gfx_req, scn_gfx_ack, scn_gfx_ack_local, scn_gfx_bank;
`else
	logic scn_gfx_req, scn_gfx_ack, scn_gfx_ack_local;
`endif
	logic [17:0] scn_gfx_addr;
	logic [31:0] scn_gfx_data;
	logic scn_bg0_opq, scn_bg1_opq, scn_fg0_opq;
	logic [15:0] scn_bg0_pen, scn_bg1_pen;
	logic [9:0] scn_fg0_pen;
	logic scn_bg0_dis, scn_bg1_dis, scn_fg0_dis, scn_pri_swap;
	logic [8:0] hcount, vcount;
	wire video_hblank = (hcount >= 9'd320);
	wire video_vblank = !((vcount >= 9'd16) && (vcount < 9'd256));
	// Foundation-only positive-control counter. Keep audit visibility in
	// simulation, but do not synthesize a free-running release diagnostic.
`ifndef SYNTHESIS
`ifdef SPACEGUN_SIM_DIAGNOSTICS
	logic [15:0] gfx_fetch_count;
`endif
`endif
	reg [7:0]  nio_port [0:7];      // TC0510NIO port latches/readback
	reg [7:0] pan_reg [0:3];        // four 8-bit board FILTER_VOLUME gains

generate
	if (!USE_SDRAM_ROM) begin : gen_local_cpu_roms
		reg [15:0] rom_a [0:262143];
		reg [15:0] rom_b [0:131071];
		initial begin
			$readmemh("sim/roms/main_rom.hex", rom_a);
			$readmemh("sim/roms/sub_rom.hex",  rom_b);
		end
		assign local_rom_a_data = rom_a[a_eab_w[18:1]];
		assign local_rom_b_data = rom_b[b_eab_w[17:1]];
	end else begin : gen_no_local_cpu_roms
		assign local_rom_a_data = 16'hffff;
		assign local_rom_b_data = 16'hffff;
	end

	if (!USE_SDRAM_SPRITEMAP) begin : gen_local_spritemap
		reg [15:0] sprite_map_rom [0:262143];
		initial $readmemh("sim/roms/sprite_map.hex", sprite_map_rom);
		assign local_sprite_map_data = sprite_map_rom[sprite_map_addr];
	end else begin : gen_no_local_spritemap
		assign local_sprite_map_data = 16'hffff;
	end

	if (!USE_SDRAM_SPRITE_GFX) begin : gen_local_sprite_gfx
		reg [31:0] sprite_gfx_rom [0:1048575];
		initial $readmemh("sim/roms/sprite_gfx.hex", sprite_gfx_rom);
		assign local_sprite_gfx_data = sprite_gfx_rom[sprite_gfx_addr];
	end else begin : gen_no_local_sprite_gfx
		assign local_sprite_gfx_data = 32'h00000000;
	end

	if (!USE_SDRAM_SAMPLES) begin : gen_local_samples
		reg [7:0] adpcma_rom [0:524287];
		reg [7:0] adpcmb_rom [0:524287];
		initial begin
			$readmemh("sim/roms/adpcma.hex", adpcma_rom);
			$readmemh("sim/roms/adpcmb.hex", adpcmb_rom);
		end
		assign local_adpcma_data = adpcma_rom[jt_adpcma_addr[18:0]];
		assign local_adpcmb_data = adpcmb_rom[jt_adpcmb_addr[18:0]];
	end else begin : gen_no_local_samples
		assign local_adpcma_data = 8'h00;
		assign local_adpcmb_data = 8'h00;
	end
endgenerate

	// ------------------------------------------------------------------
	// Decode (word address)
	// ------------------------------------------------------------------
	localparam A_NONE=4'd0, A_ROM=4'd1, A_RAM=4'd2, A_SHARE=4'd3, A_SPR=4'd4,
	           A_SCNR=4'd5, A_SCNC=4'd6, A_PAL=4'd7;
	localparam B_NONE=4'd0, B_ROM=4'd1, B_RAM=4'd2, B_SHARE=4'd3, B_NIO=4'd4,
	           B_YM=4'd5, B_PAN=4'd6, B_GUN=4'd7, B_ADC=4'd8;

	function [3:0] decode_a(input [22:0] wa);
		begin
			decode_a = A_NONE;
			if (wa[22:18] == 5'd0)                        decode_a = A_ROM;   // 000000-07FFFF
			else if (wa[22:13] == (23'h186000 >> 13)) decode_a = A_RAM; // 30C000-30FFFF
			else if (wa[22:15] == (23'h188000 >> 15)) decode_a = A_SHARE;//310000-31FFFF
			else if (wa[22:10] == (23'h280000 >> 10) && wa[9:8] != 2'b11) decode_a = A_SPR; // 500000-5005FF
			else if (wa[22:15] == (23'h480000 >> 15)) decode_a = A_SCNR; // 900000-90FFFF
			else if (wa[22:3] == (23'h490000 >> 3)) decode_a = A_SCNC; // 920000-92000F
			else if (wa[22:2] == (23'h580000 >> 2)) decode_a = A_PAL; // B00000-B00007
		end
	endfunction

	function [3:0] decode_b(input [22:0] wa);
		begin
			decode_b = B_NONE;
			if (wa[22:17] == 6'd0)                        decode_b = B_ROM;   // 000000-03FFFF
			else if (wa[22:13] == (23'h106000 >> 13)) decode_b = B_RAM; // 20C000-20FFFF
			else if (wa[22:15] == (23'h108000 >> 15)) decode_b = B_SHARE;//210000-21FFFF
			else if (wa[22:3] == (23'h400000 >> 3)) decode_b = B_NIO; // 800000-80000F
			else if (wa[22:2] == (23'h600000 >> 2)) decode_b = B_YM;  // C00000-C00007
			else if (wa[22:2] == (23'h610000 >> 2)) decode_b = B_PAN; // C20000-C20007
			else if (wa == 23'h700000)                  decode_b = B_GUN;  // E00000-E00001
			else if (wa[22:3] == (23'h780000 >> 3)) decode_b = B_ADC; // F00000-F0000F
		end
	endfunction

	// ------------------------------------------------------------------

	// Isolated area candidate: disjoint independent address selects.
	// decode_hit retains original if() semantics when address has unknown bits.
	function automatic logic decode_hit(input logic hit);
		begin
			decode_hit=1'b0;
			if(hit) decode_hit=1'b1;
		end
	endfunction
	wire [22:0] a_wa=a_eab_w[23:1];
	wire a_rom_sel=decode_hit(a_wa[22:18] == 5'd0);
	wire a_ram_sel=decode_hit(a_wa[22:13] == (23'h186000 >> 13));
	wire a_share_sel=decode_hit(a_wa[22:15] == (23'h188000 >> 15));
	wire a_spr_sel=decode_hit(a_wa[22:10] == (23'h280000 >> 10) && a_wa[9:8] != 2'b11);
	wire a_scnr_sel=decode_hit(a_wa[22:15] == (23'h480000 >> 15));
	wire a_scnc_sel=decode_hit(a_wa[22:3] == (23'h490000 >> 3));
	wire a_pal_sel=decode_hit(a_wa[22:2] == (23'h580000 >> 2));
	wire [22:0] b_wa=b_eab_w[23:1];
	wire b_rom_sel=decode_hit(b_wa[22:17] == 6'd0);
	wire b_ram_sel=decode_hit(b_wa[22:13] == (23'h106000 >> 13));
	wire b_share_sel=decode_hit(b_wa[22:15] == (23'h108000 >> 15));
	wire b_nio_sel=decode_hit(b_wa[22:3] == (23'h400000 >> 3));
	wire b_ym_sel=decode_hit(b_wa[22:2] == (23'h600000 >> 2));
	wire b_pan_sel=decode_hit(b_wa[22:2] == (23'h610000 >> 2));
	wire b_gun_sel=decode_hit(b_wa == 23'h700000);
	wire b_adc_sel=decode_hit(b_wa[22:3] == (23'h780000 >> 3));

	// P001 optional external CPU RAM: ready is backend completion, not acceptance.
	wire a_ram_private=(a_ram_sel);
	wire b_ram_private=(b_ram_sel);
	wire a_ram_selected=a_ram_private || a_share_sel;
	wire b_ram_selected=b_ram_private || b_share_sel;
	wire [15:0] a_ram_phys=a_ram_private ? {3'b000,a_eab_w[13:1]} :
	                                  {a_eab_w[15],~a_eab_w[15],a_eab_w[14:1]};
	wire [15:0] b_ram_phys=b_ram_private ? {3'b001,b_eab_w[13:1]} :
	                                  {b_eab_w[15],~b_eab_w[15],b_eab_w[14:1]};
	wire a_ram_ready,b_ram_ready;
	wire [15:0] a_ram_read,b_ram_read;
	generate if (USE_EXTERNAL_RAM) begin : g_external_ram
	    spacegun_pocket_cpu_ram_port_forwarded u_a_ram(
	      .clk(clk),.reset(extReset),.selected(a_ram_selected),.asn(a_asn_w),.rwn(a_rwn_w),
	      .uds_n(a_uds_w),.lds_n(a_lds_w),.addr(a_ram_phys),.wdata(a_dout_w),
	      .req(a_ram_req_o),.req_addr(a_ram_addr_o),.req_wdata(a_ram_wdata_o),.req_mask(a_ram_mask_o),
	      .accept(a_ram_accept_i),.done(a_ram_done_i),.rdata(a_ram_rdata_i),
	      .ready(a_ram_ready),.cpu_rdata(a_ram_read),.read_active_o(a_ram_read_active_o));
	    spacegun_pocket_cpu_ram_port_forwarded u_b_ram(
	      .clk(clk),.reset(extReset),.selected(b_ram_selected),.asn(b_asn_w),.rwn(b_rwn_w),
	      .uds_n(b_uds_w),.lds_n(b_lds_w),.addr(b_ram_phys),.wdata(b_dout_w),
	      .req(b_ram_req_o),.req_addr(b_ram_addr_o),.req_wdata(b_ram_wdata_o),.req_mask(b_ram_mask_o),
	      .accept(b_ram_accept_i),.done(b_ram_done_i),.rdata(b_ram_rdata_i),
	      .ready(b_ram_ready),.cpu_rdata(b_ram_read),.read_active_o(b_ram_read_active_o));
	end else begin : g_no_external_ram
	    assign a_ram_req_o=0,b_ram_req_o=0,a_ram_addr_o=0,b_ram_addr_o=0;
	    assign a_ram_wdata_o=0,b_ram_wdata_o=0,a_ram_mask_o=0,b_ram_mask_o=0;
	    assign a_ram_ready=1,b_ram_ready=1,a_ram_read=0,b_ram_read=0;
	    assign a_ram_read_active_o=0,b_ram_read_active_o=0;
	end endgenerate

	// Bus engine: registered DTACK, read mux, lane writes
	// ------------------------------------------------------------------
	reg [15:0] a_rd_data, b_rd_data;
	// Preserve the previous 3-bit cap even for out-of-range parameter values.
	localparam integer DTACK_CW=(DTACK_DELAY==0 || DTACK_DELAY==1) ? 1 :
	                            (DTACK_DELAY==2 || DTACK_DELAY==3) ? 2 : 3;
	reg [DTACK_CW-1:0] a_dly_state,b_dly_state;
	// Default delay 2 is exactly two phi2 events; 00->01->11->11.
	// No binary increment/terminal comparator in that configuration.
	// Keep canonical binary views for existing simulation probes.
	wire [DTACK_CW-1:0] a_dly_q=(DTACK_DELAY==2) ? (a_dly_state & ~(a_dly_state >> 1)) : a_dly_state;
	wire [DTACK_CW-1:0] b_dly_q=(DTACK_DELAY==2) ? (b_dly_state & ~(b_dly_state >> 1)) : b_dly_state;
	wire [2:0] a_dly={{(3-DTACK_CW){1'b0}},a_dly_q};
	wire [2:0] b_dly={{(3-DTACK_CW){1'b0}},b_dly_q};
	wire a_delay_done=(DTACK_DELAY==2) ? a_dly_state[DTACK_CW-1] : (a_dly >= DTACK_DELAY);
	wire b_delay_done=(DTACK_DELAY==2) ? b_dly_state[DTACK_CW-1] : (b_dly >= DTACK_DELAY);
	integer    i;

	always @(posedge clk) begin
		if (extReset) begin
			a_dtack_r <= 1'b1;
			b_dtack_r <= 1'b1;
			a_dly_state <= '0;
			b_dly_state <= '0;
			eeprom_ctrl <= 8'h00;
			// MAME tc0510nio_device::device_reset() clears all register latches.
			for (i = 0; i < 8; i = i + 1) nio_port[i] <= 8'h00;
			recoil1 <= 1'b0; recoil2 <= 1'b0;
			a_rom_pending <= 1'b0; b_rom_pending <= 1'b0;
			a_rom_valid <= 1'b0; b_rom_valid <= 1'b0;
			a_rom_toggle <= 1'b0; b_rom_toggle <= 1'b0;
			a_rom_word <= '0; b_rom_word <= '0;
		end else begin
			if (a_rom_pending && a_rom_ack) begin
				a_rom_pending <= 1'b0; a_rom_valid <= 1'b1;
			end
			if (b_rom_pending && b_rom_ack) begin
				b_rom_pending <= 1'b0; b_rom_valid <= 1'b1;
			end
			if (a_asn_w) a_rom_valid <= 1'b0;
			if (b_asn_w) b_rom_valid <= 1'b0;
			if (USE_SDRAM_ROM && !a_rom_pending && !a_rom_valid && !a_asn_w && a_rwn_w && a_rom_sel) begin
				a_rom_word <= a_eab_w[18:1]; a_rom_toggle <= ~a_rom_toggle; a_rom_pending <= 1'b1;
			end
			if (USE_SDRAM_ROM && !b_rom_pending && !b_rom_valid && !b_asn_w && b_rwn_w && b_rom_sel) begin
				b_rom_word <= b_eab_w[17:1]; b_rom_toggle <= ~b_rom_toggle; b_rom_pending <= 1'b1;
			end
			// ---------------- CPU A cycle timing ----------------
			if (a_asn_w) a_dly_state <= '0;
			else if (enPhi2) begin
				if (DTACK_DELAY==2) a_dly_state <= (a_dly_state << 1) | 1'b1;
				else if (a_dly < DTACK_DELAY) a_dly_state <= a_dly_state + 1'b1;
			end
			a_dtack_r <= (a_delay_done && (!USE_SDRAM_ROM || a_rom_valid || !a_rom_sel) && (!USE_EXTERNAL_RAM || !a_ram_selected || a_ram_ready)) ? 1'b0 : 1'b1;

			// ---------------- CPU B cycle timing ----------------
			if (b_asn_w) b_dly_state <= '0;
			else if (enPhi2) begin
				if (DTACK_DELAY==2) b_dly_state <= (b_dly_state << 1) | 1'b1;
				else if (b_dly < DTACK_DELAY) b_dly_state <= b_dly_state + 1'b1;
			end
			b_dtack_r <= (b_delay_done && (!USE_SDRAM_ROM || b_rom_valid || !b_rom_sel) && (!USE_EXTERNAL_RAM || !b_ram_selected || b_ram_ready)) ? 1'b0 : 1'b1;

			// ---------------- CPU A read data ----------------
			a_rd_data = 16'hffff;
			if (!a_asn_w) begin
				a_rd_data = ~(
					(USE_SDRAM_ROM ? ({16{a_rom_sel && a_rom_valid}} & ~(a_rom_sdram_data)) : ({16{a_rom_sel}} & ~(local_rom_a_data))) |
					(USE_EXTERNAL_RAM ? ({16{a_ram_selected}} & ~(a_ram_read)) : (({16{a_ram_sel}} & ~(ram_a_q)) | ({16{a_share_sel}} & ~(shram_a_q)))) |
					({16{a_spr_sel}} & ~(sprite_cpu_dout)) |
					({16{a_scnr_sel}} & ~(scn_ram_dout_w)) |
					({16{a_scnc_sel}} & ~(scn_ctrl_dout_w)) |
					({16{a_pal_sel}} & ~(pal_dout_w)));
			end

			// ---------------- CPU B read data ----------------
			b_rd_data = 16'hffff;
			if (!b_asn_w) begin
				b_rd_data = ~(
					(USE_SDRAM_ROM ? ({16{b_rom_sel && b_rom_valid}} & ~(b_rom_sdram_data)) : ({16{b_rom_sel}} & ~(local_rom_b_data))) |
					(USE_EXTERNAL_RAM ? ({16{b_ram_selected}} & ~(b_ram_read)) : (({16{b_ram_sel}} & ~(ram_b_q)) | ({16{b_share_sel}} & ~(shram_b_q)))) |
					({16{b_nio_sel}} & ~((b_eab_w[3:1] == 3'd3) ? {8'h00, {eeprom_do, 7'b0}} :
										 (b_eab_w[3:1] == 3'd0) ? {8'h00, io_dswa} :
										 (b_eab_w[3:1] == 3'd1) ? {8'h00, io_dswb} :
										 (b_eab_w[3:1] == 3'd2) ? {8'h00, io_in0} :
										 (b_eab_w[3:1] == 3'd4) ? {8'h00, nio_port[4]} :
										 (b_eab_w[3:1] == 3'd7) ? {8'h00, io_in2} :
										 16'h00ff)) |
					({16{b_ym_sel}} & ~({8'h00, ym_dout})) |
					({16{b_adc_sel}} & ~({8'h00, adc_data})));
				if (b_wr_stb && !b_lds_w) begin
					if (b_pan_sel) pan_reg[b_eab_w[2:1]] <= b_dout_w[7:0];
					else if (b_nio_sel) begin
						nio_port[b_eab_w[3:1]] <= b_dout_w[7:0];
						if (b_eab_w[3:1] == 3'd3) eeprom_ctrl <= b_dout_w[7:0];
					end else if (b_gun_sel) begin
						recoil1 <= b_dout_w[0]; recoil2 <= b_dout_w[1];
					end
				end
			end
		end
	end

	// TC0510NIO writable-port latches. Mapped input ports and EEPROM DO are
	// selected explicitly in the read mux above; remaining ports retain latch
	// readback semantics. MAME resets all TC0510NIO latches to 00.
	initial begin
		for (i = 0; i < 8; i = i + 1) nio_port[i] = 8'h00;
		for (i = 0; i < 4; i = i + 1) pan_reg[i] = 8'hff;
	end

	// ------------------------------------------------------------------
	// One-shot write strobes: the donor modules sample cs&&we every clk;
	// a multi-clk CPU cycle would multiply palette auto-increment writes.
	// One pulse per bus cycle, on the first qualifying phi2 after DTACK.
	// ------------------------------------------------------------------
	reg a_committed, b_committed;
	wire a_qual = enPhi2 && !a_rwn_w && a_delay_done && !a_asn_w;
	wire a_wr_stb = a_qual && !a_committed;
	wire b_qual = enPhi2 && !b_rwn_w && b_delay_done && !b_asn_w;
	wire b_wr_stb = b_qual && !b_committed;
	always @(posedge clk) begin
		if (extReset) begin a_committed <= 1'b0; b_committed <= 1'b0; end
		else begin
			if (a_asn_w) a_committed <= 1'b0; else if (a_qual) a_committed <= 1'b1;
			if (b_asn_w) b_committed <= 1'b0; else if (b_qual) b_committed <= 1'b1;
		end
	end

	wire a_scn_ram_cs  = !a_asn_w && (a_scnr_sel);
	wire a_scn_ctrl_cs = !a_asn_w && (a_scnc_sel);
	wire a_pal_cs      = !a_asn_w && (a_pal_sel);
	wire a_spr_cs      = !a_asn_w && (a_spr_sel);

	// ------------------------------------------------------------------
	// Video timing: 26.686 MHz / 4 = 6.6715 MHz pixel clock.
	// A 24-bit NCO at 96 MHz uses increment 1,165,929, yielding
	// 6,671,499.252 Hz (-0.112 ppm) instead of the old 16-bit NCO's
	// 6,670,898.438 Hz (-90.2 ppm).
	// 424x262 raster, visible 320x240 (vdisp 16..256 per the spec).
	// ------------------------------------------------------------------
	// Space Gun is declared ORIENTATION_FLIP_X in the MAME driver.  Keep the
	// raster timing unchanged, but address the visible renderers from the
	// opposite side of the line; this is the hardware-side equivalent of the
	// system-level horizontal orientation flip.
	// Registered reverse pixel counter eliminates a subtract + compare
	// from the critical horizontal raster -> TC0110PCR palette RAM path.
	// Same-cycle invariant: render_hcount = hcount < 320 ? 319-hcount : hcount.
	// During non-pixel 96 MHz clocks, both hcount/render_hcount hold.
	logic [8:0] render_hcount;
	// Shared physical increment; the visible reverse coordinate is 319-h.
	// 319 = 5*64-1: complement low six bits in the first five groups,
	// map upper three bits by a small truth table (4,3,2,1,0,5,6,7).
	// Entire render coordinate remains registered to protect renderer timing.
	wire [8:0] hcount_step = hcount + 9'd1;
	wire [2:0] hgroup_step = hcount_step[8:6];
	wire me_visible_step = !hgroup_step[2] || !(|hgroup_step[1:0]);
	wire [8:0] render_step = {
	    hgroup_step[2] ^ (~|hgroup_step[1:0]),
	    hgroup_step[1] ^ (!hgroup_step[2] && hgroup_step[0]),
	    hgroup_step[0],
	    hcount_step[5:0] ^ {6{me_visible_step}}
	};
	logic [23:0] pix_phase;
	wire [24:0] pix_phase_sum = {1'b0,pix_phase} + 25'd1165929;
    // SGV3-360: TVQA1057 Rainbow Islands line-end phase restart adapted to
    // Space Gun's carry-before-register 24-bit NCO. No HDMI phase change.
    // Frame-atomic selection on the last pixel of the last raster line.
    logic dv_line_lock;
    always @(posedge clk) begin
        if (extReset) dv_line_lock <= direct_video;
        else if (pix_phase_sum[24] && hcount == 9'd423 && vcount == 9'd261)
            dv_line_lock <= direct_video;
    end
    wire dv_phase_restart = pix_phase_sum[24] && hcount == 9'd423 &&
                            ((vcount == 9'd261) ? direct_video : dv_line_lock);
	always @(posedge clk) begin
		if (extReset) begin
			hcount <= 9'd0; vcount <= 9'd0; pix_phase <= 24'd0; render_hcount <= 9'd319;
		end else begin
			pix_phase <= dv_phase_restart ? 24'd0 : pix_phase_sum[23:0];
			if (pix_phase_sum[24]) begin
				if (hcount == 9'd423) begin
					hcount <= 9'd0;
					render_hcount <= 9'd319;
					if (vcount == 9'd261) vcount <= 9'd0; else vcount <= vcount + 9'd1;
				end else begin
					hcount <= hcount_step;
					render_hcount <= render_step;
				end
			end
		end
	end

	// ------------------------------------------------------------------
	// SCN tile gfx fetch: serve the 32-bit row word straight from a local
	// ROM (SDRAM path arrives in Phase 3/5). Row = the big-endian 32-bit
	// word at byte offset gfx_addr*4 of the tc0100scn region (flat image
	// 0x0C0000), matching Chase_HQ's verified packing.
	// ------------------------------------------------------------------
	logic [31:0] local_scn_gfx_data;
generate
	if (!USE_SDRAM_GFX) begin : gen_local_scn_gfx
		reg [31:0] scn_gfx_rom [0:131071];
		initial $readmemh("sim/roms/scn_rom.hex", scn_gfx_rom);
		assign local_scn_gfx_data = scn_gfx_rom[scn_gfx_addr];
	end else begin : gen_no_local_scn_gfx
		assign local_scn_gfx_data = 32'h00000000;
	end
endgenerate

`ifndef SYNTHESIS
	reg [17:0] gfx_addr_r;
`endif
	reg [31:0] gfx_data_r;
	always @(posedge clk) begin
		if (extReset) begin
			scn_gfx_ack_local <= 1'b0;
`ifndef SYNTHESIS
`ifdef SPACEGUN_SIM_DIAGNOSTICS
			gfx_fetch_count <= 16'd0;
`endif
`endif
		end else begin
			scn_gfx_ack_local <= 1'b0;
			if (!USE_SDRAM_GFX && scn_gfx_req && !scn_gfx_ack_local) begin
`ifndef SYNTHESIS
				gfx_addr_r <= scn_gfx_addr;
`endif
				gfx_data_r <= local_scn_gfx_data;
				scn_gfx_ack_local <= 1'b1;
`ifndef SYNTHESIS
`ifdef SPACEGUN_SIM_DIAGNOSTICS
				gfx_fetch_count <= gfx_fetch_count + 16'd1;
`endif
`endif
			end
		end
	end
	assign scn_gfx_data = USE_SDRAM_GFX ? scn_gfx_sdram_data : gfx_data_r;

	// ------------------------------------------------------------------
	// donor module instances
	// ------------------------------------------------------------------
	tc0100scn #(.X_OFFS(4)) u_scn (
		.clk(clk), .reset(extReset),
		.ram_cs(a_scn_ram_cs), .ram_we(a_scn_ram_cs && a_wr_stb),
		.ram_ds({~a_uds_w, ~a_lds_w}), .ram_addr(a_eab_w[15:1]),
		.ram_din(a_dout_w), .ram_dout(scn_ram_dout_w),
		.ctrl_cs(a_scn_ctrl_cs), .ctrl_we(a_scn_ctrl_cs && a_wr_stb),
		.ctrl_ds({~a_uds_w, ~a_lds_w}),
		.ctrl_addr(a_eab_w[3:1]), .ctrl_din(a_dout_w), .ctrl_dout(scn_ctrl_dout_w),
`ifndef SYNTHESIS
		.gfx_req(scn_gfx_req), .gfx_bank(scn_gfx_bank), .gfx_addr(scn_gfx_addr),
`else
		.gfx_req(scn_gfx_req), .gfx_bank(), .gfx_addr(scn_gfx_addr),
`endif
		.gfx_data(scn_gfx_data), .gfx_ack(scn_gfx_ack),
		.hblank(video_hblank), .vblank(video_vblank), .hcnt(render_hcount), .vcnt(vcount),
		.bg0_pen(scn_bg0_pen), .bg0_opaque(scn_bg0_opq),
		.bg1_pen(scn_bg1_pen), .bg1_opaque(scn_bg1_opq),
		.fg0_pen(scn_fg0_pen), .fg0_opaque(scn_fg0_opq),
		.bg0_disable(scn_bg0_dis), .bg1_disable(scn_bg1_dis),
		.fg0_disable(scn_fg0_dis), .pri_swap(scn_pri_swap),
        .diag_build_miss(dbg_bg_build_miss),.diag_clear(video_diag_clear)
	);

	tc0110pcr u_pal (
		.clk(clk), .reset(extReset),
		.cs(a_pal_cs), .we(a_pal_cs && a_wr_stb),
		.addr_sel(a_eab_w[2:1]), .din(a_dout_w), .dout(pal_dout_w),
		.pen_addr(mix_pen_q), .pen_r(pal_r), .pen_g(pal_g), .pen_b(pal_b)
	);

	logic [11:0] mix_pen;
// SGJOY12 timing experiment: one 96 MHz registered palette address stage.
// Pixel enable is only 6.6715 MHz; reset-path and per-frame timing still require
// an independent pixel-enable oracle and actual native Quartus FIT/STA.
    logic [11:0] mix_pen_q;
    always_ff @(posedge clk) mix_pen_q <= mix_pen;
`ifndef SYNTHESIS
	logic mix_sprite_blocked;
`endif
	logic [4:0] pal_r, pal_g, pal_b;
	spacegun_video_mixer u_mixer (
		.pri_swap(scn_pri_swap), .bg0_disable(scn_bg0_dis),
		.bg1_disable(scn_bg1_dis), .fg0_disable(scn_fg0_dis),
		.bg0_pen(scn_bg0_pen), .bg0_opaque(scn_bg0_opq),
		.bg1_pen(scn_bg1_pen), .bg1_opaque(scn_bg1_opq),
		.fg0_pen(scn_fg0_pen), .fg0_opaque(scn_fg0_opq),
		.spr_en(1'b1), .spr_opaque(sprite_pix_opaque), .spr_pri(sprite_pix_pri),
`ifndef SYNTHESIS
		.spr_pen(sprite_pix_index), .pen_out(mix_pen), .spr_blocked(mix_sprite_blocked)
`else
		.spr_pen(sprite_pix_index), .pen_out(mix_pen), .spr_blocked()
`endif
	);
	assign video_hcount_o = hcount;
    assign video_vcount_o = vcount;
    assign video_ce = pix_phase_sum[24];
	assign video_hblank_o = video_hblank;
	assign video_vblank_o = video_vblank;
	assign video_hsync_o = (hcount >= 9'd336 && hcount < 9'd368);
	assign video_vsync_o = (vcount < 9'd4);
	// MAME color_xrgb555 uses pal5bit(): expand 5->8 by repeating the
	// upper bits, not by appending zeros (31 must become 255, not 248).
	assign video_r_o = {pal_r, pal_r[4:2]};
	assign video_g_o = {pal_g, pal_g[4:2]};
	assign video_b_o = {pal_b, pal_b[4:2]};

`ifdef SYNTHESIS
	assign dbg_gfx_fetches = 16'd0;
`elsif SPACEGUN_SIM_DIAGNOSTICS
	assign dbg_gfx_fetches = gfx_fetch_count;
`else
	assign dbg_gfx_fetches = 16'd0;
`endif

	spacegun_adc0809 u_adc (
		.clk(clk), .reset(extReset),
		// MAME maps the ADC on umask16(0x00ff): only the lower byte lane
		// can select/start/read the converter.
		.cs(!b_asn_w && !b_lds_w && (b_adc_sel)),
		.we(b_wr_stb && !b_lds_w), .rd(b_rwn_w), .channel(b_eab_w[3:1]),
		.sample0(gun_x1), .sample1(gun_y1), .sample2(gun_x2), .sample3(gun_y2),
`ifndef SYNTHESIS
		.data(adc_data), .busy(adc_busy), .eoc(adc_eoc), .irq(adc_irq)
`else
		.data(adc_data), .busy(), .eoc(), .irq(adc_irq)
`endif
	);

	spacegun_eeprom93c46 u_eeprom (
		.clk(clk), .reset(extReset),
		.cs(eeprom_ctrl[4]), .sk(eeprom_ctrl[5]), .di(eeprom_ctrl[6]),
		.host_load(eeprom_host_load), .host_we(eeprom_host_we),
        .host_addr(eeprom_host_addr), .host_data(eeprom_host_data),
		.host_q(eeprom_host_q), .host_busy(eeprom_host_busy_o), .wrote(eeprom_wrote), .do_bit(eeprom_do)
	);

	reg [3:0] ym_div;
	always @(posedge clk) begin
		if (extReset) ym_div <= 4'd0;
		else ym_div <= (ym_div == 4'd11) ? 4'd0 : ym_div + 4'd1;
	end
	// SGJOY14: one sys-clock reset register for JT10. HPS ioctl_index
	// changes on sys posedge and previously drove async clear on JT12
	// negedge reset cells through a decode path (recovery -0.228 ns).
	// Retiming the audio-only reset keeps the game/CPU/SDRAM reset unchanged,
	// prevents HPS-to-negedge half-cycle recovery, and defers audio reset
	// release by one sys edge. Initialized asserted for first power-up.
	(* preserve *) reg jt10_rst_q = 1'b1;
	always @(posedge clk) jt10_rst_q <= extReset;
	wire ym_cen_base = (ym_div == 4'd0); // 96MHz / 12 = 8MHz YM2610
	// JT10 has no ADPCM ROM wait/ready pins. When samples live in SDRAM,
	// freeze the chip's 8 MHz timebase on a cache miss until both ROM ports
	// can present the requested byte. Register writes are still captured by
	// JT12's memory-mapped register block at clk speed.
	wire ym_sample_ready = !USE_SDRAM_SAMPLES || (adpcma_ready_i && adpcmb_ready_i);
	wire ym_cen = ym_cen_base && ym_sample_ready;
	wire [7:0] ym_dout;

	jt10 u_jt2610 (
		.rst(jt10_rst_q), .clk(clk), .cen(ym_cen), .din(b_dout_w[7:0]),
		.addr(b_eab_w[2:1]),
		// YM2610 is also umask16(0x00ff). Ignore upper-byte-only accesses.
		.cs_n(!(!b_asn_w && !b_lds_w && (b_ym_sel))),
		.wr_n(!(b_wr_stb && !b_lds_w)),
		.dout(ym_dout), .irq_n(),
`ifndef SYNTHESIS
		.adpcma_addr(jt_adpcma_addr), .adpcma_bank(jt_adpcma_bank),
`else
		.adpcma_addr(jt_adpcma_addr), .adpcma_bank(),
`endif
		.adpcma_roe_n(jt_adpcma_roe_n), .adpcma_data(USE_SDRAM_SAMPLES ? adpcma_sdram_data : local_adpcma_data),
		.adpcmb_addr(jt_adpcmb_addr), .adpcmb_roe_n(jt_adpcmb_roe_n),
		.adpcmb_data(USE_SDRAM_SAMPLES ? adpcmb_sdram_data : local_adpcmb_data),
		.psg_A(), .psg_B(), .psg_C(), .fm_snd(jt_chip1), .fm_snd_r(jt_chip2), .psg_snd(jt_psg),
		.snd_right(), .snd_left(), .snd_sample(),
		.ch_enable(6'h3f), .pan_gain_a_l(8'hff),
		.pan_gain_a_r(8'hff), .pan_gain_b_l(8'hff), .pan_gain_b_r(8'hff)
	);
	// Taito's four pan registers drive external FILTER_VOLUME stages, not
	// internal YM2610 ADPCM gains. MAME order is 1R,1L,2R,2L.
	spacegun_audio_mixer u_audio_mixer(.clk(clk),
		.chip1(jt_chip1),.chip2(jt_chip2),.psg(jt_psg),
		.pan0(pan_reg[0]),.pan1(pan_reg[1]),
		.pan2(pan_reg[2]),.pan3(pan_reg[3]),
		.out_l(jt_sound_l),.out_r(jt_sound_r));
	assign sound_l_o = jt_sound_l;
	assign sound_r_o = jt_sound_r;
	assign recoil1_o = recoil1;
	assign recoil2_o = recoil2;

	// Space Gun uses the same 16x8 chunk geometry as the Operation Thunderbolt
	// donor. These simulation ROMs use the verified flat-image offsets; the
	// production memory gate replaces them with SDRAM clients.
	assign sprite_map_data = USE_SDRAM_SPRITEMAP ? sprite_map_sdram_data : local_sprite_map_data;
	assign sprite_gfx_data = USE_SDRAM_SPRITE_GFX ? sprite_gfx_sdram_data : local_sprite_gfx_data;
	assign sprite_map_ack = USE_SDRAM_SPRITEMAP ? sprite_map_ack_i : sprite_map_req;
	spacegun_sprites #(.USE_PAIRED_GFX(USE_SDRAM_SPRITE_GFX)) u_sprites (
		.clk(clk), .reset(extReset), .vblank(video_vblank), .hblank(video_hblank),
		.hcnt(render_hcount), .vcnt(vcount), .flipscreen(1'b0),
		.cpu_cs(a_spr_cs), .cpu_we(a_spr_cs && a_wr_stb),
		.cpu_uds_n(a_uds_w), .cpu_lds_n(a_lds_w),
		.cpu_addr(a_eab_w[10:1]), .cpu_din(a_dout_w), .cpu_dout(sprite_cpu_dout),
		.map_req(sprite_map_req), .map_addr(sprite_map_addr), .map_data(sprite_map_data), .map_ack(sprite_map_ack),
		.gfx_req(sprite_gfx_req), .gfx_addr(sprite_gfx_addr), .gfx_data(sprite_gfx_data), .gfx_ack(sprite_gfx_ack),
		.gfx_pair_req(sprite_gfx_pair_req), .gfx_pair_addr(sprite_gfx_pair_addr),
		.gfx_pair_data(sprite_gfx_pair_data_i), .gfx_pair_ack(sprite_gfx_pair_ack_i),
		.pix_index(sprite_pix_index), .pix_pri(sprite_pix_pri), .pix_opaque(sprite_pix_opaque),
        .diag_line_overrun(dbg_sprite_line_overrun),.diag_clear(video_diag_clear)
	);

	assign a_din_w = a_rd_data;
	assign b_din_w = b_rd_data;
	assign a_dtack_n = a_dtack_r;
	assign b_dtack_n = b_dtack_r;

endmodule
