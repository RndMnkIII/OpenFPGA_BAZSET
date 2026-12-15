// Generic packed sprite row fetcher, using an aligned 16-bit ROM port.
// Layout based on MAME mugsmash.cpp (blob 1470ccf9ea7d1705f2a5aa6e2e16385554bff8fb).
// Source tile: 16x16x4bpp = 128 bytes, 8 contiguous bytes per row.
// 3MiB region = 24,576 (0x6000) tiles; normalize raw 16-bit codes.
// Response convention: decoded pixel 0 at bits63:60. No game data/ROM.
module mug_sprite_fetch (
    input logic clk,
    input logic rst,
    input logic gfx_req,
    output logic gfx_ready,
    input logic [15:0] gfx_code,
    input logic [3:0] gfx_row,
    output logic gfx_rsp_valid,
    output logic [63:0] gfx_pixels,

    // Byte address in sprite ROM region, always 16-bit aligned.
    // rom_req and address stable until ack; drop request and wait for
    // ack deassertion before next word. [15:8] = even byte, [7:0] = odd.
    output logic rom_req,
    output logic [21:0] rom_addr,
    input logic rom_ack,
    input logic [15:0] rom_rdata
);
    typedef enum logic [1:0] {IDLE,FETCH,TURN,OUTPUT_ROW} state_t;
    state_t state;
    logic [15:0] norm_code;
    logic [14:0] code;
    logic [3:0] row;
    logic [1:0] word_idx;
    logic [15:0] word0,word1,word2,word3;

    always_comb begin
        // Constant modulo 0x6000 using two bounded subtracts, not division.
        if(gfx_code>=16'hc000)
            norm_code=gfx_code-16'hc000;
        else if(gfx_code>=16'h6000)
            norm_code=gfx_code-16'h6000;
        else
            norm_code=gfx_code;

        gfx_ready=(state==IDLE) && !rst && !rom_ack;
        gfx_rsp_valid=(state==OUTPUT_ROW) && !rst;
        rom_req=(state==FETCH) && !rst;
        // byte address = tile*128 + row*8 + word_idx*2.
        rom_addr={code,row,word_idx,1'b0};
        // X bit offsets: 16..31,0..15,48..63,32..47.
        // MAME bit reader is MSB first, and plane 0 weight is 8.
        gfx_pixels={word1,word0,word3,word2};
    end

    always_ff @(posedge clk) begin
        if(rst) begin
            state<=IDLE;
            code<='0;
            row<='0;
            word_idx<='0;
            word0<='0;
            word1<='0;
            word2<='0;
            word3<='0;
        end else begin
            case(state)
                IDLE: if(gfx_req&&gfx_ready) begin
                    code<=norm_code[14:0];
                    row<=gfx_row;
                    word_idx<=2'd0;
                    state<=FETCH;
                end
                FETCH: if(rom_ack) begin
                    case(word_idx)
                        2'd0: word0<=rom_rdata;
                        2'd1: word1<=rom_rdata;
                        2'd2: word2<=rom_rdata;
                        2'd3: word3<=rom_rdata;
                    endcase
                    state<=TURN;
                end
                TURN: if(!rom_ack) begin
                    if(word_idx==2'd3)
                        state<=OUTPUT_ROW;
                    else begin
                        word_idx<=word_idx+2'd1;
                        state<=FETCH;
                    end
                end
                OUTPUT_ROW: state<=IDLE;
                default: state<=IDLE;
            endcase
        end
    end
endmodule
