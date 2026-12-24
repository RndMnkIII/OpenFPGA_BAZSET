// Generic image-session coordinator; deliberately not a vendor APF interface.
// The memory adapter owns initialization and drain semantics. commit_ready
// must assert only after EVERY accepted byte in this session is durable.
module bf_image_session #(parameter integer ADDR_W=20) (
    input wire clk, rst, memory_initialized, memory_accept_start,
    input wire start_valid, output wire start_ready, output wire session_begin,
    input wire [31:0] image_bytes,image_crc32,
    input wire abort_load,byte_valid, output wire byte_ready,
    input wire [7:0] byte_data, input wire byte_last,
    output wire wr_valid,input wire wr_ready,
    output wire [ADDR_W-1:0] wr_addr,output wire [7:0] wr_data,
    output wire commit_valid,input wire commit_ready,
    output wire board_rst_n,output wire image_ready,output wire busy,
    output wire [2:0] error_code,output wire [31:0] bytes_written
);
    wire ingress_start_ready, crc_ok, crc_passed, ingress_busy;
    reg committed;
    wire stop = abort_load || !memory_initialized;
    assign start_ready = ingress_start_ready && memory_initialized &&
                         memory_accept_start && !abort_load && !commit_valid;
    assign session_begin = start_valid && start_ready;
    assign commit_valid = !rst && crc_passed && !committed && !stop;
    assign image_ready = !rst && crc_ok && committed && !stop;
    assign busy = ingress_busy || commit_valid;
    always @(posedge clk) begin
        if (rst || stop || session_begin) committed <= 1'b0;
        else if (commit_valid && commit_ready) committed <= 1'b1;
    end
    bf_rom_ingress #(.ADDR_W(ADDR_W)) loader (
        .clk(clk),.rst(rst),.start_valid(session_begin),.start_ready(ingress_start_ready),
        .image_bytes(image_bytes),.image_crc32(image_crc32),.abort_load(stop),
        .byte_valid(byte_valid),.byte_ready(byte_ready),.byte_data(byte_data),.byte_last(byte_last),
        .wr_valid(wr_valid),.wr_ready(wr_ready),.wr_addr(wr_addr),.wr_data(wr_data),
        .game_ready(crc_ok),.crc_passed(crc_passed),.busy(ingress_busy),.error_code(error_code),.bytes_written(bytes_written)
    );
    bf_boot_guard guard (.clk(clk),.arst_n(!rst),.memory_ready(memory_initialized),
                         .image_verified(image_ready),.change_pending(session_begin),
                         .board_rst_n(board_rst_n));
endmodule
