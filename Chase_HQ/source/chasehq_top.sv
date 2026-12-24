`timescale 1ns/1ps

// Chase H.Q. Foundation top: dual 68000s, reset/control, ROM buses and share1.
// Video, sound and peripheral blocks are deliberately outside this milestone.
module chasehq_top #(
    parameter int MAIN_ROM_WORDS = 262144,
    parameter int SUB_ROM_WORDS  = 65536,
    parameter bit DTACK_DELAY = 1'b0,
    parameter int CPU_CEN_DIV = 8,
    parameter bit SOUND_SRAM = 1'b0,
    parameter logic [16:0] SOUND_SRAM_BASE_WORD = 17'd0
)(
    input logic clk_sys,
    input logic reset,
    // Pocket transport-only cold reset; ordinary game reset must retain p0 phase.
    input logic pocket_cold_reset,
    input logic pause,      // freeze both 68000s; video/audio keep running
    input logic mode_60hz,  // 0 = native 60.053 Hz, 1 = locked 59.998 Hz
    output logic main_fetch,
    output logic sub_fetch,
    output logic [23:1] main_cpu_a,
    output logic [23:1] sub_cpu_a,
    output logic [15:0] main_cpu_dout,
    output logic [15:0] sub_cpu_dout,
    output logic sub_running,
    output logic [15:0] debug_ctrl,
    output logic [15:0] debug_share_main,
    output logic [15:0] debug_share_sub,
    // ---- on-screen debug telemetry (see rtl/chasehq_debug_overlay.sv) ----
    // Cheap, always-on counters. They exist so hardware bring-up does not
    // require a 30-45 minute Quartus rebuild to answer "where is the CPU"
    // or "did the sub CPU ever get released".
    output logic [8:0]  dbg_hcnt,
    output logic [8:0]  dbg_vcnt,
    output logic [23:0] dbg_main_pc,
    output logic [23:0] dbg_sub_pc,
    output logic [15:0] dbg_irq_count,
    output logic [15:0] dbg_frame_count,
    output logic [15:0] dbg_scn_count,
    output logic [15:0] dbg_spr_count,
    output logic [15:0] dbg_rod_count,
    output logic [15:0] dbg_map_count,
    // Sound island telemetry. Every simulation until 2026-08-20 ran with
    // SIM_NO_SOUND, so the Z80/SYT/YM2610 were absent entirely and any
    // main-CPU stall waiting on them could not show up in a sim run. These
    // make the sound subsystem visible on real hardware instead.
    output logic [15:0] dbg_z80_pc,
    output logic [15:0] dbg_z80_fetch,
    output logic [15:0] dbg_ym_writes,
    output logic  [7:0] dbg_syt_dout,
    output logic [15:0] dbg_syt_port,
    output logic [15:0] dbg_syt_comm,
    // Sticky "has the main CPU ever touched this region" bits. Cheap, and
    // they answer "did the CPU get far enough to talk to X" at a glance.
    output logic [15:0] dbg_region,
    output logic [23:0] dbg_last_wr,
    output logic [23:0] dbg_last_rd,
    // First four ROM words as the CPU actually reads them back out of SDRAM.
    // The testbench preloads the SDRAM chip model directly, so the ioctl ->
    // SDRAM download router has never been exercised in simulation at all --
    // sim always sees perfect ROM. On hardware these must read
    // SSP=00103F00 / PC=00000140; anything else means the download path is
    // corrupting ROM and every other symptom is downstream of that.
    output logic [31:0] dbg_rv0,
    output logic [31:0] dbg_rv1,
    output logic [15:0] dbg_wd_count,
    // Progress high-water marks: how far did each CPU ever get?
    output logic [23:0] dbg_main_max,
    output logic [23:0] dbg_sub_max,
    output logic [15:0] dbg_sub_fetch,
    output logic [23:0] dbg_sub_lastwr,
    // How long the main CPU sits waiting on DTACK. A climbing number means
    // the SDRAM path is starving it.
    output logic [15:0] dbg_dtack_max,
    // SDRAM per-port request/ack toggle counts. If req climbs and ack does
    // not, that port is starved -- which no other signal makes visible.
    output logic [15:0] dbg_p1_req, dbg_p1_ack,
    output logic [15:0] dbg_p2_req, dbg_p3_req,
    output logic [23:0] dbg_dl_addr,
    // Video timebase + palette activity.
    output logic  [8:0] dbg_h, dbg_v,
    output logic        dbg_hb, dbg_vb, dbg_ce,
    output logic [15:0] dbg_pal_writes,
    // IOC / inputs exactly as the core sees them. DSA/DSB prove whether the
    // .mra <switches> block actually reached the hardware -- the service-mode
    // DIP being stuck at 0x00 is precisely what booted the board into the
    // factory test screen on 2026-08-20, and this line would have shown it
    // instantly instead of costing a black-screen hunt.
    output logic  [7:0] dbg_dsa, dbg_dsb, dbg_1p, dbg_2p, dbg_cn, dbg_str,
    output logic  [7:0] dbg_iop,
    // Sticky bitmap: bit N set once port N has ever been SELECTED (written
    // to $400003). Answers "which ports does the self-test even touch" at a
    // glance, which a live single-port snapshot cannot -- a photo only ever
    // catches whatever port happens to be selected at that instant.
    output logic [15:0] dbg_ioc_port_hist,
    // Last byte actually returned to the CPU on an IOC data read ($400001),
    // captured the cycle the read completes. Static ROM disassembly hit a
    // wall here: most IOC accesses go through a LEA-preloaded address
    // register rather than a literal absolute operand, so they don't show
    // up in a byte-level scan for "0040 0001" -- this captures the real
    // runtime value instead of guessing further from ROM bytes.
    output logic  [7:0] dbg_ioc_last_data,
    output logic  [3:0] dbg_ioc_last_sel,
    output logic [15:0] dbg_ioc_rd, dbg_ioc_wr,
    // TC0040IOC inputs, active-low per real hardware convention (idle = all 1s).
    input  logic [7:0] ioc_dsa,
    input  logic [7:0] ioc_dsb,
    input  logic [7:0] ioc_in_1p,
    input  logic [7:0] ioc_in_2p,
    input  logic [7:0] ioc_coin_in,
    output logic [3:0] ioc_coin_ctrl,
    output logic ioc_watchdog_kick,
    // chasehq_input_bypass_r extras: 4 unknown I/O bytes (m_port $08-$0b)
    // and a raw steering-wheel byte (read_safe default 0x80 = centered).
    input  logic [7:0] ioc_unknown_io [0:3],
    input  logic [7:0] ioc_steer,

    // Final composited pixel + PCR RGB lookup, for a future display stage.
    // Video FSMs run independently of CPU state once hblank starts a
    // build, but their gfx/map ROM ports are stubbed (ack tied low) until
    // this milestone gets real tile/sprite ROM images wired in -- each
    // module's own testbench already verified its logic against synthetic
    // ROM content, this just isn't a full frame yet.
    output logic       video_hs,
    output logic       video_vs,
    output logic       video_hblank_o,
    output logic       video_vblank_o,
    output logic       video_ce_pix,
    output logic [4:0] video_r,
    output logic [4:0] video_g,
    output logic [4:0] video_b,

    // Sound island output. Z80 program ROM is stubbed (no real dump in
    // sim/roms yet -- see codex_changes.md 2026-08-19); logic path verified
    // standalone (tb_taito_syt_ym2610_sound.sv, 15/15) but not exercised
    // with a real Z80 program here yet.
    // sprite bug-hunt telemetry, surfaced to the on-screen debug overlay
    output logic [7:0]  spr_dbg_big, spr_dbg_mid, spr_dbg_small,
    output logic [15:0] spr_dbg_wr, spr_dbg_skips, spr_dbg_collide,
    output logic [15:0] spr_dbg_over, spr_dbg_chunks, spr_dbg_builds,
    output logic [15:0] spr_dbg_mapff, spr_dbg_bank0, spr_dbg_race, spr_dbg_wract, spr_dbg_bstop, spr_dbg_p70,
    input  logic [7:0]  spr_dbg_target,
    input  logic        spr_dbg_target_hide,
    output logic [15:0] spr_dbg_tgt_state, spr_dbg_tgt_tile, spr_dbg_tgt_xy,
    output logic [15:0] spr_dbg_tgt_gen, spr_dbg_tgt_wr,
    output logic [15:0] spr_dbg_tgt_mix, spr_dbg_tgt_block,
    input  logic [8:0] spr_dbg_cursor_x, spr_dbg_cursor_y,
    output logic [7:0] spr_dbg_owner_at_cursor,
    output logic [7:0] spr_dbg_auto_target,
    output logic [15:0] spr_dbg_auto_count,
    // saturation page (2026-08-27)
    output logic [15:0] spr_sat_stall, spr_sat_wline, spr_sat_chunk,
    output logic [15:0] spr_sat_map, spr_sat_pfhit,
    // debug layer kill: bit0 BG0, bit1 BG1, bit2 FG0, bit3 ROAD, bit4 SPR
    input  logic [4:0]  layer_kill,
    // [0] no raster stop, [1] no line-buffer guard, [2] no sprite skips
    input  logic [2:0]  spr_dbg_sw,
    // BANDWIDTH kill: [0] road fetch, [1] BG/text fetch. Unlike layer_kill
    // (which only HIDES a layer at the mixer, leaving its memory traffic
    // intact) these stop the fetch itself, freeing SDRAM for the sprite
    // engine. This is the ONLY way to test the contention theory on real
    // hardware: sim cannot reproduce it, because with the game CPU stuck the
    // road and tilemaps generate almost no traffic (measured 30% bus idle).
    input  logic [1:0]  bw_kill,
    output logic [15:0] dbg_sprblk, dbg_fg0hit,
    output logic signed [9:0] spr_dbg_minahead,
    input  logic trace_save,
    input  logic trace_upload,
    input  logic [24:0] trace_addr,
    input  logic [7:0] trace_index,
    output logic [7:0] trace_din,
    output logic trace_upload_req,

    input  logic        hs_save_req,
    output logic [7:0]  hs_din,
    output logic        hs_upload_req,
    output logic        hs_busy_save,
    output logic        hs_save_done,
    output logic        hs_save_refused,
    output logic        hs_restored,

    output logic [15:0] audio_l,
    output logic [15:0] audio_r,
    // b02 user mix controls. 0xff is exact unity; lower values attenuate.
    // Music = FM + PSG. Sound FX = ADPCM-A + ADPCM-B.
    input  logic [7:0]  music_gain_user,
    input  logic [7:0]  sfx_gain_user,
    // 0 = original cabinet-style mono presentation, 1 = preserve YM stereo.
    input  logic        enhanced_stereo,

    // ---- SDRAM burst ports (real hardware gfx ROM path) -------------------
    // Port2: dedicated to TC0100SCN (dominant bandwidth consumer -- 21.6M
    // fetches over a 500M-clock sim run vs. sprites' 848, rod's 540K,
    // spritemap's 209K -- matches the Superman/Gigandes convention of one
    // dedicated burst port per bandwidth-dominant gfx source).
    output logic [24:1] sdram_addr2,
    output logic [3:0]  sdram_len2,
    output logic        sdram_req2,
    input  logic        sdram_ack2,
    // Port3: shared via chasehq_burst_mux among sprites/rod/spritemap --
    // all comparatively low-bandwidth, validated safe to share standalone
    // in tb_chasehq_burst_mux.sv before being wired in here (hw-bringup-
    // discipline sec.2).
    output logic [24:1] sdram_addr3,
    output logic [3:0]  sdram_len3,
    output logic        sdram_req3,
    input  logic        sdram_ack3,
    // Shared burst return bus, gated per-port by the caller same as every
    // sibling core (burst2_dout_valid = burst_dout_valid & ~burst_owner,
    // burst3_dout_valid = burst_dout_valid & burst_owner).
    input  logic [15:0] burst2_dout,
    input  logic         burst2_dout_valid,
    input  logic [15:0] burst3_dout,
    input  logic         burst3_dout_valid,

    // ---- HPS ROM download --------------------------------------------------
    // Region offsets match REGIONS in scripts/build_chasehq_flat_image.py /
    // the .mra's part ordering exactly. Only audiocpu (64KB) lands in on-chip
    // BRAM; maincpu, sub and every gfx region stream to SDRAM via port0,
    // same as Superman's proven download-to-SDRAM path. The two program ROMs
    // are then read back at run time through SDRAM port1.
    input  logic         ioctl_download,
    input  logic         ioctl_wr,
    input  logic [24:0]  ioctl_addr,
    input  logic [7:0]   ioctl_dout,
    input  logic [7:0]   ioctl_index,
    output logic         ioctl_wait,
    input  logic [15:0]  sdram_dout0,   // port 0 read data (sprite map)
    output logic [24:1]  sdram_addr0,
    output logic [15:0]  sdram_din0,
    output logic         sdram_wrl0,
    output logic         sdram_wrh0,
    output logic         sdram_req0,
    input  logic         sdram_ack0,
    // Port1: the dedicated single-word CPU read port Superman/Gigandes use
    // for 68000 program fetch. Chase H.Q. has two 68000s, so both share it
    // through chasehq_cpu_rom_arb rather than one owning it outright.
    output logic [24:1]  sdram_addr1,
    output logic         sdram_req1,
    input  logic         sdram_ack1,
    input  logic [15:0]  sdram_dout1,
    // Optional P001 dedicated SRAM sound program ROM interface.
    input  logic sound_sram_reset_n, sound_sram_runtime_enable,
    output logic sound_sram_load_busy, sound_sram_raw_busy, sound_sram_image_complete, sound_sram_fault,
    output logic [16:0] sound_sram_a,
    input  logic [15:0] sound_sram_dq_in,
    output logic [15:0] sound_sram_dq_out,
    output logic sound_sram_dq_oe, sound_sram_oe_n, sound_sram_we_n,
    output logic sound_sram_lb_n, sound_sram_ub_n
);
    // clk_sys is 96MHz.  The PCB video clock is XTAL(26.686MHz)/4 =
    // 6.6715MHz, not an integer divide of clk_sys.  The former PIX_DIV=8
    // implementation generated 12MHz pixels and a 28kHz line rate; on real
    // hardware that produces the horizontal-band scrambling seen on the TV.
    // Use a fractional-N phase accumulator so the 424x262 raster remains at
    // the PCB's ~15.734kHz / ~60Hz timing.
    // A compact accumulator keeps the carry chain short on the 96 MHz
    // system clock.  round(6.6715/96 * 2^16) = 4554 (6.6709 MHz).
    // Pixel-clock increment, now RUNTIME SELECTABLE (2026-08-26).
    //   ce_pix rate = 96 MHz * PIX_INC / 65536, frame = rate / (424*262)
    //   4554 -> 6,671,143 Hz -> 60.053 Hz  (native, the real PCB rate)
    //   4550 -> 6,665,039 Hz -> 59.998 Hz  (locked 60 Hz for fussy displays)
    // The OSD "Refresh Rate Native/60Hz" item used to drive only Chase_HQ.sv's
    // PIX_INC_NATIVE/PIX_INC_60HZ, which feed rd_inc -> rd_tick -> rd_ce --
    // and rd_ce is used ONLY on the crt_on scandoubler path. So the option
    // never changed the actual output refresh rate at all, which is exactly
    // the reported "the 60Hz display doesn't actually display 60Hz". The
    // real rate lives here, so the selection has to reach here.
    wire [15:0] PIX_INC = mode_60hz ? 16'd4550 : 16'd4554;
    logic [15:0] pix_phase;
    logic [16:0] pix_phase_sum;
    logic [8:0] hcount;
    logic [8:0] vcount;
    logic irq4_pulse;
    logic main_irq_pending, sub_irq_pending;
    wire video_hblank = (hcount >= 9'd320);
    wire video_vblank = ~((vcount >= 9'd16) && (vcount < 9'd256));
    logic scn_gfx_req, scn_gfx_bank, scn_gfx_ack;
    logic spr_map_req, spr_gfx_req, spr_gfx_bank, spr_map_ack, spr_gfx_ack;
    logic rod_req, rod_ack;
`ifndef SIM_NO_SOUND
    (* ramstyle = "no_rw_check" *) logic [7:0] snd_rom [0:65535];
`endif
    always_ff @(posedge clk_sys) begin
        irq4_pulse <= 1'b0;
        if (reset) begin
            pix_phase <= 16'd0; hcount <= '0; vcount <= '0;
        end else begin
            pix_phase <= pix_phase_sum[15:0];
            if (pix_phase_sum[16]) begin
            if (hcount == 9'd423) begin
                hcount <= '0;
                if (vcount == 9'd261) vcount <= '0;
                else vcount <= vcount + 1'b1;
                if (vcount == 9'd256) irq4_pulse <= 1'b1;
            end else hcount <= hcount + 1'b1;
            end
        end
    end
    // main_rom/sub_rom are NOT on-chip arrays any more. 262144x16 + 65536x16
    // is 5.2Mbit of the 5CSEBA6's ~5.5Mbit total M10K, which cannot fit
    // alongside the framework and this core's own tile/sprite/palette RAM.
    // Superman keeps zero program ROM in BRAM for exactly this reason --
    // both CPUs now fetch from SDRAM port1 via chasehq_cpu_rom_arb.

    // ---- HPS download router ------------------------------------------------
    // audiocpu 0x0A0000-0x0Affff lands in on-chip BRAM; maincpu
    // 0x000000-0x07ffff, sub 0x080000-0x09ffff and everything from
    // tc0100scn (0x0B0000) onward stream straight to SDRAM port0 exactly
    // like Superman's rom_dl path (dl_even latches the low byte of each
    // 16-bit pair, req0 toggles once the high byte arrives).
    localparam [24:0] DL_SUB_BASE    = 25'h080000;
    localparam [24:0] DL_SND_BASE    = 25'h0A0000;
    localparam [24:0] DL_SDRAM_BASE  = 25'h0B0000;
    // b02 appends the real B52-50.IC66 vertical-zoom ROM after ADPCM-B.
    // Only its first 0x4000 bytes are required: A14=0 is the normal-direction
    // half and A15 is grounded on the Chase H.Q. board. Flip is applied after
    // the 7-bit source-row lookup, which is equivalent to the ROM's A14 half.
    localparam [24:0] DL_YZOOM_BASE  = 25'h830000;
    localparam [24:0] DL_YZOOM_END   = 25'h834000;
    logic [7:0] dl_even;
    logic       sdram_req0_r = 1'b0;
    assign sdram_req0 = sdram_req0_r;
    // HPS download flow control -- THE bug that black-screened every RBF up to
    // 2026-08-20. Without this, ioctl_wait floats, Quartus ties it to 0, the
    // HPS never throttles, and the router toggles sdram_req0 faster than the
    // SDRAM controller can accept writes: bytes are silently dropped and the
    // program ROM in SDRAM ends up corrupt. The main CPU then reads a garbage
    // reset vector and parks in the weeds (observed: PC=$3FC80, HIT=ROM-only).
    // No simulation could ever have caught it, because every testbench
    // preloads u_sdram_chip.mem[] directly and bypasses this router entirely.
    // Superman does exactly this at rtl/superman_top.sv:345 and boots fine.
    // Index filter. The framework streams MORE than the ROM through ioctl:
    // the .mra <switches> block arrives as its own download on index 254, and
    // the OSD re-sends it EVERY time a DIP is toggled. Without this guard the
    // router treated those 8 bytes as ROM and wrote them to SDRAM words 0-3 --
    // which are the 68000's SSP and reset vector. Superman has always had this
    // (rtl/superman_top.sv:149 `rom_dl`); Chase HQ never even received
    // ioctl_index, so the reset vector was being overwritten by DIP data.
    wire rom_dl = ioctl_download && (ioctl_index == 8'd0);
    logic [24:1] map_p0_addr;
    logic        map_p0_start;
    wire snd_sram_wait;
    assign ioctl_wait = rom_dl && ((sdram_ack0 != sdram_req0_r) || snd_sram_wait);
    always_ff @(posedge clk_sys) begin
        if (pocket_cold_reset) begin
            sdram_req0_r <= 1'b0;
            sdram_addr0 <= '0;
            sdram_din0 <= '0;
            sdram_wrl0 <= 1'b0;
            sdram_wrh0 <= 1'b0;
            dl_even <= '0;
        end else begin
        // ---- SDRAM PORT 0 OWNERSHIP -------------------------------------
        // ONE always_ff drives sdram_addr0/din0/wrl0/wrh0/sdram_req0_r.
        // Splitting the map into its own block gave Quartus "multiple constant
        // drivers" on every bit of sdram_addr0 (Verilator accepted it, Quartus
        // correctly refused). Ownership is time-exclusive: the downloader has
        // the port while rom_dl is high, the sprite map has it for the whole
        // game. Both flip the SAME toggle register so the req/ack phase is
        // continuous across the handover.
        if (!rom_dl && map_p0_start) begin
            sdram_addr0  <= map_p0_addr;
            sdram_wrl0   <= 1'b0;          // READ
            sdram_wrh0   <= 1'b0;
            sdram_req0_r <= ~sdram_req0_r;
        end
        if (ioctl_wr && rom_dl) begin
            // Only audiocpu still lands in on-chip BRAM (64KB, same as
            // Superman's snd_rom). maincpu and sub fall through to the SDRAM
            // branch below, where ioctl_addr[24:1] puts them at word 0x000000
            // and 0x040000 -- the flat image already had them there, so the
            // gfx bases (tc0100scn = 0x058000, ...) are unchanged.
            if (ioctl_addr >= DL_SND_BASE && ioctl_addr < DL_SDRAM_BASE) begin
`ifndef SIM_NO_SOUND
                // snd_rom only exists in the sound-enabled build (see the
                // `ifdef SIM_NO_SOUND` block further down) -- referencing it
                // unconditionally here broke the silent build with "Can't
                // find definition of variable: 'snd_rom'" the first time
                // this router was tested against it.
                if (!SOUND_SRAM)
                    snd_rom[16'(ioctl_addr - DL_SND_BASE)] <= ioctl_dout;
`endif
            end else begin
                // SDRAM port0: pack byte pairs MSB-first, matching every
                // other region's {img[2i],img[2i+1]} convention this
                // session verified against MAME/the flat-image builder.
                if (!ioctl_addr[0]) begin
                    dl_even <= ioctl_dout;
                end else begin
                    sdram_addr0 <= ioctl_addr[24:1];
                    sdram_din0  <= {dl_even, ioctl_dout};
                    sdram_wrl0  <= 1'b1;
                    sdram_wrh0  <= 1'b1;
                    sdram_req0_r <= ~sdram_req0_r;
                end
            end
        end
        end // !pocket_cold_reset
    end
    // ================= SDRAM PORT 0: SPRITE MAP =========================
    // Port 0 is used ONLY to write ROMs in during download; it is idle for the
    // whole game. The spritemap was queued behind four other clients on port 3
    // (sprite gfx, road, ADPCM A/B), and that ~10 clk of QUEUEING -- not memory
    // latency -- is what starves the graphics prefetch: map(10) + gfx(11) is
    // serial inside a 16-clock pixel window, so the prefetch is issued on 51 of
    // 497 chunks and completes on none.
    //
    // MULTIPLEXING: the downloader above and the map below flip the SAME
    // sdram_req0_r register. A toggle protocol breaks if two drivers each keep
    // their own phase, so ownership switches but the phase never does. The map
    // stands off entirely while rom_dl is high (the game is not running then),
    // and ioctl_wait already guarantees the last download write has completed
    // before download ends -- so at handover sdram_ack0 == sdram_req0_r and the
    // map starts from a consistent phase.
    wire p0_idle = (sdram_ack0 == sdram_req0_r);

    chasehq_map_p0 #(.BASE_WORD(24'h2D8000)) u_spr_map_p0 (
        .clk(clk_sys), .reset(reset),
        .gfx_req(spr_map_req), .gfx_addr(spr_map_addr),
        .gfx_data(spr_map_data), .gfx_ack(spr_map_ack),
        .p0_addr(map_p0_addr), .p0_start(map_p0_start),
        .p0_idle(p0_idle), .p0_dout(sdram_dout0),
        .dl_busy(rom_dl)
    );

    // Depth MUST be a power of two matching main_work_addr's width. At the
    // real size (24576) the 15-bit address spans 32768, and Quartus will not
    // infer a RAM whose address space overruns its depth -- it silently built
    // this as 393,216 discrete registers instead (confirmed in the 2026-08-20
    // fit report: chasehq_top owned 430,150 registers with only snd_rom/
    // snd_ram inferred as BRAM). The extra 8192 words are never addressed by
    // the decode, so rounding up costs 128Kbit of M10K and nothing else.
    // Byte lanes kept in separate arrays: Quartus does not infer a
    // 16-bit RAM with byte-enabled writes (proven on 2026-08-20).
    // Main work RAM split is in u_main_work_ram.

    // Sim-only zero-init, same precedent as chasehq_share.sv's mem_lo/hi
    // (2026-08-20): real SRAM powers up undefined, this isn't a hardware
    // fix, just what lets X-free sim reach a deterministic answer instead
    // of hanging on X. CHQ_SIM_MEM_INIT is opt-in -- Quartus never defines
    // it. Added 2026-08-21 after confirming, via live bus trace, that main
    // CPU reads -$7ebe(a5) [$100142, inside this array] at $2f32 with NO
    // write to that exact address anywhere in the disassembled ROM --
    // the "CPU writes before it reads" assumption this array previously
    // relied on (see comment further down) is proven false for this byte.
    // CHQ_SIM_MEM_INIT handled by the split RAM leaf.

    logic main_as_n, sub_as_n, main_rw, sub_rw, main_uds_n, main_lds_n;
    logic sub_uds_n, sub_lds_n;
    logic [15:0] main_cpu_din, sub_cpu_din;
    logic main_dtack_n, sub_dtack_n;
    logic [15:0] main_cpu_dout_i, sub_cpu_dout_i;
    logic share_a_cs, share_b_cs, share_a_we, share_b_we;
    logic [1:0] share_a_ds, share_b_ds;
    logic [12:0] share_a_addr, share_b_addr;
    logic [15:0] share_a_dout, share_b_dout;
    logic share_a_dtack, share_b_dtack;
    logic ctrl_cs, ctrl_we;
    logic sub_reset_n, sub_halt_n;

    // Main program ROM: $000000-$07ffff. Sub program ROM: $000000-$01ffff.
    wire main_rom_cs = ~main_as_n && (main_cpu_a[23:19] == 5'h00);
    // Chase HQ boot monitor scratch/status latch at byte $03FEA6.
    // The ROM writes this location with CLR.W/#1/#2 and then polls bit 15.
    // It is not part of the SDRAM-backed program ROM window in the running
    // board map; keep writable state here so those documented bus writes are
    // not discarded by the ROM decoder.
    // Chase HQ maps the complete $000000-$07ffff range as ROM.  The old
    // diagnostic-only flag latch intercepted byte $03FEA6 ahead of the ROM
    // mux, causing the real boot code to read zero from a ROM word and loop
    // forever before it could release the sub CPU. Keep that latch isolated
    // to its explicit unit test; normal hardware/simulation must see ROM.
    wire main_flag_cs = ~main_as_n && (main_cpu_a[23:1] == 23'h1ff53);
    wire sub_rom_cs  = ~sub_as_n  && (sub_cpu_a[23:17] == 7'b0);
    wire main_share = ~main_as_n && (main_cpu_a[23:14] == 10'b0001000010);
    wire sub_share  = ~sub_as_n  && (sub_cpu_a[23:14] == 10'b0001000010);
    // Sub CPU private work RAM, byte $100000-$103FFF (16KB).
    // MAME chasehq_cpub_map (taito_z.cpp:1642): map(0x100000,0x103fff).ram();
    // This region was simply ABSENT from the RTL. The sub CPU's own boot code
    // marches AAAA/5555 over $100800-$103FFF (LEA $100800,A0 / MOVE.W #$1BFF,D0
    // at sub ROM $40c-$414), read back garbage, set its fail flag at $43e and
    // reported the failure; the main CPU then reset the sub and retried
    // forever -- the release/reset cycle seen in sim at t=189M/219M/262M/276M.
    // Compare uses byte bits 23:14, the address port uses 13:1, so they do not
    // overlap (the double-use trap that silently halved TC0100SCN's RAM).
    wire sub_work_cs = ~sub_as_n  && (sub_cpu_a[23:14] == 10'b0001000000);
    wire main_work_a = ~main_as_n && (main_cpu_a >= 23'h080000) && (main_cpu_a < 23'h084000);
    wire main_work_b = ~main_as_n && (main_cpu_a >= 23'h086000) && (main_cpu_a < 23'h088000);
    wire main_work_cs = main_work_a | main_work_b;
    // $800000 in the 68000 address space; cpu_a omits A0.
    wire main_ctrl  = ~main_as_n && (main_cpu_a[23:1] == 23'h400000);
    // TC0040IOC, from the real chasehq_map in taito_z.cpp, cross-checked
    // against the actual tc0040ioc_device implementation in taitoio.cpp
    // (both fetched fresh this session -- see hw-bringup-discipline skill
    // sec.16 and the "don't assume" correction below). The naming is a trap:
    // port_r()/port_w() are the SELECT functions (read back / set m_port);
    // portreg_r()/portreg_w() are the DATA functions (read/write through
    // whichever port m_port currently selects). An earlier pass at this
    // wiring assumed the opposite from the offset numbers alone and had the
    // select/data directions backwards -- corrected here from the verbatim
    // device source, not from another guess.
    //   Byte $400001 (word $200000, LDS lane): write=portreg_w (DATA write),
    //     read=chasehq_input_bypass_r (reads port_r() to find the selected
    //     port, special-cases ports $08-$0d for extra inputs/steering, else
    //     falls back to portreg_r() -- i.e. still fundamentally a DATA read).
    //   Byte $400003 (word $200001, LDS lane): write=port_w (SELECT write,
    //     sets m_port), read=watchdog_r (kicks watchdog, returns 0).
    // tc0040ioc.sv's own odd/even split (addr[0]) already implements
    // select-vs-data internally; main_ioc_sel_cs always drives the DATA
    // offset (addr=3'd4) regardless of direction, main_ioc_data_cs drives
    // SELECT on write / watchdog on read.
    wire main_ioc_sel_cs  = ~main_as_n && (main_cpu_a[23:1] == 23'h200000) && ~main_lds_n;
    wire main_ioc_data_cs = ~main_as_n && (main_cpu_a[23:1] == 23'h200001) && ~main_lds_n;
    wire main_ioc_cs = main_ioc_sel_cs | main_ioc_data_cs;
    logic [2:0] main_ioc_addr;
    logic [7:0] main_ioc_dout;
    logic [3:0] main_ioc_port_sel;
    always_comb begin
        if (main_ioc_sel_cs) main_ioc_addr = 3'd4;
        else                 main_ioc_addr = main_rw ? 3'd1 : 3'd5;
    end

    // chasehq_input_bypass_r's special cases (ports 8-11: extra unknown I/O;
    // 12/13: steering wheel low/high byte), applied only on the sel_cs read
    // path; everything else falls through to the chip's own portreg_r-style
    // dout. steer16 formula matches the driver exactly: 0xff80 + raw value,
    // read_safe default 0x80 (centered) when nothing is connected.
    logic [15:0] main_ioc_steer16;
    logic [7:0]  main_ioc_read_byte;
    assign main_ioc_steer16 = 16'hff80 + {8'h00, ioc_steer};
    always_comb begin
        if (main_ioc_sel_cs && main_rw) begin
            case (main_ioc_port_sel)
                4'h8, 4'h9, 4'ha, 4'hb: main_ioc_read_byte = ioc_unknown_io[main_ioc_port_sel[1:0]];
                4'hc: main_ioc_read_byte = main_ioc_steer16[7:0];
                4'hd: main_ioc_read_byte = main_ioc_steer16[15:8];
                default: main_ioc_read_byte = main_ioc_dout;
            endcase
        end else main_ioc_read_byte = main_ioc_dout;
    end

    // Video chips, from the real chasehq_map/chasehq_cpub_map in taito_z.cpp
    // (fetched fresh this session -- see codex_changes.md 2026-08-19 for the
    // exact map source). Byte->word conversions (main_cpu_a omits A0):
    //   TC0110PCR   byte $a00000-$a00007 (main)  -> word $500000-$500003
    //   TC0100SCN RAM  byte $c00000-$c0ffff (main) -> word $600000-$607fff
    //   TC0100SCN ctrl byte $c20000-$c2000f (main) -> word $610000-$610007
    //   spriteram   byte $d00000-$d007ff (main)  -> word $680000-$6803ff
    //   TC0150ROD   byte $800000-$801fff (SUB CPU, not main) -> word $400000-$400fff
    // Decode fix 2026-08-19: all four of these constants were computed under
    // a wrong assumption that main_cpu_a's slice arithmetic divides by an
    // extra factor of 2 relative to the real CPU address bits. Confirmed
    // wrong empirically -- a live Verilator tap showed main_scn_ram_cs=0 for
    // a real self-test write to byte $c06000 while main_cpu_a[23:15] read
    // 0x180 live, not the 0x0C0 the old constant required. Recomputed all
    // four directly from real CPU address bits (main_cpu_a[N] == real
    // address bit AN, standard positional weighting, no re-shift) -- see
    // hw-bringup-discipline skill prime directive #8 (strange-behavior ->
    // three-theories) for how this was tracked down from the "$7ca" stall.
    // 21-bit compare, not 22: same class of bug as scn/spr above -- PCR's
    // addr_sel port is main_cpu_a[2:1] (both bits) selecting a word offset
    // 0-3 within the $a00000-$a00007 window. A compare down to bit 2 forces
    // A2=0 for any match, so addr_sel could only ever read 0 or 1, never
    // 2 or 3. Stop the compare at bit 3, leaving A2:A1 fully free.
    wire main_pcr_cs     = ~main_as_n && (main_cpu_a[23:3]  == 21'h140000);
    // 8-bit compare, not 9: TC0100SCN's ram_addr port reuses main_cpu_a[15:1]
    // directly as its 15-bit word index (0-0x7FFF, the RAM's full declared
    // depth) -- a 9-bit CS compare down to bit 15 forces A15=0 for any match,
    // which conflicts with ram_addr's own MSB being that same bit, silently
    // restricting the chip-select to only the lower half ($c00000-$c07fff)
    // of the intended 64KB range and excluding $c08000-$c0ffff entirely
    // (exactly where the self-test's later RAM checks write).
    wire main_scn_ram_cs = ~main_as_n && (main_cpu_a[23:16] == 8'b11000000);
    // 20-bit compare, not 21: same class of bug -- ctrl_addr is
    // main_cpu_a[3:1] (3 bits, byte range $c20000-$c2000f = 8 words). A
    // compare down to bit 3 forces A3=0, colliding with ctrl_addr's own
    // top bit. Stop the compare at bit 4, leaving A3:A1 fully free.
    wire main_scn_ctrl_cs= ~main_as_n && (main_cpu_a[23:4]  == 20'hc2000);
    // 13-bit compare, not 14: same class of bug as main_scn_ram_cs above --
    // chasehq_sprites.sv's spr_addr port is main_cpu_a[11:1] (11 bits) for a
    // 1024-word (SPR_WORDS) RAM needing only 10 free address bits (A10:A1).
    // A compare down to bit 10 forces A10=0 for any match, colliding with
    // spr_addr's own bit 9 (=main_cpu_a[10]) and quartering the reachable
    // range. Stop the compare at bit 11 instead, leaving A10:A1 fully free.
    wire main_spr_cs     = ~main_as_n && (main_cpu_a[23:11] == 13'b1101000000000);
    // TC0150ROD, byte $800000-$801FFF. MAME chasehq_cpub_map (taito_z.cpp:1644).
    // Was 12'h400 compared over bits 23:12 -- two bugs at once: the constant
    // decoded $400000 instead of $800000, and bit 12 was double-used (the CS
    // compare's LSB AND the MSB of the chip's own addr port sub_cpu_a[12:1]),
    // which would have pinned half the road RAM unreachable even with the
    // right base. 8KB region = 4096 words = addr[12:1], so the compare stops
    // at bit 13.
    wire sub_rod_cs       = ~sub_as_n  && (sub_cpu_a[23:13]  == 11'h400);

    // ---- motor CPU stub, byte $E00000-$E003FF -----------------------------
    // chasehq_map in taito_z.cpp maps this to chasehq_motor_r/w, and
    // chasehq_motor_r answers 0x55 for word offset 0x101 (byte $E00202) as
    // "motor cpu status". Leaving the region undecoded returned $FFFF, the
    // boot code treated the motor board as dead and jumped to the infinite
    // trap at $3FC80 (CLR.W $3FEA6 / MOVE.W $3FEA6,D0 / BPL back -- and
    // $3FEA6 is ROM containing 0x0000, so it can never exit). That is exactly
    // what the hardware showed once the service-mode DIP was turned off:
    // black screen, PC parked at 03FC80, CTL never written (2026-08-20).
    //
    // main_cpu_a is a word address, so [23:10] leaves the low 9 bits free and
    // selects exactly the 512 words of the region; [9:1] is MAME's offs_t.
    wire main_motor_cs = ~main_as_n && (main_cpu_a[23:10] == 14'h3800);
    // Offset 0 is "motor status ??" and MAME returns a random byte, so the
    // game clearly does not depend on any particular value; a free-running
    // counter keeps it from looking stuck without inventing behaviour.
    logic [7:0] motor_tick;
    always_ff @(posedge clk_sys) motor_tick <= reset ? 8'd0 : motor_tick + 8'd1;
    wire [15:0] main_motor_dout =
        (main_cpu_a[9:1] == 9'h101) ? 16'h0055 :
        (main_cpu_a[9:1] == 9'h000) ? {8'h00, motor_tick} : 16'h0000;

    // TC0140SYT (68k side), from the real chasehq_map in taito_z.cpp
    // (fetched fresh 2026-08-19, not assumed from taito_syt_ym2610_sound.sv's
    // own header comment): byte $820001 = master_port_w (write-only, low
    // byte lane), byte $820003 = master_comm_r/w (low byte lane). Word
    // addresses: $410000 (port), $410001 (comm); cpu_a omits A0.
    // TC0140SYT sound comm. MAME chasehq_map (taito_z.cpp:1629-1630):
    //     map(0x820001,0x820001).w(...master_port_w)
    //     map(0x820003,0x820003).rw(...master_comm_r, master_comm_w)
    // Byte $820000 -> word $410000 -> drop bit1 -> compare const 22'h208000.
    // Was 22'h108000 (byte $420000/$420002) -- that is bshark_map's SYT
    // address (taito_z.cpp:1723), not chasehq's. Same "wrong game's block in
    // a multi-driver file" trap as the earlier button-mapping bug. Sub CPU
    // now boots correctly (2026-08-20 sub-work-RAM fix) but main never once
    // touched SYT (dbg_region bit8 stayed 0) because this decode pointed at
    // an address the game never writes.
    wire main_syt_cs      = ~main_as_n && (main_cpu_a[23:2] == 22'h208000) && ~main_lds_n;
    wire main_syt_port_cs = main_syt_cs && !main_cpu_a[1];
    wire main_syt_comm_cs = main_syt_cs && main_cpu_a[1];

    logic [15:0] pcr_dout, scn_ram_dout, scn_ctrl_dout, spr_dout, rod_dout;
    logic [7:0]  syt_master_dout;

    wire [14:0] main_work_addr = main_work_a ? (main_cpu_a - 23'h080000) :
                                  (main_cpu_a - 23'h086000 + 15'h4000);
    // Registered ROM/work-RAM reads, not combinational `assign ... = arr[i]`.
    // Real Cyclone V block RAM (M10K) is synchronous-read only -- an async
    // read from a 512KB array (main_rom) can't be inferred as BRAM at all,
    // so Quartus falls back to trying to build it from discrete logic,
    // which for an array this size is a multi-gigabyte netlist that never
    // finishes elaborating. This is what the first real Quartus hang after
    // fixing the PLL/antivirus issues traced back to (confirmed via: no
    // RAM-inference summary ever appeared in the log, consistent with the
    // tool getting stuck building the netlist rather than cleanly
    // reporting an outcome -- see codex_changes.md 2026-08-20). Pairs with
    // DTACK_DELAY=1 at the top-level instantiation, which was already
    // built for exactly this purpose and simply left disabled.
    logic [15:0] main_rom_dout_r, main_work_dout_r;
    logic [15:0] main_flag_dout_r;
    logic        main_rom_valid, sub_rom_valid;
    // One block per byte lane, each doing its own optional write then read.
    always @(posedge clk_sys) begin
        if (reset)
            main_flag_dout_r <= 16'h0000;
        else if (main_flag_cs && !main_rw) begin
            // The boot ROM accesses this odd byte as a status latch.  On the
            // board its bit-7 write is observed by the word-wide polling
            // read as status bit 15 (the ROM branches on N/BPL).  Preserve
            // the low byte for ordinary readback, but mirror its bit 7 into
            // the polled status bit.
            if (!main_lds_n) begin
                main_flag_dout_r[7:0] <= main_cpu_dout_i[7:0];
                main_flag_dout_r[15]  <= main_cpu_dout_i[7];
            end
            if (!main_uds_n) main_flag_dout_r[15:8] <= main_cpu_dout_i[15:8];
        end
    end
    wire [14:0] hs_wram_addr;
    wire [7:0] hs_wram_wdata;
    wire hs_wram_wr_hi, hs_wram_wr_lo;
    wire hs_grant = !main_work_cs;
    wire [14:0] main_work_port_addr = hs_grant ? hs_wram_addr : main_work_addr;
    wire main_work_we_hi = hs_grant ? hs_wram_wr_hi : (main_work_cs && !main_rw && !main_uds_n);
    wire main_work_we_lo = hs_grant ? hs_wram_wr_lo : (main_work_cs && !main_rw && !main_lds_n);
    wire [7:0] main_work_d_hi = hs_grant ? hs_wram_wdata : main_cpu_dout_i[15:8];
    wire [7:0] main_work_d_lo = hs_grant ? hs_wram_wdata : main_cpu_dout_i[7:0];
    chq_b02_main_work_ram u_main_work_ram(
        .clk(clk_sys), .addr(main_work_port_addr),
        .we_hi(main_work_we_hi), .we_lo(main_work_we_lo),
        .d_hi(main_work_d_hi), .d_lo(main_work_d_lo),
        .dout(main_work_dout_r)
    );

    chasehq_hiscore #(.WORK_RAM_BASE(24'h100000), .B0_BASE(24'h101760),
        .B0_LEN(160), .B0_FIRST(8'h20), .B0_LAST(8'h24)) u_hiscore (
        .clk(clk_sys), .reset(reset), .save_req(hs_save_req), .cold_invalidate(pocket_cold_reset),
        .ioctl_download(ioctl_download), .ioctl_upload(trace_upload), .ioctl_wr(ioctl_wr),
        .ioctl_addr(trace_addr), .ioctl_dout(ioctl_dout), .ioctl_index(ioctl_index),
        .ioctl_din(hs_din), .ioctl_upload_req(hs_upload_req),
        .wram_grant(hs_grant), .wram_addr(hs_wram_addr), .wram_wdata(hs_wram_wdata),
        .wram_wr_hi(hs_wram_wr_hi), .wram_wr_lo(hs_wram_wr_lo),
        .wram_rdata(main_work_dout_r), .busy_save(hs_busy_save),
        .save_done(hs_save_done), .save_refused(hs_save_refused), .restored(hs_restored)
    );
    assign main_cpu_din = main_flag_cs ? main_flag_dout_r :
                          main_rom_cs ? main_rom_dout_r :
                          main_work_cs ? main_work_dout_r :
                          share_a_cs ? share_a_dout :
                          ctrl_cs ? debug_ctrl :
                          main_ioc_cs ? {8'hff, main_ioc_read_byte} :
                          main_pcr_cs ? pcr_dout :
                          main_scn_ram_cs ? scn_ram_dout :
                          main_scn_ctrl_cs ? scn_ctrl_dout :
                          main_spr_cs ? spr_dout :
                          main_syt_comm_cs ? {8'hff, syt_master_dout} :
                          main_motor_cs ? main_motor_dout : 16'hffff;
    logic [15:0] sub_rom_dout_r;
    // Byte lanes in separate arrays and a registered read, exactly the shape
    // main_work/x1_001 use -- Quartus will not infer a 16-bit RAM with
    // byte-enabled writes, and an async read cannot be a BRAM at all.
    (* ramstyle = "no_rw_check" *) logic [7:0] sub_work_lo [0:8191];
    (* ramstyle = "no_rw_check" *) logic [7:0] sub_work_hi [0:8191];
    wire [12:0] sub_work_addr = sub_cpu_a[13:1];
    logic [15:0] sub_work_dout_r;
    always @(posedge clk_sys) begin
        if (sub_work_cs && !sub_rw && !sub_lds_n)
            sub_work_lo[sub_work_addr] <= sub_cpu_dout_i[7:0];
        sub_work_dout_r[7:0]  <= sub_work_lo[sub_work_addr];
    end
    always @(posedge clk_sys) begin
        if (sub_work_cs && !sub_rw && !sub_uds_n)
            sub_work_hi[sub_work_addr] <= sub_cpu_dout_i[15:8];
        sub_work_dout_r[15:8] <= sub_work_hi[sub_work_addr];
    end

    assign sub_cpu_din  = sub_rom_cs ? sub_rom_dout_r :
                          sub_work_cs ? sub_work_dout_r :
                          share_b_cs ? share_b_dout :
                          sub_rod_cs ? rod_dout : 16'hffff;
    // Foundation behavior: acknowledge unmapped/peripheral cycles with a
    // zero-wait stub so the real boot ROM can progress to CPU control writes.
    // Device data remains stubbed until SCN/PCR/IOC integration.
    // Pocket release: passive counters removed.
    assign dbg_dtack_max = '0;
    assign dbg_frame_count = '0;
    assign dbg_ioc_last_data = '0;
    assign dbg_ioc_last_sel = '0;
    assign dbg_ioc_port_hist = '0;
    assign dbg_ioc_rd = '0;
    assign dbg_ioc_wr = '0;
    assign dbg_irq_count = '0;
    assign dbg_last_rd = '0;
    assign dbg_last_wr = '0;
    assign dbg_main_max = '0;
    assign dbg_main_pc = '0;
    assign dbg_map_count = '0;
    assign dbg_p1_ack = '0;
    assign dbg_p1_req = '0;
    assign dbg_p2_req = '0;
    assign dbg_p3_req = '0;
    assign dbg_pal_writes = '0;
    assign dbg_region = '0;
    assign dbg_rod_count = '0;
    assign dbg_rv0 = '0;
    assign dbg_rv1 = '0;
    assign dbg_scn_count = '0;
    assign dbg_spr_count = '0;
    assign dbg_sub_fetch = '0;
    assign dbg_sub_lastwr = '0;
    assign dbg_sub_max = '0;
    assign dbg_sub_pc = '0;
    assign dbg_syt_comm = '0;
    assign dbg_syt_port = '0;
    assign dbg_wd_count = '0;

    assign dbg_h   = hcount;
    assign dbg_v   = vcount;
    assign dbg_hb  = video_hblank;
    assign dbg_vb  = video_vblank;
    assign dbg_ce  = pix_phase_sum[16];
    assign dbg_dsa = ioc_dsa;
    assign dbg_dsb = ioc_dsb;
    assign dbg_1p  = ioc_in_1p;
    assign dbg_2p  = ioc_in_2p;
    assign dbg_cn  = ioc_coin_in;
    assign dbg_str = ioc_steer;
    assign dbg_iop = {4'b0, main_ioc_port_sel};

    // Pocket release: passive counters removed.
    assign dbg_dl_addr = '0;

    assign dbg_hcnt = hcount;
    assign dbg_vcnt = vcount;

    logic main_as_seen_d, sub_as_seen_d;
    always_ff @(posedge clk_sys) begin
        main_as_seen_d <= !main_as_n;
        sub_as_seen_d  <= !sub_as_n;
    end
    // ROM cycles are variable-latency now (SDRAM port1), so they hold DTACK
    // off until the arbiter reports the word for THIS bus cycle is ready.
    // Shared-RAM cycles wait for the arbiter's registered completion. The old
    // generic AS-based DTACK acknowledged CPU-B even when u_share suppressed
    // its write, corrupting the game's object-pointer list. Other non-ROM
    // regions keep the previous 1-cycle registered-read timing.
    assign main_dtack_n = main_flag_cs ? (DTACK_DELAY ? ~main_as_seen_d : main_as_n) :
                          main_rom_cs ? ~main_rom_valid :
                          main_share ? ~share_a_dtack :
                          (DTACK_DELAY ? ~main_as_seen_d : main_as_n);
    assign sub_dtack_n  = sub_rom_cs  ? ~sub_rom_valid  :
                          sub_share ? ~share_b_dtack :
                          (DTACK_DELAY ? ~sub_as_seen_d  : sub_as_n);

    // main_rom_cs/sub_rom_cs already include ~as_n, so they double as the
    // "this bus cycle wants a ROM word" level the arbiter expects.
    chasehq_cpu_rom_arb u_cpu_rom_arb (
        .clk(clk_sys), .reset(reset),
        .a_req(main_rom_cs), .a_addr(24'(main_cpu_a[18:1])),
        .a_dout(main_rom_dout_r), .a_valid(main_rom_valid),
        .b_req(sub_rom_cs),  .b_addr(24'h040000 + 24'(sub_cpu_a[16:1])),
        .b_dout(sub_rom_dout_r), .b_valid(sub_rom_valid),
        .sd_addr(sdram_addr1), .sd_req(sdram_req1),
        .sd_ack(sdram_ack1), .sd_dout(sdram_dout1)
    );

    assign share_a_cs = main_share;
    assign share_b_cs = sub_share;
    assign share_a_we = share_a_cs && !main_rw;
    assign share_b_we = share_b_cs && !sub_rw;
    assign share_a_ds = {~main_uds_n, ~main_lds_n};
    assign share_b_ds = {~sub_uds_n, ~sub_lds_n};
    assign share_a_addr = main_cpu_a[13:1];
    assign share_b_addr = sub_cpu_a[13:1];
    assign ctrl_cs = main_ctrl;
    assign ctrl_we = ctrl_cs && !main_rw;

    // No synchronous full-array clear here: real block RAM has no per-bit
    // reset, so a `for` loop clearing all 24576 words in one cycle is a
    // sim-only idiom that Quartus's synthesis elaborator outright refuses
    // ("loop must terminate within 5000 iterations", first real error hit
    // building the RBF). Scratch work RAM the CPU writes before it ever
    // reads is fine to power up uninitialized, same as every other RAM
    // array in this file (main_rom, spr_rom, etc.) already assumes.
    always_ff @(posedge clk_sys) begin
        if (main_work_cs && !main_rw) begin
        end
    end

    // Chase H.Q. uses the same level-4 vblank IRQ for both 68000s.  MAME's
    // chasehq(machine_config) wires irq4_line_hold to maincpu and subcpu.
    // Level 7 enters the ROM's diagnostic wait loop at $03fc80.
    wire [9:0] main_micro_addr, sub_micro_addr;
    wire [8:0] main_nano_addr, sub_nano_addr;
    wire [16:0] main_micro_data, sub_micro_data;
    wire [67:0] main_nano_data, sub_nano_data;
    pocket_shared_fx68k_ucode u_shared_ucode(
        .clk(clk_sys),
        .a_micro_addr(main_micro_addr), .b_micro_addr(sub_micro_addr),
        .a_nano_addr(main_nano_addr), .b_nano_addr(sub_nano_addr),
        .a_micro_data(main_micro_data), .b_micro_data(sub_micro_data),
        .a_nano_data(main_nano_data), .b_nano_data(sub_nano_data)
    );
    chasehq_cpu68k #(.CEN_DIV(CPU_CEN_DIV), .IRQ_LEVEL(4), .POCKET_SHARED_UCODE(1'b1)) u_main (
        .clk_sys(clk_sys), .reset(reset), .pause(pause),
        .irq4_pulse(irq4_pulse), .irq4_pending(main_irq_pending),
        .cpu_a(main_cpu_a), .cpu_din(main_cpu_din), .cpu_dout(main_cpu_dout_i),
        .cpu_as_n(main_as_n), .cpu_rw(main_rw), .cpu_uds_n(main_uds_n),
        .cpu_lds_n(main_lds_n), .cpu_dtack_n(main_dtack_n),
        .pocket_micro_addr(main_micro_addr), .pocket_nano_addr(main_nano_addr),
        .pocket_micro_data(main_micro_data), .pocket_nano_data(main_nano_data)
    );
    chasehq_cpu68k #(.CEN_DIV(CPU_CEN_DIV), .IRQ_LEVEL(4), .POCKET_SHARED_UCODE(1'b1)) u_sub (
        .clk_sys(clk_sys), .reset(reset | ~sub_reset_n), .pause(pause | ~sub_halt_n),
        .irq4_pulse(irq4_pulse), .irq4_pending(sub_irq_pending),
        .cpu_a(sub_cpu_a), .cpu_din(sub_cpu_din), .cpu_dout(sub_cpu_dout_i),
        .cpu_as_n(sub_as_n), .cpu_rw(sub_rw), .cpu_uds_n(sub_uds_n),
        .cpu_lds_n(sub_lds_n), .cpu_dtack_n(sub_dtack_n),
        .pocket_micro_addr(sub_micro_addr), .pocket_nano_addr(sub_nano_addr),
        .pocket_micro_data(sub_micro_data), .pocket_nano_data(sub_nano_data)
    );

    chasehq_share u_share (
        .clk(clk_sys), .reset(reset),
        .a_cs(share_a_cs), .a_we(share_a_we), .a_ds(share_a_ds),
        .a_addr(share_a_addr), .a_din(main_cpu_dout_i), .a_dout(share_a_dout),
        .a_dtack(share_a_dtack), .b_cs(share_b_cs), .b_we(share_b_we),
        .b_ds(share_b_ds), .b_addr(share_b_addr), .b_din(sub_cpu_dout_i),
        .b_dout(share_b_dout), .b_dtack(share_b_dtack), .ctrl_cs(ctrl_cs),
        .ctrl_we(ctrl_we), .ctrl_ds(share_a_ds), .ctrl_din(main_cpu_dout_i), .ctrl_dout(debug_ctrl),
        .sub_reset_n(sub_reset_n), .sub_halt_n(sub_halt_n)
    );

    // Video timing: matches the H_TOTAL=424/V_TOTAL=262/H_VISIBLE=320/
    // V_FIRST=16/V_VISIBLE=240 convention already established across every
    // video-chip testbench this session (chasehq_sprites_tb.sv,
    // tb_tc0150rod.sv, tb_tc0100scn.sv), reusing the hcount/vcount counters
    // already driving irq4_pulse above.
    // Sync pulse placement within the blanking interval is a placeholder
    // split of the existing H_TOTAL=424/V_TOTAL=262 counters (this session
    // established those against every video chip's own testbench, but
    // never against a real PCB timing doc/scope trace) -- needs real
    // verification once hardware bring-up starts, not treated as final.
    assign video_hblank_o = video_hblank;
    assign video_vblank_o = video_vblank;
    assign video_hs = (hcount >= 9'd336) && (hcount < 9'd368);
    assign video_vs = (vcount >= 9'd256) && (vcount < 9'd260);
    always_comb pix_phase_sum = {1'b0, pix_phase} + {1'b0, PIX_INC};
    assign video_ce_pix = pix_phase_sum[16];

    logic [15:0] pcr_pen_out;
    logic [11:0] pcr_pen_addr;
    logic [4:0]  pcr_pen_r, pcr_pen_g, pcr_pen_b;

    tc0110pcr u_pcr (
        .clk(clk_sys), .reset(reset),
        .cs(main_pcr_cs), .we(main_pcr_cs && !main_rw), .addr_sel(main_cpu_a[2:1]),
        .din(main_cpu_dout_i), .dout(pcr_dout),
        .pen_addr(pcr_pen_addr), .pen_r(pcr_pen_r), .pen_g(pcr_pen_g), .pen_b(pcr_pen_b)
    );

    logic [15:0] scn_bg0_pen, scn_bg1_pen;
    logic [9:0]  scn_fg0_pen;
    logic scn_bg0_opq, scn_bg1_opq, scn_fg0_opq;
    logic scn_bg0_dis, scn_bg1_dis, scn_fg0_dis, scn_pri_swap;
    logic [17:0] scn_gfx_addr;
    logic [31:0] scn_gfx_data;
    // TC0100SCN tile gfx: MAME region "tc0100scn", 0x80000 bytes loaded with
    // ROM_LOAD16_WORD_SWAP (the flat-image builder applies the same swap, so
    // these bytes match MAME's region byte-for-byte). Layout is
    // gfx_8x8x4_packed_msb: 8x8 tile, 4bpp, 4 bytes per row, 32 bytes per
    // tile, high nibble of each byte is the left pixel. gfx_addr is already
    // {code[13:0], row[2:0]} == the row index, so the row is simply the
    // 32-bit big-endian word at byte offset gfx_addr*4. Both BG layers share
    // one ROM on real hardware, so gfx_bank does not offset here.
    // SDRAM path (real hardware): dedicated port2, no sharing -- TC0100SCN
    // is the dominant bandwidth consumer (21.6M fetches/500M-clock run vs.
    // sprites' 848), same reasoning as Superman's dedicated gfx port.
    // BASE_WORD = 0x0B0000 (region byte offset) / 2 = word 0x058000.
    chasehq_gfx_adapter #(
        .BASE_WORD(24'h058000), .WORDS(2), .ADDR_WIDTH(18), .DATA_WIDTH(32),
        .BYTE_SWAP(1'b0)
    ) u_scn_gfx_adapter (
        .clk(clk_sys), .reset(reset),
        .gfx_req(scn_gfx_req && !bw_kill[1]), .gfx_bank(1'b0), .gfx_addr(scn_gfx_addr),
        .gfx_data(scn_gfx_data), .gfx_ack(scn_gfx_ack),
        .up_req(sdram_req2), .up_addr(sdram_addr2), .up_len(sdram_len2),
        .up_ack(sdram_ack2), .up_dout(burst2_dout), .up_dout_valid(burst2_dout_valid)
    );

    tc0100scn u_scn (
        .clk(clk_sys), .reset(reset),
        .ram_cs(main_scn_ram_cs), .ram_we(main_scn_ram_cs && !main_rw),
        .ram_ds({~main_uds_n, ~main_lds_n}), .ram_addr(main_cpu_a[15:1]),
        .ram_din(main_cpu_dout_i), .ram_dout(scn_ram_dout),
        .ctrl_cs(main_scn_ctrl_cs), .ctrl_we(main_scn_ctrl_cs && !main_rw),
        .ctrl_addr(main_cpu_a[3:1]), .ctrl_din(main_cpu_dout_i), .ctrl_dout(scn_ctrl_dout),
        // NOTE: gfx_req here is an OUTPUT of tc0100scn. Build 260827.03
        // connected an expression to it (scn_gfx_req && !bw_kill[1]), which
        // severed the driver -- the SCN then never fetched tile graphics and
        // the core lost ALL backgrounds and text (no ROM-check screen, no
        // title). Gate the ADAPTER INPUT only, never a module output.
        .gfx_req(scn_gfx_req), .gfx_bank(scn_gfx_bank), .gfx_addr(scn_gfx_addr),
        .gfx_data(scn_gfx_data), .gfx_ack(scn_gfx_ack),
        .hblank(video_hblank), .vblank(video_vblank), .hcnt(hcount), .vcnt(vcount),
        .bg0_pen(scn_bg0_pen), .bg0_opaque(scn_bg0_opq),
        .bg1_pen(scn_bg1_pen), .bg1_opaque(scn_bg1_opq),
        .fg0_pen(scn_fg0_pen), .fg0_opaque(scn_fg0_opq),
        .bg0_disable(scn_bg0_dis), .bg1_disable(scn_bg1_dis),
        .fg0_disable(scn_fg0_dis), .pri_swap(scn_pri_swap)
    );

    logic [15:0] spr_pen_out;
    logic spr_pri_out, spr_opaque_out, spr_target_out;
    logic [7:0] spr_owner_out;
    logic [7:0] spr_owner_cursor;
    logic [17:0] spr_map_addr, spr_gfx_addr;
    logic [15:0] spr_map_data;
    logic [63:0] spr_gfx_data;
    // Sprite map (STY): MAME region "spritemap", ROM_REGION16_LE +
    // ROM_LOAD16_WORD -> plain little-endian 16-bit words, so word index
    // map_addr maps to byte offset map_addr*2 with the low byte first.
    // SDRAM path (real hardware): sprites/spritemap share port3 with road
    // via chasehq_burst_mux (validated standalone in tb_chasehq_burst_mux.sv
    // before being wired in here -- hw-bringup-discipline sec.2). Word bases:
    // sprites=0x130000/2=0x098000, sprites2=0x3B0000/2=0x1D8000,
    // spritemap=0x5B0000/2=0x2D8000, tc0150rod=0x330000/2=0x198000.
    // Extended from 3 to 5 clients 2026-08-21 to add the ADPCM-A/ADPCM-B
    // SDRAM read path (see u_adpcma_adapter/u_adpcmb_adapter below) -- jt10's
    // adpcma_data/adpcmb_data inputs were previously tied to constant
    // 8'h00 with the address/roe_n outputs left completely unrouted, so
    // every ADPCM channel (continuous engine/siren sounds on this game)
    // played back a fixed silence-coded byte at full unmuted volume
    // (ch_enable=6'b111111), mixed directly under the real FM audio --
    // real hardware's reported "loud pulsing static with faint music
    // underneath" symptom.
    logic [4:0] p3_req, p3_ack, p3_dv;
    logic [24:1] p3_addr [0:4];
    logic [3:0]  p3_len  [0:4];
    logic [15:0] p3_dout_bus;
    assign p3_dout_bus = burst3_dout;

    // 18 bits: the road ROM region is 0x80000 bytes = 0x40000 words and
    // MAME's largest index is (0x3ff<<8)+0xff = 0x3ffff. See the rom_addr
    // comment in tc0150rod.sv.
    logic [17:0] rod_addr;
    logic [63:0] rod_data;   // road now fetches 4 words/burst

    chasehq_gfx_adapter #(
        .BASE_WORD(24'h098000), .BASE_WORD_B(24'h1D8000), .HAS_BANK(1'b1),
        .WORDS(4), .ADDR_WIDTH(18), .DATA_WIDTH(64), .BYTE_SWAP(1'b0),
        // SERIALIZE is OFF (2026-08-25). It was turned on because "MAME's
        // {code,row} sprite word address is not guaranteed to be SDRAM-row
        // aligned -- four consecutive words can begin at column 510 and cross
        // the 512-word row boundary". That premise was only true because the
        // address was being scaled by 1 instead of 4 (see below). With the
        // correct <<2 scaling every sprite fetch starts at a 4-word-aligned
        // address (BASE_WORD 0x098000 and 0x1D8000 are both multiples of 4),
        // and a 4-word burst from a 4-aligned base can never cross a 512-word
        // row boundary because 4 divides 512. So the row-crossing hazard
        // cannot occur and serializing is pure cost.
        //
        // That cost was severe: SERIALIZE issued FOUR separate single-word
        // SDRAM transactions per tile row, each paying full round-robin
        // arbitration on the shared port-3 mux plus CAS latency, i.e. ~4x the
        // fetch latency and 4x the arbitration pressure. Measured in
        // sim/tb_chasehq_sprites_real.sv with all 76 real sprites of the
        // "GAME OVER" frame, the per-scanline build cost is 5179 of the 6101
        // clk_sys budget at zero fetch latency, and goes OVER budget once
        // per-fetch latency reaches ~40 clocks (7206 clocks, 70 scanlines
        // overrunning) -- which drops scanlines and produces exactly the
        // horizontal-line corruption seen on sprite-heavy screens on hardware,
        // while the sparse two-car STAGE screen stays clean. It also starves
        // the road client (tc0150rod) sharing the same arbiter, matching the
        // missing road and wrong layer ordering reported on 2026-08-25.
        //
        // One 4-word burst replaces those four transactions.
        //
        // ADDR_SCALE_SHIFT is 2, NOT 0 (fixed 2026-08-25). chasehq_sprites
        // builds gfx_addr as {code_r[13:0], row[3:0]} = code*16 + row, which
        // indexes 64-BIT TILE ROWS -- it is not an SDRAM word address, despite
        // what the adapter's own "already present a word address" comment
        // claimed. SDRAM is addressed in 16-bit words and a 16x16 4bpp sprite
        // tile is 128 bytes = 64 SDRAM words, so one tile row is 4 SDRAM words
        // and the correct base is 4*(code*16+row) = gfx_addr << 2.
        //
        // With shift 0 every sprite tile row was fetched from 1/4 of its real
        // offset, so sprites drew at the right position/size/palette (all of
        // which come from spriteram, which was fine) but with pixel content
        // read from the wrong place -- and because adjacent output rows then
        // landed 1 SDRAM word apart instead of 4, their data overlapped into
        // horizontal streaks. That is exactly the shredded-sprite corruption
        // photographed on hardware on 2026-08-25.
        //
        // Proven in sim/tb_chasehq_sprites_real.sv, which models this exact
        // address scaling and replays the real captured "GAME OVER" spriteram
        // against the real sprite ROM, diffed against MAME's own frame:
        //   ADDR_SHIFT=0: 8960 opaque px,  472 match vs MAME  ( 5.3%) - garbage
        //   ADDR_SHIFT=2: 3586 opaque px, 2246 match vs MAME  (62.6%) - the car
        .SERIALIZE(1'b0), .ADDR_SCALE_SHIFT(2)
    ) u_spr_gfx_adapter (
        .clk(clk_sys), .reset(reset),
        .gfx_req(spr_gfx_req), .gfx_bank(spr_gfx_bank), .gfx_addr(spr_gfx_addr),
        .gfx_data(spr_gfx_data), .gfx_ack(spr_gfx_ack),
        .up_req(p3_req[0]), .up_addr(p3_addr[0]), .up_len(p3_len[0]),
        .up_ack(p3_ack[0]), .up_dout(p3_dout_bus), .up_dout_valid(p3_dv[0])
    );
    chasehq_gfx_adapter #(
        // WORDS 1 -> 4 (2026-08-27). The road was the worst bus citizen in
        // the core: 24099 fetches/frame at 16 bits each, vs backgrounds 11079
        // at 32 and sprites 10872 at 64 -- about a third of all traffic, most
        // of it fixed per-transaction overhead. bazset confirmed on hardware
        // that switching Road Fetch off cures the sound crackling outright.
        // Access is strictly sequential so a 4-word burst wastes nothing.
        .BASE_WORD(24'h198000), .WORDS(4), .ADDR_WIDTH(18), .DATA_WIDTH(64),
        .BYTE_SWAP(1'b1)
    ) u_rod_adapter (
        .clk(clk_sys), .reset(reset),
        .gfx_req(rod_req && !bw_kill[0]), .gfx_bank(1'b0), .gfx_addr(rod_addr),
        .gfx_data(rod_data), .gfx_ack(rod_ack),
        .up_req(p3_req[1]), .up_addr(p3_addr[1]), .up_len(p3_len[1]),
        .up_ack(p3_ack[1]), .up_dout(p3_dout_bus), .up_dout_valid(p3_dv[1])
    );
    // SPRITEMAP MOVED TO SDRAM PORT 0 (2026-08-27) -- see u_spr_map_p0 above.
    // It used to live here as port-3 client 2, queued behind sprite gfx, road
    // and both ADPCM channels. That queueing (~10 clk) is what starved the
    // graphics prefetch. Slot 2 is tied off rather than reindexing the mux,
    // so sprite gfx stays client 0 and road stays client 1.
    assign p3_req[2]  = 1'b0;
    assign p3_addr[2] = '0;
    assign p3_len[2]  = 4'd1;

    // ---- ADPCM-A / ADPCM-B SDRAM bridge --------------------------------
    // jt10's ROM interface is a real-memory-chip style level protocol
    // (address bus + active-low output-enable, data expected stable while
    // roe_n is low), not the request/ack pulse protocol chasehq_gfx_adapter
    // expects. cen_ym gates the whole ADPCM engine at ~666kHz (8MHz/12,
    // see jt10_adpcm_cnt.v), so address changes are ~144 clk_sys cycles
    // apart at 96MHz -- comfortably enough time for a full SDRAM round
    // trip. Bridge: detect an address change while roe_n is asserted,
    // pulse one gfx_req fetch through the existing adapter/mux/SDRAM path,
    // and hold the last fetched byte stable (real-ROM-chip behavior) until
    // the next address change. ADPCM-A/B ROMs are flat (non-interleaved)
    // in the MRA, same convention as main/sub/scn/sprites per
    // chasehq_gfx_adapter.sv's header comment: word i = {byte[2i],byte[2i+1]}
    // (big-endian, BYTE_SWAP=0) -- byte_addr[0]=0 selects the high half.
    wire [19:0] adpcma_addr;
    wire [4:0]  adpcma_bank;   // 5 bits: jt12_top drives 5, see jt10.v note
    wire        adpcma_roe_n;
    wire [7:0]  adpcma_data;
    wire [23:0] adpcmb_addr;
    wire        adpcmb_roe_n;
    wire [7:0]  adpcmb_data;
    // 2026-08-21: replaced a one-cycle-delayed edge-detector (adpcma_addr_d)
    // with a "last address actually fetched" latch. The edge-detector had a
    // real race: adpcma_addr_d free-ran every cycle, so the change-detect
    // condition only fired while !pending -- any address change that
    // happened WHILE a fetch was already in flight (waiting on the SDRAM
    // round trip) was silently dropped and never re-checked. At normal
    // ADPCM playback rate the ~144-clk_sys gap between address changes
    // hides this, but jt10's ADPCM address advances faster at higher
    // pitch/frequency register settings (real engine-pitch-on-acceleration
    // behavior) -- confirmed hardware symptom: "pops went faster when
    // accelerating/using turbo" is exactly what falling behind under a
    // higher address-change rate would sound like. Fix: after each fetch
    // completes (or when idle), compare the CURRENT adpcma_addr against
    // the address actually fetched last time, not a fixed delayed
    // snapshot -- this naturally catches up to the latest address instead
    // of getting stuck on a dropped intermediate one.
    // adpcma_bank folded in here too (24-bit: {bank[3:0],addr[19:0]}) so the
    // "address we're fetching" and "address whose byte we mux back" can
    // never disagree with each other or with what the adapter itself
    // latched -- chasehq_gfx_adapter captures gfx_addr once, on gfx_req's
    // rising edge, and cannot be redirected mid-fetch (checked its FSM:
    // A_IDLE: if (gfx_req && !req_r) up_addr <= ... + gfx_addr), so gfx_addr
    // must be a value that is guaranteed stable for that one cycle -- a
    // registered latch, not the live/possibly-just-changed chip output.
    logic [23:0] adpcma_addr_latched;
    logic [23:0] adpcmb_addr_latched;
    logic        adpcma_pending, adpcmb_pending;
    logic [15:0] adpcma_word, adpcmb_word;
    logic        adpcma_gfx_ack, adpcmb_gfx_ack;
    // Tagged single-word sample cache, ported from Superman's proven
    // superman_sound.sv ADPCM path (2026-08-25). See the long comment at the
    // always_ff below for why the previous registered-handshake version could
    // not work.
    logic [23:1] pcm_tag_a, pcm_tag_b;
    logic        pcm_valid_a, pcm_valid_b;
    logic [15:0] pcm_line_a, pcm_line_b;
    logic        pcm_busy_a, pcm_busy_b;
    // Explicitly take only bank[3:0]: the ADPCM-A region in the MRA is 1.5MB,
    // so the real address never needs more than bit 20 ({bank[0],addr[19:0]}).
    // Slicing here is deliberate and documented rather than the silent
    // port-width truncation that used to happen inside jt10.v.
    wire [23:0] adpcma_addr_full = {adpcma_bank[3:0], adpcma_addr};
    wire [23:0] adpcmb_addr_full = {adpcmb_addr};

    // ------------------------------------------------------------------
    // ADPCM sample delivery -- tagged single-word cache with a COMBINATIONAL
    // byte select, ported from Superman's working superman_sound.sv.
    //
    // BUG THIS FIXES (2026-08-25): jt10 does not use a request/acknowledge
    // handshake for sample data. jt10_adpcm_drvA.v:67 is
    //     always @(posedge clk) if (cen) data <= !nibble_sel ? datain[7:4]
    //                                                       : datain[3:0];
    // i.e. `datain` is sampled on EVERY cen edge and must be continuously
    // valid for whatever address the chip is presenting right now, exactly
    // like the real mask ROM wired to the real YM2610's pins. roe_n is just
    // an output-enable strobe, not a "data is ready" ack.
    //
    // The previous code drove adpcma_data from a register updated only when
    // an SDRAM fetch acknowledged, with no check that the byte it held
    // belonged to the address currently on adpcma_addr. Between the roe_n
    // strobe and the SDRAM round trip completing (arbitration behind three
    // video clients on the shared port-3 mux, plus CAS latency) jt10 was fed
    // the byte for a PREVIOUS address. ADPCM is differential -- every nibble
    // updates a running predictor -- so wrong bytes do not just misplay one
    // sample, they corrupt the decode state and collapse the channel into
    // noise/silence. FM music is synthesised internally and needs no ROM, so
    // it was completely unaffected: exactly the "music works, effects don't"
    // symptom reported from hardware.
    //
    // The cache works because ADPCM reads are sequential: one 16-bit SDRAM
    // word holds two consecutive sample bytes, so every second byte is a hit
    // and needs no fetch at all, and the byte select tracks the live address
    // combinationally rather than being frozen at fetch time.
    // ------------------------------------------------------------------
    wire [23:1] pcm_word_a = adpcma_addr_full[23:1];
    wire [23:1] pcm_word_b = adpcmb_addr_full[23:1];
    wire        pcm_hit_a  = pcm_valid_a && (pcm_tag_a == pcm_word_a);
    wire        pcm_hit_b  = pcm_valid_b && (pcm_tag_b == pcm_word_b);

    always_ff @(posedge clk_sys) begin
        if (reset) begin
            adpcma_pending <= 1'b0; adpcmb_pending <= 1'b0;
            pcm_valid_a    <= 1'b0; pcm_valid_b    <= 1'b0;
            pcm_busy_a     <= 1'b0; pcm_busy_b     <= 1'b0;
        end else begin
            if (adpcma_gfx_ack) begin
                pcm_line_a     <= adpcma_word;
                pcm_valid_a    <= 1'b1;
                pcm_busy_a     <= 1'b0;
                adpcma_pending <= 1'b0;
            end else if (!pcm_busy_a && !adpcma_roe_n && !pcm_hit_a) begin
                adpcma_addr_latched <= adpcma_addr_full;
                pcm_tag_a           <= pcm_word_a;
                pcm_valid_a         <= 1'b0;
                pcm_busy_a          <= 1'b1;
                adpcma_pending      <= 1'b1;
            end

            if (adpcmb_gfx_ack) begin
                pcm_line_b     <= adpcmb_word;
                pcm_valid_b    <= 1'b1;
                pcm_busy_b     <= 1'b0;
                adpcmb_pending <= 1'b0;
            end else if (!pcm_busy_b && !adpcmb_roe_n && !pcm_hit_b) begin
                adpcmb_addr_latched <= adpcmb_addr_full;
                pcm_tag_b           <= pcm_word_b;
                pcm_valid_b         <= 1'b0;
                pcm_busy_b          <= 1'b1;
                adpcmb_pending      <= 1'b1;
            end
        end
    end

    // Even byte in the HIGH lane -- the ioctl downloader packs
    // {byte[2i], byte[2i+1]}, same convention as every other region.
    assign adpcma_data = adpcma_addr_full[0] ? pcm_line_a[7:0] : pcm_line_a[15:8];
    assign adpcmb_data = adpcmb_addr_full[0] ? pcm_line_b[7:0] : pcm_line_b[15:8];

    // 0x630000/2 = 0x318000 (ADPCM-A base word), 0x7B0000/2 = 0x3D8000 (ADPCM-B).
    //
    // 2026-08-21: jt10's adpcma_bank[3:0] is a real hardware address
    // EXTENSION (real chip addr = {bank[3:0],addr[19:0]}, 24-bit total,
    // 16 banks x 1MB each -- see jt10.v comment "real hardware has 10 pins
    // multiplexed through RMPX pin"), NOT a 2nd-ROM-chip selector like
    // chasehq_gfx_adapter's own HAS_BANK/BASE_WORD_B mechanic (that's built
    // for sprites' separate high/low ROM pair). Previously gfx_bank was
    // tied to constant 0 and ADDR_WIDTH=19 only covered adpcma_addr[19:1]
    // (bank 0's 1MB window) -- silently unreachable for any sample beyond
    // the first 1MB, even though the MRA's ADPCM-A region is 1.5MB. Fixed
    // by folding the real bank bits into the word address directly.
    chasehq_gfx_adapter #(
        .BASE_WORD(24'h318000), .WORDS(1), .ADDR_WIDTH(23), .DATA_WIDTH(16),
        .BYTE_SWAP(1'b0)
    ) u_adpcma_adapter (
        .clk(clk_sys), .reset(reset),
        .gfx_req(adpcma_pending), .gfx_bank(1'b0),
        .gfx_addr(adpcma_addr_latched[23:1]),
        .gfx_data(adpcma_word), .gfx_ack(adpcma_gfx_ack),
        .up_req(p3_req[3]), .up_addr(p3_addr[3]), .up_len(p3_len[3]),
        .up_ack(p3_ack[3]), .up_dout(p3_dout_bus), .up_dout_valid(p3_dv[3])
    );
    chasehq_gfx_adapter #(
        .BASE_WORD(24'h3D8000), .WORDS(1), .ADDR_WIDTH(23), .DATA_WIDTH(16),
        .BYTE_SWAP(1'b0)
    ) u_adpcmb_adapter (
        .clk(clk_sys), .reset(reset),
        .gfx_req(adpcmb_pending), .gfx_bank(1'b0), .gfx_addr(adpcmb_addr_latched[23:1]),
        .gfx_data(adpcmb_word), .gfx_ack(adpcmb_gfx_ack),
        .up_req(p3_req[4]), .up_addr(p3_addr[4]), .up_len(p3_len[4]),
        .up_ack(p3_ack[4]), .up_dout(p3_dout_bus), .up_dout_valid(p3_dv[4])
    );

    chasehq_burst_mux #(.N(5), .PRIORITY_MASK(5'b11000)) u_p3_mux (
        .clk(clk_sys), .reset(reset),
        .up_req(p3_req), .up_addr(p3_addr), .up_len(p3_len), .up_ack(p3_ack),
        .up_dout(), .up_dout_valid(p3_dv),
        .sd_raddr(sdram_addr3), .sd_rlen(sdram_len3),
        .sd_rreq(sdram_req3), .sd_rack(sdram_ack3),
        .burst_dout(burst3_dout), .burst_dout_valid(burst3_dout_valid)
    );

    // Passive flight-recorder mixer taps.  They are derived from the same
    // pixel/owner signals used by the normal mixer and do not feed it back.
    wire trace_mix_accept = video_ce_pix && spr_opaque_out &&
                            !mix_spr_blocked && !layer_kill[4];
    wire trace_mix_block  = video_ce_pix && spr_opaque_out &&
                            (mix_spr_blocked || layer_kill[4]);

    chasehq_sprites u_sprites (
        .clk(clk_sys), .reset(reset),
        .hblank(video_hblank), .vblank(video_vblank), .hcnt(hcount), .vcnt(vcount),
        .dbg_big(spr_dbg_big), .dbg_mid(spr_dbg_mid), .dbg_small(spr_dbg_small),
        .dbg_over(spr_dbg_over), .dbg_chunks(spr_dbg_chunks),
        .dbg_builds(spr_dbg_builds),
        .dbg_mapff(spr_dbg_mapff), .dbg_bank0(spr_dbg_bank0),
        .dbg_race(spr_dbg_race), .dbg_wract(spr_dbg_wract),
        .dbg_bstop(spr_dbg_bstop), .dbg_p70(spr_dbg_p70),
        .dbg_target(spr_dbg_target), .dbg_target_hide(spr_dbg_target_hide),
        .dbg_tgt_state(spr_dbg_tgt_state), .dbg_tgt_tile(spr_dbg_tgt_tile),
        .dbg_tgt_xy(spr_dbg_tgt_xy), .dbg_tgt_gen(spr_dbg_tgt_gen),
        .dbg_tgt_wr(spr_dbg_tgt_wr),
        .dbg_sw(spr_dbg_sw),
        .dbg_sat_stall(spr_sat_stall), .dbg_sat_wline(spr_sat_wline),
        .dbg_sat_chunk(spr_sat_chunk), .dbg_sat_map(spr_sat_map),
        .dbg_sat_pfhit(spr_sat_pfhit),
        .dbg_wr(spr_dbg_wr), .dbg_skips(spr_dbg_skips),
        .dbg_collide(spr_dbg_collide), .dbg_minahead(spr_dbg_minahead),
        .spr_cs(main_spr_cs), .spr_we(main_spr_cs && !main_rw),
        .spr_ds({~main_uds_n, ~main_lds_n}), .spr_addr(main_cpu_a[10:1]),
        .spr_din(main_cpu_dout_i), .spr_dout(spr_dout),
        // Physical IC66 lookup is loaded from the appended MRA region while
        // the core is held in download reset. The normal-direction 16KB half
        // is enough because vertical flip mirrors the resolved source row.
        .zoom_dl_wr(ioctl_wr && rom_dl &&
                    ioctl_addr >= DL_YZOOM_BASE && ioctl_addr < DL_YZOOM_END),
        .zoom_dl_addr(ioctl_addr[13:0]), .zoom_dl_data(ioctl_dout),
        .map_req(spr_map_req), .map_addr(spr_map_addr), .map_data(spr_map_data), .map_ack(spr_map_ack),
        .gfx_req(spr_gfx_req), .gfx_bank(spr_gfx_bank), .gfx_addr(spr_gfx_addr),
        .gfx_data(spr_gfx_data), .gfx_ack(spr_gfx_ack),
        .pix_pen(spr_pen_out), .pix_pri(spr_pri_out), .pix_opaque(spr_opaque_out),
        .pix_target(spr_target_out), .pix_owner(spr_owner_out),
        .dbg_cursor_x(spr_dbg_cursor_x), .dbg_cursor_y(spr_dbg_cursor_y),
        .dbg_owner_cursor(spr_owner_cursor),
        .dbg_auto_target(spr_dbg_auto_target), .dbg_auto_count(spr_dbg_auto_count),
        .trace_save(trace_save), .trace_ce_pix(video_ce_pix),
        .trace_mix_accept(trace_mix_accept), .trace_mix_block(trace_mix_block),
        .trace_busy(), .trace_done(),
        .ioctl_upload(trace_upload), .ioctl_addr(trace_addr),
        .ioctl_index(trace_index), .ioctl_din(trace_din),
        .ioctl_upload_req(trace_upload_req)
    );
    assign spr_dbg_owner_at_cursor = spr_owner_cursor;

    logic [15:0] rod_pen_out;
    logic [2:0] rod_pri_out;
    logic rod_opaque_out;
    // rod_req/rod_addr/rod_data/rod_ack are declared up above, next to
    // u_rod_adapter (moved earlier so the adapter instance -- which needs
    // them -- can textually reference them; SystemVerilog module scope
    // doesn't require declare-before-use, but keeping declaration next to
    // first use avoids relying on that).

    tc0150rod u_rod (
        .clk(clk_sys), .reset(reset),
        .cs(sub_rod_cs), .we(sub_rod_cs && !sub_rw),
        .ds({~sub_uds_n, ~sub_lds_n}), .addr(sub_cpu_a[12:1]),
        .din(sub_cpu_dout_i), .dout(rod_dout),
        .rom_req(rod_req), .rom_addr(rod_addr), .rom_data(rod_data), .rom_ack(rod_ack),
        .hblank(video_hblank), .vblank(video_vblank), .hcnt(hcount), .vcnt(vcount),
        .pix_pen(rod_pen_out), .pix_pri(rod_pri_out), .pix_opaque(rod_opaque_out)
    );

    chasehq_video_mixer u_mixer (
        .bg0_pen(scn_bg0_pen), .bg0_opaque(scn_bg0_opq),
        .bg1_pen(scn_bg1_pen), .bg1_opaque(scn_bg1_opq),
        .fg0_pen(scn_fg0_pen), .fg0_opaque(scn_fg0_opq),
        .pri_swap(scn_pri_swap), .bg0_disable(scn_bg0_dis),
        .bg1_disable(scn_bg1_dis), .fg0_disable(scn_fg0_dis),
        .road_pen(rod_pen_out), .road_pri(rod_pri_out), .road_opaque(rod_opaque_out),
        .spr_pen(spr_pen_out), .spr_pri(spr_pri_out), .spr_opaque(spr_opaque_out),
        .pen_out(pcr_pen_out), .spr_selected(mix_spr_selected),
        .spr_blocked(mix_spr_blocked), .fg0_hit(mix_fg0_hit),
        .layer_kill(layer_kill)
    );

    // Pocket release: passive counters removed.
    assign spr_dbg_tgt_block = '0;
    assign spr_dbg_tgt_mix = '0;

    // Pocket release: passive counters removed.
    assign dbg_fg0hit = '0;
    assign dbg_sprblk = '0;

    logic mix_spr_blocked, mix_fg0_hit, mix_spr_selected;
    assign pcr_pen_addr = pcr_pen_out[11:0];

    // Tunnel colour must come from the selected TC0110PCR palette entry.
    // B02 briefly forced winning sprite bank 0x7f to one red/orange RGB value.
    // Hardware captures showed that this produced a non-uniform patchwork:
    // only final sprite-owned pixels were recoloured while road/SCN pixels kept
    // their programmed palette values. The physical B52-01 proof also shows
    // its PCB-reachable Q3/Q4 colour outputs are always zero, so it does not
    // justify a synthetic final-RGB recolour. Keep the palette path literal.
    assign video_r = pcr_pen_r;
    assign video_g = pcr_pen_g;
    assign video_b = pcr_pen_b;

    tc0040ioc u_ioc (
        .clk(clk_sys), .reset(reset),
        .cs(main_ioc_cs), .we(~main_rw), .addr(main_ioc_addr),
        .din(main_cpu_dout_i[7:0]), .dout(main_ioc_dout),
        .dsa(ioc_dsa), .dsb(ioc_dsb), .in_1p(ioc_in_1p), .in_2p(ioc_in_2p),
        .coin_in(ioc_coin_in), .coin_ctrl(ioc_coin_ctrl),
        .watchdog_kick(ioc_watchdog_kick), .port_sel(main_ioc_port_sel)
    );

    // =========================================================================
    // Sound island: T80 (Z80) + taito_syt_ym2610_sound + jt10 (YM2610)
    // Z80 program ROM is stubbed (no real Chase HQ sound dump in sim/roms
    // yet); everything else (decode, mailbox, YM2610 hookup) is the real
    // path, verified standalone in tb_taito_syt_ym2610_sound.sv (15/15).
    // Clock-enable pattern (free-running divider, gate with pause not reset)
    // matches Gigandes' proven superman_sound.sv wiring -- see
    // codex_changes.md 2026-08-19 for why: gating the divider with reset
    // would hold it at 0 and fire the enable every clk_sys cycle instead of
    // at the intended rate.
    //
    // SIM_NO_SOUND: T80 is VHDL and Verilator has no native VHDL support
    // (see reference-verilator-ghdl-toolchain in memory) -- fast Verilator
    // investigation builds that don't need sound (e.g. the CPU/interrupt
    // trace) define this to skip the whole island rather than pull in a
    // GHDL cosim step for a subsystem the investigation doesn't touch.
    // Default (undefined): full real sound island, used by ModelSim and any
    // real hardware-accuracy build.
    // =========================================================================
`ifdef SIM_NO_SOUND
    assign audio_l = 16'h0000;
    assign audio_r = 16'h0000;
    assign syt_master_dout = 8'h00;
  `ifdef CHQ_SIM_ADPCM_LOAD
    // ===== SYNTHETIC ADPCM BUS LOAD -- MEASUREMENT FIXTURE ONLY ==========
    // THIS IS A BUS-COST MEASUREMENT, NOT PROOF THAT THE REAL GAME PRODUCES
    // THIS TRAFFIC. It answers only: "if both ADPCM channels stream at the
    // documented cadence, what does that cost the sprite engine?"
    //
    // Why it is needed: under SIM_NO_SOUND the YM2610 is absent, so
    // adpcma_roe_n / adpcma_addr are UNDRIVEN and the two ADPCM SDRAM clients
    // generate no traffic -- measured LC_AUDIO A=1 B=1 over 130 frames.
    // Compiling the real sound island in did NOT help: the Z80 has not
    // reached sample playback by frame 130 (LC_AUDIO A=0 B=1), so that run
    // was a null result, not evidence either way.
    //
    // Cadence from the note at the top of the ADPCM bridge: cen_ym gates the
    // engine at ~666 kHz (8 MHz/12), so the address changes every ~144
    // clk_sys at 96 MHz. Walking the address every 144 clocks with roe_n
    // asserted makes the existing bridge issue exactly one fetch per change,
    // which is what the real chip does when streaming.
    //
    // Never synthesised: this whole block is inside `ifdef SIM_NO_SOUND`, and
    // SIM_NO_SOUND is only ever defined by the Verilator build scripts.
    // Gated again behind CHQ_SIM_ADPCM_LOAD so the default sim -- and the
    // verified 8,244 baseline -- is bit-for-bit unaffected when it is off.
    logic [7:0]  adpcm_sim_div = 8'd0;
    logic [19:0] adpcma_sim_addr = 20'd0;
    logic [23:0] adpcmb_sim_addr = 24'd0;
    always_ff @(posedge clk_sys) begin
        if (adpcm_sim_div == 8'd143) begin
            adpcm_sim_div   <= 8'd0;
            adpcma_sim_addr <= adpcma_sim_addr + 20'd1;
            adpcmb_sim_addr <= adpcmb_sim_addr + 24'd1;
        end else begin
            adpcm_sim_div <= adpcm_sim_div + 8'd1;
        end
    end
    assign adpcma_addr  = adpcma_sim_addr;
    assign adpcmb_addr  = adpcmb_sim_addr;
    assign adpcma_bank  = 5'd0;
    assign adpcma_roe_n = 1'b0;   // output-enable asserted = streaming
    assign adpcmb_roe_n = 1'b0;
  `endif
    assign snd_sram_wait=SOUND_SRAM;
    assign sound_sram_load_busy=1'b0; assign sound_sram_raw_busy=1'b0; assign sound_sram_image_complete=!SOUND_SRAM;
    assign sound_sram_fault=SOUND_SRAM;
    assign sound_sram_a=SOUND_SRAM_BASE_WORD; assign sound_sram_dq_out=16'd0;
    assign sound_sram_dq_oe=1'b0; assign sound_sram_oe_n=1'b1; assign sound_sram_we_n=1'b1;
    assign sound_sram_lb_n=1'b1; assign sound_sram_ub_n=1'b1;
`else
    localparam int SND_CEN_DIV = 24; // 96MHz/24 = 4.000MHz, matches board (16MHz/4)
    logic [4:0] snd_div_cnt = 5'd0; // static init, not reset-gated -- see comment above
    always_ff @(posedge clk_sys)
        snd_div_cnt <= (snd_div_cnt == 5'(SND_CEN_DIV-1)) ? 5'd0 : snd_div_cnt + 5'd1;
    wire cen_z80 = (snd_div_cnt == 5'd0);
    wire cen_ym  = ((snd_div_cnt == 5'd0) || (snd_div_cnt == 5'(SND_CEN_DIV/2)));


    logic [15:0] z80_a;
    logic [7:0]  z80_do, z80_di;
    logic        z80_mreq_n, z80_iorq_n, z80_rd_n, z80_wr_n, z80_m1_n;
    logic        z80_nmi_n, z80_int_n, syt_audio_reset_n;
    logic signed [15:0] ym_l, ym_r;   // jt10 raw output, pre-gain
    logic [17:0] snd_rom_addr;
    logic [7:0]  snd_rom_data;
    logic        ym_cs, ym_wr, ym_rd;
    logic [1:0]  ym_addr;
    logic [7:0]  ym_din, ym_dout;
    logic        ym_irq_n;
    logic [7:0]  pan_gain [0:3];
    logic        snd_ram_cs, snd_ram_we;
    logic [12:0] snd_ram_addr;
    logic [7:0]  snd_ram_din, snd_ram_dout;

    // -------------------------------------------------------------------------
    // YM write bridge -- now the REAL working module from Superman
    // (rtl/ym_write_bridge.sv), copied verbatim.
    //
    // 2026-08-21 correction: the previous version here was ported from
    // Gigandes' superman_sound.sv on the assumption it was a proven fix. It
    // is not -- Gigandes' audio does NOT work on hardware (user-confirmed);
    // only Superman's does. Gigandes holds the write asserted for THREE
    // cen_ym periods; Superman clears `pending` on the FIRST cen_ym after
    // the write edge (a single hold period). Holding wr_n across multiple
    // cen_ym sampling points re-presents the same write at several of
    // jt12's own sampling instants, which is not idempotent for the
    // one-shot trigger registers (key-on $28, ADPCM start $00/$10) -- those
    // retrigger, which is exactly the kind of artifact that scales with how
    // many notes/samples are being started.
    //
    // Using Superman's module directly rather than re-deriving it: it is the
    // only version of this logic in the workspace confirmed working on real
    // hardware. Its jt_cs_n is `~(ym_cs || pending)` -- chip select stays
    // live for real Z80 status reads and is also asserted during the write
    // hold, which is the same read-passthrough behaviour Chase HQ needs
    // (taito_syt_ym2610_sound.sv drives both ym_wr and ym_rd off cs_ym).
    // -------------------------------------------------------------------------
    wire [1:0] ym_bridge_addr;
    wire [7:0] ym_bridge_din;
    wire       ym_bridge_cs_n;
    wire       ym_bridge_wr_n;
    wire       ym_write_captured;

    ym_write_bridge u_ym_write_bridge (
        .clk            (clk_sys),
        .reset          (reset),
        .cen_ym         (cen_ym),
        .ym_cs          (ym_cs),
        .z80_wr_n       (z80_wr_n),
        .z80_addr       (ym_addr),
        .z80_data       (ym_din),
        .jt_addr        (ym_bridge_addr),
        .jt_data        (ym_bridge_din),
        .jt_cs_n        (ym_bridge_cs_n),
        .jt_wr_n        (ym_bridge_wr_n),
        .write_captured (ym_write_captured)
    );

    // The downloader fills the 64 KB Z80 program ROM.
    // Registered read, not combinational -- same fix as main_rom/sub_rom
    // (Cyclone V block RAM is synchronous-read only), and matches
    // Superman's already-proven pattern for this exact shared module
    // (superman_sound.sv: `rom_q <= snd_rom[rom_addr];`, WAIT_n left
    // constant). The Z80 runs via a clock-enable at clk_sys/SND_CEN_DIV,
    // so the address is held stable for many clk_sys cycles before the
    // CPU's own gated sampling point -- plenty of margin for a 1-cycle
    // registered read to settle without needing a real wait-state pulse.
    generate if (SOUND_SRAM) begin : g_sound_sram
        p001_sound_rom_route #(.BASE_WORD(SOUND_SRAM_BASE_WORD)) snd_route(
            .clk(clk_sys), .board_rst_n(sound_sram_reset_n), .game_reset(reset),
            .runtime_enable(sound_sram_runtime_enable), .rom_dl, .ioctl_wr, .ioctl_addr, .ioctl_dout,
            .sdram_busy(sdram_ack0 != sdram_req0_r), .load_wait(snd_sram_wait),
            .load_busy(sound_sram_load_busy), .raw_busy(sound_sram_raw_busy), .image_complete(sound_sram_image_complete), .fault(sound_sram_fault),
            .cpu_ce(cen_z80), .z80_req(!z80_mreq_n && !z80_rd_n && !z80_a[15]),
            .rom_addr(snd_rom_addr), .rom_data(snd_rom_data),
            .sram_a(sound_sram_a), .sram_dq_in(sound_sram_dq_in), .sram_dq_out(sound_sram_dq_out),
            .sram_dq_oe(sound_sram_dq_oe), .sram_oe_n(sound_sram_oe_n), .sram_we_n(sound_sram_we_n),
            .sram_lb_n(sound_sram_lb_n), .sram_ub_n(sound_sram_ub_n)
        );
    end else begin : g_sound_bram
        // Preserve baseline ROM declaration/hierarchical preload name in this mode.
        always_ff @(posedge clk_sys) snd_rom_data <= snd_rom[snd_rom_addr[15:0]];
        assign snd_sram_wait=1'b0;
        assign sound_sram_load_busy=1'b0; assign sound_sram_raw_busy=1'b0; assign sound_sram_image_complete=1'b1;
        assign sound_sram_fault=1'b0;
        assign sound_sram_a=SOUND_SRAM_BASE_WORD; assign sound_sram_dq_out=16'd0;
        assign sound_sram_dq_oe=1'b0; assign sound_sram_oe_n=1'b1; assign sound_sram_we_n=1'b1;
        assign sound_sram_lb_n=1'b1; assign sound_sram_ub_n=1'b1;
    end endgenerate

    (* ramstyle = "no_rw_check" *) logic [7:0] snd_ram [0:8191];
    always_ff @(posedge clk_sys) begin
        if (snd_ram_cs && snd_ram_we) snd_ram[snd_ram_addr] <= snd_ram_din;
        snd_ram_dout <= snd_ram[snd_ram_addr];
    end

    // Pocket release: passive counters removed.
    assign dbg_ym_writes = '0;
    assign dbg_z80_fetch = '0;
    assign dbg_z80_pc = '0;

    assign dbg_syt_dout = syt_master_dout;

    T80s u_z80 (
        .RESET_n (~reset && syt_audio_reset_n && (!SOUND_SRAM || (sound_sram_runtime_enable && !rom_dl && sound_sram_image_complete))),
        .CLK     (clk_sys),
        .CEN     (cen_z80),
        .WAIT_n  (1'b1),
        .INT_n   (z80_int_n),
        // 2026-08-21 EXPERIMENT (see codex_changes.md): real schematic
        // sheets 18/20 show Z80 /INT and /NMI tied to ONE wire, 1k pull-up,
        // sourced only from YM2610 /IRQ (pin36) -- no second NMI source
        // visible. tc0140syt.sv's own mailbox-command NMI (z80_nmi_n) may
        // be something real hardware never generates; if so it's firing
        // illegal NMIs mid-YM2610-register-sequence, which would explain
        // pops that scale with command traffic (accel/turbo). Testing by
        // tying NMI to the same source as INT and disabling the SYT NMI
        // path entirely. If commands/music still work and pops go away,
        // real hardware polls the mailbox instead of using NMI -- keep
        // this. If sound goes silent or the Z80 never leaves idle, NMI IS
        // required and the schematic reading needs a second pass (a gate
        // or PAL ORing two sources that wasn't traced). z80_nmi_n (the
        // syt-driven signal) is intentionally left unused here, not
        // deleted, so this is a one-line revert either way.
        // TC0140SYT has its own Z80 NMI callback.  The sound-island bench
        // and MAME's tc0140syt_device both route mailbox events here; tying
        // NMI to YM /IRQ suppresses command wakeups and leaves the real
        // sound CPU polling the mailbox with NMI disabled.
        .NMI_n   (z80_nmi_n),
        .BUSRQ_n (1'b1),
        .M1_n    (z80_m1_n),
        .MREQ_n  (z80_mreq_n),
        .IORQ_n  (z80_iorq_n),
        .RD_n    (z80_rd_n),
        .WR_n    (z80_wr_n),
        .RFSH_n  (),
        .HALT_n  (),
        .BUSAK_n (),
        .OUT0    (1'b0),
        .A       (z80_a),
        .DI      (z80_di),
        .DO      (z80_do)
    );
    // IM1 board, no vector PROM: an interrupt-ack cycle reads bus pull-ups.
    wire z80_int_ack = ~z80_m1_n & ~z80_iorq_n;
    logic [7:0] z80_dout_muxed;
    assign z80_di = z80_int_ack ? 8'hFF : z80_dout_muxed;

    taito_syt_ym2610_sound u_snd (
        .clk(clk_sys), .reset(reset),
        .m68_syt_port_cs(main_syt_port_cs), .m68_syt_comm_cs(main_syt_comm_cs),
        .m68_syt_we(main_syt_cs && !main_rw), .m68_syt_din(main_cpu_dout_i[7:0]),
        .m68_syt_dout(syt_master_dout),
        .z80_addr(z80_a), .z80_din(z80_do), .z80_dout(z80_dout_muxed),
        .z80_mreq_n(z80_mreq_n), .z80_rd_n(z80_rd_n), .z80_wr_n(z80_wr_n),
        .z80_nmi_n(z80_nmi_n), .z80_int_n(z80_int_n),
        .syt_audio_reset_n(syt_audio_reset_n),
        .rom_addr(snd_rom_addr), .rom_data(snd_rom_data),
        .ym_cs(ym_cs), .ym_wr(ym_wr), .ym_rd(ym_rd), .ym_addr(ym_addr),
        .ym_din(ym_din), .ym_dout(ym_dout), .ym_irq_n(ym_irq_n), .pan_gain(pan_gain),
        .ram_cs(snd_ram_cs), .ram_we(snd_ram_we), .ram_addr(snd_ram_addr),
        .ram_din(snd_ram_din), .ram_dout(snd_ram_dout)
    );

    // Timing firewall for OSD volume controls. These settings change at
    // human speed, so register them once at 96 MHz before the JT2610 gain
    // multipliers. Audio/YM clock enables and sample cadence are untouched.
    logic [7:0] sfx_gain_q = 8'hff;
    logic [7:0] music_gain_q = 8'hff;
    always_ff @(posedge clk_sys) begin
        if (reset) begin
            sfx_gain_q   <= 8'hff;
            music_gain_q <= 8'hff;
        end else begin
            sfx_gain_q   <= sfx_gain_user;
            music_gain_q <= music_gain_user;
        end
    end

    jt10 u_jt10 (
        .rst(reset), .clk(clk_sys), .cen(cen_ym),
        .din(ym_bridge_din), .addr(ym_bridge_addr),
        .cs_n(ym_bridge_cs_n), .wr_n(ym_bridge_wr_n),
        .dout(ym_dout), .irq_n(ym_irq_n),
        .adpcma_addr(adpcma_addr), .adpcma_bank(adpcma_bank),
        .adpcma_roe_n(adpcma_roe_n), .adpcma_data(adpcma_data),
        .adpcmb_addr(adpcmb_addr), .adpcmb_roe_n(adpcmb_roe_n),
        .adpcmb_data(adpcmb_data),
        .psg_A(), .psg_B(), .psg_C(), .fm_snd(), .psg_snd(),
        .snd_right(ym_r), .snd_left(ym_l), .snd_sample(),
        .ch_enable(6'b111111),
        // b02 user mix: keep board E400-E403 pan emulation separate from the
        // chip. These four existing JT10 gain ports are now used only as
        // core-local category gains: A-pair = ADPCM sound effects, B-pair =
        // FM/PSG music. 0xff remains exact unity.
        .pan_gain_a_l(sfx_gain_q), .pan_gain_a_r(sfx_gain_q),
        .pan_gain_b_l(music_gain_q), .pan_gain_b_r(music_gain_q)
        //
        // MUST be tied explicitly -- do NOT leave these unconnected.
        // 0xE400-E403 -> taitoz pancontrol_w -> m_filter[offset&3]->set_gain
        // (data/255). Read against chasehq's machine_config those four
        // FILTER_VOLUME devices are the cabinet's FRONT/REAR speaker mix:
        //     ymsnd.add_route(1, "2610.1.l"/"2610.1.r")
        //     ymsnd.add_route(2, "2610.2.l"/"2610.2.r")
        //     "2610.*.l" -> "front" speaker, "2610.*.r" -> "rear" speaker
        // They are NOT an ADPCM-A/ADPCM-B left/right channel gain, which is
        // what this core was using them as. A MAME write tap
        // (scripts/chasehq_pan_probe.lua) shows the game settling on
        //     e400=7f  e401=7f  e402=ff  e403=ff
        // so the old mapping was multiplying ADPCM-A by 0x7f/0xff -- a
        // gratuitous -6 dB on every sound effect, on top of the missing
        // output gain below. jt2610 has no front/rear concept and stereo
        // MiSTer output has no rear speaker to pan to, so unity is the
        // correct behaviour.
        //
        // BUG I INTRODUCED AND FIXED SAME DAY: the first version of this
        // change left the four ports UNCONNECTED, on the reasoning that
        // jt10.v defaults them via
        //     wire [7:0] gain_a_l = (^pan_gain_a_l === 1'bx) ? 8'hff : pan_gain_a_l;
        // That guard is SIMULATION-ONLY. `=== 1'bx` cannot synthesise: Quartus
        // ties an unconnected input to 0, the ternary resolves to the FALSE
        // branch, and ADPCM is multiplied by ZERO -- total silence. Hardware
        // confirmed it: sound effects went from quiet (they were at 0x7f/0xff
        // = 50% before) to completely absent. Superman gets away with the same
        // omission only because it never drives ADPCM hard enough to notice.
        // Always tie these explicitly.
    );

    // Output gain: +6 dB with saturation.
    // jt10's snd_left/snd_right come out below full scale, and this core
    // previously wired them STRAIGHT to audio_l/audio_r with no scaling --
    // the reported "music is really low". Saturate rather than wrap so a loud
    // passage clips instead of inverting polarity.
    //
    // GAIN SIZED BY MEASUREMENT, 2026-08-26 -- do not raise it back to <<< 2.
    // Superman uses <<< 2 (+12 dB) and this core copied that, but Superman
    // barely drives ADPCM while Chase HQ leans on it hard. Replaying MAME's
    // own YM2610 write trace through jt10 with the real ADPCM ROM
    // (sim/tb_chasehq_adpcm_trace.sv, 31,337 samples across a real sound
    // effect plus music) measured, AFTER the jt10_acc pan_gain fix:
    //     raw peak |L| = 11486   (35% of full scale)
    //     x1 : clipped 0        peak 11486
    //     x2 : clipped 0        peak 22972  rms 7162   <-- chosen
    //     x3 : clipped 3        peak 34458
    //     x4 : clipped 631 = 2.01% of all samples, peak 45944
    // <<< 2 was only ever safe while ADPCM was silent. With ADPCM working it
    // clips 2% of samples. <<< 1 leaves 1.43x headroom at 70% full scale.
    wire signed [17:0] gain_l = {{2{ym_l[15]}}, ym_l} <<< 1;
    wire signed [17:0] gain_r = {{2{ym_r[15]}}, ym_r} <<< 1;
    // Overflow test must cover BOTH spare bits. Superman's version (which
    // this gain stage is otherwise taken from) tests only
    // `gain[17] != gain[15]`, which misses the case where bit 16 alone
    // differs: ym = 0x2000 (+8192) gives gain = +32768 = 18'b00_1000...0,
    // whose bits [17:15] are 010 -- that test passes, the low 16 bits are
    // taken, and +8192 comes out as 0x8000 = -32768. A full-scale polarity
    // flip, i.e. a loud crack on exactly the loudest samples. Test all three
    // sign bits instead so anything not representable in 16-bit signed
    // saturates properly. (Superman has the same latent bug; it just rarely
    // trips there because jt10's output sits well below +/-8192 most of the
    // time -- which is the very reason this +12 dB stage exists.)
    wire ovf_l = (gain_l[17:15] != 3'b000) && (gain_l[17:15] != 3'b111);
    wire ovf_r = (gain_r[17:15] != 3'b000) && (gain_r[17:15] != 3'b111);
    wire signed [15:0] stereo_l = ovf_l ? (gain_l[17] ? 16'sh8000 : 16'sh7FFF) : gain_l[15:0];
    wire signed [15:0] stereo_r = ovf_r ? (gain_r[17] ? 16'sh8000 : 16'sh7FFF) : gain_r[15:0];

    // Original Chase H.Q. cabinet presentation is mono: the two YM2610/DCA
    // paths are resistively summed before the power amplifier. Average the
    // already-scaled channels in 17 bits so mono cannot add new clipping.
    // Enhanced Stereo is a MiSTer option and preserves the real YM L/R data.
    wire signed [16:0] mono_sum = {stereo_l[15],stereo_l} + {stereo_r[15],stereo_r};
    wire signed [15:0] arcade_mono = mono_sum >>> 1;
    assign audio_l = enhanced_stereo ? stereo_l : arcade_mono;
    assign audio_r = enhanced_stereo ? stereo_r : arcade_mono;
`endif

    assign main_cpu_dout = main_cpu_dout_i;
    assign sub_cpu_dout = sub_cpu_dout_i;
    assign sub_running = sub_reset_n && sub_halt_n;
    assign main_fetch = main_rom_cs && main_rw;
    // 2026-08-25: was `sub_rom_cs && main_rw` -- the MAIN CPU's R/W line
    // gating the SUB CPU's fetch strobe. Debug/trace output only (the
    // functional copy at sub_fetch_d already used sub_rw), but it made
    // every SUB_TRACE fetch count meaningless.
    assign sub_fetch = sub_rom_cs && sub_rw;
    assign debug_share_main = share_a_dout;
    assign debug_share_sub = share_b_dout;
endmodule
