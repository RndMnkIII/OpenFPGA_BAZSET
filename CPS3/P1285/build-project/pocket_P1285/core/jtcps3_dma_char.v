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
    parameter         COW_ENABLE = 0,
    parameter [26:0] PP_BASE = 27'h6000000
)(
    input             rst,
    input             clk,
    input [23:0]      pp_image_bytes, // frozen validated image size
    input             pp_enable, // only after immutable image is verified by loader
    // External committed policy, driven 00 at reset; stable through complete work epoch.
    input      [1:0]  dma_accel_policy, // bit0 raw line, bit1 mode2 repeat-half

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
    COWW=31, CMDLOAD=32, CMDWAIT=33, CMDUSE=34, CMDREL=35,
    PPLOOK=36, PPKEY=37, PPREAD=38, PPDATA=39, PPWRITE=40, PPWACK=41, PPMISS=42, PPEND=43, PPDISP=44, PPDIR=45, TBLHIT=46, CPRAW=47;

reg  [ 5:0] st;
reg  [31:0] d1, d2;
reg  [22:0] dest;               // char RAM byte addr (8MB = 23b)
// Five 128-Mbit CPS3 graphics SIMMs expose up to 80 MiB.  GFX_BASE leaves
// 96 MiB in the SoCKit 128-MiB SDRAM map, so keep the full 27-bit byte offset.
reg  [26:0] src, tbl;
reg  [24:0] len;                // remaining bytes (down to 0)
reg  [ 2:0] cmd;
reg  [ 7:0] cur, pb, lastn, obyte, ctrl8;
reg  [ 7:0] table_pair_second;
reg  [15:0] last8, last82;
reg  [ 2:0] a8idx;
reg  [ 7:0] a8rle;
reg         ftab, thalf, inrle, cpmode, flush_to, rle_fin;
reg         altmode, a8tab, a8half, a8fin, spill_active;
reg  [ 5:0] rle;
reg  [26:0] ba;
// read-combine cache (GFX source word)
// P1113: retain original word cache for all source addresses. Only
// immutable, aligned GFX bytes may reuse the shared command-prefetch data bank.
reg [31:0] gw_word;
reg [24:0] gwaddr;
reg        gwok, gw_line_valid;
localparam [26:0] GFX_SAFE_END = (PP_BASE>GFX_BASE && PP_BASE<CRAM_BASE) ? PP_BASE : CRAM_BASE;
wire gfx_line_safe = GFX_BASE[3:0]==0 && GFX_SAFE_END[3:0]==0 &&
                     GFX_SAFE_END>GFX_BASE && src<(GFX_SAFE_END-GFX_BASE);
wire gfx_use_line = gfx_line_safe && gw_line_valid;
// Exact line-tag relation maintained at the only source/tag update edges.
// Word-hit still requires a matching low word; immutable line hit is unchanged.
reg gfx_line_match_q;
wire gfx_source_hit = gwok && gfx_line_match_q &&
                      (gfx_use_line || gwaddr[1:0]==src[3:2]);
wire gfx_fetch_request = st==SRCa || st==CPa || st==A8Ca || st==A8Sa;
wire [7:0] gfx_fetch_byte = gfx_fetch_request ?
    pickbyte(gfx_use_line ? pickline(pre_line,src[3:2]) : gw_word,src[1:0]^2'd`CPS3_GFXXOR) :
    pickbyte(sdram_data,src[1:0]^2'd`CPS3_GFXXOR);
wire [26:0] gfx_table_byte_addr = ba+{26'd0,((st==A8Ta||st==A8Tb)?a8half:thalf)};
// P1216 isolated combined trial: one shared mode2/3 immutable table WORD, with mode2-only second bank.
// The table base is constant per raw command. ba=tbl+2*index (index 0..127),
// so all eligible words lie within 256 bytes and seven low word bits cannot
// alias within that command. DEC/NXT/FIN/list-pop/reset clear tc_valid.
reg [31:0] tc_word;
reg [6:0] tc_tag;
reg        tc_valid;
// Only the exact first byte of an even table pair is eligible. An odd or
// wrapped address or an out-of-GFX/aliased range uses the legacy path.
wire tc_first = (cmd==3'd2 && !thalf) || (cmd==3'd3 && !a8half);
wire tc_safe = tc_first && pp_tbl_valid && !ba[0] && !tbl[0] &&
               GFX_BASE[3:0]==0 && GFX_SAFE_END[3:0]==0 &&
               GFX_SAFE_END>GFX_BASE && tbl<(GFX_SAFE_END-GFX_BASE) &&
               ba>=tbl && ba<(GFX_SAFE_END-GFX_BASE);
// P1212 command-latch alias trial: second direct-mapped immutable mode2 bank.
// cmd_q is captured in CMDWAIT, consumed only by CMDUSE; DEC follows CMDUSE.
// After that command decode, its active address bits are dead until next CMDWAIT.
// No RLE/mode3 state aliases. All borrowed bits originally serve source/dest.
wire tc_second_bank = cmd==3'd2 && ba[2];
wire [31:0] tc_word_second = {cmd_q[51:32],cmd_q[25:14]};
wire [5:0] tc_tag_second = cmd_q[13:8];
wire [31:0] tc_word_selected = tc_second_bank ? tc_word_second : tc_word;
wire tc_hit=tc_safe && (tc_second_bank ?
                        (cmd_q[7] && tc_tag_second==ba[8:3]) :
                        (tc_valid && tc_tag==ba[8:2]));

reg pp_tbl_valid;
// Fixed hash from P302 NG, identical circuit for both games. No barrel shifters.
// c=0 cancels y and z unshifted terms in the original hash.
wire pp_compact = pp_image_bytes==24'd1048576;
wire [11:0] pp_hash_raw = src[12:1] ^ src[19:8] ^ tbl[17:6] ^ len[21:10];
wire [12:0] pp_hash2_raw = src[17:5] ^ src[23:11] ^ tbl[14:2] ^ len[24:12];
wire [7:0] compact_hash=pp_hash_raw[7:0]^{4'd0,pp_hash_raw[11:8]};
wire [10:0] compact_hash2=pp_hash2_raw[10:0]^{9'd0,pp_hash2_raw[12:11]};
wire [11:0] pp_hash=pp_compact?{4'd0,compact_hash}:pp_hash_raw;
wire [12:0] pp_hash2=pp_compact?{2'd0,compact_hash2}:pp_hash2_raw;
wire [23:0] pp_payload_base=pp_compact?24'd36928:24'd196672;
wire [26:0] pp_dir_base=pp_compact?27'd4160:27'd65600;
wire [31:0] pp_offset = sdram_line_data[31:0];
// PP commands have aligned destination and a length in eight-byte units.
// Reject oversized values explicitly before converting to a narrow unit sum.
// Precompute the PP destination guard at DEC, the sole entry to PPLOOK.
// len = (d1[20:0]+1)*8. The existing 8 MiB limit implies
// d1[20]==0 and dest_units+d1[19:0]<2^20, so keep only the carry.
wire [20:0] pp_dest_sum_dec = {1'b0,dest[22:3]} + {1'b0,d1[19:0]};
reg pp_dest_ok;
wire [21:0] pp_payload_units = {1'b0,pp_offset[23:3]} + {1'b0,len[23:3]};
wire pp_payload_ok = !len[24] && pp_offset[31:24]==0 && len[2:0]==0 &&
                     pp_payload_units<=22'h200000 &&
                     pp_payload_units<={1'b0,pp_image_bytes[23:3]};

// write-combine buffer
reg  [31:0] wbuf;
reg  [ 3:0] wdsn;
reg  [20:0] wword;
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
reg [3:0] pf_slot, run_slot;
// Slot id and last index enter/leave in queue order, so no slot-indexed lookup.
(* ramstyle="M10K, no_rw_check" *) reg [14:0] ready_mem[0:CMD_SLOTS-1];
reg [14:0] ready_q,ready_bypass_q;
reg ready_bypass;
wire [14:0] ready_head=ready_bypass?ready_bypass_q:ready_q;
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
// The wide output register is also the write-combine buffer. Prefetch
// may reuse it only after the current line has been fully retired.
wire pf_safe = (!WIDE_WRITE || xdsn==16'hffff) &&
               !sdram_rd && !sdram_wr && !wide_wr && !cow_copy_req &&
               !sdram_ok && !wide_ok && !cow_copy_done;
wire pf_start = !pf_active && pf_pending && pf_safe;
wire gfx_line_refill = !rst && !pf_active && !pf_start && gfx_line_safe && sdram_ok &&
      (st==SRCb || st==CPb || st==A8Cb || st==A8Sb);
wire ready_push = !rst && pf_active && pf_st==PF_WREL && !wide_ok && pre_done;
wire ready_pop = !rst && !pf_active && !pf_start && st==IDLE && ready_count!=0;
wire [3:0] ready_ra=ready_rp+{3'b0,ready_pop};
wire [14:0] ready_in={pf_slot,pre_idx};
always @(posedge clk) begin
    if(ready_push)ready_mem[ready_wp]<=ready_in;
    ready_q<=ready_mem[ready_ra];
    ready_bypass<=ready_push && ready_wp==ready_ra;
    // P647: bypass payload is only consumed when ready_bypass is valid.
    ready_bypass_q<=ready_in;
end
// Shared prefetch read address/word mux; L0A/B=0/1, L1A/B=2/3,
// L2A/B=4/5. Odd states use the held memory ACK address and data.
// Selection is combinational and does not change existing state latency.
wire [26:2] pf_word = CRAM_BASE[26:2]+{3'd0,pre_lp}
                        + {23'd0,pf_st[2:1]};
wire [31:0] pf_cached_word = pickline(pre_line,pf_word[3:2]);
wire [31:0] pf_ack_word = pickline(sdram_line_data,sdram_addr[3:2]);
wire [31:0] pf_read_word = pf_st[0] ? pf_ack_word : pf_cached_word;
// Explicit common transaction predicates. No change to state transitions,
 // acknowledgement ownership, or byte lane write masks.
wire pf_cached_hit = pre_line_valid && pre_line_addr==pf_word[26:4];
wire pf_ack_line = pf_active && sdram_ok &&
                   (pf_st==PF_L0B || pf_st==PF_L1B || pf_st==PF_L2B);
wire pf_word0_load = pf_active && ((pf_st==PF_L0A && pf_cached_hit) ||
                                  (pf_st==PF_L0B && sdram_ok));
wire pf_word1_load = pf_active && ((pf_st==PF_L1A && pf_cached_hit) ||
                                  (pf_st==PF_L1B && sdram_ok));
wire pf_wide_load = pf_active && ((pf_st==PF_L2A && pf_cached_hit) ||
                                 (pf_st==PF_L2B && sdram_ok));
wire pp_wide_load = !pf_active && !pf_start && st==PPDATA && sdram_ok;
wire byte_wide_load = !pf_active && !pf_start && st==EMIT && WIDE_WRITE;
// Shared aligned full-line repeat fill (tested mode2 and mode3 predicates, factored).
wire repeat_line_common = WIDE_WRITE && st==EMIT && !cpmode && !spill_active &&
    xdsn==16'hffff && dest[3:0]==0 && dest[22:4]!=19'h7ffff && len>=25'd16;
wire mode2_repeat_line = repeat_line_common && cmd==3'd2 && !altmode && inrle && rle>=6'd15;
wire mode3_repeat_line = repeat_line_common && cmd==3'd3 && altmode && !a8fin && a8rle>=8'd15;
wire repeat_line = mode2_repeat_line || mode3_repeat_line;
// M3 isolated half-line repeat; keep full16 priority and all fallback guards.
// Low half cannot cross declared length into the spill/COW path.
wire mode2_repeat_half = dma_accel_policy[1] && !repeat_line && WIDE_WRITE && st==EMIT &&
    cmd==3'd2 && !altmode && !cpmode && inrle && !spill_active &&
    dest[2:0]==0 && dest[22:4]!=19'h7ffff && len>=25'd8 && rle>=6'd7 &&
    (dest[3] ? (xdsn==16'hffff || xdsn==16'h00ff) :
     (xdsn==16'hffff && (len>25'd8 || rle==6'd7)));
// Isolated raw command-0 fast path. The existing immutable, aligned,
// matching line-cache contract is the ONLY bulk payload source. Exclude
// the final Character-RAM line so legacy raw wrap behavior stays untouched.
wire raw_line_possible = dma_accel_policy[0] && WIDE_WRITE && cpmode && cmd==3'd0 &&
    !altmode && !inrle && !spill_active &&
    CRAM_BASE[3:0]==0 && CRAM_BASE<=27'h780_0000 &&
    len>=25'd16 && src[3:0]==0 && dest[3:0]==0 &&
    dest[22:4]!=19'h7ffff && xdsn==16'hffff && gfx_line_safe;
wire raw_line_valid = raw_line_possible && gfx_source_hit && gfx_use_line;
wire raw_entry_hit = st==CPa && raw_line_valid;
wire raw_entry_ack = st==CPb && raw_line_possible && sdram_ok;
// CPRAW revalidates pre_line after prefetch ownership changes and waits
// for every held ACK to release before presenting a new wide transaction.
// Production ties sdram_ok and wide_ok to the same lane acknowledgement.
wire raw_line_load = !rst && !pf_active && !pf_start &&
    st==CPRAW && raw_line_valid && pf_safe;
// P647: pre_line_valid, prefetch state and all write controls retain
// original reset. Data/address are newly captured before any valid use.
always @(posedge clk) begin
  if(pf_ack_line || gfx_line_refill) pre_line<=sdram_line_data;
  if(pf_ack_line) pre_line_addr<=sdram_addr[26:4];
end
always @(posedge clk)begin
  if(pf_word0_load) pre_d1<=pf_read_word;
  if(pf_word1_load) pre_d2<=pf_read_word;
end
// P780X6: mux selection depends on ownership, not late ACK/hit.
// pf_wide_load implies pf_active; pp_wide_load implies !pf_active.
// The unchanged bulk write enable guarantees equivalent written payload.
// Encode once so each bit can use a four-input mux with two select bits.
wire [1:0] wide_sel = pf_active ? 2'd0 : st==EMIT ? 2'd1 :
                      st==CPRAW ? 2'd2 : 2'd3;
wire [127:0] pf_payload = {pre_d1,pre_d2,pf_read_word,32'd0};
genvar wide_lane;
generate for(wide_lane=0;wide_lane<16;wide_lane=wide_lane+1)begin:wide_lane_write
  localparam [3:0] BYTE_INDEX=wide_lane;
  // Exact same per-word lane XOR as scalar pickbyte/pickline. Constant
  // wiring, no variable permuter; all lanes in one immutable source line.
  localparam [3:0] RAW_BYTE_INDEX=BYTE_INDEX ^ {2'b00,2'd`CPS3_GFXXOR};
  always @(posedge clk)begin
    // Reset still clears wide_wr/byte mask; invalid payload may change.
    // A bulk ACK only controls the write enable, never the byte data select.
    // On an enabled byte write, ownership is !pf_active and st is EMIT;
    // on an enabled bulk write, ownership is pf_active or st is PPDATA.
    if(pf_wide_load || pp_wide_load || raw_line_load ||
       (byte_wide_load && (dest[3:0]==BYTE_INDEX || repeat_line ||
          (mode2_repeat_half && dest[3]==BYTE_INDEX[3]))))
        case (wide_sel)
          2'd0: wide_din[127-wide_lane*8 -: 8] <= pf_payload[127-wide_lane*8 -: 8];
          2'd1: wide_din[127-wide_lane*8 -: 8] <= obyte;
          2'd2: wide_din[127-wide_lane*8 -: 8] <= pre_line[127-RAW_BYTE_INDEX*8 -: 8];
          default: wide_din[127-wide_lane*8 -: 8] <= sdram_line_data[127-wide_lane*8 -: 8];
        endcase
  end
end endgenerate

wire [22:0] pf_cmdline = CMD_BASE[26:4]
                         + {{(19-CMD_AW){1'b0}},pf_slot,pre_idx};
wire [24:0] run_cmdword = CMD_BASE[26:2]
                          + {{(19-CMD_AW){1'b0}},run_slot,run_idx,2'b00};
assign list_busy = go || pf_pending || pf_active || &slot_used;
assign busy = st!=IDLE;
assign work = busy || ready_count!=0 || pf_pending || pf_active ||
              |slot_used || go;
assign queue_pending = ready_count;

// P793A19: keep late lane ACK in the source-address write enable only.
// All data selection is made by the already-held decoder state. This
// avoids the ACK-qualified data mux across the 27-bit source counter.
wire a19_src_fetch = st==SRCa || st==CPa || st==A8Ca || st==A8Sa ||
                     st==SRCb || st==CPb || st==A8Cb || st==A8Sb;
wire a19_src_advance = a19_src_fetch &&
     ((gfx_fetch_request && gfx_source_hit) ||
      (!gfx_fetch_request && sdram_ok)) &&
     !(raw_entry_hit || raw_entry_ack);
wire [26:0] a19_cmd_src = ({1'b0,cmd_q[25:0]} << 1) - 27'h0400000;
// Existing late ACK still controls enable, not data selection. The held
// CPRAW state selects the complete-line advance; a raw entry consumes
// no source bytes until the full line's existing write buffer is sealed.
wire [26:0] a19_src_data = st==CMDUSE ? a19_cmd_src :
                          st==CPRAW ? (src+27'd16) : (src+27'd1);
always @(posedge clk) begin
    if(!rst && !pf_active && !pf_start) begin
        if(raw_entry_ack) begin
            // CPb just refilled the source tag and held src unchanged.
            gfx_line_match_q <= 1'b1;
        end else if(st==CMDUSE || a19_src_advance || raw_line_load) begin
            src <= a19_src_data;
            // Full aligned raw line advances beyond its old cached tag.
            if(st==CMDUSE) gfx_line_match_q <= (gwaddr[24:2]==a19_cmd_src[26:4]);
            else if(st==CPRAW) gfx_line_match_q <= 1'b0;
            else gfx_line_match_q <= (src[3:0]!=4'hf);
        end
    end
end

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        st<=IDLE; table_pair_second<=0; tc_valid<=0;
        sdram_rd<=0; sdram_wr<=0; sdram_dsn<=4'hf;
        wide_wr<=0; wide_dsn<=16'hffff;
        dbg_test<=0; gwok<=0; gw_line_valid<=0; rle_fin<=0; pp_tbl_valid<=0; pp_dest_ok<=0;
        dbg_pf_target<=0; dbg_pf_index<=0; dbg_pf_cmp<=0; dbg_pf_sig<=0;
        wdsn<=4'hf; xdsn<=16'hffff;
        cow_copy_req<=0; cow_copy_tile<=0;
        pf_pending<=0; pf_active<=0; pf_st<=PF_L0A;
        pre_line_valid<=0; pre_done<=0;
        slot_used<=0; ready_rp<=0; ready_wp<=0; ready_count<=0;
        pf_slot<=0; run_slot<=0; pre_idx<=0; run_idx<=0; run_last<=0;
    end else begin
        // Sample on each raw fetch cycle. Only the accepting cycle can enter
        // EMIT. Waiting data has no consumer, including during prefetch.
        if (st==CPa || st==CPb) obyte<=gfx_fetch_byte;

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
            // Shared line belongs to command copier; keep original word
            // cache/tag/valid intact, including out-of-range/mutable sources.
            gw_line_valid <= 0;
            pf_pending <= 0;
            pf_active  <= 1;
            pf_st      <= PF_L0A;
            pre_lp     <= pf_list;
            pre_idx    <= 0;
            pre_line_valid <= 0;
        end

        if( pf_active ) case( pf_st )
        PF_L0A: begin
            if( pre_line_valid && pre_line_addr==pf_word[26:4] ) begin

                if( pre_idx==9'd35 )
                    dbg_pf_sig<=pf_read_word;
                pf_st<=PF_L1A;
            end else begin
                sdram_addr<=pf_word;
                sdram_rd<=1; pf_st<=PF_L0B;
            end
        end
        PF_L0B: if(sdram_ok) begin

            pre_line_valid<=1;

            sdram_rd<=0;
            if( pre_idx==9'd35 )
                dbg_pf_sig<=pf_read_word;
            pf_st<=PF_L1A;
        end
        PF_L1A: begin
            if( pre_line_valid && pre_line_addr==pf_word[26:4] ) begin

                if( pre_idx==9'd35 )
                    dbg_pf_sig<=dbg_pf_sig ^
                        rol7(pf_read_word);
                pf_st<=PF_L2A;
            end else begin
                sdram_addr<=pf_word;
                sdram_rd<=1; pf_st<=PF_L1B;
            end
        end
        PF_L1B: if(sdram_ok) begin

            pre_line_valid<=1;

            sdram_rd<=0;
            if( pre_idx==9'd35 )
                dbg_pf_sig<=dbg_pf_sig ^
                    rol7(pf_read_word);
            pf_st<=PF_L2A;
        end
        PF_L2A: begin
            if( pre_line_valid && pre_line_addr==pf_word[26:4] ) begin
                sdram_rd<=0;
                wide_addr <= pf_cmdline;
                wide_dsn  <= 16'h0000;
                pre_done  <= pre_d1[24] || pre_idx==CMD_LAST;
                if( pre_idx==9'd35 ) begin
                    dbg_pf_sig <= dbg_pf_sig ^
                        rol13(pf_read_word);
                    dbg_pf_cmp <= {
                        pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                            pf_read_word==32'h005f4c18,
                        pre_d1==32'h0040001f && pre_d2==32'h00074800,
                        1'b1
                    };
                end
                if( pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                    pf_read_word==32'h005f4c18 ) begin
                    dbg_pf_target <= 1;
                    dbg_pf_index  <= pre_idx[7:0];
                end
                pf_st <= PF_WRA;
            end else begin
                sdram_addr<=pf_word;
                sdram_rd<=1; pf_st<=PF_L2B;
            end
        end
        PF_L2B: if(sdram_ok) begin
                sdram_rd <= 0;

                pre_line_valid<=1;
                wide_addr <= pf_cmdline;
                wide_dsn  <= 16'h0000;
                pre_done  <= pre_d1[24] || pre_idx==CMD_LAST;
                if( pre_idx==9'd35 )
                    // Latched by main at the end of this prefetch:
                    // {full record, d1+d2 prefix, index 35 was read}.
                    // Stages avoid losing the focal event between screenshots.
                    begin
                    dbg_pf_sig <= dbg_pf_sig ^
                        rol13(pf_read_word);
                    dbg_pf_cmp <= {
                        pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                            pf_read_word==
                                32'h005f4c18,
                        pre_d1==32'h0040001f && pre_d2==32'h00074800,
                        1'b1
                    };
                    end
                if( pre_d1==32'h0040001f && pre_d2==32'h00074800 &&
                    pf_read_word==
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
            {run_slot,run_last} <= ready_head;
            ready_rp  <= ready_rp+1'b1;
            ready_count <= ready_count-1'b1;
            run_idx<=0; gwok<=0; gw_line_valid<=0; tc_valid<=0; wdsn<=4'hf; xdsn<=16'hffff;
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
            st   <= DEC;
        end

        DEC: begin
            lastn<=0; inrle<=0; ftab<=0; cpmode<=0; altmode<=0; tc_valid<=0;
            spill_active<=0;
            dbg_test <= d1;
            if( d1[24] ) st<=FIN;                            // 0x01000000 end
            else begin
                cmd <= d1[23:21];
                pp_dest_ok <= !d1[20] && dest[2:0]==0 && !pp_dest_sum_dec[20];
                len <= ({4'd0,d1[20:0]}+25'd1)<<3;           // ((dat1&0x1fffff)+1)<<3
                case( d1[23:21] )
                    3'd4: begin tbl<=src; pp_tbl_valid<=1; st<=NXT; end // set table
                    3'd2: begin cmd_q[7]<=0; st<=WIDE_WRITE && pp_enable && pp_tbl_valid && dest[3:0]==0 ? PPLOOK : SRCa; end // 6bpp
                    3'd3: begin                               // 8bpp
                        altmode<=1; last8<=16'hfffe; last82<=16'hffff;
                        a8idx<=0; a8fin<=0; st<=A8Ca;
                    end
                    3'd0: begin cpmode<=1; st<=CPa; end       // uncompressed copy
                    default: st<=NXT;                         // unknown: skip
                endcase
            end
        end

        // P304 experimental exact-key fast path. Reuses existing wide_din, xline,
        // xdsn, ba, len, dest, read/write ports and snapshot arbitration.
        PPLOOK: if(!sdram_ok && !wide_ok) begin
            if(!pp_dest_ok || pp_image_bytes<pp_payload_base) st<=SRCa;
            else begin
                sdram_addr<=PP_BASE[26:2]+25'd16+{11'd0,pp_hash,2'b00};
                sdram_rd<=1; st<=PPDISP;
            end
        end
        PPDISP: if(sdram_ok) begin
            sdram_rd<=0;
            if((pp_compact&&sdram_line_data[127:11]==0)||(!pp_compact&&sdram_line_data[127:13]==0)) begin
                ba<=PP_BASE+pp_dir_base+{10'd0,(pp_hash2 ^ sdram_line_data[12:0]),4'b0};
                st<=PPDIR;
            end else st<=PPMISS;
        end
        PPDIR: if(!sdram_ok && !wide_ok) begin
            sdram_addr<=ba[26:2]; sdram_rd<=1; st<=PPKEY;
        end
        PPKEY: if(sdram_ok) begin
            sdram_rd<=0;
            if(sdram_line_data[127:96]=={5'd0,src} &&
               sdram_line_data[95:64]=={5'd0,tbl} &&
               sdram_line_data[63:32]=={7'd0,len} &&
               pp_offset>={8'd0,pp_payload_base} && pp_offset[3:0]==0 &&
               pp_payload_ok) begin
                ba<=PP_BASE+pp_offset[26:0]; st<=PPREAD;
            end else st<=PPMISS;
        end
        PPMISS: if(!sdram_ok && !wide_ok) st<=SRCa;
        PPREAD: if(!sdram_ok && !wide_ok) begin
            sdram_addr<=ba[26:2]; sdram_rd<=1; st<=PPDATA;
        end
        PPDATA: if(sdram_ok) begin
            sdram_rd<=0; xline<=dest[22:4];
            xdsn<=len==25'd8 ? 16'h00ff : 16'h0000; st<=PPWRITE;
        end
        PPEND: if(!sdram_ok && !wide_ok) st<=NXT;
        // ---- 6bpp source byte (read cache) ----
        SRCa, CPa, A8Ca, A8Sa, SRCb, CPb, A8Cb, A8Sb: begin
            if ((gfx_fetch_request && gfx_source_hit) ||
                (!gfx_fetch_request && sdram_ok)) begin
                if(!gfx_fetch_request) begin
                    gw_word<=sdram_data; gwaddr<=src[26:2]; gwok<=1;
                    gw_line_valid<=gfx_line_safe; sdram_rd<=0;
                end
                case(st)
                    CPa, CPb: begin
                        if(raw_entry_hit || raw_entry_ack) st<=CPRAW;
                        else begin inrle<=0; st<=EMIT; end
                    end
                    A8Ca, A8Cb: begin ctrl8<=gfx_fetch_byte; a8idx<=0; st<=A8Sa; end
                    A8Sa, A8Sb: begin cur<=gfx_fetch_byte; st<=A8DIS; end
                    default: begin cur<=gfx_fetch_byte; st<=DIS; end
                endcase
            end else if(gfx_fetch_request) begin
                sdram_addr<=GFX_BASE[26:2]+src[26:2]; sdram_rd<=1;
                case(st)
                    CPa: st<=CPb;
                    A8Ca: st<=A8Cb;
                    A8Sa: st<=A8Sb;
                    default: st<=SRCb;
                endcase
            end
        end
        CPRAW: begin
            // A command prefetch may have taken pre_line while decoder
            // paused. Re-enter the unchanged scalar path if it is invalid.
            if(!raw_line_valid) st<=CPa;
            else if(raw_line_load) begin
                xline<=dest[22:4]; xdsn<=16'h0000;
                dest<=dest+23'd16; len<=len-25'd16;
                flush_to<=len==25'd16;
                st<=FLUSH;
            end
        end
        DIS: if(cur[7]) begin ftab<=1; thalf<=0; ba<=tbl+({20'd0,cur[6:0]}<<1); st<=TBLa; end
             // cur is already registered. Only known direct literals may skip PRC.
             else if(cur[7:6]==2'b00) begin
                 pb<=cur; ftab<=0; lastn<=cur; inrle<=0; obyte<=cur; rle_fin<=0; st<=EMIT;
             end
             else       begin pb<=cur; ftab<=0; st<=PRC; end
        TBLa, A8Ta: begin
            // The tag decision is separate from data selection to avoid
            // placing the wide byte mux after the tag/ACK compare in one cycle.
            // If an ACK is still high use the original transaction path.
            if(tc_hit && !sdram_ok && !wide_ok &&
               !sdram_rd && !sdram_wr && !wide_wr && !cow_copy_req && !cow_copy_done)
                st<=TBLHIT;
            else begin
                sdram_addr<=GFX_BASE[26:2]+(gfx_table_byte_addr>>2);
                sdram_rd<=1; st<=st==TBLa?TBLb:A8Tb;
            end
        end
        TBLHIT: begin
            // ba and thalf are held in this state, including prefetch stalls.
            // Exactly the same two byte lanes as the original even-pair ACK.
            pb<=pickbyte(tc_word_selected,ba[1:0]^2'd`CPS3_GFXXOR);
            table_pair_second<=pickbyte(tc_word_selected,ba[1:0]^2'd`CPS3_GFXXOR^2'd1);
            st<=altmode?A8P:PRC;
        end
        TBLb, A8Tb: if(sdram_ok) begin
            pb<=pickbyte(sdram_data,gfx_table_byte_addr[1:0]^2'd`CPS3_GFXXOR);
            if(!ba[0] && ((st==TBLb && !thalf) || (st==A8Tb && !a8half)))
                table_pair_second<=pickbyte(sdram_data,gfx_table_byte_addr[1:0]^2'd`CPS3_GFXXOR^2'd1);
            // Retain the original response even on a fill; reuse only when
            // the immutable, aligned word response can legally be held.
            if(st==TBLb) begin
                if(!tc_safe) begin tc_valid<=0; cmd_q[7]<=0; end
                else if(tc_second_bank) begin
                    cmd_q[51:32]<=sdram_data[31:12];
                    cmd_q[25:14]<=sdram_data[11:0];
                    cmd_q[13:8]<=ba[8:3];
                    cmd_q[7]<=1;
                end else begin tc_valid<=1; tc_word<=sdram_data; tc_tag<=ba[8:2]; end
            end else begin
                // A8Tb: NG mode3 only uses bank0. Never invalidate/write cmd_q bank1 or RLE state here.
                tc_valid<=tc_safe;
                if(tc_safe) begin tc_word<=sdram_data; tc_tag<=ba[8:2]; end
            end
            sdram_rd<=0; st<=st==TBLb?PRC:A8P;
        end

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
            if(repeat_line) begin
                xline<=dest[22:4];
                xdsn<=16'h0000;
                dest<=dest+23'd16;
                len<=len-25'd16;
                if(mode3_repeat_line) begin
                    if(len==25'd16) a8fin<=1;
                    a8rle<=a8rle-8'd15;
                end else begin
                    rle<=rle-6'd15;
                end
                flush_to<=0;
                st<=FLUSH;
            end else if(mode2_repeat_half) begin
                if(xdsn==16'hffff) xline<=dest[22:4];
                xdsn<=xdsn & (dest[3] ? 16'hff00 : 16'h00ff);
                dest<=dest+23'd8;
                len<=len-25'd8;
                if(dest[3]) begin
                    // Line boundary: ADV consumes the next RLE byte after ACK.
                    rle<=rle-6'd7;
                    flush_to<=0;
                    st<=FLUSH;
                end else if(rle==6'd7) begin
                    rle<=0;
                    st<=ADV;
                end else begin
                    // Non-boundary continuing repeat.
                    rle<=rle-6'd8;
                    obyte<={2'b0,lastn[5:0]};
                    st<=EMIT;
                end
            end else begin
            if( WIDE_WRITE ) begin
                if( xdsn==16'hffff ) xline<=dest[22:4];
                case( dest[3:0] )
                    4'h0: begin xdsn[15]<=0; end
                    4'h1: begin xdsn[14]<=0; end
                    4'h2: begin xdsn[13]<=0; end
                    4'h3: begin xdsn[12]<=0; end
                    4'h4: begin xdsn[11]<=0; end
                    4'h5: begin xdsn[10]<=0; end
                    4'h6: begin xdsn[ 9]<=0; end
                    4'h7: begin xdsn[ 8]<=0; end
                    4'h8: begin xdsn[ 7]<=0; end
                    4'h9: begin xdsn[ 6]<=0; end
                    4'ha: begin xdsn[ 5]<=0; end
                    4'hb: begin xdsn[ 4]<=0; end
                    4'hc: begin xdsn[ 3]<=0; end
                    4'hd: begin xdsn[ 2]<=0; end
                    4'he: begin xdsn[ 1]<=0; end
                    4'hf: begin xdsn[ 0]<=0; end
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
                rle<=rle-6'd1; st<=EMIT;
            end
            else if( altmode && a8rle!=8'd0 ) begin
                a8rle<=a8rle-8'd1; st<=EMIT;
            end
            else if (WIDE_WRITE && !altmode && !inrle && !cpmode && (!ftab || thalf))
                    // Mode 2 literal with no second table byte. The guards
                    // above retain the last byte, flush, wrap and COW paths.
                    st<=SRCa;
                else                                   st<=ADV;                             // fetch/advance
            end
        end
        FLUSH, PPWRITE: if(st==FLUSH || (!sdram_ok && !wide_ok)) begin
            if( WIDE_WRITE ) begin
                wide_addr <= CRAM_BASE[26:4]+{4'd0,xline};
                wide_dsn<=xdsn; wide_wr<=1;
            end else begin
                sdram_addr<=CRAM_BASE[26:2]+{4'd0,wword};
                sdram_din <=wbuf; sdram_dsn<=wdsn; sdram_wr<=1;
            end
            st<=st==PPWRITE ? PPWACK : FLUSHw;
        end
        FLUSHw, PPWACK: if(st==PPWACK ? wide_ok : (WIDE_WRITE ? wide_ok : sdram_ok)) begin
            wide_wr<=0; wide_dsn<=16'hffff; xdsn<=16'hffff;
            if(st==PPWACK) begin
                if(len<=25'd16) st<=PPEND;
                else begin len<=len-25'd16; dest<=dest+23'd16; ba<=ba+27'd16; st<=PPREAD;end
            end else begin
                sdram_wr<=0; sdram_dsn<=4'hf; wdsn<=4'hf;
                st <= flush_to ? NXT : ADV;
            end
        end
        ADV: begin
            if( altmode ) begin
                if( COW_ENABLE && a8rle!=8'd0 &&
                    ((!spill_active && a8fin) ||
                     ( spill_active && dest[7:0]==8'd0)) ) begin
                    cow_copy_tile<=dest[22:8]; cow_copy_req<=1;
                    spill_active<=1; st<=COWW;
                end else if( a8rle!=8'd0 ) begin
                    a8rle<=a8rle-8'd1; st<=EMIT;
                end else st<=A8POST;
            end
            else if( inrle && rle!=6'd0 ) begin
                if( COW_ENABLE &&
                    ((!spill_active && rle_fin && len==0) ||
                     ( spill_active && dest[7:0]==8'd0)) ) begin
                    cow_copy_tile<=dest[22:8]; cow_copy_req<=1;
                    spill_active<=1; st<=COWW;
                end else begin
                    rle<=rle-6'd1; st<=EMIT;
                end
            end
            else if( inrle && rle_fin ) begin
                // A run ending exactly on a combine boundary was already
                // flushed by EMIT; do not issue an all-masked extra write.
                if( WIDE_WRITE ? xdsn==16'hffff : wdsn==4'hf ) st<=NXT;
                else begin flush_to<=1'b1; st<=FLUSH; end
            end
            else if( ftab && !thalf ) begin
                thalf<=1;
                if(ba[0]) st<=TBLa;
                else begin pb<=table_pair_second; st<=PRC; end
            end
            else if( cpmode )         st<=CPa;
            else                      st<=SRCa;
        end

        COWW: if(cow_copy_done) begin
            cow_copy_req<=0;
            if( altmode ) begin
                a8rle<=a8rle-8'd1;
                
            end else begin
                rle<=rle-6'd1;
                
            end
            st<=EMIT;
        end

        // ---- uncompressed copy (cmd 0), read cache ----
        A8DIS: begin
            if( ctrl8[7] ) begin
                a8tab<=1; a8half<=0;
                ba<=tbl+({20'd0,cur[6:0]}<<1); st<=A8Ta;
            // Known direct literal and non-repeat history: execute A8P's literal arm here.
            end else if(ctrl8[7]==1'b0 && last8!=last82) begin
                a8tab<=0; pb<=cur; last82<=last8; last8<={8'd0,cur};
                obyte<=cur; a8rle<=0; st<=EMIT;
            end else begin
                a8tab<=0; pb<=cur; st<=A8P;
            end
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
                a8half<=1;
                if(ba[0]) st<=A8Ta;
                else begin pb<=table_pair_second; st<=A8P; end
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
            tc_valid<=0;
            if( run_idx>=run_last ) st<=FIN;
            else begin run_idx<=run_idx+1'b1; st<=CMDLOAD; end
        end
        FIN: begin slot_used[run_slot]<=0; tc_valid<=0; st<=IDLE; end
        default: begin tc_valid<=0; st<=IDLE; end
        endcase
    end
end

endmodule
