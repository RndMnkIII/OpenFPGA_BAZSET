/* SPDX-FileCopyrightText: 2026 Jose Tejada Gomez
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Date: 30-4-2022 */

module jtkick_game(
    output pocket_vactive,
    `include "jtframe_game_ports.inc" // see $JTFRAME/hdl/inc/jtframe_game_ports.inc
);


// video signals
wire        v1;

// CPU interface
reg  [ 7:0] dump_mux, debug_mux;
wire        main_rnw, latch_wr, pal_cs, oram_cs, scr1_ramcs;
wire [7:0] hs_ioctl_din;
wire hs_ioctl_wr =
`ifdef JTFRAME_IOCTL_RD
 ioctl_wr;
`else
 1'b0;
`endif

wire [7:0]  obj_ram_dout;

// Scroll configuration
wire [ 8:0] scr1pos;
wire [10:0] scr2pos;
wire [ 2:0] scr2col;
wire        flip, scr2enb;

// Cabinet inputs
assign dip_flip   = ~flip;
assign debug_view = debug_mux;

assign pal1_we   = ~main_rnw & pal_cs;
assign scr1_we   = ~main_rnw & scr1_ramcs;
`ifdef JTFRAME_IOCTL_RD
assign ioctl_din = hs_ioctl_din;
`endif

always @(posedge clk) begin
    case(ioctl_addr[1:0])
        0: dump_mux <= scr1pos[7:0]; // for some reason this one gets dump as FF. Correct it manually in the file
        1: dump_mux <= scr2pos[7:0];
        2: dump_mux <= { 4'd0, scr2pos[10:8], scr1pos[8] };
        3: dump_mux <= { 3'd0, flip, scr2enb, scr2col };
    endcase
    case(debug_bus[1:0])
        0: debug_mux <= scr1pos[7:0];
        1: debug_mux <= scr2pos[7:0];
        2: debug_mux <= { 4'd0, scr2pos[10:8], scr1pos[8] };
        3: debug_mux <= { 3'd0, flip, scr2enb, scr2col };
    endcase
end

/* verilator tracing_off */
jtkick_main u_main(
    .rst         ( rst        ),
    .clk         ( clk        ),
    .cpu_cen     ( cpu_cen    ),
    // Video
    .LVBL        ( LVBL       ),
    // Sound communication
    .latch_wr    ( latch_wr   ),
    // Palette
    .pal_cs      ( pal_cs     ),
    .pal_dout    ( pal1_dout  ),
    .scr_dout    ( scr1_dout  ),
    .obj_ram_dout ( obj_ram_dout ),
    // Video circuitry
    .scr_cs      ( scr1_ramcs ),
    .scr1pos     ( scr1pos    ),
    .scr2pos     ( scr2pos    ),
    .scr2col     ( scr2col    ),
    .scr2enb     ( scr2enb    ),
    .obj_cs      ( oram_cs    ),

    // CPU bus
    .main_addr   ( main_addr  ),
    .cpu_dout    ( main_dout  ),
    .main_rnw    ( main_rnw   ),
    // cabinet I/O
    .joystick1   ( joystick1  ),
    .joystick2   ( joystick2  ),
    .cab_1p      ( cab_1p[1:0]),
    .coin        ( coin[2:0]  ),
    .service     ( service    ),
    // Extra DIP bit 16: 0=English title, 1=original Japanese.
    // Both MRA original-title DIP and new OSD English Translation Off bypass
    // the 57-byte title patch. Default is always English.
    .english_title_on ( 1'b0 ), // V5 title artwork takes precedence, no B06 small English ASCII subtitle
    .hs_ioctl_addr (ioctl_addr[12:0]),
    .hs_ioctl_dout (
`ifdef JTFRAME_IOCTL_RD
        ioctl_dout
`else
        8'h00
`endif
    ),
    .hs_ioctl_wr   (hs_ioctl_wr),
    .hs_ioctl_ram  (ioctl_ram),
    .hs_save_button (status[24]),
    .hs_ioctl_din  (hs_ioctl_din),

    // ROM access
    .rom_cs      ( main_cs    ),
    .rom_data    ( main_data  ),
    .rom_ok      ( main_ok    ),
    // DIP switches
    .flip        ( flip       ),
    .dip_pause   ( dip_pause  ),
    .dipsw_a     ( dipsw[ 7:0]),
    .dipsw_b     ( dipsw[15:8])
);
/* verilator tracing_off */
jtkick_video u_video(
    .rst        ( rst       ),
    .clk        ( clk       ),
    .clk_cpu    ( clk       ),
    .pxl2_cen   ( pxl2_cen  ),
    .pxl_cen    ( pxl_cen   ),
    .pause_active ( ~dip_pause ),
    .english_translate( ~status[23] ),
    .vram_write_addr ( main_addr[11:0] ),
    .vram_write_we   ( scr1_we ),
    .vram_write_data ( main_dout ),
    .v1         ( v1        ),

    // CPU interface
    .main_addr  ( main_addr[7:0] ),
    .main_dout  ( main_dout ),
    .main_rnw   ( main_rnw  ),
    // Scroll
    .scr1pos    ( scr1pos   ),
    .scr1_cs    ( scr1_cs   ),
    .scr1_ok    ( scr1_ok   ),
    .scr1_addr  ( scr1_addr ),
    .scr1_data  ( scr1_data ),
    .vram_addr  ( vram_addr ),
    .vram_dout  ( vram_dout ),


    // Object
    .oram_cs    ( oram_cs   ),
    .obj_ram_dout( obj_ram_dout ),

    // Palette
    .pal_addr   ( pal_addr  ),
    .pal_dout   ( pal_dout  ),
    .flip       ( flip      ),

    // SDRAM interface

    .obj_ok     ( obj_ok    ),
    .obj_cs     ( obj_cs    ),
    .obj_addr   ( obj_addr  ),
    .obj_data   ( obj_data  ),

    // Video signal
    .HS         ( HS        ),
    .VS         ( VS        ),
    .LVBL       ( LVBL      ),.pocket_vactive(pocket_vactive),
    .LHBL       ( LHBL      ),
    .red        ( red       ),
    .green      ( green     ),
    .blue       ( blue      ),
    .gfx_en     ( gfx_en    ),
    .debug_bus  ( debug_bus )
);
/* verilator tracing_on */
jtkick_snd u_sound(
    .rst        ( rst       ),
    .clk        ( clk       ),
    .cpu_cen    ( cpu_cen   ),
    .fm_cen     ( fm_cen    ),
    .v1         ( v1        ),

    // From main CPU
    .main_dout  ( main_dout ),
    .latch_wr   ( latch_wr  ),

    // ROM
    .rom_addr   ( snd_addr  ),
    .rom_cs     ( snd_cs    ),
    .rom_data   ( snd_data  ),
    .rom_ok     ( snd_ok    ),

    // PCM ROM
    .pcm_addr   ( pcm_addr  ),
    .pcm_cs     ( pcm_cs    ),
    .pcm_data   ( pcm_data  ),
    .pcm_ok     ( pcm_ok    ),

    .fm_l       ( fm_l      ),
    .fm_r       ( fm_r      ),
    .pcm        ( pcm       ),
    .debug_bus  ( debug_bus )
);

endmodule

