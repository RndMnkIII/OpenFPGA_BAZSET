package othunder_sprite_pkg;
    localparam int H_VISIBLE = 320;
    localparam int V_VISIBLE = 240;
    localparam int V_FIRST = 16;
    localparam int Y_OFFS = 3;
    localparam int SPR_WORDS = 768;
    localparam int CHUNKS_PER_SPRITE = 32;
    localparam int CHUNKS_X = 4;
    localparam int CHUNKS_Y = 8;
    localparam logic [15:0] MAP_INVALID = 16'hffff;

    typedef struct packed {
        logic [6:0] zoomy;
        logic [8:0] ypos;
        logic pri;
        logic flipx;
        logic [8:0] xpos;
        logic [7:0] color;
        logic [6:0] zoomx;
        logic flipy;
        logic [12:0] tilenum;
    } spr_entry_t;

    function automatic spr_entry_t decode_entry(input logic [15:0] w0,
                                                  input logic [15:0] w1,
                                                  input logic [15:0] w2,
                                                  input logic [15:0] w3);
        spr_entry_t e;
        e.zoomy=w0[15:9]; e.ypos=w0[8:0];
        e.pri=w1[15]; e.flipx=w1[14]; e.xpos=w1[8:0];
        e.color=w2[15:8]; e.zoomx=w2[6:0];
        e.flipy=w3[15]; e.tilenum=w3[12:0];
        return e;
    endfunction

    function automatic logic signed [9:0] to_signed9(input logic [8:0] v);
        logic signed [9:0] t;
        t = $signed({1'b0, v});
        if (v > 9'h140) return t - 10'sd512;
        return t;
    endfunction

    function automatic logic [7:0] zoom_size(input logic [6:0] z);
        return {1'b0, z} + 8'd1;
    endfunction
endpackage
