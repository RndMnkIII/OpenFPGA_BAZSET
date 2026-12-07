// Copyright (c) 2026 BAZSET. T305 World native video RAM sharing.
// TAD original 68000 sprite OAM at 0x06D800..0x06DFFF is
// already contained in T236 physical SDRAM VRAM snapshot at
// word addresses 0x6C00..0x6FFF. No second graphics RAM shadow.
// Registered read response belongs to one-cycle read grant.
// VBlank-only sprite DMA wins only while RGB pipeline is IDLE;
// the 256px BG/FG/Text active line is never interrupted.
// Not an asynchronous clock-domain mux: sys/pixel/SDRAM=60MHz.
module toki_world_video_vram_oam_arbiter_T305(
    input wire clk_sys,
    input wire reset,
    input wire rgb_renderer_busy,
    input wire [14:0] rgb_video_ram_word,
    input wire sprite_oam_dma_request,
    input wire [14:0] sprite_oam_dma_word,
    output wire [14:0] physical_video_ram_word,
    output wire sprite_oam_dma_grant,
    output wire rgb_read_grant,
    output wire oam_waiting_on_renderer
);
    assign sprite_oam_dma_grant = !reset && !rgb_renderer_busy
                                 && sprite_oam_dma_request;
    assign rgb_read_grant = !reset && !sprite_oam_dma_grant;
    assign oam_waiting_on_renderer =
          sprite_oam_dma_request && rgb_renderer_busy;
    // T305 physical-snapshot synchronous read fix (verified in
    // MAME original 180/300 OAM): keep previous granted native
    // word address active while T236's registered read DATA is
    // consumed by T303, otherwise T236 combinationally gates
    // a still-valid 16bit word to zero on address change.
    reg hold_last_oam_address=1'b0;
    reg [14:0] held_oam_word=15'h6c00;
    always @(posedge clk_sys)begin
       if(reset)begin
          hold_last_oam_address<=0;
          held_oam_word<=15'h6c00;
       end else begin
          hold_last_oam_address<=sprite_oam_dma_grant;
          if(sprite_oam_dma_grant)
             held_oam_word<=sprite_oam_dma_word;
       end
    end
    assign physical_video_ram_word =
       hold_last_oam_address ? held_oam_word :
       sprite_oam_dma_grant ? sprite_oam_dma_word :
       rgb_video_ram_word;
endmodule
