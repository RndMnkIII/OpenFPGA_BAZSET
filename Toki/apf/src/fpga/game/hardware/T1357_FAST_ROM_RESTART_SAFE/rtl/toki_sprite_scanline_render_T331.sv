// T294 original 1989 TAD World MAME sprite descriptor parity.
 // Replaces wrong legacy word0[9] vertical-flip interpretation; source
 // isolated from running T264/T284/T292 fitters.
// Copyright (c) 2026 BAZSET. Independently authored Toki World sprite
// scanline pixel rasterizer. New RTL; no Jotego, JTFRAME or derived source.
// Source-only no-stall ROM contract: external 16-bit ROM word must respond
// combinationally to sprite_rom_byte_addr. SDRAM cache is a FUTURE milestone.
// OAM records arrive sorted high-to-low from toki_sprite_row_list; the later
// (lower index) visible pen overwrites previous linebuffer pixels. Pen F skips.
// Source 60MHz clock budget: 256 clear + up to 64*16 draw clocks + overhead
// under a 1,340-clock HBlank. Timing/BRAM and real PCB parity remain unverified.
module toki_sprite_scanline_render_T331 #(
    parameter integer USE_ROW_CACHE=0,
    parameter integer WIDE_DRAW=0,
    parameter integer SPRITE_SWAP_PLANE_PAIRS=0,
    parameter integer SPRITE_REVERSE_NIBBLE_BITS=0
) (
    input  wire        clk_sys,reset,
    input  wire        start,
    input  wire [8:0]  target_line,
    input  wire        screen_flip,
    input  wire        row_ready,
    input  wire [8:0]  row_line,
    input  wire [8:0]  row_count,
    output reg  [8:0]  row_read_index,
    output wire [8:0]  row_read_line,
    input  wire        row_read_valid,
    input  wire [15:0] row_word0,row_word1,row_word2,row_word3,
    output wire [19:0] sprite_rom_byte_addr,
    input  wire [15:0] sprite_rom_word,
    // Optional prefilled four-word sprite row cache. In cached mode,
    // these inputs replace the direct zero-wait ROM pen lookup.
    output wire [7:0]  cache_slot,
    output wire [7:0] cache_ahead_slot,
    output wire [3:0]  cache_local_x,
    input  wire        cache_pixel_valid,
    input  wire [3:0]  cache_pixel_pen,
    input wire [15:0] cache_group_pens,
    input  wire [8:0]  display_line,
    input  wire [7:0]  display_x,
    output wire        sprite_present,
    output wire [3:0]  sprite_pen,sprite_bank,
    output wire        busy,
    output reg         done,
    output reg         rejected_start,
    output reg  [11:0] render_cycles,
    output reg  [8:0]  sprites_processed,
    output reg  [12:0] opaque_writes,
    output wire [15:0] dropped_during_clear
);
    localparam [2:0] ST_IDLE=3'd0,ST_CLEAR=3'd1,
                     ST_DRAW=3'd2,ST_PUBLISH=3'd3;
    reg [2:0] state;
    reg [8:0] target_latched;
    reg [8:0] count_latched;
    reg [3:0] pixel_lane;
    assign busy=(state!=ST_IDLE);
    assign row_read_line=target_latched;
    wire launch=(state==ST_IDLE) && start && row_ready && row_line==target_line;

    wire signed [9:0] sx,sy;
    wire descriptor_valid;
    wire [12:0] tile_index;
    wire [3:0] bank;
    wire fx,fy;
    toki_sprite_attributes_T277 attr (
        .w0(row_word0),.w1(row_word1),.w2(row_word2),.w3(row_word3),
        .screen_flip(screen_flip),.valid(descriptor_valid),
        .tile_index(tile_index),.palette_bank(bank),.sprite_x(sx),
        .sprite_y(sy),.flip_x(fx),.flip_y(fy)
    );
    // Signed clipping is essential: X=-1 must not reappear at screen X=255.
    wire signed [10:0] real_x=$signed({sx[9],sx})+
                             $signed({7'b0,pixel_lane});
    wire x_visible=(real_x>=11'sd0) && (real_x<11'sd256);
    wire rom_pixel_valid;
    wire [3:0] rom_pen,rom_bank;
    toki_sprite_pixel_lookup_T294 #(
        .SWAP_PLANE_PAIRS(SPRITE_SWAP_PLANE_PAIRS),
        .REVERSE_NIBBLE_BITS(SPRITE_REVERSE_NIBBLE_BITS)
    ) pixel_decode (
        .word0(row_word0),.word1(row_word1),
        .word2(row_word2),.word3(row_word3),
        .scan_x(real_x[7:0]),.scan_y(target_latched[7:0]),
        .screen_flip(screen_flip),
        .sprite_rom_byte_addr(sprite_rom_byte_addr),
        .sprite_rom_word(sprite_rom_word),
        .sprite_valid(rom_pixel_valid),.sprite_pen(rom_pen),
        .sprite_bank(rom_bank)
    );
    assign cache_slot=row_read_index[7:0];
    // Read next descriptor at the edge that retires the last group.
    // All four source words arrive together, so next descriptor flip
    // need not be known before that edge.
    assign cache_ahead_slot=(state==ST_DRAW && pixel_lane==((WIDE_DRAW!=0)?4'd12:4'd15)
      && ({1'b0,row_read_index}+10'd1)<{1'b0,count_latched}) ? cache_slot+8'd1 : cache_slot;
    assign cache_local_x=fx ? (4'd15-pixel_lane) : pixel_lane;
    wire decoded_valid=(USE_ROW_CACHE!=0)?cache_pixel_valid:rom_pixel_valid;
    wire [3:0] decoded_pen=(USE_ROW_CACHE!=0)?cache_pixel_pen:rom_pen;
    wire [3:0] decoded_bank=(USE_ROW_CACHE!=0)?bank:rom_bank;
    wire put_pixel=(state==ST_DRAW)&&row_read_valid&&x_visible
                  &&decoded_valid&&(decoded_pen!=4'hf);
    // T880 V3-140: physically register the SPRITE WRITE COMMAND,
    // shortening the actual failing Quartus slow-corner path
    // row_read_index -> MLAB valid_a/b[x]. The pen/address/bank
    // travel with the valid bit; never shift only one signal.
    // ST_DRAW last pen registers on the transition into PUBLISH;
    // that pen commits at the ST_PUBLISH clock edge, concurrently
    // with ready_a/b flip-flop becoming asserted. The line is only
    // displayed after that edge, so no pen is lost or shifted.
    reg put_pixel_q=0;
    reg [7:0] real_x_q=0;
    reg [3:0] pen_q=0,bank_q=0;
    always @(posedge clk_sys)begin
      if(reset)put_pixel_q<=0;
      else put_pixel_q<=put_pixel;
      real_x_q<=real_x[7:0];
      pen_q<=decoded_pen;
      bank_q<=decoded_bank;
    end
    wire [3:0] group_valid;
    wire [15:0] group_pens;
    genvar k;
    generate
    for(k=0;k<4;k=k+1)begin : group_decode
      wire signed [10:0] xx=real_x+11'(k);
      assign group_pens[4*k+:4]=fx?cache_group_pens[4*(3-k)+:4]:cache_group_pens[4*k+:4];
      assign group_valid[k]=(state==ST_DRAW)&&row_read_valid&&cache_pixel_valid&&xx>=0&&xx<256&&group_pens[4*k+:4]!=4'hf;
    end
    endgenerate
    reg [3:0] group_valid_q=0;
    reg [15:0] group_pens_q;
    always @(posedge clk_sys)begin
      if(reset)group_valid_q<=0;else group_valid_q<=group_valid;
      group_pens_q<=group_pens;
    end
    wire clear_done;
    wire clearing;
    wire line_ready;
    wire [8:0] completed_line;
    toki_sprite_linebuffer_T330 #(.WIDE_DRAW(WIDE_DRAW)) pixels (
        .clk_sys(clk_sys),.reset(reset),
        .begin_fill(launch),.fill_line(target_line),
        .clear_done(clear_done),.clearing(clearing),
        .write_pixel(put_pixel_q),.write_x(real_x_q),
        .write_pen(pen_q),.write_bank(bank_q),
        .group_write_valid(group_valid_q),.group_write_x(real_x_q),.group_write_pens(group_pens_q),.group_write_bank(bank_q),
        .complete_fill(state==ST_PUBLISH),
        .line_ready(line_ready),.completed_line(completed_line),
        .display_line(display_line),.read_x(display_x),
        .sprite_present(sprite_present),
        .sprite_pixel(sprite_pen),.sprite_bank(sprite_bank),
        .dropped_during_clear(dropped_during_clear)
    );
    always @(posedge clk_sys) begin
        if(reset)begin
            state<=ST_IDLE;
            target_latched<=9'd0;
            count_latched<=9'd0;
            row_read_index<=9'd0;
            pixel_lane<=4'd0;
            done<=1'b0;
            rejected_start<=1'b0;
            render_cycles<=12'd0;
            sprites_processed<=8'd0;
            opaque_writes<=11'd0;
        end else begin
            done<=1'b0;
            if(start && !launch) rejected_start<=1'b1;
            if(state!=ST_IDLE)render_cycles<=render_cycles+12'd1;
            if(WIDE_DRAW!=0)opaque_writes<=opaque_writes+13'(group_valid[0])+13'(group_valid[1])+13'(group_valid[2])+13'(group_valid[3]);
            else if(put_pixel)opaque_writes<=opaque_writes+13'd1;
            case(state)
                ST_IDLE: if(launch)begin
                    target_latched<=target_line;
                    count_latched<=row_count;
                    row_read_index<=9'd0;
                    pixel_lane<=4'd0;
                    render_cycles<=12'd1;
                    sprites_processed<=8'd0;
                    opaque_writes<=11'd0;
                    rejected_start<=1'b0;
                    state<=ST_CLEAR;
                end
                ST_CLEAR: if(clear_done)begin
                    if(count_latched!=0)state<=ST_DRAW;
                    else state<=ST_PUBLISH;
                end
                ST_DRAW:begin
                    if(pixel_lane==((WIDE_DRAW!=0)?4'd12:4'd15))begin
                        sprites_processed<=sprites_processed+8'd1;
                        pixel_lane<=4'd0;
                        if(({1'b0,row_read_index}+10'd1)<{1'b0,count_latched})
                            row_read_index<=row_read_index+9'd1;
                        else state<=ST_PUBLISH;
                    end else pixel_lane<=pixel_lane+((WIDE_DRAW!=0)?4'd4:4'd1);
                end
                ST_PUBLISH:begin
                    state<=ST_IDLE;
                    done<=1'b1;
                end
                default:state<=ST_IDLE;
            endcase
        end
    end
endmodule
