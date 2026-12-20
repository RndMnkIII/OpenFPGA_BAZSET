// emu.sv â€” MiSTer top-level integration for the Fantasia (Comad 940429) core.
//
// Clocking: PLL 50MHz in -> 48MHz clk_sys (all core dividers integer:
//   CPU 12MHz = /4, pixel 5.333MHz = /9, OKI 2MHz = /24).
// SDRAM runs at 48MHz (W9825G6KH-6 rated to 166MHz) with the same clock,
// no clock crossing. CPU accesses complete within the CPU's own bus cycle
// (the controller's ~6-tick access is shorter than the 68K's 8-tick bus
// cycle), so the game runs at full MAME speed with zero wait states except
// during the periodic SDRAM refresh interval (every 375 clk_sys ticks).
//
// Fixed 11 MiB SDRAM image byte map (all family MRAs):
//   0x000000  main/program+bitmap data reserve (5 MiB)
//   0x500000  sprite gfx reserve (2 MiB)
//   0x700000  OKI sample reserve (2 MiB)
//   0x900000  VIEW2/raw gfx reserve (2 MiB)
//
// Video: the core generates 341x262 total / 256x224 active @ 60Hz with
// positive hsync/vsync pulses; MiSTer presents it via the scaler. The
// cabinet's vertical monitor orientation is a display-side setting.

import fantasia_pkg::*;

module emu
(
  `include "sys/emu_ports.vh"
);

  // unused HPS interfaces
  assign ADC_BUS = 'Z;
  assign USER_OUT = '1;
  assign {UART_RTS, UART_TXD, UART_DTR} = 0;

  assign VGA_SL = 0;
  assign VGA_F1 = 0;
`ifdef MISTER_FB
  assign FB_FORCE_BLANK = 1'b0;
`endif
  // Rainbow Islands owner-confirmed DV design: native direct-video never
  // requests the DDR scaler. Analog rotated output uses the scaler only
  // when Direct Video is off; forced_scandoubler is not a scaler request.
  // Follow the actual presented source, not an uncommitted rotation request.
  // Direct Video always bypasses the scaler, irrespective of framebuffer state.
`ifdef MISTER_FB
  assign VGA_SCALER = !direct_video && FB_EN;
`else
  assign VGA_SCALER = 1'b0;
`endif
  assign VGA_DISABLE = 0;
  assign HDMI_FREEZE = 0;
  assign HDMI_BLACKOUT = 0;
  assign HDMI_BOB_DEINT = 0;

  // ---------------- OSD / status ----------------
  wire [1:0] ar = status[122:121];
  wire direct_video;
  // Use MiSTer's DDR frame-store rotation, matching the hardware-proven
  // Galmedes/Asuka-family cores.  Never rotate the game renderer itself:
  // keeping Fantasia in native scan order preserves its verified line-fetch
  // schedule and avoids the corruption seen with the old 180-degree hack.
  // Bit 7 belongs to the launcher. Mode 2 includes both monitor orientations.
  logic mra_portrait = 1'b0;
  logic mra_reverse_portrait = 1'b0;
`ifdef MISTER_FB
  wire [1:0] rot_sel = direct_video || status[57:56] == 2'd3 ? 2'd0 :
                       status[57:56] == 2'd0 ? (mra_portrait ? (mra_reverse_portrait ? 2'd2 : 2'd1) : 2'd0) : status[57:56];
`else
  // No hardware rotator exists; do not advertise rotation or request scaler.
  wire [1:0] rot_sel = 2'd0;
`endif
  wire       no_rotate  = (rot_sel == 2'd0);
  wire       rotate_ccw = (rot_sel == 2'd2);
  // Native cabinet flip is handled inside fantasia_core so it also works in
  // Direct Video and cannot be hidden by the DDR rotation build option.
  wire       vid_flip   = status[61];
  // The PCB drives a 4:3 raster monitor. 256x224 is the sampled active
  // pixel grid, not the physical display aspect. MAME presents ROT0 at 4:3
  // and ROT90 at 3:4; using 8:7 / 7:8 makes rotated games visibly too wide
  // (vertically squashed) compared with the arcade/MAME target.
  // V3.1 aspect metadata only: Original, Full Screen (0/0), or 16:9.
  // Keep the sampled raster/game clocks unchanged and rotate only metadata.
  wire v3_ar_full = (ar == 2'd1);
  wire v3_ar_wide = (ar == 2'd2);
  wire v3_ar_pixels = (ar == 2'd3);
  wire [11:0] v3_arx_base = v3_ar_full ? 12'd0 : (v3_ar_wide ? 12'd16 : (v3_ar_pixels ? 12'd8 : 12'd4));
  wire [11:0] v3_ary_base = v3_ar_full ? 12'd0 : (v3_ar_wide ? 12'd9 : (v3_ar_pixels ? 12'd7 : 12'd3));
  // Aspect follows the presented framebuffer, never an uncommitted request.
`ifdef MISTER_FB
  // Direct Video must also override stale framebuffer rotation metadata.
  wire presentation_rotate = !direct_video && FB_EN;
`else
  wire presentation_rotate = 1'b0;
`endif
  assign VIDEO_ARX = presentation_rotate ? v3_ary_base : v3_arx_base;
  assign VIDEO_ARY = presentation_rotate ? v3_arx_base : v3_ary_base;

  `include "build_id.v"
  localparam CONF_STR = {
    "EXPRO-02 FAMILY;;",
    "P1,Video Settings;",
    "P1O[122:121],Aspect Ratio,Original,Full Screen,16:9,Square Pixels;",
`ifdef MISTER_FB
    "H0P1O[57:56],Rotation (scaler),Auto,CW,CCW,Off;",
`endif
    "P1O[61],Flip Screen,Off,On;",
    "P1O[34],Refresh,60Hz Compatibility,Native;",
    "P2,CRT Geometry;",
    "P2O[35],CRT Geometry,Off,On;",
    "H1P2O[69:64],CRT H Position,0,+1,+2,+3,+4,+5,+6,+7,+8,+9,+10,+11,+12,+13,+14,+15,+16,+17,+18,+19,+20,+21,+22,+23,+24,+24,+24,+24,+24,+24,+24,+24,-28,-28,-28,-28,-28,-27,-26,-25,-24,-23,-22,-21,-20,-19,-18,-17,-16,-15,-14,-13,-12,-11,-10,-9,-8,-7,-6,-5,-4,-3,-2,-1;",
    "H1P2O[73:70],CRT V Position,0,+1,+2,+3,+4,+5,+6,+7,+8,-7,-6,-5,-4,-3,-2,-1;",
    "H1P2O[77:74],Edge Crop H,0,-2,-4,-6,-8,-10,-12,-14,-16,-18,-20,-22,-24,-26,-28,-30;",
    "H1P2O[81:78],Edge Crop V,0,-2,-4,-6,-8,-10,-12,-14,-16,-18,-20,-22,-24,-26,-28,-30;",
    "P2T[62],Reset Geometry;",
    "H2P3,High Scores;",
    "H2P3R[58],Save High Scores;",
    "H2P3T[60],Arm Score Erase;",
    "H2P3R[59],Confirm Score Erase;",
    "DIP;",
    "R[0],Reset;",
    "J1,Shot,Shot2,Start,Coin,Service,Tilt,Pause;",
    "jn,A,B,Start,Select,R,L,X;",
    "jp,A,B,Start,Select,R,L,X;",
    "V,",`BUILD_DATE," B96"
  };

  wire [127:0] status;
  logic [127:0] geometry_reset_status;
  always_comb begin
    geometry_reset_status = status;
    geometry_reset_status[35] = 1'b0;
    geometry_reset_status[62] = 1'b0;
    geometry_reset_status[81:64] = 18'd0;
  end
  wire [10:0] ps2_key;
  wire [1:0] buttons;
  wire forced_scandoubler;
  wire pll_locked;

  // MRA download stream
  wire        ioctl_download;
  wire [15:0] ioctl_index;
  wire [26:0] ioctl_addr;
  wire [15:0] ioctl_dout;
  wire        ioctl_wr;
  wire        ioctl_wait;
  wire        ioctl_upload;
  wire [15:0] hs_ioctl_din;

  wire        hs_upload_req;
  wire        hs_ui_available;

  hps_io #(.CONF_STR(CONF_STR), .WIDE(1)) hps_io
  (
    .clk_sys(clk_sys),
    .HPS_BUS(HPS_BUS),
    .EXT_BUS(),
    .gamma_bus(),
    .forced_scandoubler(forced_scandoubler),
    .buttons(buttons),
    .status(status),
    .status_in(geometry_reset_status), .status_set(status[62]),
    .status_menumask({13'd0, !hs_ui_available, !status[35], direct_video}),
    .direct_video(direct_video),
    .new_vmode(hps_new_vmode),
    // HPS geometry uses the actual presented framebuffer, not the pending request.
    .video_rotated(presentation_rotate),
    .ps2_key(ps2_key),
    .joystick_0(joystick_0),
    .joystick_1(joystick_1),
    .ioctl_download(ioctl_download),
    .ioctl_index(ioctl_index),
    .ioctl_addr(ioctl_addr),
    .ioctl_dout(ioctl_dout),
    .ioctl_wr(ioctl_wr),
    .ioctl_upload(ioctl_upload),
    .ioctl_upload_req(hs_upload_req),
    .ioctl_upload_index(8'd2),
    .ioctl_din(hs_ioctl_din),
    .ioctl_rd(),
    // This connection is load-bearing on real MiSTer hardware. hps_io drives
    // HPS_BUS[37] from ioctl_wait; leaving the input open disables ARM-side
    // backpressure and lets an 11 MiB MRA stream outrun the SDRAM FIFO.
    .ioctl_wait(ioctl_wait)
  );

  // Joystick data arrives via the hps_io joystick ports (SPI command 0x02),
  // NOT via the OSD status word.  The proven MiSTer bit order used by this
  // core is bit0=Right, bit1=Left, bit2=Down, bit3=Up; MRA-declared buttons
  // follow. Normal modes retain 4=Shot,5=Shot2,6=Start,7=Coin.
  // Modes 7/8 are 3-button MAME inputs: 4/5/6=buttons1/2/3,7=Start,8=Coin,9=Pause.
  wire [31:0] joystick_0, joystick_1;

  // ---------------- clocks ----------------
  wire clk_sys;
  wire clk_sdram_mem;
  wire clk_sdram_cap;
  pll pll
  (
    .refclk(CLK_50M),
    .rst(RESET),
    .outclk_0(clk_sys),       // 48MHz, 0 degrees
    .outclk_1(clk_sdram_mem), // 48MHz, 180 degrees to SDRAM_CLK
    .outclk_2(clk_sdram_cap), // 48MHz, +5.208ns DQ capture
    .locked(pll_locked)
  );

  // SDRAM controller keeps running (and refreshing) through the download;
  // only the core and the mr adapter are held in reset while ROMs stream in.
  // Assertion remains asynchronous, even with PLL/clk_sys stopped.
  // Release after three rising system-clock edges with reset/lock healthy.
  wire power_reset_raw = RESET | ~pll_locked;
  (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *)
  logic [2:0] power_reset_pipe = 3'b111;
  always_ff @(posedge clk_sys or posedge power_reset_raw) begin
    if (power_reset_raw) power_reset_pipe <= 3'b111;
    else power_reset_pipe <= {power_reset_pipe[1:0], 1'b0};
  end
  wire power_reset = power_reset_pipe[2];

  // MRA ROM index 1 carries a one-byte board-mode selector. Index 0 remains
  // the standardized 11 MiB game image, so the production downloader path
  // and its backpressure remain unchanged for every game.
  // MRA metadata is sent before index 0 by Main_MiSTer's SAX XML loader.
  // Stage it until this transfer's exact payload and bitmap clear complete.
  // Never switch the active ROM's board_mode (clocking and address map) early.
  logic [3:0] board_mode = MODE_COMAD_VIEW2;
  logic       board_mode_valid = 1'b0;
  logic [3:0] hs_profile = 4'd0;

  logic dl_image_valid;
  logic fb_clear_busy, fb_clear_done;
  wire user_reset = status[0] | buttons[1];
  wire hard_reset = power_reset;
  wire dl_selected = ioctl_download && (ioctl_index == 16'd0);
  logic dl_selected_d, board_meta_select_d;
  wire dl_stream_start = dl_selected && !dl_selected_d;
  wire board_meta_select = ioctl_download && (ioctl_index == 16'd1);
  wire board_meta_wr = ioctl_wr && board_meta_select && (ioctl_addr == 27'd0);
  wire hs_meta_wr = ioctl_wr && ioctl_download && (ioctl_index == 16'd3) && (ioctl_addr == 27'd0);

  logic meta_pending, meta_valid, session_meta_valid;
  logic [7:0] meta_staged, meta_session;
  logic [3:0] hs_staged, hs_session;
  wire data_session_complete = dl_complete && !dl_selected && !dl_owner &&
        fb_clear_done && !dl_overflow && (dl_words_written == dl_words_accepted);

  // Metadata before a load immediately blocks old-game execution. A missing or
  // malformed packet never validates another payload using historical metadata.
  wire core_reset_raw = hard_reset | user_reset | board_meta_select | meta_pending |
               dl_selected | dl_owner | fb_clear_busy | ~dl_image_valid | ~board_mode_valid;
  wire owner_idle;
  wire sd_ack;
  // The GAME transport remains powered during a user reset. Fence every
  // reset generation until accepted Port A and sprite operations have retired.
  logic core_reset_hold = 1'b1;
  always_ff @(posedge clk_sys) begin
    if (core_reset_raw) core_reset_hold <= 1'b1;
    else if (owner_idle && !sd_ack) core_reset_hold <= 1'b0;
  end
  wire reset = core_reset_raw | core_reset_hold;

  always_ff @(posedge clk_sys) begin
    if (power_reset) begin
      dl_selected_d <= 1'b0;
      board_meta_select_d <= 1'b0;
      dl_image_valid <= 1'b0;
      mra_portrait <= 1'b0;
      mra_reverse_portrait <= 1'b0;
      board_mode <= MODE_COMAD_VIEW2;
      board_mode_valid <= 1'b0;
      hs_profile <= 4'd0;
      meta_pending <= 1'b0;
      meta_valid <= 1'b0;
      session_meta_valid <= 1'b0;
      meta_staged <= 8'd0;
      meta_session <= 8'd0;
      hs_staged <= 4'd0;
      hs_session <= 4'd0;
    end else begin
      dl_selected_d <= dl_selected;
      board_meta_select_d <= board_meta_select;
      if (board_meta_select) begin
        // A packet start, even one interrupted before its first data word,
        // holds the old game. If overlapping a prior load, do not let it commit.
        meta_pending <= 1'b1;
        dl_image_valid <= 1'b0;
        session_meta_valid <= 1'b0;
        if (!board_meta_select_d) begin
          meta_valid <= 1'b0;
          hs_staged <= 4'd0;
        end
        if (board_meta_wr) begin
          meta_staged <= ioctl_dout[7:0];
          meta_valid <= (ioctl_dout[3:0] <= MODE_ZIPZAP);
          hs_staged <= 4'd0;
        end
      end else if (dl_stream_start) begin
        meta_pending <= 1'b0;
        dl_image_valid <= 1'b0;
        session_meta_valid <= meta_pending && meta_valid && !dl_owner;
        meta_session <= meta_staged;
        hs_session <= hs_staged;
        meta_valid <= 1'b0;
      end else if (data_session_complete && session_meta_valid && !meta_pending) begin
        dl_image_valid <= 1'b1;
        session_meta_valid <= 1'b0;
        mra_portrait <= meta_session[7];
        mra_reverse_portrait <= meta_session[6];
        board_mode <= meta_session[3:0];
        board_mode_valid <= 1'b1;
        hs_profile <= hs_session;
      end
      if (hs_meta_wr && meta_pending && meta_valid)
        hs_staged <= ioctl_dout[3:0];
    end
  end

  // ---------------- core ----------------
  // JAMMA inputs, packed per MAME expro02.cpp ports (fantasia = galsnew
  // variant; verified vs docs/mame/expro02.cpp lines 420-493, 540-546):
  //   DSW1 word: [7:0]=SWA dips, [8:13]=P1 Up/Down/Left/Right/Shot/Shot2.
  //   DSW2 word: [7:0]=SWB dips, [8:13]=P2 Up/Down/Left/Right/Shot/Shot2.
  //   SYSTEM word: [8]=Start1, [9]=Start2, [10]=Coin1, [11]=Coin2.
  // All game-side inputs are active low. Modes 0-6 keep the proven two-button
  // MRA order. Modes 7/8 use the MAME 8-way macro with BUTTON3 at DSW bit 0x4000.
  wire [15:0] joya = joystick_0[15:0];
  wire [15:0] joyb = joystick_1[15:0];
  wire three_button_mode = (board_mode == MODE_GALHUSTL) || (board_mode == MODE_ZIPZAP);
  wire p1_button3 = three_button_mode ? joya[6] : 1'b0;
  wire p2_button3 = three_button_mode ? joyb[6] : 1'b0;
  wire p1_start   = three_button_mode ? joya[7] : joya[6];
  wire p2_start   = three_button_mode ? joyb[7] : joyb[6];
  wire p1_coin    = three_button_mode ? joya[8] : joya[7];
  wire p2_coin    = three_button_mode ? joyb[8] : joyb[7];
  wire cab_service= three_button_mode ? 1'b0    : joya[8];
  wire cab_tilt   = three_button_mode ? 1'b0    : joya[9];

  // MiSTer joystick direction bits are [0]=Right, [1]=Left, [2]=Down,
  // [3]=Up (verified against the hardware-proven Galmedes core).  Fantasia's
  // MAME input word is bit8=Up, bit9=Down, bit10=Left, bit11=Right, so expose
  // a game-local U/D/L/R ordering before packing DSW1/DSW2 below.
  // Neutralize opposites on either axis. In four-way game modes, a diagonal
  // transition favors the newly closed switch; an ambiguous simultaneous
  // transition chooses horizontal. Hold the choice while the input is static.
  // Eight-way modes preserve all valid diagonals.
  function automatic [3:0] joy_clean(input [3:0] d);
    joy_clean = {((d[3:2] == 2'b11) ? 2'b00 : d[3:2]),
                 ((d[1:0] == 2'b11) ? 2'b00 : d[1:0])};
  endfunction

  function automatic [3:0] joy_four(input [3:0] d, previous, selected);
    reg [3:0] choice;
    begin
      choice = d;
      if (d == previous) choice = selected & d;
      else if ((|d[3:2]) && (|d[1:0])) begin
        choice = d & ~previous;
        if ((|choice[3:2]) && (|choice[1:0]))
          choice[3:2] = 2'b00;
      end
      joy_four = choice;
    end
  endfunction

  wire [3:0] joya_clean = joy_clean(joya[3:0]);
  wire [3:0] joyb_clean = joy_clean(joyb[3:0]);
  logic [3:0] joya_prev, joyb_prev, joya_chosen, joyb_chosen;
  wire [3:0] joya_four = joy_four(joya_clean,joya_prev,joya_chosen);
  wire [3:0] joyb_four = joy_four(joyb_clean,joyb_prev,joyb_chosen);
  always_ff @(posedge clk_sys) begin
    if (reset) begin
      joya_prev <= 4'd0; joyb_prev <= 4'd0;
      joya_chosen <= 4'd0; joyb_chosen <= 4'd0;
    end else begin
      joya_prev <= joya_clean; joyb_prev <= joyb_clean;
      joya_chosen <= joya_four; joyb_chosen <= joyb_four;
    end
  end
  wire [3:0] joya_dir = three_button_mode ? joya_clean : joya_four;
  wire [3:0] joyb_dir = three_button_mode ? joyb_clean : joyb_four;
  wire [15:0] joya_game = {joya[15:4], joya_dir[0], joya_dir[1], joya_dir[2], joya_dir[3]};
  wire [15:0] joyb_game = {joyb[15:4], joyb_dir[0], joyb_dir[1], joyb_dir[2], joyb_dir[3]};
  // MiSTer MRA <switches> are delivered at ioctl index 254, one byte per
  // address.  Keep power-up defaults identical to the physical/MAME defaults
  // so the core also behaves correctly before the HPS sends the switch block.
  logic [7:0] dip_swa = 8'hFF, dip_swb = 8'hFF;
  always_ff @(posedge clk_sys) begin
    if (ioctl_wr && (ioctl_index == 16'd254)) begin
      // hps_io WIDE=1 advances ioctl_addr by two and packs bytes A/A+1 as
      // {byte[A+1],byte[A]}. The two-byte switch block therefore arrives in
      // one write at address 0: low=SWA, high=SWB. Address 1 is retained as
      // a byte-mode compatibility fallback.
      if (ioctl_addr == 27'd0) begin
        dip_swa <= ioctl_dout[7:0];
        dip_swb <= ioctl_dout[15:8];
      end else if (ioctl_addr == 27'd1) begin
        dip_swb <= ioctl_dout[7:0];
      end
    end
  end
  wire [7:0] p1_input_hi = three_button_mode
      ? ~{1'b0, p1_button3, joya_game[5], joya_game[4], joya_game[3:0]}
      : ~{2'b00, joya_game[5], joya_game[4], joya_game[3:0]};
  wire [7:0] p2_input_hi = three_button_mode
      ? ~{1'b0, p2_button3, joyb_game[5], joyb_game[4], joyb_game[3:0]}
      : ~{2'b00, joyb_game[5], joyb_game[4], joyb_game[3:0]};
  wire [15:0] dsw1 = {p1_input_hi, dip_swa};
  wire [15:0] dsw2 = {p2_input_hi, dip_swb};
  // SYSTEM[8:11] = Start1, Start2, Coin1, Coin2; bit13=Tilt, bit14=Service.
  // Modes 7/8 use SYSTEM_NO_TILT in MAME, so those cabinet inputs stay inactive.
  wire [15:0] system_in = ~{1'b0, cab_service, cab_tilt, 1'b0,
                            p2_coin, p1_coin, p2_start, p1_start, 8'b0};

  wire pause_button = three_button_mode ? (joya[9] | joyb[9]) : (joya[10] | joyb[10]);
  logic pause_button_d, paused;
  always_ff @(posedge clk_sys) begin
    pause_button_d <= pause_button;
    if (reset) paused <= 1'b0;
    else if (pause_button && !pause_button_d) paused <= ~paused;
  end

  logic hs_busy_save, hs_save_done, hs_save_refused, hs_clear_done, hs_restored, hs_no_file;
  logic hs_clear_req = 1'b0;
  logic hs_clean_armed = 1'b0;
  logic [28:0] hs_clean_arm_timeout = 29'd0;
  // Track levels even while unavailable, preventing stale cached/held status
  // from becoming a new command when the next game/profile becomes valid.
  logic hs_ui_save_d = 1'b1, hs_ui_arm_d = 1'b1, hs_ui_confirm_d = 1'b1;
  wire hs_meta_update = ioctl_wr && ((ioctl_index == 16'd1) || (ioctl_index == 16'd3));
  assign hs_ui_available = (hs_profile >= 4'd1) && (hs_profile <= 4'd8) &&
                           !reset && !ioctl_download && !hs_meta_update;
  wire hs_save_ui_req = hs_ui_available && status[58] && !hs_ui_save_d;
  always_ff @(posedge clk_sys) begin
    hs_ui_save_d <= status[58];
    hs_ui_arm_d <= status[60];
    hs_ui_confirm_d <= status[59];
    hs_clear_req <= 1'b0;
    if (!hs_ui_available || hs_clear_done) begin
      hs_clean_armed <= 1'b0;
      hs_clean_arm_timeout <= 29'd0;
    end else if (status[59] && !hs_ui_confirm_d) begin
      // A fresh confirm is accepted only after a distinct arm click was
      // released; simultaneous/stale/expired requests can never erase.
      if (hs_clean_armed && !status[60] && hs_clean_arm_timeout != 0)
        hs_clear_req <= 1'b1;
      hs_clean_armed <= 1'b0;
      hs_clean_arm_timeout <= 29'd0;
    end else if (status[60] && !hs_ui_arm_d && !status[59]) begin
      hs_clean_armed <= 1'b1;
      hs_clean_arm_timeout <= 29'd480000000; // ten seconds at 48 MHz
    end else if (hs_clean_armed) begin
      if (hs_clean_arm_timeout > 29'd1)
        hs_clean_arm_timeout <= hs_clean_arm_timeout - 1'b1;
      else begin
        hs_clean_armed <= 1'b0;
        hs_clean_arm_timeout <= 29'd0;
      end
    end
  end

  logic [22:0] mr_addr;
  logic        mr_req, mr_wr;
  logic [1:0]  mr_be;
  logic [15:0] mr_dout;
  logic        mr_ack;
  logic        mr_new;
  logic [15:0] mr_q;

  logic        ce_pix;
  logic [8:0]  hcount, vcount;
  logic        hblank, vblank, hsync, vsync, video_on;
  logic [23:0] rgb_out;
  logic        core_out_ce, core_out_on;
  logic [8:0]  core_out_x, core_out_y;
  logic signed [19:0] pcm_out;
  logic        ce_sample;

  wire hist_mem_rd,hist_mem_wr,hist_mem_busy,hist_mem_rvalid;
  wire [28:0] hist_mem_addr;
  wire [7:0] hist_mem_count;
  wire [63:0] hist_mem_wdata;
  wire rot_mem_wr,rot_mem_busy,rot_pending;
  wire [28:0] rot_mem_addr;
  wire [63:0] rot_mem_data;
  wire [7:0] rot_mem_be;
  assign DDRAM_CLK=clk_sys;
  baz_history_arb history_arb(
    .clk(clk_sys),.power_reset(power_reset),
    .rot_wr(rot_mem_wr),.rot_addr(rot_mem_addr),.rot_data(rot_mem_data),.rot_be(rot_mem_be),.rot_busy(rot_mem_busy),.rot_pending(rot_pending),
    .hist_rd(hist_mem_rd),.hist_wr(hist_mem_wr),.hist_addr(hist_mem_addr),.hist_data(hist_mem_wdata),.hist_count(hist_mem_count),
    .hist_busy(hist_mem_busy),.hist_rvalid(hist_mem_rvalid),
    .ddr_rd(DDRAM_RD),.ddr_wr(DDRAM_WE),.ddr_addr(DDRAM_ADDR),.ddr_data(DDRAM_DIN),
    .ddr_be(DDRAM_BE),.ddr_count(DDRAM_BURSTCNT),.ddr_busy(DDRAM_BUSY),.ddr_rvalid(DDRAM_DOUT_READY)
  );
  fantasia_core core
  (
    .clk(clk_sys),
    .reset(reset),
    .cpu_hold_reset(1'b0),
    .board_mode(board_mode),
    .hs_profile(hs_profile),
    // Presentation rotation now lives exclusively in screen_rotate below.
    .video_rotate180(1'b0),
    .video_flip(vid_flip),
    .pause(paused),
    .force_60hz(compat60_active),
    .video_diag_view(3'd0),
    .hs_save_req(hs_save_ui_req),
    .hs_clear_req(hs_clear_req),
    .ioctl_download(ioctl_download), .ioctl_upload(ioctl_upload),
    .ioctl_wr(ioctl_wr), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout),
    .ioctl_index(ioctl_index), .hs_ioctl_din(hs_ioctl_din),
    .hs_upload_req(hs_upload_req), .hs_busy_save(hs_busy_save),
    .hs_save_done(hs_save_done), .hs_save_refused(hs_save_refused),
    .hs_clear_done(hs_clear_done), .hs_restored(hs_restored), .hs_no_file(hs_no_file),
    .mr_addr(mr_addr),
    .mr_req(mr_req),
    .mr_new(mr_new),
    .mr_wr(mr_wr),
    .mr_be(mr_be),
    .mr_dout(mr_dout),
    .mr_ack(mr_ack),
    .mr_q(mr_q),
    .fb_b_addr(sd_b_addr),
    .fb_b_req(sd_b_req),
    .fb_b_busy(sd_b_busy),
    .fb_b_valid(sd_b_valid),
    .fb_b_q(sd_b_dout),
    .fb_b_done(sd_b_done),
    .spr_b_addr(sd_s_addr), .spr_b_req(sd_s_req), .spr_b_busy(sd_s_busy),
    .spr_b_valid(sd_s_valid), .spr_b_q(sd_s_dout), .spr_b_done(sd_s_done),
    .hist_mem_rd(hist_mem_rd),.hist_mem_wr(hist_mem_wr),
    .hist_mem_addr(hist_mem_addr),.hist_mem_count(hist_mem_count),.hist_mem_wdata(hist_mem_wdata),
    .hist_mem_busy(hist_mem_busy),.hist_mem_rvalid(hist_mem_rvalid),.hist_mem_rdata(DDRAM_DOUT),
    .dsw1(dsw1),
    .dsw2(dsw2),
    .system_in(system_in),
    .ce_pix(ce_pix),
    .hcount(hcount),
    .vcount(vcount),
    .hblank(hblank),
    .vblank(vblank),
    .hsync(hsync),
    .vsync(vsync),
    .video_on(video_on),
    .pen_out(),
    .rgb_out(rgb_out),
    .out_ce(core_out_ce), .out_on(core_out_on),
    .out_x(core_out_x), .out_y(core_out_y),
    .pcm_out(pcm_out),
    .ce_sample(ce_sample),
    .iack(),
    .debug_cpu_req(),
    .debug_cpu_addr(),
    .debug_cpu_ack(),
    .debug_cpu_grant(),
    .debug_cpu_raw_ack(),
    .debug_cpu_dtack(),
    .debug_tile_activity(),
    .debug_sprite_activity(),
    .debug_video_mem_activity(),
    .debug_fb_line_miss(),
    .debug_oki_activity(),
    .debug_sprite_bus(),
    .debug_view2_bus(),
    .debug_fb_bus(),
    .debug_cpu_extreset(), .debug_cpu_pwrup(), .debug_cpu_tstate(), .debug_tick()
  );

  // ---------------- SDRAM ----------------
  logic [22:0] sd_addr;
  logic        sd_we;
  logic [1:0]  sd_be;
  logic [15:0] sd_din;
  logic        sd_strobe;
  logic [15:0] sd_q;

  // B7 framebuffer burst port. The proven SDRAM adapter services each
  // 256-word bitmap line as 32 hardware-proven 8-word page-mode chunks.
  logic [22:0] sd_b_addr;
  logic        sd_b_req;
  logic        sd_b_busy, sd_b_valid, sd_b_done;
  logic [31:0] sd_b_dout;
  // Sprite graphics row stream. Each 16px row is two 2-word SDRAM bursts.
  logic [22:0] sd_s_addr;
  logic        sd_s_req;
  logic        sd_s_busy, sd_s_valid, sd_s_done;
  logic [15:0] sd_s_dout;



  // There is exactly one posted-write queue, inside fantasia_core.  Port A of
  // sdram_cntl already latches a request in S_IDLE and ignores the request
  // level while the access and precharge complete, so another queue here is
  // both redundant and unsafe: it re-enqueues a held core write every clock
  // and never returns mr_ack for those writes, pinning the core queue forever.
  // Drive the controller directly from the core's held transaction instead.
  logic dl_owner;
  assign sd_addr   = mr_addr;
  assign sd_we     = mr_wr;
  assign sd_be     = mr_be;
  assign sd_din    = mr_dout;
  assign sd_strobe = mr_req;
  assign mr_q      = sd_q;

  // ---------------- ROM download (MRA -> SDRAM) ----------------
  logic        dl_complete, dl_overflow;
  logic [31:0] dl_words_written, dl_words_accepted;
  logic [22:0] dl_pa_addr;
  logic        dl_pa_we, dl_pa_req, dl_pa_new;
  logic [1:0]  dl_pa_be;
  logic [15:0] dl_pa_din;
  logic        dl_ioctl_wait;
  assign ioctl_wait = dl_ioctl_wait;
  assign dl_owner = dl_downloader_busy;
  // The ROM downloader must survive status/button reset while MiSTer streams the MRA image.
  // B2 hardware proved that coupling user_reset to dl_owner makes the downloader self-reset
  // every time it becomes busy, leaving final word counters at zero and holding the CPU forever.
  wire loader_reset = power_reset;

  // The 11 MiB MRA payload ends at word 0x57ffff. Local bitmap words
  // 0x580000..0x58ffff (FG), 0x590000..0x59ffff (BG) otherwise power up with
  // undefined data. Zero-fill them after each clean ROM transfer.
  logic [22:0] fb_clear_addr;
  logic        fb_clear_req, fb_clear_new;
  wire fb_clear_start = dl_complete && !dl_selected && !dl_owner && !dl_overflow &&
                        (dl_words_written == dl_words_accepted) &&
                        !fb_clear_busy && !fb_clear_done;
  fantasia_fb_init fb_init (
    .clk(clk_sys), .reset(power_reset | dl_stream_start),
    .start(fb_clear_start), .ack(fb_clear_ack),
    .addr(fb_clear_addr), .req(fb_clear_req), .txn_new(fb_clear_new),
    .busy(fb_clear_busy), .done(fb_clear_done)
  );

  wire [22:0] pa_addr;
  wire pa_we, pa_req, pa_new, fb_clear_ack, dl_sd_ack, sprite_allow;
  wire [1:0] pa_be;
  wire [15:0] pa_din;
  baz_expro02_porta_owner porta_owner (
    .clk(clk_sys), .power_reset(power_reset),
    .load_selected(dl_selected), .load_busy(dl_downloader_busy),
    .clear_busy(fb_clear_busy), .transport_idle(owner_idle), .sd_ack(sd_ack),
    .game_addr(sd_addr), .game_we(sd_we), .game_be(sd_be), .game_din(sd_din),
    .game_req(sd_strobe && !reset), .game_new(mr_new && !reset),
    .load_addr(dl_pa_addr), .load_din(dl_pa_din), .load_req(dl_pa_req), .load_new(dl_pa_new),
    .clear_addr(fb_clear_addr), .clear_req(fb_clear_req), .clear_new(fb_clear_new),
    .pa_addr(pa_addr), .pa_we(pa_we), .pa_be(pa_be), .pa_din(pa_din), .pa_req(pa_req), .pa_new(pa_new),
    .game_ack(mr_ack), .load_ack(dl_sd_ack), .clear_ack(fb_clear_ack), .sprite_allow(sprite_allow)
  );

  logic dl_downloader_busy;
  wire  sdram_idle;
  localparam integer EXPRO02_IMAGE_WORDS = FAMILY_IMAGE_WORDS;
  rom_downloader #(.EXPECTED_WORDS(EXPRO02_IMAGE_WORDS)) downloader (
    .clk(clk_sys), .reset(loader_reset),
    .ioctl_download(ioctl_download), .ioctl_index(ioctl_index),
    .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_wr(ioctl_wr),
    .ioctl_wait(dl_ioctl_wait), .sd_ack(dl_sd_ack),
    .pa_addr(dl_pa_addr), .pa_we(dl_pa_we), .pa_be(dl_pa_be), .pa_din(dl_pa_din),
    .pa_req(dl_pa_req), .pa_new(dl_pa_new), .busy(dl_downloader_busy), .complete(dl_complete),
    .overflow(dl_overflow), .words_written(dl_words_written),
    .words_accepted(dl_words_accepted)
  );

  // B7 hardware path: use the physical-model-verified, middle-eye DQ capture
  // adapter. This is the same controller exercised by the B7 full-renderer
  // and full-boot simulations; do not substitute the older custom controller.
  sdram_cntl_proven #(.CLK_HZ(48_000_000)) sdram
  (
    .clk(clk_sys),
`ifdef SDRAM_PHASE_CAPTURE
    .clk_mem(clk_sdram_mem),
    .clk_cap(clk_sdram_cap),
`endif
    .reset(power_reset),
    .a_addr(pa_addr),
    .a_we(pa_we),
    .a_be(pa_be),
    .a_din(pa_din),
    .a_req(pa_req),
    .a_new(pa_new),
    .a_ack(sd_ack),
    .dbg_idle(sdram_idle), .owner_idle(owner_idle),
    .a_dout(sd_q),
    .b_addr(sd_b_addr),
    .b_req(sd_b_req),
    .b_busy(sd_b_busy),
    .b_valid(sd_b_valid),
    .b_dout(sd_b_dout),
    .b_done(sd_b_done),
    .s_addr(sd_s_addr), .s_req(sd_s_req && sprite_allow && !reset), .s_busy(sd_s_busy),
    .s_valid(sd_s_valid), .s_dout(sd_s_dout), .s_done(sd_s_done),
    .DRAM_CLK(SDRAM_CLK),
    .DRAM_ADDR(SDRAM_A),
    .DRAM_BA(SDRAM_BA),
    .DRAM_CKE(SDRAM_CKE),
    .DRAM_CS_N(SDRAM_nCS),
    .DRAM_RAS_N(SDRAM_nRAS),
    .DRAM_CAS_N(SDRAM_nCAS),
    .DRAM_WE_N(SDRAM_nWE),
    .DRAM_DQ(SDRAM_DQ),
    .DRAM_DQM({SDRAM_DQMH, SDRAM_DQML})
  );

  // SDRAM_CLK is generated inside sdram_proven with the same canonical
  // MiSTer DDR output cell used by its hardware-proven timing path.

  // ---------------- video ----------------
  // The core generates the video in its native scan order. CRT position
  // controls move sync relative to active pixels directly; no CRT Adjust
  // framebuffer/module is used.
  assign CLK_VIDEO = clk_sys;
  // V3 compatibility 60Hz boots by default. Status bit 34 selects Native.
  // Commit changes only on the final pixel of a completed native raster,
  // so HS/VS/DE and game/IRQ raster cannot change their rate mid-frame.
  // CPU, SDRAM and OKI clocks remain native and are never switched.
  logic compat60_active;
  logic use_scan_double;
  logic hps_new_vmode = 1'b0;
  logic hps_compat60_seen = 1'b1;
  logic hps_scan_double_seen = 1'b0;
  always_ff @(posedge clk_sys) begin
    if ((hps_compat60_seen != compat60_active) || (hps_scan_double_seen != use_scan_double)) begin
      hps_compat60_seen <= compat60_active;
      hps_scan_double_seen <= use_scan_double;
      hps_new_vmode <= ~hps_new_vmode;
    end
  end
  always_ff @(posedge clk_sys) begin
    if (reset) compat60_active <= 1'b1;
    else if (ce_pix && (hcount == 9'd340) && (vcount == 9'd261))
      compat60_active <= ~status[34];
  end
  logic signed [6:0] crt_hpos_s;
  logic signed [4:0] crt_vpos_s;
  logic [3:0] crt_hcrop_r, crt_vcrop_r;
  wire signed [6:0] crt_hreq = $signed({status[69], status[69:64]});
  wire [3:0] crt_vraw = status[73:70];
  wire signed [4:0] crt_vreq = (crt_vraw <= 4'd8) ?
                                $signed({1'b0, crt_vraw}) : $signed({1'b1, crt_vraw});
  // Move VSync by at most one scanline per frame. Abrupt shortening
  // perturbs the framework's measured DV DE height for a subsequent frame.
  wire signed [4:0] crt_vtarget = (!status[35] || status[62]) ? 5'sd0 : crt_vreq;
  always_ff @(posedge clk_sys) begin
    if (reset) begin crt_hpos_s <= 0; crt_vpos_s <= 0; crt_hcrop_r <= 0; crt_vcrop_r <= 0; end
    else if (ce_pix && (hcount == 0) && (vcount == 0)) begin
      if (crt_vpos_s < crt_vtarget) crt_vpos_s <= crt_vpos_s + 5'sd1;
      else if (crt_vpos_s > crt_vtarget) crt_vpos_s <= crt_vpos_s - 5'sd1;
      // Leave at least two pixel clocks on either side of HS.
      if (!status[35] || status[62]) begin
        crt_hpos_s <= 0;
        crt_hcrop_r <= 0; crt_vcrop_r <= 0;
      end else begin
        crt_hpos_s <= (crt_hreq < -7'sd28) ? -7'sd28 :
                      (crt_hreq >  7'sd24) ?  7'sd24 : crt_hreq;
        crt_hcrop_r <= status[77:74]; crt_vcrop_r <= status[81:78];
      end
    end
  end
  // T1 samples advanced raster counters. Last blank sample is tagged 511
  // and next line; normalize wrapper coordinates without touching RGB.
  wire [8:0] transport_x = core_out_x==9'd511 ? 9'd340 : core_out_x;
  wire [8:0] transport_y = core_out_x==9'd511 ?
      (core_out_y==0 ? 9'd261 : core_out_y-9'd1) : core_out_y;
  wire [8:0] crt_hstart = 9'd286 + {{2{crt_hpos_s[6]}},crt_hpos_s};
  wire [8:0] crt_vstart = 9'd241 + {{4{crt_vpos_s[4]}},crt_vpos_s};
  wire [8:0] crt_hcrop = {5'd0, crt_hcrop_r};
  wire [8:0] crt_vcrop = {5'd0, crt_vcrop_r};
  wire crt_size_visible = (transport_x >= crt_hcrop) && (transport_x < (9'd256 - crt_hcrop)) &&
                          (transport_y >= crt_vcrop) && (transport_y < (9'd224 - crt_vcrop));

  // fb_layers finishes RGB several clk_sys ticks after the native ce_pix.
  // Its out_ce rises one clock before the registered RGB changes, so delay
  // that pulse once more: at the consuming clock edge RGB/out_x/out_y are
  // already stable and CE_PIXEL names the pixel actually present on VGA_R/G/B.
  logic video_ce_aligned;
  always_ff @(posedge clk_sys) begin
    if (reset) video_ce_aligned <= 1'b0;
    else       video_ce_aligned <= core_out_ce;
  end

  // Rebuild native and CRT-shifted sync from the compositor's completed-pixel
  // coordinates.  This keeps RGB, DE, CE and sync in one raster phase instead
  // of mixing delayed RGB with the undelayed vdc counters.
  wire video_hsync_aligned = (transport_x >= 9'd256) && (transport_x < 9'd280);
  wire video_vsync_aligned = (transport_y >= 9'd224) && (transport_y < 9'd227);
  wire crt_hsync_aligned   = (transport_x >= crt_hstart) &&
                             (transport_x < (crt_hstart + 9'd24));
  wire crt_vsync_aligned   = (transport_y >= crt_vstart) &&
                             (transport_y < (crt_vstart + 9'd3));

  wire hs_msg_on; wire [23:0] hs_msg_rgb;
  hs_message #(.H_VISIBLE(10'd256), .V_VISIBLE(10'd224), .V_FIRST(10'd0)) u_hs_message(
    .clk_sys(clk_sys), .hpos(hcount), .vpos(vcount), .no_rotate(no_rotate), .rotate_ccw(rotate_ccw), .flip(vid_flip),
    .restored(1'b0), .busy_save(hs_busy_save), .save_done(hs_save_done),
    .save_refused(hs_save_refused), .clear_done(hs_clear_done), .no_file(1'b0), .overlay_on(hs_msg_on), .overlay_rgb(hs_msg_rgb));
  wire transport_ce_raw = video_ce_aligned;
  wire transport_de_raw = core_out_on;
  wire [23:0] base_video_rgb = rgb_out;
  wire base_video_hs = video_hsync_aligned;
  wire base_video_vs = video_vsync_aligned;

  wire [23:0] gameplay_rgb_sized = crt_size_visible ? base_video_rgb : 24'h000000;
  wire [23:0] final_video_rgb = paused ? gameplay_rgb_sized : hs_msg_on ? hs_msg_rgb : gameplay_rgb_sized;
  wire transport_hs_raw = crt_hsync_aligned;
  wire transport_vs_raw = crt_vsync_aligned;
  // Guard signed CRT offsets: sync is never allowed inside enabled pixels.
  // Extreme negative CRT positions intentionally clip the overlapping edge.
  // Native raster/CPU/gameplay/video clocks and sync pulse widths are unchanged.
  wire transport_sync_active = transport_hs_raw || transport_vs_raw;
  wire transport_de_safe = transport_de_raw && !transport_sync_active;
  wire [23:0] transport_rgb_safe = transport_sync_active ? 24'h000000 : final_video_rgb;
  wire [26:0] transport_video_d = {transport_rgb_safe,transport_hs_raw,transport_vs_raw,transport_de_safe};
  wire [26:0] stable_video_d;
  wire stable_video_hb, stable_video_ce;
  // Native EXPRO-02 timing is already integer-divided and now bypasses the
  // retimer entirely. Only the fractional forced-60Hz transport is retimed.
  // EXPRO native uses a /9 integer CE (3069 clocks/line); compatibility
  // is an exact rational 341/3054 (3054 clocks/line). Direct Video uses
  // the line-locked source cadence, not a second FIFO/retimer. HDMI keeps
  // the validated compatibility retimer; native stays unretimed.
  logic use_video_retime;
  wire [7:0] video_retime_level;
  wire want_video_retime = compat60_active && !direct_video;
  always_ff @(posedge clk_sys) begin
    if (reset) use_video_retime <= !direct_video;
    else if (transport_y >= 9'd224 && transport_y < 9'd261 &&
             !transport_ce_raw && !stable_video_ce &&
             video_retime_level==8'd0 &&
             !transport_hs_raw && !transport_vs_raw &&
             (!use_video_retime || (!stable_video_d[2] && !stable_video_d[1])))
      use_video_retime <= want_video_retime;
  end
  baz_pixel_retime #(.W(27),.ACTIVE_PERIOD(9),.BLANK_PERIOD(8),.DEPTH(8)) u_baz_video_retime(
    .clk(clk_sys), .reset(reset | !use_video_retime), .clear_debug(1'b0),
    .ce_in(transport_ce_raw), .d_in(transport_video_d), .hb_in(transport_x >= 9'd256),
    .ce_out(stable_video_ce), .d_out(stable_video_d), .hb_out(stable_video_hb),
    .debug_level(video_retime_level), .debug_highwater(), .debug_nearfull(), .debug_starve(), .debug_overflow());
  wire [26:0] video_out_d = use_video_retime ? stable_video_d : transport_video_d;
  wire video_out_ce = use_video_retime ? stable_video_ce : transport_ce_raw;
  // Output-only 31kHz path. Preserve B89 native raster, retimer and CPU clocks.
  // Direct Video always wins over a stale HPS forced-scan request.
  wire [26:0] presented_video_d;
  wire presented_video_ce;
  baz_expro02_scan_output u_scan_output(
    .clk(clk_sys), .reset(reset), .direct_video(direct_video),
    .presentation_rotate(presentation_rotate), .forced_scandoubler(forced_scandoubler),
    .compat(compat60_active), .source_x(transport_x), .source_y(transport_y),
    .raw_ce(transport_ce_raw), .raw_d(transport_video_d),
    .normal_ce(video_out_ce), .normal_d(video_out_d),
    .selected(use_scan_double), .presented_ce(presented_video_ce),
    .presented_d(presented_video_d));
  assign VGA_HS=presented_video_d[2]; assign VGA_VS=presented_video_d[1]; assign VGA_DE=presented_video_d[0];
  assign VGA_R=presented_video_d[26:19]; assign VGA_G=presented_video_d[18:11]; assign VGA_B=presented_video_d[10:3];
  assign CE_PIXEL=presented_video_ce;

`ifdef MISTER_FB
  // The HPS framebuffer swaps read/write ownership at FB_VBL while the writer
  // advances on VGA_VS.  As on the hardware-proven Galmedes path, sample VS
  // on the HSync edge so coincident boundaries cannot select the same buffer.
  logic rot_fb_hs_d = 1'b0;
  logic rot_fb_vs   = 1'b0;
  always_ff @(posedge clk_sys) begin
    if (power_reset) begin
      rot_fb_hs_d <= 1'b0;
      rot_fb_vs   <= 1'b0;
    end else if (transport_ce_raw) begin
      rot_fb_hs_d <= base_video_hs;
      if (!rot_fb_hs_d && base_video_hs) rot_fb_vs <= base_video_vs;
    end
  end

  baz_expro02_screen_rotate screen_rotate
  (
    .CLK_VIDEO (CLK_VIDEO),
    .power_reset (power_reset),
    .CE_PIXEL  (transport_ce_raw),
    .VGA_R     (final_video_rgb[23:16]),
    .VGA_G     (final_video_rgb[15:8]),
    .VGA_B     (final_video_rgb[7:0]),
    .VGA_HS    (base_video_hs),
    .VGA_VS    (rot_fb_vs),
    .VGA_DE    (transport_de_raw),
    .rotate_ccw(rotate_ccw),
    .no_rotate (no_rotate),
    .flip      (1'b0),
    .video_rotated(),
    .FB_EN     (FB_EN),     .FB_FORMAT (FB_FORMAT),
    .FB_WIDTH  (FB_WIDTH),  .FB_HEIGHT (FB_HEIGHT),
    .FB_BASE   (FB_BASE),   .FB_STRIDE (FB_STRIDE),
    .FB_VBL    (FB_VBL),    .FB_LL     (FB_LL),
    .arb_rot_pending(rot_pending),
    .DDRAM_CLK      (),              .DDRAM_BUSY (rot_mem_busy),
    .DDRAM_BURSTCNT (),              .DDRAM_ADDR (rot_mem_addr),
    .DDRAM_DIN      (rot_mem_data),  .DDRAM_BE   (rot_mem_be),
    .DDRAM_WE       (rot_mem_wr),    .DDRAM_RD   ()
  );
`else
  assign rot_mem_wr=1'b0;assign rot_mem_addr=0;assign rot_mem_data=0;assign rot_mem_be=0;
`endif

  // ---------------- audio ----------------
  // The OKI core keeps MAME's integer volume numerator (0 dB = 32), so
  // pcm_out = sum(signal[-2048..2047] * volume[0..32]).  MAME converts a
  // 0 dB voice to normalized signal/2048; in signed 16-bit MiSTer terms that
  // is signal*16, i.e. pcm_out/2.  B5 used /16 here and was therefore 18 dB
  // too quiet.  Match MAME's unity route and saturate the multi-voice mix.
  wire signed [19:0] audio_scaled = pcm_out >>> 1;
  wire signed [15:0] audio_sample =
      (audio_scaled > 20'sd32767)  ? 16'sh7fff :
      (audio_scaled < -20'sd32768) ? 16'sh8000 : audio_scaled[15:0];
   // Silence the external signed PCM output during pause, while preserving
  // OKI voice state and sample position for exact resume.
  assign AUDIO_L = paused ? 16'sd0 : audio_sample;
  assign AUDIO_R = paused ? 16'sd0 : audio_sample;
  assign AUDIO_S = 1;

endmodule

`timescale 1ns/1ps
// Isolated output-only research: capture a completed 341-sample line,
// present its exact sample sequence twice over the next native line interval.
// No rotation, no RGB filtering, no gameplay clock changes.
module line_double(input logic clk,reset,ce_in,
 input logic [8:0] x_in,input logic compat,
 input logic [26:0] sample_in,
 output logic ce_out,valid_out,output logic [26:0] sample_out,
 output logic bad_line,overrun);
 // Packed ping-pong banks: one synchronous M10K read and one write.
 // Legal read/write addresses are always different banks; no collision data is used.
 (* ramstyle = "M10K, no_rw_check" *) logic [26:0] line_ram [0:1023];
 logic [26:0] ram_q;
 logic sample_seen;
 logic wr_bank,rd_bank,seen,good,render;
 logic [8:0] count,rd_x;
 logic [9:0] issued;
 logic [11:0] phase,period;
 // phase < period <=3069, so phase+682 <=3750 fits 12 bits.
 wire [11:0] sum=phase+12'd682;
 wire start_line=ce_in && x_in==0;
 wire read_first=start_line && seen && good && count==341;
 wire read_more=!start_line && render && issued<682 && sum>=period;
 wire rd_en=!reset && (read_first || read_more);
 wire wr_en=!reset && (start_line || (ce_in && seen && x_in==count && x_in<=340));
 wire [9:0] wr_addr=start_line ? {~wr_bank,9'd0} : {wr_bank,x_in};
 wire [9:0] rd_addr=read_first ? {wr_bank,9'd0} : {rd_bank,rd_x};
 always_ff @(posedge clk) begin
  if(wr_en) line_ram[wr_addr]<=sample_in;
  if(rd_en) ram_q<=line_ram[rd_addr];
 end
 always_ff @(posedge clk) begin
  if(reset) sample_seen<=0;
  else if(rd_en) sample_seen<=1;
 end
 assign sample_out=sample_seen ? ram_q : 27'd0;
 always_ff @(posedge clk) begin
  ce_out<=0; bad_line<=0;overrun<=0;
  if(reset) begin wr_bank<=0;rd_bank<=0;seen<=0;good<=0;render<=0;
   count<=0;rd_x<=0;issued<=0;phase<=0;period<=12'd3069;
   valid_out<=0;
  end else begin
   if(ce_in && x_in==0) begin
    if(seen && (!good || count!=341)) bad_line<=1;
    if(render && issued!=682) overrun<=1;
    rd_bank<=wr_bank;
    if(seen && good && count==341) begin
      ce_out<=1;
      valid_out<=1;render<=1;issued<=1;rd_x<=1;phase<=0;
      period<=compat?12'd3054:12'd3069;
    end else begin render<=0;valid_out<=0;issued<=0; end
    // First input line starts in bank1; previous complete line remains readable.
    wr_bank<=~wr_bank;
    count<=1;good<=1;seen<=1;
   end else begin
    if(ce_in && seen) begin
     if(x_in!=count || x_in>340) good<=0;
     else count<=count+1'b1;
    end
    if(render && issued<682) begin
     if(sum>=period) begin
      phase<=sum-period;
      ce_out<=1;
      issued<=issued+1'b1;rd_x<=rd_x==340?0:rd_x+1'b1;
     end else phase<=sum[11:0];
    end
   end
  end
 end
endmodule

`timescale 1ns/1ps
// Commit scan rate only in vertical blank, while both mux inputs are
// sync-inactive and neither has a pixel enable. The external monitor may
// still need to relock when the requested horizontal frequency changes.
module scan_select(input logic clk,reset,request,
 input logic [8:0] source_y,
 input logic source_ce,input logic [26:0] source_d,
 input logic sd_ce,sd_valid,input logic [26:0] sd_d,
 output logic selected,output logic ce_out,output logic [26:0] d_out);
 always_ff @(posedge clk) begin
  if(reset)selected<=0;
  else if(source_y>=225 && source_y<261 && !source_ce && !sd_ce &&
   !source_d[2]&&!source_d[1] && !sd_d[2]&&!sd_d[1] &&
   (!request || sd_valid))selected<=request;
 end
 assign ce_out=selected?sd_ce:source_ce;
 assign d_out=selected?sd_d:source_d;
endmodule

module baz_expro02_scan_output(
 input logic clk,reset,direct_video,presentation_rotate,forced_scandoubler,compat,
 input logic [8:0] source_x,source_y,
 input logic raw_ce, input logic [26:0] raw_d,
 input logic normal_ce, input logic [26:0] normal_d,
 output logic selected,presented_ce,output logic [26:0] presented_d);
 wire want_scan = forced_scandoubler && !direct_video && !presentation_rotate;
 wire sd_ce,sd_valid,scan_ce;
 wire [26:0] sd_d,scan_d;
 line_double u_line_double(
  .clk(clk), .reset(reset || !(want_scan || selected)),
  .ce_in(raw_ce), .x_in(source_x), .compat(compat), .sample_in(raw_d),
  .ce_out(sd_ce), .valid_out(sd_valid), .sample_out(sd_d), .bad_line(), .overrun());
 scan_select u_scan_select(
  .clk(clk), .reset(reset || direct_video || presentation_rotate), .request(want_scan),
  .source_y(source_y), .source_ce(normal_ce), .source_d(normal_d),
  .sd_ce(sd_ce), .sd_valid(sd_valid), .sd_d(sd_d), .selected(selected),
  .ce_out(scan_ce), .d_out(scan_d));
 // Direct Video uses the native transport, including when the normal HDMI
 // retimer or scan-doubler has not yet drained. Mode changes may require relock.
 assign presented_ce = direct_video ? raw_ce : presentation_rotate ? normal_ce : scan_ce;
 assign presented_d = direct_video ? raw_d : presentation_rotate ? normal_d : scan_d;
endmodule
