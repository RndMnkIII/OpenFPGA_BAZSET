// One-beat reader for SDRAM burst port 3, used by the sprite-map ROM.
module spacegun_sdram_burst16 #(
    parameter logic [26:0] BASE = 27'h000000
)(
    input logic clk, reset,
    input logic read_req,
    input logic [26:0] byte_addr,
    output logic [15:0] read_data,
    output logic read_ack,
    output logic [24:1] sdram_addr,
    output logic [3:0] sdram_len,
    output logic sdram_req,
    input logic [15:0] burst_dout,
    input logic burst_valid,
    input logic burst_owner,
    input logic client_selected,
    input logic sdram_ack
);
    typedef enum logic [1:0] {IDLE, WAITING, DONE} state_t;
    state_t state;
    logic req_toggle, ack_seen;
    logic [24:1] held_addr;

    assign sdram_addr = held_addr;
    assign sdram_len = 4'd1;
    assign sdram_req = (state == WAITING) ? req_toggle : ack_seen;
    assign read_ack = (state == DONE);

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE; req_toggle <= 1'b0; ack_seen <= 1'b0;
            held_addr <= '0; read_data <= '0;
        end else begin
            case (state)
                IDLE: if (read_req) begin
                    held_addr <= 24'((byte_addr - BASE) >> 1);
                    req_toggle <= ~ack_seen;
                    state <= WAITING;
                end
                WAITING: begin
                    if (burst_valid && burst_owner && client_selected)
                        read_data <= burst_dout;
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
