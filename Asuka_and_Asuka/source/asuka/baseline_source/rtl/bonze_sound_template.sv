// =============================================================================
// superman_sound.sv
// Superman (Taito X System, B61) - sound island: TC0140SYT + Z80 + YM2610
// =============================================================================
// Author: bazset (MiSTer FPGA Taito cores)
// USED BY (cores in this project):
//   - Superman                            (Taito X System) - ONLY
// Depends on: tc0140syt.sv, rtl/t80 (T80s), rtl/jt2610 (jt10)
//
// Board sound path:
//
//   68000 -- $800001/$800003 --> TC0140SYT --> Z80 --> YM2610 --> YM3016
//
// One 16.000 MHz crystal feeds both: Z80 at 16/4 = 4 MHz, YM2610 at 16/2 =
// 8 MHz. The YM2610's ADPCM-A channels play the B61-01 sample ROM (512 KB);
// there is no ADPCM-B ROM on this board, so that port reads back as silence.
//
//   Z80 map      0000-3FFF  ROM fixed
//                4000-7FFF  ROM bank, 16 KB pages, selected by a write to F200
//                C000-DFFF  work RAM (8 KB)
//                E000-E003  YM2610 register / data, two register banks
//                E200       SYT slave port select
//                E201       SYT slave data
//                F200       bank select
//
//   YM2610 IRQ -> Z80 INT       SYT -> Z80 NMI
//
// SAMPLE FETCH. 512 KB will not fit in block RAM, so the ADPCM-A ROM lives in
// SDRAM and is streamed through the two byte line cache below. ADPCM-A across
// six channels asks for roughly 55 kB/s, one byte at a time and mostly
// sequential, so a burst of two words covers a run of four bytes and the port
// is idle the overwhelming majority of the time.
// =============================================================================

`timescale 1ns / 1ps

module sci_sound #(
    // clk_sys / CEN_DIV must be 4.000 MHz; the YM2610 runs at twice that
    parameter int CEN_DIV = 24,
    // SCI: 128 KB audiocpu, 1.5 MB ADPCM-A, 512 KB ADPCM-B.
    // PCM_BASE/PCMB_BASE are BYTE addresses (the module slices [24:1] to get
    // the SDRAM word address) — flat layout: adpcma 0x440000, adpcmb 0x5C0000.
    // FIX 2026-09-12: old values 0x220000/0x2E0000 sliced to SDRAM words
    // 0x110000/0x170000 = byte 0x220000/0x2E0000, INSIDE THE SPRITES REGION —
    // ADPCM would have played sprite-bitplane garbage.
    parameter [24:0] SND_BASE  = 25'h0A0000,     // 128 KB audiocpu
    parameter [24:0] SND_SIZE  = 25'h020000,
    parameter [24:0] PCM_BASE  = 25'h440000,     // 1.5 MB ymsnd:adpcma
    parameter [24:0] PCMA_MASK = 25'h1FFFFF,     // MAME adpcm ROM wrap (pow2 >= 0x180000)
    parameter [24:0] PCMB_BASE = 25'h5C0000,     // 512 KB ymsnd:adpcmb
    parameter [24:0] PCMB_MASK = 25'h07FFFF
)(
    input  logic        clk_sys,
    input  logic        reset,
    input  logic        pause,
    // Held high for the entire ROM ioctl (and a short settle after).
    // Z80 must not run until snd_rom[] is fully programmed.
    input  logic        rom_loading,

    // ---- 68000 side of the SYT ($800001 / $800003) -----------------------
    input  logic        m_port_cs,
    input  logic        m_comm_cs,
    input  logic        m_wr,
    input  logic        m_rd,
    input  logic [7:0]  m_din,
    output logic [7:0]  m_dout,

    // ---- ROM download ----------------------------------------------------
    input  logic        ioctl_wr,
    input  logic [24:0] ioctl_addr,
    input  logic [7:0]  ioctl_data,
    input  logic        ioctl_rom,

    // ---- SDRAM port 3 : ADPCM-A sample reads ------------------------------
    output logic [24:1] sd_raddr,
    output logic [3:0]  sd_rlen,
    output logic        sd_rreq = 1'b0,
    input  logic        sd_rack,
    input  logic [15:0] burst_dout,
    input  logic        burst_dout_valid,
    input  logic        burst_owner,      // 1 = this port's burst

    // Sticky heartbeats for the debug strip
    output logic        hb_syt_wr,   // 68k wrote TC0140SYT (real bus, not diag)
    output logic        hb_ym_wr,    // Z80 wrote YM2610
    output logic        hb_pcm_fetch, // sticky: ADPCM SDRAM fetch requested

    // HUD: 1 = SYT mode-4 released (Z80 not held in reset by mailbox)
    output logic        dbg_mode4,

    // Lightweight observability: SYT accepted a complete master command
    // (mc_stb && master_we && mainmode==1). Sticky until reset.
    output logic        hb_syt_full,

    // YM write stickies (Python gate: test_ym_probe_map / test_audio_adpcm_fetch)
    // Non-invasive: observe Z80→YM bus only; do not alter jt10 path.
    output logic [7:0]  hb_ym_last_reg,  // last reg index at data phase
    output logic        hb_ym_keyon,     // sticky K: reg $00 with data[5:0]!=0
    output logic        hb_ym_start,     // sticky S: ADPCM-A start addr reg
    output logic        hb_ym_end,       // sticky E: ADPCM-A end addr reg
    // Sticky: jt10 actually asserted irq_n (real timer IRQ, not FORCE pulse)
    output logic        hb_ym_irq,

    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r,

    // Z80 control visibility (SCI top wires them to debug/IRQ logic)
    output logic        snd_nmi_n,       // TC0140SYT NMI to Z80
    output logic        snd_reset_n      // SYT mode-4 gate (1 = Z80 free)
);

    // =========================================================================
    // Clock enables
    //
    // The divider free-runs: gating it with reset would hold it at 0 and fire
    // the enable every clk_sys cycle instead of at the intended rate.
    // =========================================================================
    localparam int YM_DIV = CEN_DIV / 2;

    logic [4:0] div_cnt = 5'd0;
    always_ff @(posedge clk_sys)
        div_cnt <= (div_cnt == 5'(CEN_DIV - 1)) ? 5'd0 : div_cnt + 5'd1;

    // 96 MHz / 24 = 4.000 MHz — matches board (16 MHz crystal / 4).
    // cen is a single-cycle pulse every 24 clk_sys ticks; T80 advances on CEN.
    wire cen_z80 = (div_cnt == 5'd0) & ~pause;
    wire cen_ym  = ((div_cnt == 5'd0) || (div_cnt == 5'(YM_DIV))) & ~pause;

    // =========================================================================
    // Z80
    // =========================================================================
    logic [15:0] cpu_a;
    logic [7:0]  cpu_do, cpu_di;
    logic        mreq_n, iorq_n, rd_n, wr_n, m1_n;

    wire syt_nmi_n, ym_irq_n;
    wire syt_audio_reset_n;   // from TC0140SYT mode-4 (1 = Z80 free)
    assign snd_nmi_n    = syt_nmi_n;
    assign snd_reset_n  = syt_audio_reset_n;

    assign dbg_mode4 = syt_audio_reset_n;

    // No vector PROM on this board: an interrupt acknowledge reads the bus
    // pull-ups. Harmless in IM1, which is what this driver uses.
    wire int_ack = ~m1_n & ~iorq_n;
    wire [7:0] di_to_cpu = int_ack ? 8'hFF : cpu_di;

    // ---- Reset: global + SYT mode-4 + ROM download/settle ----------------
    // rom_loading stays high during ioctl and for a short settle after so the
    // Z80 cannot fetch from an empty/half-written snd_rom[].
    wire z80_reset_n = ~reset & syt_audio_reset_n & ~rom_loading;

    // =========================================================================
    // Z80 INT (YM2610 timer IRQ) + optional diagnostic heartbeat
    //
    // Board reality (ROM + MAME class): YM2610 timer A/B → irq_n → Z80 INT.
    // Twin Hawk is the same topology with YM2151.
    //
    // Silicon FULL:1 K:0 S:0 RR:27 means boot wrote timer control ($27=$35)
    // then the driver went idle — consistent with never taking RST38 (02F1).
    //
    // FORCE_YM_IRQ_HB: free-running ~1 kHz active-low pulse OR'd with real
    // jt10 irq_n so the frame-player can advance even if jt10 timers are
    // quiet. Set 0 once hb_ym_irq (real) is proven sticky on silicon.
    // 2026-08-31: set to 0 — the sim run must prove the real jt10 timer IRQ
    // drives the frame player (hb_ym_irq sticky in [SOUNDCHECK]); a synthetic
    // heartbeat would mask a broken timer path exactly like FORCE_POST did.
    localparam bit FORCE_YM_IRQ_HB = 1'b0;
    // 96 MHz / 96000 ≈ 1 kHz period; assert IRQ for ~32 clk_sys (~0.3 µs)
    localparam int IRQ_HB_PERIOD = 96000;
    localparam int IRQ_HB_WIDTH  = 32;

    logic [16:0] irq_hb_div;
    logic        irq_hb_pulse;

    always_ff @(posedge clk_sys) begin
        if (reset || !FORCE_YM_IRQ_HB) begin
            irq_hb_div   <= 17'd0;
            irq_hb_pulse <= 1'b0;
        end else if (irq_hb_div >= 17'(IRQ_HB_PERIOD - 1)) begin
            irq_hb_div   <= 17'd0;
            irq_hb_pulse <= 1'b1;
        end else begin
            irq_hb_div <= irq_hb_div + 17'd1;
            if (irq_hb_div >= 17'(IRQ_HB_WIDTH))
                irq_hb_pulse <= 1'b0;
        end
    end

    // Active-low INT: real chip OR diagnostic pulse
    wire z80_int_n = ym_irq_n & ~(FORCE_YM_IRQ_HB & irq_hb_pulse);

    // Sticky: real jt10 IRQ observed (ignores force pulse)
    logic hb_ym_irq_r;
    always_ff @(posedge clk_sys) begin
        if (reset)
            hb_ym_irq_r <= 1'b0;
        else if (!ym_irq_n)
            hb_ym_irq_r <= 1'b1;
    end

    T80s t80_inst (
        .RESET_n (z80_reset_n),
        .CLK     (clk_sys),
        .CEN     (cen_z80),
        .WAIT_n  (1'b1),
        .INT_n   (z80_int_n),
        .NMI_n   (syt_nmi_n),
        .BUSRQ_n (1'b1),
        .M1_n    (m1_n),
        .MREQ_n  (mreq_n),
        .IORQ_n  (iorq_n),
        .RD_n    (rd_n),
        .WR_n    (wr_n),
        .RFSH_n  (),
        .HALT_n  (),
        .BUSAK_n (),
        .OUT0    (1'b0),
        .A       (cpu_a),
        .DI      (di_to_cpu),
        .DO      (cpu_do)
    );

    // =========================================================================
    // Program ROM (64 KB) and work RAM (8 KB)
    // =========================================================================
    (* ramstyle = "no_rw_check" *) logic [7:0] snd_rom [0:131071];
    (* ramstyle = "no_rw_check" *) logic [7:0] snd_ram [0:8191];

    wire        rom_dl   = ioctl_rom && (ioctl_addr >= SND_BASE) &&
                                        (ioctl_addr < (SND_BASE + SND_SIZE));
    wire [15:0] rom_dl_a = 16'(ioctl_addr - SND_BASE);

    logic [2:0] rom_bank;
    // 0000-3FFF is fixed; 4000-7FFF is the paged window. SCI region is
    // 128 KB: driver sound_bankswitch_w = set_entry(data & 7) -> 3 bits.
    wire [16:0] rom_addr = cpu_a[14] ? {1'b0,    rom_bank, cpu_a[13:0]}
                                     : {4'b0000, cpu_a[13:0]};

    logic [7:0] rom_q, ram_q;

    wire ram_cs = (cpu_a[15:13] == 3'b110);          // C000-DFFF
    wire ram_we = ram_cs & ~mreq_n & ~wr_n;

    always_ff @(posedge clk_sys) begin
        if (ioctl_wr && rom_dl) snd_rom[rom_dl_a] <= ioctl_data;
        rom_q <= snd_rom[rom_addr];
    end

    always_ff @(posedge clk_sys) begin
        if (ram_we) snd_ram[cpu_a[12:0]] <= cpu_do;
        ram_q <= snd_ram[cpu_a[12:0]];
    end

    // =========================================================================
    // Decode
    // =========================================================================
    wire mem         = ~mreq_n;
    wire rom_cs      = mem & ~cpu_a[15];                          // 0000-7FFF
    wire ym_cs       = mem & (cpu_a[15:2] == 14'h3800);           // E000-E003
    wire syt_port_cs = mem & (cpu_a == 16'hE200);
    wire syt_comm_cs = mem & (cpu_a == 16'hE201);
    wire bank_cs     = mem & (cpu_a == 16'hF200);

    logic [7:0] ym_dout, syt_sdout;

    always_ff @(posedge clk_sys) begin
        if (reset) rom_bank <= 3'd0;
        else if (bank_cs && ~wr_n) rom_bank <= cpu_do[2:0];
    end

    always_comb begin
        if      (rom_cs)      cpu_di = rom_q;
        else if (ram_cs)      cpu_di = ram_q;
        else if (ym_cs)       cpu_di = ym_dout;
        else if (syt_comm_cs) cpu_di = syt_sdout;
        else                  cpu_di = 8'hFF;
    end

    // Sticky heartbeats (cleared only on reset)
    always_ff @(posedge clk_sys) begin
        if (reset) begin
            hb_syt_wr <= 1'b0;
            hb_ym_wr  <= 1'b0;
        end else begin
            if ((m_port_cs | m_comm_cs) & m_wr)
                hb_syt_wr <= 1'b1;
            if (ym_cs & ~wr_n)
                hb_ym_wr <= 1'b1;
        end
    end


    // =========================================================================
    // FORCE_POST diagnostic (Python-proven: 0xEF enable + 0x20 SFX)
    //
    // After ROM settle, posts one SYT command pair through the master port
    // so the live Z80 driver enables CF2C and plays SFX 0x20. Turn OFF once
    // real 68k traffic is confirmed.
    //
    // Multi-cycle hold (FP_HOLD ≈ 6 clk_sys cycles) mirrors a real 68000 bus
    // cycle. The tc0140syt edge-detect (mp_stb / mc_stb) still fires only once
    // on the rising edge; the hold simply makes the stimulus look like silicon
    // bus timing and removes any single-cycle sampling risk.
    // Experiment B (test_force_post_1cycle.py) proved a pure 1-cycle pulse is
    // functionally sufficient; the stretch is for robustness on hardware.
    //
    // 2026-09-02: OFF — its own exit condition ("turn OFF once real 68k
    // traffic is confirmed") was met by the 2026-08-31 SOUND PASS (mode4=1,
    // syt_wr/full, ym_wr, real jt10 timer IRQ, FM key-on, ADPCM-A
    // programming). While enabled it OR'd a synthetic 0xEF/0x20 command into
    // the live TC0140SYT master port ~1 s after boot and could even replace
    // real bus data (syt_m_din mux) — a stimulus the real board never
    // applies. Not part of the hardware model; kept for future sound-fault
    // isolation only.
    // =========================================================================
    localparam bit FORCE_POST = 1'b0;
    localparam int FP_BOOT    = 96_000_000; // ~1 s @ 96 MHz after reset
    localparam int FP_GAP     = 50000;      // gap between nibble writes (~0.5 ms)
    localparam int FP_HOLD    = 6;          // multi-cycle CS/WE hold (real 68k style)

    // Sequence: port=0, data=lo, data=hi  for cmd 0xEF, then same for 0x20
    logic [31:0] fp_timer;
    logic [3:0]  fp_step;   // 0 wait, 1-3 EF writes, 4-5 drain, 6-8 0x20, 9 done
    logic [3:0]  fp_hold;   // remaining hold cycles for current assertion
    logic        fp_port_cs, fp_comm_cs, fp_wr;
    logic [7:0]  fp_din;

    always_ff @(posedge clk_sys) begin
        if (reset || !FORCE_POST || rom_loading) begin
            fp_timer   <= 32'd0;
            fp_step    <= 4'd0;
            fp_hold    <= 4'd0;
            fp_port_cs <= 1'b0;
            fp_comm_cs <= 1'b0;
            fp_wr      <= 1'b0;
            fp_din     <= 8'd0;
        end else begin
            fp_port_cs <= 1'b0;
            fp_comm_cs <= 1'b0;
            fp_wr      <= 1'b0;
            unique case (fp_step)
                4'd0: begin
                    if (fp_timer >= FP_BOOT) begin
                        fp_step  <= 4'd1;
                        fp_timer <= 32'd0;
                        fp_hold  <= FP_HOLD;
                    end else
                        fp_timer <= fp_timer + 32'd1;
                end
                // --- 0xEF: mode0, lo=0xF, hi=0xE  (each write held FP_HOLD cycles) ---
                4'd1: begin  // port write mode=0
                    fp_port_cs <= 1'b1;
                    fp_wr      <= 1'b1;
                    fp_din     <= 8'h00;
                    if (fp_hold <= 1) begin
                        fp_step  <= 4'd2;
                        fp_timer <= FP_GAP;
                        fp_hold  <= FP_HOLD;
                    end else
                        fp_hold <= fp_hold - 1;
                end
                4'd2: begin  // gap then lo nibble
                    if (fp_timer != 0)
                        fp_timer <= fp_timer - 1;
                    else begin
                        fp_comm_cs <= 1'b1;
                        fp_wr      <= 1'b1;
                        fp_din     <= 8'h0F;
                        if (fp_hold <= 1) begin
                            fp_step  <= 4'd3;
                            fp_timer <= FP_GAP;
                            fp_hold  <= FP_HOLD;
                        end else
                            fp_hold <= fp_hold - 1;
                    end
                end
                4'd3: begin  // gap then hi nibble
                    if (fp_timer != 0)
                        fp_timer <= fp_timer - 1;
                    else begin
                        fp_comm_cs <= 1'b1;
                        fp_wr      <= 1'b1;
                        fp_din     <= 8'h0E;
                        if (fp_hold <= 1) begin
                            fp_step  <= 4'd4;
                            fp_timer <= FP_GAP * 20;  // long drain for Z80
                            fp_hold  <= 4'd0;
                        end else
                            fp_hold <= fp_hold - 1;
                    end
                end
                // wait for Z80 to drain EF before posting SFX
                4'd4: if (fp_timer == 0) begin
                    fp_step  <= 4'd5;
                    fp_timer <= 32'd0;
                end else
                    fp_timer <= fp_timer - 1;
                4'd5: begin
                    fp_step  <= 4'd6;
                    fp_hold  <= FP_HOLD;
                end
                // --- 0x20: mode0, lo=0x0, hi=0x2 ---
                4'd6: begin  // port write mode=0
                    fp_port_cs <= 1'b1;
                    fp_wr      <= 1'b1;
                    fp_din     <= 8'h00;
                    if (fp_hold <= 1) begin
                        fp_step  <= 4'd7;
                        fp_timer <= FP_GAP;
                        fp_hold  <= FP_HOLD;
                    end else
                        fp_hold <= fp_hold - 1;
                end
                4'd7: begin  // gap then lo nibble
                    if (fp_timer != 0)
                        fp_timer <= fp_timer - 1;
                    else begin
                        fp_comm_cs <= 1'b1;
                        fp_wr      <= 1'b1;
                        fp_din     <= 8'h00;
                        if (fp_hold <= 1) begin
                            fp_step  <= 4'd8;
                            fp_timer <= FP_GAP;
                            fp_hold  <= FP_HOLD;
                        end else
                            fp_hold <= fp_hold - 1;
                    end
                end
                4'd8: begin  // gap then hi nibble
                    if (fp_timer != 0)
                        fp_timer <= fp_timer - 1;
                    else begin
                        fp_comm_cs <= 1'b1;
                        fp_wr      <= 1'b1;
                        fp_din     <= 8'h02;
                        if (fp_hold <= 1) begin
                            fp_step  <= 4'd9;
                            fp_timer <= 32'd0;
                            fp_hold  <= 4'd0;
                        end else
                            fp_hold <= fp_hold - 1;
                    end
                end
                default: ; // done (step 9+)
            endcase
        end
    end

    wire syt_m_port_cs = (m_port_cs & (m_wr | m_rd)) | (fp_port_cs & fp_wr);
    wire syt_m_comm_cs = (m_comm_cs & (m_wr | m_rd)) | (fp_comm_cs & fp_wr);
    wire syt_m_we      = m_wr | fp_wr;
    wire [7:0] syt_m_din = fp_wr ? fp_din : m_din;

    // =========================================================================
    // TC0140SYT
    // =========================================================================
    tc0140syt u_syt (
        .clk            (clk_sys),
        .reset          (reset),
        .slave_reset_n  (z80_reset_n),        // 1 while Z80 out of reset (NMI wake-delay gating)
        .master_port_cs (syt_m_port_cs),
        .master_comm_cs (syt_m_comm_cs),
        .master_we      (syt_m_we),
        .master_din     (syt_m_din),
        .master_dout    (m_dout),
        .slave_port_cs  (syt_port_cs & (~wr_n | ~rd_n)),
        .slave_comm_cs  (syt_comm_cs & (~wr_n | ~rd_n)),
        .slave_we       (~wr_n),
        .slave_din      (cpu_do),
        .slave_dout     (syt_sdout),
        .nmi_n          (syt_nmi_n),
        .audio_reset_n  (syt_audio_reset_n),  // mode-4 → Z80 RESET_n
        .dbg_syt_full_set (hb_syt_full)       // sticky: complete cmd accepted
    );

    // =========================================================================
    // ADPCM-A sample stream
    //
    // Two byte line: a request is issued only when the wanted byte is outside
    // the cached word pair. Reads are answered from the cache immediately, so
    // the chip never stalls; a miss returns the previous line for the few
    // clocks the burst is in flight, which lands well inside one ADPCM step.
    // =========================================================================
    wire [19:0] adpcma_addr;
    wire [3:0]  adpcma_bank;
    wire        adpcma_roe_n;
    wire [23:0] adpcmb_addr;
    wire        adpcmb_roe_n;

    // ADPCM-A: 1.5 MB ROM; MAME wraps sample addresses at the ROM size
    // rounded up to a power of two (2 MB) - same audible wrap as the board.
    wire [24:0] pcma_byte = 25'({adpcma_bank, adpcma_addr}) & PCMA_MASK;
    wire [24:1] pcma_word = PCM_BASE[24:1] + pcma_byte[24:1];

    // ADPCM-B: 512 KB ROM (power of two)
    wire [24:0] pcmb_byte = 25'(adpcmb_addr) & PCMB_MASK;
    wire [24:1] pcmb_word = PCMB_BASE[24:1] + pcmb_byte[24:1];

    // Two independent 2-byte line caches sharing one SDRAM port.
    // Arbitration: ADPCM-A has priority; B waits while A is in flight.
    logic [24:1] line_tag_a, line_tag_b;
    logic        line_valid_a = 1'b0, line_valid_b = 1'b0;
    logic [15:0] line_data_a, line_data_b;
    logic        pcm_busy_a = 1'b0, pcm_busy_b = 1'b0;
    logic        fetch_b    = 1'b0;   // 0 = in-flight burst belongs to A

    wire line_hit_a = line_valid_a && (line_tag_a == pcma_word);
    wire line_hit_b = line_valid_b && (line_tag_b == pcmb_word);
    wire pcma_need  = !adpcma_roe_n && !line_hit_a;
    wire pcmb_need  = !adpcmb_roe_n && !line_hit_b;

    assign sd_rlen  = 4'd1;
    assign sd_raddr = fetch_b ? pcmb_word : pcma_word;

    always_ff @(posedge clk_sys) begin
        if (reset) begin
            line_valid_a <= 1'b0;
            line_valid_b <= 1'b0;
            pcm_busy_a   <= 1'b0;
            pcm_busy_b   <= 1'b0;
            fetch_b      <= 1'b0;
        end else if (!pcm_busy_a && !pcm_busy_b) begin
            if (pcma_need) begin
                sd_rreq      <= ~sd_rreq;
                line_tag_a   <= pcma_word;
                line_valid_a <= 1'b0;
                pcm_busy_a   <= 1'b1;
                fetch_b      <= 1'b0;
            end else if (pcmb_need) begin
                sd_rreq      <= ~sd_rreq;
                line_tag_b   <= pcmb_word;
                line_valid_b <= 1'b0;
                pcm_busy_b   <= 1'b1;
                fetch_b      <= 1'b1;
            end
        end else if (burst_dout_valid && burst_owner) begin
            if (fetch_b) begin
                line_data_b  <= burst_dout;
                line_valid_b <= 1'b1;
                pcm_busy_b   <= 1'b0;
            end else begin
                line_data_a  <= burst_dout;
                line_valid_a <= 1'b1;
                pcm_busy_a   <= 1'b0;
            end
        end
    end

    // Loader packs the even byte in the HIGH lane (high lane = lower address)
    wire [7:0] adpcma_data = pcma_byte[0] ? line_data_a[7:0] : line_data_a[15:8];
    wire [7:0] adpcmb_data = pcmb_byte[0] ? line_data_b[7:0] : line_data_b[15:8];


    // Sticky: jt10 asked for a sample AND we issued an SDRAM request (miss path)
    logic pcm_fetch_sticky;
    always_ff @(posedge clk_sys) begin
        if (reset)
            pcm_fetch_sticky <= 1'b0;
        else if (!adpcma_roe_n && (pcm_busy_a || pcm_busy_b))
            pcm_fetch_sticky <= 1'b1;
    end
    assign hb_pcm_fetch = pcm_fetch_sticky;

    // =========================================================================
    // YM2610 (JT2610 / jt10 by Jose Tejada, GPLv3 - see rtl/jt2610/LICENSE)
    //
    // Write bridge: latch write on rising edge, hold until next cen_ym, then
    // clear. Guarantees jt10 sees one sample. Sources: Z80 bus OR debug inject.
    // =========================================================================
    wire ym_wr_lvl = ym_cs & ~wr_n;

    // DEBUG_SSG_INJECT — force SSG tone via the same bridge after ~0.5 s.
    // If A:1 + tone: DAC/jt10/bridge OK → silence is Z80 command path.
    // Set 0 for production once game audio works.
    localparam bit DEBUG_SSG_INJECT = 1'b0;
    localparam int INJ_BOOT = 48_000_000; // ~0.5 s @ 96 MHz
    localparam int INJ_GAP  = 4096;

    logic [31:0] inj_timer;
    logic [3:0]  inj_step;   // 0 = wait boot, 1..8 = writes, 9 = done
    logic        inj_req;
    logic [1:0]  inj_addr;
    logic [7:0]  inj_data;

    always_ff @(posedge clk_sys) begin
        if (reset || !DEBUG_SSG_INJECT) begin
            inj_timer <= 32'd0;
            inj_step  <= 4'd0;
            inj_req   <= 1'b0;
            inj_addr  <= 2'd0;
            inj_data  <= 8'd0;
        end else begin
            inj_req <= 1'b0;
            unique case (inj_step)
                4'd0: begin
                    if (inj_timer >= INJ_BOOT) begin
                        inj_step  <= 4'd1;
                        inj_timer <= 32'd0;
                    end else
                        inj_timer <= inj_timer + 32'd1;
                end
                // Even steps: register select (addr=0). Odd: data (addr=1).
                4'd1: begin inj_addr <= 2'b00; inj_data <= 8'h00; inj_req <= 1'b1; inj_step <= 4'd2; inj_timer <= INJ_GAP; end
                4'd2: if (inj_timer == 0) begin inj_addr <= 2'b01; inj_data <= 8'h00; inj_req <= 1'b1; inj_step <= 4'd3; inj_timer <= INJ_GAP; end else inj_timer <= inj_timer - 1;
                4'd3: if (inj_timer == 0) begin inj_addr <= 2'b00; inj_data <= 8'h01; inj_req <= 1'b1; inj_step <= 4'd4; inj_timer <= INJ_GAP; end else inj_timer <= inj_timer - 1;
                4'd4: if (inj_timer == 0) begin inj_addr <= 2'b01; inj_data <= 8'h02; inj_req <= 1'b1; inj_step <= 4'd5; inj_timer <= INJ_GAP; end else inj_timer <= inj_timer - 1;
                4'd5: if (inj_timer == 0) begin inj_addr <= 2'b00; inj_data <= 8'h08; inj_req <= 1'b1; inj_step <= 4'd6; inj_timer <= INJ_GAP; end else inj_timer <= inj_timer - 1;
                4'd6: if (inj_timer == 0) begin inj_addr <= 2'b01; inj_data <= 8'h0F; inj_req <= 1'b1; inj_step <= 4'd7; inj_timer <= INJ_GAP; end else inj_timer <= inj_timer - 1;
                4'd7: if (inj_timer == 0) begin inj_addr <= 2'b00; inj_data <= 8'h07; inj_req <= 1'b1; inj_step <= 4'd8; inj_timer <= INJ_GAP; end else inj_timer <= inj_timer - 1;
                4'd8: if (inj_timer == 0) begin inj_addr <= 2'b01; inj_data <= 8'hFE; inj_req <= 1'b1; inj_step <= 4'd9; inj_timer <= 32'd0; end else inj_timer <= inj_timer - 1;
                default: ; // done
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // YM write bridge — multi-cycle hold (Twin Hawk / JT51 lesson)
    //
    // A 1-cycle pend can race jt10's internal sampling. Stretching over several
    // cen_ym periods makes timer-control writes ($24/$25/$26/$27) and all other
    // pairs reliable. Re-presenting the same (addr,data) is harmless.
    // -------------------------------------------------------------------------
    localparam [2:0] YM_WR_HOLD = 3'd3;

    logic        ym_wr_d;
    logic [2:0]  ym_wr_hold;
    logic [1:0]  ym_wr_addr;
    logic [7:0]  ym_wr_din;

    wire ym_wr_pend = (ym_wr_hold != 3'd0);

    always_ff @(posedge clk_sys) begin
        if (reset) begin
            ym_wr_d    <= 1'b0;
            ym_wr_hold <= 3'd0;
            ym_wr_addr <= 2'd0;
            ym_wr_din  <= 8'd0;
        end else begin
            ym_wr_d <= ym_wr_lvl;

            // Priority: inject pulse, else Z80 rising edge → (re)load hold
            if (inj_req) begin
                ym_wr_addr <= inj_addr;
                ym_wr_din  <= inj_data;
                ym_wr_hold <= YM_WR_HOLD;
            end else if (ym_wr_lvl & ~ym_wr_d) begin
                ym_wr_addr <= cpu_a[1:0];
                ym_wr_din  <= cpu_do;
                ym_wr_hold <= YM_WR_HOLD;
            end else if (cen_ym && (ym_wr_hold != 3'd0)) begin
                ym_wr_hold <= ym_wr_hold - 3'd1;
            end
        end
    end

    // =========================================================================
    // YM sticky probes (diagnostic only — no effect on audio path)
    // Capture rule matches scripts/test_ym_probe_map.py:
    //   rising Z80 write, A0=0 → latch reg index
    //   rising Z80 write, A0=1 → update last_reg + K/S/E stickies
    // Inject path is ignored so stickies reflect the real driver only.
    // =========================================================================
    logic [7:0] ym_lat_reg;
    logic [7:0] ym_last_reg_r;
    logic       ym_seen_keyon_r;
    logic       ym_seen_start_r;
    logic       ym_seen_end_r;

    wire ym_z80_rise = ym_wr_lvl & ~ym_wr_d & ~inj_req;

    always_ff @(posedge clk_sys) begin
        if (reset) begin
            ym_lat_reg      <= 8'd0;
            ym_last_reg_r   <= 8'd0;
            ym_seen_keyon_r <= 1'b0;
            ym_seen_start_r <= 1'b0;
            ym_seen_end_r   <= 1'b0;
        end else if (ym_z80_rise) begin
            if (!cpu_a[0]) begin
                ym_lat_reg <= cpu_do;
            end else begin
                ym_last_reg_r <= ym_lat_reg;
                if (ym_lat_reg == 8'h00 && (cpu_do[5:0] != 6'd0))
                    ym_seen_keyon_r <= 1'b1;
                // ADPCM-A (MAME/jt10): start $10-$15, end $18-$1D
                // Prior map folded end into start and looked for $20/$28 (wrong).
                if (ym_lat_reg >= 8'h10 && ym_lat_reg <= 8'h15)
                    ym_seen_start_r <= 1'b1;
                if (ym_lat_reg >= 8'h18 && ym_lat_reg <= 8'h1D)
                    ym_seen_end_r <= 1'b1;
            end
        end
    end

    assign hb_ym_last_reg = ym_last_reg_r;
    assign hb_ym_keyon    = ym_seen_keyon_r;
    assign hb_ym_start    = ym_seen_start_r;
    assign hb_ym_end      = ym_seen_end_r;
    assign hb_ym_irq      = hb_ym_irq_r;

    wire signed [15:0] ym_l, ym_r;

    jt10 u_jt10 (
        .rst          (reset),
        .clk          (clk_sys),
        .cen          (cen_ym),
        .din          (ym_wr_pend ? ym_wr_din  : cpu_do),
        .addr         (ym_wr_pend ? ym_wr_addr : cpu_a[1:0]),
        .cs_n         (~ym_wr_pend),
        .wr_n         (~ym_wr_pend),
        .dout         (ym_dout),
        .irq_n        (ym_irq_n),
        .adpcma_addr  (adpcma_addr),
        .adpcma_bank  (adpcma_bank),
        .adpcma_roe_n (adpcma_roe_n),
        .adpcma_data  (adpcma_data),
        .adpcmb_addr  (),
        .adpcmb_roe_n (),
        .adpcmb_data  (8'h00),
        .psg_A        (),
        .psg_B        (),
        .psg_C        (),
        .fm_snd       (),
        .psg_snd      (),
        .snd_right    (ym_r),
        .snd_left     (ym_l),
        .snd_sample   (),
        .ch_enable    (6'b111111)
    );

    assign audio_l = ym_l;
    assign audio_r = ym_r;

endmodule
