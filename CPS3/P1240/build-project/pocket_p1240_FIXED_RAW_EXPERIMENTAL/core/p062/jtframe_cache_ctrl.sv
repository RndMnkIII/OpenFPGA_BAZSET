/*  This file is part of JTFRAME.
    JTFRAME program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JTFRAME program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JTFRAME.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 2.2
    Date: 16-4-2026 */

module jtframe_cache_ctrl #(parameter
    BLOCKS  =    8,
    BLKSIZE = 1024,
    AW      =   24,
    DW      =    8,
    ENDIAN  =    0,
    EW      =   24,
    AW0     = DW==128 ? 4 : DW==64 ? 3 : DW==32 ? 2 : DW==16 ? 1 : 0,
    INDEX_HASH = 0,
    CPU_PLRU = 0,
    MW      = DW >> 3,
    // localparams. Do Not Modify
    WAYS      = BLOCKS < 4 ? BLOCKS : 4,
    SETS      = BLOCKS / WAYS,
    BW        = BLOCKS < 2 ? 1 : $clog2(BLOCKS),
    UBYTES    = DW >> 3,
    DEPTH     = BLKSIZE / UBYTES,
    OFF_BITS  = DEPTH < 2 ? 0 : $clog2(DEPTH),
    OFFW      = OFF_BITS < 1 ? 1 : OFF_BITS,
    UW        = AW - AW0,
    WAY_BITS  = WAYS < 2 ? 0 : $clog2(WAYS),
    WAYW      = WAY_BITS < 1 ? 1 : WAY_BITS,
    SET_BITS  = SETS < 2 ? 0 : $clog2(SETS),
    SETW      = SET_BITS < 1 ? 1 : SET_BITS,
    TAG_BITS  = UW - OFF_BITS - SET_BITS,
    TAGW      = TAG_BITS < 1 ? 1 : TAG_BITS,
    WORDS     = BLKSIZE >> 1,
    WW        = WORDS < 2 ? 1 : $clog2(WORDS),
    BLKBYTEW  = BLKSIZE < 2 ? 1 : $clog2(BLKSIZE),
    RAM_BYTEW = BW + BLKBYTEW
)(
    input                   rst,
    input                   clk,

    input      [AW-1:AW0]   addr,
    output reg [DW-1:0]     dout,
    input      [DW-1:0]     din,
    input                   rd,
    input                   wr,
    input      [MW-1:0]     wdsn,
    output reg              ok,
    input                   flush,
    output reg              flushing,
    output reg              flush_done,
    input                   invalidate,
    output reg              invalidating,
    output reg              invalidate_done,

    output     [EW-1:1]     ext_addr,
    input      [15:0]       ext_din,
    output     [15:0]       ext_dout,
    output                  ext_rd,
    output                  ext_wr,
    input                   ext_ack,
    input                   ext_dst,
    input                   ext_dok,
    input                   ext_rdy,

    input      [127:0]      req_q,
    input      [127:0]      stream_q,
    output     [RAM_BYTEW-1:0] req_addr,
    output reg [15:0]       req_we,
    output reg [127:0]      req_wdata,
    output     [RAM_BYTEW-1:0] stream_addr,
    output reg [15:0]       stream_we,
    output reg [127:0]      stream_wdata,
    output     [SETW-1:0]   tag_rd_set,
    output     [SETW-1:0]   lookup_set,
    output     [TAGW-1:0]   lookup_tag,
    output reg              tag_clear_en,
    output reg [SETW-1:0]   clr_set,
    output reg              tag_update_en,
    output reg [SETW-1:0]   tag_write_set_n,
    output reg [WAYW-1:0]   tag_update_way_n,
    output reg              tag_update_valid_n,
    output reg              tag_update_dirty_n,
    output reg [TAGW-1:0]   tag_update_tag_n,
    output reg              tag_advance_en,
    output reg [SETW-1:0]   tag_advance_set_n,
    output reg [WAYW-1:0]   tag_advance_way_n,
    output     [WAYW-1:0]   tag_scan_way,
    input                   scan_valid_now,
    input                   scan_dirty_now,
    input      [TAGW-1:0]   scan_tag_now,
    input      [BW-1:0]     scan_blk_now,
    input                   hit_now,
    input      [WAYW-1:0]   hit_way_now,
    input      [BW-1:0]     hit_blk_now,
    input      [WAYW-1:0]   victim_way_now,
    input      [BW-1:0]     victim_blk_now,
    input                   victim_dirty_now,
    input      [TAGW-1:0]   victim_tag_now,

    output reg [4:0]        st,
    output reg              fill_tail_seen,
    output reg [BW-1:0]     blk_l,
    output reg [OFFW-1:0]   req_off_l,
    output reg [WW-1:0]     stream_word,
    output reg [127:0]      wb_q,
    output reg [RAM_BYTEW-1:0] req_ram_addr_l,
    output reg [RAM_BYTEW-1:0] stream_ram_addr_l,
    output                  miss_busy,
    output                  fill_done,
    output     [WW-1:0]     fill_word
);

localparam integer HALF_PER_WORD = DW < 16 ? 1 : DW >> 4;
localparam integer HALF_SHIFT    = HALF_PER_WORD < 2 ? 0 : $clog2(HALF_PER_WORD);
localparam integer STREAM_AW0    = DW == 8 ? 1 : AW0;

localparam [WW-1:0] LAST_WORD = WW'(WORDS-1);
localparam [SETW-1:0] LAST_SET = SETW'(SETS-1);
localparam [WAYW-1:0] LAST_WAY = WAYW'(WAYS-1);

localparam [4:0] S_INIT_CLEAR    = 5'd0,
                 S_IDLE          = 5'd1,
                 S_LOOKUP        = 5'd2,
                 S_RD_RESP       = 5'd3,
                 S_WR_COMMIT     = 5'd4,
                 S_WB_PRIME      = 5'd5,
                 S_WB_REQ        = 5'd6,
                 S_WB_STREAM     = 5'd7,
                 S_WB_GAP        = 5'd8,
                 S_FILL_REQ      = 5'd9,
                 S_FILL_STREAM   = 5'd10,
                 S_POSTFILL_WAIT = 5'd11,
                 S_FILL_WB_WAIT  = 5'd12,
                 S_FILL_WB_PRIME = 5'd13,
                 S_FLUSH_WAIT    = 5'd14,
                 S_FLUSH_CHECK   = 5'd15,
                 S_FLUSH_ADVANCE = 5'd16,
                 S_INVAL_CLEAR   = 5'd17,
                 S_LOOKUP_DECIDE = 5'd18,
                 S_WB_LOAD       = 5'd19;

reg              fill_after_wb, fill_wb_prime_wait;
reg              req_wr_l;
reg              flush_rd_resp_l;
reg              req_take, flush_take, invalidate_take;
reg [AW-1:AW0]   req_addr_l;
reg [TAGW-1:0]   req_tag_l;
reg [SETW-1:0]   req_set_l;
reg [SETW-1:0]   flush_set_l;
reg [DW-1:0]     req_din_l;
reg [MW-1:0]     req_wdsn_l;
reg [WAYW-1:0]   way_l;
reg [WAYW-1:0]   flush_way_l;
reg [TAGW-1:0]   victim_tag_l;
reg [BW-1:0]     flush_rd_blk_l;
reg [OFFW-1:0]   flush_rd_off_l;

reg              req_load_addr, stream_load_addr;
reg [RAM_BYTEW-1:0] req_addr_n, stream_addr_n;
`ifdef SIMULATION
real             ext_total_read_kb;
`endif

wire            req_valid, req_pending, req_wr;
wire            flush_start, invalidate_start, block_normal_req;
wire            req_cache_init_busy = st == S_INIT_CLEAR;
wire            flush_rd_pending, flush_rd_lookup, flush_rd_resp;
wire [SETW-1:0] flush_rd_set;
wire            flush_rd_tag_wr_conflict = tag_update_en &&
                                                tag_write_set_n == flush_rd_set;
wire            flush_rd_can_lookup = flushing & flush_rd_pending &
                                      (st == S_WB_PRIME ||
                                       st == S_WB_REQ ||
                                       st == S_WB_STREAM ||
                                       st == S_WB_GAP) &
                                      ~flush_rd_tag_wr_conflict;
wire            flush_rd_hit = hit_now;
wire            fill_stream_dok = ext_dok;
 // Read-only early row overlap only on the two separately verified exact geometries.
 localparam RDCHAR_TAIL_LOW_FAST = DW==128 && BLKSIZE==32 && BLOCKS==512 && INDEX_HASH==2;
 localparam CPU_TAIL_FAST = DW==32 && BLKSIZE==16 && BLOCKS==1024 && INDEX_HASH==0 && ENDIAN==1 && CPU_PLRU;
 wire postfill_tail_complete = st==S_FILL_STREAM && fill_stream_dok && ext_rdy &&
       !fill_tail_seen && stream_word==LAST_WORD && !req_wr_l;
 wire rdchar_tail_low = RDCHAR_TAIL_LOW_FAST && postfill_tail_complete && req_off_l=={OFFW{1'b0}};
 wire cpu_tail_early = CPU_TAIL_FAST && postfill_tail_complete && req_off_l!=OFFW'(3);
 wire postfill_early_read = rdchar_tail_low || cpu_tail_early;
// P780X5: capture complete-line eligibility with the already accepted
// request metadata. S_LOOKUP and S_WB_GAP consume only the settled flag.
reg full_line_replace;
wire [AW-1:AW0] front_req_addr;
wire [TAGW-1:0] front_req_tag;
wire [SETW-1:0] front_req_set;
wire [OFFW-1:0] front_req_off, flush_rd_off;
wire [DW-1:0]   front_req_din;
wire [MW-1:0]   front_req_wdsn;
// Use a fixed-width byte address before the region slice, including the
// generic parameter configurations that do not support character replacement.
wire [26:0] pocket_front_replace_address = 27'(front_req_addr) << AW0;
wire pocket_front_character_mapped =
    pocket_front_replace_address[26:23] == 4'hE ||
    pocket_front_replace_address[26:23] == 4'h1;
wire full_line_replace_d = AW==27 && AW0==4 && DW==128 && BLKSIZE==16 &&
                           req_wr && front_req_wdsn=={MW{1'b0}} &&
                           pocket_front_character_mapped;
always @(posedge clk) begin
    if (rst) full_line_replace <= 1'b0;
    else if(st==S_IDLE && req_valid) full_line_replace <= full_line_replace_d;
end
`ifdef SIMULATION
// Complete aligned character line, active-low mask all enabled. Restrict
// bypass to first-title explicitly mapped primary/shadow ranges so an invalid
// full-write miss still probes remap and faults BEFORE acknowledgement.
wire [26:0]     pocket_replace_address = 27'(req_addr_l) << AW0;
wire            pocket_character_mapped =
    (pocket_replace_address >= 27'h07000000 && pocket_replace_address < 27'h07800000) ||
    (pocket_replace_address >= 27'h00800000 && pocket_replace_address < 27'h01000000);
wire            p780x5_ref_full_line_replace = AW==27 && AW0==4 && DW==128 && BLKSIZE==16 &&
                                     req_wr_l && req_wdsn_l=={MW{1'b0}} && pocket_character_mapped;
always @(posedge clk) if(!rst && full_line_replace !== p780x5_ref_full_line_replace)
    $fatal(1,"P780X5 captured full-line eligibility diverged");
`endif

wire [TAGW-1:0] flush_rd_tag;
wire [RAM_BYTEW-1:0] req_wr_addr     = req_baddr(blk_l, req_off_l);
wire [RAM_BYTEW-1:0] stream_wr_addr  = stream_baddr(blk_l, stream_word);
wire [SETW-1:0] wb_set_l = flushing ? flush_set_l : req_set_l;

wire [AW-1:0]   fill_base_byte   = { line_base_uaddr(req_tag_l, req_set_l),    {AW0{1'b0}} };
wire [AW-1:0]   victim_base_byte = { line_base_uaddr(victim_tag_l, wb_set_l),  {AW0{1'b0}} };

// P1050: registered exact state predecode; update alongside every st
// transition, including reset, with the same destination expression and
// hold condition. This cuts state decode from external requests and address
// mux with no extra protocol cycle or qualified terminal-beat changes.
(* preserve *) reg [4:0] p1050_ext_phase;
function automatic [4:0] p1050_phase(input [4:0] state);
  p1050_phase = {state==S_WB_REQ || state==S_WB_STREAM,
                 state==S_FILL_REQ || state==S_FILL_WB_WAIT || state==S_FILL_WB_PRIME,
                 state==S_FILL_STREAM,state==S_WB_REQ,state==S_WB_STREAM};
endfunction
`ifdef SIMULATION
always @(posedge clk) if(!rst && p1050_ext_phase !== p1050_phase(st))
    $fatal(1,"P1050 exact external phase predecode diverged");
`endif
wire [AW-1:0]   ext_base_byte    = p1050_ext_phase[4] ?
                                   victim_base_byte : fill_base_byte;
wire [WW-1:0]   wb_half_idx      = DW >= 32 && st == S_WB_STREAM && stream_word != LAST_WORD ?
                                   stream_word + WW'(1) : stream_word;
wire [127:0]    rd_resp_word     = pack_data(req_q, req_off_l);
wire [127:0]    flush_rd_resp_word = pack_data(req_q, flush_rd_off_l);

assign miss_busy = st != S_IDLE;
assign fill_done = fill_tail_seen;
assign fill_word = stream_word;
assign req_addr  = req_addr_n;
 `ifdef SIMULATION
 always @(posedge clk) if(!rst && rdchar_tail_low) begin
    if(!req_load_addr || req_addr==stream_wr_addr || req_wr_l || !ext_rdy)
        $fatal(1,"rdchar tail unsafe early row read");
 end
 `endif
 `ifdef SIMULATION
 always @(posedge clk) if(!rst && cpu_tail_early) begin
    if(!req_load_addr || (req_addr[RAM_BYTEW-1:AW0]==stream_wr_addr[RAM_BYTEW-1:AW0]) ||
       req_wr_l || !ext_rdy || !(|stream_we) || (|req_we))
       $fatal(1,"CPU tail unsafe overlap: request/stream RAM row or retirement");
 end
 `endif
// P764: select the write address directly from the two qualified fill events.
wire stream_prime_write = st==S_FILL_WB_PRIME && !fill_wb_prime_wait;
wire stream_fill_write  = st==S_FILL_STREAM && fill_stream_dok && !fill_tail_seen;
wire stream_write_intent = stream_prime_write || stream_fill_write;
assign stream_addr = stream_write_intent ? stream_wr_addr :
                     stream_addr_n;
`ifdef SIMULATION
always @(posedge clk) if(!rst && (stream_write_intent !== (|stream_we)))
    $fatal(1,"P764 stream write intent/mask divergence");
`endif
assign tag_rd_set = st == S_IDLE && req_valid ? front_req_set :
                    flush_rd_can_lookup ? flush_rd_set :
                    st == S_IDLE && flush_start ? {SETW{1'b0}} :
                    flushing ? flush_set_l : req_set_l;
// CPU path only: align lookup metadata with the already synchronous tag
// read, eliminating the late flush/normal lookup mux from tag compare.
// No added latency, no changes to cache request/response/flush sequencing.
generate if (CPU_PLRU) begin: g_cpu_lookup_stage
    reg [SETW-1:0] lookup_set_q;
    reg [TAGW-1:0] lookup_tag_q;
    always @(posedge clk) begin
        if (rst) begin
            lookup_set_q <= {SETW{1'b0}};
            lookup_tag_q <= {TAGW{1'b0}};
        end else begin
            lookup_set_q <= tag_rd_set;
            lookup_tag_q <= st==S_IDLE && req_valid ? front_req_tag :
                            flush_rd_can_lookup ? flush_rd_tag : req_tag_l;
        end
    end
    assign lookup_set = lookup_set_q;
    assign lookup_tag = lookup_tag_q;
end else if (DW==128 && SETS==32 && BLKSIZE==16) begin : p1236_lane2_lookup_set
    // Carry the accepted set alongside the synchronous tag RAM read.
    // Only S_LOOKUP, S_FLUSH_CHECK and flush_rd_lookup consume this set;
    // intentionally do not change tag timing, state timing, or RAM requests.
    (* preserve *) reg [SETW-1:0] lookup_set_q;
    always @(posedge clk) begin
        if (rst) lookup_set_q <= {SETW{1'b0}};
        else    lookup_set_q <= tag_rd_set;
    end
    assign lookup_set = lookup_set_q;
    assign lookup_tag = flush_rd_lookup ? flush_rd_tag : req_tag_l;
`ifdef SIMULATION
    wire [SETW-1:0] p1236_reference_lookup_set = flush_rd_lookup ? flush_rd_set :
                                                flushing ? flush_set_l : req_set_l;
    always @(posedge clk)
        if (!rst && (st==S_LOOKUP || st==S_FLUSH_CHECK || flush_rd_lookup) &&
            lookup_set_q !== p1236_reference_lookup_set)
            $fatal(1,"P1236 lane2 qualified lookup-set divergence");
`endif
end else begin: g_original_lookup
    assign lookup_set = flush_rd_lookup ? flush_rd_set :
                        flushing ? flush_set_l : req_set_l;
    assign lookup_tag = flush_rd_lookup ? flush_rd_tag : req_tag_l;
end endgenerate
assign tag_scan_way = flush_way_l;

assign ext_addr = { {(EW-AW){1'b0}}, ext_base_byte[AW-1:1] };
assign ext_dout = wb_ext_word(wb_q, wb_half_idx);
assign ext_rd   = p1050_ext_phase[3] ||
                  (p1050_ext_phase[2] && stream_word != LAST_WORD);
assign ext_wr   = p1050_ext_phase[1] || (p1050_ext_phase[0] && stream_word != LAST_WORD);

jtframe_cache_req #(
    .AW       ( AW       ),
    .DW       ( DW       ),
    .AW0      ( AW0      ),
    .MW       ( MW       ),
    .SET_BITS ( SET_BITS ),
    .TAG_BITS ( TAG_BITS ),
    .OFF_BITS ( OFF_BITS ),
    .OFFW     ( OFFW     ),
    .SETW     ( SETW     ),
    .TAGW     ( TAGW     ),
    .UW       ( UW       ),
    .INDEX_HASH( INDEX_HASH )
) u_req (
    .rst                 ( rst                    ),
    .clk                 ( clk                    ),
    .addr                ( addr                   ),
    .din                 ( din                    ),
    .rd                  ( rd                     ),
    .wr                  ( wr                     ),
    .wdsn                ( wdsn                   ),
    .flush               ( flush                  ),
    .flushing            ( flushing               ),
    .flush_start         ( flush_start            ),
    .flush_take          ( flush_take             ),
    .invalidate          ( invalidate             ),
    .invalidating        ( invalidating           ),
    .invalidate_start    ( invalidate_start       ),
    .invalidate_take     ( invalidate_take        ),
    .cache_init_busy     ( req_cache_init_busy    ),
    .block_normal_req    ( block_normal_req       ),
    .req_valid           ( req_valid              ),
    .req_pending         ( req_pending            ),
    .req_take            ( req_take               ),
    .req_wr              ( req_wr                 ),
    .req_addr            ( front_req_addr         ),
    .req_tag             ( front_req_tag          ),
    .req_set             ( front_req_set          ),
    .req_off             ( front_req_off          ),
    .req_din             ( front_req_din          ),
    .req_wdsn            ( front_req_wdsn         ),
    .flush_rd_pending    ( flush_rd_pending       ),
    .flush_rd_lookup     ( flush_rd_lookup        ),
    .flush_rd_resp       ( flush_rd_resp          ),
    .flush_rd_tag        ( flush_rd_tag           ),
    .flush_rd_set        ( flush_rd_set           ),
    .flush_rd_off        ( flush_rd_off           ),
    .flush_rd_can_lookup ( flush_rd_can_lookup    ),
    .flush_rd_hit        ( flush_rd_hit           )
);

function automatic [SETW-1:0] unhash_set(
    input [SETW-1:0] set_h,
    input [TAGW-1:0] tag
);
    reg [7:0] tag_low;
    begin
        tag_low = 8'(tag);
        unhash_set = set_h;
        if( INDEX_HASH == 2 ) unhash_set = set_h ^ SETW'(tag) ^ SETW'(tag >> 7);
        if( INDEX_HASH == 1 )
            unhash_set = set_h ^ SETW'({tag_low[0], tag_low[1],
                                        tag_low[2], tag_low[3],
                                        tag_low[4], tag_low[5],
                                        tag_low[6], tag_low[7]});
    end
endfunction

function automatic [UW-1:0] line_base_uaddr(
    input [TAGW-1:0] tag,
    input [SETW-1:0] set
);
    reg [UW-1:0] tmp;
    reg [SETW-1:0] raw_set;
    begin
        raw_set = unhash_set(set, tag);
        tmp = UW'(tag) << (OFF_BITS + SET_BITS);
        if( SET_BITS != 0 )
            tmp = tmp | (UW'(raw_set) << OFF_BITS);
        line_base_uaddr = tmp;
    end
endfunction

function automatic [RAM_BYTEW-1:0] req_baddr(
    input [BW-1:0]   blk,
    input [OFFW-1:0] off
);
    begin
        // OFFW is kept at least one to avoid zero-width vectors, but DEPTH=1
        // has no semantic offset bit. Including that artificial bit makes the
        // concatenation wider than RAM_BYTEW and truncates the MSB of blk,
        // aliasing the upper and lower halves of the cache data RAM.
        if( OFF_BITS == 0 )
            req_baddr = RAM_BYTEW'({ blk, {AW0{1'b0}} });
        else
            req_baddr = RAM_BYTEW'({ blk, off, {AW0{1'b0}} });
    end
endfunction

function automatic [RAM_BYTEW-1:0] stream_baddr(
    input [BW-1:0] blk,
    input [WW-1:0] half_idx
);
    reg [OFFW-1:0] word_off;
    begin
        if( DW < 32 ) begin
            stream_baddr = { blk, half_idx, 1'b0 };
        end else begin
            word_off = OFFW'(half_idx >> HALF_SHIFT);
            if( OFF_BITS == 0 )
                stream_baddr = RAM_BYTEW'({ blk, {STREAM_AW0{1'b0}} });
            else
                stream_baddr = RAM_BYTEW'({ blk, word_off, {STREAM_AW0{1'b0}} });
        end
    end
endfunction

function automatic [127:0] pack_data(
    input [127:0]        data_in,
    input [OFFW-1:0]     off
);
    begin
        if( DW == 8 ) begin
            pack_data = off[0] ? { 120'd0, data_in[15:8] } : { 120'd0, data_in[7:0] };
        end else if( DW == 16 ) begin
            pack_data = { 112'd0, data_in[15:0] };
        end else begin
            pack_data = data_in;
        end
    end
endfunction

function automatic [127:0] req_write_data(
    input [DW-1:0]       din_in,
    input [OFFW-1:0]     off
);
    begin
        req_write_data = 128'd0;
        if( DW == 8 ) begin
            req_write_data = off[0] ? { 112'd0, din_in[7:0], 8'd0 } :
                                      { 112'd0, 8'd0,       din_in[7:0] };
        end else begin
            req_write_data[DW-1:0] = din_in;
        end
    end
endfunction

function automatic [15:0] req_write_mask(
    input [MW-1:0]       dsn_in,
    input [OFFW-1:0]     off
);
    begin
        req_write_mask = 16'd0;
        if( DW == 8 ) begin
            req_write_mask = off[0] ? 16'h0002 : 16'h0001;
        end else begin
            req_write_mask[MW-1:0] = ~dsn_in;
        end
    end
endfunction

function automatic [127:0] fill_write_data(
    input [15:0]         ext_word,
    input [WW-1:0]       half_idx
);
    integer pos;
    begin
        fill_write_data = 128'd0;
        if( DW < 32 ) begin
            fill_write_data[15:0] = ext_word;
        end else begin
            if( DW == 32 && ENDIAN )
                pos = half_idx[0] ? 0 : 1;
            else
                pos = integer'(half_idx) % HALF_PER_WORD;
            fill_write_data[pos*16 +: 16] = ext_word;
        end
    end
endfunction

function automatic [15:0] fill_write_mask(input [WW-1:0] half_idx);
    integer pos;
    begin
        fill_write_mask = 16'd0;
        if (DW < 32) fill_write_mask = 16'h0003;
        else if (DW == 32 && WW < 32)
            fill_write_mask = (half_idx[0] ^ (ENDIAN != 0)) ? 16'h000c : 16'h0003;
        else if (DW == 64 && WW < 32) begin
            case (2'(half_idx))
                2'd0: fill_write_mask = 16'h0003;
                2'd1: fill_write_mask = 16'h000c;
                2'd2: fill_write_mask = 16'h0030;
                2'd3: fill_write_mask = 16'h00c0;
                default: fill_write_mask = 16'd0;
            endcase
        end
        else if (DW == 128 && WW < 32) begin
            case (3'(half_idx))
                3'd0: fill_write_mask = 16'h0003;
                3'd1: fill_write_mask = 16'h000c;
                3'd2: fill_write_mask = 16'h0030;
                3'd3: fill_write_mask = 16'h00c0;
                3'd4: fill_write_mask = 16'h0300;
                3'd5: fill_write_mask = 16'h0c00;
                3'd6: fill_write_mask = 16'h3000;
                3'd7: fill_write_mask = 16'hc000;
                default: fill_write_mask = 16'd0;
            endcase
        end
        else begin
            if (DW == 32 && ENDIAN) pos = half_idx[0] ? 0 : 1;
            else pos = integer'(half_idx) % HALF_PER_WORD;
            fill_write_mask[pos*2 +: 2] = 2'b11;
        end
    end
endfunction

function automatic [15:0] wb_ext_word(input [127:0] data_in, input [WW-1:0] half_idx);
    integer pos;
    begin
        if (DW < 32) wb_ext_word = data_in[15:0];
        else if (DW == 32 && WW < 32)
            wb_ext_word = (half_idx[0] ^ (ENDIAN != 0)) ? data_in[31:16] : data_in[15:0];
        else if (DW == 64 && WW < 32) begin
            case (2'(half_idx))
                2'd0: wb_ext_word = data_in[15:0];
                2'd1: wb_ext_word = data_in[31:16];
                2'd2: wb_ext_word = data_in[47:32];
                2'd3: wb_ext_word = data_in[63:48];
                default: wb_ext_word = 16'hxxxx;
            endcase
        end
        else if (DW == 128 && WW < 32) begin
            case (3'(half_idx))
                3'd0: wb_ext_word = data_in[15:0];
                3'd1: wb_ext_word = data_in[31:16];
                3'd2: wb_ext_word = data_in[47:32];
                3'd3: wb_ext_word = data_in[63:48];
                3'd4: wb_ext_word = data_in[79:64];
                3'd5: wb_ext_word = data_in[95:80];
                3'd6: wb_ext_word = data_in[111:96];
                3'd7: wb_ext_word = data_in[127:112];
                default: wb_ext_word = 16'hxxxx;
            endcase
        end
        else begin
            if (DW == 32 && ENDIAN) pos = half_idx[0] ? 0 : 1;
            else pos = integer'(half_idx) % HALF_PER_WORD;
            wb_ext_word = data_in[pos*16 +: 16];
        end
    end
endfunction


initial begin
    if( ENDIAN && DW != 32 ) begin
        $display("jtframe_cache parameter error: ENDIAN=1 requires DW=32");
        $finish;
    end
    if( BLOCKS < 1 || (BLOCKS & (BLOCKS-1)) != 0 ) begin
        $display("jtframe_cache parameter error: BLOCKS must be a power of 2 and non-zero");
        $finish;
    end
    if( WAYS < 1 || (WAYS & (WAYS-1)) != 0 || (BLOCKS % WAYS) != 0 ) begin
        $display("jtframe_cache parameter error: derived WAYS must divide BLOCKS and be a power of 2");
        $finish;
    end
    if( BLKSIZE < 16 ) begin
        $display("jtframe_cache parameter error: BLKSIZE must be at least 16 bytes");
        $finish;
    end
    if( TAG_BITS < 1 ) begin
        $display("jtframe_cache parameter error: tag width must be at least 1 bit");
        $finish;
    end
    if( INDEX_HASH < 0 || INDEX_HASH > 2 ) begin
        $display("jtframe_cache parameter error: INDEX_HASH must be 0, 1 or 2");
        $finish;
    end
    if( (INDEX_HASH == 1 && (SET_BITS != 8 || TAG_BITS < 8)) || (INDEX_HASH == 2 && SET_BITS != 7) ) begin
        $display("jtframe_cache parameter error: INDEX_HASH=1 requires 256 sets, INDEX_HASH=2 requires 128 sets");
        $finish;
    end
end

always @* begin
    req_take          = 1'b0;
    flush_take        = 1'b0;
    invalidate_take   = 1'b0;
    req_load_addr      = 1'b0;
    req_we             = 16'd0;
    // P771: req_we alone qualifies the request write payload.
    req_wdata          = req_write_data(req_din_l, req_off_l);
    req_addr_n         = req_ram_addr_l;
    stream_load_addr   = 1'b0;
    stream_we          = 16'd0;
    // P755: byte enables qualify data; broadcast the physical halfword.
    stream_wdata       = {8{ext_din}};
    stream_addr_n      = stream_ram_addr_l;
    tag_clear_en       = 1'b0;
    tag_update_en      = 1'b0;
    tag_advance_en     = 1'b0;
    tag_write_set_n    = req_set_l;
    tag_update_way_n   = {WAYW{1'b0}};
    tag_update_valid_n = 1'b0;
    tag_update_dirty_n = 1'b0;
    tag_update_tag_n   = {TAGW{1'b0}};
    tag_advance_set_n  = req_set_l;
    tag_advance_way_n  = victim_way_now;
    case( st )
        S_INIT_CLEAR: begin
            tag_clear_en = 1'b1;
        end
        S_INVAL_CLEAR: begin
            tag_clear_en = 1'b1;
        end
        S_LOOKUP: begin
            if( !hit_now || CPU_PLRU ) begin
                tag_advance_en    = 1'b1;
                tag_advance_way_n = hit_now ? hit_way_now : victim_way_now;
            end
            if( hit_now ) begin
                req_load_addr = 1'b1;
                req_addr_n    = req_baddr(hit_blk_now, req_off_l);
            end
        end
        S_WB_LOAD: begin
            stream_load_addr = 1'b1;
            stream_addr_n    = stream_baddr(blk_l, {WW{1'b0}});
        end
        S_WB_PRIME: begin
            if( DW >= 32 ) begin
                if( WORDS > HALF_PER_WORD ) begin
                    stream_load_addr = 1'b1;
                    stream_addr_n    = stream_baddr(blk_l, WW'(HALF_PER_WORD));
                end
            end else begin
                if( WORDS > 1 ) begin
                    stream_load_addr = 1'b1;
                    stream_addr_n    = stream_baddr(blk_l, WW'(1));
                end
            end
        end
        S_WB_REQ: begin
            if( DW < 32 && ext_ack && WORDS > 2 ) begin
                stream_load_addr = 1'b1;
                stream_addr_n    = stream_baddr(blk_l, WW'(2));
            end
        end
        S_WB_STREAM: begin
            if( DW >= 32 ) begin
                if( WORDS > (2*HALF_PER_WORD) &&
                    (integer'(stream_word) % HALF_PER_WORD) == HALF_PER_WORD-1 &&
                    stream_word < LAST_WORD-WW'(HALF_PER_WORD) ) begin
                    stream_load_addr = 1'b1;
                    stream_addr_n    = stream_baddr(blk_l, stream_word + WW'(HALF_PER_WORD+1));
                end
            end else begin
                if( WORDS > 3 && stream_word < LAST_WORD-WW'(2) ) begin
                    stream_load_addr = 1'b1;
                    stream_addr_n    = stream_baddr(blk_l, stream_word + WW'(3));
                end
            end
        end
        S_WB_GAP: begin
            if( flushing ) begin
                tag_update_en      = 1'b1;
                tag_write_set_n    = flush_set_l;
                tag_update_way_n   = flush_way_l;
                tag_update_valid_n = 1'b1;
                tag_update_dirty_n = 1'b0;
                tag_update_tag_n   = victim_tag_l;
            end
        end
        S_FLUSH_CHECK: begin
        end
        S_FILL_WB_PRIME: begin
            if( !fill_wb_prime_wait ) begin
                stream_we    = fill_write_mask({WW{1'b0}});
            end
            if( !fill_wb_prime_wait && (ext_rdy || LAST_WORD == {WW{1'b0}}) ) begin
                tag_update_en      = 1'b1;
                tag_update_way_n   = way_l;
                tag_update_valid_n = 1'b1;
                tag_update_dirty_n = 1'b0;
                tag_update_tag_n   = req_tag_l;
            end
        end
        S_POSTFILL_WAIT: begin
            req_load_addr = 1'b1;
            req_addr_n    = req_baddr(blk_l, req_off_l);
        end
        S_WR_COMMIT: begin
            req_we    = req_write_mask(req_wdsn_l, req_off_l);
            tag_update_en      = 1'b1;
            tag_update_way_n   = way_l;
            tag_update_valid_n = 1'b1;
            tag_update_dirty_n = 1'b1;
            tag_update_tag_n   = req_tag_l;
        end
        S_FILL_STREAM: begin
            if( fill_stream_dok && !fill_tail_seen ) begin
                stream_we    = fill_write_mask(stream_word);
            end
            if( postfill_early_read ) begin
                req_load_addr = 1'b1;
                req_addr_n = req_baddr(blk_l, req_off_l);
            end
            if( fill_stream_dok && ext_rdy ) begin
                tag_update_en      = 1'b1;
                tag_update_way_n   = way_l;
                tag_update_valid_n = 1'b1;
                tag_update_dirty_n = 1'b0;
                tag_update_tag_n   = req_tag_l;
            end
        end
        default: begin
        end
    endcase
    if( flush_rd_resp ) begin
        req_load_addr = 1'b1;
        req_addr_n    = req_baddr(flush_rd_blk_l, flush_rd_off_l);
    end
    if( st == S_IDLE && (req_pending || req_valid) )
        req_take = 1'b1;
    if( st == S_IDLE && !req_pending && !req_valid && flush_start )
        flush_take = 1'b1;
    if( st == S_IDLE && !req_pending && !req_valid && !flush_start && invalidate_start )
        invalidate_take = 1'b1;
end

// Factor the identical 128-bit writeback source selection across states.
wire wb_load = st==S_WB_PRIME ||
               (st==S_WB_REQ && ext_ack && DW<32) ||
               (st==S_WB_STREAM && !ext_rdy && stream_word!=LAST_WORD &&
                (DW<32 || (integer'(stream_word) % HALF_PER_WORD)==HALF_PER_WORD-2));
// P641: payload is invalid until WB_PRIME, which always precedes WB_REQ.
// Keep all original reset/abort state and write enables; remove reset only
// from 128-bit data capture.
always @(posedge clk) if(wb_load)wb_q<=stream_q;
`ifdef SIMULATION
reg p641_wb_valid;
always @(posedge clk) begin
    if(rst || st==S_WB_LOAD) p641_wb_valid<=1'b0;
    else if(wb_load) p641_wb_valid<=1'b1;
    if(!rst && ext_wr && !p641_wb_valid)
      $fatal(1,"P641 external write before fresh writeback payload");
end
`endif

// P645: request write payload/mask is not valid until an accepted
// S_IDLE request. Architectural valid, address, kind and reset unchanged.
always @(posedge clk) if(st==S_IDLE && req_valid) begin
    req_din_l <= front_req_din;
    req_wdsn_l <= front_req_wdsn;
end
`ifdef SIMULATION
reg p645_payload_valid;
always @(posedge clk) begin
    if(rst) p645_payload_valid<=1'b0;
    else if(st==S_IDLE && req_valid) p645_payload_valid<=1'b1;
    if(!rst && st==S_WR_COMMIT && !p645_payload_valid)
        $fatal(1,"P645 write commit before fresh request payload");
end
`endif
always @(posedge clk) begin
    if( rst ) begin
        begin st <= S_INIT_CLEAR; p1050_ext_phase <= p1050_phase(S_INIT_CLEAR); end
        fill_tail_seen    <= 1'b0;
        fill_after_wb     <= 1'b0;
        fill_wb_prime_wait<= 1'b0;
        req_wr_l          <= 1'b0;
        flush_rd_resp_l   <= 1'b0;
        req_addr_l        <= {AW-AW0{1'b0}};
        req_tag_l         <= {TAGW{1'b0}};
        req_set_l         <= {SETW{1'b0}};
        flush_set_l       <= {SETW{1'b0}};
        req_off_l         <= {OFFW{1'b0}};
        blk_l             <= {BW{1'b0}};
        way_l             <= {WAYW{1'b0}};
        flush_way_l       <= {WAYW{1'b0}};
        clr_set           <= {SETW{1'b0}};
        victim_tag_l      <= {TAGW{1'b0}};
        flush_rd_blk_l    <= {BW{1'b0}};
        flush_rd_off_l    <= {OFFW{1'b0}};
        stream_word       <= {WW{1'b0}};
        req_ram_addr_l    <= {RAM_BYTEW{1'b0}};
        stream_ram_addr_l <= {RAM_BYTEW{1'b0}};
        dout              <= {DW{1'b0}};
        ok                <= 1'b0;
        flushing          <= 1'b0;
        flush_done        <= 1'b0;
        invalidating      <= 1'b0;
        invalidate_done   <= 1'b0;
`ifdef SIMULATION
        ext_total_read_kb = 0.0;
`endif
    end else begin
        if( req_load_addr )    req_ram_addr_l    <= req_addr_n;
        if( stream_load_addr ) stream_ram_addr_l <= stream_addr_n;
        flush_rd_resp_l <= flush_rd_resp;
        if( flush_rd_lookup && hit_now ) begin
            flush_rd_blk_l <= hit_blk_now;
            flush_rd_off_l <= flush_rd_off;
        end
        ok <= 1'b0;
        flush_done <= 1'b0;
        invalidate_done <= 1'b0;
`ifdef SIMULATION
        if( st == S_FILL_REQ && ext_ack )
            ext_total_read_kb = ext_total_read_kb + (BLKSIZE / 1024.0);
`endif

        case( st )
            S_INIT_CLEAR: begin
                if( clr_set == LAST_SET ) begin
                    begin st <= S_IDLE; p1050_ext_phase <= p1050_phase(S_IDLE); end
                end else begin
                    clr_set <= clr_set + 1'd1;
                end
            end
            S_IDLE: begin
                if( req_valid ) begin
                    fill_after_wb    <= 1'b0;
                    req_wr_l         <= req_wr;
                    req_addr_l       <= front_req_addr;
                    req_tag_l        <= front_req_tag;
                    req_set_l        <= front_req_set;
                    req_off_l        <= front_req_off;
                    begin st <= S_LOOKUP; p1050_ext_phase <= p1050_phase(S_LOOKUP); end
                end else if( flush_start ) begin
                    flushing       <= 1'b1;
                    fill_after_wb  <= 1'b0;
                    flush_set_l    <= {SETW{1'b0}};
                    flush_way_l    <= {WAYW{1'b0}};
                    begin st <= S_FLUSH_CHECK; p1050_ext_phase <= p1050_phase(S_FLUSH_CHECK); end
                end else if( invalidate_start ) begin
                    invalidating       <= 1'b1;
                    clr_set            <= {SETW{1'b0}};
                    begin st <= S_INVAL_CLEAR; p1050_ext_phase <= p1050_phase(S_INVAL_CLEAR); end
                end
            end
            S_LOOKUP: begin
                if( hit_now ) begin
                    blk_l <= hit_blk_now;
                    way_l <= hit_way_now;
                    if( req_wr_l )
                        begin st <= S_WR_COMMIT; p1050_ext_phase <= p1050_phase(S_WR_COMMIT); end
                    else
                        begin st <= S_RD_RESP; p1050_ext_phase <= p1050_phase(S_RD_RESP); end
                end else begin
                    blk_l          <= victim_blk_now;
                    way_l          <= victim_way_now;
                    victim_tag_l   <= victim_tag_now;
                    stream_word    <= {WW{1'b0}};
                    fill_tail_seen <= 1'b0;
                    if( victim_dirty_now )
                        begin st <= S_WB_LOAD; p1050_ext_phase <= p1050_phase(S_WB_LOAD); end
                    else if( full_line_replace )
                        begin st <= S_POSTFILL_WAIT; p1050_ext_phase <= p1050_phase(S_POSTFILL_WAIT); end
                    else
                        begin st <= S_FILL_REQ; p1050_ext_phase <= p1050_phase(S_FILL_REQ); end
                end
            end
            S_RD_RESP: begin
                /* verilator lint_off WIDTHTRUNC */
                dout     <= rd_resp_word[DW-1:0];
                /* verilator lint_on WIDTHTRUNC */
                ok       <= 1'b1;
                begin st <= S_IDLE; p1050_ext_phase <= p1050_phase(S_IDLE); end
            end
            S_WR_COMMIT: begin
                ok <= 1'b1;
                begin st <= S_IDLE; p1050_ext_phase <= p1050_phase(S_IDLE); end
            end
            S_WB_LOAD: begin
                begin st <= S_WB_PRIME; p1050_ext_phase <= p1050_phase(S_WB_PRIME); end
            end
            S_WB_PRIME: begin
                begin st <= S_WB_REQ; p1050_ext_phase <= p1050_phase(S_WB_REQ); end
            end
            S_WB_REQ: begin
                if( ext_ack ) begin
                    stream_word <= {WW{1'b0}};
                    begin st <= S_WB_STREAM; p1050_ext_phase <= p1050_phase(S_WB_STREAM); end
                end
            end
            S_WB_STREAM: begin
                if( ext_rdy ) begin
                    stream_word    <= {WW{1'b0}};
                    fill_tail_seen <= 1'b0;
                    begin st <= S_WB_GAP; p1050_ext_phase <= p1050_phase(S_WB_GAP); end
                end else if( stream_word != LAST_WORD ) begin

                    stream_word <= stream_word + 1'd1;
                end
            end
            S_WB_GAP: begin
                if( flushing ) begin
                    begin st <= S_FLUSH_ADVANCE; p1050_ext_phase <= p1050_phase(S_FLUSH_ADVANCE); end
                end else begin
                    fill_after_wb <= !full_line_replace;
                    begin st <= full_line_replace ? S_POSTFILL_WAIT : S_FILL_REQ; p1050_ext_phase <= p1050_phase(full_line_replace ? S_POSTFILL_WAIT : S_FILL_REQ); end
                end
            end
            S_FLUSH_WAIT: begin
                begin st <= S_FLUSH_CHECK; p1050_ext_phase <= p1050_phase(S_FLUSH_CHECK); end
            end
            S_FLUSH_CHECK: begin
                if( scan_valid_now && scan_dirty_now ) begin
                    blk_l          <= scan_blk_now;
                    victim_tag_l   <= scan_tag_now;
                    stream_word    <= {WW{1'b0}};
                    fill_tail_seen <= 1'b0;
                    begin st <= S_WB_LOAD; p1050_ext_phase <= p1050_phase(S_WB_LOAD); end
                end else begin
                    begin st <= S_FLUSH_ADVANCE; p1050_ext_phase <= p1050_phase(S_FLUSH_ADVANCE); end
                end
            end
            S_FLUSH_ADVANCE: begin
                if( flush_set_l == LAST_SET && flush_way_l == LAST_WAY ) begin
                    flushing   <= 1'b0;
                    flush_done <= 1'b1;
                    begin st <= S_IDLE; p1050_ext_phase <= p1050_phase(S_IDLE); end
                end else begin
                    if( flush_way_l == LAST_WAY ) begin
                        flush_way_l <= {WAYW{1'b0}};
                        flush_set_l <= flush_set_l + 1'd1;
                    end else begin
                        flush_way_l <= flush_way_l + 1'd1;
                    end
                    begin st <= S_FLUSH_WAIT; p1050_ext_phase <= p1050_phase(S_FLUSH_WAIT); end
                end
            end
            S_INVAL_CLEAR: begin
                if( clr_set == LAST_SET ) begin
                    invalidating    <= 1'b0;
                    invalidate_done <= 1'b1;
                    begin st <= S_IDLE; p1050_ext_phase <= p1050_phase(S_IDLE); end
                end else begin
                    clr_set <= clr_set + 1'd1;
                end
            end
            S_FILL_REQ: begin
                if( ext_ack ) begin
                    stream_word    <= {WW{1'b0}};
                    fill_tail_seen <= 1'b0;
                    begin st <= S_FILL_WB_WAIT; p1050_ext_phase <= p1050_phase(S_FILL_WB_WAIT); end
                end
            end
            S_FILL_WB_WAIT: begin
                fill_wb_prime_wait <= 1'b1;
                begin st <= S_FILL_WB_PRIME; p1050_ext_phase <= p1050_phase(S_FILL_WB_PRIME); end
            end
            S_FILL_WB_PRIME: begin
                if( fill_wb_prime_wait ) begin
                    fill_wb_prime_wait <= 1'b0;
                end else begin
                    fill_after_wb <= 1'b0;
                    if( ext_rdy || LAST_WORD == {WW{1'b0}} ) begin
                        stream_word       <= {WW{1'b0}};
                        fill_tail_seen    <= 1'b0;
                        begin st <= S_POSTFILL_WAIT; p1050_ext_phase <= p1050_phase(S_POSTFILL_WAIT); end
                    end else begin
                        stream_word <= WW'(1);
                        begin st <= S_FILL_STREAM; p1050_ext_phase <= p1050_phase(S_FILL_STREAM); end
                    end
                end
            end
            S_FILL_STREAM: begin
                if( fill_stream_dok ) begin
                    if( ext_rdy ) begin
                        stream_word       <= {WW{1'b0}};
                        fill_tail_seen    <= 1'b0;
                        fill_after_wb     <= 1'b0;
                        if( postfill_early_read )
                            begin st <= S_RD_RESP; p1050_ext_phase <= p1050_phase(S_RD_RESP); end
                        else
                            begin st <= S_POSTFILL_WAIT; p1050_ext_phase <= p1050_phase(S_POSTFILL_WAIT); end
                    end else if( stream_word != LAST_WORD ) begin
                        stream_word <= stream_word + 1'd1;
                    end else begin
                        fill_tail_seen <= 1'b1;
                    end
                end
            end
            S_POSTFILL_WAIT: begin
                if( req_wr_l ) begin st <= S_WR_COMMIT; p1050_ext_phase <= p1050_phase(S_WR_COMMIT); end
                else           begin st <= S_RD_RESP; p1050_ext_phase <= p1050_phase(S_RD_RESP); end
            end
            default: begin
                begin st <= S_IDLE; p1050_ext_phase <= p1050_phase(S_IDLE); end
            end
        endcase
        if( flush_rd_resp_l ) begin
            /* verilator lint_off WIDTHTRUNC */
            dout <= flush_rd_resp_word[DW-1:0];
            /* verilator lint_on WIDTHTRUNC */
            ok <= 1'b1;
        end
    end
end

endmodule
