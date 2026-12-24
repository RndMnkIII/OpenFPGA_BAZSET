/*  This file is part of the unofficial CPS3 core.

    License: GPL-3.0-or-later



    Top game module. M1: SH-2 + BIOS + SS layer + palette.

    Single clock domain: clk = 96 MHz (JTFRAME_SDRAM96), everything below

    runs on clock enables.

*/



module jtcps3_game(
    input tri0 si_scalar,
    input tri0 pcb_zoom_origin,

    input pp_enable, input [23:0] pp_image_bytes,

    input wire cow_epoch_mode,cow_epoch_reset,

    output wire cow_epoch_ready,

    input tri0 sel_rom_identity_ok,

    output wire sel_profile_valid,

    output wire [1:0] sel_profile_id,

    output wire sel_locked,

    output wire [7:0] sel_picked1,sel_picked2,sel_picked_aux,

    input wire pal_cold_reset,pal_allow,

    output wire pal_initialized,pal_terminal,

    output wire pal_video_ce,pal_video_lhbl,pal_video_lvbl,pal_video_hs,pal_video_vs,

    output wire [16:0] sram_a,

    input wire [15:0] sram_dq_in,

    output wire [15:0] sram_dq_out,

    output wire sram_dq_oe,

    output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,

    output wire qos_cen, qos_busy, diag_underrun,diag_cpu_ce,diag_cpu_stall,

    output wire diag_line,diag_frame,diag_miss,

    output wire [3:0] qos_voice,
    output wire [3:0] qos_budget_voice,

    `include "jtframe_game_ports.inc" // see $JTFRAME/hdl/inc/jtframe_game_ports.inc

);



wire [9:0] hdump, vdump;



assign dip_flip   = 0;

assign debug_view = 0;



// ------------------------------------------------- header configuration

// byte 0x10-0x13 key1, 0x14-0x17 key2, 0x18 crypt mode

// byte 0x19: bit7 SIMM2 present, bits5:0 last populated 2 MiB GFX bank

reg [31:0] key1, key2;

// The cartridge keys are written only while JTFRAME loads the ROM header and

// remain static while the SH-2 runs.  Keep an explicit consumer-side stage so

// the two wide decryption cones do not start at the distant header registers.

// The one-clock publication delay is hidden by the download/reset interval.

(* preserve, altera_attribute = "-name PRESERVE_REGISTER ON" *)

reg [31:0] key1_cpu, key2_cpu;

reg [ 2:0] crypt_mode;

reg        prog2_present;

reg [ 5:0] gfx_max_bank;



initial begin

    key1       = 0;

    key2       = 0;

    key1_cpu   = 0;

    key2_cpu   = 0;

    crypt_mode = 3'b010; // none

    prog2_present = 0;

    gfx_max_bank  = 6'd17; // Red Earth / SFIII NG: 36 MiB

end



always @(posedge clk) begin

    key1_cpu <= key1;

    key2_cpu <= key2;

`ifdef SIMULATION

    if( header && prog_we && prog_addr[4:0]<=5'h19 )

        $display("cps3_game: header[%02x] = %02x", prog_addr[4:0], prog_data);

`endif

    if( header && prog_we ) begin

        case( prog_addr[4:0] )

            5'h10: key1[31:24] <= prog_data;

            5'h11: key1[23:16] <= prog_data;

            5'h12: key1[15: 8] <= prog_data;

            5'h13: key1[ 7: 0] <= prog_data;

            5'h14: key2[31:24] <= prog_data;

            5'h15: key2[23:16] <= prog_data;

            5'h16: key2[15: 8] <= prog_data;

            5'h17: key2[ 7: 0] <= prog_data;

            5'h18: crypt_mode  <= prog_data==8'd1 ? 3'b100 : // normal

                                  prog_data==8'd2 ? 3'b001 : // alt

                                                    3'b010 ; // none

            5'h19: begin

                prog2_present <= prog_data[7];

                gfx_max_bank  <= prog_data[5:0];

            end

            default:;

        endcase

    end

end



// ------------------------------------------------------------- CPU + I/O

wire [16:0] pal_cpu_addr;

wire pal_valid,pal_write,pal_ready,pal_done,pal_fault,pal_backend_terminal,pal_bridge_fault,pxl_pre;

assign pal_terminal=pal_backend_terminal||pal_bridge_fault;

wire [ 1:0] pal_cpu_we;

wire [15:0] pal_cpu_din, pal_cpu_dout;

wire [14:0] ss_cpu_addr;

wire        ss_cpu_we;

wire [ 7:0] ss_cpu_din, ss_cpu_dout;

wire [15:0] ss_hscroll, ss_vscroll;

wire [ 7:0] ss_palbase;

wire        video_wide;

wire        snd_cpu_cs, snd_cpu_rd, snd_cpu_wr;

wire [ 8:0] snd_cpu_addr;

wire [15:0] snd_cpu_din, snd_cpu_dout;

wire [ 1:0] snd_cpu_dsn;

wire [ 1:0] snd_native_cen, snd_native_cenb;

wire        pcm_sample;

wire        snd_busy, snd_underrun;

assign qos_cen=snd_native_cen[0];

assign qos_busy=snd_busy;

assign diag_underrun=snd_underrun;



// Diagnostic-only PCM liveness monitor.  The normal sound/control paths do

// not consume any of this state.  A short repeated audio buffer together with

// a held game image can otherwise look identical to an intentional attract

// pause in a still screenshot.

`ifdef CPS3_KILLDIAG

reg         snd_lvbl_l;

reg  [1:0]  snd_warm_frames;

reg  [9:0]  snd_frame_samples;

reg  [5:0]  snd_frame_oks;

reg  [15:0] snd_sample_gap, snd_gap_peak;

reg  [11:0] snd_wait_age;

reg         snd_gap_long, snd_wait_long, snd_count_bad;

reg  [31:0] snd_diag_word;



always @(posedge clk) begin

    snd_lvbl_l <= LVBL;

    if( rst ) begin

        snd_lvbl_l       <= 0;

        snd_warm_frames  <= 0;

        snd_frame_samples<= 0;

        snd_frame_oks    <= 0;

        snd_sample_gap   <= 0;

        snd_gap_peak     <= 0;

        snd_wait_age     <= 0;

        snd_gap_long     <= 0;

        snd_wait_long    <= 0;

        snd_count_bad    <= 0;

        snd_diag_word    <= 0;

    end else begin

        if( pcm_sample ) begin

            if( snd_frame_samples!=10'h3ff )

                snd_frame_samples <= snd_frame_samples + 1'b1;

            if( snd_sample_gap > snd_gap_peak )

                snd_gap_peak <= snd_sample_gap;

            snd_sample_gap <= 0;

        end else if( snd_sample_gap!=16'hffff ) begin

            snd_sample_gap <= snd_sample_gap + 1'b1;

            if( snd_sample_gap==16'd4095 ) snd_gap_long <= 1;

        end



        if( rdtile_ok && snd_frame_oks!=6'h3f )

            snd_frame_oks <= snd_frame_oks + 1'b1;

        if( rdtile_rd && !rdtile_ok ) begin

            if( snd_wait_age!=12'hfff ) snd_wait_age <= snd_wait_age + 1'b1;

            if( snd_wait_age==12'hffe ) snd_wait_long <= 1;

        end else begin

            snd_wait_age <= 0;

        end



        // Rising LVBL closes one complete active+blank frame.  Ignore the

        // first three partial frames after reset before arming count checks.

        if( !snd_lvbl_l && LVBL ) begin

            if( snd_warm_frames!=2'b11 )

                snd_warm_frames <= snd_warm_frames + 1'b1;

            else if( snd_frame_samples < 10'd580 ||

                     snd_frame_samples > 10'd660 )

                snd_count_bad <= 1;

            snd_diag_word <= {

                snd_underrun,

                snd_gap_long | (snd_sample_gap>=16'd4096),

                snd_wait_long | (snd_wait_age==12'hfff),

                snd_count_bad | (snd_warm_frames==2'b11 &&

                    (snd_frame_samples<10'd580 || snd_frame_samples>10'd660)),

                snd_gap_peak[15:4],

                snd_frame_samples,

                snd_frame_oks

            };

            snd_frame_samples <= 0;

            snd_frame_oks <= 0;

        end

    end

end

`else

wire [31:0] snd_diag_word = 32'd0;

`endif



// The CPS3 CRTC switches both the active width and DAC clock.  ss_hscroll is

// the already-exposed SS CRTC mode discriminator; jtcps3_vmode commits it only

// at a frame boundary and produces phase-related 1x/2x pixel enables.

jtcps3_vmode #(

    // JTFRAME's downstream line buffers are statically dimensioned.  Keep

    // 384-only builds locked to the safe mode until their capacity is >=496.

    .WIDE_EN     ( (`JTFRAME_WIDTH) >= 496 )

) u_vmode(

    .rst        ( rst          ),

    .clk        ( clk          ),

    .LVBL       ( LVBL         ),

    .ss_hscroll ( ss_hscroll   ),

    .wide_mode  ( video_wide   ),

    .pxl_cen    ( pxl_cen      ),

    .pxl2_cen   ( pxl2_cen     ), .pxl_pre(pxl_pre)

);



jtcps3_main u_main(
    .si_scalar(si_scalar),

    .pp_enable(pp_enable),.pp_image_bytes(pp_image_bytes),

    .sel_rom_identity_ok(sel_rom_identity_ok),.sel_profile_valid(sel_profile_valid),.sel_profile_id(sel_profile_id),.sel_locked(sel_locked),.sel_picked1(sel_picked1),.sel_picked2(sel_picked2),.sel_picked_aux(sel_picked_aux),

    .diag_cpu_ce(diag_cpu_ce),.diag_cpu_stall(diag_cpu_stall),

    .rst        ( rst           ),

    .clk        ( clk           ),

    .LVBL       ( LVBL          ),



    .key1       ( key1_cpu      ),

    .key2       ( key2_cpu      ),

    .crypt_mode ( crypt_mode    ),

    .prog2_present( prog2_present ),

    .gfx_max_bank( gfx_max_bank ),



    .main_rd    ( main_rd       ),

    .main_we    ( main_we       ),

    .main_addr  ( main_addr     ),

    .main_din   ( main_din      ),

    .main_dsn   ( main_dsn      ),

    .main_data  ( main_data     ),

    .main_ok    ( main_ok       ),



    .vdma_rd    ( vdma_rd       ),

    .vdma_we    ( vdma_we       ),

    .vdma_addr  ( vdma_addr     ),

    .vdma_din   ( vdma_din      ),

    .vdma_dsn   ( vdma_dsn      ),

    .vdma_data  ( vdma_data     ),

    .vdma_ok    ( vdma_ok       ),



    .pal_addr   ( pal_cpu_addr  ),

    .pal_cold_reset(pal_cold_reset),.pal_allow(pal_allow),.pal_valid(pal_valid),.pal_write(pal_write),.pal_ready(pal_ready),.pal_done(pal_done),.pal_fault(pal_fault),.pal_terminal(pal_backend_terminal),.pal_bridge_fault(pal_bridge_fault),

    .pal_we     ( pal_cpu_we    ),

    .pal_din    ( pal_cpu_din   ),

    .pal_dout   ( pal_cpu_dout  ),

    .ss_addr    ( ss_cpu_addr   ),

    .ss_we      ( ss_cpu_we     ),

    .ss_din     ( ss_cpu_din    ),

    .ss_dout    ( ss_cpu_dout   ),

    .ss_hscroll ( ss_hscroll    ),

    .ss_vscroll ( ss_vscroll    ),

    .ss_palbase ( ss_palbase    ),



    .snd_cpu_cs   ( snd_cpu_cs   ),

    .snd_cpu_rd   ( snd_cpu_rd   ),

    .snd_cpu_wr   ( snd_cpu_wr   ),

    .snd_cpu_addr ( snd_cpu_addr ),

    .snd_cpu_din  ( snd_cpu_din  ),

    .snd_cpu_dsn  ( snd_cpu_dsn  ),

    .snd_cpu_dout ( snd_cpu_dout ),



    .tmap_regs_flat( tmap_regs_flat ),

    .gscroll_flat  ( gscroll_flat   ),

    // prescan_go is included because rbwalk latches the candidate register

    // generation on that very edge, before prescan_busy becomes visible.

    .snap_candidate_view( prescan_busy | prescan_go ),

    .slist_valid   ( slist_valid    ),

    .slist_done    ( slist_done     ),

    .slist_overflow( slist_overflow ),

    .sl_active     ( sl_active      ),

    .snap_reserve_req( snap_reserve_req ),

    .snap_reserve_grant( rb_prime_held ),

    .snap_reserve_release( snap_reserve_release ),

    .snap_active_bank( snap_active_bank ),
    .snap_publish_list( snap_publish_list ),

    .slist_ready   ( slist_ready    ),

    .slist_commit  ( slist_commit   ),

    .slist_abort   ( slist_abort    ),

    .slist_retry   ( slist_retry    ),

    .char_publish_ready( char_publish_ready ),

    .cow_only_ready( cow_only_ready ),
    .hold_flip     ( hold_flip      ),

    .cow_only_commit( cow_only_commit ),

    .main_flush    ( main_flush     ),

    .main_flush_done( main_flush_done ),

    .vdma_flush    ( vdma_flush     ),

    .vdma_flush_done( vdma_flush_done ),

    .cow_commit    ( cow_commit     ),

    .cow_commit_done( cow_commit_done ),

    .cow_lookup_req( cow_lookup_req ),

    .cow_lookup_tile( cow_lookup_tile ),

    .cow_lookup_ack( cow_lookup_ack ),

    .cow_lookup_committed_bank( cow_lookup_committed_bank ),

    .cow_lookup_dirty( cow_lookup_dirty ),

    .cow_lookup_read_bank( cow_lookup_read_bank ),

    .cow_lookup_write_bank( cow_lookup_write_bank ),

    .cow_mark_req ( cow_mark_req    ),

    .cow_mark_tile( cow_mark_tile   ),

    .cow_mark_ack ( cow_mark_ack    ),

    .cow_meta_busy( cow_meta_busy   ),

    .slrd_addr     ( slrd_addr      ),

    .slrd          ( slrd           ),

    .slrd_data     ( rdmap_data     ),

    .slrd_ok       ( slrd_ok_i     ),

    .snap_waddr    ( snap_waddr     ),

    .snap_we       ( snap_we        ),

    .snap_wdin     ( snap_wdin      ),

    .lscroll_waddr ( lscroll_waddr  ),

    .lscroll_we    ( lscroll_we     ),

    .lscroll_wdin  ( lscroll_wdin   ),

    .slist_tgl     ( slist_tgl      ),

    .cdma_act      ( cdma_act       ),

    // Character reads use the dedicated rdchar lane below. Publication

    // flushes VDMA and invalidates rdchar before COW exposes the new bank.

    .wkchar_addr   ( 23'd0          ),

    .wkchar_rd     ( 1'b0           ),

    .wkchar_data   (                ),

    .wkchar_ok     (                ),

    .hstuck_s      ( hstuck_s       ),

    .cw_addr       ( cw_addr        ),

    .cw_word       ( cw_word        ),

    .rank_cmd_word ( rank_cmd_word  ),

    .cw_cnt        ( cw_cnt         ),

    .zoomx_b       ( zoomx_b       ),

    .zoomy_b       ( zoomy_b       ),
    .zoomy_video_q ( zoomy_video_q ),

    .zoomx_candidate( zoomx_candidate ),

    .zoomy_candidate( zoomy_candidate ),



    .joystick1  ( joystick1     ),

    .joystick2  ( joystick2     ),

    .cab_1p     ( cab_1p        ),

    .coin       ( coin          ),

    .service    ( service       ),

    .dip_test   ( dip_test      )

);



// CPS3 sound clock: 42.954545 MHz / 3 / 384 = 37,286.931 Hz.

// 19/48918 at clk=96 MHz is 37,286.888 Hz (-1.16 ppm).

jtframe_frac_cen #(.W(2),.WC(16)) u_snd_cen(

    .clk        ( clk               ),

    .n          ( 16'd19            ),

    .m          ( 16'd48918         ),

    .cen        ( snd_native_cen    ),

    .cenb       ( snd_native_cenb   )

);



jtcps3_sound u_sound(

    .rst        ( rst               ),

    .clk        ( clk               ),

    .cpu_cs     ( snd_cpu_cs        ),

    .cpu_rd     ( snd_cpu_rd        ),

    .cpu_wr     ( snd_cpu_wr        ),

    .cpu_addr   ( snd_cpu_addr      ),

    .cpu_din    ( snd_cpu_din       ),

    .cpu_dsn    ( snd_cpu_dsn       ),

    .cpu_dout   ( snd_cpu_dout      ),

    .sample_cen ( snd_native_cen[0] ),

    .pcm_l      ( pcm_l             ),

    .pcm_r      ( pcm_r             ),

    .sample     ( pcm_sample        ),

    .busy       ( snd_busy          ),

    .qos_voice(qos_voice),
    .qos_budget_voice(qos_budget_voice),

    .underrun   ( snd_underrun      ),

    .gfx_max_bank( gfx_max_bank     ),

    .rom_addr   ( rdtile_addr       ),

    .rom_rd     ( rdtile_rd         ),

    .rom_data   ( rdtile_data       ),

    .rom_ok     ( rdtile_ok         )

);



// -------------------------------------------------------- M2 renderbuffer

// Per-line display-list walker: sprites + tilemap commands into the 17-bit

// index line buffer inside u_video. Uses two read-only SDRAM lanes.

wire [511:0] tmap_regs_flat;

wire [255:0] gscroll_flat;

wire [10:0]  lscroll_waddr;

wire         lscroll_we;

wire [39:0]  lscroll_wdin;

wire         slist_valid, slist_done, slist_tgl, cdma_act, sl_active;

wire         slist_overflow;

wire         snap_reserve_req, snap_reserve_release, rb_prime_held;

reg          snap_active_bank;

wire         snap_candidate_bank = ~snap_active_bank;

reg          slist_ready;

reg          slist_commit;

reg          slist_abort;

reg          slist_retry;

wire         char_publish_ready;

wire         cow_only_ready;
wire         hold_flip;

reg          cow_only_commit;

wire [26:2]  cw_addr;

wire [31:0]  cw_word;

wire [31:0]  rank_cmd_word;

`ifdef CPS3_ZOOMDIAG

// Physical transform-generation probe.  KILLDIAG already serialises snd_diag

// as two 16-bit words on native rows 198/199, so reuse that debug-only path to

// observe the active fullscreen zoom and the low Y byte of gscroll banks 0..2.

// These are the registers which move by two source pixels in the planet/eye

// sequences.  This never feeds control logic and is absent from production

// builds.

wire [31:0]  video_snd_diag = {

    zoomx_b, gscroll_flat[7:0], gscroll_flat[39:32],

    gscroll_flat[71:64]

};

`else

wire [31:0]  video_snd_diag = snd_diag_word;

`endif

wire [15:0]  cw_cnt;

wire [31:0]  hstuck_s;

// Logical renderer request and its COW-mapped physical rdchar transaction.

wire [26:4]  wkchar_addr;

wire         wkchar_rd;

wire [127:0] wkchar_data;

wire         wkchar_ok;

wire         cow_commit;

wire         cow_commit_done, cow_commit_busy;

wire         cow_lookup_req, cow_lookup_ack;

wire [14:0]  cow_lookup_tile;

wire         cow_lookup_committed_bank, cow_lookup_dirty;

wire         cow_lookup_read_bank, cow_lookup_write_bank;

wire         cow_mark_req, cow_mark_ack, cow_meta_busy;

wire [14:0]  cow_mark_tile;

wire [127:0] cow_tile_data;

wire         cow_tile_ok;

wire [26:4]  slrd_addr;

wire         slrd;

wire         slrd_ok_i;

wire         wk_map_ok_i;

wire [12:0]  snap_waddr, snap_raddr;

wire         rb_snap_bank;

wire         snap_we;

wire [31:0]  snap_wdin, snap_q;
wire [31:0] snap_word0, snap_word1, snap_word2;



// BRAM snapshot de la lista principal (0x2000 bytes): coherente por construcciÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â³n

p002_graphics_snapshot_compact #(.PACK_XY(1)) u_snap(

    .clk(clk), .we(snap_we), .waddr(snap_waddr), .wdata(snap_wdin),

    .raddr({rb_snap_bank,snap_raddr[11:0]}), .q(snap_q),
    .q_word0(snap_word0), .q_word1(snap_word1), .q_word2(snap_word2)

);

wire [26:4]  wk_map_addr;

wire         wk_map_rd;

wire [ 7:0]  zoomx_b, zoomy_b;
wire [ 7:0]  zoomy_video_q;

wire [ 7:0]  zoomx_candidate, zoomy_candidate;

wire [ 9:0]  rb_clipw;

wire         rb_saw_record, rb_saw_sub, rb_saw_div, rb_saw_yhit;

wire         rb_start, rb_abort, rb_busy, rb_finishing;

wire [  9:0] rb_line;

wire [  9:0] rb_x;

wire         rb_we;
wire [3:0]   rb_raw_we;
wire         rb_kill;

wire [ 16:0] rb_index;

wire         rb_alpha;

wire [  9:0] rb_x2;

wire         rb_we2;

wire [ 16:0] rb_index2;

wire         rb_alpha2;

wire [  9:0] rb_x3;

wire         rb_we3;

wire [ 16:0] rb_index3;

wire         rb_alpha3;

wire [  9:0] rb_x4;

wire         rb_we4;

wire [ 16:0] rb_index4;

wire         rb_alpha4;

wire         rb_ready;



// Per-tile copy-on-write mapper.  The renderer sees only committed Character

// tiles; CPU and Character DMA use the transactional metadata port to build

// the next generation without cloning the complete 8 MiB RAM.

wire cow_epoch_gate = !cow_epoch_mode || !rst;

p464_char_cow_epoch u_char_cow(

    .rst            ( cow_epoch_reset ),

    .clear_enable   ( cow_epoch_mode  ),

    .init_done      ( cow_epoch_ready ),

    .clk            ( clk             ),

    .lookup_req     ( cow_lookup_req && cow_epoch_gate ),

    .lookup_tile    ( cow_lookup_tile ),

    .lookup_ack     ( cow_lookup_ack  ),

    .lookup_committed_bank( cow_lookup_committed_bank ),

    .lookup_dirty   ( cow_lookup_dirty ),

    .lookup_read_bank( cow_lookup_read_bank ),

    .lookup_write_bank( cow_lookup_write_bank ),

    .mark_req       ( cow_mark_req && cow_epoch_gate ),

    .mark_tile      ( cow_mark_tile   ),

    .mark_ack       ( cow_mark_ack    ),

    .meta_busy      ( cow_meta_busy   ),

    .commit         ( cow_commit && cow_epoch_gate ),

    .commit_busy    ( cow_commit_busy ),

    .commit_done    ( cow_commit_done ),

    .logical_addr   ( wkchar_addr     ),

    .logical_rd     ( wkchar_rd && cow_epoch_gate ),

    .logical_data   ( cow_tile_data   ),

    .logical_ok     ( cow_tile_ok     ),

    .physical_addr  ( rdchar_addr     ),

    .physical_rd    ( rdchar_rd       ),

    .physical_data  ( rdchar_data     ),

    .physical_ok    ( rdchar_ok && cow_epoch_gate )

);



// The extent pass only reads the local BRAM snapshot, so overlap it with the

// following vdma writeback/invalidation instead of serializing both jobs.

reg prescan_go;

wire prescan_busy;

wire prescan_done, prescan_overflow, prescan_aborted;

// COW8 plus all publication handshakes takes 12293 clocks.  At /11 video

// timing, accepting through line 259 leaves at least 24024 clocks.  Abort a

// still-running prescan at that boundary so the CPU is never held into active

// video for a candidate that can no longer publish atomically.

wire prescan_out_of_time = !LVBL && vdump >= 10'd260 && prescan_busy;

wire [15:0] rb_dbg_tablen;



// A complete candidate becomes visible as one atomic generation.  Keep a

// completed prescan pending until blanking if it happened during active video.

reg commit_pending;

reg copy_pending;

reg publish_seen;

reg commit_inflight;

reg commit_is_list;
// P1072: one common publish predicate drives both the active bank and
// the preclamped video Y register at exactly the same edge.
wire snap_publish_edge = char_publish_ready && !publish_seen && !LVBL &&
                         !rb_busy && rb_ready;
wire snap_publish_list = snap_publish_edge && commit_is_list;


always @(posedge clk, posedge rst) begin

    if( rst ) begin

        snap_active_bank <= 0;

        commit_pending <= 0;

        publish_seen <= 0;

        commit_inflight <= 0;

        commit_is_list <= 0;

        cow_only_commit <= 0;

        slist_ready <= 0;

        slist_commit <= 0;

        slist_abort <= 0;

        slist_retry <= 0;

        prescan_go <= 0;

        copy_pending <= 0;

    end else begin

        slist_commit <= 0;

        slist_abort <= 0;

        slist_retry <= 0;

        slist_ready <= 0;

        cow_only_commit <= 0;

        prescan_go <= 0;

        if( !char_publish_ready ) publish_seen <= 0;

        if( slist_done && !slist_overflow ) copy_pending <= 1;

        // The candidate zoom is sealed on snapshot admission, after the

        // post-trigger MMR quiet interval.  It is therefore immutable by the

        // time list DMA completes and can be prescanned from line 228 without

        // donating it to scanout if this candidate is later rejected.

        if( copy_pending && !LVBL && vdump>=10'd228 ) begin

            prescan_go <= 1;

            copy_pending <= 0;

        end

        if( prescan_done ) begin

            // A structural extent-table overflow is never retryable: the same

            // immutable list would overflow again.  Only a pure timing abort

            // preserves sl_pend for a later blank.

            if( prescan_overflow ) begin

                slist_abort <= 1;

                commit_inflight <= 0;

            end else if( prescan_aborted ) begin

                slist_retry <= 1;

                commit_pending <= 0;

                commit_inflight <= 0;

                copy_pending <= 0;

            end else begin

                commit_pending <= 1;

                commit_is_list <= 1;

            end

        end

        // A late Character DMA can require an atlas-only COW commit after its

        // sprite list is already visible.  It uses the same safe launch gate

        // but must leave the active list/register bank unchanged.

        if( cow_only_ready ) begin

            commit_pending <= 1;

            commit_is_list <= hold_flip; // P1271: publish the held list

        end

        // A banked COW metadata commit takes about 4096*3 clocks.  Do not launch it

        // late in blank: crossing into active video would leave sl_active high

        // until the following blank and suppress the SH-2 for an entire frame.

        // Line 260 leaves four complete blank lines (24024 clocks) before line

        // 264, enough for the measured 12293-clock scan/handshake chain.

        // Waiting for rb_busy also guarantees that no old-generation walk is

        // in flight when per-tile committed-bank bits begin to change.

        if( commit_pending && !LVBL && vdump < 10'd260 &&

            !rb_busy && rb_ready ) begin

            slist_ready <= 1;

            commit_pending <= 0;

            // P1271: SI stores this complete list for the next publication.
            commit_inflight <= !(si_scalar && commit_is_list && !hold_flip);

        end

        // Missing the safe launch window is recoverable only before COW starts.

        // Discard the private candidate, release the CPU and retain sl_pend so

        // main takes a new list/register snapshot at the next safe boundary.

        if( commit_pending && !commit_inflight &&

            (LVBL || vdump >= 10'd260) ) begin

            slist_retry <= 1;

            commit_pending <= 0;

            copy_pending <= 0;

        end

        // Character metadata is now committed.  A full candidate flips the

        // list/register bank atomically; an atlas-only candidate merely

        // acknowledges completion and preserves the current list generation.

        if( snap_publish_edge ) begin

            if( snap_publish_list ) begin

                snap_active_bank <= ~snap_active_bank;

                slist_commit <= 1;

            end else begin

                cow_only_commit <= 1;

            end

            publish_seen <= 1;

            commit_inflight <= 0;

        end

    end

end



jtcps3_rbwalk u_rbwalk(
    .pcb_zoom_origin(pcb_zoom_origin),

    .rst        ( rst           ),

    .clk        ( clk           ),

    // Flush/list-copy/publish waiting operate on the inactive snapshot and may

    // overlap rendering of the old coherent generation.  Only exclude walks

    // while Character metadata is being committed and until the atomic bank

    // flip; holding for all of sl_active caused alternating all-black frames.

    // Reserve the renderer lane as soon as a completed candidate is pending.

    // Without this pre-gate, rb_start can be captured on the same edge that

    // commit_inflight rises (NBA), leaving pend_start to launch a walk while

    // COW metadata is already being flipped.

    .start      ( rb_start & slist_valid & ~cow_only_ready & ~commit_pending

                 & ~commit_inflight & ~cow_commit_busy ),

    .abort      ( rb_abort      ),

    .line       ( rb_line       ),

    .clipw      ( rb_clipw      ),

    .busy       ( rb_busy       ),

    .finishing  ( rb_finishing  ),

    .prescan_go ( prescan_go    ),

    .prescan_abort( LVBL | prescan_out_of_time ),

    .prescan_busy( prescan_busy ),

    .prescan_done( prescan_done ),

    .prescan_overflow( prescan_overflow ),

    .prescan_aborted( prescan_aborted ),

    .active_bank( snap_active_bank ),

    .candidate_bank( snap_candidate_bank ),

    .dbg_tablen ( rb_dbg_tablen ),

    .tmap_regs_flat( tmap_regs_flat ),

    .gscroll_flat  ( gscroll_flat   ),

    .lscroll_waddr ( lscroll_waddr  ),

    .lscroll_we    ( lscroll_we     ),

    .lscroll_wdin  ( lscroll_wdin   ),

    .snap_addr  ( snap_raddr    ),

    .snap_bank  ( rb_snap_bank  ),

    .snap_q     ( snap_q        ),
    .snap_word0 ( snap_word0    ),
    .snap_word1 ( snap_word1    ),
    .snap_word2 ( snap_word2    ),

    .map_addr   ( wk_map_addr   ),

    .map_rd     ( wk_map_rd     ),

    .map_data   ( rdmap_data    ),

    .map_ok     ( wk_map_ok_i   ),

    .tile_addr  ( wkchar_addr   ),

    .tile_rd    ( wkchar_rd     ),

    .tile_data  ( cow_tile_data ),

    .tile_ok    ( cow_tile_ok   ),

    .lb_x       ( rb_x          ),

    .lb_we      ( rb_we         ),
    .lb_raw_we  ( rb_raw_we     ),
    .lb_kill    ( rb_kill       ),

    .lb_index   ( rb_index      ),

    .lb_alpha   ( rb_alpha      ),

    .lb_x2      ( rb_x2         ),

    .lb_we2     ( rb_we2        ),

    .lb_index2  ( rb_index2     ),

    .lb_alpha2  ( rb_alpha2     ),

    .lb_x3      ( rb_x3         ),

    .lb_we3     ( rb_we3        ),

    .lb_index3  ( rb_index3     ),

    .lb_alpha3  ( rb_alpha3     ),

    .lb_x4      ( rb_x4         ),

    .lb_we4     ( rb_we4        ),

    .lb_index4  ( rb_index4     ),

    .lb_alpha4  ( rb_alpha4     ),

    .lb_ready   ( rb_ready      ),

    .found_cmd  ( rb_found_cmd  ),

    .saw_record ( rb_saw_record ),

    .saw_sub    ( rb_saw_sub    ),

    .saw_div    ( rb_saw_div    ),

    .saw_yhit   ( rb_saw_yhit   ),

    .dbg_w0     ( rb_dbg_w0     ),

    .dbg_v3     ( rb_dbg_v3     ),

    .dbg_tile   ( rb_dbg_tile   ),

    .dbg_tmmap  ( rb_dbg_tmmap  ),

    .dbg_tmrow  ( rb_dbg_tmrow  ),

    .dbg_kills  ( rb_dbg_kills  ),

    .dbg_maxclk ( rb_dbg_maxclk ),

    .dbg_maxwait( rb_dbg_maxwait),

    .dbg_maxemit( rb_dbg_maxemit),

    .dbg_live_line( rb_dbg_live_line ),

    .dbg_live_st( rb_dbg_live_st ),

    .dbg_live_cst( rb_dbg_live_cst ),

    .dbg_live_walk( rb_dbg_live_walk ),

    .dbg_live_wait( rb_dbg_live_wait ),

    .dbg_live_emit( rb_dbg_live_emit ),

    .dbg_live_qcount( rb_dbg_live_qcount ),

    .probe_addr ( cw_addr       ),

    .dbg_probe  ( rb_dbg_probe  )

);

wire [15:0] rb_dbg_kills, rb_dbg_maxclk, rb_dbg_maxwait, rb_dbg_maxemit;

wire [15:0] rb_dbg_live_walk, rb_dbg_live_wait, rb_dbg_live_emit;

wire [ 9:0] rb_dbg_live_line;

wire [ 5:0] rb_dbg_live_st;

wire [ 4:0] rb_dbg_live_qcount;

wire [ 1:0] rb_dbg_live_cst;

wire [31:0] rb_dbg_w0, rb_dbg_v3, rb_dbg_tile, rb_dbg_tmmap, rb_dbg_tmrow, rb_dbg_probe;

wire rb_found_cmd;



// rdmap lane mux: the snapshot copy reads the LIVE list during sl_active while

// the walker may keep drawing the old snapshot.  Transactions remain atomic;

// walker priority merely stretches the background copy.

// The 128-bit RDMAP lane exposes four consecutive 32-bit words. As with the

// wide tile lane, each SDRAM word needs its two halfwords exchanged to match

// the former 32-bit big-endian lane.

localparam [1:0] RM_IDLE=0, RM_WALK=1, RM_SLIST=2, RM_REL=3;

reg [1:0] rm_st;

always @(posedge clk, posedge rst) begin

    if( rst ) rm_st <= RM_IDLE;

    else case( rm_st )

        RM_IDLE: if( wk_map_rd ) rm_st<=RM_WALK;

                 else if( slrd ) rm_st<=RM_SLIST;

        RM_WALK:  if( rdmap_ok ) rm_st<=RM_REL;

        RM_SLIST: if( rdmap_ok ) rm_st<=RM_REL;

        RM_REL:   if( !rdmap_ok ) rm_st<=RM_IDLE;

        default: rm_st<=RM_IDLE;

    endcase

end

assign rdmap_addr = rm_st==RM_SLIST ? slrd_addr : wk_map_addr;

assign rdmap_rd   = rm_st==RM_SLIST ? slrd :

                    rm_st==RM_WALK  ? wk_map_rd : 1'b0;

assign slrd_ok_i  = rm_st==RM_SLIST && rdmap_ok;

assign wk_map_ok_i= rm_st==RM_WALK  && rdmap_ok;



// ------------------------------------------------------------------ video

jtcps3_video u_video(
    .pcb_zoom_origin(pcb_zoom_origin),

      .diag_line(diag_line),.diag_frame(diag_frame),.diag_miss(diag_miss),

    .rst        ( rst           ),

    .clk        ( clk           ),

    .pxl_cen    ( pxl_cen       ),

    .wide_mode  ( video_wide    ),



    .pal_cpu_addr( pal_cpu_addr ),

    .pal_cold_reset(pal_cold_reset),.pal_allow(pal_allow),.pal_src_valid(pal_valid),.pal_src_write(pal_write),.pal_src_ready(pal_ready),.pal_src_done(pal_done),.pal_src_fault(pal_fault),.pal_terminal(pal_backend_terminal),.pal_initialized(pal_initialized),.pxl_pre(pxl_pre),

    .pal_video_ce(pal_video_ce),.pal_video_lhbl(pal_video_lhbl),.pal_video_lvbl(pal_video_lvbl),.pal_video_hs(pal_video_hs),.pal_video_vs(pal_video_vs),.sram_a(sram_a),.sram_dq_in(sram_dq_in),.sram_dq_out(sram_dq_out),.sram_dq_oe(sram_dq_oe),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),

    .pal_cpu_we ( pal_cpu_we    ),

    .pal_cpu_din( pal_cpu_din   ),

    .pal_cpu_dout( pal_cpu_dout ),

    .ss_cpu_addr( ss_cpu_addr   ),

    .ss_cpu_we  ( ss_cpu_we     ),

    .ss_cpu_din ( ss_cpu_din    ),

    .ss_cpu_dout( ss_cpu_dout   ),

    .ss_hscroll ( ss_hscroll    ),

    .ss_vscroll ( ss_vscroll    ),

    .ss_palbase ( ss_palbase    ),



    .gfx_en     ( gfx_en        ),



    .rb_start   ( rb_start      ),

    .rb_abort   ( rb_abort      ),

    .rb_line    ( rb_line       ),

    .rb_busy    ( rb_busy       ),

    .rb_finishing( rb_finishing ),

    .rb_prescan ( prescan_busy  ),

    .rb_snapshot( 1'b0          ),

    .rb_prescan_only( prescan_busy ),

    .snap_reserve_req( snap_reserve_req ),

    .snap_reserve_release( snap_reserve_release ),

    .rb_prime_held( rb_prime_held ),

    .rb_x       ( rb_x          ),

    .rb_we      ( rb_we         ),
    .rb_raw_we  ( rb_raw_we     ),
    .rb_raw_valid( 1'b1         ),
    .rb_kill    ( rb_kill       ),

    .rb_index   ( rb_index      ),

    .rb_alpha   ( rb_alpha      ),

    .rb_x2      ( rb_x2         ),

    .rb_we2     ( rb_we2        ),

    .rb_index2  ( rb_index2     ),

    .rb_alpha2  ( rb_alpha2     ),

    .rb_x3      ( rb_x3         ),

    .rb_we3     ( rb_we3        ),

    .rb_index3  ( rb_index3     ),

    .rb_alpha3  ( rb_alpha3     ),

    .rb_x4      ( rb_x4         ),

    .rb_we4     ( rb_we4        ),

    .rb_index4  ( rb_index4     ),

    .rb_alpha4  ( rb_alpha4     ),

    .rb_ready   ( rb_ready      ),

    .rb_prescan_overflow( prescan_overflow ),

    .rb_live_line( rb_dbg_live_line ),

    .rb_live_st( rb_dbg_live_st ),

    .rb_live_cst( rb_dbg_live_cst ),

    .rb_live_walk( rb_dbg_live_walk ),

    .rb_live_wait( rb_dbg_live_wait ),

    .rb_live_emit( rb_dbg_live_emit ),

    .rb_live_qcount( rb_dbg_live_qcount ),

    .m2diag     ( {rb_saw_yhit, rb_saw_div, rb_saw_sub, rb_saw_record, rb_found_cmd, slist_valid} ),

    .zoomx_b    ( zoomx_b       ),

    .zoomy_b    ( zoomy_video_q ),
    .zoomy_preclamped( 1'b1 ),

    .zoomx_candidate( zoomx_candidate ),

    .gs0_dbg    ( {gscroll_flat[25:16], gscroll_flat[9:0]} ),

    .w0_dbg     ( 32'd0         ),

    .v3_dbg     ( cw_word       ),  // fila 5: escritura fÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â­sica tile 3a40 row1

    // fila 6: prefetch del comando ranking vs ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Âºltima escritura fÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â­sica

    .tile_dbg   ( rank_cmd_word ),

    .tmmap_dbg  ( {rb_dbg_kills[7:0], rb_dbg_tablen[7:0], rb_dbg_maxclk} ),  // fila 8: kills|tablen|maxclk (overrun)

    .tmrow_dbg  ( {rb_dbg_maxwait, rb_dbg_maxemit} ),  // filas 219/220: reparto espera SDRAM / escritura de pixeles

    .snd_diag   ( video_snd_diag ),

    .snap_diag  ( cw_word        ),

    // KILLDIAG system-state word.  The low half combines the snapshot FSM from

    // main with the publication side in game; the high half retains bus/stall

    // state.  jtcps3_video displays its four bytes on rows 212..215:

    // SYS0=publication/FSM, SYS1=game-side publication, SYS2=CPU/DMA queue

    // liveness, SYS3=snapshot gate conditions.

    .tmap_dbg   ( { hstuck_s[31:16],

                    commit_inflight, commit_pending, copy_pending, prescan_busy,

                    cow_commit_busy, slist_valid, hstuck_s[9:0] } ),

    .rb_clipw   ( rb_clipw      ),



    .hdump      ( hdump         ),

    .vdump      ( vdump         ),

    .LHBL       ( LHBL          ),

    .LVBL       ( LVBL          ),

    .HS         ( HS            ),

    .VS         ( VS            ),

    .red        ( red           ),

    .green      ( green         ),

    .blue       ( blue          )

);



endmodule

