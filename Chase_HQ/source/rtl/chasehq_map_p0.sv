// =============================================================================
// chasehq_map_p0.sv -- sprite-map reader on SDRAM PORT 0
// =============================================================================
//
// WHY THIS EXISTS
// ---------------
// The sprite GFX prefetch delivers 0 hits out of 497 chunks per line, and
// ~50% of the worst scanline is spent stalled on graphics fetches it should
// have hidden. Root cause, proven at signal level 2026-08-27:
//
//   To draw a chunk the engine must fetch the tile NUMBER (spritemap) before
//   it can request the tile GRAPHICS. Serially that is ~10 clk + ~11 clk = 21,
//   inside a 16-clock pixel window. The graphics prefetch is therefore issued
//   on only 51 of 497 chunks and completes on none.
//
// The ~10 clk map latency is NOT the memory -- it is QUEUEING. The spritemap
// sits behind four other clients on port 3 (sprite gfx, road, ADPCM A, ADPCM B).
// Meanwhile SDRAM PORT 0 IS COMPLETELY IDLE during gameplay: it is used only
// to write ROMs in during download.
//
// Moving the map to port 0 removes it from that queue. If map latency drops
// far enough, the EXISTING k+1 prefetch fits in the 16-clock window with no
// pipeline changes at all -- which is why this is preferred over deepening
// the prefetch:
//   * within-sprite k+2 is impossible for 60.7% of sprites (cols=2)
//   * cross-sprite prefetch needs a whole second sprite pipeline, because
//     94.6% of scanned sprites do not hit the current scanline, so "the next
//     sprite" is almost never the next DRAWABLE one
//
// It also moves us TOWARD the board, where the spritemap ROM is wired
// straight to the object address generator and never waits for anything.
//
// PORT 0 IS SINGLE-ACCESS ONLY (see rtl/sdram.sv header) -- which is exactly
// what the spritemap needs: one 16-bit word per request. The graphics fetch
// (4-word bursts) could NOT use this port.
//
// CONTRACT
// --------
// Chip side is byte-identical to chasehq_gfx_adapter with WORDS=1:
//   gfx_req  LEVEL, held until acknowledged
//   gfx_ack  ONE-CLOCK PULSE, gfx_data valid on that clock
//
// Port-0 side does NOT own the request register. chasehq_top keeps ONE shared
// toggle register that both this module and the ROM downloader flip, because a
// toggle protocol breaks if two drivers each keep their own phase. We ask for a
// toggle with p0_start and watch p0_idle for completion.
// =============================================================================

`timescale 1ns / 1ps

module chasehq_map_p0 #(
    parameter [24:1] BASE_WORD = 24'h2D8000,  // spritemap region base, in words
    // The SDRAM downloader packs image bytes as {byte[2i],byte[2i+1]}. The
    // spritemap region needs the OPPOSITE order, which the old port-3 adapter
    // did via BYTE_SWAP(1'b1). Dropping it here produced wrong tile numbers:
    // sprite pixels 48021 -> 47364 and blocked 28353 -> 16990, while the road
    // stayed bit-identical -- i.e. the sprite DATA was wrong, not the timing.
    parameter bit    BYTE_SWAP = 1'b1
)(
    input  logic        clk,
    input  logic        reset,

    // ---- chip side (chasehq_gfx_adapter WORDS=1 contract) ----------------
    input  logic        gfx_req,
    input  logic [17:0] gfx_addr,
    output logic [15:0] gfx_data,
    output logic        gfx_ack,

    // ---- SDRAM port-0 side ----------------------------------------------
    output logic [24:1] p0_addr,    // word address we want
    output logic        p0_start,   // 1-clock: please toggle the shared req reg
    input  logic        p0_idle,    // (sdram_ack0 == sdram_req0_r): port free
    input  logic [15:0] p0_dout,
    input  logic        dl_busy     // ROM download owns port 0 -- stand off
);

    typedef enum logic [1:0] { M_IDLE, M_START, M_WAIT, M_ACK } mstate_t;
    mstate_t mstate;
    logic    req_r;      // this request has already been launched

    always_ff @(posedge clk) begin
        if (reset) begin
            mstate   <= M_IDLE;
            req_r    <= 1'b0;
            gfx_ack  <= 1'b0;
            p0_start <= 1'b0;
            gfx_data <= 16'd0;
        end else begin
            gfx_ack  <= 1'b0;   // one-clock pulse
            p0_start <= 1'b0;   // one-clock pulse

            case (mstate)
            // Wait for a request. Stand off entirely while the ROM download
            // owns the port -- during download the game is not running, so
            // there is nothing to lose by refusing service here.
            M_IDLE: begin
                if (gfx_req && !req_r && !dl_busy && p0_idle) begin
                    p0_addr  <= BASE_WORD + 24'(gfx_addr);
                    p0_start <= 1'b1;
                    req_r    <= 1'b1;
                    mstate   <= M_START;
                end else if (!gfx_req) begin
                    req_r <= 1'b0;
                end
            end

            // p0_start was asserted last clock; chasehq_top has flipped the
            // shared toggle, so p0_idle is now LOW. Do not sample it this
            // cycle -- give the flip a clock to be observed.
            M_START: mstate <= M_WAIT;

            // Complete when the controller's ack catches up with the request.
            M_WAIT: if (p0_idle) begin
                gfx_data <= BYTE_SWAP ? {p0_dout[7:0], p0_dout[15:8]}
                                      : p0_dout;
                mstate   <= M_ACK;
            end

            // Data has been stable for a whole clock before we acknowledge --
            // same ordering chasehq_gfx_adapter uses (its A_ACK state).
            M_ACK: begin
                gfx_ack <= 1'b1;
                mstate  <= M_IDLE;
            end
            endcase

            // Client dropped the request: release so the next one can start.
            if (!gfx_req && mstate == M_IDLE) req_r <= 1'b0;
        end
    end

endmodule
