/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    CPU subsystem: SH-2 (jtsh7604 wrapper, decryption inside), address decode,
    EEPROM window, IRQ controller, PPU/sound register buses and I/O ports.
    Reference: MAME cps3.cpp memory map (cps3_map).

    The memory/video fabric and SH-2 run in one 96 MHz clock domain.  A
    fractional phase enable emits exactly 25 million complete R/F cycles per
    second without an asynchronous multi-bit bus crossing.

    SH-2 external address A[26:0]; area from A[26:25]:
      00 CS0: 0x00000000 BIOS flash (512kB)          - 32-bit bus
      01 CS1: 0x02000000 main RAM / 0x03000000 FRAM  - 32-bit bus
      10 CS2: 0x04000000 video, 0x05000000 I/O       - 16-bit bus (!)
      11 CS3: 0x06000000 program flash SIMMs         - 32-bit bus

    The BIOS programs the BSC with CS2 as a 16-bit area: every CS2 beat
    carries the data in D[15:0] (dsn=1100 for halfword writes) and A[1]
    selects the halfword. The handlers below follow that convention.
*/

module jtcps3_main(
    input             rst,
    input             clk,        // 96 MHz
    input             LVBL,
    output reg        diag_cpu_ce,diag_cpu_stall,

    // decryption keys from the ROM header
    input      [31:0] key1,
    input      [31:0] key2,
    input      [ 2:0] crypt_mode, // one-hot: 001 ALT, 010 NONE, 100 NORMAL
    input             prog2_present,
    input      [ 5:0] gfx_max_bank,

    // SDRAM through one cache lane
    output            main_rd,
    output            main_we,
    output     [26:2] main_addr,
    output     [31:0] main_din,
    output     [ 3:0] main_dsn,
    input      [31:0] main_data,
    input             main_ok,

    // M2 video-DMA lane (char RAM bank7 + GFX read): shared by CPU cram_cs and
    // the char-DMA engine so their caches are coherent.
    output            vdma_rd,
    output            vdma_we,
    output     [26:4] vdma_addr,
    output     [127:0] vdma_din,
    output     [15:0] vdma_dsn,
    input      [127:0] vdma_data,
    input             vdma_ok,

    // palette RAM (16-bit entries, one per beat)
    output     [16:0] pal_addr,
    output     [ 1:0] pal_we,
    output     [15:0] pal_din,
    input      [15:0] pal_dout,
    input             pal_cold_reset,pal_allow,pal_ready,pal_done,pal_fault,pal_terminal,
    output            pal_valid,pal_write,pal_bridge_fault,

    // SS layer RAM (byte stream) and registers
    output     [14:0] ss_addr,
    output            ss_we,
    output     [ 7:0] ss_din,
    input      [ 7:0] ss_dout,
    output reg [15:0] ss_hscroll,
    output reg [15:0] ss_vscroll,
    output reg [ 7:0] ss_palbase,

    // CPS3 sound device halfword register bus
    output            snd_cpu_cs,
    output            snd_cpu_rd,
    output            snd_cpu_wr,
    output     [ 8:0] snd_cpu_addr,
    output     [15:0] snd_cpu_din,
    output     [ 1:0] snd_cpu_dsn,
    input      [15:0] snd_cpu_dout,

    // M2 renderer register taps: 4 tilemaps x 4 regs (PPU 0x040c0020-0x5f, live)
    // and the 8 gscroll regs (0x040c0000-0x1f) SNAPSHOT at the sprite-DMA trigger
    // (MAME copies m_ppu_gscroll into gscroll_buff in spritedma_w)
    output     [511:0] tmap_regs_flat,
    output     [255:0] gscroll_flat,
    input              snap_candidate_view,
    output reg         slist_valid,    // a display-list snapshot exists (walker gate)
    output reg         slist_done,     // pulse when the BRAM snapshot copy completes
    output reg         slist_overflow,
    output reg         sl_active,      // shadow snapshot/publication sequence in flight
    output             snap_reserve_req,
    input tri1         snap_reserve_grant,
    output reg         snap_reserve_release,
    input              snap_active_bank,
    input              slist_ready,
    input              slist_commit,
    input              slist_abort,
    input              slist_retry,
    output reg         char_publish_ready,
    output reg         cow_only_ready,
    input              cow_only_commit,
    // cache coherence handshakes (jtframe cache lanes, wired in game.v)
    output reg         main_flush,
    input              main_flush_done,
    output reg         vdma_flush,
    input              vdma_flush_done,
    output reg         cow_commit,
    input              cow_commit_done,
    output reg         cow_lookup_req,
    output reg [14:0]  cow_lookup_tile,
    input              cow_lookup_ack,
    input              cow_lookup_committed_bank,
    input              cow_lookup_dirty,
    input              cow_lookup_read_bank,
    input              cow_lookup_write_bank,
    output reg         cow_mark_req,
    output reg [14:0]  cow_mark_tile,
    input              cow_mark_ack,
    input              cow_meta_busy,
    // slist live-list reads go through the RDMAP lane (read-only, invalidated
    // fresh by the main flush) instead of vdma: coherent by design
    output     [26:4]  slrd_addr,
    output             slrd,
    input      [127:0] slrd_data,
    input              slrd_ok,
    // BRAM snapshot write port (to game.v)
    output     [12:0]  snap_waddr,
    output             snap_we,
    output     [31:0]  snap_wdin,
    output     [10:0]  lscroll_waddr,
    output             lscroll_we,
    output     [39:0]  lscroll_wdin,
    output     [ 7:0]  zoomx_b,        // active-generation fullscreen zoom X
    output     [ 7:0]  zoomy_b,        // active-generation fullscreen zoom Y
    output     [ 7:0]  zoomx_candidate,// unpublished candidate zoom X for prescan
    output     [ 7:0]  zoomy_candidate,// unpublished candidate zoom Y for prescan
    output reg         slist_tgl,      // toggles on each snapshot trigger (liveness)
    output             cdma_act,       // char-DMA currently owns the vdma lane

    // walker char-RAM reads share the vdma lane (coherent with CPU cram writes)
    input      [26:4]  wkchar_addr,
    input              wkchar_rd,
    output     [127:0] wkchar_data,
    output             wkchar_ok,
    output     [31:0]  hstuck_s,       // snapshot gate/liveness + FSM state (diag rows 212..215)

    // write-visibility probe: last CPU cram write (word addr + reconstructed word)
    output reg [26:2]  cw_addr,
    output     [31:0]  cw_word,
    output     [31:0]  rank_cmd_word,
    output     [15:0]  cw_cnt,

    // cabinet
    input      [ 9:0] joystick1,
    input      [ 9:0] joystick2,
    input      [ 3:0] cab_1p,
    input      [ 3:0] coin,
    input             service,
    input             dip_test
);

`ifdef CPS3_NOIRQ12
// diagnostico: contador de frames para retrasar la IRQ12
reg [7:0] frame_cnt=0;
reg       LVBL_g=0;
wire      frame_gate = frame_cnt >= 8'd30;
always @(posedge clk) begin
    LVBL_g <= LVBL;
    if( !LVBL && LVBL_g && !frame_gate ) frame_cnt <= frame_cnt+8'd1;
end
`endif

reg        snap_cpu_freeze;
wire        ce_r, ce_f;
wire diag_cpu_wait_n;
always @(posedge clk) if(rst)begin diag_cpu_ce<=0;diag_cpu_stall<=0;end else begin diag_cpu_ce<=ce_r;diag_cpu_stall<=ce_r&&!diag_cpu_wait_n;end
wire        cpu_frozen;
// Freeze is acknowledged only after a complete R/F pair. A cache request
// launched by the final phase remains a valid level request and must drain;
// once frozen, the SH-2 cannot create another request, so no extra gate is
// needed in the direct synchronous path.

wire        cache_cs, cache_rd, cache_wr, cache_dbus_rd;
wire [26:1] cache_addr;
wire [31:0] cache_din;
wire [ 3:0] cache_dsn;
wire [31:0] cpu_din;

// register blocks (declared early: the decode below reads gfx_bank)
reg [15:0] mmr [0:95];    // PPU registers 0x040C0000-0x040C00BF (16-bit each)
reg [31:0] eep [0:31];    // EEPROM 128 bytes (latched parallel window)
reg [15:0] eep_latch;

// 512 x 8-bit F-RAM.  The board exposes one byte on the low lane of each
// 16-bit CS1 beat, hence 0x400 byte addresses hold 0x200 useful bytes.  SFIII
// and Warzard exercise it during the boot memory test.  Power-up zero matches
// the RAM mapping used by MAME and the observed BIOS first-pass read.
(* ramstyle = "MLAB, no_rw_check" *) reg [7:0] fram [0:511];
reg [7:0] fram_q;
integer fram_init;
initial begin
    for( fram_init=0; fram_init<512; fram_init=fram_init+1 )
        fram[fram_init] = 8'd0;
end

wire [26:0] A = { cache_addr, 1'b0 };

// ---------------------------------------------------------------- decode
wire cs0      = A[26:25]==2'b00;
wire cs1      = A[26:25]==2'b01;
wire cs2      = A[26:25]==2'b10;
wire cs3      = A[26:25]==2'b11;

wire bios_cs  = cs0 && A[24:19]==0;              // 0x00000000, 512kB
wire ram_cs   = cs1 && !A[24] && A[23:19]==0;    // 0x02000000, 512kB
wire fram_cs  = cs1 &&  A[24] && A[23:10]==0;    // 0x03000000-0x030003ff
wire [8:0] fram_addr = { A[9:2], A[1] };

always @(posedge clk) begin
    fram_q <= fram[fram_addr];
    if( cache_cs && cache_wr && fram_cs && !cache_dsn[0] )
        fram[fram_addr] <= cache_din[7:0];
end

wire vid_cs   = cs2 && !A[24];                   // 0x04xxxxxx
wire io_cs    = cs2 &&  A[24];                   // 0x05xxxxxx

wire obj_cs   = vid_cs && A[23:19]==0;                    // spriteram 512kB
wire pal_cs   = vid_cs && A[23:18]==6'b0000_10;           // palette 256kB
wire ppu_cs   = vid_cs && A[23:16]==8'h0c && A[15:8]==0;  // PPU regs
wire snd_cs   = vid_cs && A[23:16]==8'h0e && A[15:10]==0 &&
                A[9:8]!=2'b11;                              // sound regs 0x300
wire cram_cs  = vid_cs && A[23:20]==4'h1;                 // char data port (M2)
wire gfxfl_cs = vid_cs && A[23:21]==3'b001;               // gfx flash window (M2)

wire inp_cs   = io_cs && A[23:12]==0 && A[11:4]==0;       // 0x05000000-0x0500000F
// dev dipswitches 0x05000A00-0x05000A1F: MAME dev_dipsw_r returns 0xffff for the
// WHOLE range ("warzard will crash before booting if some of bits is not 0").
// The game polls 0xa00-0xa1f twice per frame during the boot wait; our old decode
// (A[11:4]==0xA0) missed 0xa10-0xa1f -> those read 0 = phantom active dev switches.
wire dipsw_cs = io_cs && A[23:12]==0 && A[11:5]==7'h50;   // 0x05000A00-0x05000A1F
wire eep_cs   = io_cs && A[23:12]==12'h001;               // 0x05001000
wire ssram_cs = io_cs && A[23:16]==8'h04;                 // 0x05040000, 32kB
wire ssreg_cs = io_cs && A[23:16]==8'h05;                 // 0x05050000
// Four single-dword IRQ acknowledge registers live at 0x0510_0000 through
// 0x0513_0000. Do not decode the whole 0x051x window: 0x0514_0000 is the
// WD33C93, and treating its writes as IRQ12 acknowledgements makes the
// Japan/Europe region checks intermittently steal the vblank interrupt.
wire ack_cs   = io_cs && A[23:18]==6'b000100 && A[15:2]==0;
wire scsi_cs  = io_cs && A[23:16]==8'h14;                 // 0x05140000 WD33C93

wire prog_cs  = cs3 && !A[24] && !A[23];                  // SIMM1 8MB
wire prog2_cs = cs3 && !A[24] &&  A[23];                  // SIMM2 8MB

assign snd_cpu_cs   = cache_cs & snd_cs;
assign snd_cpu_rd   = cache_cs & snd_cs & cache_rd;
assign snd_cpu_wr   = cache_cs & snd_cs & cache_wr;
assign snd_cpu_addr = A[9:1];
assign snd_cpu_din  = cache_din[15:0];
assign snd_cpu_dsn  = cache_dsn[1:0];

// 29F016 command state (autoselect IDs). The BIOS probes the SIMM presence
// with the AA/55/90 sequence and expects Fujitsu IDs (mfr 0x04, dev 0xAD);
// F0 returns to read mode. One FSM per flash group is enough: the BIOS
// drives all chips of a group in parallel.
reg  [1:0] fl_prog1_st, fl_prog2_st, fl_gfx_st;
wire       prog1_id = fl_prog1_st==2'd3;
wire       prog2_id = fl_prog2_st==2'd3;
wire       prog_id  = prog_cs ? prog1_id : prog2_cs && prog2_present && prog2_id;
wire       gfx_id   = fl_gfx_st==2'd3;

// gfx flash window bank (PPU reg 0x88 -> halfword index 0x44).
// MAME subtracts 2 from the written value ("first 4 meg is special and skipped",
// cps3.cpp:1677-1678): register 2 = internal GFX bank 0 (= .rom offset 0x880000).
// Without the -2 the address is 4 MB high AND SIMM5 (banks 16,17 = register 18,19)
// fails the presence check -> BIOS reports "Not enough memory installed on the PCB".
wire [5:0] gfx_bank    = mmr[7'h44][5:0] - 6'd2;
wire       gfx_present = gfx_bank <= gfx_max_bank;
// char RAM data port bank (PPU reg 0x86 -> halfword index 0x43)
wire [2:0] cram_bank   = mmr[7'h43][2:0];

// cram_cs (char RAM) is served by the vdma lane (shared with char-DMA for cache
// coherency), NOT by the main lane.
wire sdram_cs = bios_cs | ram_cs | obj_cs
              | ((prog_cs | (prog2_cs & prog2_present)) & ~prog_id)
              | (gfxfl_cs & gfx_present & ~gfx_id);

// ------------------------------------------------------------ SDRAM lane
// address translation into the SDRAM map:
//   0000000-007ffff BIOS
//   0080000-00fffff main RAM, 0100000-017ffff sprite RAM
//   0800000-0ffffff Character COW shadow
//   1000000-1ffffff program SIMM1+SIMM2
//   2000000-6ffffff GFX SIMM3..7 (up to 80 MiB)
//   7000000-77fffff Character primary
//   7800000-787ffff immutable Character command snapshots (runtime only)
reg [26:0] sdram_a;

// The SDRAM download (jtframe_dwnld BALUT, header offsets) places each ROM
// region in its OWN 16MB logical bank (byte[26:24]): bios->0, simm1->1,
// simm3/4/5/6/7->2/3/4/5/6. SIMM2 follows SIMM1 inside bank 1.
// Writable regions occupy holes below bank 1 and the top 8 MiB of bank 7.
always @* begin
    sdram_a = { 8'd0, A[18:0] };                              // BIOS       -> bank 0
    if( ram_cs   ) sdram_a = 27'h008_0000 + { 8'd0, A[18:0] };// main RAM
    if( obj_cs   ) sdram_a = 27'h010_0000 + { 8'd0, A[18:0] };// sprite RAM
    if( prog_cs | prog2_cs )
        sdram_a = 27'h100_0000 + { 3'd0, A[23:0] };           // SIMM1+2
    // GFX flash window: simm3..7 in banks 2..6; gfx_bank*2MB spans them
    if( gfxfl_cs ) sdram_a = 27'h200_0000 + { gfx_bank, A[20:0] };
    // Logical Character-RAM address.  The transactional COW front-end below
    // maps this primary-space address to the committed/work physical bank.
    if( cram_cs  ) sdram_a = 27'h700_0000 + { 4'd0, cram_bank, A[19:0] };
end

// flash write commands are acknowledged without effect
wire flashw_cs = cache_cs & cache_wr & (bios_cs | prog_cs | prog2_cs | gfxfl_cs);

assign main_rd   = cache_cs & cache_rd & sdram_cs;
assign main_we   = cache_cs & cache_wr & sdram_cs
                 & ~bios_cs & ~prog_cs & ~prog2_cs & ~gfxfl_cs;
assign main_addr = sdram_a[26:2];
// Main RAM (CS1, one HM514260 = 16-bit bus) and spriteram (CS2, 16-bit bus)
// transfer one halfword per beat on D[15:0], with A[1] selecting the
// position inside the 32-bit SDRAM word. BIOS (CS0) and program SIMMs (CS3)
// are 32-bit areas and pass through unchanged.
wire sdram16 = ram_cs | obj_cs | gfxfl_cs | cram_cs;

assign main_din  = (sdram16 && !A[1]) ? { cache_din[15:0], 16'h0 } : cache_din;
assign main_dsn  = (sdram16 && !A[1]) ? { cache_dsn[1:0], 2'b11 }  : cache_dsn;

// ---------------------------------------------------- M2 char-DMA + vdma arbiter
// The vdma lane serves char RAM (bank 7): the char-DMA engine when it is busy,
// otherwise the CPU's cram_cs accesses. Both share the same cache -> coherent.
wire        cdma_busy, cdma_work, cdma_rd, cdma_we;
wire        cdma_list_busy;
wire [26:2] cdma_addr;
wire [31:0] cdma_din;
wire [ 3:0] cdma_dsn;
wire        cdma_wide_we;
wire [26:4] cdma_wide_addr;
wire [127:0] cdma_wide_din;
wire [15:0] cdma_wide_dsn;
wire [14:0] cdma_wide_tile;
wire        cdma_copy_req;
wire [14:0] cdma_copy_tile;
reg         cdma_copy_done;
wire [31:0] cdma_test;
// palette-DMA also reads GFX through this lane (char-DMA and palette-DMA never run
// at the same time). pdma is read-only.
wire        pdma_busy, pdma_rd;
wire [26:2] pdma_addr;

// sprite display-list snapshot DMA (MAME spritedma_w): copies main list +
// sublists to the shadow region 0x680_0000 read by the walker (no tearing).
wire        sldma_busy, sldma_rd, sldma_wr;
wire        sldma_overflow;
wire [26:4] sldma_raddr;
wire [127:0] sldma_rdata;
wire [26:2] sldma_waddr;
wire [31:0] sldma_din;
wire [10:0] sldma_ls_waddr;
wire        sldma_ls_we;
wire [39:0] sldma_ls_wdin;
reg         sl_go_copy;
wire        sldma_phase_wr = sldma_wr;   // write phase selects the write address
// MAME maps spritedma_w with umask32(0x0000ffff): the register is the LOW
// halfword of the 32-bit word at 0x80 -> CS2 beat A[1]=1 -> ppu_idx 0x41
wire        slist_req = ppu_wr && ppu_idx==7'h41 && !cache_dsn[0]
                       && (cache_din[3:0]&4'h9)==4'h8
                       && (mmr[7'h41][3:0]&4'h9)==4'h9;
// MAME keeps sprite-DMA busy for only 4 us.  Red Earth normally issues a short
// burst of sprite trigger writes and then a Character-DMA activation in the
// same frame; MAME's busy gate deliberately filters closely spaced repeats.
// Do not hold that gate for the much longer FPGA flush/copy/publication
// sequence: later accepted triggers coalesce onto the latest live Sprite
// RAM/register image before that sequence freezes the CPU.
wire        slist_go = slist_req && !spr_busy;
wire        zoomx_mmr_wr = ppu_wr && ppu_idx==7'h37 && !cache_dsn[0];
wire        zoomy_mmr_wr = ppu_wr && ppu_idx==7'h3f && !cache_dsn[0];
// MAME snapshots gscroll with Sprite-DMA, but screen_update consumes the
// tilemap registers live.  Red Earth rewrites all sixteen tilemap dwords a few
// microseconds after the Sprite-DMA trigger, so treat every physical halfword
// write as generation activity and seal the resulting live set only after the
// SH-2 has been frozen at snapshot admission.
wire        tmap_mmr_wr = ppu_wr && ppu_idx>=7'h10 && ppu_idx<=7'h2f &&
                          cache_dsn[1:0]!=2'b11;
// One descriptor per tilemap: snapshot only enabled line-scroll tables. The
// base field is the same seven-bit 1024-word page consumed by rbwalk.
wire [31:0] sldma_lscroll_cfg = {
    {&(mmr[43][15:14]),mmr[44][14:8]},
    {&(mmr[35][15:14]),mmr[36][14:8]},
    {&(mmr[27][15:14]),mmr[28][14:8]},
    {&(mmr[19][15:14]),mmr[20][14:8]}
};

reg sldma_busy_l;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        slist_valid <= 0;
        slist_done <= 0;
        slist_overflow <= 0;
        sldma_busy_l <= 0;
        slist_tgl <= 0;
    end else begin
        slist_done <= 0;
        slist_overflow <= 0;
        sldma_busy_l <= sldma_busy;
        if( sl_st==SL_COPY && sldma_busy_l && !sldma_busy ) begin
            slist_overflow <= sldma_overflow;
            if( !sldma_overflow ) slist_done <= 1;
        end
        if( slist_commit ) slist_valid <= 1;
        if( slist_go ) begin
            slist_tgl <= ~slist_tgl;
        end
    end
end

assign cdma_act = cdma_busy;

jtcps3_dma_slist u_dma_slist(
    .rst        ( rst          ),
    .clk        ( clk          ),
    .go         ( sl_go_copy   ),
    .bank       ( ~snap_active_bank ),
    .lscroll_cfg( sldma_lscroll_cfg ),
    .busy       ( sldma_busy   ),
    .overflow   ( sldma_overflow ),
    // reads: dedicated RDMAP lane (coherent after the main flush)
    .rd_addr    ( sldma_raddr  ),
    .rd         ( sldma_rd     ),
    .rd_data    ( slrd_data    ),
    .rd_ok      ( slrd_ok      ),
    // writes: BRAM snapshot (no SDRAM, no coherence hazards)
    .wr_addr    ( snap_waddr   ),
    .wr         ( snap_we      ),
    .wr_din     ( snap_wdin    ),
    .ls_wr_addr ( sldma_ls_waddr ),
    .ls_wr      ( sldma_ls_we    ),
    .ls_wr_data ( sldma_ls_wdin  )
);
assign slrd_addr = sldma_raddr;
assign slrd      = sldma_rd;
assign lscroll_waddr = sldma_ls_waddr;
assign lscroll_we    = sldma_ls_we;
assign lscroll_wdin  = sldma_ls_wdin;

// Snapshot choreography: keep the CPU running after the trigger so its ordered
// Character-DMA writes can enter the queue.  Once all Character/Palette work
// has completed and the trigger stream is quiet, freeze the CPU, drain VDMA,
// then flush Sprite RAM and copy the latest list.  The sound-only rdtile lane
// reads immutable GFX data and therefore needs no invalidation here.
// This publishes {Character RAM,list,gscroll} as one coherent generation while
// allowing the FPGA read/write lanes to run in parallel during the load.
localparam [2:0] SL_IDLE=0, SL_FMAIN=1, SL_COPY=2, SL_FVDMA=3,
                 SL_CFLUSH=4, SL_FREEZE=5, SL_PRESCAN=6, SL_PUBLISH=7;
reg  [2:0] sl_st;
reg        cdma_flush_req;
reg        cram_wr_seen;
reg        sl_pend;
reg        char_pend;
reg        publish_list;
reg        publish_char;
reg        snap_boundary_arm;
reg        snap_boundary_go;
reg [15:0] cram_idle;
reg [17:0] snap_blank_age;
reg        cpu_ok_seen;
reg        cpu_ok_last;
reg [ 6:0] snap_gate_last;
wire       vdma_lane_idle;
wire       mp_busy;
wire       snap_blank_start = !LVBL && LVBL_l;
wire       snap_blank_end   = LVBL && !LVBL_l;
// The synchronous CPU enable acknowledges a freeze only after exposing the
// matching CE_F for the last CE_R.  SL_FREEZE then drains any request launched
// by that final pair before sealing the snapshot generation.
// MAME tracing places the Character-DMA write 211..348 us after the filtered
// Sprite-DMA burst, at the beginning of vblank.  Keep the CPU alive past that
// ordered write.  512 us covers the measured tail with margin while still
// allowing Sprite-only frames to start their snapshot in the same blank.
`ifdef JTFRAME_SDRAM96
localparam [15:0] SNAP_QUIET = 16'd49151; // 512 us at 96 MHz
`else
localparam [15:0] SNAP_QUIET = 16'd24575; // 512 us at 48 MHz
`endif
// Reserve the renderer before freezing the SH-2.  With both writable caches
// fully dirty and sixteen cold PCM reads per sound tick, the measured
// pre-shadow flush/copy/prescan/commit chain is 47482 clocks.  The production
// cache/SDRAM model measures another 4311 clocks for SFIII2's one enabled
// line-scroll table under the PCM aggressor.  With the compensated 6105-clock
// clean line, the fixed cutoff below leaves 56628 clocks to vdump 250: about
// 4835 clocks of margin for that measured case.  A request that
// matures later remains armed while the old frame finishes and is reserved at
// the following active->blank boundary without freezing the CPU meanwhile.
`ifdef JTFRAME_SDRAM96
localparam [17:0] SNAP_ENTRY_CLOCKS = 18'd102102; // conservative absolute cutoff
`else
// The SoCKit build selects JTFRAME_SDRAM96.  Retain the previous 48 MHz gate
// until that non-production branch is measured with its own SDRAM timing.
localparam [17:0] SNAP_ENTRY_CLOCKS = 18'd36036;  // 12 lines x 3003 clocks
`endif
wire snap_entry_window = !LVBL && snap_blank_age < SNAP_ENTRY_CLOCKS;
// Causal CRTC writes and char_req/char_go restart the 512-us association
// window, but the physical decoder may consume most of that interval.  Do not
// restart the timer on every clock of char_work: readiness below still
// requires the complete outer queue and decoder to drain, so this avoids
// paying another 512 us after FIN.  CPU Character/Sprite writes remain
// explicit late-activity restarts.
wire snap_generation_update =
    slist_go || zoomx_mmr_wr || zoomy_mmr_wr || tmap_mmr_wr ||
    char_req || char_go || pal_req || spr_busy ||
    (cpu_cram && cache_wr) ||
    (cache_cs && obj_cs && cache_wr);
wire snap_publish_pending = sl_pend || char_pend;
wire snap_generation_ready =
    snap_publish_pending && !snap_generation_update &&
    !char_work && !char_go && !char_qoverflow &&
    !pal_work && !pal_qoverflow && !spr_busy &&
    cram_idle>=SNAP_QUIET;
// The list DMA exposes overflow as a one-cycle completion pulse.  Keeping it
// non-sticky prevents a failed candidate from swallowing the first valid
// slist_go that follows it.
wire snapshot_abort = slist_abort || slist_overflow;
wire snap_reserve_grant_i = snap_reserve_grant;
assign snap_reserve_req =
    sl_st==SL_IDLE && snap_boundary_go && snap_entry_window &&
    snap_generation_ready &&
    !(cpu_cram && (cache_rd || cache_wr)) &&
    !(cache_cs && (cache_rd || cache_wr)) &&
    cram_idle>=SNAP_QUIET &&
    vdma_lane_idle && !cow_meta_busy && !mp_busy;
// SL_IDLE below recognizes the sole admission edge.  It emits a local pulse
// that lets the PPU-register block seal the post-trigger metadata on the next
// clock, before any list copy or prescan can observe it.
// Metadata is sealed one clock after admission, from a local pulse.  By then
// snap_cpu_freeze is already asserted, so MMR/zoom values are immutable.  The
// extra clock keeps the Character-engine readiness cone out of all 512 tilemap
// and zoom bank write enables; flush/copy/prescan still follow many cycles
// later.
reg snap_metadata_capture;
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        sl_st <= SL_IDLE; sl_active <= 0; sl_go_copy <= 0;
        main_flush <= 0; vdma_flush <= 0; cdma_flush_req <= 0;
        cow_commit <= 0;
        char_publish_ready <= 0;
        cow_only_ready <= 0;
        cram_wr_seen <= 0; cram_idle <= 0; sl_pend <= 0; char_pend <= 0;
        publish_list <= 0; publish_char <= 0;
        snap_cpu_freeze <= 0;
        snap_boundary_arm <= 0;
        snap_boundary_go <= 0;
        snap_blank_age <= 0;
        snap_reserve_release <= 0;
        snap_metadata_capture <= 0;
    end else begin
        if( LVBL )
            snap_blank_age <= 0;
        else if( snap_blank_age != 18'h3ffff )
            snap_blank_age <= snap_blank_age + 18'd1;

        sl_go_copy <= 0;
        main_flush <= 0;
        vdma_flush <= 0;
        cow_commit <= 0;
        cow_only_ready <= 0;
        snap_reserve_release <= 0;
        snap_metadata_capture <= 0;
        // Release an unused offer only after genuine abandonment (generation
        // change/window close), or after publish/abort/retry has returned main
        // to IDLE and cleared boundary_go.  A transient CPU/cache/VDMA
        // interlock may drop snap_reserve_req for one clock after the
        // registered grant; releasing on that pulse lets main readmit on the
        // same edge that video clears rb_prime_held.
        if( sl_st==SL_IDLE && snap_reserve_grant_i &&
            (!snap_boundary_go || !snap_entry_window) )
            snap_reserve_release <= 1;
        if( slist_go ) begin
            sl_pend <= 1;
            cram_idle <= 0;
            snap_boundary_arm <= 0;
        end
        // MAME writes Character RAM synchronously, so an already-published
        // sprite list sees the new atlas as soon as characterdma_w finishes.
        // A delayed Character request therefore needs its own COW publication
        // even if the associated list was already published.  Keep this
        // distinct from sl_pend: a Character-only commit must not flip the
        // list/register bank or copy untriggered live Sprite RAM.
        if( char_go && slist_valid )
            char_pend <= 1;
        // A sprite trigger precedes every real Character-DMA trigger in the
        // Red Earth trace.  Let those ordered CPU writes enter and drain the
        // hardware queue, then require a short quiet interval before freezing
        // the bus for the coherent flush/copy boundary.
        // The list copy is intentionally deferred until the Character/Palette
        // generation is quiet.  Sprite RAM belongs to that same generation:
        // if the CPU rewrites it while a snapshot is pending, restarting the
        // timer prevents the later DMA copy from mixing records from two
        // frames.
        if( snap_generation_update )
            cram_idle <= 0;
        else if( snap_publish_pending && cram_idle != 16'hffff )
            cram_idle <= cram_idle + 16'd1;
        else if( !snap_publish_pending )
            cram_idle <= 0;
        if( slist_commit || cow_only_commit ) begin
            snap_cpu_freeze <= 0;
            snap_boundary_arm <= 0;
            snap_boundary_go <= 0;
            sl_active <= 0;
            char_publish_ready <= 0;
            publish_list <= 0;
            publish_char <= 0;
        end
        if( snapshot_abort ) begin
            snap_cpu_freeze <= 0;
            snap_boundary_arm <= 0;
            snap_boundary_go <= 0;
            sl_active <= 0;
            sl_pend <= 0;
            // A bad list is discarded, but Character DMA already completed
            // into its private COW bank.  Preserve that work for an atlas-only
            // publication against the still-active list.
            char_pend <= publish_char;
            char_publish_ready <= 0;
            sl_st <= SL_IDLE;
        end else if( slist_retry ) begin
            // A candidate that cannot finish before active video is discarded
            // before COW commit starts.  Preserve the pending generation and
            // retry from a fresh coherent copy instead of freezing the SH-2
            // until the following blank.
            snap_cpu_freeze <= 0;
            snap_boundary_arm <= 0;
            snap_boundary_go <= 0;
            sl_active <= 0;
            if( publish_list ) sl_pend <= 1;
            if( publish_char ) char_pend <= 1;
            char_publish_ready <= 0;
            sl_st <= SL_IDLE;
        end
        if( !(snapshot_abort || slist_retry) ) begin
        case( sl_st )
        SL_IDLE: begin
            // A busy scene can trigger Sprite/Character DMA close to every
            // blank edge.  Requiring the quiet interval to have elapsed on
            // that single edge starves publication forever.  Remember quiet
            // readiness wherever it occurs, including active video.  Actual
            // work is admitted only by the *following* blank edge, preventing
            // a late-midblank start from spilling prescan into active video.
            if( !snap_publish_pending || snap_generation_update )
                snap_boundary_arm <= 0;
            else if( snap_generation_ready )
                snap_boundary_arm <= 1;

            // Use readiness in the blank where it actually matures.  The old
            // blank-start-only admission starved on Red Earth's dense SSSC
            // cadence: arm became ready later in blank, then the next frame's
            // slist_go cleared it at the only edge where it could be consumed.
            // All final CPU/fabric/decoder interlocks remain below.
            if( snap_blank_end || !snap_publish_pending || snap_generation_update ||
                !snap_entry_window )
                snap_boundary_go <= 0;
            else if( snap_entry_window && snap_boundary_arm &&
                     snap_generation_ready )
                snap_boundary_go <= 1;

            // Do not snapshot a list that can reference a Character/Palette
            // generation still under construction.  Until this coherent
            // boundary the CPU must remain able to issue the Character-DMA
            // writes that follow its sprite triggers.
            // The registered video grant proves that no renderbuffer line of
            // the new frame has been primed.  Never freeze before that grant:
            // waiting an entire frame with a sealed two-bank candidate would
            // either stop the SH-2 or let later Sprite/Character work overwrite
            // it.  All CPU/fabric interlocks are folded into the request.
            // Request a CPU freeze after video has reserved the renderer.  The
            // phase generator completes the current R/F pair; SL_FREEZE then
            // waits for both the CPU and its direct fabric request to drain.
            if( snap_reserve_req && snap_reserve_grant_i ) begin
                sl_active  <= 1;
                snap_cpu_freeze <= 1;
                snap_boundary_arm <= 0;
                snap_boundary_go <= 0;
                sl_st      <= SL_FREEZE;
            end
        end
        SL_FREEZE: if( cpu_frozen && vdma_lane_idle &&
                       !cow_meta_busy && !mp_busy &&
                       !(cache_cs && (cache_rd || cache_wr)) ) begin
            // A final CPU write can be launched while the current R/F pair is
            // finishing. If it restarted DMA/quiet accounting, release the
            // reservation and retry instead of sealing a partial payload.
            if( !snap_generation_ready ) begin
                snap_cpu_freeze <= 0;
                snap_reserve_release <= 1;
                sl_active <= 0;
                snap_boundary_arm <= 0;
                snap_boundary_go <= 0;
                sl_st <= SL_IDLE;
            end else begin
                sl_pend    <= 0;
                char_pend  <= 0;
                publish_list <= sl_pend;
                publish_char <= char_pend;
                cram_idle  <= 0;
                vdma_flush <= 1;
                snap_metadata_capture <= sl_pend;
                sl_st      <= SL_FVDMA;
            end
        end
        SL_FVDMA: if( vdma_flush_done ) begin
            if( publish_list ) begin
                main_flush <= 1;
                sl_st      <= SL_FMAIN;
            end else begin
                // Character RAM owns the VDMA cache, which is coherent now.
                // Main RAM/list flush and list prescan are unnecessary.
                cow_only_ready <= 1;
                sl_st          <= SL_PRESCAN;
            end
        end
        SL_FMAIN: if( main_flush_done ) begin
            sl_go_copy <= 1;
            sl_st      <= SL_COPY;
        end
        SL_COPY: if( sldma_busy_l && !sldma_busy ) begin
            sl_st <= SL_PRESCAN;
        end
        // The Character generation is committed only after the candidate list
        // has passed prescan.  Thus a prescan abort can safely retain both the
        // old list and old Character metadata.
        SL_PRESCAN: if( slist_ready ) begin
            cow_commit <= 1;
            sl_st <= SL_CFLUSH;
        end
        SL_CFLUSH: if( cow_commit_done ) begin
            char_publish_ready <= 1;
            sl_st <= SL_PUBLISH;
        end
        SL_PUBLISH: if( (publish_list && slist_commit) ||
                        (!publish_list && cow_only_commit) ) begin
            sl_st <= SL_IDLE;
        end
        default: sl_st <= SL_IDLE;
        endcase
        end
    end
end

// Previous-frame CPU bus activity.  A set bit proves that the SH2 and its
// cache are still making forward progress even if the displayed snapshot has
// stopped changing.
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        cpu_ok_seen <= 0;
        cpu_ok_last <= 0;
    end else if( snap_blank_start ) begin
        cpu_ok_last <= cpu_ok_seen;
        cpu_ok_seen <= 0;
    end else if( cache_cs && (cache_rd || cache_wr) && cache_ok ) begin
        cpu_ok_seen <= 1;
    end
end
reg cdma_busy_l2;
always @(posedge clk, posedge rst) begin
    if( rst ) cdma_busy_l2 <= 0;
    else      cdma_busy_l2 <= cdma_busy;
end

// MAME completes a Character-DMA activation synchronously before the SH2 can
// touch Character RAM again.  Our engine remains parallel with normal CPU
// execution, but conflicting Character-RAM accesses must wait until all
// queued/active jobs have drained; admitting one in the one-clock gap between
// jobs can rewrite the command list before the queued job has consumed it.
wire        cpu_cram;
wire        cdma_ok_g;
wire        lane_main_ok;
wire        cdma_cram_read = cdma_rd && cdma_addr[26:23]==4'he;
// Snapshot writes target the reserved physical tail of bank 7 directly.
// They are already physical addresses, so routing them through the logical
// Character-RAM COW lookup would remap them back into the primary/shadow atlas.
wire        cdma_raw_wide = cdma_wide_we &&
                            cdma_wide_addr[26:23]==4'hf;
wire        cdma_cow_wide = cdma_wide_we && !cdma_raw_wide;
reg         char_list_work_pending, char_list_work_active;

// Transactional Character-RAM metadata front-end.  It serializes the single
// metadata port with the corresponding VDMA transaction, so a bank selection
// can never change between lookup and acknowledgement.
localparam [2:0] MP_IDLE=0, MP_LOOK=1, MP_COPY_RD=2, MP_COPY_WR=3,
                 MP_XFER=4, MP_MARK=5, MP_DROP=6;
localparam [1:0] MO_CPU=0, MO_CRD=1, MO_CWR=2, MO_TAIL=3;
reg [2:0] mp_st;
reg [1:0] mp_owner;
reg [14:0] mp_tile;
reg mp_bank, mp_dirty, mp_is_write;
reg [3:0] mp_line;
reg [127:0] mp_buf;
reg [26:2] mp_cpu_addr;
reg [31:0] mp_cpu_din;
reg [3:0] mp_cpu_dsn;
wire mp_copy_rd = mp_st==MP_COPY_RD;
wire mp_copy_wr = mp_st==MP_COPY_WR;
wire mp_copy_xfer = mp_copy_rd | mp_copy_wr;
wire mp_xfer = mp_st==MP_XFER;
wire mp_cpu_xfer = mp_xfer && mp_owner==MO_CPU;
wire mp_crd_xfer = mp_xfer && mp_owner==MO_CRD;
wire mp_cwr_xfer = mp_xfer && mp_owner==MO_CWR;
wire [26:4] mp_src_addr = (mp_bank ? 23'h700000 : 23'h080000)
                        + {4'd0,mp_tile,mp_line};
wire [26:4] mp_dst_addr = (mp_bank ? 23'h080000 : 23'h700000)
                        + {4'd0,mp_tile,mp_line};
wire [26:2] mp_crd_addr = (mp_bank ? {23'h080000,2'b00}
                                             : {23'h700000,2'b00})
                        + {4'd0,cdma_addr[22:2]};
wire [26:4] mp_cwr_addr = (mp_bank ? 23'h080000 : 23'h700000)
                        + {4'd0,cdma_wide_addr[22:4]};
assign mp_busy = mp_st!=MP_IDLE;

always @(posedge clk, posedge rst) begin
    if(rst) begin
        mp_st<=MP_IDLE; mp_owner<=0; mp_tile<=0; mp_bank<=0;
        mp_dirty<=0; mp_is_write<=0; mp_line<=0; mp_buf<=0;
        mp_cpu_addr<=0; mp_cpu_din<=0; mp_cpu_dsn<=4'hf;
        cow_lookup_req<=0; cow_lookup_tile<=0;
        cow_mark_req<=0; cow_mark_tile<=0; cdma_copy_done<=0;
    end else begin
        cdma_copy_done<=0;
        case(mp_st)
        MP_IDLE: begin
            // Tail-copy has priority because the DMA engine is stalled waiting
            // for cdma_copy_done.  GFX reads bypass metadata entirely.
            if(cdma_copy_req) begin
                mp_owner<=MO_TAIL; mp_tile<=cdma_copy_tile;
                cow_lookup_tile<=cdma_copy_tile; cow_lookup_req<=1; mp_st<=MP_LOOK;
            end else if(cdma_cram_read) begin
                mp_owner<=MO_CRD; mp_tile<=cdma_addr[22:8];
                cow_lookup_tile<=cdma_addr[22:8]; cow_lookup_req<=1; mp_st<=MP_LOOK;
            end else if(cdma_cow_wide) begin
                mp_owner<=MO_CWR; mp_tile<=cdma_wide_tile;
                cow_lookup_tile<=cdma_wide_tile; cow_lookup_req<=1; mp_st<=MP_LOOK;
            end else if(slist_valid && cpu_cram && (cache_rd || cache_wr)) begin
                mp_owner<=MO_CPU; mp_tile<=sdram_a[22:8];
                mp_is_write<=cache_wr; mp_cpu_addr<=sdram_a[26:2];
                mp_cpu_din<=main_din; mp_cpu_dsn<=main_dsn;
                cow_lookup_tile<=sdram_a[22:8]; cow_lookup_req<=1; mp_st<=MP_LOOK;
            end
        end
        MP_LOOK: if(cow_lookup_ack) begin
            cow_lookup_req<=0;
            mp_dirty<=cow_lookup_dirty;
            if(mp_owner==MO_TAIL) begin
                mp_bank<=cow_lookup_write_bank;
                if(cow_lookup_dirty) begin
                    cdma_copy_done<=1; mp_st<=MP_DROP;
                end else begin
                    mp_line<=0; mp_st<=MP_COPY_RD;
                end
            end else if(mp_owner==MO_CPU) begin
                mp_bank<=mp_is_write ? cow_lookup_write_bank : cow_lookup_read_bank;
                if(mp_is_write && !cow_lookup_dirty) begin
                    mp_line<=0; mp_st<=MP_COPY_RD;
                end else mp_st<=MP_XFER;
            end else begin
                // Every Character-DMA read must use the latest logical COW
                // version.  lookup_read_bank already selects the work bank for
                // dirty tiles and the committed bank after publication.  A
                // delayed trigger may retain char_list_work_active across a
                // commit; forcing the new write bank in that case would read
                // the stale pre-rebuild copy.
                mp_bank<=mp_owner==MO_CWR
                       ? cow_lookup_write_bank : cow_lookup_read_bank;
                mp_st<=MP_XFER;
            end
        end
        MP_COPY_RD: if(lane_main_ok) begin mp_buf<=vdma_data; mp_st<=MP_COPY_WR; end
        MP_COPY_WR: if(lane_main_ok) begin
            if(mp_line==4'hf) begin
                if(mp_owner==MO_TAIL) begin
                    cow_mark_tile<=mp_tile; cow_mark_req<=1; mp_st<=MP_MARK;
                end else mp_st<=MP_XFER;
            end else begin mp_line<=mp_line+4'd1; mp_st<=MP_COPY_RD; end
        end
        MP_XFER: if(lane_main_ok) begin
            if((mp_owner==MO_CPU && mp_is_write) || mp_owner==MO_CWR) begin
                cow_mark_tile<=mp_tile; cow_mark_req<=1; mp_st<=MP_MARK;
            end else mp_st<=MP_DROP;
        end
        MP_MARK: if(cow_mark_ack) begin
            cow_mark_req<=0;
            if(mp_owner==MO_TAIL) cdma_copy_done<=1;
            mp_st<=MP_DROP;
        end
        MP_DROP: begin
            if((mp_owner==MO_TAIL && !cdma_copy_req) ||
               (mp_owner==MO_CPU && !(cpu_cram && (cache_rd || cache_wr))) ||
               (mp_owner==MO_CRD && !cdma_cram_read) ||
               (mp_owner==MO_CWR && !cdma_cow_wide))
                mp_st<=MP_IDLE;
        end
        default: mp_st<=MP_IDLE;
        endcase
    end
end

// VDMA owns CPU/Character-DMA/COW traffic.  The production game wrapper reads
// the committed COW generation through the separate read-only rdchar lane and
// ties wkchar_rd low; keeping the legacy walker client here preserves directed
// arbitration tests and alternate integrations.  When enabled, priority is
// cdma > pdma > cpu_cram > walker and each transaction remains latched until
// vdma_ok so its SDRAM address cannot change mid-burst.
// Requests (efectivas, no niveles globales de DMA). Arbitro FSM explícito
// IDLE->ACTIVE->RELEASE que respeta el protocolo JTFRAME (petición por flanco, ok
// retenido, esperar ok bajo antes de la siguiente). Round-robin entre main y walker
// para no starvar a ninguno. (Recomendación P0 de la revisión de codex.)
// Once the phase generator reports frozen, the SH2 cannot launch another bus
// request.  Keep its level-held final cache request grantable until ack; gating
// it here would deadlock SL_FREEZE before the VDMA lane can drain and flush.
wire cpu_boot_req = !slist_valid && cpu_cram && (cache_rd | cache_wr);
wire cpu_req  = cpu_boot_req | mp_cpu_xfer;
wire cdma_gfx_req = cdma_rd && !cdma_cram_read;
wire cdma_req = cdma_gfx_req | cdma_raw_wide |
                mp_crd_xfer | mp_cwr_xfer | mp_copy_xfer;
wire pdma_req = pdma_rd;
wire main_req = cpu_req | cdma_req | pdma_req;
wire walk_req = wkchar_rd;
wire dma_req  = cdma_req | pdma_req;

// Cliente main y su petición, combinacionales en el momento de conceder. Una
// transacción MP ya admitida conserva prioridad sobre nuevas peticiones DMA:
// dirección, operación, datos y g_cli DEBEN seguir exactamente la misma cadena.
// Etiquetar una dirección MP/CPU como CDMA entrega el eventual data/ok al motor
// equivocado y corrompe una fila Character. La DMA de paleta sólo es candidata
// cuando pdma_rd está realmente activo; pdma_busy incluye fases internas sin
// petición y concederlas produciría VA_MAIN con rd=we=0 (espera infinita).
wire [26:2] mn_addr = mp_copy_xfer ? {mp_copy_wr ? mp_dst_addr : mp_src_addr,2'b00} :
                      mp_cpu_xfer ? ((mp_bank ? {23'h080000,2'b00}
                                                   : {23'h700000,2'b00})
                                      + {4'd0,mp_cpu_addr[22:2]}) :
                      mp_crd_xfer ? mp_crd_addr :
                      mp_cwr_xfer ? {mp_cwr_addr,2'b00} :
                      cdma_raw_wide ? {cdma_wide_addr,2'b00} :
                      cdma_gfx_req ? cdma_addr :
                      pdma_req ? pdma_addr : sdram_a[26:2];
wire        mn_rd   = mp_copy_xfer ? mp_copy_rd :
                      mp_cpu_xfer ? !mp_is_write :
                      mp_crd_xfer ? 1'b1 :
                      mp_cwr_xfer ? 1'b0 :
                      cdma_raw_wide ? 1'b0 :
                      cdma_gfx_req ? 1'b1 :
                      pdma_req ? pdma_rd : (cpu_boot_req && cache_rd);
wire        mn_we   = mp_copy_xfer ? mp_copy_wr :
                      mp_cpu_xfer ? mp_is_write :
                      mp_crd_xfer ? 1'b0 :
                      mp_cwr_xfer ? 1'b1 :
                      cdma_raw_wide ? 1'b1 :
                      (cdma_gfx_req || pdma_req) ? 1'b0 :
                      (cpu_boot_req && cache_wr);
wire [31:0] mn_din  = mp_cpu_xfer ? mp_cpu_din :
                      (mp_cwr_xfer || cdma_gfx_req) ? cdma_din : main_din;
wire [ 3:0] mn_dsn  = mp_cpu_xfer ? mp_cpu_dsn :
                      (mp_cwr_xfer || cdma_gfx_req) ? cdma_dsn : main_dsn;
wire        mn_wide = mp_copy_wr | mp_cwr_xfer | cdma_raw_wide;
wire [127:0] mn_wide_din = mp_copy_wr ? mp_buf : cdma_wide_din;
wire [15:0] mn_wide_dsn = mp_copy_wr ? 16'h0000 : cdma_wide_dsn;
// Only a COW tile copy is in the cache lane's native representation.  Raw
// snapshot writes still use the Character-DMA byte ordering and must pass
// through the normal wide-write lane conversion.
wire        mn_copy = mp_copy_wr;
// Subclient identity is wider than the old diagnostic g_cli.  Several MP
// operations belong to the COW front-end, but only CRD/CWR also acknowledge the
// Character-DMA engine.  In particular, an MP_COPY response must never satisfy
// a simultaneous CDMA GFX read or wide write.
localparam [2:0] VS_BOOT=0, VS_MPCPU=1, VS_MPCOPY=2, VS_MPCRD=3,
                 VS_MPCWR=4, VS_CDGFX=5, VS_PDMA=6, VS_WALK=7;
wire [2:0] mn_src = mp_copy_xfer ? VS_MPCOPY :
                    mp_cpu_xfer  ? VS_MPCPU  :
                    mp_crd_xfer  ? VS_MPCRD  :
                    mp_cwr_xfer  ? VS_MPCWR  :
                    cdma_raw_wide ? VS_CDGFX :
                    cdma_gfx_req ? VS_CDGFX  :
                    pdma_req     ? VS_PDMA   : VS_BOOT;
wire [1:0] mn_cli = mn_src==VS_PDMA ? 2'd2 :
                    (mn_src==VS_BOOT || mn_src==VS_MPCPU) ? 2'd0 : 2'd1;

localparam [1:0] VA_IDLE=2'd0, VA_MAIN=2'd1, VA_WALK=2'd2, VA_REL=2'd3;
reg [1:0] va_st;
reg [2:0] wcnt;         // turnos del walker desde el último de main (prioridad ponderada)
reg [3:0] wgap;         // espera una petición física siguiente antes de ceder por inactividad
reg [1:0] g_cli;        // cliente concedido: 0=cpu 1=cdma 2=pdma 3=walker
reg [2:0] g_src;        // subcliente exacto para enrutar el ack sin fan-out
reg [26:2] g_addr;
reg        g_rd, g_we;
reg [31:0] g_din;
reg [ 3:0] g_dsn;
reg        g_wide;
reg        g_copy;
reg [127:0] g_wide_din;
reg [15:0]  g_wide_dsn;
reg        vdma_ok_l;
// El walker tiene deadline de línea en display activo; le damos prioridad 7:1 sobre
// main (CPU/DMA) durante LVBL=1 para reducir el overrun de escenas densas, pero main
// entra 1 de cada 8 turnos para no starvar la pdma (evita el cuelgue). En vblank el
// walker no corre, así que main manda.
wire walk_pri = LVBL & (wcnt != 3'd7);   // turno del walker (salvo cada 8º)
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        va_st<=VA_IDLE; wcnt<=0; wgap<=0; g_cli<=0; g_src<=VS_BOOT;
        g_rd<=0; g_we<=0; g_wide<=0; g_copy<=0;
        vdma_ok_l<=0;
    end else begin
      vdma_ok_l <= vdma_ok;
      case( va_st )
        VA_IDLE: begin
            g_rd<=0; g_we<=0;
            // Durante el drenaje sólo DMA puede seguir recibiendo concesiones:
            // bloquearla aquí impediría que cdma_busy/pdma_busy llegasen a cero.
            // CPU y walker esperan hasta terminar el flush exclusivo.
            if( sl_st==SL_FVDMA ) begin
                if( dma_req ) begin
                    g_addr<=mn_addr; g_rd<=mn_rd; g_we<=mn_we;
                    g_din<=mn_din; g_dsn<=mn_dsn; g_wide<=mn_wide;
                    g_wide_din<=mn_wide_din; g_wide_dsn<=mn_wide_dsn; g_copy<=mn_copy;
                    g_cli<=mn_cli; g_src<=mn_src; va_st<=VA_MAIN;
                end
            end else if( (main_req & walk_req & walk_pri) | (walk_req & ~main_req) ) begin
                g_addr<={wkchar_addr,2'b0}; g_rd<=1'b1; g_we<=1'b0;
                g_cli<=2'd3; g_src<=VS_WALK; va_st<=VA_WALK;
            end else if( main_req ) begin
                g_addr<=mn_addr; g_rd<=mn_rd; g_we<=mn_we; g_din<=mn_din; g_dsn<=mn_dsn;
                g_wide<=mn_wide; g_wide_din<=mn_wide_din; g_wide_dsn<=mn_wide_dsn; g_copy<=mn_copy;
                g_cli<=mn_cli; g_src<=mn_src; va_st<=VA_MAIN;
            end
        end
        VA_MAIN: if( vdma_ok ) begin va_st<=VA_REL; wcnt<=0; wgap<=0; end
        // STICKY GRANT (fix overrun): durante display activo el walker es casi el
        // único cliente del lane (char writes son VBLANK-only). En vez de rebotar
        // IDLE->WALK->REL->IDLE por cada palabra (~4 ciclos de árbitro desperdiciados),
        // mantenemos la concesión al walker: conducimos el lane con sus señales VIVAS
        // (abajo) y solo cedemos en la FASE BAJA (wkchar_rd=0, que el cache exige por
        // deteccion de flanco) a main, o soltamos el lane en vblank. (Validado por codex.)
        VA_WALK: begin
            // Contar transacciones, no ciclos de ok (el cache puede retener ok alto).
            if( vdma_ok && !vdma_ok_l )
                wcnt <= (wcnt==3'd7)?3'd7:wcnt+3'd1;
            // COW inserta varios clocks de metadata/burbuja entre filas físicas.
            // Retener la concesión durante esa pausa permite cumplir el 7:1
            // anunciado; un timeout corto evita bloquear main si terminó el walk.
            if( wkchar_rd ) wgap <= 0;
            else if( wgap != 4'd15 ) wgap <= wgap + 4'd1;
            // Durante display, main obtiene un turno después de siete lecturas.
            // Palette/Character DMA mantienen sus peticiones hasta ok, así que
            // también pueden esperar este límite acotado sin perder el trigger.
            // The mux above this cache lane retains ok until its requester
            // drops.  Do not retag that acknowledgement as main/CDMA while its
            // tail still belongs to the walker.
            if( !wkchar_rd && !vdma_ok && main_req &&
                (wcnt==3'd7 || wgap==4'd15 || !LVBL) ) begin
                g_addr<=mn_addr; g_rd<=mn_rd; g_we<=mn_we; g_din<=mn_din; g_dsn<=mn_dsn;
                g_wide<=mn_wide; g_wide_din<=mn_wide_din; g_wide_dsn<=mn_wide_dsn; g_copy<=mn_copy;
                g_cli<=mn_cli; g_src<=mn_src; va_st<=VA_MAIN;
            end else if( !LVBL && !wkchar_rd && !vdma_ok ) begin
                va_st <= VA_IDLE;   // vblank: soltar el lane para main/DMA
            end
        end
        VA_REL:  if( !vdma_ok ) va_st<=VA_IDLE;     // esperar a que ok baje (solo main)
        default: va_st<=VA_IDLE;
      endcase
    end
end
wire own_main = (va_st==VA_MAIN);
wire own_walk = (va_st==VA_WALK);
wire active   = own_main | own_walk;
assign vdma_lane_idle = (va_st==VA_IDLE) && !vdma_ok;

// Durante own_walk conducimos el lane con las señales VIVAS del walker (sticky grant):
// wkchar_rd baja tras cada ok y vuelve a subir para la palabra siguiente, generando el
// flanco que el cache necesita sin re-arbitrar. own_main sigue usando la peticion latcheada.
assign vdma_addr = own_walk ? wkchar_addr : own_main ? g_addr[26:4] : sdram_a[26:4];
assign vdma_rd   = own_walk ? wkchar_rd   : own_main ? g_rd   : 1'b0;
assign vdma_we   = own_main ? g_we : 1'b0;

wire [31:0] g_din_raw = {g_din[15:0],g_din[31:16]};
wire [ 3:0] g_dsn_raw = {g_dsn[1:0],g_dsn[3:2]};
reg [127:0] vdma_din_r;
reg [ 15:0] vdma_dsn_r;
always @* begin
    vdma_din_r = 0;
    vdma_dsn_r = 16'hffff;
    if( g_copy ) begin
        // Physical COW tile copy: preserve the cache lane's native 128-bit
        // representation exactly, without applying the DMA byte-lane swap.
        vdma_din_r = g_wide_din;
        vdma_dsn_r = 16'h0000;
    end else if( g_wide ) begin
        // The DMA presents bytes in ascending-address order from bit 127 down
        // to bit 0.  The VDMA lane stores four 32-bit words in ascending
        // slices, with the same halfword swap used by the established 32-bit
        // path.
        vdma_din_r[ 31:  0] = {g_wide_din[111: 96],g_wide_din[127:112]};
        vdma_din_r[ 63: 32] = {g_wide_din[ 79: 64],g_wide_din[ 95: 80]};
        vdma_din_r[ 95: 64] = {g_wide_din[ 47: 32],g_wide_din[ 63: 48]};
        vdma_din_r[127: 96] = {g_wide_din[ 15:  0],g_wide_din[ 31: 16]};
        vdma_dsn_r[ 3: 0] = {g_wide_dsn[13:12],g_wide_dsn[15:14]};
        vdma_dsn_r[ 7: 4] = {g_wide_dsn[ 9: 8],g_wide_dsn[11:10]};
        vdma_dsn_r[11: 8] = {g_wide_dsn[ 5: 4],g_wide_dsn[ 7: 6]};
        vdma_dsn_r[15:12] = {g_wide_dsn[ 1: 0],g_wide_dsn[ 3: 2]};
    end else case(g_addr[3:2])
        2'd0: begin vdma_din_r[ 31:  0]=g_din_raw; vdma_dsn_r[ 3: 0]=g_dsn_raw; end
        2'd1: begin vdma_din_r[ 63: 32]=g_din_raw; vdma_dsn_r[ 7: 4]=g_dsn_raw; end
        2'd2: begin vdma_din_r[ 95: 64]=g_din_raw; vdma_dsn_r[11: 8]=g_dsn_raw; end
        2'd3: begin vdma_din_r[127: 96]=g_din_raw; vdma_dsn_r[15:12]=g_dsn_raw; end
    endcase
end
assign vdma_din = vdma_din_r;
assign vdma_dsn = vdma_dsn_r;

// Route ok by the exact latched subclient.  MP_CRD/MP_CWR legitimately complete
// both the metadata transaction and Character DMA; MP_COPY completes only MP.
// This also lets an admitted CPU request finish if cdma/pdma busy changes later.
wire main_ack = own_main & vdma_ok;
wire mp_ack_g = main_ack &&
    (g_src==VS_MPCPU || g_src==VS_MPCOPY ||
     g_src==VS_MPCRD || g_src==VS_MPCWR);
assign wkchar_data = vdma_data;
assign wkchar_ok = (g_src==VS_WALK) & own_walk & vdma_ok;
assign cdma_ok_g = main_ack &&
    (g_src==VS_MPCRD || g_src==VS_MPCWR || g_src==VS_CDGFX);
wire pdma_ok_g = main_ack && g_src==VS_PDMA;
wire cram_ok = main_ack && (g_src==VS_BOOT || g_src==VS_MPCPU);
assign lane_main_ok = mp_ack_g;
wire [31:0] vdma_word =
    g_addr[3:2]==2'd0 ? {vdma_data[ 15:  0],vdma_data[ 31: 16]} :
    g_addr[3:2]==2'd1 ? {vdma_data[ 47: 32],vdma_data[ 63: 48]} :
    g_addr[3:2]==2'd2 ? {vdma_data[ 79: 64],vdma_data[ 95: 80]} :
                        {vdma_data[111: 96],vdma_data[127:112]};
wire [127:0] vdma_line_words = {
    {vdma_data[ 15:  0],vdma_data[ 31: 16]},
    {vdma_data[ 47: 32],vdma_data[ 63: 48]},
    {vdma_data[ 79: 64],vdma_data[ 95: 80]},
    {vdma_data[111: 96],vdma_data[127:112]}
};
wire [31:0] cram_dout = { 16'h0, A[1] ? vdma_word[15:0] : vdma_word[31:16] };

// write-visibility probe: reconstruct the last full char-RAM word the CPU wrote,
// so the walker can read the same word back through rdtile and compare. The CPU
// writes a word as two 16-bit CS2 beats (A[1]=0 high half, A[1]=1 low half).
// Diagnóstico clave: ¿escribe el juego char RAM en DISPLAY ACTIVO (LVBL=1) o solo en
// VBLANK (LVBL=0)? Si hay escrituras en activo, el flush de vblank NO puede darle char
// RAM fresca al walker de ese frame -> hace falta lane compartido. cw_word = high16
// {escrituras en activo}, low16 {escrituras en vblank}.
reg [15:0] cw_cnt_act, cw_cnt_vbl;
reg [31:0] cw_data;                       // DIAG: última palabra char (32b) NO-CERO escrita por CPU
reg [15:0] cw_beat0;                       // beat alto (A[1]=0) retenido para armar la palabra
assign cw_cnt = cw_cnt_act;               // low16 diag = escrituras char en display activo
// Cuenta POR FRAME (antes era acumulativa desde el reset y saturaba enseguida):
// se reinicia al empezar el display activo, asi la barra de diagnostico mide el
// RITMO de escrituras char, que es lo que decide si el walker puede tener un lane
// de solo-lectura propio (0 escrituras en activo) o tiene que compartir el de la CPU.
reg lvbl_cw;
always @(posedge clk) lvbl_cw <= LVBL;
always @(posedge clk) begin
    if( rst ) begin cw_cnt_act <= 0; cw_cnt_vbl <= 0; cw_data <= 0; cw_beat0 <= 0; end
    else if( LVBL & ~lvbl_cw ) begin cw_cnt_act <= 0; cw_cnt_vbl <= 0; end
    else if( cram_ok & cache_wr ) begin   // stores COMPLETADOS (no ciclos de wait)
        if(  LVBL ) cw_cnt_act <= cw_cnt_act + 16'd1;   // LVBL=1 -> display activo
        else        cw_cnt_vbl <= cw_cnt_vbl + 16'd1;   // LVBL=0 -> vblank
        // store 32b = 2 beats (BE: A[1]=0 alto primero, A[1]=1 bajo). Armamos la palabra en
        // el 2º beat y la latcheamos (con su addr) SOLO si es NO-CERO -> probe significativo.
        if( !A[1] ) cw_beat0 <= cache_din[15:0];
        else if( { cw_beat0, cache_din[15:0] } != 32'd0 ) begin
            cw_addr <= sdram_a[26:2];
            cw_data <= { cw_beat0, cache_din[15:0] };
        end
    end
end
// Detector de STALL en HARDWARE: cuando un acceso de CPU (cache_cs & rd|wr) no recibe
// cache_ok en HSTALL ciclos, el árbitro/lane colgó ese acceso. Latcheamos la dirección
// y el estado del árbitro para leerlos por screenshot (el walker sigue corriendo aunque
// la CPU se cuelgue -> la pantalla se actualiza y el diag muestra el estado latcheado).
reg [23:0] hstall_c = 0;
reg        hstuck   = 0;
reg [31:0] hstuck_a = 0;
localparam [23:0] HSTALL = 24'd300000;
always @(posedge clk) begin
    if( rst ) begin hstall_c<=0; hstuck<=0; hstuck_a<=0; end
    else if( hstuck ) begin end   // latched
    else if( cache_cs & (cache_rd | cache_wr) & ~cache_ok ) begin
        hstall_c <= hstall_c + 24'd1;
        if( hstall_c == HSTALL ) begin
            hstuck   <= 1;
            hstuck_a <= A;
        end
    end else hstall_c <= 0;
end
// 32 bits: [31]hstuck; [30:24] snapshot of the gate at the end of blank:
// boundary_arm, quiet_ok, char_idle, dma_idle, cpu_bus_idle, fabric_idle,
// any publication pending.
// [23]previous-frame CPU activity [22]any DMA queue overflow [21]char DMA busy
// [20]palette DMA busy [19:16]saturating queued Character-DMA jobs
// [15]wkchar_rd [14]wkchar_ok [13]cdma_busy [12]pdma_busy [11]sdram_cs
// [10]main_ok [9]vdma_flush [8]main_flush [7]cow_commit
// [6]any publication pending
// [5]char_publish_ready [4]sl_active [3]snap_cpu_freeze [2:0]sl_st
wire snap_quiet_ok     = cram_idle >= SNAP_QUIET;
wire snap_char_idle    = !char_work && !char_go && !char_qoverflow;
wire snap_dma_idle     = !pal_work && !pal_qoverflow && !spr_busy;
wire snap_cpu_bus_idle = !(cpu_cram && (cache_rd || cache_wr)) &&
                         !(cache_cs && (cache_rd || cache_wr));
wire snap_fabric_idle  = (!snap_cpu_freeze || cpu_frozen) &&
                         vdma_lane_idle &&
                         !cow_meta_busy && !mp_busy;
wire [3:0] snap_char_queued = |char_qpending[6:4] ?
                              4'hf : char_qpending[3:0];
always @(posedge clk, posedge rst) begin
    if( rst )
        snap_gate_last <= 0;
    else if( snap_blank_end )
        snap_gate_last <= { snap_boundary_arm, snap_quiet_ok, snap_char_idle,
                            snap_dma_idle, snap_cpu_bus_idle, snap_fabric_idle,
                            snap_publish_pending };
end
assign hstuck_s = { hstuck, snap_gate_last,
                    cpu_ok_last, char_qoverflow | pal_qoverflow,
                    cdma_busy, pdma_busy, snap_char_queued,
                    wkchar_rd, wkchar_ok, cdma_busy, pdma_busy,
                    sdram_cs, main_ok, vdma_flush, main_flush, cow_commit,
                    snap_publish_pending,
                    char_publish_ready, sl_active, snap_cpu_freeze, sl_st };
// fila 6: dirección del acceso atascado (o contadores si no hay stall);
// filas 212..215 (hstuck_s): publicación, CPU/DMA y gate del último blank.
// DIAG probe: fila6 = última palabra char escrita por el CPU (cw_data). El walker relee
// cw_addr por el lane vdma (PRB) y lo saca en dbg_probe -> fila9. Si fila6==fila9 el
// round-trip char (CPU write -> SDRAM/cache -> walker read) es coherente; si no, corrupción.
// DIAG char-DMA: fila6 = {char_go_cnt[15:0], cdma_wr_cnt[15:0]}. char_go_cnt=disparos del
// trigger char-DMA; cdma_wr_cnt=escrituras char completadas por el motor char-DMA. Decisivo:
// go=0 -> trigger no dispara; go>0 & wr=0 -> motor no escribe; ambos>0 & nzread=0 -> persistencia.
reg [15:0] char_go_cnt, cdma_wr_cnt;
// Physical timing telemetry for the remaining intermittent list/Character
// generation mismatch.  MAME's Character trigger follows the last accepted
// Sprite trigger by 211..348 us, but the SH-2 in the FPGA also sees real SDRAM
// stalls.  Measure that interval instead of assuming the software-model timing,
// and count the two events that can collapse game scheduling: a snapshot freeze
// spanning another vblank and a publication retry.
reg [19:0] spr_char_gap, max_spr_char_gap;
reg        spr_char_wait;
reg [ 7:0] freeze_cross_count, snapshot_retry_count;
// Ranking probe.  Tile 3a40 is loaded once immediately before the ranking and
// the old Character atlas produces a visibly different glyph.  Capture one
// 30-bit slice plus the physical bank when that wide write is acknowledged.
// One slice is sufficient here because every 32-bit chunk differs between the
// two atlases, and avoids routing a 128-bit XOR through the crowded 96-MHz
// region.  game.v exposes this word on diagnostic row 5:
// Capture logical word 1 (bytes +4..+7), whose expected value is non-zero,
// from the data actually latched by the lane arbiter:
//   [31] hit, [30] physical target (1=shadow), [29:0] g_wide_din[93:64].
reg [31:0] rank_write_probe;
// Sequence probe for intermittent ranking loads.  rank_go_seq is the internal
// activation counter; the displayed word packs prefetch completion, the
// activation that prefetched the focal command, the activation that physically
// wrote its focal row, and the command index.  This is diagnostic-only state
// and does not feed any control path.
reg [7:0] rank_req_seq, rank_go_seq, rank_done_seq;
reg [6:0] rank_active_seq, rank_target_seq;
reg       rank_overflow_sticky;
reg [6:0] rank_pf_target_seq;
reg       rank_pf_target_hit, cdma_list_busy_l;
wire      cdma_pf_target;
wire [7:0] cdma_pf_index;
wire [2:0] cdma_pf_cmp;
wire [31:0] cdma_pf_sig;
reg  [2:0] rank_cpu_match_pending, rank_cpu_touched;
reg  [2:0] rank_cpu_match_last;
reg  [2:0] rank_pf_stage;
reg [11:0] rank_diag_list;
reg        rank_list_work_last;
reg [31:0] rank_cpu_d1, rank_cpu_d2, rank_cpu_d3;
reg [31:0] rank_cpu_sig_pending;
reg [31:0] rank_cpu_sig_target, rank_pf_sig_target;
reg [6:0]  max_char_qpending;
// HSTALLADDR diagnostic.  The previous physical run proved that hstuck is
// latched but did not expose the retained CPU address.  Keep the functional
// datapath untouched and use the two ranking rows only for:
//   row5: exact SH-2 address stalled for more than HSTALL clocks;
//   row6: [31] hstuck, [30:24] maximum queue depth, [23:17] current depth,
//         [16] list lock, [15:0] number of dispatched character-DMA jobs.

// trigger: characterdma_w offset1 (ppu 0x4c) bit6 activates. list word addr =
// {high6 = this write [5:0], source16 = mmr[0x4b] (low half of the 0x94 reg)}.
`ifdef CPS3_NOCDMA
wire        char_req  = 1'b0;   // sim-only: skip char-DMA to reach palette DMA
`else
wire        char_req  = ppu_wr && ppu_idx==7'h4c && cache_din[6] && !cache_dsn[0];
`endif
wire [21:0] char_list = { cache_din[5:0], mmr[7'h4b][15:0] };
wire        char_qgo;
wire [21:0] char_q_list;
wire        char_go = char_qgo;
wire [21:0] char_run_list = char_q_list;
wire        char_work;
wire        char_qwork;
wire        char_qoverflow;
wire [6:0]  char_qpending;
wire [4:0]  cdma_queue_pending;

`ifdef CPS3_NOCDMA
assign char_qgo=1'b0;
assign char_q_list=22'd0;
assign char_work=1'b0;
assign char_qwork=1'b0;
assign char_qoverflow=1'b0;
assign char_qpending=7'd0;
`else
jtcps3_dma_queue u_char_queue(
    .rst        ( rst            ),
    .clk        ( clk            ),
    .req        ( char_req       ),
    .req_addr   ( char_list      ),
    // Queue triggers only until their command list has been snapshotted.
    // Physical decompression is deliberately independent and may continue.
    .engine_busy( cdma_list_busy     ),
    .go         ( char_qgo       ),
    .run_addr   ( char_q_list    ),
    .work       ( char_qwork     ),
    .overflow   ( char_qoverflow ),
    .pending    ( char_qpending  )
);
assign char_work = char_qwork | cdma_work;
`endif

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        spr_char_gap         <= 0;
        max_spr_char_gap     <= 0;
        spr_char_wait        <= 0;
        freeze_cross_count   <= 0;
        snapshot_retry_count <= 0;
    end else begin
        if( slist_go ) begin
            spr_char_gap  <= 0;
            spr_char_wait <= 1;
        end else if( spr_char_wait && spr_char_gap != 20'hfffff )
            spr_char_gap <= spr_char_gap + 20'd1;

        // char_req is the CPU register write, so this measures the causal gap
        // before queueing/decompression can add any further latency.
        if( char_req && (spr_char_wait || slist_go) ) begin
            if( (slist_go ? 20'd0 : spr_char_gap) > max_spr_char_gap )
                max_spr_char_gap <= slist_go ? 20'd0 : spr_char_gap;
            spr_char_wait <= 0;
        end

        if( snap_blank_start && snap_cpu_freeze &&
            freeze_cross_count != 8'hff )
            freeze_cross_count <= freeze_cross_count + 8'd1;
        if( slist_retry && snapshot_retry_count != 8'hff )
            snapshot_retry_count <= snapshot_retry_count + 8'd1;
    end
end

// Once the active DMA has prefetched its command list, allow the SH-2 to
// construct the next generation in that same list window while decompression
// continues from MLAB.  Close the window immediately at its trigger and keep
// it closed until the queued job has itself prefetched, so at most one pending
// reuse of the list can exist and no command buffer is overwritten.
wire char_list_lock = char_req || char_go || cdma_list_busy ||
                      (char_qpending!=0);
wire [6:0] char_pending_total =
    char_qpending + {2'd0,cdma_queue_pending};
wire cpu_cram_next_list = cache_wr &&
    ((sdram_a[22:2] - char_run_list) < 22'd4096);
// Palette DMA only shares the physical VDMA lane; it neither reads nor writes
// Character RAM.  Let the normal lane arbiter serialize both clients instead
// of stalling the SH-2 asset scheduler for the complete physical palette job.
assign cpu_cram = cache_cs & cram_cs &&
                  (!char_work ||
                   (!char_list_lock && cpu_cram_next_list));
// Preserve the exact stuck address when there is one.  Otherwise row 5 carries
// {vblanks crossed while frozen, retries, max Sprite->Character gap / 16 clocks}.
// This is diagnostic-only and does not feed any control path.
assign cw_word = hstuck ? hstuck_a :
                 { freeze_cross_count, snapshot_retry_count,
                   max_spr_char_gap[19:4] };
assign rank_cmd_word = { hstuck, max_char_qpending, char_pending_total,
                         char_list_lock, char_go_cnt };

jtcps3_dma_char #(.WIDE_WRITE(1),.COW_ENABLE(1)) u_dma_char(
    .rst        ( rst        ),
    .clk        ( clk        ),
    .go         ( char_go    ),
    .list_address(char_run_list),
    .busy       ( cdma_busy  ),
    .work       ( cdma_work  ),
    .list_busy  ( cdma_list_busy ),
    .queue_pending( cdma_queue_pending ),
    .sdram_addr ( cdma_addr  ),
    .sdram_rd   ( cdma_rd    ),
    .sdram_wr   ( cdma_we    ),
    .sdram_din  ( cdma_din   ),
    .sdram_dsn  ( cdma_dsn   ),
    .sdram_data ( vdma_word  ),
    .sdram_line_data( vdma_line_words ),
    .sdram_ok   ( cdma_ok_g ),  // ok latcheado (g_cli==cdma)
    .wide_addr  ( cdma_wide_addr ),
    .wide_wr    ( cdma_wide_we   ),
    .wide_din   ( cdma_wide_din  ),
    .wide_dsn   ( cdma_wide_dsn  ),
    .wide_ok    ( cdma_ok_g       ),
    .wide_tile  ( cdma_wide_tile  ),
    .cow_copy_req ( cdma_copy_req  ),
    .cow_copy_tile( cdma_copy_tile ),
    .cow_copy_done( cdma_copy_done ),
    .dbg_test   ( cdma_test  ),
    .dbg_pf_target( cdma_pf_target ),
    .dbg_pf_index ( cdma_pf_index  ),
    .dbg_pf_cmp   ( cdma_pf_cmp    ),
    .dbg_pf_sig   ( cdma_pf_sig    )
);
// DIAG char-DMA: contadores de actividad (fila6). Saturan a 0xffff.
always @(posedge clk) begin
    if( rst ) begin
        char_go_cnt <= 0; cdma_wr_cnt <= 0;
        rank_write_probe <= 0;
        rank_req_seq <= 0; rank_go_seq <= 0; rank_done_seq <= 0;
        rank_active_seq <= 0; rank_target_seq <= 0;
        rank_overflow_sticky <= 0;
        rank_pf_target_seq <= 0;
        rank_pf_target_hit <= 0; cdma_list_busy_l <= 0;
        char_list_work_pending <= 0; char_list_work_active <= 0;
        rank_cpu_match_pending <= 0; rank_cpu_touched <= 0;
        rank_cpu_match_last <= 0; rank_pf_stage <= 0; rank_diag_list <= 0;
        rank_list_work_last <= 0;
        rank_cpu_d1 <= 0; rank_cpu_d2 <= 0; rank_cpu_d3 <= 0;
        rank_cpu_sig_pending <= 0;
        rank_cpu_sig_target <= 0; rank_pf_sig_target <= 0;
        max_char_qpending <= 0;
    end
    else begin
        cdma_list_busy_l <= cdma_list_busy;
        if( char_pending_total > max_char_qpending )
            max_char_qpending <= char_pending_total;
        if( char_go ) begin
            char_list_work_active  <= char_list_work_pending;
            char_list_work_pending <= 0;
            if( char_go_cnt+16'd1==16'd2329 ) begin
`ifdef SIMULATION
                $display("RANKSIG target go=%0d touched=%03b d1=%08x d2=%08x d3=%08x",
                         char_go_cnt+1'b1,rank_cpu_touched,
                         rank_cpu_d1,rank_cpu_d2,rank_cpu_d3);
`endif
                if( rank_cpu_touched==3'b111 )
                    rank_cpu_sig_target <= rank_cpu_sig_pending;
                else
                    rank_cpu_sig_target <=
                        {24'hc0de00,5'd0,rank_cpu_touched};
            end
            if( rank_cpu_touched==3'b111 ) begin
                rank_cpu_match_last[0] <= 1;
                if( rank_cpu_match_pending[2:1]==2'b11 ) begin
                    rank_cpu_match_last[1] <= 1;
                    if( rank_cpu_match_pending[0] )
                        rank_cpu_match_last[2] <= 1;
                    // d1+d2 is unique in the complete ranking trace.  Capture
                    // the job metadata here so later activations cannot erase
                    // the focal evidence before a screenshot is taken.
                    rank_diag_list <= char_run_list[11:0];
                    rank_list_work_last <= char_list_work_pending;
                end
            end
            rank_cpu_match_pending <= 0;
            rank_cpu_touched <= 0;
            rank_cpu_sig_pending <= 0;
        end else if( slist_valid && cram_ok && cache_wr &&
                     cpu_cram_next_list ) begin
            char_list_work_pending <= 1;
        end
        if( !char_go && cram_ok && cache_wr && A[1] ) begin
            case( sdram_a[22:2] )
                22'h469: begin
                    rank_cpu_touched[2] <= 1;
                    rank_cpu_d1 <= {cw_beat0,cache_din[15:0]};
                    rank_cpu_sig_pending <= {cw_beat0,cache_din[15:0]};
                    rank_cpu_match_pending[2] <=
                        {cw_beat0,cache_din[15:0]}==32'h0040001f;
                end
                22'h46a: begin
                    rank_cpu_touched[1] <= 1;
                    rank_cpu_d2 <= {cw_beat0,cache_din[15:0]};
                    rank_cpu_sig_pending <= rank_cpu_sig_pending ^
                        {cw_beat0[8:0],cache_din[15:0],cw_beat0[15:9]};
                    rank_cpu_match_pending[1] <=
                        {cw_beat0,cache_din[15:0]}==32'h00074800;
                end
                22'h46b: begin
                    rank_cpu_touched[0] <= 1;
                    rank_cpu_d3 <= {cw_beat0,cache_din[15:0]};
                    rank_cpu_sig_pending <= rank_cpu_sig_pending ^
                        {cw_beat0[2:0],cache_din[15:0],cw_beat0[15:3]};
                    rank_cpu_match_pending[0] <=
                        {cw_beat0,cache_din[15:0]}==32'h005f4c18;
                end
                default:;
            endcase
        end
        if( char_go ) begin
            rank_go_seq <= rank_go_seq + 8'd1;
            rank_active_seq <= rank_go_seq[6:0] + 7'd1;
        end
        if( cdma_list_busy_l && !cdma_list_busy ) begin
            rank_req_seq <= rank_req_seq + 8'd1;
            rank_pf_stage <= rank_pf_stage | cdma_pf_cmp;
            if( char_go_cnt==16'd2329 )
                rank_pf_sig_target <= cdma_pf_sig;
        end
        if( cdma_pf_target ) begin
            rank_pf_target_hit <= 1;
            rank_pf_target_seq <= rank_active_seq;
            rank_done_seq <= cdma_pf_index;
        end
        if( char_qoverflow )
            rank_overflow_sticky <= 1;
        if( char_go && char_go_cnt != 16'hffff ) char_go_cnt <= char_go_cnt + 16'd1;
        if( cdma_wide_we && cdma_ok_g && cdma_wr_cnt != 16'hffff )
            cdma_wr_cnt <= cdma_wr_cnt + 16'd1;
        if( mp_cwr_xfer && lane_main_ok &&
            mp_tile==15'h3a40 && g_addr[7:4]==4'd1 ) begin
            rank_write_probe <= {
                1'b1, mp_bank, g_wide_din[93:64]
            };
            rank_target_seq <= rank_active_seq;
        end
    end
end

// ---- M2 palette-DMA: loads BGR555 colours (with fade) from GFX into palette RAM.
// Registers 0x040c00a0-af arrive as CS2 16-bit beats captured into mmr halfwords
// (big-endian: the low address = high halfword):
//   source(0xa0)= {mmr[0x50],mmr[0x51]}   dest(0xa4)= {mmr[0x52],mmr[0x53]}
//   fade(0xa8)  = {mmr[0x54],mmr[0x55]}    length(0xac hi half) = mmr[0x56]
// Trigger = write to 0xae (ppu 0x57) bit1 ; that write's bit0 is length bit16.
//
// MAME performs the copy synchronously and accepts a new trigger even while
// the shared 100-us status bit is still set.  The FPGA engine is asynchronous
// and Red Earth has bursts whose minimum service times overlap.  Queue the
// complete register image so no palette generation is dropped or later read
// from live MMRs.
wire        pal_req   = ppu_wr && ppu_idx==7'h57 &&
                        cache_din[1] && !cache_dsn[0];
wire [31:0] pal_src32 = { mmr[7'h50], mmr[7'h51] };
wire [31:0] pal_dst32 = { mmr[7'h52], mmr[7'h53] };
wire [31:0] pal_fade  = { mmr[7'h54], mmr[7'h55] };
wire [16:0] pal_len   = { cache_din[0], mmr[7'h56] };
wire [91:0] pal_req_desc = { pal_src32[25:0], pal_dst32[16:0],
                             pal_len, pal_fade };
wire        pal_go;
wire [91:0] pal_run_desc;
wire        pal_qwork;
wire        pal_qoverflow;
wire [6:0]  pal_qpending;
wire        pal_work = pal_qwork | pdma_busy;
wire [25:0] pal_run_src;
wire [16:0] pal_run_dst;
wire [16:0] pal_run_len;
wire [31:0] pal_run_fade;
assign {pal_run_src,pal_run_dst,pal_run_len,pal_run_fade} = pal_run_desc;
wire        pdma_we;
wire [16:0] pdma_pal_addr;
wire [15:0] pdma_pal_din;
wire        cpu_pal_access = cache_cs & pal_cs & (cache_rd | cache_wr);
wire        pdma_pal_ready;
wire        pal_ok;
wire [15:0] pal_cpu_read;
p015_sparse_bridge u_pal_bridge(
 .clk(clk),.rst(pal_cold_reset),.cpu_access(cpu_pal_access&&pal_allow),.cpu_write(cache_wr),
 .cpu_addr(A[17:1]),.cpu_data(cache_din[15:0]),.cpu_dsn(cache_dsn[1:0]),
 .cpu_ack(pal_ok),.cpu_rdata(pal_cpu_read),
 .dma_valid(pdma_we&&pal_allow),.dma_addr(pdma_pal_addr),.dma_data(pdma_pal_din),.dma_ready(pdma_pal_ready),
 .src_valid(pal_valid),.src_write(pal_write),.src_addr(pal_addr),.src_data(pal_din),.src_mask(pal_we),
 .src_ready(pal_ready),.src_done(pal_done),.src_fault(pal_fault),.terminal_fault(pal_terminal),
 .src_result(pal_dout),.bridge_fault(pal_bridge_fault)
);

jtcps3_dma_queue #(.AW(92),.DEPTH(64),.PW(6)) u_pal_queue(
    .rst        ( rst           ),
    .clk        ( clk           ),
    .req        ( pal_req       ),
    .req_addr   ( pal_req_desc  ),
    .engine_busy( pdma_busy     ),
    .go         ( pal_go        ),
    .run_addr   ( pal_run_desc  ),
    .work       ( pal_qwork     ),
    .overflow   ( pal_qoverflow ),
    .pending    ( pal_qpending  )
);

jtcps3_dma_pal u_dma_pal(
    .rst        ( rst        ),
    .clk        ( clk        ),
    .go         ( pal_go     ),
    .src        ( pal_run_src  ),
    .dest       ( pal_run_dst  ),
    .len        ( pal_run_len  ),
    .fade       ( pal_run_fade ),
    .busy       ( pdma_busy  ),
    .sdram_addr ( pdma_addr  ),
    .sdram_rd   ( pdma_rd    ),
    .sdram_data ( vdma_word  ),
    .sdram_line_data( vdma_line_words ),
    .sdram_ok   ( pdma_ok_g ),   // ok latcheado (g_cli==pdma)
    .pal_addr   ( pdma_pal_addr ),
    .pal_we     ( pdma_we    ),
    .pal_din    ( pdma_pal_din  ),
    .pal_ready  ( pdma_pal_ready )
);

// CPS3 SCU decryption path (see modules/.../sh7604_bsc_dbus_marker).
// cache_dbus_rd (BUS_DBUS_RD) is high ONLY for SH-2 on-chip DMAC external
// reads; normal CPU fetches AND CPU data reads go through the cache (CBUS)
// with cache_dbus_rd=0 and are decrypted by the wrapper (cps3_bios_rd /
// cps3_simm_rd, gated by !bus_dbus_rd). So here we only special-case DMAC
// reads:
//   - BIOS DMAC reads must stay RAW: the flash-command table (0xAA/0x55/
//     0x90/0xF0 at BIOS 0x1ff00) is stored in the clear and the DMAC copies
//     it verbatim to the SIMM flash. Applying the SCU XOR here corrupted
//     0xAAAAAAAA -> a26aa26a and the flash never entered autoselect
//     ("Not enough memory"). We only undo the download swap16 to expose the
//     raw ROM bytes.
//   - Program-SIMM DMAC reads also stay raw.  MAME's dma_callback explicitly
//     removes the flash1_r/flash2_r XOR to model this hardware bypass.
function automatic [15:0] cps3_rol16(input [15:0] v, input integer n);
    cps3_rol16 = (v<<n) | (v>>(16-n));
endfunction
function automatic [31:0] cps3_swap16dw(input [31:0] v);
    cps3_swap16dw = { v[23:16], v[31:24], v[7:0], v[15:8] };
endfunction
function automatic [15:0] cps3_rotxor(input [15:0] val, input [15:0] xv);
    reg [15:0] r;
    begin
        r = val + cps3_rol16(val,2);
        cps3_rotxor = cps3_rol16(r,4) ^ (r & (val ^ xv));
    end
endfunction
function automatic [31:0] cps3_mask(input [31:0] addr, input [31:0] k1, input [31:0] k2);
    reg [31:0] ax; reg [15:0] v;
    begin
        ax = addr ^ k1;
        v  = ax[15:0] ^ 16'hffff;
        v  = cps3_rotxor(v, k2[15:0]);
        v  = v ^ ax[31:16] ^ 16'hffff;
        v  = cps3_rotxor(v, k2[31:16]);
        v  = v ^ ax[15:0] ^ k2[15:0];
        cps3_mask = { v, v };
    end
endfunction

// The SH-2 DMAC bypasses CPS3 encryption on real hardware.  CPU reads and
// instruction fetches are decrypted by the jtsh7604 wrapper, while a DMAC
// program-SIMM read must therefore leave this module as raw flash data.
// BIOS DMAC byte ordering remains the one special case handled here, for every
// crypt mode (SFIII2 uses ALT).
wire [31:0] dec_msk = cps3_mask({5'd0, A[26:2], 2'b00}, key1, key2);

wire [31:0] sdram_dout = sdram16 ?
    { 16'h0, A[1] ? main_data[15:0] : main_data[31:16] } :
    bios_cs ? (cache_dbus_rd ? cps3_swap16dw(main_data)   : main_data) :
    (prog_cs | prog2_cs) ? main_data :
    main_data;

wire sdram_ok = (main_rd | main_we) & main_ok;

// ----------------------------------------------------------- IRQ control
// IRQ12 = vblank, IRQ10 = char/palette DMA done (MAME uses ~100us)
reg        irq12, irq10;
reg        LVBL_l;
wire [3:0] irl_n = irq12 ? 4'b0011 :     // level 12
                   irq10 ? 4'b0101 :     // level 10
                           4'b1111;

// MAME exposes Character/Palette DMA busy for 100 us and then raises IRQ10.
// Keep that software-visible timing independent from the physical Character
// decompressor: char_work remains the real interlock for Character RAM, COW
// publication and queued jobs.  Mirroring char_work into dma_status delays the
// SH-2 asset scheduler by whole frames under SDRAM contention.
`ifdef JTFRAME_SDRAM96
localparam [13:0] DMA_TICKS = 14'd9600;  // 100 us at 96 MHz
`else
localparam [13:0] DMA_TICKS = 14'd4800;  // 100 us at 48 MHz
`endif
reg  [13:0] dma_cnt;
reg         char_busy, pal_busy, spr_busy;
reg         char_status_req_l, pal_status_req_l;
reg  [ 8:0] spr_cnt;
`ifdef JTFRAME_SDRAM96
localparam [8:0] SPR_DMA_TICKS = 9'd383; // MAME: 4 us at 96 MHz
`else
localparam [8:0] SPR_DMA_TICKS = 9'd191; // 4 us at 48 MHz
`endif
reg [255:0] gscroll_bank0, gscroll_bank1;
reg [511:0] tmap_bank0, tmap_bank1;
reg [  7:0] zoomx_bank0, zoomx_bank1;
reg [  7:0] zoomy_bank0, zoomy_bank1;
reg [  7:0] zoomx_pending, zoomy_pending;
wire snap_view_bank = snap_candidate_view ? ~snap_active_bank : snap_active_bank;
assign gscroll_flat = snap_view_bank ? gscroll_bank1 : gscroll_bank0;
assign tmap_regs_flat = snap_view_bank ? tmap_bank1 : tmap_bank0;
// The FPGA may coalesce several software triggers while it publishes one
// immutable list.  Keep the active zoom tied to that published generation;
// advancing it from the live MMR every physical field applies a new transform
// to an old list and produces severe clipping/corruption.  Prescan receives
// the opposite bank explicitly, but only the atomic list commit flips active.
assign zoomx_b = snap_active_bank ? zoomx_bank1 : zoomx_bank0;
assign zoomy_b = snap_active_bank ? zoomy_bank1 : zoomy_bank0;
assign zoomx_candidate = snap_active_bank ? zoomx_bank0 : zoomx_bank1;
assign zoomy_candidate = snap_active_bank ? zoomy_bank0 : zoomy_bank1;

wire        ack_wr  = cache_cs & cache_wr & ack_cs;
wire        ppu_wr  = cache_cs & cache_wr & ppu_cs;
// PPU 16-bit register index (byte offset / 2)
wire [ 6:0] ppu_idx = A[7:1];

`ifdef SIMULATION
// Track A trace: full SIMM1 interaction (why "not enough memory"?)
reg [26:0] last_prd = ~27'd0;
reg [26:0] last_idrd = ~27'd0;
reg        lvbl_l = 0;
reg [15:0] ss_wr_cnt = 0;
reg [15:0] ss_txt_cnt = 0;   // non-space bytes written to the SS tilemap region (text)
reg [15:0] ss_wide_cnt = 0;  // non-space map writes at tile-col>=8 (real centred text, not col-0 fill)
reg [15:0] dpal_cnt = 0;     // direct colourram writes this frame
reg [11:0] frame_no = 0;
reg [11:0] last_tptr_f = 12'hfff;
reg        int_ok_d = 0;
reg        cdma_busy_l = 0;
reg [23:0] cdma_bytes = 0;
reg [22:0] cdma_first_dest = 0;
reg in_hipc = 0;
// detector de acceso a memoria ATASCADO: si la CPU pide un acceso (cache_cs &
// rd|wr) y cache_ok no llega en STALL_LIM ciclos, el árbitro/lane colgó el acceso.
// Volcamos el estado del árbitro vdma para diagnosticar.
reg [23:0] stall_c = 0;
localparam [23:0] STALL_LIM = 24'd100000;
always @(posedge clk) begin
    if( cache_cs & (cache_rd | cache_wr) & ~cache_ok ) begin
        stall_c <= stall_c + 24'd1;
        if( stall_c == STALL_LIM ) begin
            $display("[STALL] acceso atascado @pc=%08x A=%08x  va_st=%0d own_main=%b own_walk=%b vdma_rd=%b vdma_we=%b vdma_ok=%b",
                u_cpu.u_cpu.core.PC, A, va_st, own_main, own_walk, vdma_rd, vdma_we, vdma_ok);
            $display("[STALL] cram_cs=%b cache_rd=%b cache_wr=%b cache_ok=%b cram_ok=%b sdram_cs=%b cpu_req=%b walk_req=%b wkchar_rd=%b wkchar_ok=%b cdma_busy=%b pdma_busy=%b",
                cram_cs, cache_rd, cache_wr, cache_ok, cram_ok, sdram_cs, cpu_req, walk_req, wkchar_rd, wkchar_ok, cdma_busy, pdma_busy);
            $finish;
        end
    end else stall_c <= 0;
    if( u_cpu.u_cpu.core.PC >= 32'h0600_2000 && u_cpu.u_cpu.core.PC < 32'h0600_f000 ) begin
        if( !in_hipc ) begin in_hipc <= 1;
            $display("[HIPC] frame=%0d pc=%08x", frame_no, u_cpu.u_cpu.core.PC); end
    end else in_hipc <= 0;
    // M2 char-DMA activity: trigger, bytes written, completion
    cdma_busy_l <= cdma_busy;
    if( char_go ) $display("[CDMA] trigger list=%06x (src16=%04x hi=%02x)", char_list, mmr[7'h4b][15:0], cache_din[5:0]);
    // sprite-list snapshot debugging: every write to reg 0x80 halfwords + trigger
    if( ppu_wr && (ppu_idx==7'h40 || ppu_idx==7'h41) )
        $display("[SPRW] idx=%02x din=%04x dsn=%b prev=%04x", ppu_idx, cache_din[15:0], cache_dsn, mmr[ppu_idx]);
    if( slist_go ) $display("[SLGO] frame=%0d", frame_no);
    if( sldma_busy_l && !sldma_busy ) $display("[SLDONE] frame=%0d", frame_no);
    if( pal_go )  $display("[PALDMA] src=%08x dest=%05x len=%0d fade=%08x pending=%0d",
                           {6'd0,pal_run_src},pal_run_dst,pal_run_len,
                           pal_run_fade,pal_qpending);
    if( ppu_wr && ppu_idx>=7'h50 && ppu_idx<=7'h57 )
        $display("[PALREG] idx=%02x din=%08x dsn=%x", ppu_idx, cache_din, cache_dsn);
    if( cache_cs && cache_wr && pal_cs ) dpal_cnt <= dpal_cnt + 16'd1; // count direct palette writes
    if( cache_cs && cache_wr && pal_cs && cache_din[15:0]!=16'd0 )  // NON-ZERO colour writes (any address)
        $display("[DPAL] addr=%05x din=%04x", A[17:1], cache_din[15:0]);
    if( cdma_we && vdma_ok ) begin
        if( cdma_bytes==24'd0 ) cdma_first_dest <= u_dma_char.dest;
        cdma_bytes <= cdma_bytes + 24'd1;
    end
    if( cdma_busy_l && !cdma_busy ) begin
        $display("[CDMA] done: %0d bytes, first_dest=%06x", cdma_bytes, cdma_first_dest);
        cdma_bytes <= 24'd0;
    end
    // flash command writes to the program SIMM (PC shows if code runs from
    // CS0 BIOS 0x00xxxxxx or CS3 SIMM1 0x06xxxxxx)
    if( flashw_cs && prog_cs )
        $display("[FLWR] PC=%08x addr=%07x data=%08x st=%0d",
                 u_cpu.u_cpu.core.PC, {A[26:2],2'b00}, cache_din,
                 prog_cs ? fl_prog1_st : fl_prog2_st);
    // per-frame boot monitor: PC + SS-RAM write count. Shows if the boot keeps
    // progressing (PC changing) and whether it writes the WARNING text to SS RAM.
    lvbl_l <= LVBL;
    if( ss_we ) ss_wr_cnt <= ss_wr_cnt + 16'd1;
    // count non-space text bytes written to the tilemap region (ss_addr<0x2000)
    if( ss_we && ss_addr < 15'h2000 && ss_din!=8'h20 && ss_din!=8'h00 && ss_din!=8'hff )
        ss_txt_cnt <= ss_txt_cnt + 16'd1;
    // count real centred-text writes (tile-col>=8 within a row): distinguishes the
    // "RED EARTH" string from the col-0 boot fill. ss_addr[6:0]=byte-in-row=col*2+sel.
    if( ss_we && ss_addr < 15'h2000 && ss_addr[6:0] >= 7'h10 && ss_din!=8'h20 && ss_din!=8'h00 && ss_din!=8'hff )
        ss_wide_cnt <= ss_wide_cnt + 16'd1;
    // dump WHERE the CPU writes the real centred text (col>=8) once it appears, to
    // confirm the CPU writes "RED EARTH" tiles spread across a row (not the col-0 fill).
    if( ss_we && ss_addr < 15'h2000 && ss_addr[6:0] >= 7'h10 && frame_no>=12'd140 && ss_din!=8'h20 && ss_din!=8'h00 && ss_din!=8'hff )
        $display("[SSWR] f=%0d addr=%04x din=%02x", frame_no, ss_addr, ss_din);
    // Does the game's IRQ12 (vblank) / IRQ10 (DMA) handler actually RUN? It acks by
    // writing 0x0510xxxx. If irq12 sets each frame but is never acked, the handler is
    // not running -> no per-frame scene advance (would look exactly like our stuck state).
    if( ack_wr && A[17:16]==2'b00 ) $display("[IRQACK] f=%0d irq12 pc=%08x", frame_no, u_cpu.u_cpu.core.PC);
    if( ack_wr && A[17:16]==2'b01 ) $display("[IRQACK] f=%0d irq10 pc=%08x", frame_no, u_cpu.u_cpu.core.PC);
    // task-pointer trace: the main loop reads MOV.L @R9,R0 with R9=0x0205190c.
    // MAME's advances 0202186c->020214ac->...->0202182c over frames 40-160 (scene
    // progresses). If ours is stuck, the scene never advances = the divergence.
    if( cache_cs && cache_rd && A[26:0]==27'h0205190e && frame_no != last_tptr_f ) begin
        last_tptr_f <= frame_no;
        $display("[TPTR] f=%0d din=%08x", frame_no, cpu_din);
    end
    // I/O read trace: what does the game read from I/O during the game frames?
    // Compare vs MAME (dma_status 0x040c000c -> 00010000, inputs 0x05000000 -> ffffffff).
    int_ok_d <= int_ok;
    if( int_ok && !int_ok_d && frame_no>=12'd47 && frame_no<=12'd53
        && int_cs && !ssram_cs && !pal_cs && !prog_cs && !gfxfl_cs )
        $display("[IORD] f=%0d A=%07x val=%08x", frame_no, {A[26:1],1'b0}, int_dout);
    if( !LVBL && lvbl_l ) begin
        frame_no <= frame_no + 12'd1;
        $display("[SSREG] frame=%0d vscroll=%04x hscroll=%04x palbase=%02x", frame_no, ss_vscroll, ss_hscroll, ss_palbase);
        $display("[FRAME %0d] PC=%08x ss_writes=%0d ss_text=%0d wide=%0d dpal=%0d sspalbase=%02x", frame_no, u_cpu.u_cpu.core.PC, ss_wr_cnt, ss_txt_cnt, ss_wide_cnt, dpal_cnt, ss_palbase);
        ss_wr_cnt   <= 16'd0;
        ss_txt_cnt  <= 16'd0;
        ss_wide_cnt <= 16'd0;
        dpal_cnt    <= 16'd0;
    end
    if( ppu_wr && ppu_idx==7'h44 )
        $display("[GFXBANK] din=%04x (gfx_bank=%0d present=%b)", cache_din[15:0], mmr[7'h44][5:0]-6'd2, gfx_present);
    // GFX flash command writes: does the FSM advance with the lane-aware cmd?
    if( flashw_cs && gfxfl_cs )
        $display("[GFXFL] addr=%07x cmd=%02x st=%0d bank=%0d", {A[26:2],2'b00}, gfx_cmd, fl_gfx_st, gfx_bank);
    // GFX autoselect ID reads: 16-bit CS2 beats, check the halfword per A[1].
    if( cache_cs && cache_ok && cache_rd && gfxfl_cs )
        $display("[GFXRD] addr=%07x A1=%b gfx_id=%b dma=%b din16=%04x present=%b",
                 {A[26:2],2'b00}, A[1], gfx_id, cache_dbus_rd, cpu_din[15:0], gfx_present);
    // autoselect ID reads: capture the REAL value delivered to the DMAC/CPU at
    // the completion handshake (cache_ok), which is what actually gets latched.
    if( cache_cs && cache_ok && cache_rd && prog_cs && prog_id ) begin
        last_idrd <= {A[26:2],2'b00};
        $display("[IDRD] addr=%07x dma=%b A42=%0d cpu_din=%08x dec_msk=%08x",
                 {A[26:2],2'b00}, cache_dbus_rd, A[4:2], cpu_din, dec_msk);
    end
end
`endif

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        irq12 <= 0; irq10 <= 0; LVBL_l <= 0;
        char_busy <= 0; pal_busy <= 0; spr_busy <= 0;
        char_status_req_l <= 0;
        pal_status_req_l <= 0;
        gscroll_bank0 <= 0; gscroll_bank1 <= 0;
        tmap_bank0 <= 0; tmap_bank1 <= 0;
        zoomx_bank0 <= 8'h40; zoomx_bank1 <= 8'h40;
        zoomy_bank0 <= 8'h40; zoomy_bank1 <= 8'h40;
        zoomx_pending <= 8'h40; zoomy_pending <= 8'h40;
        dma_cnt <= 0; spr_cnt <= 0;
    end else begin
        LVBL_l <= LVBL;
`ifdef CPS3_NOIRQ12
        // diagnostico: sin IRQ12 en los primeros frames
        if( !LVBL && LVBL_l && frame_gate ) irq12 <= 1;
`else
        if( !LVBL && LVBL_l ) irq12 <= 1;                // vblank start
`endif
        if( ack_wr && A[17:16]==2'b00 ) irq12 <= 0;      // 0x05100000
        if( ack_wr && A[17:16]==2'b01 ) irq10 <= 0;      // 0x05110000
        // sprite-list DMA trigger = 9->8 pattern on the low nibble (MAME
        // spritedma_w). Snapshots gscroll and fires the display-list copy.
        if( slist_go ) begin
            spr_busy <= 1;
            spr_cnt <= SPR_DMA_TICKS;
            // Start the logical generation with the current value.  Static
            // frames therefore inherit it without waiting for guessed timing;
            // any causal post-trigger writes below replace the corresponding
            // component before the quiet-boundary admission.
            zoomx_pending <= mmr[7'h37][7:0];
            zoomy_pending <= mmr[7'h3f][7:0];
            // reg k at flat[32k +: 32], each 32-bit reg =
            // {mmr[2k] (hi), mmr[2k+1] (lo)}.
            if( snap_active_bank )
                gscroll_bank0 <= { mmr[14],mmr[15], mmr[12],mmr[13], mmr[10],mmr[11], mmr[8],mmr[9],
                                   mmr[6],mmr[7], mmr[4],mmr[5], mmr[2],mmr[3], mmr[0],mmr[1] };
            else
                gscroll_bank1 <= { mmr[14],mmr[15], mmr[12],mmr[13], mmr[10],mmr[11], mmr[8],mmr[9],
                                   mmr[6],mmr[7], mmr[4],mmr[5], mmr[2],mmr[3], mmr[0],mmr[1] };
        end else if( spr_busy ) begin
            if( spr_cnt==0 ) spr_busy <= 0;
            else             spr_cnt <= spr_cnt-9'd1;
        end
        // Update the private metadata with the actual value written after the
        // latest accepted trigger.  These writes also restart SNAP_QUIET, so
        // admission cannot race this NBA or freeze the SH-2 between X and Y.
        if( sl_pend && zoomx_mmr_wr ) zoomx_pending <= cache_din[7:0];
        if( sl_pend && zoomy_mmr_wr ) zoomy_pending <= cache_din[7:0];
        // Seal only on the real full-list admission edge.  A rejected
        // candidate may overwrite the inactive bank but can never reach
        // scanout; a later retry overwrites it again before prescan.
        if( snap_metadata_capture ) begin
            if( snap_active_bank ) begin
                tmap_bank0 <= { mmr[46],mmr[47], mmr[44],mmr[45], mmr[42],mmr[43], mmr[40],mmr[41],
                                mmr[38],mmr[39], mmr[36],mmr[37], mmr[34],mmr[35], mmr[32],mmr[33],
                                mmr[30],mmr[31], mmr[28],mmr[29], mmr[26],mmr[27], mmr[24],mmr[25],
                                mmr[22],mmr[23], mmr[20],mmr[21], mmr[18],mmr[19], mmr[16],mmr[17] };
                zoomx_bank0 <= zoomx_pending;
                zoomy_bank0 <= zoomy_pending;
            end else begin
                tmap_bank1 <= { mmr[46],mmr[47], mmr[44],mmr[45], mmr[42],mmr[43], mmr[40],mmr[41],
                                mmr[38],mmr[39], mmr[36],mmr[37], mmr[34],mmr[35], mmr[32],mmr[33],
                                mmr[30],mmr[31], mmr[28],mmr[29], mmr[26],mmr[27], mmr[24],mmr[25],
                                mmr[22],mmr[23], mmr[20],mmr[21], mmr[18],mmr[19], mmr[16],mmr[17] };
                zoomx_bank1 <= zoomx_pending;
                zoomy_bank1 <= zoomy_pending;
            end
        end
        // char / palette DMA stubs: busy then IRQ10. Trigger conditions from
        // MAME: char = bit 6 of byte 0x99 (beat 0x98), pal = bit 1 of byte
        // 0xAF (beat 0xAE). The zero-init writes must NOT trigger them.
        // Character and Palette DMA share one software-visible 100-us timer in
        // MAME.  Each accepted register write sets its status bit and restarts
        // the timer; expiry clears both bits and raises IRQ10.  Their physical
        // engines/queues continue independently and are used only for memory
        // coherence, never for the SH-2-visible completion schedule.
        char_status_req_l <= char_req;
        pal_status_req_l <= pal_req;
        if( (char_req && !char_status_req_l) ||
            (pal_req && !pal_status_req_l) ) begin
            if( char_req && !char_status_req_l ) char_busy <= 1;
            if( pal_req  && !pal_status_req_l  ) pal_busy  <= 1;
            dma_cnt <= DMA_TICKS-1'b1;
        end else if( char_busy || pal_busy ) begin
            if( dma_cnt==0 ) begin
                char_busy <= 0;
                pal_busy <= 0;
                irq10 <= 1;
            end else dma_cnt <= dma_cnt-1'b1;
        end
    end
end

// ------------------------------------------- 29F016 command sequences
// GFX flash = two 16-bit chips; the BIOS sends unlock cmds on interleaved word
// addresses so the command byte lands in the low half (0x0000aaaa) for odd
// flash addrs and the high half (0x55550000) for even ones. Pick the command
// from whichever half is non-zero (SIMM1 program is 32-bit, always low byte).
wire [7:0] gfx_cmd = |cache_din[15:0] ? cache_din[7:0] : cache_din[23:16];
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        fl_prog1_st <= 0;
        fl_prog2_st <= 0;
        fl_gfx_st  <= 0;
    end else if( cache_cs && cache_wr ) begin
        if( prog_cs ) case( cache_din[7:0] )
            8'haa:   if( fl_prog1_st==2'd0 ) fl_prog1_st <= 2'd1;
            8'h55:   if( fl_prog1_st==2'd1 ) fl_prog1_st <= 2'd2;
            8'h90:   if( fl_prog1_st==2'd2 ) fl_prog1_st <= 2'd3;
            8'hf0:   fl_prog1_st <= 0;
            default: if( fl_prog1_st!=2'd3 ) fl_prog1_st <= 0;
        endcase
        if( prog2_cs && prog2_present ) case( cache_din[7:0] )
            8'haa:   if( fl_prog2_st==2'd0 ) fl_prog2_st <= 2'd1;
            8'h55:   if( fl_prog2_st==2'd1 ) fl_prog2_st <= 2'd2;
            8'h90:   if( fl_prog2_st==2'd2 ) fl_prog2_st <= 2'd3;
            8'hf0:   fl_prog2_st <= 0;
            default: if( fl_prog2_st!=2'd3 ) fl_prog2_st <= 0;
        endcase
        if( gfxfl_cs ) case( gfx_cmd )
            8'haa:   if( fl_gfx_st==2'd0 ) fl_gfx_st <= 2'd1;
            8'h55:   if( fl_gfx_st==2'd1 ) fl_gfx_st <= 2'd2;
            8'h90:   if( fl_gfx_st==2'd2 ) fl_gfx_st <= 2'd3;
            8'hf0:   fl_gfx_st <= 0;
            default: if( fl_gfx_st!=2'd3 ) fl_gfx_st <= 0;
        endcase
    end
end

// JTFRAME cabinet signals are already active low, like the CPS3 ports
wire [31:0] inputs_word = {
    2'b11, cab_1p[1], cab_1p[0], 1'b1, joystick2[9], coin[1], coin[0],
    6'b111111, dip_test, service,
    1'b1, joystick2[6:4], joystick2[0], joystick2[1], joystick2[2], joystick2[3],
    1'b1, joystick1[6:4], joystick1[0], joystick1[1], joystick1[2], joystick1[3]
};
wire [31:0] extra_word = {
    10'h3ff, joystick2[8], joystick2[7], joystick1[7], joystick1[8], joystick1[9],
    17'h1ffff
};

// ---------------------------------------------------- palette / SS ports
// palette: one 16-bit entry per beat
// Registered CPU colour-RAM beats have priority. Palette-DMA holds its
// prepared write until the registered CPU request drops, so neither side is
// acknowledged on the other's address/data.
// SS RAM: one useful byte per beat, at D[7:0] (umask32 0x00ff00ff)
assign ss_addr  = { A[15:2], A[1] };
assign ss_we    = cache_cs & cache_wr & ssram_cs & ~cache_dsn[0];
assign ss_din   = cache_din[7:0];

// SS registers: same one-byte-per-beat stream as the RAM
wire [15:0] ssreg_idx = { 1'd0, A[15:2], A[1] };

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        ss_hscroll <= 0; ss_vscroll <= 0; ss_palbase <= 0;
    end else if( cache_cs && cache_wr && ssreg_cs && !cache_dsn[0] ) begin
        case( ssreg_idx )
            16'h07: ss_hscroll[ 7:0] <= cache_din[7:0];
            16'h08: ss_hscroll[15:8] <= cache_din[7:0];
            16'h10: ss_vscroll[ 7:0] <= cache_din[7:0];
            16'h11: ss_vscroll[15:8] <= cache_din[7:0];
            16'h12: ss_palbase       <= cache_din[7:0];
            default:;
        endcase
    end
end

// --------------------------------------------------------- internal read
// int_ok takes two cycles so the synchronous BRAM data (pal_dout, ss_dout)
// is settled in int_dout by the time the CPU wrapper samples it
reg  [31:0] int_dout;
reg         int_ok, int_ok1;

wire        int_cs = cache_cs & ~sdram_cs & ~flashw_cs;

// Minimal WD33C93A no-drive response used by the real Red Earth NO-CD BIOS
// when its presentation region is patched from Asia (8) to Japan/Europe.
// MAME shows this periodic probe: consume RESET status 00, execute
// SELECT-ATN-TRANSFER (command 08), then report SELECT-TRANSFER success 16 and
// DISCONNECT 85. The SIMMs are already populated, so no CD data path is needed.
reg  [4:0] scsi_addr;
reg  [1:0] scsi_irq_state; // 1=reset 00, 2=success 16, 3=disconnect 85
reg [13:0] scsi_busy_ticks;
reg        scsi_done_l;
wire [7:0] scsi_asr = scsi_irq_state!=0 ? 8'h80 :
                       scsi_busy_ticks!=0 ? 8'h20 : 8'h00;
wire [7:0] scsi_reg_dout = scsi_addr==5'h17 ?
    (scsi_irq_state==2'd1 ? 8'h00 :
     scsi_irq_state==2'd2 ? 8'h16 :
     scsi_irq_state==2'd3 ? 8'h85 : 8'h00) : 8'h00;
wire [7:0] scsi_dout = A[1] ? scsi_reg_dout : scsi_asr;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        scsi_addr       <= 0;
        scsi_irq_state  <= 2'd1;
        scsi_busy_ticks <= 0;
        scsi_done_l     <= 0;
    end else begin
        scsi_done_l <= int_ok && scsi_cs;

        if( scsi_busy_ticks!=0 ) begin
            scsi_busy_ticks <= scsi_busy_ticks - 1'b1;
            if( scsi_busy_ticks==14'd1 )
                scsi_irq_state <= 2'd2;
        end

        // Commit indirect-port side effects once, at the internal access ACK.
        // int_dout was already formed from the pre-increment address.
        if( int_ok && scsi_cs && !scsi_done_l ) begin
            if( cache_wr ) begin
                if( !A[1] ) begin
                    scsi_addr <= cache_din[4:0];
                end else if( scsi_addr==5'h18 ) begin
                    if( cache_din[7:0]==8'h08 || cache_din[7:0]==8'h09 ) begin
                        // 100 us at 96 MHz: the no-target selection probe must
                        // be finite, but it must expose the WD busy phase.
                        scsi_busy_ticks <= 14'd9600;
                        scsi_irq_state <= 0;
                    end else if( cache_din[7:0]==8'h00 ) begin
                        scsi_busy_ticks <= 0;
                        scsi_irq_state <= 2'd1;
                    end
                end else if( scsi_addr!=5'h1f ) begin
                    scsi_addr <= scsi_addr + 1'b1;
                end
            end else if( cache_rd && A[1] ) begin
                if( scsi_addr==5'h17 ) begin
                    case( scsi_irq_state )
                        2'd1: scsi_irq_state <= 0;
                        2'd2: scsi_irq_state <= 2'd3;
                        2'd3: scsi_irq_state <= 0;
                        default:;
                    endcase
                end
                if( scsi_addr!=5'h18 && scsi_addr!=5'h1f )
                    scsi_addr <= scsi_addr + 1'b1;
            end
        end
    end
end

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        int_ok   <= 0;
        int_ok1  <= 0;



        int_dout <= 0;
        eep_latch<= 0;
    end else begin
        int_ok1 <= cache_cs & (int_cs | flashw_cs);
        int_ok  <= int_ok1 & cache_cs & (int_cs | flashw_cs);
        // The CPU palette address is registered one clock before it reaches
        // the synchronous RAM.  Wait one additional clock versus int_ok so
        // int_dout captures the corresponding pal_dout before completion.



        // default: unmapped reads as zero (CS2 areas answer on D[15:0])
        int_dout <= 32'h0;
        case( 1'b1 )
            pal_cs:   int_dout <= { 16'h0, pal_cpu_read };
            fram_cs:  int_dout <= { 24'h0, fram_q };
            // Only dma_status (idx 6 = 0x040c000c) is readable; the gscroll/tmap/crtc
            // PPU regs are WRITE-ONLY in MAME (reads return 0). Returning mmr[ppu_idx]
            // polluted the low half of the 32-bit MOV.L dma_status read (beat 0x040c000e
            // = idx 7 = a gscroll reg the game writes) -> dma_status never read as
            // 0x00000000 -> the per-frame sprite-DMA wait spun forever -> scene stuck.
            ppu_cs:   int_dout <= { 16'h0, ppu_idx==7'd6 ?
                          { 13'd0, pal_busy, char_busy, spr_busy } :
                          16'h0 };
            snd_cs:   int_dout <= { 16'h0, snd_cpu_dout };
            ssram_cs: int_dout <= { 24'h0, ss_dout };
            inp_cs:   int_dout <= { 16'h0, A[3:2]==2'b00 ?
                          ( A[1] ? inputs_word[15:0] : inputs_word[31:16] ) :
                          A[3:2]==2'b01 ?
                          ( A[1] ? extra_word[15:0]  : extra_word[31:16]  ) :
                          16'h0 };
            dipsw_cs: int_dout <= 32'h0000_ffff;
            scsi_cs:  int_dout <= { 16'h0, 8'h0, scsi_dout };
            prog2_cs: int_dout <= prog2_present && prog2_id ?
                          (!A[2] ? 32'h0404_0404 : 32'hADAD_ADAD) :
                          32'hffff_ffff;
            // GFX flash autoselect ID. The full 32-bit ID is 0x0404ADAD
            // (MAME gfxflash_r packs two 16-bit chips: mfr,mfr,dev,dev), but
            // the GFX flash lives in the 16-bit CS2 area, so a MOV.L is split
            // into two 16-bit beats on D[15:0] selected by A[1] (A[1]=0 -> high
            // half 0x0404, A[1]=1 -> low half 0xADAD; same halfword convention
            // as the sdram16 mux). Returning the full 0x0404ADAD here made both
            // beats read 0xADAD -> BIOS saw 0xADADADAD and rejected the GFX.
            // Not SCU-encrypted, so no mask. Absent bank reads back all-ones.
            gfxfl_cs: int_dout <= gfx_present && gfx_id ?
                          { 16'h0, !A[1] ? 16'h0404 : 16'hADAD } : 32'h0000_ffff;
            // SIMM1 autoselect: mfr/dev IDs on the four byte lanes. MAME
            // flash1_r (cps3.cpp:1550) always returns flash_data ^ cps3_mask,
            // IDs included, so the CPU/DMAC must ultimately see ID ^ mask
            // (e.g. mfr 0x04040404 ^ 0xdca7dca7 = 0xd8a3d8a3 at 0x6000000).
            // CPU reads get the raw ID here and the wrapper's cps3_simm_rd
            // applies the mask.  The DMAC bypasses that wrapper transform and
            // must also receive the raw ID, matching real hardware.
            // 29F016 autoselect: A0 (flash word bit) picks mfr(0)/dev(1); the
            // higher address bits are don't-care (ID repeats every 2 words).
            // A0 == A[2] for the 32-bit SIMM. Return the RAW ID with NO SCU
            // XOR here: the DMAC (which reads the autoselect ID, cache_dbus_rd)
            // sees flash data raw and stores 0x04040404/0xADADADAD to RAM
            // verbatim (MAME idbuf @0x0201143c). CPU reads instead get the ID
            // masked by the wrapper's cps3_simm_rd, matching flash1_r. XORing
            // dec_msk here made the DMAC store the masked ID -> BIOS rejected.
            prog_cs:  int_dout <= prog1_id ?
                          (!A[2] ? 32'h0404_0404 : 32'hADAD_ADAD) :
                          32'hffff_ffff;
            eep_cs: begin
                if( A[11:0]==12'h200 || A[11:0]==12'h202 )
                    int_dout <= A[1] ? { 16'h0, eep_latch } : 32'h0;
            end
            default:; // fram_cs, cram_cs, ack_cs... read as zero
        endcase
        // EEPROM read latch (reads at 0x100-0x17F)
        if( cache_cs && cache_rd && eep_cs && A[11:0]>=12'h100 && A[11:0]<=12'h17f )
            eep_latch <= !A[1] ? eep[A[6:2]][31:16] : eep[A[6:2]][15:0];
    end
end

// register writes (CS2: one halfword per beat on D[15:0], selected by A[1])
always @(posedge clk) begin
    if( cache_cs && cache_wr ) begin
        if( ppu_cs ) begin
            if( !cache_dsn[1] ) mmr[ppu_idx][15:8] <= cache_din[15:8];
            if( !cache_dsn[0] ) mmr[ppu_idx][ 7:0] <= cache_din[ 7:0];
        end
        if( eep_cs && A[11:0]>=12'h080 && A[11:0]<=12'h0ff ) begin
            if( !A[1] ) begin
                if( !cache_dsn[1] ) eep[A[6:2]][31:24] <= cache_din[15:8];
                if( !cache_dsn[0] ) eep[A[6:2]][23:16] <= cache_din[ 7:0];
            end else begin
                if( !cache_dsn[1] ) eep[A[6:2]][15: 8] <= cache_din[15:8];
                if( !cache_dsn[0] ) eep[A[6:2]][ 7: 0] <= cache_din[ 7:0];
            end
        end
    end
end

assign cpu_din = cram_cs ? cram_dout :
                 sdram_cs & ~flashw_cs ? sdram_dout : pal_cs ? {16'h0,pal_cpu_read} : int_dout;
wire cache_ok  = cram_cs ? cram_ok :
                 sdram_cs & ~flashw_cs ? sdram_ok :
                 pal_cs ? pal_ok : int_ok;

// ------------------------------------------------------------------ CPU
jtcps3_cpu_cen u_cpu_cen(
    .rst        ( rst             ),
    .clk        ( clk             ),
    .freeze_req ( snap_cpu_freeze ),
    .frozen     ( cpu_frozen      ),
    .ce_r       ( ce_r            ),
    .ce_f       ( ce_f            )
);

jtsh7604 #(
    .UBC_DISABLE            ( 1'b1      ),
    .SCI_DISABLE            ( 1'b1      ),
    .WDT_DISABLE            ( 1'b1      ),
    .BUS_AREA_TIMIMG        ( 4'h0      ),
    // CPS3 drives encoded IRL levels and uses SH7604 autovectors. There is no
    // external vector provider on the board; pruning it also removes the BSC
    // VEC_BUF path from the following CE_R exception-address calculation.
    .EXTERNAL_VECTOR        ( 1'b0      ),
    .MD_CFG                 ( 6'b010100 )
) u_cpu(
    .rst        ( rst        ),
    .clk        ( clk        ),
    .ce_r       ( ce_r       ),
    .ce_f       ( ce_f       ),
    .nmi_n      ( 1'b1       ),
    .irl_n      ( irl_n      ),
    .cpu_din    ( cpu_din    ),
    // the wrapper decrypts instruction FETCHES of BIOS/SIMM; DATA reads are
    // pre-decrypted below (gated by cache_dbus_rd) and passed through
    .cps3_key1  ( key1       ),
    .cps3_key2  ( key2       ),
    .cps3_crypt_mode( crypt_mode ),
    .cache_ok   ( cache_ok   ),
    .cache_dbus_rd( cache_dbus_rd ),

    .A          (            ),
    .cpu_dout   (            ),
    .BS_N       (            ),
    .CS0_N      (            ),
    .CS1_N      (            ),
    .CS2_N      (            ),
    .CS3_N      (            ),
    .RD_WR_N    (            ),
    .CE_N       (            ),
    .OE_N       (            ),
    .WE_N       (            ),
    .RD_N       (            ),
    .IVECF_N    (            ),
    .RFS        (            ),
    .BGR_N      (            ),
    .WAIT_N     ( diag_cpu_wait_n ),

    .cache_cs   ( cache_cs   ),
    .cache_we   (            ),
    .cache_rd   ( cache_rd   ),
    .cache_wr   ( cache_wr   ),
    .cache_addr ( cache_addr ),
    .cache_din  ( cache_din  ),
    .cache_dsn  ( cache_dsn  )
);


endmodule
