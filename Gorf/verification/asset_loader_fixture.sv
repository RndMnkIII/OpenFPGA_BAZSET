// Original generic synthetic asset-load / run gate qualification fixture.
// Not a platform protocol implementation or game memory map.
// All inputs must be synchronized to clk by the calling adapter.
module asset_loader_fixture #(
    parameter integer ASSET_BYTES = 10
)(
    input logic clk, reset_n, board_ready,
    input logic host_begin, host_commit, host_run, host_stop,
    input logic write_en,
    input logic [31:0] write_addr, write_data,
    input logic [3:0] write_strb,
    output logic loaded, game_reset, fault,
    output logic [31:0] bytes_received,
    input logic [31:0] inspect_addr,
    output logic [7:0] inspect_data
);
    logic receiving, running;
    logic [7:0] memory [0:ASSET_BYTES-1];
    logic [3:0] expected_mask;
    integer remaining;
    integer k;
    always_comb begin
        remaining = ASSET_BYTES - int'(bytes_received);
        expected_mask = 4'b0000;
        for (integer i = 0; i < 4; i = i + 1)
            if (i < remaining) expected_mask[i] = 1'b1;
        inspect_data = 8'h00;
        if (inspect_addr < ASSET_BYTES)
            inspect_data = memory[inspect_addr];
    end
    assign game_reset = !reset_n || !board_ready || !loaded || !running || fault;

    always_ff @(posedge clk) begin
        if (!reset_n || !board_ready) begin
            receiving <= 0;
            running <= 0;
            loaded <= 0;
            fault <= 0;
            bytes_received <= 0;
        end else if (host_begin) begin
            receiving <= 1;
            running <= 0;
            loaded <= 0;
            fault <= 0;
            bytes_received <= 0;
        end else if (!fault) begin
            if (host_stop) begin
                running <= 0;
            end else if (write_en) begin
                if (!receiving || loaded || running ||
                    write_addr != bytes_received ||
                    expected_mask == 0 ||
                    write_strb != expected_mask) begin
                    fault <= 1;
                    receiving <= 0;
                    running <= 0;
                    loaded <= 0;
                end else begin
                    for (k = 0; k < 4; k = k + 1)
                        if (write_strb[k])
                            memory[write_addr + k] <= write_data[k*8 +: 8];
                    if (remaining >= 4)
                        bytes_received <= bytes_received + 4;
                    else
                        bytes_received <= ASSET_BYTES;
                end
            end else if (host_commit) begin
                if (!receiving || bytes_received != ASSET_BYTES) begin
                    fault <= 1;
                    receiving <= 0;
                    loaded <= 0;
                    running <= 0;
                end else begin
                    receiving <= 0;
                    loaded <= 1;
                end
            end else if (host_run) begin
                // A premature run is rejected rather than latched.
                if (loaded && !receiving) running <= 1;
            end
        end
    end
endmodule
