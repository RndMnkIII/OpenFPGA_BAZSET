// P005 scoped declaration fix: early iack_active avoids implicit local generate net.
// Experimental Pocket immutable-program transport variant only.
// Derived from the pinned upstream ZeroTeam_audio.sv (GPL-3.0-or-later).
// The original file must remain compiled for ZeroTeam_resample48.
// Not in the active Pocket build, no memory loader or pin arbitration here.
// Original CPU, IRQ, FM, OKI and mixing logic intentionally unchanged.
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) Umberto Parisi (rmonic79). GPL v3 or later.
// Zero Team USA adaptation: exact MAME map, 96 MHz enables, plain ROM, TV80.
// Normal Seibu latch/IRQ logic derived from Arcade-Raiden_MiSTer,
// commit 28cd62a632f8a5c12dfc81e0882b9869ac57940d.
// No sound savestates are implemented. ROM download is raw 64 KiB LE words.
module ZeroTeam_audio_p005_extmem #(parameter [26:0] ROM_BASE=27'h0a0000,
    parameter bit EXTERNAL_PROGRAM_ROM=0, parameter [16:0] EXT_WORD_BASE=17'h18000) (
    input wire clk,reset,pause,
    input wire ioctl_download,ioctl_wr,
    input wire [26:0] ioctl_addr,
    input wire [15:0] ioctl_dout,
    input wire snd_cs,snd_wr,snd_rd,
    input wire [2:0] snd_addr,
    input wire [15:0] snd_wdata,
    output wire [15:0] snd_rdata,
    input wire [7:0] coin_input,
    output wire [17:0] oki_rom_addr,
    input wire [7:0] oki_rom_data,
    input wire oki_rom_ok,
    output reg signed [15:0] audio_l,audio_r,
    output wire audio_sample,
    // The same mono mix resampled to exactly 48 kHz (what the MiSTer audio
    // block samples); audio_l/r above stay at the native 49.716 kHz FM rate.
    output wire signed [15:0] out_l,out_r,
    output wire out_sample,
    output wire [15:0] debug_address,
    output wire [7:0] debug_data,debug_din,
    output wire debug_read,debug_write,debug_fetch,debug_iack,
    output wire debug_cen,debug_ym_irq,debug_pending,
    // Separate transport reset, asserted with the SRAM controller.
    // memory_online after all load writes retire; no runtime sharing stalls.
    input wire ext_mem_reset, ext_mem_online,
    output wire ext_req_valid,
    input wire ext_req_ready,
    output wire [16:0] ext_req_word_addr,
    input wire ext_rsp_valid,
    output wire ext_rsp_ready,
    input wire ext_rsp_error,ext_rsp_write,
    input wire [15:0] ext_rsp_data,
    output wire ext_program_ready,ext_program_fault
);
    // 96 MHz * 105/2816 = 3.579545 MHz; *15/1408 = 1.022727 MHz.
    reg [11:0] z_acc=0;
    reg [10:0] o_acc=0;
    wire [12:0] z_next = {1'b0,z_acc}+13'd105;
    wire [11:0] o_next = {1'b0,o_acc}+12'd15;
    wire cen_z80 = z_next >= 13'd2816 && (!pause || reset);
    wire cen_oki = o_next >= 12'd1408 && (!pause || reset);
    always @(posedge clk) begin
        // The board oscillators continue through reset. JTOPL2 needs enabled
        // reset clocks to initialize its register/operator pipelines.
        if(!pause || reset) begin
            z_acc <= z_next >= 2816 ? z_next-2816 : z_next;
            o_acc <= o_next >= 1408 ? o_next-1408 : o_next;
        end
    end
    wire [15:0] z80_addr;
    wire [7:0] z80_dout;
    reg [7:0] z80_din;
    wire z80_mreq_n,z80_iorq_n,z80_rd_n,z80_wr_n,z80_m1_n,z80_int_n;
    wire iack_active = ~z80_m1_n && ~z80_iorq_n;
    wire rom_lo_cs = !z80_mreq_n && z80_addr<16'h2000;
    wire rom_hi_cs = !z80_mreq_n && z80_addr[15];
    wire ram_cs = !z80_mreq_n && z80_addr>=16'h2000 && z80_addr<16'h2800;
    wire reg_cs = !z80_mreq_n && z80_addr[15:5]==11'h200;
    wire oki_cs = !z80_mreq_n && z80_addr==16'h6000;
    reg rom_bank;
    wire [15:0] rom_byte_addr = rom_hi_cs && rom_bank ? {1'b0,z80_addr[14:0]} : z80_addr;
    wire [7:0] z80_rom_q;
    generate if(!EXTERNAL_PROGRAM_ROM) begin : internal_program
        (* ramstyle="M10K,no_rw_check" *) reg [7:0] rom_lo[0:32767],rom_hi[0:32767];
        reg [7:0] rom_lo_q,rom_hi_q;
        reg rom_lane_q;
        assign z80_rom_q=rom_lane_q ? rom_hi_q : rom_lo_q;
        always @(posedge clk) begin
            if(ioctl_download && ioctl_wr && ioctl_addr>=ROM_BASE && ioctl_addr<ROM_BASE+27'h10000) begin
                rom_lo[ioctl_addr[15:1]] <= ioctl_dout[7:0];
                rom_hi[ioctl_addr[15:1]] <= ioctl_dout[15:8];
            end
            rom_lo_q <= rom_lo[rom_byte_addr[15:1]];
            rom_hi_q <= rom_hi[rom_byte_addr[15:1]];
            rom_lane_q <= rom_byte_addr[0];
        end
        assign ext_req_valid=0;
        assign ext_req_word_addr=0;
        assign ext_rsp_ready=0;
        assign ext_program_ready=1;
        assign ext_program_fault=0;
    end else begin : external_program
        zt_p005_program_word_cache #(.WORD_BASE(EXT_WORD_BASE)) u_program(
            .clk(clk), .memory_reset(ext_mem_reset),
            .memory_online(ext_mem_online && !ioctl_download),
            .byte_addr(rom_byte_addr),
            .consume_ce(cen_z80 && !reset && !iack_active && (rom_lo_cs || rom_hi_cs)),
            .byte_q(z80_rom_q), .byte_ready(ext_program_ready), .fault(ext_program_fault),
            .req_valid(ext_req_valid), .req_ready(ext_req_ready), .req_word_addr(ext_req_word_addr),
            .rsp_valid(ext_rsp_valid), .rsp_ready(ext_rsp_ready), .rsp_error(ext_rsp_error),
            .rsp_write(ext_rsp_write), .rsp_data(ext_rsp_data)
        );
    end endgenerate

    (* ramstyle="M10K,no_rw_check" *) reg [7:0] zram[0:2047];
    reg [7:0] z80_ram_q;
    always @(posedge clk) begin
        if(cen_z80 && ram_cs && !z80_wr_n) zram[z80_addr[10:0]]<=z80_dout;
        z80_ram_q<=zram[z80_addr[10:0]];
    end
	// ─── Sub-region decoder dentro reg_cs (z80_addr[4:0] = offset 0..31) ─────
	wire is_pending_w   = reg_cs && (z80_addr[4:0] == 5'h00) && !z80_wr_n;
	wire is_irq_clear   = reg_cs && (z80_addr[4:0] == 5'h01) && !z80_wr_n;
	wire is_rst10_ack   = reg_cs && (z80_addr[4:0] == 5'h02) && !z80_wr_n;
	wire is_rst18_ack   = reg_cs && (z80_addr[4:0] == 5'h03) && !z80_wr_n;
	wire is_bank_w      = reg_cs && (z80_addr[4:0] == 5'h1A) && !z80_wr_n;
	wire is_ym_access   = reg_cs && (z80_addr[4:1] == 4'h4);                      // 0x4008-0x4009
	wire is_ym_w        = is_ym_access && !z80_wr_n;
	wire is_ym_r        = is_ym_access && !z80_rd_n;
	wire is_latch_lo_r  = reg_cs && (z80_addr[4:0] == 5'h10) && !z80_rd_n;
	wire is_latch_hi_r  = reg_cs && (z80_addr[4:0] == 5'h11) && !z80_rd_n;
	wire is_pending_r   = reg_cs && (z80_addr[4:0] == 5'h12) && !z80_rd_n;
	wire is_coin_r      = reg_cs && (z80_addr[4:0] == 5'h13) && !z80_rd_n;
	wire is_data_lo_w   = reg_cs && (z80_addr[4:0] == 5'h18) && !z80_wr_n;
	wire is_data_hi_w   = reg_cs && (z80_addr[4:0] == 5'h19) && !z80_wr_n;
	wire is_coin_w      = reg_cs && (z80_addr[4:0] == 5'h1B) && !z80_wr_n;
	// ─── ROM bank register (Z80 0x4007: bit0 → bank 0/1) ─────────────────────
	// MAME seibu_sound_device::bank_w: m_rom_bank->set_entry(BIT(data,0))
	always @(posedge clk) begin
		if (reset)
			rom_bank <= 1'b0;
		else if (cen_z80 && is_bank_w)
			rom_bank <= z80_dout[0];
	end

	// ─── Soundlatch main↔sub state ───────────────────────────────────────────
	// 2-byte main2sub + 2-byte sub2main + flags pending
	reg [7:0] main2sub [0:1];
	reg [7:0] sub2main [0:1];
	reg       main2sub_pending;
	reg       sub2main_pending;

	// ─── IRQ controller (IM0 vector RST10/RST18) ─────────────────────────────
	// Stato: rst10_irq, rst10_service, rst18_irq, rst18_service
	// IRQ assertion logic:
	//   ASSERT: rst10_irq=1 (FM IRQ) o rst18_irq=1 (main wakeup)
	//   CLEAR: rst10_service=1 (durante service) o EOI restoraservice=0
	reg rst10_irq, rst10_service;
	reg rst18_irq, rst18_service;
	wire ym_irq_n;
	wire ym_irq = ~ym_irq_n;
	reg  ym_irq_d;

	// IM0 vector inject: durante m1+iorq (interrupt acknowledge) il device
	// fornisce 0xDF (RST18) o 0xD7 (RST10). RST18 ha priorità.
	// Il vector deve essere LATCHED all'inizio dell'IACK e tenuto stabile
	// per tutta la durata dell'IACK (può durare più cicli clk). Se calcolato
	// combinatoriale, quando rst18_irq viene cleared il vector torna a 00
	// e Z80 fetcha 00 invece del vector corretto. Bug verificato in sim.
	// iack_active declared before the program-memory generate.
	reg  iack_active_d;
	reg  [7:0] iack_vector_latched;
	wire [7:0] iack_vector_now =
	    (rst18_irq && !rst18_service) ? 8'hDF :
	    (rst10_irq && !rst10_service) ? 8'hD7 :
	                                    8'h00;
	// Latch al rising edge di iack_active
	always @(posedge clk) begin
		if (reset) begin
			iack_active_d       <= 1'b0;
			iack_vector_latched <= 8'h00;
		end
		else begin
			iack_active_d <= iack_active;
			if (iack_active && !iack_active_d) begin
				iack_vector_latched <= iack_vector_now;
			end
		end
	end
	wire [7:0] iack_vector = iack_active_d ? iack_vector_latched : iack_vector_now;

	// IRQ line al Z80: ASSERT se RST10 pending (e non in service) OR RST18 pending
	wire irq_active = (rst10_irq && !rst10_service) || (rst18_irq && !rst18_service);
	assign z80_int_n = ~irq_active;

	always @(posedge clk) begin
		if (reset) begin
			rst10_irq     <= 1'b0;
			rst10_service <= 1'b0;
			rst18_irq     <= 1'b0;
			rst18_service <= 1'b0;
			ym_irq_d      <= 1'b0;
		end
		else begin
			ym_irq_d <= ym_irq;
			// YM IRQ rising/falling → RST10 assert/clear
			if (ym_irq && !ym_irq_d)        rst10_irq <= 1'b1;
			else if (!ym_irq && ym_irq_d)   rst10_irq <= 1'b0;

			// Consume only the DF pending token selected by the vector latch.
			// Later wakes (including this edge) must survive until EOI.
			if (iack_active && !iack_active_d && iack_vector_now == 8'hDF)
				rst18_irq <= 1'b0;

			// Service starts after the latched vector has completed IACK.
			if (iack_active_d && !iack_active) begin
				if (iack_vector_latched == 8'hDF) begin
					rst18_service <= 1'b1;
				end else if (iack_vector_latched == 8'hD7) begin
					rst10_service <= 1'b1;
				end
			end

			// Preserve a new main wake if it coincides with old DF IACK completion.
			// Main writes to 0xA0008 (MAME offset 4) → assert RST18
			// snd_addr = bus_addr[3:1], 0xA0008 → bit[3:1]=100 = 4
			if (snd_cs && snd_wr && snd_addr == 3'd4)
				rst18_irq <= 1'b1;

			// Z80 EOI writes
			if (cen_z80) begin
				if (is_irq_clear)  rst18_service <= 1'b0;
				if (is_rst10_ack)  rst10_service <= 1'b0;
				if (is_rst18_ack)  rst18_service <= 1'b0;
			end
		end
	end

	// ─── Soundlatch main_w/r logic ──────────────────────────────────────────
	// snd_addr = bus_addr[3:1] = offset/2 (0=word 0, 1=word 1, 2=word 2, 3=word 3, 4=word 4, 5=word 5, 6=word 6)
	// MAME usa byte access (umask16 0x00ff = byte basso). Mappa offset MAME → snd_addr:
	//   offset 0 (0xA0000) → snd_addr 0
	//   offset 1 (0xA0002) → snd_addr 1
	//   offset 2 (0xA0004) → snd_addr 2
	//   offset 3 (0xA0006) → snd_addr 3
	//   offset 5 (0xA000A) → snd_addr 5
	//   offset 6 (0xA000C) → snd_addr 6
	always @(posedge clk) begin
		if (reset) begin
			main2sub[0]      <= 8'd0;
			main2sub[1]      <= 8'd0;
			sub2main[0]      <= 8'd0;
			sub2main[1]      <= 8'd0;
			main2sub_pending <= 1'b0;
			sub2main_pending <= 1'b0;
		end
		else begin
			// Main writes (MAME seibu_sound_device::main_w):
			//   case 0/1: m_main2sub[offset] = data
			//   case 4:   update_irq_lines(RST18_ASSERT) — gestito sopra
			//   case 2/6: pending flags (sub2main=0, main2sub=1)
			if (snd_cs && snd_wr) begin
				case (snd_addr)
					3'd0: main2sub[0] <= snd_wdata[7:0];
					3'd1: main2sub[1] <= snd_wdata[7:0];
					3'd2, 3'd6: begin                        // MAME case 2/6
						sub2main_pending <= 1'b0;
						main2sub_pending <= 1'b1;
					end
					default: ;
				endcase
			end
			// Z80 reads soundlatch (→ MAME implicit: nessun side effect)
			// Z80 writes sub2main
			if (cen_z80) begin
				if (is_data_lo_w) sub2main[0] <= z80_dout;
				if (is_data_hi_w) sub2main[1] <= z80_dout;
				if (is_pending_w) begin
					main2sub_pending <= 1'b0;
					sub2main_pending <= 1'b1;
				end
			end
		end
	end

	// snd_rdata: main legge 0xA0004 (offset 2), 0xA0006 (offset 3), 0xA000A (offset 5).
	// MAME seibu_sound_device::main_r (seibusound.cpp:285):
	//   offset 2,3: sub2main[0/1] (Z80 → main latch bytes)
	//   offset 5:   main2sub_pending (main chiede: Z80 ha letto il mio comando?)
	//   default:    0xFF
	// NO sdgndmps override per Raiden (era bug copiato da GundamSD)
	wire [7:0] main_r_data =
		(snd_addr == 3'd2) ? sub2main[0] :
		(snd_addr == 3'd3) ? sub2main[1] :
		(snd_addr == 3'd5) ? {7'd0, main2sub_pending} :
		                      8'hFF;
	assign snd_rdata = {8'h00, main_r_data};

    wire [7:0] ym_dout,oki_dout;
    wire signed [15:0] ym_snd;
    wire signed [13:0] oki_sound;
    wire ym_sample,oki_sample;
    jtopl2 u_fm (
        .rst(reset),.clk(clk),.cen(cen_z80),.din(z80_dout),.addr(z80_addr[0]),
        .cs_n(~is_ym_access),.wr_n(z80_wr_n),.dout(ym_dout),.irq_n(ym_irq_n),
        .fmvol0(8'h10),.fmvol1(8'h10),.fmvol2(8'h10),.fmvol3(8'h10),
        .fmvol4(8'h10),.fmvol5(8'h10),.fmvol6(8'h10),.fmvol7(8'h10),.fmvol8(8'h10),
        .snd(ym_snd),.sample(ym_sample)
    );
    jt6295 #(.INTERPOL(1),.SAMPLE(1)) u_adpcm (
        .rst(reset),.clk(clk),.cen(cen_oki),.ss(1'b1),
        .wrn(~(oki_cs && !z80_wr_n)),.din(z80_dout),.dout(oki_dout),
        .rom_addr(oki_rom_addr),.rom_data(oki_rom_data),.rom_ok(oki_rom_ok),
        .chvol0(8'h10),.chvol1(8'h10),.chvol2(8'h10),.chvol3(8'h10),
        .sound(oki_sound),.sample(oki_sample)
    );
	// ─── Z80 din mux ─────────────────────────────────────────────────────────
	always @(*) begin
		if (iack_active)         z80_din = iack_vector;
		else if (rom_lo_cs)      z80_din = z80_rom_q;
		else if (rom_hi_cs)      z80_din = z80_rom_q;       // Raiden ROM lineare
		else if (ram_cs)         z80_din = z80_ram_q;
		else if (is_ym_r)        z80_din = ym_dout;
		else if (is_latch_lo_r)  z80_din = main2sub[0];
		else if (is_latch_hi_r)  z80_din = main2sub[1];
		else if (is_pending_r)   z80_din = {7'd0, sub2main_pending};
		else if (is_coin_r)      z80_din = coin_input;
		else if (oki_cs)         z80_din = oki_dout;
		else                     z80_din = 8'hFF;
	end

    tv80s u_z80 (
        .reset_n(~reset),.clk(clk),.cen(cen_z80),.wait_n(1'b1),
        .int_n(z80_int_n),.nmi_n(1'b1),.busrq_n(1'b1),
        .m1_n(z80_m1_n),.mreq_n(z80_mreq_n),.iorq_n(z80_iorq_n),
        .rd_n(z80_rd_n),.wr_n(z80_wr_n),.rfsh_n(),.halt_n(),.busak_n(),
        .A(z80_addr),.di(z80_din),.dout(z80_dout)
    );
    // JT6295's 4x-interpolated output steps at ~31 kHz (every 3004/3379 clocks).
    // Sample-and-holding that staircase on the 49.7 kHz FM grid folded its
    // images to 15-20 kHz: audible grit on every ADPCM effect (modelled error
    // -18 dB). Linear interpolation between the last two OKI outputs over a
    // fixed 3004-clock span (one OKI step of latency) brings it to -31 dB.
    // oki_sample (cen_sr4) starts the 69-tap FIR, whose result lands 4*69+3 = 279
    // clocks later (jtframe_fir_mono steps every other clock); latch at 384.
    reg [8:0] oki_wait=0;
    reg [22:0] oki_pos=0;                          // span position, Q10 of 1/4096
    reg signed [13:0] oki_prev=0,oki_cur=0,oki_prev1=0,oki_prev2=0;
    reg signed [14:0] oki_diff=0;
    reg [12:0] oki_frac=0;
    reg signed [27:0] oki_step=0;
    reg signed [13:0] oki_lin=0;
    always @(posedge clk) begin
        if(reset) begin
            oki_wait<=0; oki_pos<=0; oki_prev<=0; oki_cur<=0;
        end else begin
            if(oki_sample) oki_wait<=9'd1;
            else if(oki_wait!=0) oki_wait<=oki_wait+9'd1;
            if(oki_wait==9'd384) begin
                oki_prev<=oki_cur; oki_cur<=oki_sound; oki_pos<=0;
            end else if(!oki_pos[22]) oki_pos<=oki_pos+23'd1396;  // 4096/3004 per clock
        end
        // Three aligned stages: prev travels with diff/frac so a latch never
        // combines a new base with the previous span's step.
        oki_diff <= oki_cur - oki_prev;  oki_prev1 <= oki_prev;
        oki_frac <= oki_pos[22] ? 13'd4096 : {1'b0,oki_pos[21:10]};
        oki_step <= oki_diff * $signed({1'b0,oki_frac});  oki_prev2 <= oki_prev1;
        oki_lin  <= oki_prev2 + $signed(oki_step[26:12]);
    end
    // MAME zeroteam routes: YM3812 -> mono 1.0, OKI6295 -> mono 0.40.
    // MAME scales the YM3812 as counts/32768 and each OKI voice as counts/2048,
    // so in 16-bit output counts the OKI weight is 0.40*16 = 6.4 of an ADPCM
    // unit (410/64). JT6295's 4x interpolator now has upstream unity gain; the
    // donor's x4 input made it 2x (phrase 14 rms 616.5 vs 309.3) and wrapped
    // its 14-bit output on loud effects. FM is unity. Measured against the MAME
    // capture, FM-only passages are level-matched; the previous 1/2 FM + 1x OKI
    // mix was 6 dB low overall and left the OKI ~10 dB under its MAME balance.
    // Six registered stages keep the 96 MHz paths short; every input is stable
    // for ~1900 clocks between samples, so the latch below simply waits for them.
    reg signed [22:0] oki_mul;
    reg signed [18:0] mix_sum;
    reg [18:0] lim_a;  reg lim_s1;
    reg signed [19:0] lim_d1,lim_d2;  reg [18:0] lim_a2;  reg lim_s2;
    reg [14:0] lim_y;  reg lim_s3;
    reg signed [15:0] mix_lim;
    always @(posedge clk) begin
        oki_mul <= oki_lin * 10'sd410;
        mix_sum <= $signed(ym_snd) + (oki_mul >>> 6);
        // Soft limiter: unity to 3/4 full scale, then slopes 1/2 and 1/8 that
        // reach full scale at |mix| = 53248, so a loud blast rounds off
        // instead of hard-clipping into harsh square-wave harmonics.
        lim_a  <= mix_sum[18] ? -mix_sum : mix_sum;  lim_s1 <= mix_sum[18];
        lim_d1 <= $signed({1'b0,lim_a}) - 20'sd24576;
        lim_d2 <= $signed({1'b0,lim_a}) - 20'sd36864;
        lim_a2 <= lim_a;  lim_s2 <= lim_s1;
        lim_y  <= lim_d1[19] ? lim_a2[14:0] :
                  lim_d2[19] ? 15'd24576 + {1'b0,lim_d1[14:1]} :
                  lim_d2 < 20'sd16384 ? 15'd30720 + {3'b0,lim_d2[14:3]} : 15'd32767;
        lim_s3 <= lim_s2;
        mix_lim <= lim_s3 ? -$signed({1'b0,lim_y}) : $signed({1'b0,lim_y});
    end
    reg [8:0] sample_dly;
    reg sample_pulse;
    wire sample_latch = sample_dly[7] && !sample_dly[8];
    always @(posedge clk) begin
        sample_dly<={sample_dly[7:0],ym_sample};
        sample_pulse<=sample_latch && !pause;
        if(reset) begin audio_l<=0; audio_r<=0;sample_dly<=0;sample_pulse<=0;end
        else if(sample_latch && !pause) begin
            audio_l<=mix_lim;
            audio_r<=mix_lim;
        end
    end
    wire signed [15:0] resampled_l;
    ZeroTeam_resample48 u_out48 (
        .clk(clk),.reset(reset),.in_sample(sample_pulse),.in_data(audio_l),
        .out_data(resampled_l),.out_sample(out_sample)
    );
    // Keep the 48 kHz transport strobe active but mute held PCM history during pause.
    assign out_l = pause ? 16'sd0 : resampled_l;
    assign out_r = out_l;
    assign audio_sample=sample_pulse;
    assign debug_address=z80_addr;
    assign debug_data=z80_dout;
    assign debug_din=z80_din;
    assign debug_read=!z80_mreq_n && !z80_rd_n;
    assign debug_write=!z80_mreq_n && !z80_wr_n;
    assign debug_fetch=!z80_m1_n && !z80_mreq_n;
    assign debug_iack=iack_active;
    assign debug_cen=cen_z80;
    assign debug_ym_irq=ym_irq;
    assign debug_pending=main2sub_pending;
endmodule

// Generic one-word immutable-program prefetch cache. No program contents.
// Input address is already decoded and banked by caller. A one-word tag is
// sufficient if request to response is shorter than the client's CE spacing.
// The request address is held until accepted, and the response is tagged with
// that saved address (never the live client address).
module zt_p005_program_word_cache #(
    parameter [16:0] WORD_BASE=17'h18000
)(
    input wire clk, memory_reset, memory_online,
    input wire [15:0] byte_addr,
    input wire consume_ce,
    output wire [7:0] byte_q,
    output wire byte_ready,
    output reg fault=0,
    output wire req_valid,
    input wire req_ready,
    output wire [16:0] req_word_addr,
    input wire rsp_valid,
    output wire rsp_ready,
    input wire rsp_error, rsp_write,
    input wire [15:0] rsp_data
);
    localparam [1:0] IDLE=0, SEND=1, WAIT_RSP=2;
    reg [1:0] state=IDLE;
    reg [14:0] pending_tag=0, cache_tag=0;
    reg [15:0] cache_word=0, byte_addr_q=0;
    reg cache_valid=0, poison=0;
    wire [14:0] word_tag=byte_addr[15:1];

    // Only assert ready when address, tag and lane pipeline align. The
    // upstream internal memory lane is likewise registered every clk edge.
    assign byte_ready=memory_online && !memory_reset && !fault && cache_valid &&
                      cache_tag==byte_addr_q[15:1] && byte_addr_q==byte_addr;
    assign byte_q=byte_ready ? (byte_addr_q[0] ? cache_word[15:8] : cache_word[7:0]) : 8'hff;
    assign req_valid=state==SEND && !memory_reset;
    assign req_word_addr=WORD_BASE+{2'b00,pending_tag};
    assign rsp_ready=state==WAIT_RSP && !memory_reset;

`ifndef SYNTHESIS
    initial if(WORD_BASE>17'h18000) $fatal(1,"Program window exceeds SRAM word address space");
`endif

    always @(posedge clk or posedge memory_reset) begin
        if(memory_reset) begin
            state<=IDLE; pending_tag<=0; cache_tag<=0; cache_word<=0;
            byte_addr_q<=0; cache_valid<=0; poison<=0; fault<=0;
        end else begin
            byte_addr_q<=byte_addr;
            if(!memory_online) begin
                cache_valid<=0;
                if(state!=IDLE) poison<=1;
            end
            // No clock-enable stretching: downstream supervisor must hold
            // game reset during startup and take a sticky miss as fatal.
            if(consume_ce && !byte_ready) fault<=1;
            case(state)
                IDLE: if(memory_online && !fault &&
                         (!cache_valid || cache_tag!=word_tag)) begin
                    pending_tag<=word_tag; poison<=0; state<=SEND;
                end
                SEND: if(req_ready) state<=WAIT_RSP;
                WAIT_RSP: if(rsp_valid) begin
                    state<=IDLE;
                    if(!poison && memory_online) begin
                        if(rsp_error || rsp_write) begin
                            cache_valid<=0; fault<=1;
                        end else begin
                            cache_tag<=pending_tag; cache_word<=rsp_data; cache_valid<=1;
                        end
                    end
                end
                default: begin state<=IDLE;cache_valid<=0;fault<=1;end
            endcase
        end
    end
endmodule
