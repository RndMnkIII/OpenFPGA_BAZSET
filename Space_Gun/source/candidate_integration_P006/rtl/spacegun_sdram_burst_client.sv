// Renderer-facing client for the shared SDRAM burst-port arbiter.
// read_req is level-held by a renderer; client_req/client_ack are toggles
// owned by the arbiter.  The client consumes only beats while granted.
module spacegun_sdram_burst_client #(
    parameter integer WORDS = 1,
    parameter bit COMPACT_PAYLOAD = 0
) (
    input  logic clk, reset,
    input  logic read_req,
    input  logic [24:1] read_addr,
    output logic [31:0] read_data,
    output logic read_done,
    output logic client_req,
    input  logic client_ack,
    input  logic client_grant,
    output logic [24:1] client_addr,
    output logic [3:0] client_len,
    input  logic [15:0] burst_data,
    input  logic burst_valid
);
    logic waiting, done, first_word;
    logic [15:0] low_word;

    assign client_addr = read_addr;
    assign client_len = WORDS[3:0];
    assign read_done = done;

    always_ff @(posedge clk) begin
        if (reset) begin
            waiting <= 1'b0;
            done <= 1'b0;
            first_word <= 1'b1;
            client_req <= 1'b0;
            read_data <= '0;
            low_word <= '0;
        end else begin
            if (done && !read_req)
                done <= 1'b0;

            if (!waiting && !done && read_req) begin
                client_req <= ~client_ack;
                first_word <= 1'b1;
                waiting <= 1'b1;
            end

            if (waiting && client_grant && burst_valid) begin
                if (first_word) begin
                    if (WORDS == 1)
                        read_data <= {16'h0000, burst_data};
                    else begin
                        if (COMPACT_PAYLOAD) read_data[15:0] <= burst_data;
                        else low_word <= burst_data;
                        first_word <= 1'b0;
                    end
                end else begin
                    if(COMPACT_PAYLOAD) read_data[31:16] <= burst_data;
                    else read_data <= {burst_data, low_word};
                end
            end

            // Completion belongs to this client, not to the shared SDRAM
            // port's global ACK phase. Other clients can toggle sdram_ack while
            // this request is queued; only our arbiter-owned client_ack proves
            // that this client's transaction completed.
            if (waiting && (client_ack == client_req)) begin
                waiting <= 1'b0;
                done <= 1'b1;
            end
        end
    end
endmodule
