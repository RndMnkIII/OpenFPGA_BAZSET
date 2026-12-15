// Generic ordered sprite-row compositor. It emits writes to an external
// line buffer which must already contain the opaque background. No assets.
// Graphics response row convention matches mug_tile_line: pixel 0 bits63:60.
module mug_sprite_row #(
    parameter integer VISIBLE_W=320
) (
    input logic clk,
    input logic reset,
    input logic line_cancel,
    output logic busy,
    output logic candidate_done,
    output logic aborted,
    input logic candidate_valid,
    output logic candidate_ready,
    input logic [9:0] candidate_index,
    input logic signed [9:0] candidate_x,
    input logic [3:0] candidate_row,
    input logic [15:0] candidate_code,
    input logic [3:0] candidate_color,
    input logic candidate_flipx,

    output logic gfx_req,
    input logic gfx_ready,
    output logic [15:0] gfx_code,
    output logic [3:0] gfx_row,
    input logic gfx_rsp_valid,
    input logic [63:0] gfx_pixels,

    output logic write_valid,
    input logic write_ready,
    output logic [8:0] write_x,
    output logic [9:0] write_palette,
    output logic [9:0] write_index
);
    typedef enum logic [2:0] {IDLE,REQUEST_ROW,WAIT_ROW,EMIT,DRAIN} state_t;
    state_t state;
    localparam logic signed [10:0] VIEWPORT_W=VISIBLE_W;
    logic signed [10:0] cand_x_ext,span_right,first_offset,x_out;
    logic intersects;
    logic [3:0] clip_first,clip_last;
    logic signed [9:0] x_base;
    logic [3:0] pix_offset,last_offset,color,fetch_row;
    logic flipx;
    logic [9:0] index;
    logic [15:0] code;
    logic [63:0] pixels;
    logic [3:0] source_offset,pen;
    logic [5:0] source_bit;
    logic advance;

    // Clamp once on candidate acceptance. Emit only potentially visible
    // pixels; negative coordinates cannot wrap into the line buffer.
    always_comb begin
        cand_x_ext = {candidate_x[9],candidate_x};
        span_right = VIEWPORT_W - 11'sd1 - cand_x_ext;
        first_offset = (cand_x_ext < 11'sd0) ? -cand_x_ext : 11'sd0;
        intersects = (cand_x_ext >= -11'sd15) && (cand_x_ext < VIEWPORT_W);
        clip_first = first_offset[3:0];
        clip_last = (span_right >= 11'sd15) ? 4'd15 : span_right[3:0];
        x_out = {{1{x_base[9]}},x_base} + $signed({7'd0,pix_offset});
        source_offset = flipx ? (4'd15-pix_offset) : pix_offset;
        source_bit = {source_offset,2'b00};
        pen = pixels[6'd63-source_bit -: 4];

        busy = (state != IDLE);
        candidate_ready = (state == IDLE) && !reset && !line_cancel;
        gfx_req = (state == REQUEST_ROW) && !reset && !line_cancel;
        gfx_code = code; // raw code; external mapper handles legal ROM range
        gfx_row = fetch_row;
        write_valid = (state==EMIT) && (pen!=4'd0) && !line_cancel && !reset;
        write_x = x_out[8:0];
        write_palette = {2'b00,color,pen};
        write_index = index;
        advance = (pen==4'd0) || write_ready; // transparent pixels never stall
    end

    always_ff @(posedge clk) begin
        if(reset) begin
            state<=IDLE;
            candidate_done<=1'b0;
            aborted<=1'b0;
            x_base<='0;
            pix_offset<='0;
            last_offset<='0;
            color<='0;
            fetch_row<='0;
            flipx<=1'b0;
            index<='0;
            code<='0;
            pixels<='0;
        end else begin
            candidate_done<=1'b0;
            aborted<=1'b0;
            if(line_cancel && state!=IDLE && state!=DRAIN) begin
                // No writes or new request are qualified while cancelled.
                // One accepted request may still be in flight: drain exactly
                // that response before accepting a subsequent candidate.
                aborted<=1'b1;
                if(state==WAIT_ROW && !gfx_rsp_valid)
                    state<=DRAIN;
                else
                    state<=IDLE;
            end else begin
                case(state)
                    IDLE: if(candidate_valid && candidate_ready) begin
                        if(!intersects) begin
                            candidate_done<=1'b1;
                        end else begin
                            x_base<=candidate_x;
                            pix_offset<=clip_first;
                            last_offset<=clip_last;
                            color<=candidate_color;
                            fetch_row<=candidate_row;
                            flipx<=candidate_flipx;
                            index<=candidate_index;
                            code<=candidate_code;
                            state<=REQUEST_ROW;
                        end
                    end
                    REQUEST_ROW: if(gfx_ready) begin
                        if(gfx_rsp_valid) begin
                            pixels<=gfx_pixels;
                            state<=EMIT;
                        end else state<=WAIT_ROW;
                    end
                    WAIT_ROW: if(gfx_rsp_valid) begin
                        pixels<=gfx_pixels;
                        state<=EMIT;
                    end
                    EMIT: if(advance) begin
                        if(pix_offset==last_offset) begin
                            candidate_done<=1'b1;
                            state<=IDLE;
                        end else pix_offset<=pix_offset+4'd1;
                    end
                    DRAIN: if(gfx_rsp_valid) state<=IDLE;
                    default: state<=IDLE;
                endcase
            end
        end
    end
endmodule
