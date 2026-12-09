/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    M2: Palette DMA (GFX colours -> palette RAM, with per-channel fade).
    Ref: MAME cps3.cpp palettedma_w (1797), set_mame_colours + get_fade (939-972).

    Reads 16-bit BGR555 colours from GFX (user5) and writes the FADED colour to
    the palette RAM. The video reads that colour and expands to RGB.
    Colour bits: r=[4:0] g=[9:5] b=[14:10] blend=[15].
    Fade: R=(fade>>24)&0x7f, G=(fade>>16)&0x7f, B=fade&0x7f (bit6 enable, bit5
    invert, bits4-0 value). get_fade is a no-op when the channel enable is 0, so
    it is always applied.
*/

module jtcps3_dma_pal #(
    parameter [26:0] GFX_BASE = 27'h200_0000
)(
    input             rst,
    input             clk,

    input             go,
    input      [25:0] src,     // MAME m_paldma_source is u32 (>=0x200000); must be wide
    input      [16:0] dest,
    input      [16:0] len,
    input      [31:0] fade,
    output reg        busy,

    output reg [26:2] sdram_addr,
    output reg        sdram_rd,
    input      [31:0] sdram_data,
    // Normalized 16-byte cache line containing sdram_data.  Word +0 is
    // [127:96], word +3 is [31:0], matching jtcps3_dma_char.
    input      [127:0] sdram_line_data,
    input             sdram_ok,

    output reg [16:0] pal_addr,
    output reg        pal_we,
    output reg [15:0] pal_din,
    // Palette RAM accepted the level-held write request. CPU colour-RAM
    // accesses may temporarily deassert this without losing a DMA colour.
    input              pal_ready
);

function [4:0] get_fade(input [4:0] c, input [6:0] f);
    reg [9:0] m;
    begin
        if( f[6] ) begin
            if( f[5] ) begin
                m = {5'd0,(c^5'h1f)} * {5'd0,(~f[4:0])};
                get_fade = m[9:5] ^ 5'h1f;
            end else begin
                m = {5'd0,c} * {5'd0,f[4:0]};
                get_fade = m[9:5];
            end
        end else get_fade = c;
    end
endfunction

function [31:0] pickline(input [127:0] q, input [1:0] sel);
    pickline = sel==2'd0 ? q[127:96] : sel==2'd1 ? q[95:64] :
               sel==2'd2 ? q[ 63:32] : q[31:0];
endfunction

// CPS3 palette words use the same ^1 halfword/byte ordering as the established
// scalar path below.  Keeping this conversion in one function makes cache hits
// and newly acknowledged lines bit-identical.
function [15:0] pickraw(input [31:0] w, input half);
    pickraw = half ? { w[23:16], w[31:24] }
                   : { w[ 7: 0], w[15: 8] };
endfunction

// realsource = (source<<1) - 0x400000, a byte offset into the GFX (user5) region
wire [26:0] rs = {src,1'b0} - 27'h400000;

localparam [2:0] IDLE=0, RDa=1, RDb=2, WR=3, DONE=4;
reg  [ 2:0] st;
reg  [16:0] cnt, rem;
reg  [26:0] wa;
reg  [15:0] raw;
reg [127:0] line_data;
reg  [22:0] line_addr;
reg         line_valid;
wire [31:0] cached_word = pickline(line_data,wa[3:2]);
wire [31:0] refill_word = pickline(sdram_line_data,wa[3:2]);

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        st<=IDLE; busy<=0; sdram_rd<=0; pal_we<=0; line_valid<=0;
    end
    else begin
        sdram_rd<=0;
        case(st)
        IDLE: if( go && len!=17'd0 ) begin
                pal_we<=0;
                busy<=1; cnt<=dest; rem<=len; wa<=rs; st<=RDa;
              end else begin busy<=0; pal_we<=0; end
        RDa:  begin
                pal_we<=0;
                // The VDMA cache always returns 128 bits.  Consume all eight
                // palette colours locally instead of issuing eight identical
                // line transactions; this is the FPGA-parallel equivalent of
                // MAME's synchronous software loop.
                if( line_valid && line_addr==wa[26:4] ) begin
                    raw<=pickraw(cached_word,wa[1]);
                    st<=WR;
                end else begin
                    sdram_addr<=GFX_BASE[26:2]+wa[26:2];
                    sdram_rd<=1;
                    st<=RDb;
                end
              end
        RDb:  begin
                pal_we<=0;
                sdram_rd<=1;   // MANTENER rd hasta ok (protocolo SDRAM; el árbitro del
                               // lane compartido tiene latencia y perdía un pulso de 1 ciclo)
                if(sdram_ok) begin
                    sdram_rd<=0;
                    line_data<=sdram_line_data;
                    line_addr<=wa[26:4];
                    line_valid<=1;
                    raw<=pickraw(refill_word,wa[1]);
                    st<=WR;
                end
              end
        WR:   begin
                if( !pal_we ) begin
                    pal_addr <= cnt ^ 17'd1;
                    pal_din  <= { raw[15],
                                  get_fade(raw[14:10], fade[ 6: 0]),    // b
                                  get_fade(raw[ 9: 5], fade[22:16]),    // g
                                  get_fade(raw[ 4: 0], fade[30:24]) };  // r
                    pal_we <= 1;
                end else if( pal_ready ) begin
                    pal_we<=0;
                    cnt<=cnt+17'd1; rem<=rem-17'd1; wa<=wa+27'd2;
                    st <= (rem==17'd1) ? DONE : RDa;
                end
              end
        DONE: begin busy<=0; pal_we<=0; st<=IDLE; end
        default: st<=IDLE;
        endcase
    end
end

endmodule
