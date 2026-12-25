// Generic, sequential byte-image loader. No game or platform-specific logic.
// CRC-32/ISO-HDLC. Ready accepts each byte; use bf_image_session to wait for a buffered adapter drain.
module bf_rom_ingress #(parameter integer ADDR_W = 20) (
    input wire clk, rst,
    input wire start_valid, output wire start_ready,
    input wire [31:0] image_bytes, image_crc32,
    input wire abort_load,
    input wire byte_valid, output wire byte_ready,
    input wire [7:0] byte_data, input wire byte_last,
    output wire wr_valid, input wire wr_ready,
    output wire [ADDR_W-1:0] wr_addr, output wire [7:0] wr_data,
    output wire game_ready, output wire crc_passed, output wire busy,
    output reg [2:0] error_code, output wire [31:0] bytes_written
);
    localparam [1:0] IDLE=0, LOAD=1, DONE=2, ERROR=3;
    localparam [31:0] CAPACITY = 32'd1 << ADDR_W;
    reg [1:0] state;
    reg [ADDR_W:0] length_q, count_q;
    reg [31:0] expected_crc, crc;
    assign bytes_written=32'(count_q);
    function automatic [31:0] crc_step(input [31:0] old, input [7:0] data);
        reg [31:0] value;
        integer j;
        begin
            value = old ^ {24'b0,data};
            for (j=0;j<8;j=j+1)
                value = (value >> 1) ^ (value[0] ? 32'hEDB88320 : 32'h0);
            crc_step = value;
        end
    endfunction
    wire [31:0] crc_next = crc_step(crc, byte_data);
    wire accept = byte_valid && byte_ready;
    wire final_byte = (count_q == length_q - 1'b1);
    assign start_ready = !rst && state != LOAD;
    assign busy = state == LOAD;
    assign crc_passed = !rst && state == DONE && !abort_load;
    assign game_ready = crc_passed && !start_valid;
    assign wr_addr = count_q[ADDR_W-1:0];
    assign wr_data = byte_data;
    assign wr_valid = !rst && busy && !abort_load && byte_valid;
    assign byte_ready = !rst && busy && !abort_load && wr_ready;
    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE; error_code <= 0; count_q <= 0;
            length_q <= 0; expected_crc <= 0; crc <= 32'hFFFFFFFF;
        end else if (start_valid && start_ready) begin
            count_q <= 0; crc <= 32'hFFFFFFFF;
            length_q <= (ADDR_W+1)'(image_bytes); expected_crc <= image_crc32;
            if (abort_load) begin state <= ERROR; error_code <= 3'd4; end
            else if (image_bytes == 0 || image_bytes > CAPACITY) begin
                state <= ERROR; error_code <= 3'd1;
            end else begin state <= LOAD; error_code <= 0; end
        end else if (abort_load && (state == LOAD || state == DONE)) begin
            state <= ERROR; error_code <= 3'd4;
        end else if (accept) begin
            count_q <= count_q + 1'b1;
            crc <= crc_next;
            if (byte_last != final_byte) begin
                state <= ERROR; error_code <= 3'd2;
            end else if (final_byte) begin
                if (expected_crc == 32'd0 || ~crc_next == expected_crc) begin state <= DONE; error_code <= 0; end
                else begin state <= ERROR; error_code <= 3'd3; end
            end
        end
    end
endmodule
