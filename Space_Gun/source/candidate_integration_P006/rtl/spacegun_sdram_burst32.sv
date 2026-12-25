// 32-bit reader for SDRAM burst port 2.  The controller streams two words
// on burst_dout and toggles ack2 on the second beat.
module spacegun_sdram_burst32 #(
    parameter logic [26:0] BASE = 27'h000000
)(
    input logic clk, reset,
    input logic read_req,
    input logic [26:0] byte_addr,
    output logic [31:0] read_data,
    output logic read_ack,
    output logic [24:1] sdram_addr,
    output logic [3:0] sdram_len,
    output logic sdram_req,
    input logic [15:0] burst_dout,
    input logic burst_valid,
    input logic burst_owner,
    input logic sdram_ack
);
    typedef enum logic [1:0] {IDLE, WAITING, DONE} state_t;
    state_t state;
    logic req_toggle, ack_seen;
    logic [24:1] held_addr;
    logic [15:0] low_word;
    logic beat_seen;

    assign sdram_addr = held_addr;
    assign sdram_len = 4'd2;
    assign sdram_req = (state == WAITING) ? req_toggle : ack_seen;
    assign read_ack = (state == DONE);

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE; req_toggle <= 1'b0; ack_seen <= 1'b0;
            held_addr <= '0; low_word <= '0; read_data <= '0; beat_seen <= 1'b0;
        end else begin
            case (state)
                IDLE: if (read_req) begin
                    held_addr <= 24'((byte_addr - BASE) >> 1);
                    req_toggle <= ~ack_seen;
                    beat_seen <= 1'b0;
                    state <= WAITING;
                end
                WAITING: begin
                    if (burst_valid && !burst_owner) begin
                        if (!beat_seen) begin
                            low_word <= burst_dout;
                            beat_seen <= 1'b1;
                        end else begin
                            read_data <= {burst_dout, low_word};
                        end
                    end
                    if (sdram_ack != ack_seen) begin
                        ack_seen <= sdram_ack;
                        state <= DONE;
                    end
                end
                DONE: if (!read_req) state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
