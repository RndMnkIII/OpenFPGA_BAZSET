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

module jtframe_cache_tags #(parameter
    BLOCKS = 8,
    WAYS   = 4,
    SETS   = 2,
    BW     = 3,
    WAYW   = 2,
    SETW   = 1,
    TAGW   = 8,
    BLOCK_RAM = 0,
    PAIR_REPL = 0,
    CPU_PLRU = 0
)(
    input                   rst,
    input                   clk,
    input      [SETW-1:0]   rd_set,
    input      [SETW-1:0]   lookup_set,
    input      [TAGW-1:0]   lookup_tag,
    input                   clear_en,
    input      [SETW-1:0]   clear_set,
    input                   update_en,
    input      [SETW-1:0]   update_set,
    input      [WAYW-1:0]   update_way,
    input                   update_valid,
    input                   update_dirty,
    input      [TAGW-1:0]   update_tag,
    input                   advance_en,
    input      [SETW-1:0]   advance_set,
    input      [WAYW-1:0]   advance_way,
    input      [WAYW-1:0]   scan_way,
    output reg              hit,
    output reg [WAYW-1:0]   hit_way,
    output     [BW-1:0]     hit_blk,
    output reg [WAYW-1:0]   victim_way,
    output     [BW-1:0]     victim_blk,
    output reg              victim_invalid,
    output reg              victim_dirty,
    output reg [TAGW-1:0]   victim_tag,
    output                  scan_valid,
    output                  scan_dirty,
    output     [TAGW-1:0]   scan_tag,
    output     [BW-1:0]     scan_blk
);

localparam integer TAGMETAW = TAGW + 2;
localparam integer FORCE_LOGIC_TAGS =
`ifdef ALTERA_RESERVED_QIS
    BLOCK_RAM == 0;
`elsif JTFRAME_CACHE_PIPELINE
    // Exercise the same logic-tag branch in unit simulations of the timing
    // pipeline instead of silently substituting the generic block-RAM model.
    BLOCK_RAM == 0;
`else
    0;
`endif

localparam logic PACK_SMALL_TAGS = (FORCE_LOGIC_TAGS != 0) && WAYS==4 && SETS==4 &&
    (TAGMETAW==21 || TAGMETAW==23);

wire [WAYW-1:0] repl_selected;
reg [SETW-1:0]   tag_wr_set;
reg [WAYS-1:0]   tag_wr_en;
reg [TAGMETAW-1:0] tag_wr_data[0:WAYS-1];

`ifdef JTFRAME_CACHE_PIPELINE
reg [SETW-1:0]   tag_wr_set_q;
reg [WAYS-1:0]   tag_wr_en_q;
reg [TAGMETAW-1:0] tag_wr_data_q[0:WAYS-1];
integer pipe_idx;
// P643: reset only the valid write token. Payload/address are ignored
// until tag_wr_en_q and are replaced together on the next capture.
always @(posedge clk) begin
    tag_wr_set_q <= tag_wr_set;
    for( pipe_idx=0; pipe_idx<WAYS; pipe_idx=pipe_idx+1 )
        tag_wr_data_q[pipe_idx] <= tag_wr_data[pipe_idx];
    if( rst ) tag_wr_en_q <= {WAYS{1'b0}};
    else tag_wr_en_q <= tag_wr_en;
end
`endif

wire [TAGMETAW-1:0] tag_q[0:WAYS-1];
wire [WAYS-1:0]     tag_valid_q;
wire [WAYS-1:0]     tag_dirty_q;
wire [TAGW-1:0]     tag_tag_q[0:WAYS-1];

integer i;

// Four <=24-bit way tags share both read and write addresses.  Pad each to
// three independent byte lanes, then use three 32-bit simple dual-port banks.
// Every clear writes all ways; an update enables exactly its own three bytes.
// Existing per-way initialized/forwarding logic remains unchanged.
wire [TAGMETAW-1:0] packed_raw_q[0:WAYS-1];
generate if(PACK_SMALL_TAGS) begin : g_small_tag_pack
    wire [95:0] pack_wdata,pack_q;
    wire [11:0] pack_be;
`ifdef JTFRAME_CACHE_PIPELINE
    wire [SETW-1:0] pack_wa=tag_wr_set_q;
`else
    wire [SETW-1:0] pack_wa=tag_wr_set;
`endif
    genvar pway,pbank;
    for(pway=0;pway<4;pway=pway+1)begin:way_lane
`ifdef JTFRAME_CACHE_PIPELINE
        assign pack_wdata[pway*24+:24]={{(24-TAGMETAW){1'b0}},tag_wr_data_q[pway]};
        assign pack_be[pway*3+:3]={3{tag_wr_en_q[pway]&&!rst}};
`else
        assign pack_wdata[pway*24+:24]={{(24-TAGMETAW){1'b0}},tag_wr_data[pway]};
        assign pack_be[pway*3+:3]={3{tag_wr_en[pway]&&!rst}};
`endif
        assign packed_raw_q[pway]=pack_q[pway*24+:TAGMETAW];
    end
    for(pbank=0;pbank<3;pbank=pbank+1)begin:bank
        wire [3:0] be=pack_be[pbank*4+:4];
`ifdef ALTERA_RESERVED_QIS
        altsyncram #(
            .operation_mode("DUAL_PORT"),
            .width_a(32),.widthad_a(SETW),.numwords_a(SETS),
            .width_b(32),.widthad_b(SETW),.numwords_b(SETS),
            .width_byteena_a(4),.width_byteena_b(1),.byte_size(8),
            .address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
            .read_during_write_mode_mixed_ports("OLD_DATA"),
            .ram_block_type("M10K"),.power_up_uninitialized("FALSE"),
            .intended_device_family("Cyclone V")
        ) storage(
            .clock0(clk),.clocken0(1'b1),
            .address_a(pack_wa),.data_a(pack_wdata[pbank*32+:32]),
            .wren_a(|be),.byteena_a(be),
            .address_b(rd_set),.q_b(pack_q[pbank*32+:32]),
            .rden_b(1'b1),.byteena_b(1'b1),.aclr0(1'b0),.aclr1(1'b0)
        );
`else
        reg [31:0] mem[0:SETS-1],raw;
        assign pack_q[pbank*32+:32]=raw;
        always @(posedge clk)begin
            raw<=mem[rd_set];
            for(integer b=0;b<4;b=b+1)
                if(be[b])mem[pack_wa][b*8+:8]<=pack_wdata[pbank*32+b*8+:8];
        end
`endif
    end
end endgenerate

generate
genvar way_idx;
for( way_idx=0; way_idx<WAYS; way_idx=way_idx+1 ) begin : g_tag_ram
    assign tag_tag_q[way_idx]   = tag_q[way_idx][TAGW-1:0];
    assign tag_valid_q[way_idx] = tag_q[way_idx][TAGW];
    assign tag_dirty_q[way_idx] = tag_q[way_idx][TAGW+1];
if( FORCE_LOGIC_TAGS != 0 ) begin : g_logic
    // Small cache tag arrays cost a complete M10K per way in the generic
    // dual-port wrapper. Keep those arrays in logic so the SoCKit build retains
    // block-RAM headroom; larger caches select the branch below explicitly.
    // Only validity metadata clears on reset; the payload stays in block RAM.
    // Preserve zero-valued readback and the existing same-cycle forwarding.
    wire [TAGMETAW-1:0] raw_q;
    reg [TAGMETAW-1:0] forward_q;
    reg [SETS-1:0] initialized;
    reg use_raw, use_forward;
`ifdef JTFRAME_CACHE_PIPELINE
    wire we=tag_wr_en_q[way_idx] && !rst;
    wire [SETW-1:0] wa=tag_wr_set_q;
    wire [TAGMETAW-1:0] wd=tag_wr_data_q[way_idx];
`else
    wire we=tag_wr_en[way_idx] && !rst;
    wire [SETW-1:0] wa=tag_wr_set;
    wire [TAGMETAW-1:0] wd=tag_wr_data[way_idx];
`endif
    if(PACK_SMALL_TAGS) begin:g_packed
        assign raw_q=packed_raw_q[way_idx];
    end else begin:g_unpacked
        (* ramstyle = "M10K" *) reg [TAGMETAW-1:0] tag_mem[0:SETS-1];
        reg [TAGMETAW-1:0] raw;
        assign raw_q=raw;
        always @(posedge clk)begin
            if(we)tag_mem[wa]<=wd;
            raw<=tag_mem[rd_set];
        end
    end
`ifdef JTFRAME_CACHE_PIPELINE
    always @(posedge clk) forward_q <= wd;
`endif
    always @(posedge clk) begin
        if(rst) begin
            initialized <= 0;
            use_raw <= 0;
            use_forward <= 0;
        end else begin
            if(we) initialized[wa] <= 1;
            use_raw <= initialized[rd_set];
`ifdef JTFRAME_CACHE_PIPELINE
            use_forward <= we && wa==rd_set;

`else
            use_forward <= 0;
`endif
        end
    end
    assign tag_q[way_idx] = use_forward ? forward_q :
        use_raw ? raw_q : {TAGMETAW{1'b0}};
end else begin : g_block_ram
    // Larger caches can opt into one synchronous M10K per way.  The cache
    // controller already clears every set in S_INIT_CLEAR before accepting a
    // request, so block RAM does not require the explicit array reset used by
    // the logic implementation above.
    wire [TAGMETAW-1:0] tag_q1_unused;
    jtframe_dual_ram #(
        .DW( TAGMETAW ),
        .AW( SETW     )
    ) u_tag_ram (
        .clk0 ( clk                 ),
        .data0( {TAGMETAW{1'b0}}    ),
        .addr0( rd_set              ),
        .we0  ( 1'b0                ),
        .q0   ( tag_q[way_idx]      ),
        .clk1 ( clk                 ),
        .data1( tag_wr_data[way_idx]),
        .addr1( tag_wr_set          ),
        .we1  ( tag_wr_en[way_idx]  ),
        .q1   ( tag_q1_unused       )
    );
end
end
endgenerate

function automatic [BW-1:0] blk_index(
    input [SETW-1:0] set,
    input [WAYW-1:0] way
);
    integer idx;
    begin
        idx = integer'(way) * SETS + integer'(set);
        blk_index = BW'(idx);
    end
endfunction

function automatic [WAYW-1:0] next_way(input [WAYW-1:0] way);
    integer idx;
    begin
        idx = integer'(way) + 1;
        if( idx >= WAYS ) idx = 0;
        next_way = WAYW'(idx);
    end
endfunction

assign hit_blk    = blk_index(lookup_set, hit_way);
assign victim_blk = blk_index(lookup_set, victim_way);
assign scan_valid = tag_valid_q[scan_way];
assign scan_dirty = tag_dirty_q[scan_way];
assign scan_tag   = tag_tag_q[scan_way];
assign scan_blk   = blk_index(lookup_set, scan_way);

always @* begin
    hit = 1'b0;
    hit_way = {WAYW{1'b0}};
    for( i=0; i<WAYS; i=i+1 ) begin
        if( tag_valid_q[i] && lookup_tag == tag_tag_q[i] ) begin
            hit = 1'b1;
            hit_way = WAYW'(i);
        end
    end
end

always @* begin
    victim_way     = {WAYW{1'b0}};
    victim_invalid = 1'b0;
    victim_dirty   = 1'b0;
    victim_tag     = {TAGW{1'b0}};
    for( i=0; i<WAYS; i=i+1 ) begin
        if( !tag_valid_q[i] && !victim_invalid ) begin
            victim_way     = WAYW'(i);
            victim_invalid = 1'b1;
        end
    end
    if( !victim_invalid ) begin
        victim_way   = repl_selected;
        victim_dirty = tag_valid_q[victim_way] & tag_dirty_q[victim_way];
        victim_tag   = tag_tag_q[victim_way];
    end
end

always @* begin
    tag_wr_set = update_set;
    tag_wr_en  = {WAYS{1'b0}};
    // P743: a disabled way never observes its write payload. Broadcast the
    // common payload, qualify only the per-way write token, and keep clear priority.
    for( i=0; i<WAYS; i=i+1 ) begin
        tag_wr_data[i] = clear_en ? {TAGMETAW{1'b0}} :
                                    { update_dirty, update_valid, update_tag };
    end
    if( clear_en ) begin
        tag_wr_set = clear_set;
        tag_wr_en  = {WAYS{1'b1}};
    end else if( update_en ) begin
        tag_wr_en[update_way]   = 1'b1;
    end
end

// P043: only the 256-set character cache uses synchronous replacement RAM.
// Controller presents rd_set in IDLE and consumes victim in S_LOOKUP.
// Its initialization/invalidation sweep clears each set before requests.
generate if (CPU_PLRU && WAYS==4) begin : g_plru_ram
    // Tree bits point away from most recent way. Same synchronous RAM
    // geometry and forwarding as the existing two-bit replace pointer.
    (* ramstyle = "M10K" *) reg [2:0] repl_mem [0:SETS-1];
    reg [2:0] raw_tree, forwarded_tree;
    reg forward_tree;
    wire [2:0] tree = forward_tree ? forwarded_tree : raw_tree;
    wire write_tree = !rst && (clear_en || advance_en);
    wire [SETW-1:0] write_set = clear_en ? clear_set : advance_set;
    wire [2:0] write_value = clear_en ? 3'b0 :
      advance_way[1] ? {~advance_way[0],tree[1],1'b0} :
                        {tree[2],~advance_way[0],1'b1};
    always @(posedge clk) begin
        if(write_tree) repl_mem[write_set] <= write_value;
        raw_tree <= repl_mem[rd_set];
        forward_tree <= write_tree && write_set==rd_set;
        forwarded_tree <= write_value;
    end
    assign repl_selected = tree[0] ? {1'b1,tree[2]} : {1'b0,tree[1]};
end else if ((SETS==512 || SETS==256 || (SETS==128 && PAIR_REPL)) && WAYS==4) begin : g_repl_ram
    (* ramstyle = "M10K" *) reg [WAYW-1:0] repl_mem [0:SETS-1];
    reg [WAYW-1:0] raw_ptr, forwarded_ptr;
    reg forward_ptr;
    wire write_ptr = !rst && (clear_en || advance_en);
    wire [SETW-1:0] write_set = clear_en ? clear_set : advance_set;
    wire [WAYW-1:0] write_value = clear_en ? {WAYW{1'b0}} : next_way(advance_way);
    always @(posedge clk) begin
        if(write_ptr) repl_mem[write_set] <= write_value;
        raw_ptr <= repl_mem[rd_set];
        forward_ptr <= write_ptr && write_set==rd_set;
        forwarded_ptr <= write_value;
    end
    assign repl_selected = forward_ptr ? forwarded_ptr : raw_ptr;
end else if (WAYS==4 && SETS>=2 && SETS<=32 && SETS==(1<<SETW)) begin : g_repl_pending
    // P743: split the selected-set write into a registered update and commit.
    // Forward the pending value so every lookup observes the original edge.
    reg [WAYW-1:0] repl_ptr[0:SETS-1];
    reg pending;
    reg [SETW-1:0] pending_set;
    reg [WAYW-1:0] pending_value;
    integer r;
    always @(posedge clk) begin
        pending_set <= advance_set;
        pending_value <= next_way(advance_way);
        if(rst) begin
            pending <= 1'b0;
            for(r=0;r<SETS;r=r+1) repl_ptr[r] <= {WAYW{1'b0}};
        end else begin
            pending <= advance_en;
            if(pending) repl_ptr[pending_set] <= pending_value;
        end
    end
    assign repl_selected = (pending && pending_set==lookup_set) ?
                            pending_value : repl_ptr[lookup_set];
end else begin : g_repl_legacy
    reg [WAYW-1:0] repl_ptr[0:SETS-1];
    assign repl_selected = repl_ptr[lookup_set];
always @(posedge clk) begin
    if( rst ) begin
        for( i=0; i<SETS; i=i+1 ) begin
            repl_ptr[i] <= {WAYW{1'b0}};
        end
    end else if( advance_en ) begin
        repl_ptr[advance_set] <= next_way(advance_way);
    end
end

end endgenerate

endmodule
