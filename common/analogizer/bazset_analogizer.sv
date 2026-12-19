// SPDX-License-Identifier: GPL-3.0-or-later
// Modified 2026-12-15 by Javier (RndMnkIII): rst_74a, a reset of the clk_74a domain, for the clk_74a registers of openFPGA_Pocket_Analogizer. See Analogizer.md.
//
// BAZSET OpenFPGA collection - common Analogizer integration layer.
// Analogizer adapter and openFPGA_Pocket_Analogizer RTL by @RndMnkIII.
//
// One instance per core_top. It owns everything the Analogizer needs at the
// APF boundary, so each core only supplies its native video bundle:
//
//   * Cartridge port (video DAC + SNAC) through openFPGA_Pocket_Analogizer v1.4.
//   * Configuration file analogizer.bin (AnalogizerWizard), loaded by APF as a
//     data slot at CONFIG_ADDR<<24. The slot request is answered here and is
//     never forwarded to the game loader: BAZSET loaders accept only their
//     own slot ids (slot_ok=0 otherwise) and would abort the boot.
//   * Bridge read-back of the configuration (bridge_rd_hit/bridge_rd_data).
//   * N64 pads on the SNAC port (type 0x15, rtl/analogizer_n64.sv): up to four,
//     polled one at a time; N64_PADS says how many the core uses. Players 3 and 4
//     come out on snac_p3_key / snac_p4_key.
//   * SNAC controllers merged into the Pocket controller words (clk_74a),
//     before the core's own pad decoding, keeping bits [31:16] from the
//     Pocket (type 0 is reported as a docked gamepad). Game input mapping is
//     untouched.
//   * pocket_blank_screen request for the Pocket LCD.
//
// Video input: the core's native raster in its own system clock domain
// (clk_vid with a one-cycle pixel enable). No game timing is altered.
//
// Clock-domain crossings (clk_74a <-> clk_vid) only go through bazset_sync
// stages (including the reset and PLL-lock inputs, with no asynchronous
// clear); analogizer.sdc cuts the timing to their first stage, because the
// BAZSET constraints time clk_74a and the game PLL clocks as related.
// bazset_sync is the APF synch_3 with Auto Shift Register Replacement turned
// off: with synch_3, Quartus 17.1 moved the first stage of several of these
// synchronizers into M10K shift-register RAM (altshift_taps), where the
// register names that analogizer.sdc cuts no longer exist.
//
`default_nettype none

module bazset_analogizer #(
    parameter integer MASTER_CLK_FREQ  = 48_000_000,  // clk_vid frequency in Hz
    parameter integer LINE_LENGTH      = 320,         // visible pixels per line (scandoubler)
    parameter [39:0]  NTSC_PHASE_INC   = 40'd0,       // round(315e6/88 * 2^40 / MASTER_CLK_FREQ)
    parameter [39:0]  PAL_PHASE_INC    = 40'd0,       // round(4433618.75 * 2^40 / MASTER_CLK_FREQ)
    parameter [26:0]  COLORBURST_RANGE = {7'd40, 10'd200, 10'd240}, // {start, NTSC end, PAL end} in clk_vid cycles
    parameter [15:0]  CONFIG_SLOT_ID   = 16'd10,      // data.json id of analogizer.bin
    parameter [7:0]   CONFIG_ADDR      = 8'hF7,       // data.json address 0xF7000000
    parameter integer N64_PADS         = 2,           // N64 pads (SNAC type 0x15) the core polls: 1..4 (ports above it are left alone)
    parameter integer LEAN             = 0,           // 1: no scandoubler / HQ2x (size-saving build for big cores; 15 kHz outputs and SNAC unchanged)
    parameter [1:0]   BISECT           = 2'd0         // diagnostic builds only, never set in a release: bit0 = Pocket pads pass straight through, bit1 = data slot router is a plain wire
)(
    // ---------------------------------------------------------------- APF host
    input  wire        clk_74a,
    input  wire        reset_n,               // core_bridge_cmd reset_n (1 = running)
    input  wire        pll_locked,            // clk_vid PLL lock (asynchronous)

    input  wire        bridge_endian_little,
    input  wire [31:0] bridge_addr,
    input  wire        bridge_rd,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_wr_data,
    output wire        bridge_rd_hit,         // bridge_addr in the Analogizer window
    output wire [31:0] bridge_rd_data,

    // Data slot write-request router (core_bridge_cmd <-> game loader)
    input  wire        slot_req,              // dataslot_requestwrite from core_bridge_cmd
    input  wire [15:0] slot_id,               // dataslot_requestwrite_id
    output wire        core_slot_req,         // request forwarded to the game loader
    input  wire        core_slot_ack,         // game loader answer
    input  wire        core_slot_ok,
    output wire        slot_ack,              // answer to core_bridge_cmd
    output wire        slot_ok,

    // Pocket controller words (clk_74a): Pocket in, Pocket/SNAC mix out
    input  wire [31:0] cont1_key_in,
    input  wire [31:0] cont2_key_in,
    output reg  [31:0] cont1_key_out,
    output reg  [31:0] cont2_key_out,
    // SNAC players 3 and 4 as Pocket key words (clk_74a; same bit layout as the low 16 bits of a controller
    // word). Only N64 pads (and a PC Engine multitap) fill them; a core with two players leaves them open.
    output wire [15:0] snac_p3_key,
    output wire [15:0] snac_p4_key,

    // ------------------------------------------------------- native video
    input  wire        clk_vid,
    input  wire        ce_pix,                // one clk_vid cycle per native pixel
    input  wire [7:0]  r,
    input  wire [7:0]  g,
    input  wire [7:0]  b,
    input  wire        hs,                    // any polarity (normalised inside)
    input  wire        vs,
    input  wire        hblank,                // active high
    input  wire        vblank,                // active high

    output wire        pocket_blank_screen,   // clk_vid domain, quasi-static: blank the Pocket LCD

    // ------------------------------------------------------ cartridge port
    inout  wire [7:0]  cart_tran_bank2,
    output wire        cart_tran_bank2_dir,
    inout  wire [7:0]  cart_tran_bank3,
    output wire        cart_tran_bank3_dir,
    inout  wire [7:0]  cart_tran_bank1,
    output wire        cart_tran_bank1_dir,
    inout  wire [7:4]  cart_tran_bank0,
    output wire        cart_tran_bank0_dir,
    inout  wire        cart_tran_pin30,
    output wire        cart_tran_pin30_dir,
    output wire        cart_pin30_pwroff_reset,
    inout  wire        cart_tran_pin31,
    output wire        cart_tran_pin31_dir
);

// ---------------------------------------------------------------------------
// Reset (clk_vid domain, like the core logic that uses it): Analogizer outputs
// stay released while APF holds the core in reset (data slots loading) or
// while the video PLL is unlocked. The configuration registers themselves are
// written by the bridge regardless of reset, so analogizer.bin loaded during
// the APF reset phase is kept.
//
// Both inputs are asynchronous to clk_vid (pll_locked is derived from the
// clk_74a power-on counter and the PLL lock flags), so each goes through a
// bazset_sync and rst_apf is a plain synchronous register. An asynchronous clear
// here would add a recovery/removal check between clk_74a and the game clock
// that the core constraints do not cut.
// ---------------------------------------------------------------------------
wire reset_n_vid, pll_locked_vid;
bazset_sync rst_s (.i(reset_n),    .o(reset_n_vid),    .clk(clk_vid), .rise(), .fall());
bazset_sync lock_s(.i(pll_locked), .o(pll_locked_vid), .clk(clk_vid), .rise(), .fall());

reg rst_apf = 1'b1;
always @(posedge clk_vid) rst_apf <= ~reset_n_vid | ~pll_locked_vid;

// openFPGA_Pocket_Analogizer also has a register that runs on clk_74a (i_busyr). It needs a reset of
// its own clock domain: rst_apf belongs to clk_vid, and feeding it to a clk_74a register is a crossing
// that nothing cuts (the first Quartus 17.0.2 compile in GitHub Actions reported it at about -6.7 ns).
wire pll_locked_74;
bazset_sync lock74_s(.i(pll_locked), .o(pll_locked_74), .clk(clk_74a), .rise(), .fall());
reg rst_74a = 1'b1;
always @(posedge clk_74a) rst_74a <= ~reset_n | ~pll_locked_74;

// ---------------------------------------------------------------------------
// Data slot router
// ---------------------------------------------------------------------------
wire cfg_slot = (slot_id == CONFIG_SLOT_ID);

// BISECT[1] (diagnostic builds): the router is a wire, as if the layer did not exist (data.json then has no slot 10).
wire cfg_hit = cfg_slot & ~BISECT[1];
assign core_slot_req = slot_req & ~cfg_hit;
assign slot_ack      = cfg_hit ? slot_req : core_slot_ack;
assign slot_ok       = cfg_hit ? slot_req : core_slot_ok;

assign bridge_rd_hit = (bridge_addr[31:24] == CONFIG_ADDR);

// ---------------------------------------------------------------------------
// Analogizer settings and Y/C subcarrier selection (clk_vid)
// ---------------------------------------------------------------------------
wire       analogizer_ena;
wire [4:0] snac_game_cont_type;
wire [3:0] snac_cont_assignment;
wire [3:0] analogizer_video_type;
wire       pocket_blank_screen_vid;

wire       pal_flag = (analogizer_video_type == 4'h4);
reg [39:0] chroma_phase_inc = 40'd0;
always @(posedge clk_vid) chroma_phase_inc <= pal_flag ? PAL_PHASE_INC : NTSC_PHASE_INC;

assign pocket_blank_screen = pocket_blank_screen_vid & analogizer_ena;

// ---------------------------------------------------------------------------
// Analogizer core
// ---------------------------------------------------------------------------
wire [15:0] p1_btn, p2_btn, p3_btn, p4_btn;
wire [31:0] p1_joy, p2_joy;

openFPGA_Pocket_Analogizer #(
    .MASTER_CLK_FREQ           ( MASTER_CLK_FREQ ),
    .LINE_LENGTH               ( LINE_LENGTH     ),
    .ADDRESS_ANALOGIZER_CONFIG ( CONFIG_ADDR     ),
    .N64_PADS                  ( N64_PADS        ),
    .LEAN                      ( LEAN            )
) analogizer (
    .clk_74a                   ( clk_74a               ),
    .i_clk                     ( clk_vid               ),
    .i_rst_apf                 ( rst_apf               ),
    .i_rst_74a                 ( rst_74a               ),
    .i_rst_core                ( rst_apf               ),
    // Video
    .video_clk                 ( clk_vid               ),
    .R                         ( r                     ),
    .G                         ( g                     ),
    .B                         ( b                     ),
    .Hblank                    ( hblank                ),
    .Vblank                    ( vblank                ),
    .Hsync                     ( hs                    ),
    .Vsync                     ( vs                    ),
    // Bridge
    .bridge_endian_little      ( bridge_endian_little  ),
    .bridge_addr               ( bridge_addr           ),
    .bridge_rd                 ( bridge_rd             ),
    .analogizer_bridge_rd_data ( bridge_rd_data        ),
    .bridge_wr                 ( bridge_wr             ),
    .bridge_wr_data            ( bridge_wr_data        ),
    // Settings
    .i_ena                     ( 1'b1                  ),
    .analogizer_ena_out        ( analogizer_ena        ),
    .snac_game_cont_type_out   ( snac_game_cont_type   ),
    .snac_cont_assignment_out  ( snac_cont_assignment  ),
    .analogizer_video_type_out ( analogizer_video_type ),
    .SC_fx_out                 (                       ),
    .pocket_blank_screen_out   ( pocket_blank_screen_vid ),
    .analogizer_osd_out        (                       ),
    // Y/C encoder
    .CHROMA_PHASE_INC          ( chroma_phase_inc      ),
    .COLORBURST_RANGE          ( COLORBURST_RANGE      ),
    .CHROMA_ADD                ( 5'd0                  ),
    .CHROMA_MUL                ( 5'd0                  ),
    .PALFLAG                   ( pal_flag              ),
    // Scandoubler
    .ce_pix                    ( ce_pix                ),
    .scandoubler               ( 1'b1                  ),
    // SNAC
    .p1_btn_state              ( p1_btn                ),
    .p1_joy_state              ( p1_joy                ),
    .p2_btn_state              ( p2_btn                ),
    .p2_joy_state              ( p2_joy                ),
    .p3_btn_state              ( p3_btn                ),
    .p4_btn_state              ( p4_btn                ),
    .i_VIB_SW1                 ( 2'b00                 ),
    .i_VIB_DAT1                ( 8'h00                 ),
    .i_VIB_SW2                 ( 2'b00                 ),
    .i_VIB_DAT2                ( 8'h00                 ),
    .busy                      (                       ),
    // Cartridge port
    .cart_tran_bank2           ( cart_tran_bank2         ),
    .cart_tran_bank2_dir       ( cart_tran_bank2_dir     ),
    .cart_tran_bank3           ( cart_tran_bank3         ),
    .cart_tran_bank3_dir       ( cart_tran_bank3_dir     ),
    .cart_tran_bank1           ( cart_tran_bank1         ),
    .cart_tran_bank1_dir       ( cart_tran_bank1_dir     ),
    .cart_tran_bank0           ( cart_tran_bank0         ),
    .cart_tran_bank0_dir       ( cart_tran_bank0_dir     ),
    .cart_tran_pin30           ( cart_tran_pin30         ),
    .cart_tran_pin30_dir       ( cart_tran_pin30_dir     ),
    .cart_pin30_pwroff_reset   ( cart_pin30_pwroff_reset ),
    .cart_tran_pin31           ( cart_tran_pin31         ),
    .cart_tran_pin31_dir       ( cart_tran_pin31_dir     ),
    // Debug / PS/2 hooks (unused by the arcade cores)
    .DBG_TX                    (                       ),
    .o_stb                     (                       ),
    .o_ps2_code_new            (                       ),
    .o_ps2_code                (                       ),
    .o_mouse_valid             (                       ),
    .o_mouse_btn               (                       ),
    .o_mouse_dx                (                       ),
    .o_mouse_dy                (                       ),
    .o_mouse_dz                (                       ),
    .o_mouse_ready             (                       )
);

// ---------------------------------------------------------------------------
// SNAC -> Pocket controller words (clk_74a)
// Same assignment table as the RndMnkIII Analogizer cores:
//   0: SNAC P1 -> P1          1: SNAC P1 -> P2
//   2: SNAC P1/P2 -> P1/P2    3: SNAC P1/P2 -> P2/P1
// PSX analog types (0x12, 0x13) drive the D-pad from the left stick.
// ---------------------------------------------------------------------------
wire [15:0] p1_btn_74, p2_btn_74, p3_btn_74, p4_btn_74;
wire [31:0] p1_joy_74, p2_joy_74;
wire [4:0]  cont_type_74;
wire [3:0]  cont_assign_74;
wire        ana_ena_74;

bazset_sync #(.WIDTH(16)) p1b_s (.i(p1_btn), .o(p1_btn_74), .clk(clk_74a), .rise(), .fall());
bazset_sync #(.WIDTH(16)) p2b_s (.i(p2_btn), .o(p2_btn_74), .clk(clk_74a), .rise(), .fall());
bazset_sync #(.WIDTH(16)) p3b_s (.i(p3_btn), .o(p3_btn_74), .clk(clk_74a), .rise(), .fall());
bazset_sync #(.WIDTH(16)) p4b_s (.i(p4_btn), .o(p4_btn_74), .clk(clk_74a), .rise(), .fall());
bazset_sync #(.WIDTH(32)) p1j_s (.i(p1_joy), .o(p1_joy_74), .clk(clk_74a), .rise(), .fall());
bazset_sync #(.WIDTH(32)) p2j_s (.i(p2_joy), .o(p2_joy_74), .clk(clk_74a), .rise(), .fall());
bazset_sync #(.WIDTH(10)) cfg_s (.i({analogizer_ena, snac_cont_assignment, snac_game_cont_type}),
                             .o({ana_ena_74, cont_assign_74, cont_type_74}), .clk(clk_74a), .rise(), .fall());

wire snac_is_analog = (cont_type_74 == 5'h12) || (cont_type_74 == 5'h13);

function automatic [15:0] snac_pad(input [15:0] btn, input [31:0] joy, input analog);
    // Pocket key layout: [0] up [1] down [2] left [3] right [4] A [5] B [6] X [7] Y
    //                    [8] L1 [9] R1 [10] L2 [11] R2 [12] L3 [13] R3 [14] select [15] start
    reg up, down, left, right;
    begin
        up    = analog ? (joy[15:8] < 8'h40) : btn[0];
        down  = analog ? (joy[15:8] > 8'hC0) : btn[1];
        left  = analog ? (joy[7:0]  < 8'h40) : btn[2];
        right = analog ? (joy[7:0]  > 8'hC0) : btn[3];
        snac_pad = {btn[15:4], right, left, down, up};
    end
endfunction

wire [15:0] snac_p1 = snac_pad(p1_btn_74, p1_joy_74, snac_is_analog);
wire [15:0] snac_p2 = snac_pad(p2_btn_74, p2_joy_74, snac_is_analog);

// Players 3 and 4 are not mixed with Pocket controllers (the Pocket has two): the SNAC words as they are.
assign snac_p3_key = ana_ena_74 ? p3_btn_74 : 16'd0;
assign snac_p4_key = ana_ena_74 ? p4_btn_74 : 16'd0;

// A SNAC pad routed to a player with no Pocket controller attached would
// arrive with controller type [31:28] = 0 ("none"), which BAZSET pad decoders
// ignore. Report it as a docked gamepad (type 2) in that case only.
function automatic [31:0] snac_word(input [31:0] pocket, input [15:0] pad);
    snac_word = {(pocket[31:28] == 4'h0) ? 4'h2 : pocket[31:28], pocket[27:16], pad};
endfunction

always @(posedge clk_74a) begin
    if (BISECT[0] || !ana_ena_74 || cont_type_74 == 5'h0) begin
        cont1_key_out <= cont1_key_in;
        cont2_key_out <= cont2_key_in;
    end else begin
        case (cont_assign_74[1:0])
            2'd0: begin
                cont1_key_out <= snac_word(cont1_key_in, snac_p1);
                cont2_key_out <= cont2_key_in;
            end
            2'd1: begin
                cont1_key_out <= cont1_key_in;
                cont2_key_out <= snac_word(cont2_key_in, snac_p1);
            end
            2'd2: begin
                cont1_key_out <= snac_word(cont1_key_in, snac_p1);
                cont2_key_out <= snac_word(cont2_key_in, snac_p2);
            end
            default: begin
                cont1_key_out <= snac_word(cont1_key_in, snac_p2);
                cont2_key_out <= snac_word(cont2_key_in, snac_p1);
            end
        endcase
    end
end

endmodule

`default_nettype wire

// ---------------------------------------------------------------------------
// bazset_sync - 3-stage synchronizer, same ports and behavior as the APF
// synch_3 (i -> stage_1 -> stage_2 -> o -> stage_3).
// Auto Shift Register Replacement is turned off for this entity so that
// stage_1/stage_2/stage_3 stay ordinary registers. Without it Quartus 17.1
// merged chains of this kind into altshift_taps RAM blocks (first stage inside
// an M10K input register), which hid the first stage from the constraints in
// analogizer.sdc and left clk_74a <-> game-clock paths unconstrained.
// ---------------------------------------------------------------------------
(* altera_attribute = "-name AUTO_SHIFT_REGISTER_RECOGNITION OFF" *)
module bazset_sync #(parameter WIDTH = 1) (
    input  wire [WIDTH-1:0] i,
    output reg  [WIDTH-1:0] o,
    input  wire             clk,
    output wire             rise,
    output wire             fall
);

reg [WIDTH-1:0] stage_1;
reg [WIDTH-1:0] stage_2;
reg [WIDTH-1:0] stage_3;

assign rise = (WIDTH == 1) ? (o & ~stage_3) : 1'b0;
assign fall = (WIDTH == 1) ? (~o & stage_3) : 1'b0;

always @(posedge clk)
    {stage_3, o, stage_2, stage_1} <= {o, stage_2, stage_1, i};

endmodule
