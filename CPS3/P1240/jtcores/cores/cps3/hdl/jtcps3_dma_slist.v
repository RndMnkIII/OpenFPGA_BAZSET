/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    Sprite display-list SNAPSHOT (MAME spritedma_w): on the 8/9-pattern trigger,
    copy the main list plus every referenced sublist from live spriteram into
    one bank of the coherent BRAM snapshot.  Main records grow upward from word
    zero while referenced sublists are packed downward from word 0x1000.  This
    uses the otherwise empty gap after the real end of the main list; their
    starts are rewritten accordingly.

    Main record w0: [31] end  [24:16] length  [14:0] sublist offset<<2 (words)
    Sublist at word offset (w0&0x7fff)<<2, length*4 words.
*/

module jtcps3_dma_slist #(
    parameter [26:0] SPR_BASE  = 27'h010_0000,
    parameter [26:0] SNAP_BASE = 27'h680_0000
)(
    input             rst,
    input             clk,
    input             go,          // 1-clk pulse (9->8 write to PPU reg 0x80)
    input             bank,        // inactive 4096-word snapshot bank
    // Four {enable,linebase[6:0]} descriptors. Enabled line-scroll tables are
    // sealed into the same private generation as the display list.
    input      [31:0] lscroll_cfg,
    output reg        busy,
    output reg        overflow,

    // read port (live spriteram)
    output reg [26:4] rd_addr,
    output reg        rd,
    input      [127:0] rd_data,
    input             rd_ok,

    // write port (BRAM snapshot: main list grows up, sublist arena grows down)
    output reg [12:0] wr_addr,
    output reg        wr,
    output reg [31:0] wr_din,

    // Four packed 10-bit line-scroll entries per 128-bit source read.
    // Address is {snapshot bank,tilemap number,entry group[7:0]}.
    output reg [10:0] ls_wr_addr,
    output reg        ls_wr,
    output reg [39:0] ls_wr_data
);

reg [127:0] buf_q;
reg [ 8:0] mrec;          // main record 0..511
reg [ 1:0] widx;          // word within record
reg [31:0] w0;
reg [16:0] soff;          // sublist word offset ((w0&0x7fff)<<2)
reg [10:0] scnt, slen;    // sublist word counter / length*4
reg [12:0] arena;         // exclusive top of free space, initially word 0x1000
reg [11:0] dst;           // current packed sublist destination word
reg [31:0] ls_cfg;
reg [ 1:0] ls_layer;
reg [ 7:0] ls_group;

localparam [2:0] IDLE=0, MRD=1, MWR=2, SRD=3, SWR=4,
                 LSRD=5, LSWR=6, LSDONE=7;
reg [2:0] st;

// Match the old 32-bit big-endian lane: the wide cache returns the four
// physical words low-to-high, with the two 16-bit beats exchanged per word.
function [31:0] qword;
    input [127:0] q;
    input [1:0] n;
    begin
        case(n)
        2'd0: qword = {q[ 15:  0],q[ 31: 16]};
        2'd1: qword = {q[ 47: 32],q[ 63: 48]};
        2'd2: qword = {q[ 79: 64],q[ 95: 80]};
        default: qword = {q[111: 96],q[127:112]};
        endcase
    end
endfunction
wire [31:0] buf_word = qword(buf_q,widx);
wire [12:0] main_end = {2'b00,mrec,2'b00} + 13'd4;
wire [12:0] sub_words = {2'b00,w0[24:16],2'b00};
wire [12:0] sub_start = arena - sub_words;
wire [7:0] ls_desc = ls_layer==2'd0 ? ls_cfg[ 7: 0] :
                     ls_layer==2'd1 ? ls_cfg[15: 8] :
                     ls_layer==2'd2 ? ls_cfg[23:16] : ls_cfg[31:24];

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        st <= IDLE; busy <= 0; overflow <= 0; rd <= 0; wr <= 0; ls_wr <= 0;
        mrec <= 0; widx <= 0; scnt <= 0; slen <= 0;
    end else begin
        wr <= 0;                 // 1-cycle write pulse (BRAM)
        ls_wr <= 0;              // 1-cycle write pulse (MLAB shadow)
        case( st )
        IDLE: if( go ) begin
            busy <= 1;
            overflow <= 0;
            mrec <= 0; widx <= 0;
            arena <= 13'h1000;
            ls_cfg <= lscroll_cfg;
            st   <= MRD;
        end
        // One aligned 128-bit read fetches the complete four-word main record.
        MRD: begin
            rd_addr <= SPR_BASE[26:4] + { 14'd0, mrec };
            rd      <= 1;
            if( rd_ok && rd ) begin
                rd    <= 0;
                if( main_end > arena ) begin
                    overflow <= 1;
                    busy <= 0;
                    st <= IDLE;
                end else begin
                    buf_q <= rd_data;
                    w0    <= qword(rd_data,2'd0);
                    widx  <= 0;
                    st    <= MWR;
                end
`ifdef SIMULATION
                if( mrec<9'd2 ) $display("[SLCP128] rec=%0d addr=%07x w0=%08x", mrec, {rd_addr,4'b0}, qword(rd_data,2'd0));
`endif
            end
        end
        MWR: begin
            wr_addr <= { bank, 1'b0, mrec, widx };
            // w0: rewrite the start field [14:4] with the packed record index so
            // the walker reads sub-records from the coherent BRAM arena
            wr_din  <= (widx==2'd0 && !buf_word[31])
                       ? { buf_word[31:15], 1'b0, sub_start[11:2], buf_word[3:0] }
                       : buf_word;
            wr      <= 1;
            begin
                if( widx != 2'd3 ) begin
                    widx <= widx + 2'd1;
                end else if( w0[31] ) begin
                    ls_layer <= 0;
                    ls_group <= 0;
                    st <= LSRD;       // end marker copied -> seal line-scroll
                end else begin
                    // copy this record's sublist into the arena
                    soff <= { w0[14:4], 6'd0 };   // start*64 words, as read by screen_update
                    slen <= { w0[24:16], 2'd0 };
                    scnt <= 0;
                    widx <= 0;
                    if( w0[24:16]==9'd0 ) begin
                        if( mrec==9'd511 ) begin
                            ls_layer <= 0; ls_group <= 0; st <= LSRD;
                        end
                        else begin mrec <= mrec + 9'd1; st <= MRD; end
                    end else if( sub_words > arena || sub_start < main_end ) begin
                        // Never publish a truncated generation.  The controller
                        // keeps the previous bank active when overflow is set.
                        overflow <= 1;
                        busy <= 0;
                        st <= IDLE;
                    end else begin
                        arena <= sub_start;
                        dst   <= sub_start[11:0];
                        st    <= SRD;
                    end
                end
            end
        end
        // Sublists are 16-byte aligned and their lengths are multiples of four
        // words, so every request and BRAM write group is naturally aligned.
        SRD: begin
            rd_addr <= SPR_BASE[26:4] + {8'd0,soff[16:2]} + {14'd0,scnt[10:2]};
            rd      <= 1;
            if( rd_ok && rd ) begin
                rd    <= 0;
                buf_q <= rd_data;
                widx  <= 0;
                st    <= SWR;
`ifdef SIMULATION
                if( mrec<9'd2 && scnt<11'd4 ) $display("[SLSUB128] rec=%0d scnt=%0d addr=%07x data0=%08x", mrec, scnt, {rd_addr,4'b0}, qword(rd_data,2'd0));
`endif
            end
        end
        SWR: begin
            wr_addr <= { bank, dst + {10'd0,widx} };
            wr_din  <= qword(buf_q,widx);
            wr      <= 1;
            if( widx != 2'd3 ) begin
                widx <= widx + 2'd1;
            end else if( scnt + 11'd4 >= slen ) begin
                if( mrec==9'd511 ) begin
                    ls_layer <= 0; ls_group <= 0; st <= LSRD;
                end else begin
                    mrec <= mrec + 9'd1;
                    st   <= MRD;
                end
            end else begin
                dst <= dst + 12'd4;
                scnt <= scnt + 11'd4;
                st   <= SRD;
            end
        end
        // Snapshot each enabled 1024-entry line-scroll table after the list.
        // A 128-bit request returns four adjacent 32-bit words, of which CPS3
        // consumes bits 25:16. Keeping the values packed gives a compact MLAB
        // implementation and removes live table reads while drawing.
        LSRD: begin
            if( ls_desc[7] ) begin
                rd_addr <= SPR_BASE[26:4] + {8'd0,ls_desc[6:0],ls_group};
                rd <= 1;
                if( rd_ok && rd ) begin
                    rd <= 0;
                    buf_q <= rd_data;
                    st <= LSWR;
                end
            end else begin
                if( ls_layer==2'd3 ) st <= LSDONE;
                else begin ls_layer <= ls_layer + 2'd1; ls_group <= 0; end
            end
        end
        LSWR: begin
            ls_wr_addr <= {bank,ls_layer,ls_group};
            // qword(n)[25:16] maps to these raw lanes after the CPS3 halfword
            // swap performed by qword(). Entry zero occupies the low 10 bits.
            ls_wr_data <= {buf_q[105:96],buf_q[73:64],buf_q[41:32],buf_q[9:0]};
            ls_wr <= 1;
            if( ls_group==8'hff ) begin
                ls_group <= 0;
                if( ls_layer==2'd3 ) st <= LSDONE;
                else begin ls_layer <= ls_layer + 2'd1; st <= LSRD; end
            end else begin
                ls_group <= ls_group + 8'd1;
                st <= LSRD;
            end
        end
        // Let the final MLAB write retire before the controller observes busy
        // falling and makes the private generation eligible for publication.
        LSDONE: begin
            busy <= 0;
            st <= IDLE;
        end
        default: st <= IDLE;
        endcase
    end
end

endmodule
