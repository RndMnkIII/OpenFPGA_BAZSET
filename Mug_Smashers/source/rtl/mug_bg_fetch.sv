// Generic background row fetch controller. Source layout: four 512KiB
// plane banks, each tile 32 bytes per plane. No game data.
// Default RAW layout: bytes for row y at tile*32+y and tile*32+16+y.
// Optional PAIRED_ROWS loader format: same two bytes at tile*32+2*y
// and tile*32+2*y+1, allowing four aligned 16-bit reads per row.
module mug_bg_fetch #(
    parameter bit PAIRED_ROWS = 1'b0
) (
    input logic clk,
    input logic rst,
    input logic gfx_req,
    output logic gfx_ready,
    input logic [13:0] gfx_code,
    input logic [3:0] gfx_row,
    output logic gfx_rsp_valid,
    output logic [63:0] gfx_pixels,
    // Byte address within 2MiB graphics region; always 16-bit aligned.
    // rom_req and addr stable until ack sampled. The requester drops rom_req
    // and waits for rom_ack release before issuing another request.
    // rom_rdata[15:8] is byte at rom_addr, [7:0] is rom_addr+1.
    output logic rom_req,
    output logic [20:0] rom_addr,
    input logic rom_ack,
    input logic [15:0] rom_rdata
);
    typedef enum logic [1:0] {IDLE, FETCH, TURN, OUTPUT_ROW} state_t;
    state_t state;
    logic [13:0] code;
    logic [3:0] row;
    logic [2:0] read_idx;
    logic [1:0] plane;
    logic last;
    logic [7:0] raw_byte;
    logic [15:0] plane_data[0:3];

    mug_bg_row_unpack unpack(
        .p0(plane_data[0]), .p1(plane_data[1]),
        .p2(plane_data[2]), .p3(plane_data[3]),
        .flip_x(1'b0), .pixels(gfx_pixels));

    always_comb begin
        gfx_ready = (state==IDLE) && !rst && !rom_ack;
        gfx_rsp_valid = (state==OUTPUT_ROW) && !rst;
        rom_req = (state==FETCH) && !rst;
        plane = PAIRED_ROWS ? read_idx[1:0] : read_idx[2:1];
        last = PAIRED_ROWS ? (read_idx==3'd3) : (read_idx==3'd7);
        if (PAIRED_ROWS)
            rom_addr = {plane,code,row,1'b0};
        else
            rom_addr = {plane,code,read_idx[0],row[3:1],1'b0};
        raw_byte = row[0] ? rom_rdata[7:0] : rom_rdata[15:8];
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            code <= '0;
            row <= '0;
            read_idx <= '0;
            plane_data[0] <= '0; plane_data[1] <= '0;
            plane_data[2] <= '0; plane_data[3] <= '0;
        end else begin
            case (state)
                IDLE: if (gfx_req && gfx_ready) begin
                    code <= gfx_code;
                    row <= gfx_row;
                    read_idx <= '0;
                    state <= FETCH;
                end
                FETCH: if (rom_ack) begin
                    if (PAIRED_ROWS)
                        plane_data[plane] <= rom_rdata;
                    else if (!read_idx[0])
                        plane_data[plane][15:8] <= raw_byte;
                    else
                        plane_data[plane][7:0] <= raw_byte;
                    state <= TURN;
                end
                TURN: if (!rom_ack) begin
                    if (last)
                        state <= OUTPUT_ROW;
                    else begin
                        read_idx <= read_idx+3'd1;
                        state <= FETCH;
                    end
                end
                OUTPUT_ROW: state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
