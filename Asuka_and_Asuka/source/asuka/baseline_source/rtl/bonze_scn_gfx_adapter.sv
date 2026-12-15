module bonze_scn_gfx_adapter(
    input  logic clk, reset,
    input  logic gfx_req,
    input  logic [17:0] gfx_addr,
    output logic [31:0] gfx_data,
    output logic gfx_ack,
    output logic rd_req,
    output logic [23:1] rd_addr,
    input  logic rd_ready,
    input  logic [15:0] rd_dout
);

// Cross-platform TC0100SCN row cache.
//
// Rainbow Islands' hardware-proven path uses ordinary SDRAM word reads and
// keeps burst port 3 idle. Bonze needs more tile bandwidth, so retain that
// safe transaction model but cache complete 32-bit tile rows locally.
//
// Direct-mapped 512-row cache: index = gfx_addr[8:0], tag = gfx_addr[17:9].
// A miss costs two normal 16-bit port-1 reads. A hit never touches SDRAM.
(* ramstyle = "M10K" *) logic [31:0] cache_data [0:511];
(* ramstyle = "M10K" *) logic [8:0]  cache_tag  [0:511];
logic [511:0] cache_valid;

typedef enum logic [3:0] {
    IDLE, LOOKUP_WAIT, LOOKUP,
    W0_LOW, W0, W1_LOW, W1,
    ACK_HOLD
} state_t;
state_t state;

logic [17:0] req_addr;
logic [8:0] lookup_idx, req_tag;
logic [31:0] cache_data_q;
logic [8:0]  cache_tag_q;
logic [15:0] word0;
logic [23:1] base_word;

always_ff @(posedge clk) begin
    // Synchronous cache read, matching Cyclone V M10K inference.
    cache_data_q <= cache_data[lookup_idx];
    cache_tag_q  <= cache_tag[lookup_idx];

    if (reset) begin
        state       <= IDLE;
        rd_req      <= 1'b0;
        rd_addr     <= '0;
        gfx_data    <= '0;
        gfx_ack     <= 1'b0;
        req_addr    <= '0;
        lookup_idx  <= '0;
        req_tag     <= '0;
        word0       <= '0;
        base_word   <= '0;
        cache_valid <= '0;
    end else begin
        case (state)
            IDLE: begin
                gfx_ack <= 1'b0;
                if (gfx_req) begin
                    req_addr   <= gfx_addr;
                    lookup_idx <= gfx_addr[8:0];
                    req_tag    <= gfx_addr[17:9];
                    state      <= LOOKUP_WAIT;
                end
            end

            // One full cycle for the synchronous M10K lookup.
            LOOKUP_WAIT: state <= LOOKUP;

            LOOKUP: begin
                if (cache_valid[lookup_idx] && cache_tag_q == req_tag) begin
                    gfx_data <= cache_data_q;
                    gfx_ack  <= 1'b1;
                    state    <= ACK_HOLD;
                end else begin
                    base_word <= {4'd0, req_addr, 1'b0};
                    rd_addr   <= {4'd0, req_addr, 1'b0};
                    rd_req    <= ~rd_req;
                    state     <= W0_LOW;
                end
            end

            // gfx_rom_loader's ready is a level. Require the low phase after
            // each request before accepting the following high completion.
            W0_LOW: if (!rd_ready) state <= W0;
            W0: if (rd_ready) begin
                word0   <= rd_dout;
                rd_addr <= base_word + 1'd1;
                rd_req  <= ~rd_req;
                state   <= W1_LOW;
            end

            W1_LOW: if (!rd_ready) state <= W1;
            W1: if (rd_ready) begin
                gfx_data                <= {word0, rd_dout};
                cache_data[lookup_idx]  <= {word0, rd_dout};
                cache_tag[lookup_idx]   <= req_tag;
                cache_valid[lookup_idx] <= 1'b1;
                gfx_ack                 <= 1'b1;
                state                   <= ACK_HOLD;
            end

            ACK_HOLD: begin
                if (!gfx_req) begin
                    gfx_ack <= 1'b0;
                    state   <= IDLE;
                end
            end

            default: state <= IDLE;
        endcase
    end
end

endmodule
