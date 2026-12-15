// Generic two-plane 16x16 tile row renderer. No stored game data.
// Two 32x32 local tile maps, original attribute/code memory pairs, one
// outstanding external decoded row request, and 2 ping-pong line buffers.
// Layer 1 is opaque; layer 0 uses pen 0 transparent.
module mug_tile_line_shared #(
    parameter bit ENABLE_OVERLAY_WRITE=1'b0
) (
    input logic clk,
    input logic rst,
    input logic line_start,
    input logic [8:0] line_y,
    input logic write_bank,
    input logic [8:0] layer0_x,layer0_y,layer1_x,layer1_y,
    output logic busy,
    output logic line_done,
    output logic done_bank,
    output logic [8:0] done_y,

    // Synchronous, 16-bit local map ports; address is word, not byte.
    // Once scan_en is asserted at an edge, scan_rdata is valid in the
    // following cycle, exactly as in mug_local_ram.
    output logic scan0_en,scan1_en,
    output logic [10:0] scan0_addr,scan1_addr,
    input logic [15:0] scan0_rdata,scan1_rdata,

    // Request stays valid until accepted; response has one-cycle valid.
    // gfx_pixels is an unflipped decoded 64-bit row of 16 four-bit pens;
    // bits 63:60 contain leftmost pixel. Response may be simultaneous
    // with request acceptance or arrive later; no pre-accept response.
    output logic gfx_req,
    input logic gfx_ready,
    output logic [13:0] gfx_code,
    output logic [3:0] gfx_row,
    input logic gfx_rsp_valid,
    input logic [63:0] gfx_pixels,

    // Independent synchronous display read. Consumer must select only a
    // completed bank and must avoid reading a bank being written.
    input logic read_en,
    input logic read_bank,
    input logic [8:0] read_x,
    output logic read_valid,
    output logic [9:0] read_palette,

    // Optional shared line-buffer overlay write interface. Accept only
    // after a completed tile pass, while idle, for its completed bank.
    // Parent must defer scheduler line_done until its overlay pass is done.
    input logic overlay_wr_en,
    input logic overlay_wr_bank,
    input logic [8:0] overlay_wr_x,
    input logic [9:0] overlay_wr_palette,
    output logic overlay_wr_ready
);
    typedef enum logic [2:0] {IDLE, SCAN_ATTR, SCAN_CODE,
        CAPTURE_CODE, REQUEST_ROW, WAIT_ROW, EMIT} state_t;
    state_t state;
    logic [8:0] sx, wx, wy;
    logic bank, layer;
    logic [8:0] latched_y;
    logic [8:0] lx0,ly0;
    logic [7:0] attr;
    logic [13:0] code;
    logic [63:0] decoded_row;
    logic [10:0] tile_word_address;
    logic [15:0] scan_data;
    logic [3:0] pixel_offset,pen;
    logic [9:0] pal;
    logic [9:0] rd_idx,wr_idx;
    logic write_pixel;
    logic overlay_phase_open,overlay_accept;
    logic [9:0] final_wr_idx,final_wr_data;
    (* ramstyle = "M10K" *) logic [9:0] linebuf_even [0:319];
    (* ramstyle = "M10K" *) logic [9:0] linebuf_odd [0:319];
    logic [9:0] even_read_q,odd_read_q;
    logic read_select_q;
    wire rd_accept=read_en && !rst && read_x<9'd320;
    wire first_even=(write_pixel||overlay_accept)&&!final_wr_idx[0];
    wire first_odd=(write_pixel||overlay_accept)&&final_wr_idx[0];
    wire even_we=first_even||(write_second&&!wr_idx_second[0]);
    wire odd_we=first_odd||(write_second&&wr_idx_second[0]);
    wire [8:0] even_addr=first_even?final_wr_idx[9:1]:wr_idx_second[9:1];
    wire [8:0] odd_addr=first_odd?final_wr_idx[9:1]:wr_idx_second[9:1];
    wire [9:0] even_data=first_even?final_wr_data:pal_second;
    wire [9:0] odd_data=first_odd?final_wr_data:pal_second;
    logic emit_pair,write_second;
    logic [3:0] offset_second,pen_second;
    logic [9:0] pal_second,wr_idx_second;
    logic [8:0] advance_pixels;
    assign emit_pair=!ENABLE_OVERLAY_WRITE && state==EMIT && sx!=9'd319 && wx[3:0]!=4'd15;
    assign advance_pixels=emit_pair?9'd2:9'd1;
    assign offset_second=attr[6]?(pixel_offset-4'd1):(pixel_offset+4'd1);
    assign pen_second=decoded_row[63-(offset_second*4) -: 4];
    assign pal_second={layer?2'b10:2'b01,attr[3:0],pen_second};
    assign write_second=!rst&&emit_pair&&(layer||pen_second!=0);
    assign wr_idx_second=wr_idx+10'd1;

    // The nine-bit world coordinates naturally wrap around 512.
    // Tile index: row-major `wy[8:4]*32 + wx[8:4]`.
    always_comb begin
        busy = (state != IDLE);
        scan0_en = ((state == SCAN_ATTR) || (state == SCAN_CODE)) && !layer;
        scan1_en = ((state == SCAN_ATTR) || (state == SCAN_CODE)) && layer;
        tile_word_address = {wy[8:4],wx[8:4],(state==SCAN_CODE)};
        scan0_addr = tile_word_address;
        scan1_addr = tile_word_address;
        scan_data = layer ? scan1_rdata : scan0_rdata;
        gfx_req = (state == REQUEST_ROW);
        gfx_code = code;
        gfx_row = attr[7] ? (4'd15-wy[3:0]) : wy[3:0];
        pixel_offset = attr[6] ? (4'd15-wx[3:0]) : wx[3:0];
        pen = decoded_row[63-(pixel_offset*4) -: 4];
        // Palette bases: 0x100 for plane 0, 0x200 for plane 1.
        pal = {layer ? 2'b10 : 2'b01, attr[3:0], pen};
        write_pixel = !rst && (state==EMIT) && (layer || pen!=0);
        rd_idx = {1'b0,read_x} + (read_bank ? 10'd320 : 10'd0);
        wr_idx = {1'b0,sx} + (bank ? 10'd320 : 10'd0);
        overlay_wr_ready = ENABLE_OVERLAY_WRITE && !rst &&
                           state==IDLE && !line_start && overlay_phase_open &&
                           overlay_wr_bank==done_bank && overlay_wr_x<9'd320;
        overlay_accept = overlay_wr_en && overlay_wr_ready;
        final_wr_idx = overlay_accept ?
            ({1'b0,overlay_wr_x} + (overlay_wr_bank?10'd320:10'd0)) : wr_idx;
        final_wr_data = overlay_accept ? overlay_wr_palette : pal;
    end

    // Explicitly mux each write address/data before a single memory
    // assignment. Independent registered reads and delayed parity retain
    // the original one-cycle display latency and hold when disabled.
    always_ff @(posedge clk) begin
        if(even_we) linebuf_even[even_addr] <= even_data;
        if(rd_accept) even_read_q <= linebuf_even[rd_idx[9:1]];
    end
    always_ff @(posedge clk) begin
        if(odd_we) linebuf_odd[odd_addr] <= odd_data;
        if(rd_accept) odd_read_q <= linebuf_odd[rd_idx[9:1]];
    end
    always_ff @(posedge clk) begin
        if(rd_accept) read_select_q <= rd_idx[0];
        read_valid <= rd_accept;
    end
    assign read_palette=read_select_q?odd_read_q:even_read_q;

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            line_done <= 1'b0;
            overlay_phase_open <= 1'b0;
            done_bank <= 1'b0;
            done_y <= '0;
            sx <= '0; wx <= '0; wy <= '0;
            bank <= 1'b0; layer <= 1'b1;
            latched_y <= '0;
            lx0 <= '0; ly0 <= '0;
            attr <= '0; code <= '0; decoded_row <= '0;
        end else begin
            line_done <= 1'b0;
            case (state)
                IDLE: if (line_start) begin
                    overlay_phase_open <= 1'b0;
                    bank <= write_bank;
                    latched_y <= line_y;
                    // Freeze both scroll coordinates for this render pass.
                    lx0 <= layer0_x;
                    ly0 <= layer0_y;
                    layer <= 1'b1;
                    sx <= '0;
                    wx <= layer1_x;
                    wy <= line_y + layer1_y;
                    state <= SCAN_ATTR;
                end
                SCAN_ATTR: begin
                    // Registered RAM output available next cycle.
                    state <= SCAN_CODE;
                end
                SCAN_CODE: begin
                    attr <= scan_data[7:0];
                    state <= CAPTURE_CODE;
                end
                CAPTURE_CODE: begin
                    // 2MiB / 128 bytes = 16,384 tiles; wrap to available ROM.
                    code <= scan_data[13:0];
                    state <= REQUEST_ROW;
                end
                REQUEST_ROW: if (gfx_ready) begin
                    if (gfx_rsp_valid) begin
                        decoded_row <= gfx_pixels;
                        state <= EMIT;
                    end else begin
                        state <= WAIT_ROW;
                    end
                end
                WAIT_ROW: if (gfx_rsp_valid) begin
                    decoded_row <= gfx_pixels;
                    state <= EMIT;
                end
                EMIT: begin
                    // A row stays local for up to 16 adjacent screen pixels.
                    // Partial left/right tile spans and modulo wrap occur
                    // naturally; no extra graphics fetch per pixel.
                    if (sx == 9'd319 || (emit_pair && sx==9'd318)) begin
                        if (layer) begin
                            sx <= '0;
                            wx <= lx0;
                            wy <= latched_y+ly0;
                            layer <= 1'b0;
                            state <= SCAN_ATTR;
                        end else begin
                            line_done <= 1'b1;
                            overlay_phase_open <= ENABLE_OVERLAY_WRITE;
                            done_bank <= bank;
                            done_y <= latched_y;
                            state <= IDLE;
                        end
                    end else begin
                        sx <= sx+advance_pixels;
                        wx <= wx+advance_pixels;
                        if (wx[3:0]==4'd15 || (emit_pair && wx[3:0]==4'd14))
                            state <= SCAN_ATTR;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
