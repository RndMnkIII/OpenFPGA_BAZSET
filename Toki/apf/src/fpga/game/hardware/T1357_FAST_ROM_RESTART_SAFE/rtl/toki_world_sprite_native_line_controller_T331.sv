// Copyright (c) 2026 BAZSET; original TAD World 1989.
// T331 true native World original MAME sprite/video pipeline fix:
 // T305 RGB renders row v+1 during scan_v=v. Sprite data must be
 // prepared the PRIOR raster, i.e. row v+2 while scanning v.
 // Sprite T331 double-bank keeps old completed line visible during
 // next sprite bank's clear/fill. Simultaneous RGB/physical ROM
 // contention T323 source tests use real original World HPS 15chip.
 // T314 native original MiSTer World sprite/video scanline scheduler.
// Source zero-Jotego independent World MAME OAM true VBlank, shared
// physical SDRAM source owner3, original chipset /6MHz pixel CE.
// Prepare sprite row v+1 while line v visible, as BGFG renderer.
// Four stages actual 68000 VBlank OAM 1024-word doublebuffer:
// T311 row scanner => T312 sprite-ROM SDRAM cache => T294 renderer.
// Flag missed scanline deadline instead of displaying partial new row.
module toki_world_sprite_native_line_controller_T331(
 input wire clk_sys,reset,
 input wire line_start,
 input wire [8:0] scan_v,
 input wire oam_frame_valid,
 input wire row_scanner_done,
 input wire row_scanner_error,
 input wire rom_prefetch_done,
 input wire rom_prefetch_error,
 input wire sprite_render_done,
 output reg row_scanner_start,
 output reg rom_prefetch_start,
 output reg sprite_render_start,
 output reg [8:0] sprite_target_line,
 output reg prep_busy,
 output reg [31:0] sprite_prepared_lines,
 output reg [31:0] sprite_deadline_misses,
 output reg [31:0] sprite_source_errors,
 output reg [31:0] max_line_prep_clocks,
 output reg [15:0] current_line_clocks
);
 localparam [1:0] IDLE=0,SCAN=1,PREFETCH=2,RENDER=3;
 reg [1:0] phase=IDLE;
 always @(posedge clk_sys)begin
  if(reset)begin
    phase<=IDLE;row_scanner_start<=0;rom_prefetch_start<=0;
    sprite_render_start<=0;sprite_target_line<=0;prep_busy<=0;
    sprite_prepared_lines<=0;sprite_deadline_misses<=0;
    sprite_source_errors<=0;max_line_prep_clocks<=0;
    current_line_clocks<=0;
  end else begin
    row_scanner_start<=0;rom_prefetch_start<=0;
    sprite_render_start<=0;
    if(prep_busy && current_line_clocks!=16'hffff)current_line_clocks<=current_line_clocks+1'b1;
    if(line_start && scan_v>=9'd14 && scan_v<9'd238 && oam_frame_valid)begin
      if(phase==IDLE)begin
        sprite_target_line<=scan_v+9'd2;
        row_scanner_start<=1;
        prep_busy<=1;
        current_line_clocks<=0;
        phase<=SCAN;
      end else sprite_deadline_misses<=sprite_deadline_misses+1'b1;
    end
    case(phase)
      IDLE: ;
      SCAN:if(row_scanner_error)begin
        sprite_source_errors<=sprite_source_errors+1'b1;
        phase<=IDLE;prep_busy<=0;
      end else if(row_scanner_done)begin
        rom_prefetch_start<=1;
        phase<=PREFETCH;
      end
      PREFETCH:if(rom_prefetch_error)begin
        sprite_source_errors<=sprite_source_errors+1'b1;
        phase<=IDLE;prep_busy<=0;
      end else if(rom_prefetch_done)begin
        sprite_render_start<=1;
        phase<=RENDER;
      end
      RENDER:if(sprite_render_done)begin
        prep_busy<=0;phase<=IDLE;
        sprite_prepared_lines<=sprite_prepared_lines+1'b1;
        if(current_line_clocks>max_line_prep_clocks)
          max_line_prep_clocks<=current_line_clocks;
        if(current_line_clocks>16'd3900)
          sprite_deadline_misses<=sprite_deadline_misses+1'b1;
      end
      default:begin
        phase<=IDLE;prep_busy<=0;
        sprite_source_errors<=sprite_source_errors+1'b1;
      end
    endcase
  end
 end
endmodule
