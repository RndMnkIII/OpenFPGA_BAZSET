/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    M2c: render ONE line of ONE of the four 64x64 tilemaps (16x16 tiles) into the
    shared 17-bit index line buffer. Faithful to MAME cps3.cpp
    draw_tilemapsprite_line (1007-1056) at scale 1:1 (tilemaps never zoom).

    The display-list walker (jtcps3_rbwalk, M2d) calls this once per "draw tilemap
    N" command line, passing that tilemap's 3 registers and the renderbuffer line.

    Data layout (verified against MAME + our char-DMA):
      - map:   spriteram word = mapbase + (tileline&63)*64 + ((x+scrollx/16)&63)^xflipmask
               dat: tileno=[31:17] xflip=[12] yflip=[11] alpha=[10] bpp=[9] colour=[8:0]
      - tiles: char RAM byte(pixel x,y of tile T) = T*256 + y*16 + x  (NATURAL: our
               char-DMA writes without MAME's ^3 physical swizzle). Big-endian byte:
               x%4==0 -> [31:24] .. x%4==3 -> [7:0]. 4 pixels per 32-bit word.
      - index = palbase | c, palbase = (bpp?64:256)*colour, write if c!=0 (PEN_INDEX).

    Alpha is an index-domain read/modify/write in the renderbuffer, matching
    MAME's CPS3_TRANSPARENCY_PEN_INDEX_BLEND.  This block emits the OR mask
    instead of an opaque palette index when dat[10] is set.

    La fila del siguiente tile se adelanta mientras EMIT consume la actual, pero
    sólo cuando su descriptor ya reside en map_line_q. La petición queda
    registrada, etiquetada y sostenida hasta ok; no es el antiguo solape sin
    buffer que perdía respuestas bajo latencia.
*/

module jtcps3_tilemap #(
    parameter [26:0] SPR_BASE  = 27'h010_0000,  // spriteram (map) in SDRAM
    parameter [26:0] CRAM_BASE = 27'h700_0000   // char RAM (tiles) in SDRAM
)(
    input             rst,
    input             clk,

    input      [31:0] reg0,       // [31:16]=scrollx [15:0]=scrolly
    input      [31:0] reg1,       // [15]=enable [14]=linescroll [11]=gflipx [10]=gflipy
    input      [31:0] reg2,       // [22:16]=mapbase(<<10 words)  [30:24]=linebase

    input             start,      // 1-clk pulse: render `line` of this tilemap
    input             abort,      // force back to IDLE (drop reads)
    input      [ 9:0] line,       // renderbuffer line to draw (0..223)
    input      [ 9:0] clipw,      // scaled renderbuffer width (384..768)
    output reg        done,

    // Wide ports: four map entries or one complete 16-pixel row per access.
    output reg [26:4] map_addr,
    output reg        map_rd,
    input     [127:0] map_data,
    input             map_ok,

    output reg [26:4] tile_addr,
    output reg        tile_rd,
    input     [127:0] tile_data,
    input             tile_ok,
    output            tile_wait,

    // line-buffer write (index + valid), x in 0..767
    output reg [ 9:0] lb_x,
    output reg        lb_we,
    output reg [16:0] lb_index,
    output reg        lb_alpha,
    output reg [ 9:0] lb_x2,
    output reg        lb_we2,
    output reg [16:0] lb_index2,
    output reg        lb_alpha2,
    input             lb_ready,
    output reg [31:0] dbg_map,     // map word of column 0 (probe)
    output reg [31:0] dbg_trow     // first tile row word (probe)
);

// -------- register decode
wire        enable  = reg1[15];
wire [15:0] scrollx = reg0[31:16];
wire [15:0] scrolly = reg0[15:0] + 16'd4;      // MAME: scrolly += 4
wire        linescroll = reg1[14];
wire        gflipx  = reg1[11];
wire        gflipy  = reg1[10];
wire [16:0] mapbase = { reg2[22:16], 10'd0 };  // ((reg2>>16)&0x7f)<<10 word offset
wire [16:0] linebase= { reg2[30:24], 10'd0 };  // ((reg2>>24)&0x7f)<<10 word offset
wire [ 5:0] xfmask  = gflipx ? 6'd63 : 6'd0;

// -------- per-line geometry (latched at start)
reg  [ 9:0] ln;            // (line+scrolly)&0x3ff (y-flipped)
reg  [15:0] scrollx_l;     // reg scroll plus optional per-line offset
wire [ 5:0] tileline = ln[9:4] + 6'd1;  // (ln/16)+1  (combinational from stable ln)
wire [ 3:0] subline  = ln[3:0];         // ln%16
reg  [ 5:0] col;           // tile column, including one scroll-margin column
reg  signed [11:0] xbase;  // screen x of this tile's pixel 0 = col*16 - scrollx%16

// -------- map entry (latched)
reg  [14:0] tileno;
reg         txf, tyf;
reg  [ 8:0] pal;
reg         bpp, alpha;
reg  [16:0] palbase;
reg  [ 3:0] srow;          // source tile row (0..15), y-flipped

// -------- wide map/row fetch
reg  [ 1:0] map_sel;
reg [127:0] map_line_q;
reg  [26:4] map_line_addr;
reg         map_line_valid;
reg [127:0] rowpx;
reg  [ 3:0] psel;
reg  [26:4] tile_pf_addr;
reg [127:0] tile_pf_data;
reg         tile_pf_pending, tile_pf_valid;

localparam [3:0] IDLE=0, GEO=1, MAPa=2, MAPb=3, DEC=4, TROWa=5, TROWb=6, EMIT=7, NEXTC=8, FIN=9,
                 LSa=10, LSb=11;
reg [3:0] st;
assign tile_wait = (st==TROWa || st==TROWb) && tile_rd && !tile_ok;

// MAME: x < (clip.right/16)+2. With clip.left=0 and clip.right=clipw-1,
// the last inclusive column is ceil(clipw/16). This is 24 at width 384,
// 30 at 480 and 48 at 768.
wire [5:0] lastcol = (clipw + 10'd15) >> 4;

// map word for the current column (word index into spriteram)
wire [ 5:0] cellx    = ((col + scrollx_l[15:4]) & 6'd63) ^ xfmask;
wire [16:0] map_woff = mapbase + { 4'd0, tileline, 6'd0 } + { 11'd0, cellx };
wire [16:0] line_woff = linebase + { 7'd0, ((ln + 10'd16) & 10'h3ff) };
wire [26:4] cur_map_addr = (SPR_BASE[26:2] + {8'd0,map_woff}) >> 2;
//                     = mapbase + (tileline&63)*64 + cellx
wire [ 5:0] next_col = col + 6'd1;
wire [ 5:0] next_cellx = ((next_col + scrollx_l[15:4]) & 6'd63) ^ xfmask;
wire [16:0] next_map_woff = mapbase + { 4'd0, tileline, 6'd0 }
                          + { 11'd0, next_cellx };
wire [26:4] next_map_addr = (SPR_BASE[26:2] + {8'd0,next_map_woff}) >> 2;

// pixel fuente (con x-flip): sx = txf ? 15-px : px
wire [ 3:0] sx  = txf ? ~psel : psel;
wire [ 7:0] cpx = rowpx[{4'hf-sx,3'd0} +: 8];
wire [16:0] idx = palbase | { 9'd0, cpx };
wire [16:0] alpha_mask = bpp ? {cpx[3:0],13'd0}
                              : {pal[0],cpx[0],15'd0};
wire signed [11:0] sxpix = xbase + $signed({ 8'd0, psel });
wire [ 3:0] psel2 = psel + 4'd1;
wire [ 3:0] sx2  = txf ? ~psel2 : psel2;
wire [ 7:0] cpx2 = rowpx[{4'hf-sx2,3'd0} +: 8];
wire [16:0] idx2 = palbase | { 9'd0, cpx2 };
wire [16:0] alpha_mask2 = bpp ? {cpx2[3:0],13'd0}
                               : {pal[0],cpx2[0],15'd0};
wire signed [11:0] sxpix2 = xbase + $signed({ 8'd0, psel2 });

wire [31:0] map_raw =
    map_sel==2'd0 ? map_data[ 31:  0] :
    map_sel==2'd1 ? map_data[ 63: 32] :
    map_sel==2'd2 ? map_data[ 95: 64] : map_data[127:96];
wire [31:0] map_word = {map_raw[15:0],map_raw[31:16]};
wire [31:0] map_hit_raw =
    map_woff[1:0]==2'd0 ? map_line_q[ 31:  0] :
    map_woff[1:0]==2'd1 ? map_line_q[ 63: 32] :
    map_woff[1:0]==2'd2 ? map_line_q[ 95: 64] : map_line_q[127:96];
wire [31:0] map_hit_word = {map_hit_raw[15:0],map_hit_raw[31:16]};
wire [31:0] next_map_hit_raw =
    next_map_woff[1:0]==2'd0 ? map_line_q[ 31:  0] :
    next_map_woff[1:0]==2'd1 ? map_line_q[ 63: 32] :
    next_map_woff[1:0]==2'd2 ? map_line_q[ 95: 64] : map_line_q[127:96];
wire [31:0] next_map_word = {next_map_hit_raw[15:0],
                             next_map_hit_raw[31:16]};
wire [ 3:0] next_srow = next_map_word[11] ? ~subline : subline;
wire [26:4] cur_tile_addr = CRAM_BASE[26:4] + { 4'd0, tileno, srow };
wire [26:4] next_tile_addr = CRAM_BASE[26:4]
                           + { 4'd0, next_map_word[31:17], next_srow };
wire [127:0] tile_row = {
    tile_data[ 15:  0], tile_data[ 31: 16],
    tile_data[ 47: 32], tile_data[ 63: 48],
    tile_data[ 79: 64], tile_data[ 95: 80],
    tile_data[111: 96], tile_data[127:112]
};

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        st<=IDLE; done<=0; map_rd<=0; tile_rd<=0; lb_we<=0; lb_we2<=0;
        lb_alpha<=0; lb_alpha2<=0;
        map_line_valid<=0;
        tile_pf_addr<=0; tile_pf_data<=0;
        tile_pf_pending<=0; tile_pf_valid<=0;
    end else begin
        // NOTE: map_rd/tile_rd are HELD until ok (deasserted explicitly in the
        // response state), matching the SDRAM slot contract used by jtcps3_dma_char.
        // Registered valid/data obey a conventional ready/valid contract.
        // Hold the complete pair while the renderbuffer commits an alpha RMW.
        if( lb_ready ) begin
            lb_we<=0;
            lb_we2<=0;
        end
        done<=0;
        // A speculative response may arrive while map decode or pixel output is
        // progressing. Keep it tagged until the predicted column reaches TROWa.
        if( tile_pf_pending && tile_ok && st!=TROWa && st!=TROWb ) begin
            tile_rd         <= 0;
            tile_pf_data    <= tile_row;
            tile_pf_pending <= 0;
            tile_pf_valid   <= 1;
        end
        if( abort ) begin
            st<=IDLE; map_rd<=0; tile_rd<=0;
            tile_pf_pending<=0; tile_pf_valid<=0;
            lb_we<=0; lb_we2<=0;
        end else
        case( st )
        IDLE: if( start ) begin
                tile_pf_pending <= 0;
                tile_pf_valid   <= 0;
                if( !enable ) begin done<=1; st<=IDLE; end
                else st<=GEO;
            end
        GEO: begin
                // line = (drawline+scrolly)&0x3ff ; if gflipy line ^= 0x3ff
                ln  <= gflipy ? (~((line+scrolly[9:0])&10'h3ff))&10'h3ff
                              :  ((line+scrolly[9:0])&10'h3ff);
                scrollx_l <= scrollx;
                col <= 6'd0;
                map_line_valid <= 0;
                st  <= linescroll ? LSa : MAPa;
            end
        // MAME: scrollx += (spriteram[linebase+((line+16)&0x3ff)]>>16)&0x3ff.
        // Use the same wide map lane and halfword swap as normal map entries.
        LSa: begin
                map_addr <= (SPR_BASE[26:2] + line_woff) >> 2;
                map_sel  <= line_woff[1:0];
                map_rd   <= 1;
                st       <= LSb;
            end
        LSb: if( map_ok ) begin
                map_rd   <= 0;
                scrollx_l<= scrollx + {6'd0,map_word[25:16]};
                st       <= MAPa;
            end
        MAPa: begin
                xbase    <= $signed({ 1'b0, col, 4'd0 }) - $signed({ 8'd0, scrollx_l[3:0] }); // col*16 - scrollx%16
                map_sel  <= map_woff[1:0];
                if( map_line_valid && map_line_addr==cur_map_addr ) begin
                    tileno <= map_hit_word[31:17];
                    txf    <= map_hit_word[12] ^ xfmask[0];
                    tyf    <= map_hit_word[11];
                    pal    <= map_hit_word[8:0];
                    bpp    <= map_hit_word[9];
                    alpha  <= map_hit_word[10];
                    palbase<= map_hit_word[9] ?
                              {2'd0,map_hit_word[8:0],6'd0} :
                              {     map_hit_word[8:0],8'd0};
                    st     <= DEC;
                end else begin
                    map_addr <= cur_map_addr;
                    map_rd   <= 1;
                    st       <= MAPb;
                end
            end
        MAPb: if( map_ok ) begin
                map_rd <= 0;
                map_line_q <= map_data;
                map_line_addr <= map_addr;
                map_line_valid <= 1;
                if( map_word != 32'd0 ) dbg_map <= map_word;
                tileno <= map_word[31:17];
                txf    <= map_word[12] ^ xfmask[0];
                tyf    <= map_word[11];
                pal    <= map_word[8:0];
                bpp    <= map_word[9];
                alpha  <= map_word[10];
                palbase<= map_word[9] ? { 2'd0, map_word[8:0], 6'd0 } :
                                        {       map_word[8:0], 8'd0 };
                st     <= DEC;
            end
        DEC: begin
                srow <= tyf ? ~subline : subline;  // 15-subline when y-flipped
                st   <= TROWa;
            end
        // One 128-bit transaction fetches all 16 pixels of the source row.
        TROWa: begin
                if( tile_pf_valid && tile_pf_addr==cur_tile_addr ) begin
                    rowpx        <= tile_pf_data;
                    psel         <= 4'd0;
                    tile_pf_valid<= 0;
                    if( tile_pf_data != 128'd0 )
                        dbg_trow <= tile_pf_data[127:96];
                    st <= (tile_pf_data==128'd0) ? NEXTC : EMIT;
                end else if( tile_pf_pending ) begin
                    // The prediction normally belongs to this column. If it
                    // does not, let that held transaction finish and discard
                    // it before launching the exact demand request.
                    if( tile_ok ) begin
                        tile_rd         <= 0;
                        tile_pf_pending <= 0;
                        if( tile_pf_addr==cur_tile_addr ) begin
                            rowpx <= tile_row;
                            psel  <= 4'd0;
                            if( tile_row != 128'd0 )
                                dbg_trow <= tile_row[127:96];
                            st <= (tile_row==128'd0) ? NEXTC : EMIT;
                        end else begin
                            tile_pf_data  <= tile_row;
                            tile_pf_valid <= 1;
                        end
                    end else if( tile_pf_addr==cur_tile_addr ) st<=TROWb;
                end else begin
                    if( tile_pf_valid ) tile_pf_valid<=0;
                    tile_addr <= cur_tile_addr;
                    tile_rd   <= 1;
                    st        <= TROWb;
                end
            end
        TROWb: if( tile_ok ) begin
                tile_rd <= 0;
                tile_pf_pending <= 0;
                tile_pf_valid   <= 0;
                rowpx   <= tile_row;
                psel    <= 4'd0;
                if( tile_row != 128'd0 ) dbg_trow <= tile_row[127:96];
                st <= (tile_row==128'd0) ? NEXTC : EMIT;
            end
        EMIT: if( lb_ready ) begin
                // Three out of every four adjacent descriptors are already in
                // the current 128-bit map line. Start their Character-RAM row
                // while the eight two-pixel writes below consume rowpx.
                if( psel==4'd0 && col<lastcol &&
                    map_line_valid && map_line_addr==next_map_addr &&
                    !tile_pf_pending && !tile_pf_valid && !tile_rd ) begin
                    tile_pf_addr    <= next_tile_addr;
                    tile_addr       <= next_tile_addr;
                    tile_rd         <= 1;
                    tile_pf_pending <= 1;
                end
                if( cpx!=8'd0 && sxpix>=12'sd0 &&
                    sxpix < $signed({2'b00,clipw}) ) begin
                    lb_x     <= sxpix[9:0];
                    lb_index <= alpha ? alpha_mask : idx;
                    lb_alpha <= alpha;
                    lb_we    <= 1;
                end
                // Adjacent pixels always target opposite parity banks in the
                // render buffer, so both physical write ports can be used.
                if( cpx2!=8'd0 && sxpix2>=12'sd0 &&
                    sxpix2 < $signed({2'b00,clipw}) ) begin
                    lb_x2     <= sxpix2[9:0];
                    lb_index2 <= alpha ? alpha_mask2 : idx2;
                    lb_alpha2 <= alpha;
                    lb_we2    <= 1;
                end
                if( psel>=4'd14 ) st<=NEXTC; else psel<=psel+4'd2;
            end
        NEXTC: begin
                if( col==lastcol ) st<=FIN;
                else begin col<=col+6'd1; st<=MAPa; end
            end
        FIN: begin done<=1; st<=IDLE; end
        default: st<=IDLE;
        endcase
    end
end

endmodule
