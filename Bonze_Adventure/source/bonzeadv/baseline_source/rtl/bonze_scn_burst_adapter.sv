module bonze_scn_burst_adapter #(
    parameter [24:1] BASE = 24'h100000
)(
    input  logic        clk,
    input  logic        reset,
    input  logic        gfx_req,
    input  logic [17:0] gfx_addr,
    output logic [31:0] gfx_data,
    output logic        gfx_ack,
    output logic [24:1] burst_addr,
    output logic [3:0]  burst_len,
    output logic        burst_req,
    input  logic        burst_ack,
    input  logic [15:0] burst_dout,
    input  logic        burst_valid
);

// Cross-SDRAM-safe tile fetcher. A TC0100SCN 8-pixel/4bpp row is 32 bits,
// but each half is fetched as an independent one-word SDRAM transaction.
// Port 3 retains real-time priority; only the multi-READ page-mode sequence
// is removed. This avoids module-dependent burst behavior while FASTLINE
// leaves enough scanline budget for two ordinary reads per tile row.
typedef enum logic [2:0] {IDLE, WAIT_W0, WAIT_W1, ACK_HOLD} state_t;
state_t state;
logic [15:0] word0;
logic [24:1] base_word;

assign burst_len = 4'd1;

always_ff @(posedge clk) begin
    if (reset) begin
        state      <= IDLE;
        burst_addr <= '0;
        burst_req  <= 1'b0;
        gfx_data   <= '0;
        gfx_ack    <= 1'b0;
        word0      <= '0;
        base_word  <= '0;
    end else begin
        case (state)
            IDLE: begin
                gfx_ack <= 1'b0;
                if (gfx_req) begin
                    base_word  <= BASE + {5'd0, gfx_addr, 1'b0};
                    burst_addr <= BASE + {5'd0, gfx_addr, 1'b0};
                    burst_req  <= ~burst_req;
                    state      <= WAIT_W0;
                end
            end

            WAIT_W0: begin
                if (burst_valid) begin
                    word0      <= burst_dout;
                    // Queue word 1 immediately. ack for word 0 toggles on this
                    // same beat; changing req here leaves a clean pending edge
                    // for the controller to grant as soon as its tRP tail ends.
                    burst_addr <= base_word + 1'd1;
                    burst_req  <= ~burst_req;
                    state      <= WAIT_W1;
                end
            end

            WAIT_W1: begin
                if (burst_valid) begin
                    gfx_data <= {word0, burst_dout};
                    gfx_ack  <= 1'b1;
                    state    <= ACK_HOLD;
                end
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

wire _unused_burst_ack = burst_ack;
endmodule