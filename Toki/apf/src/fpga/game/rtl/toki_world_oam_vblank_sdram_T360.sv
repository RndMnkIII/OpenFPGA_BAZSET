// Copyright (c) 2026 BAZSET. Original Toki World hardware glue.
// T303: copy original 68000 0x06D800..0x06DFFF sprite OAM through
// native SDRAM-backed VRAM snapshot T236 read port at word 0x6C00..0x6FFF.
// Trigger on VBlank rising as original MAME toki.cpp. Atomically publish
// all 1024 16-bit words only once readback completes. No private ROM.
// Request/grant contract: 1 clock synchronous VRAM read. The arbiter
// must present dma_vram_data from the granted dma_vram_word_address
// at the NEXT posedge; may interleave graphics/palette reads otherwise.
// Read port shared with RGB line renderer: not physical arbitration
// or deadline-qualified until integrated in the real emu.sv.
module toki_world_oam_vblank_sdram_T360(
    input  wire clk_sys,
    input  wire reset,
    input  wire vblank_rising,
    output wire dma_vram_request,
    output wire [14:0] dma_vram_word_address,
    input  wire dma_vram_grant,
    input  wire [15:0] dma_vram_data,
    input  wire [9:0] display_word_index,
    output wire [15:0] display_word,
    output wire display_valid,
    output wire dma_busy,
    output wire dma_done,
    output wire [15:0] completed_copies,
    output wire [15:0] rejected_starts,
    output wire [15:0] unexpected_responses,
    output reg [31:0] total_oam_acks,
    output reg protocol_error
);
    wire req;
    wire [9:0] requested_index;
    reg pending_reply=1'b0;
    reg reply_valid=1'b0;
    reg [15:0] reply_data=16'd0;
    wire accept=req && dma_vram_grant && !pending_reply;
    assign dma_vram_request=req && !pending_reply;
    assign dma_vram_word_address=15'h6c00+{5'd0,requested_index};
    toki_sprite_vblank_snapshot_T360 buffered_original_tad_oam (
      .clk_sys(clk_sys),.reset(reset),
      .snapshot_start(vblank_rising),
      .copy_request(req),.copy_word_index(requested_index),
      .copy_accept(accept),
      .copy_response_valid(reply_valid),
      .copy_response_data(reply_data),
      .display_index(display_word_index),
      .display_word(display_word),
      .display_valid(display_valid),
      .busy(dma_busy),.snapshot_done(dma_done),
      .completed_copies(completed_copies),
      .rejected_starts(rejected_starts),
      .unexpected_responses(unexpected_responses)
    );
    always @(posedge clk_sys) begin
        if(reset)begin
            pending_reply<=0;
            reply_valid<=0;
            reply_data<=0;
            total_oam_acks<=0;
            protocol_error<=0;
        end else begin
            reply_valid<=0;
            if(accept)begin
                if(pending_reply) protocol_error<=1;
                pending_reply<=1;
                total_oam_acks<=total_oam_acks+1'b1;
            end
            // The synchronous native T236 SDRAM snapshot returns the
            // word sampled on the PREVIOUS clock edge. At this edge
            // capture it into a registered response, seen by the
            // double-buffer OAM receiver on the next edge.
            if(pending_reply)begin
                reply_data<=dma_vram_data;
                reply_valid<=1;
                pending_reply<=0;
            end
            if(reply_valid && pending_reply)protocol_error<=1;
            if(dma_vram_grant && !dma_vram_request)
              protocol_error<=1;
        end
    end
endmodule
