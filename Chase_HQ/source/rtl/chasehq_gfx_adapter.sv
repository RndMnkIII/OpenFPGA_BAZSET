// =============================================================================
// chasehq_gfx_adapter.sv
// Translates one chip's native level-based gfx_req/gfx_addr/gfx_ack/gfx_data
// interface into the toggle-protocol burst-read client interface expected by
// chasehq_burst_mux.sv (and, one layer further down, sdram.sv itself).
//
// BYTE ORDER: matched against how tb_chasehq_foundation.sv's sim-only BRAM
// loader packed each region from the flat ROM image, since that's the
// behavior every gfx bugfix this session (TC0100SCN nibble order, sprite
// planar layout, road bit order) was verified against and must not change
// when the storage moves from BRAM to SDRAM:
//   main/sub/scn/sprites : word i = {img_byte[2i], img_byte[2i+1]}  (big-endian,
//     multi-word entries concatenated MSB-first: word0 is the high half)
//   rod/spritemap        : word i = {img_byte[2i+1], img_byte[2i]}  (byte-swapped)
// The SDRAM downloader (ioctl path, built alongside this) writes image bytes
// into SDRAM words in the same {byte[2i],byte[2i+1]} convention as
// main/scn/sprites use directly -- so BYTE_SWAP=1 undoes that swap for the
// two regions (rod, spritemap) that need the opposite order.
// =============================================================================

`timescale 1ns / 1ps

module chasehq_gfx_adapter #(
    parameter [24:1] BASE_WORD     = 24'd0,  // region base, SDRAM word address
    parameter [24:1] BASE_WORD_B   = 24'd0,  // 2nd region base, used when gfx_bank=1
    parameter bit    HAS_BANK      = 1'b0,
    parameter int    WORDS         = 1,      // 16-bit words per gfx_addr entry (1,2,4)
    parameter int    ADDR_WIDTH    = 18,
    parameter int    DATA_WIDTH    = 16,     // WORDS*16
    parameter bit    BYTE_SWAP     = 1'b0,
    parameter bit    SERIALIZE     = 1'b0,
    parameter int    ADDR_SCALE_SHIFT = -1
)(
    input  logic                    clk,
    input  logic                    reset,

    // ---- chip-side (level protocol, matches every gfx_req user in this core)
    input  logic                    gfx_req,
    input  logic                    gfx_bank,   // ignored unless HAS_BANK
    input  logic [ADDR_WIDTH-1:0]   gfx_addr,
    output logic [DATA_WIDTH-1:0]   gfx_data,
    output logic                    gfx_ack,

    // ---- mux-side (toggle protocol, one client slot of chasehq_burst_mux)
    output logic                    up_req,
    output logic [24:1]             up_addr,
    output logic [3:0]              up_len,
    input  logic                    up_ack,
    input  logic [15:0]             up_dout,
    input  logic                    up_dout_valid
);

    localparam int SHIFT = (WORDS == 1) ? 0 : (WORDS == 2) ? 1 : 2; // log2(WORDS)
    // NOTE (corrected 2026-08-25): the claim that "serialized sprite requests
    // already present a word address" is WRONG and caused a real bug. The
    // sprite client's gfx_addr IS {code[13:0], row[3:0]} = code*16 + row, but
    // that indexes 64-BIT TILE ROWS, not 16-bit SDRAM words -- a 16x16 4bpp
    // tile is 128 bytes = 64 SDRAM words, so a tile row is 4 SDRAM words and
    // the word address is gfx_addr<<2. Relying on the SERIALIZE?0 default here
    // fetched every sprite row from 1/4 of its true offset (see the
    // ADDR_SCALE_SHIFT comment at u_spr_gfx_adapter in chasehq_top.sv).
    // The sprite instance now passes ADDR_SCALE_SHIFT=2 explicitly; the
    // SERIALIZE?0 default below is kept only so no existing caller changes
    // behaviour, but any new SERIALIZE client must set ADDR_SCALE_SHIFT to
    // match its own address units.
    localparam int ADDR_SHIFT = (ADDR_SCALE_SHIFT >= 0) ? ADDR_SCALE_SHIFT :
                                 (SERIALIZE ? 0 : SHIFT);

    // Keep publication and acknowledgement on separate clocks.  All chip-side
    // clients sample gfx_data in the cycle where gfx_ack is high.  Updating
    // both with nonblocking assignments in A_DONE made those clients see the
    // previous transaction's gfx_data -- a one-request stale-data pipeline
    // that visibly shredded every layer using this adapter.
    typedef enum logic [1:0] { A_IDLE, A_WAIT, A_PUBLISH, A_ACK } astate_t;
    astate_t astate;

    logic [DATA_WIDTH-1:0] acc;
    logic [2:0]             beat;
    logic [2:0]             words_received;
    logic                   req_r;
    logic                   up_ack_before;
    logic                   transfer_complete;

    wire [15:0] beat_word = BYTE_SWAP ? {up_dout[7:0], up_dout[15:8]} : up_dout;

    always_ff @(posedge clk) begin
        if (reset) begin
            astate <= A_IDLE; up_req <= 1'b0; req_r <= 1'b0; gfx_ack <= 1'b0;
            up_ack_before <= 1'b0;
            transfer_complete <= 1'b0;
        end else begin
            gfx_ack <= 1'b0;
            case (astate)
            A_IDLE: if (gfx_req && !req_r) begin
                up_addr <= (HAS_BANK && gfx_bank ? BASE_WORD_B : BASE_WORD) +
                           (24'(gfx_addr) << ADDR_SHIFT);
                up_len  <= SERIALIZE ? 4'd1 : 4'(WORDS);
                up_ack_before <= up_ack;
                up_req  <= ~up_req;
                req_r   <= 1'b1;
                beat    <= 3'd0;
                words_received <= 3'd0;
                transfer_complete <= 1'b0;
                acc     <= '0;
                astate  <= A_WAIT;
            end else if (!gfx_req) begin
                req_r <= 1'b0;
            end

            A_WAIT: begin
                // Consume the acknowledge EDGE exactly once. up_ack_before was
                // previously captured only in A_IDLE and never re-armed, so
                // after the first sub-transfer completed `up_ack != up_ack_before`
                // stayed true forever and the SERIALIZE branch below re-issued a
                // request with up_addr+1 on EVERY clock. Measured with
                // sim/tb_chasehq_gfx_adapter_serialize.sv: 20,014 SDRAM requests
                // where 20 were expected, 20,012 of them landing on top of an
                // in-flight transfer, and gfx_ack never asserting at all. On real
                // hardware the controller still serves whichever request happens
                // to be latched, so sprites drew -- from wrong addresses. That is
                // the shredded-sprite corruption seen on 2026-08-25.
                if (up_ack != up_ack_before) up_ack_before <= up_ack;
                if (up_dout_valid) begin
                    // MSB-first concatenation: each new beat becomes the
                    // low 16 bits, previous contents shift up -- matches
                    // the sim BRAM loader's {byte0,byte1,byte2,...} packing
                    // (word0 ends up as the high half once all beats land).
                    acc  <= (acc << 16) | {{(DATA_WIDTH-16){1'b0}}, beat_word};
                    words_received <= words_received + 3'd1;
                    if (!SERIALIZE) beat <= beat + 3'd1;
                end
                // Completion is the acknowledge transition caused by this
                // request, not level equality: equality may already hold
                // while the shared physical port is finishing its previous
                // owner's transaction.
                if (up_ack != up_ack_before)
                    transfer_complete <= 1'b1;

                if (up_ack != up_ack_before && SERIALIZE &&
                    (words_received + (up_dout_valid ? 1 : 0)) < WORDS) begin
                    // In serialized mode launch the next one-word transfer,
                    // but only after the current transfer's ack edge.
                    up_addr <= up_addr + 1'b1;
                    up_len  <= 4'd1;
                    up_req  <= ~up_req;
                    beat    <= beat + 3'd1;
                end else if ((transfer_complete || (up_ack != up_ack_before)) &&
                             (words_received + (up_dout_valid ? 1 : 0)) >= WORDS) begin
                    // Completion requires both the ack edge and every data
                    // beat, preventing an empty/stale burst from becoming a
                    // valid graphics word.
                    astate <= A_PUBLISH;
                end
                /* legacy branch intentionally removed: completion is above */
                /* if (SERIALIZE && ...) begin
                        up_addr <= up_addr + 1'b1;
                        up_len  <= 4'd1;
                        up_req  <= ~up_req;
                        beat    <= beat + 3'd1;
                    end else if (!SERIALIZE || (words_received + (up_dout_valid ? 1 : 0)) >= WORDS)
                        astate <= A_DONE;
                */
            end

            A_PUBLISH: begin
                gfx_data <= acc;
                astate   <= A_ACK;
            end

            // gfx_data has now been stable for a complete clock before ack.
            A_ACK: begin
                gfx_ack  <= 1'b1;
                astate   <= A_IDLE;
            end
            endcase
        end
    end

endmodule
