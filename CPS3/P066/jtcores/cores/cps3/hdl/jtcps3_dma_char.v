/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    M2: Character DMA engine (RLE decompression GFX -> char RAM).
    Ref: MAME cps3.cpp process_character_dma (2009), do_char_dma (1887),
    process_byte (1844).

    The command list lives INSIDE char RAM (SDRAM). Each command decompresses a
    run of GFX bytes (SDRAM) into char RAM (SDRAM). Char RAM stores 1 byte per
    pixel in NATURAL raster order.

    OPTIMIZADO (byte-exacto vs la versión byte-a-byte, verificado en scratchpad/
    tbchar2 con auto-comparación ref-vs-opt, 0 mismatches, ~2-2.4x más rápido):
     - read-combining: cachea la palabra GFX (gw/gwaddr/gwok) -> 3 de cada 4 bytes
       de fuente NO releen SDRAM.
     - write-combining: acumula 4 bytes de salida en wbuf y escribe la PALABRA
       completa (dsn cubre solo las lanes escritas) al llenar la palabra o acabar
       el comando -> 4x menos transacciones de escritura.
    Byte-at-a-time era el cuello de botella: la salida descomprimida (~cientos de
    KB por escena) hacía que una recarga tardara varios frames y el vídeo mostrara
    char RAM a medio escribir en las transiciones del attract.

    8bpp (command 3, SFIII only): control groups of eight source symbols,
    two-byte table expansion, and ProcessByte8 three-byte RLE.
*/

module jtcps3_dma_char #(
    parameter [26:0] CRAM_BASE = 27'h700_0000,
    parameter [26:0] GFX_BASE  = 27'h200_0000,
    // Private immutable command snapshots.  The SoCKit 128-MiB map reserves
    // 0x07800000..0x07ffffff for runtime-only core data.
    parameter [26:0] CMD_BASE  = 27'h780_0000,
    // Keep the old 32-bit write port by default.  SoCKit can select the
    // independent 128-bit write port without changing the command/GFX read
    // path (which remains 32-bit).
    parameter         WIDE_WRITE = 0,
    parameter         COW_ENABLE = 0
)(
    input             rst,
    input             clk,

    input             go,             // 1-clk snapshot pulse at the CPU trigger
    input      [21:0] list_address,   // word offset in char RAM
    output            busy,
    output            work,
    // High only while the command list still depends on Character RAM.
    // Once low, the SH-2 may safely rewrite the reused list while this job
    // continues decompressing from the internal prefetched copy.
    output            list_busy,
    output     [ 4:0] queue_pending,

    output reg [26:2] sdram_addr,
    output reg        sdram_rd,
    output reg        sdram_wr,
    output reg [31:0] sdram_din,
    output reg [ 3:0] sdram_dsn,      // active-low byte enables
    input      [31:0] sdram_data,
    // Four normalized big-endian words from the acknowledged 128-bit cache
    // line, word +0 in [127:96] through word +3 in [31:0].
    input      [127:0] sdram_line_data,
    input             sdram_ok,

    // Optional 16-byte Character-RAM write port.  Bytes are in increasing
    // address order: address +0 is wdata[127:120], ... +15 is wdata[7:0].
    // wdsn is active low with the same ordering (wdsn[15] controls +0).
    output reg [26:4]  wide_addr,
    output reg         wide_wr,
    output reg [127:0] wide_din,
    output reg [15:0]  wide_dsn,
    input              wide_ok,
    output     [14:0]  wide_tile,
    output reg         cow_copy_req,
    output reg [14:0]  cow_copy_tile,
    input              cow_copy_done,

    output reg [31:0] dbg_test,       // palabra d1 del comando actualmente ejecutado
    // One-cycle diagnostic pulse for the unique Red Earth ranking command
    // that covers logical tile 3a40 (act2335 in the complete MAME trace).
    output reg        dbg_pf_target,
    output reg [ 7:0] dbg_pf_index,
    // Equality of raw d1/d2/d3 at record 35 against the MAME act2335 record.
    output reg [ 2:0] dbg_pf_cmp,
    output reg [31:0] dbg_pf_sig
);

`ifndef CPS3_GFXXOR
 `define CPS3_GFXXOR 1
`endif
function [7:0] pickbyte(input [31:0] w, input [1:0] sel); // big-endian word
    pickbyte = sel==2'd0 ? w[31:24] : sel==2'd1 ? w[23:16] :
               sel==2'd2 ? w[15: 8] : w[7:0];
endfunction
function [31:0] pickline(input [127:0] q, input [1:0] sel);
    pickline = sel==2'd0 ? q[127:96] : sel==2'd1 ? q[95:64] :
               sel==2'd2 ? q[ 63:32] : q[31:0];
endfunction
function [31:0] rol7(input [31:0] v);
    rol7 = {v[24:0],v[31:25]};
endfunction
function [31:0] rol13(input [31:0] v);
    rol13 = {v[18:0],v[31:19]};
endfunction
localparam [5:0]
    IDLE=0, DEC=7,
    SRCa=8,SRCb=9, DIS=10, TBLa=11,TBLb=12, PRC=13, EMIT=14, FLUSH=15, FLUSHw=16,
    ADV=17, CPa=18,CPb=19, NXT=20, FIN=21,
    A8Ca=22,A8Cb=23,A8Sa=24,A8Sb=25,A8DIS=26,A8Ta=27,A8Tb=28,A8P=29,A8POST=30,
    COWW=31, CMDLOAD=32, CMDWAIT=33, CMDUSE=34, CMDREL=35;

reg  [ 5:0] st;
reg  [31:0] d1, d2;
reg  [22:0] dest;               // char RAM byte addr (8MB = 23b)
// Five 128-Mbit CPS3 graphics SIMMs expose up to 80 MiB.  GFX_BASE leaves
// 96 MiB in the SoCKit 128-MiB SDRAM map, so keep the full 27-bit byte offset.
reg  [26:0] src, tbl;
reg  [24:0] len;                // remaining bytes (down to 0)
reg  [ 2:0] cmd;
reg  [ 7:0] cur, pb, lastn, obyte, ctrl8;
reg  [15:0] last8, last82;
reg  [ 2:0] a8idx;
reg  [ 7:0] a8rle;
reg         ftab, thalf, inrle, cpmode, flush_to, rle_fin;
reg         altmode, a8tab, a8half, a8fin, spill_active;
reg  [ 5:0] rle;
reg  [26:0] ba;
// read-combine cache (GFX source word)
reg  [31:0] gw;
reg  [24:0] gwaddr;
reg         gwok;
// write-combine buffer
reg  [31:0] wbuf;
reg  [ 3:0] wdsn;
reg  [20:0] wword;
reg [127:0] xbuf;
reg [ 15:0] xdsn;
reg [ 18:0] xline;
assign wide_tile = xline[18:4];

// Red Earth reuses the same Character-RAM list while the previous physical
// decompression is still running.  Freeze each list at the CPU trigger, not
// when the decoder becomes idle.  Sixteen owned generations are required by
// the measured 13-frame overlap.  JoJo reaches 340 commands, but MAME's exact
// safety loop accepts i=0,3,...4095: 1366 records even without a terminator.
//
// A power-of-two stride of 2048 lines per slot covers that complete hardware
// window.  Keeping it in MLAB would cost over 3 Mbits; SDRAM costs only 512 KiB
// for all sixteen slots.  Slot ownership prevents overwrite until decode ends.
localparam integer CMD_AW = 11;
localparam integer CMD_RECORDS = (4096+2)/3;
localparam [CMD_AW-1:0] CMD_LAST = CMD_RECORDS-1;
localparam integer CMD_SLOTS = 16;
reg [95:0] cmd_q;
reg [CMD_AW-1:0] pre_idx, run_idx, run_last;
reg [CMD_AW-1:0] slot_last[0:CMD_SLOTS-1];
reg [3:0] pf_slot, run_slot;
reg [3:0] ready_fifo[0:CMD_SLOTS-1];
reg [3:0] ready_rp, ready_wp;
reg [4:0] ready_count;
reg [15:0] slot_used;
reg       pf_pending, pf_active;
reg [21:0] pf_list, pre_lp;
reg [31:0] pre_d1, pre_d2;
reg [127:0] pre_line;
reg [22:0] pre_line_addr;
reg        pre_line_valid;
reg        pre_done;
reg [3:0] pf_st;
localparam [3:0] PF_L0A=0,PF_L0B=1,PF_L1A=2,PF_L1B=3,
                 PF_L2A=4,PF_L2B=5,PF_WRA=6,PF_WWAIT=7,
                 PF_WREL=8;

wire [3:0] alloc_slot = !slot_used[ 0] ? 4'd0  :
                        !slot_used[ 1] ? 4'd1  :
                        !slot_used[ 2] ? 4'd2  :
                        !slot_used[ 3] ? 4'd3  :
                        !slot_used[ 4] ? 4'd4  :
                        !slot_used[ 5] ? 4'd5  :
                        !slot_used[ 6] ? 4'd6  :
                        !slot_used[ 7] ? 4'd7  :
                        !slot_used[ 8] ? 4'd8  :
                        !slot_used[ 9] ? 4'd9  :
                        !slot_used[10] ? 4'd10 :
                        !slot_used[11] ? 4'd11 :
                        !slot_used[12] ? 4'd12 :
                        !slot_used[13] ? 4'd13 :
                        !slot_used[14] ? 4'd14 : 4'd15;
wire pf_safe = !sdram_rd && !sdram_wr && !wide_wr && !cow_copy_req &&
               !sdram_ok && !wide_ok && !cow_copy_done;
wire pf_start = !pf_active && pf_pending && pf_safe;
wire [26:2] pf_word0 = CRAM_BASE[26:2]+{3'd0,pre_lp};
wire [26:2] pf_word1 = pf_word0+25'd1;
wire [26:2] pf_word2 = pf_word0+25'd2;
wire [22:0] pf_cmdline = CMD_BASE[26:4]
                         + {{(19-CMD_AW){1'b0}},pf_slot,pre_idx};
wire [24:0] run_cmdword = CMD_BASE[26:2]
                          + {{(19-CMD_AW){1'b0}},run_slot,run_idx,2'b00};
assign list_busy = go || pf_pending || pf_active || &slot_used;
assign busy = st!=IDLE;
assign work = busy || ready_count!=0 || pf_pending || pf_active ||
              |slot_used || go;
assign queue_pending = ready_count;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        st<=IDLE;
        sdram_rd<=0; sdram_wr<=0; sdram_dsn<=4'hf;
        wide_wr<=0; wide_dsn<=16'hffff;
        dbg_test<=0; gwok<=0; rle_fin<=0;
        dbg_pf_target<=0; dbg_pf_index<=0; dbg_pf_cmp<=0; dbg_pf_sig<=0;
        wdsn<=4'hf; xdsn<=16'hffff;
        cow_copy_req<=0; cow_copy_tile<=0;
        pf_pending<=0; pf_active<=0; pf_st<=PF_L0A;
        pre_line<=0; pre_line_addr<=0; pre_line_valid<=0; pre_done<=0;
        slot_used<=0; ready_rp<=0; ready_wp<=0; ready_count<=0;
        pf_slot<=0; run_slot<=0; pre_idx<=0; run_idx<=0; run_last<=0;
    end else begin
        dbg_pf_target <= 0;
        // Allocate a private slot at the trigger. The outer request FIFO only
        // emits go while list_busy is low, so a free slot is guaranteed.
        if( go ) begin
            pf_pending <= 1;
            pf_list    <= list_address;
            pf_slot    <= alloc_slot;
            slot_used[alloc_slot] <= 1;
            dbg_pf_cmp <= 0;
            dbg_pf_sig <= 0;
        end
        // Pause the decoder only at a transaction boundary. This reuses the
        // existing coherent SDRAM/COW port while limiting the CPU list lock to
        // the short snapshot copy instead of the previous decompression.
        if( pf_start ) begin
            pf_pending <= 0;
            pf_active  <= 1;
            pf_st      <= PF_L0A;
            pre_lp     <= pf_list;
            pre_idx    <= 0;
            pre_line_valid <= 0;
        end

        if( pf_active ) case( pf_st )
        PF_L0A: begin
            if( pre_line_valid && pre_line_addr==pf_word0[26:4] ) begin
                pre_d1<=pickline(pre_line,pf_word0[3:2]);
                if( pre_idx==9'd35 )
                    dbg_pf_sig<=pickline(pre_line,pf_word0[3:2]);
                pf_st<=PF_L1A;
            end else begin
                sdram_addr<=pf_word0;
                sdram_rd<=1; pf_st<=PF_L0B;
            end
        end
        PF_L0B: if(sdram_ok) begin
            pre_line<=sdram_line_data;
            pre_line_addr<=sdram_addr[26:4];
            pre_line_valid<=1;
            pre_d1<=pickline(sdram_line_data,sdram_addr[3:2]);
            sdram_rd<=0;
            if( pre_idx==9'd35 )
                dbg_pf_sig<=pickline(sdram_line_data,sdram_addr[3:2]);
            pf_st<=PF_L1A;
        end
        PF_L1A: begin
            if( pre_line_valid && pre_line_addr==pf_word1[26:4] ) begin
                pre_d2<=pickline(pre_line,pf_word1[3:2]);
                if( pre_idx==9'd35 )
                    dbg_pf_sig<=dbg_pf_sig ^
                        rol7(pickline(pre_line,pf_word1[3:2]));
                pf_st<=PF_L2A;
            end else begin
                sdram_addr<=pf_word1;
                sdram_rd<=1; pf_st<=PF_L1B;
            end
        end
        PF_L1B: if(sdram_ok) begin
            pre_line<=sdram_line_data;
            pre_line_addr<=sdram_addr[26:4];
            pre_line_valid<=1;
            pre_d2<=pickline(sdram_line_data,sdram_addr[3:2]);
            sdram_rd<=0;
            if( pre_idx==9'd35 )
                dbg_pf_sig<=dbg_pf_sig ^
                    rol7(pickline(sdram_line_data,sdram_addr[3:2]));
            pf_st<=PF_L2A;
        end
        PF_L2A: begin
            if( pre_line_valid && pre_line_addr==pf_word2[26:4] ) begin
                sdram_rd<=0;
                wide_addr <= pf_cmdline;
                wide_din  <= {pre_d1,pre_d2,
                              pickline(pre_line,pf_word2[3:2]),32'd0};
                wide_dsn  <= 16'h0000;
                pre_done  <= pre_d1[24] || pre_idx==CMD_LAST;
                if( pre_idx==9'd35 ) begin
                    dbg_pf_sig <= dbg_pf_sig ^
                        rol13(pickline(pre_line,pf_word2[3:2]));
                    dbg_pf_cmp <= {
                        pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                            pickline(pre_line,pf_word2[3:2])==32'h005f4c18,
                        pre_d1==32'h0040001f && pre_d2==32'h00074800,
                        1'b1
                    };
                end
                if( pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                    pickline(pre_line,pf_word2[3:2])==32'h005f4c18 ) begin
                    dbg_pf_target <= 1;
                    dbg_pf_index  <= pre_idx[7:0];
                end
                pf_st <= PF_WRA;
            end else begin
                sdram_addr<=pf_word2;
                sdram_rd<=1; pf_st<=PF_L2B;
            end
        end
        PF_L2B: if(sdram_ok) begin
                sdram_rd <= 0;
                pre_line<=sdram_line_data;
                pre_line_addr<=sdram_addr[26:4];
                pre_line_valid<=1;
                wide_addr <= pf_cmdline;
                wide_din  <= {pre_d1,pre_d2,
                              pickline(sdram_line_data,sdram_addr[3:2]),32'd0};
                wide_dsn  <= 16'h0000;
                pre_done  <= pre_d1[24] || pre_idx==CMD_LAST;
                if( pre_idx==9'd35 )
                    // Latched by main at the end of this prefetch:
                    // {full record, d1+d2 prefix, index 35 was read}.
                    // Stages avoid losing the focal event between screenshots.
                    begin
                    dbg_pf_sig <= dbg_pf_sig ^
                        rol13(pickline(sdram_line_data,sdram_addr[3:2]));
                    dbg_pf_cmp <= {
                        pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                            pickline(sdram_line_data,sdram_addr[3:2])==
                                32'h005f4c18,
                        pre_d1==32'h0040001f && pre_d2==32'h00074800,
                        1'b1
                    };
                    end
                if( pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                    pickline(sdram_line_data,sdram_addr[3:2])==
                        32'h005f4c18 ) begin
                    dbg_pf_target <= 1;
                    dbg_pf_index  <= pre_idx[7:0];
                end
                pf_st <= PF_WRA;
             end
        // The final Character-RAM read ACK is level-held.  Wait for it to drop
        // before presenting the command-store write, otherwise its old ACK
        // could be mistaken for completion of the new transaction.
        PF_WRA: if(!sdram_ok && !wide_ok) begin
            wide_wr <= 1;
            pf_st <= PF_WWAIT;
        end
        PF_WWAIT: if(wide_ok) begin
            wide_wr <= 0;
            wide_dsn <= 16'hffff;
            pf_st <= PF_WREL;
        end
        PF_WREL: if(!wide_ok) begin
            if(pre_done) begin
                slot_last[pf_slot] <= pre_idx;
                ready_fifo[ready_wp] <= pf_slot;
                ready_wp <= ready_wp+1'b1;
                ready_count <= ready_count+1'b1;
                pf_active <= 0;
            end else begin
                pre_idx <= pre_idx+1'b1;
                pre_lp <= pre_lp+22'd3;
                pf_st <= PF_L0A;
            end
        end
        default: pf_st<=PF_L0A;
        // pf_start is evaluated from the pre-edge transaction state.  Do not
        // also advance the decoder on that edge: CPa/SRCa/FLUSH could otherwise
        // launch a request after pf_safe was true, which the prefetch then
        // overwrites.  The decoder would resume in its ACK-wait state with the
        // request deasserted and never reach FIN.
        endcase else if( !pf_start ) case( st )

        IDLE: if(ready_count!=0) begin
            run_slot  <= ready_fifo[ready_rp];
            run_last  <= slot_last[ready_fifo[ready_rp]];
            ready_rp  <= ready_rp+1'b1;
            ready_count <= ready_count-1'b1;
            run_idx<=0; gwok<=0; wdsn<=4'hf; xdsn<=16'hffff;
            st<=CMDLOAD;
        end

        CMDLOAD: begin
            sdram_addr <= run_cmdword;
            sdram_rd   <= 1;
            st         <= CMDWAIT;
        end
        CMDWAIT: if(sdram_ok) begin
            cmd_q    <= sdram_line_data[127:32];
            sdram_rd <= 0;
            st       <= CMDREL;
        end
        // Do not launch a GFX read while the command-line ACK is still high.
        CMDREL: if(!sdram_ok) begin
            st <= CMDUSE;
        end
        CMDUSE: begin
            d1   <= cmd_q[95:64];
            dest <= cmd_q[51:32] << 3; // dat2<<3
            src  <= ({1'b0,cmd_q[25:0]} << 1) - 27'h0400000;
            st   <= DEC;
        end

        DEC: begin
            lastn<=0; inrle<=0; ftab<=0; cpmode<=0; altmode<=0;
            spill_active<=0;
            dbg_test <= d1;
            if( d1[24] ) st<=FIN;                            // 0x01000000 end
            else begin
                cmd <= d1[23:21];
                len <= ({4'd0,d1[20:0]}+25'd1)<<3;           // ((dat1&0x1fffff)+1)<<3
                case( d1[23:21] )
                    3'd4: begin tbl<=src; st<=NXT; end        // set table
                    3'd2: st<=SRCa;                           // 6bpp
                    3'd3: begin                               // 8bpp
                        altmode<=1; last8<=16'hfffe; last82<=16'hffff;
                        a8idx<=0; a8fin<=0; st<=A8Ca;
                    end
                    3'd0: begin cpmode<=1; st<=CPa; end       // uncompressed copy
                    default: st<=NXT;                         // unknown: skip
                endcase
            end
        end

        // ---- 6bpp source byte (read cache) ----
        SRCa: begin
            if( gwok && gwaddr==src[26:2] ) begin
                cur<=pickbyte(gw, src[1:0]^2'd`CPS3_GFXXOR); src<=src+27'd1; st<=DIS;
            end else begin
                sdram_addr<=GFX_BASE[26:2]+src[26:2]; sdram_rd<=1; st<=SRCb;
            end
        end
        SRCb: if(sdram_ok) begin
            gw<=sdram_data; gwaddr<=src[26:2]; gwok<=1;
            cur<=pickbyte(sdram_data, src[1:0]^2'd`CPS3_GFXXOR); src<=src+27'd1; sdram_rd<=0; st<=DIS;
        end
        DIS: if(cur[7]) begin ftab<=1; thalf<=0; ba<=tbl+({20'd0,cur[6:0]}<<1); st<=TBLa; end
             else       begin pb<=cur; ftab<=0; st<=PRC; end
        TBLa: begin sdram_addr<=GFX_BASE[26:2]+((ba+{26'd0,thalf})>>2); sdram_rd<=1; st<=TBLb; end
        TBLb: if(sdram_ok) begin pb<=pickbyte(sdram_data,((ba+{26'd0,thalf})&27'd3)^{25'd0,2'd`CPS3_GFXXOR}); sdram_rd<=0; st<=PRC; end

        PRC: begin
            if( pb[6] ) begin
                rle<=pb[5:0]; inrle<=1; obyte<={2'b0,lastn[5:0]};
                // Reference emulators emit the complete (n+1)-byte repeat even
                // when it crosses the declared command length, then stop.
                rle_fin <= ({19'd0,pb[5:0]}+25'd1) >= len;
            end else begin
                lastn<=pb; inrle<=0; obyte<=pb; rle_fin<=0;
            end
            st<=EMIT;
        end

        // ---- write-combine: accumulate obyte, flush on word boundary / cmd end ----
        EMIT: begin
            if( WIDE_WRITE ) begin
                if( xdsn==16'hffff ) xline<=dest[22:4];
                case( dest[3:0] )
                    4'h0: begin xbuf[127:120]<=obyte; xdsn[15]<=0; end
                    4'h1: begin xbuf[119:112]<=obyte; xdsn[14]<=0; end
                    4'h2: begin xbuf[111:104]<=obyte; xdsn[13]<=0; end
                    4'h3: begin xbuf[103: 96]<=obyte; xdsn[12]<=0; end
                    4'h4: begin xbuf[ 95: 88]<=obyte; xdsn[11]<=0; end
                    4'h5: begin xbuf[ 87: 80]<=obyte; xdsn[10]<=0; end
                    4'h6: begin xbuf[ 79: 72]<=obyte; xdsn[ 9]<=0; end
                    4'h7: begin xbuf[ 71: 64]<=obyte; xdsn[ 8]<=0; end
                    4'h8: begin xbuf[ 63: 56]<=obyte; xdsn[ 7]<=0; end
                    4'h9: begin xbuf[ 55: 48]<=obyte; xdsn[ 6]<=0; end
                    4'ha: begin xbuf[ 47: 40]<=obyte; xdsn[ 5]<=0; end
                    4'hb: begin xbuf[ 39: 32]<=obyte; xdsn[ 4]<=0; end
                    4'hc: begin xbuf[ 31: 24]<=obyte; xdsn[ 3]<=0; end
                    4'hd: begin xbuf[ 23: 16]<=obyte; xdsn[ 2]<=0; end
                    4'he: begin xbuf[ 15:  8]<=obyte; xdsn[ 1]<=0; end
                    4'hf: begin xbuf[  7:  0]<=obyte; xdsn[ 0]<=0; end
                endcase
            end else begin
                if( wdsn==4'hf ) wword<=dest[22:2];
                case( dest[1:0] )
                    2'd0: begin wbuf[31:24]<=obyte; wdsn[3]<=1'b0; end
                    2'd1: begin wbuf[23:16]<=obyte; wdsn[2]<=1'b0; end
                    2'd2: begin wbuf[15: 8]<=obyte; wdsn[1]<=1'b0; end
                    2'd3: begin wbuf[ 7: 0]<=obyte; wdsn[0]<=1'b0; end
                endcase
            end
            dest<=dest+23'd1;
            if( altmode ) begin
                if( len!=0 ) len<=len-25'd1;
                if( len<=25'd1 ) a8fin<=1;
            end else if( len!=0 ) len<=len-25'd1;
            // MAME wraps only command 0 (uncompressed copy) at the 8-MiB
            // Character-RAM boundary.  The compressed command-2 path stops
            // after writing byte 0x7fffff.  dest is 23 bits, so cpmode gets
            // the required 0x7fffff -> 0 transition naturally.
            if( !altmode && ((!inrle && len==25'd1) ||
                             (!cpmode && dest==23'h7fffff)) ) begin
                flush_to<=1'b1; st<=FLUSH;
            end
            else if( WIDE_WRITE ? dest[3:0]==4'hf : dest[1:0]==2'd3 )
                                                    begin flush_to<=1'b0; st<=FLUSH; end
            else if( COW_ENABLE && !altmode && inrle && rle_fin && len==25'd1 && rle!=6'd0 ) begin
                // MAME completes an RLE token past the declared length.  The
                // spill is a partial tile, so preserve its visible copy before
                // writing the inactive COW version.
                cow_copy_tile <= (dest+23'd1)>>8;
                cow_copy_req  <= 1;
                spill_active  <= 1;
                st            <= COWW;
            end
            else if( COW_ENABLE && altmode && len==25'd1 && a8rle!=8'd0 ) begin
                // ProcessByte8 has the same complete-token spill semantics.
                cow_copy_tile <= (dest+23'd1)>>8;
                cow_copy_req  <= 1;
                spill_active  <= 1;
                st            <= COWW;
            end
            // RLE is the dominant traffic in the multi-megabyte stage loads.
            // Emit consecutive repeat bytes every clock instead of bouncing
            // through ADV between each one.  Boundary flushes still serialize
            // through the cache, and ADV retains all end/table/source rules.
            else if( !altmode && inrle && rle!=6'd0 ) begin
                rle<=rle-6'd1; obyte<={2'b0,lastn[5:0]}; st<=EMIT;
            end
            else if( altmode && a8rle!=8'd0 ) begin
                a8rle<=a8rle-8'd1; obyte<=last8[7:0]; st<=EMIT;
            end
            else                                   st<=ADV;                             // fetch/advance
        end
        FLUSH: begin
            if( WIDE_WRITE ) begin
                wide_addr <= CRAM_BASE[26:4]+{4'd0,xline};
                wide_din  <= xbuf; wide_dsn<=xdsn; wide_wr<=1;
            end else begin
                sdram_addr<=CRAM_BASE[26:2]+{4'd0,wword};
                sdram_din <=wbuf; sdram_dsn<=wdsn; sdram_wr<=1;
            end
            st<=FLUSHw;
        end
        FLUSHw: if(WIDE_WRITE ? wide_ok : sdram_ok) begin
            sdram_wr<=0; sdram_dsn<=4'hf; wdsn<=4'hf;
            wide_wr<=0; wide_dsn<=16'hffff; xdsn<=16'hffff;
            st <= flush_to ? NXT : ADV;
        end
        ADV: begin
            if( altmode ) begin
                if( COW_ENABLE && a8rle!=8'd0 &&
                    ((!spill_active && a8fin) ||
                     ( spill_active && dest[7:0]==8'd0)) ) begin
                    cow_copy_tile<=dest[22:8]; cow_copy_req<=1;
                    spill_active<=1; st<=COWW;
                end else if( a8rle!=8'd0 ) begin
                    a8rle<=a8rle-8'd1; obyte<=last8[7:0]; st<=EMIT;
                end else st<=A8POST;
            end
            else if( inrle && rle!=6'd0 ) begin
                if( COW_ENABLE &&
                    ((!spill_active && rle_fin && len==0) ||
                     ( spill_active && dest[7:0]==8'd0)) ) begin
                    cow_copy_tile<=dest[22:8]; cow_copy_req<=1;
                    spill_active<=1; st<=COWW;
                end else begin
                    rle<=rle-6'd1; obyte<={2'b0,lastn[5:0]}; st<=EMIT;
                end
            end
            else if( inrle && rle_fin ) begin
                // A run ending exactly on a combine boundary was already
                // flushed by EMIT; do not issue an all-masked extra write.
                if( WIDE_WRITE ? xdsn==16'hffff : wdsn==4'hf ) st<=NXT;
                else begin flush_to<=1'b1; st<=FLUSH; end
            end
            else if( ftab && !thalf ) begin thalf<=1; st<=TBLa; end
            else if( cpmode )         st<=CPa;
            else                      st<=SRCa;
        end

        COWW: if(cow_copy_done) begin
            cow_copy_req<=0;
            if( altmode ) begin
                a8rle<=a8rle-8'd1;
                obyte<=last8[7:0];
            end else begin
                rle<=rle-6'd1;
                obyte<={2'b0,lastn[5:0]};
            end
            st<=EMIT;
        end

        // ---- uncompressed copy (cmd 0), read cache ----
        CPa: begin
            if( gwok && gwaddr==src[26:2] ) begin
                obyte<=pickbyte(gw, src[1:0]^2'd`CPS3_GFXXOR); inrle<=1'b0; src<=src+27'd1; st<=EMIT;
            end else begin
                sdram_addr<=GFX_BASE[26:2]+src[26:2]; sdram_rd<=1; st<=CPb;
            end
        end
        CPb: if(sdram_ok) begin
            gw<=sdram_data; gwaddr<=src[26:2]; gwok<=1;
            obyte<=pickbyte(sdram_data, src[1:0]^2'd`CPS3_GFXXOR); inrle<=1'b0; src<=src+27'd1; sdram_rd<=0; st<=EMIT;
        end

        // ---- command 3: 8bpp stream --------------------------------------
        // A control byte describes eight following source symbols, MSB first.
        A8Ca: begin
            if( gwok && gwaddr==src[26:2] ) begin
                ctrl8<=pickbyte(gw,src[1:0]^2'd`CPS3_GFXXOR);
                src<=src+27'd1; a8idx<=0; st<=A8Sa;
            end else begin
                sdram_addr<=GFX_BASE[26:2]+src[26:2];
                sdram_rd<=1; st<=A8Cb;
            end
        end
        A8Cb: if(sdram_ok) begin
            gw<=sdram_data; gwaddr<=src[26:2]; gwok<=1;
            ctrl8<=pickbyte(sdram_data,src[1:0]^2'd`CPS3_GFXXOR);
            src<=src+27'd1; a8idx<=0; sdram_rd<=0; st<=A8Sa;
        end
        A8Sa: begin
            if( gwok && gwaddr==src[26:2] ) begin
                cur<=pickbyte(gw,src[1:0]^2'd`CPS3_GFXXOR);
                src<=src+27'd1; st<=A8DIS;
            end else begin
                sdram_addr<=GFX_BASE[26:2]+src[26:2];
                sdram_rd<=1; st<=A8Sb;
            end
        end
        A8Sb: if(sdram_ok) begin
            gw<=sdram_data; gwaddr<=src[26:2]; gwok<=1;
            cur<=pickbyte(sdram_data,src[1:0]^2'd`CPS3_GFXXOR);
            src<=src+27'd1; sdram_rd<=0; st<=A8DIS;
        end
        A8DIS: begin
            if( ctrl8[7] ) begin
                a8tab<=1; a8half<=0;
                ba<=tbl+({20'd0,cur[6:0]}<<1); st<=A8Ta;
            end else begin
                a8tab<=0; pb<=cur; st<=A8P;
            end
        end
        A8Ta: begin
            sdram_addr<=GFX_BASE[26:2]+((ba+{26'd0,a8half})>>2);
            sdram_rd<=1; st<=A8Tb;
        end
        A8Tb: if(sdram_ok) begin
            pb<=pickbyte(sdram_data,((ba+{26'd0,a8half})&27'd3)^{25'd0,2'd`CPS3_GFXXOR});
            sdram_rd<=0; st<=A8P;
        end
        A8P: begin
            if( last8==last82 ) begin
                // ProcessByte8: (count+1)&255; ff therefore emits no bytes.
                last82<=16'hffff;
                if( pb==8'hff ) st<=A8POST;
                else begin obyte<=last8[7:0]; a8rle<=pb; st<=EMIT; end
            end else begin
                last82<=last8; last8<={8'd0,pb};
                obyte<=pb; a8rle<=0; st<=EMIT;
            end
        end
        A8POST: begin
            // A table symbol processes both decoded bytes before the length test.
            if( a8tab && !a8half ) begin
                a8half<=1; st<=A8Ta;
            end else if( a8fin ) begin
                if( WIDE_WRITE ? xdsn==16'hffff : wdsn==4'hf ) st<=NXT;
                else begin flush_to<=1; st<=FLUSH; end
            end else if( a8idx==3'd7 ) begin
                st<=A8Ca;
            end else begin
                a8idx<=a8idx+3'd1; ctrl8<=ctrl8<<1; st<=A8Sa;
            end
        end

        // Stop at the last prefetched record even if a malformed list omitted
        // its terminator; this also bounds the internal command buffer.
        NXT: begin
            if( run_idx>=run_last ) st<=FIN;
            else begin run_idx<=run_idx+1'b1; st<=CMDLOAD; end
        end
        FIN: begin slot_used[run_slot]<=0; st<=IDLE; end
        default: st<=IDLE;
        endcase
    end
end

endmodule
