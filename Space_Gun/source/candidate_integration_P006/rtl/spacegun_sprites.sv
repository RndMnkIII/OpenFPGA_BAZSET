// Space Gun (Taito Z) sprite renderer.
// Matches MAME taito_z_v.cpp::spacegun_draw_sprites_16x8.
// 191 live spriteram entries, 64x64 logical objects, 4x8 chunks of 16x8.
`timescale 1ns/1ps
`default_nettype none

module spacegun_sprites
    import othunder_sprite_pkg::*;
#(parameter bit USE_PAIRED_GFX=1'b0)
(
    input  logic        clk,
    input  logic        reset,
    input  logic        vblank,
    input  logic        hblank,
    input  logic [8:0]  hcnt,
    input  logic [8:0]  vcnt,
    input  logic        flipscreen,

    input  logic        cpu_cs,
    input  logic        cpu_we,
    input  logic        cpu_uds_n,
    input  logic        cpu_lds_n,
    input  logic [9:0]  cpu_addr,
    input  logic [15:0] cpu_din,
    output logic [15:0] cpu_dout,

    output logic        map_req,
    output logic [17:0] map_addr,
    input  logic [15:0] map_data,
    input  logic        map_ack,

    // 32-bit word address in the 4 MB sprite region. Two words make one
    // 64-bit planar row: planes 0/1 then planes 2/3.
    output logic        gfx_req,
    output logic [19:0] gfx_addr,
    input  logic [31:0] gfx_data,
    input  logic        gfx_ack,
    // SGJOY76 native 64bit planar row: one true SDRAM 4x16 burst.
    // Default off preserves existing exact 32bit Verilog oracles.
    output logic        gfx_pair_req,
    output logic [19:0] gfx_pair_addr,
    input  logic [63:0] gfx_pair_data,
    input  logic        gfx_pair_ack,

    output logic [11:0] pix_index,
    output logic        pix_pri,
    output logic        pix_opaque,
    output logic        diag_line_overrun,
    input logic         diag_clear
);

    // Space Gun uses one live 0x600-byte spriteram. There is no hardware
    // page toggle in the Space Gun MAME path.
    // P001: bank by descriptor word and byte. CPU read is registered,
    // ready before the CPU-A board read/DTACK stage. The descriptor port
    // is the existing S_LOAD edge, not a new renderer cycle.
    localparam int SPR_ENTRIES = SPR_WORDS / 4;
    logic [15:0] cpu_bank_q [0:3];
    logic [15:0] desc_bank_q [0:3];
    logic [1:0] cpu_bank_lane_q;
    logic cpu_bank_valid_q, desc_bank_valid_q;
    wire cpu_bank_valid = cpu_addr[9:2] < SPR_ENTRIES;
    always_ff @(posedge clk) begin
        cpu_bank_lane_q <= cpu_addr[1:0];
        cpu_bank_valid_q <= cpu_bank_valid;
    end
    assign cpu_dout = cpu_bank_valid_q ?
        cpu_bank_q[cpu_bank_lane_q] : 16'hxxxx;

    // SGV3-315: mirrored the previously proven TC0100SCN correction:
    // one flat power-of-two line-buffer indexed {page,x}, registered reads.
    // Prior 2D [0:1][0:319] async lookup was NOT inferred as block RAM
    // in real Quartus 17; 11K+ ALMs and a wide combinational pixel mux
    // were synthesized instead. Each page occupies 512 physical addresses.
    (* ramstyle = "M10K" *) logic [12:0] lb_payload [0:1023];
    // Two independently readable packed occupancy copies; simultaneous pages may coincide.
    logic        display_page, work_page;
    logic        render_ready, ready_page;
    logic [8:0]  ready_y, build_y;
    wire [9:0] line_read_addr = {display_page,hcnt[8:0]};
    logic [11:0] lb_idx_q;
    logic lb_pri_q,lb_use_q;
    // Pixel hcnt remains stable for many 96MHz cycles per native dot,
    // including after page swaps at hblank fall: no extra pixel latency.
    always_ff @(posedge clk) begin
        {lb_pri_q,lb_idx_q} <= lb_payload[line_read_addr];
    end
`ifndef SYNTHESIS
    // Development-only observation; not hardware in the Pocket release.
    logic [15:0] overrun_count;
`else
    assign diag_line_overrun = 1'b0;
`endif

    typedef enum logic [4:0] {
        S_IDLE, S_CLEAR, S_LOAD, S_DECODE, S_GEOM, S_ROW_BOUNDS, S_FIND_ROW,
        S_ROW_SCALE, S_MAP, S_MAP_CHECK, S_MAP_WAIT,
        S_GFX0, S_GFX0_WAIT, S_GFX1, S_GFX1_WAIT, S_GFXPAIR_WAIT,
        S_PLOT, S_SCALE_ADV, S_ADV_CHUNK, S_ADV_SPR, S_DONE
    } state_e;
    state_e state;

    // The three cache-valid arrays are inferred M10K RAM; unlike 16K
    // resettable FFs they cannot clear in one cycle. Before drawing ANY
    // sprite after CPU reset, invalidate all map/gfx entries serially.
    logic cache_invalidate_active;
    logic [MAP_CACHE_BITS-1:0] cache_invalidate_index;
    logic [9:0] spr_base;
    logic [1:0] chunk_x;
    logic [2:0] chunk_y;
    logic [6:0] plot_x;
    // Fixed-point 16.16 MAME sprite zoom: per-chunk constant table step and
    // one 21-bit add/subtract per pixel (no variable combinational divide).
    // src_x_fixed is dormant before first plot; stage flip-start into it.
    // Preserve flip control at actual gfx completion, even if flipscreen changes.
    logic [20:0] src_x_fixed, src_x_step;
    spr_entry_t ent;
    wire desc_read_en = !reset && !cache_invalidate_active &&
                        state == S_LOAD;
    // Old-data simultaneous read/write is required by the original NBA
    // semantics. Do NOT add no_rw_check or use don't-care collision mode.
    // Verify vendor inference/mixed-port OLD_DATA during final map.
    // Experimental word-wide banks: independent CPU byte writes retain original old-data semantics.
    genvar gv_spram_word_bank;
    generate
    for (gv_spram_word_bank = 0; gv_spram_word_bank < 4; gv_spram_word_bank++) begin : spram_word_bank
        localparam logic [1:0] WORD_LANE = gv_spram_word_bank;
        wire cpu_lane_en = cpu_bank_valid && cpu_addr[1:0] == WORD_LANE;
        // Two identical SDP copies. Each read has its own read-only physical
        // port B; all byte writes use port A. Both collisions are mixed-port
        // OLD_DATA, so neither CPU nor renderer needs unsupported same-port OLD_DATA.
        sg_descriptor_dual_sdp descriptor_bank (
            .clk(clk), .cpu_en(cpu_lane_en), .cpu_addr(cpu_addr[9:2]),
            .cpu_write(cpu_cs && cpu_we), .cpu_byteena({!cpu_uds_n,!cpu_lds_n}),
            .cpu_din(cpu_din), .desc_en(desc_read_en), .desc_addr(spr_base[9:2]),
            .cpu_q(cpu_bank_q[gv_spram_word_bank]), .desc_q(desc_bank_q[gv_spram_word_bank]));
    end
    endgenerate
    always_ff @(posedge clk) begin
        if (reset) desc_bank_valid_q <= 1'b0;
        else if (desc_read_en) desc_bank_valid_q <= 1'b1;
    end
    // Decode is wire concatenation/slices. Captured raw bytes replace the
    // old captured decoded descriptor without adding a scan cycle.
    assign ent = desc_bank_valid_q ? decode_entry(
        desc_bank_q[0], desc_bank_q[1],
        desc_bank_q[2], desc_bank_q[3]) : '0;
    logic [7:0] zx_sz, zy_sz;
    logic signed [10:0] sx, sy;
    logic signed [11:0] curx;
    logic [7:0] chw;
    // S_MAP visits every X chunk in order, even if the chunk is culled.
    // Cursor advances once per S_MAP. Capture flip in S_GEOM, as before.
    logic signed [11:0] chunk_cursor;
    logic chunk_flip_q;
    logic signed [11:0] next_plot_dx;
    assign next_plot_dx = plot_dx_q + 12'sd1;
    logic [1:0] map_px;
    // For z=4*q+r (z<=128), floor((j+1)*z/4)-floor(j*z/4)
    // is q plus at most one. The four carry cases are exact.
    logic chunk_extra;
    always_comb begin
        case (chunk_x)
            3'd0: chunk_extra = 1'b0;
            3'd1: chunk_extra = zx_sz[1];
            3'd2: chunk_extra = &zx_sz[1:0];
            default: chunk_extra = |zx_sz[1:0];
        endcase
    end
    wire [7:0] chunk_span={2'b0,zx_sz[7:2]}+{7'b0,chunk_extra};
    // Shared modulo-4096 carry chain; subtraction uses complement + carry.
    wire [11:0] chunk_operand={4'b0,chunk_span}^{12{chunk_flip_q}};
    wire [12:0] chunk_sum={chunk_cursor,1'b1}+{chunk_operand,chunk_flip_q};
    wire [11:0] chunk_next=chunk_sum[12:1];
    logic [2:0] src_row;
    logic [8:0] row_delta, row_width; // pipeline row geometry / pixel scaler
    // SGJOY152 register relative Y one cycle earlier in existing S_ROW_BOUNDS.
    logic signed [10:0] row_dy_q;
    // SGJOY06: nine precomputed MAME floor(j * zoomy / 8) boundaries.
    // The entry is stable through this extra state and row selection, so
    // splitting the arithmetic cannot shift any native pixel's position.
    // Exact floor(j * Z / 8), factored across existing geometry clocks.
    // Z is stable from S_DECODE through S_ROW_SCALE. One partial sum is
    // captured at S_GEOM; the two other sums capture at S_ROW_BOUNDS.
    // Shift-only bounds are stable wires, and b6 reuses twice b3 plus
    // the discarded fractional carry. No new state, memory or cycle.
    logic [6:0] row_bound3_q;
    logic [7:0] row_bound5_q, row_bound7_q;
    wire [8:0] row_bound [0:8];
    wire [2:0] row_r = zy_sz[2:0];
    wire row_b3_c = row_r[1] & (row_r[2] | row_r[0]);
    wire row_b5_c = row_r[2] & row_r[0];
    wire row_b6_bit = row_r[1] ? ~(row_r[2] ^ row_r[0]) : row_r[2];
    wire [7:0] row_b3_sum = {1'b0,zy_sz[7:2],1'b1} +
                           {2'b0,zy_sz[7:3],row_b3_c};
    wire [8:0] row_b5_sum = {1'b0,zy_sz[7:1],1'b1} +
                           {3'b0,zy_sz[7:3],row_b5_c};
    wire [8:0] row_b7_sum = {1'b0,zy_sz[7:1],1'b1} +
                           {1'b0,row_bound3_q,row_b5_c};
    // The old arithmetic multiplier yields all X for an unknown Z.
    // Match it in the consuming state, including shift-only aliases.
    function automatic [8:0] row_bound_known(input logic [8:0] d,
                                             input logic [7:0] z);
        case (^z)
            1'b0,1'b1: row_bound_known=d;
            default: row_bound_known=9'bx;
        endcase
    endfunction
    assign row_bound[0] = row_bound_known(9'd0,zy_sz);
    assign row_bound[1] = row_bound_known({4'b0,zy_sz[7:3]},zy_sz);
    assign row_bound[2] = row_bound_known({3'b0,zy_sz[7:2]},zy_sz);
    assign row_bound[3] = row_bound_known({2'b0,row_bound3_q},zy_sz);
    assign row_bound[4] = row_bound_known({2'b0,zy_sz[7:1]},zy_sz);
    assign row_bound[5] = row_bound_known({1'b0,row_bound5_q},zy_sz);
    assign row_bound[6] = row_bound_known({1'b0,row_bound3_q,row_b6_bit},zy_sz);
    assign row_bound[7] = row_bound_known({1'b0,row_bound7_q},zy_sz);
    assign row_bound[8] = row_bound_known({1'b0,zy_sz},zy_sz);
    // ROWAREA: floor boundaries are monotone, begin at zero, and end at
    // zy_sz. For in-range dy, the last threshold crossed identifies the
    // only nonempty containing row, including repeated (zero-width) bounds.
    wire [6:0] row_ge;
    wire [7:0] row_pick;
    genvar gv_row_area_thresholds;
    generate
    for (gv_row_area_thresholds = 0; gv_row_area_thresholds < 7; gv_row_area_thresholds = gv_row_area_thresholds + 1) begin : row_area_thresholds
        assign row_ge[gv_row_area_thresholds] = row_dy_q[8:0] >= row_bound[gv_row_area_thresholds+1];
    end
    endgenerate
    assign row_pick[0] = ~row_ge[0];
    genvar gv_row_area_pick;
    generate
    for (gv_row_area_pick = 1; gv_row_area_pick < 7; gv_row_area_pick = gv_row_area_pick + 1) begin : row_area_pick
        assign row_pick[gv_row_area_pick] = row_ge[gv_row_area_pick-1] & ~row_ge[gv_row_area_pick];
    end
    endgenerate
    assign row_pick[7] = row_ge[6];
    logic [8:0] row_top_sel;
    logic [2:0] row_chunk_sel;
    always_comb begin
        row_top_sel = '0;
        row_chunk_sel = '0;
        for (integer rs = 0; rs < 8; rs = rs + 1) begin
            row_top_sel |= row_bound[rs] & {9{row_pick[rs]}};
            row_chunk_sel |= 3'(rs) & {3{row_pick[rs]}};
        end
    end
    // Exact row width floor((j+1)*Z/8)-floor(j*Z/8).
    // Z=8*q+r gives q plus at most one; selected row_pick is one-hot.
    // Evaluated only in successful S_FIND_ROW with stable registered bounds.
    logic [7:0] row_extra_mask;
    always_comb begin
        case (zy_sz[2:0])
            3'd0: row_extra_mask = 8'h00;
            3'd1: row_extra_mask = 8'h80;
            3'd2: row_extra_mask = 8'h88;
            3'd3: row_extra_mask = 8'ha4;
            3'd4: row_extra_mask = 8'haa;
            3'd5: row_extra_mask = 8'hda;
            3'd6: row_extra_mask = 8'hee;
            3'd7: row_extra_mask = 8'hfe;
            default: row_extra_mask = 'x;
        endcase
    end
    wire row_extra = |(row_pick & row_extra_mask);
    wire [8:0] row_width_exact = {4'b0,zy_sz[7:3]} + {8'b0,row_extra};
    logic [15:0] code;
    logic [31:0] gfx_lo, gfx_hi;
    // SGJOY69 full-address tag immutable original sprite map/GFX ROM caches.
    // CPU mutable sprite RAM never cached. 64 entries per ROM.
    localparam int MAP_CACHE_BITS=13,GFX_CACHE_BITS=14;
    localparam int MAP_CACHE_N=(1<<MAP_CACHE_BITS), GFX_CACHE_N=(1<<GFX_CACHE_BITS);
    // SGJOY95 M10K-friendly 1-read+1-write caches. 128 64-bit
    // planar-row pairs remain equivalent to the old 256 32-bit words.
    // Read occurs a full 96MHz cycle BEFORE S_MAP_CHECK/S_GFX0
    // so no added renderer pixel/ROM transaction latency.
    // Exact packed 16b map data plus low four tag bits; high tag/valid remain unchanged.
    (* ramstyle = "M10K" *) logic map_cache_tag_hi[0:MAP_CACHE_N-1];
    (* ramstyle = "M10K" *) logic map_cache_valid[0:MAP_CACHE_N-1];
    (* ramstyle = "M10K" *) logic gfx_even_valid[0:(GFX_CACHE_N/2)-1];

    wire [2:0] map_cache_srcy=ent.flipy?(3'd7-chunk_y):chunk_y;
    // X chunk is 0..3 by reset/ROW_SCALE/ADV_CHUNK, so fields never overlap.
    // Preserve arithmetic's all-X result for four-state unknown inputs.
    function automatic [17:0] map_key_pack(input logic [12:0] tile,
                      input logic [2:0] y,input logic [1:0] x);
        case (^{tile,y,x})
            1'b0,1'b1: map_key_pack={tile,y,x};
            default: map_key_pack=18'bx;
        endcase
    endfunction
    wire [17:0] map_cache_key=map_key_pack(ent.tilenum,map_cache_srcy,map_px);
    wire [1:0] map_cache_early_px=ent.flipx?~chunk_x:chunk_x;
    wire [17:0] map_cache_early_key=map_key_pack(ent.tilenum,map_cache_srcy,map_cache_early_px);
    wire [MAP_CACHE_BITS-1:0] map_cache_rd_index=
                          map_cache_early_key[MAP_CACHE_BITS-1:0];
    logic [15:0] map_cache_data_q;
    wire [17:MAP_CACHE_BITS] map_cache_tag_q;
    logic map_cache_tag_hi_q;
    logic map_cache_valid_q;
    wire [19:0] map_payload_q;
    wire map_payload_we = !reset && !cache_invalidate_active && state==S_MAP_WAIT && map_ack;
    sg_pack_exact_sdp #(.WIDTH(20)) map_payload(
        .clk(clk),.rd_addr(map_cache_rd_index),.rd_q(map_payload_q),
        .we(map_payload_we),.wr_addr(map_addr[MAP_CACHE_BITS-1:0]),
        .wr_data({map_addr[16:MAP_CACHE_BITS],map_data}));
    assign map_cache_data_q = map_payload_q[15:0];
    assign map_cache_tag_q = {map_cache_tag_hi_q,map_payload_q[19:16]};
    // S_MAP_CHECK immediately follows S_MAP, whose read index and map_px
    // are both derived from the same ent/chunk coordinates. No index register
    // or repeated comparison is required; tag+valid checks remain exact.
    wire map_cache_hit=map_cache_valid_q && (map_cache_tag_q==map_cache_key[17:MAP_CACHE_BITS]);

    wire [19:0] gfx_cache_key0={code,src_row,1'b0};
    wire [19:0] gfx_cache_key1={code,src_row,1'b1};
    // map_data is valid at S_MAP_WAIT ACK. On map-cache hit, data_q
    // is valid one cycle earlier at S_MAP_CHECK.
    // P059 hash29: same 8192 lines, six-bit exact tag, immutable row key.
    // Selected by captured-scene locality model; no cache size/latency change.
    // For any fixed tag, index = low XOR fold(tag), an exact reversible map.
    function automatic [GFX_CACHE_BITS-2:0] gfx_cache_hash(input logic [19:0] key);
        logic [12:0] hi;
        begin
            hi = {7'b0,key[19:14]};
            gfx_cache_hash = key[13:1] ^ (hi << 2) ^ (hi << 9);
        end
    endfunction
    // Both source codes go through the same immutable hash. Mux the
    // codes first, so one XOR network serves hit and miss prefetch.
    // For an unknown state select, retain the old four-state bit merge.
    wire gfx_prefetch_miss=(state==S_MAP_WAIT);
    logic [GFX_CACHE_BITS-2:0] gfx_cache_prefetch_idx;
    always_comb begin
        case (gfx_prefetch_miss)
            1'b0,1'b1: gfx_cache_prefetch_idx=gfx_cache_hash(
                {gfx_prefetch_miss ? map_data : map_cache_data_q,src_row,1'b0});
            default: gfx_cache_prefetch_idx=gfx_prefetch_miss
                ? gfx_cache_hash({map_data,src_row,1'b0})
                : gfx_cache_hash({map_cache_data_q,src_row,1'b0});
        endcase
    end
    logic [31:0] gfx_even_data_q,gfx_odd_data_q;
    logic [19:14] gfx_even_tag_q,gfx_odd_tag_q;
    logic [GFX_CACHE_BITS-2:0] gfx_cache_rd_index_q;
    logic gfx_even_valid_q,gfx_odd_valid_q;
    generate if(USE_PAIRED_GFX) begin:g_pair_payload
        wire [69:0] pair_payload_q;
        wire pair_payload_we = !reset && !cache_invalidate_active && state==S_GFXPAIR_WAIT && gfx_pair_ack;
        sg_pack_exact_sdp #(.WIDTH(70)) pair_payload(
            .clk(clk),.rd_addr(gfx_cache_prefetch_idx),.rd_q(pair_payload_q),
            .we(pair_payload_we),.wr_addr(gfx_cache_hash(gfx_pair_addr)),
            .wr_data({gfx_pair_addr[19:14],gfx_pair_data}));
        assign {gfx_even_tag_q,gfx_odd_data_q,gfx_even_data_q} = pair_payload_q;
    end else begin:g_legacy_payload
        // P074: legacy-only storage is not elaborated in the paired Pocket mode.
        (* ramstyle = "M10K" *) logic [31:0] gfx_even_data[0:(GFX_CACHE_N/2)-1];
        (* ramstyle = "M10K" *) logic [19:14] gfx_even_tag[0:(GFX_CACHE_N/2)-1];
        (* ramstyle = "M10K" *) logic [31:0] gfx_odd_data[0:(GFX_CACHE_N/2)-1];
        (* ramstyle = "M10K" *) logic [19:14] gfx_odd_tag[0:(GFX_CACHE_N/2)-1];
        (* ramstyle = "M10K" *) logic gfx_odd_valid[0:(GFX_CACHE_N/2)-1];
        always_ff @(posedge clk) begin
            gfx_even_data_q <= gfx_even_data[gfx_cache_prefetch_idx];
            gfx_even_tag_q <= gfx_even_tag[gfx_cache_prefetch_idx];
            gfx_odd_data_q <= gfx_odd_data[gfx_cache_prefetch_idx];
            gfx_odd_tag_q <= gfx_odd_tag[gfx_cache_prefetch_idx];
            gfx_odd_valid_q <= gfx_odd_valid[gfx_cache_prefetch_idx];
            if (!reset) begin
                if (cache_invalidate_active) begin
                    if (cache_invalidate_index < (GFX_CACHE_N/2))
                        gfx_odd_valid[cache_invalidate_index[GFX_CACHE_BITS-2:0]] <= 1'b0;
                end else begin
                    case(state)
                        S_GFXPAIR_WAIT: if (gfx_pair_ack) begin
                            gfx_even_data[gfx_cache_hash(gfx_pair_addr)] <= gfx_pair_data[31:0];
                            gfx_even_tag[gfx_cache_hash(gfx_pair_addr)] <= gfx_pair_addr[19:14];
                            gfx_odd_data[gfx_cache_hash(gfx_pair_addr)] <= gfx_pair_data[63:32];
                        end
                        S_GFX0_WAIT: if (gfx_ack) begin
                            gfx_even_data[gfx_cache_hash(gfx_addr)] <= gfx_data;
                            gfx_even_tag[gfx_cache_hash(gfx_addr)] <= gfx_addr[19:14];
                        end
                        S_GFX1_WAIT: if (gfx_ack) begin
                            gfx_odd_data[gfx_cache_hash(gfx_addr)] <= gfx_data;
                            gfx_odd_tag[gfx_cache_hash(gfx_addr)] <= gfx_addr[19:14];
                            gfx_odd_valid[gfx_cache_hash(gfx_addr)] <= 1'b1;
                        end
                        default: begin end
                    endcase
                end
            end
        end
    end endgenerate
    wire gfx_cache_hit0=gfx_even_valid_q &&
                            gfx_even_tag_q==gfx_cache_key0[19:14] &&
                             (USE_PAIRED_GFX ||
                              gfx_cache_rd_index_q==gfx_cache_hash(gfx_cache_key0));
    wire gfx_cache_hit1=USE_PAIRED_GFX ? gfx_cache_hit0 : (gfx_odd_valid_q &&
                            gfx_odd_tag_q==gfx_cache_key1[19:14] &&
                             gfx_cache_rd_index_q==gfx_cache_hash(gfx_cache_key1));

    // Unconditional registered reads enable true M10K/embedded RAM,
    // unlike SGJOY70's combinational 20K ALM cache mux. These read
    // at S_MAP and at the map fetch ACK, ahead of S_MAP_CHECK/S_GFX0.
    always_ff @(posedge clk) begin
        map_cache_tag_hi_q <= map_cache_tag_hi[map_cache_rd_index];
        map_cache_valid_q <= map_cache_valid[map_cache_rd_index];
        gfx_cache_rd_index_q <= gfx_cache_prefetch_idx;
        gfx_even_valid_q <= gfx_even_valid[gfx_cache_prefetch_idx];
    end
`ifndef SYNTHESIS
    integer map_cache_hits,map_cache_misses,gfx_cache_hits,gfx_cache_misses;
`endif


    logic hblank_d;
    wire line_start = ~hblank & hblank_d;
    integer dy_i;
    integer x_i, y_i, cw_i, cx_i, dx_i;
    logic [15:0] plane0, plane1, plane2, plane3;
    logic [3:0] nib;
    // Precomputed signed per-pixel X, no variable X add in line-buffer write.
    logic signed [11:0] plot_dx_q;
    logic plot_taken_q;
    wire [3:0] scale_nibble_index=~src_x_fixed[19:16];

    // One shared carry chain: sign selects complement and carry in.
    // Width 22 includes a constant LSB 1, so sign=1 creates its carry.
    // High 21 bits are exactly modulo-2^21 old plus/minus behavior.
    logic reverse_x;
    always @* begin
        reverse_x=1'b0;
        if (ent.flipx^flipscreen) reverse_x=1'b1;
    end
    wire [20:0] scale_operand=src_x_step^{21{reverse_x}};
    wire [21:0] scale_sum={src_x_fixed,1'b1}+{scale_operand,reverse_x};
    wire [20:0] scale_x_next=scale_sum[21:1];


    // Preserve all existing work occupancy prefetch edges.
    wire work_occ_start=(state==S_GFX0 && USE_PAIRED_GFX && gfx_cache_hit0 && gfx_cache_hit1) ||
                        (state==S_GFXPAIR_WAIT && gfx_pair_ack) ||
                        (state==S_GFX1 && gfx_cache_hit1) ||
                        (state==S_GFX1_WAIT && gfx_ack);
    wire work_occ_read=work_occ_start ||
                       (state==S_PLOT && plot_x<chw) || state==S_SCALE_ADV;
    wire signed [11:0] work_occ_x=work_occ_start?curx:
                                  ((state==S_SCALE_ADV)?plot_dx_q:next_plot_dx);
    wire [3:0] plot_occ_nib={plane0[scale_nibble_index],plane1[scale_nibble_index],
                             plane2[scale_nibble_index],plane3[scale_nibble_index]};
    logic occ_write,occ_clear,occ_read;
    always_comb begin
        occ_write=1'b0; occ_clear=1'b0; occ_read=1'b0;
        if (reset) begin end
        else if (cache_invalidate_active) begin end
        else begin
            if (work_occ_read) occ_read=1'b1;
            if (state==S_CLEAR) occ_clear=1'b1;
            if (state==S_PLOT) begin
                if (plot_x>=chw) begin end
                else if (plot_occ_nib!=4'h0 && $signed(plot_dx_q)>=0 &&
                         $signed(plot_dx_q)<H_VISIBLE && !plot_taken_q)
                    occ_write=1'b1;
            end
        end
    end
    spacegun_sprite_occ_dupcopy #(.H_VISIBLE(H_VISIBLE)) occ(
        .clk(clk),.reset(reset),.work_page(work_page),.display_page(display_page),
        .work_read(occ_read),.work_x(work_occ_x),.display_x(hcnt),
        .clear(occ_clear),.write_en(occ_write),.write_x(plot_dx_q[8:0]),
        .work_taken(plot_taken_q),.display_opaque(lb_use_q));


    // MAME 0.289 / src/emu/drawgfxt.ipp: dx=(16<<16)/dstwidth.
    // Precomputed constant reciprocals (1..32 pixel chunks), no variable RTL /.
    // {init,step}; init=(dstwidth-1)*dx for flipped sprites.
    // P048 XROM: one synchronous 64x38 parameter table; hold at S_MAP.
    // The discarded high three live bits are width-derived exactly.
    // S_MAP already registers chw; S_MAP_CHECK consumes the ROM on the next edge.
    // No extra renderer cycle, no change to sampled flip or accumulator state.
    wire [37:0] x_param_q;
    logic [41:0] x_param_value;
    always_comb begin
        x_param_value = 42'd0;
        // Unknown width matched no entry in the old procedural case.
        case (^chw)
            1'b0,1'b1: begin
                if (chw>=8'd1 && chw<=8'd32)
                    x_param_value = {1'b0,(chw!=8'd1),x_param_q[37:19],
                                     (chw==8'd1),(chw==8'd2),x_param_q[18:0]};
            end
            default: x_param_value = 42'd0;
        endcase
    end

    // Exact MAME dy=(8<<16)/dstheight, source index=(coord*dy)>>16.
    // Use constant thresholds for row height 1..16 rather than a runtime divider
    // or a 9x20 multiplier; flips mirror the sample coordinate first.
    function automatic logic [2:0] fixed_y_sample(
        input logic [4:0] width,
        input logic [4:0] offset,
        input logic flip
    );
        logic [34:0] thresholds;
        logic [4:0] pos;
        begin
            pos = flip ? (width - 5'd1 - offset) : offset;
            case(width)
        5'd1: thresholds = {5'd1, 5'd1, 5'd1, 5'd1, 5'd1, 5'd1, 5'd1};
        5'd2: thresholds = {5'd2, 5'd2, 5'd2, 5'd1, 5'd1, 5'd1, 5'd1};
        5'd3: thresholds = {5'd3, 5'd3, 5'd2, 5'd2, 5'd2, 5'd1, 5'd1};
        5'd4: thresholds = {5'd4, 5'd3, 5'd3, 5'd2, 5'd2, 5'd1, 5'd1};
        5'd5: thresholds = {5'd5, 5'd4, 5'd4, 5'd3, 5'd2, 5'd2, 5'd1};
        5'd6: thresholds = {5'd6, 5'd5, 5'd4, 5'd4, 5'd3, 5'd2, 5'd1};
        5'd7: thresholds = {5'd7, 5'd6, 5'd5, 5'd4, 5'd3, 5'd2, 5'd1};
        5'd8: thresholds = {5'd7, 5'd6, 5'd5, 5'd4, 5'd3, 5'd2, 5'd1};
        5'd9: thresholds = {5'd8, 5'd7, 5'd6, 5'd5, 5'd4, 5'd3, 5'd2};
        5'd10: thresholds = {5'd9, 5'd8, 5'd7, 5'd6, 5'd4, 5'd3, 5'd2};
        5'd11: thresholds = {5'd10, 5'd9, 5'd7, 5'd6, 5'd5, 5'd3, 5'd2};
        5'd12: thresholds = {5'd11, 5'd10, 5'd8, 5'd7, 5'd5, 5'd4, 5'd2};
        5'd13: thresholds = {5'd12, 5'd10, 5'd9, 5'd7, 5'd5, 5'd4, 5'd2};
        5'd14: thresholds = {5'd13, 5'd11, 5'd9, 5'd8, 5'd6, 5'd4, 5'd2};
        5'd15: thresholds = {5'd14, 5'd12, 5'd10, 5'd8, 5'd6, 5'd4, 5'd2};
        5'd16: thresholds = {5'd14, 5'd12, 5'd10, 5'd8, 5'd6, 5'd4, 5'd2};
            default: thresholds = 35'd0;
            endcase
            if      (pos >= thresholds[34:30]) fixed_y_sample = 3'd7;
            else if (pos >= thresholds[29:25]) fixed_y_sample = 3'd6;
            else if (pos >= thresholds[24:20]) fixed_y_sample = 3'd5;
            else if (pos >= thresholds[19:15]) fixed_y_sample = 3'd4;
            else if (pos >= thresholds[14:10]) fixed_y_sample = 3'd3;
            else if (pos >= thresholds[9:5])   fixed_y_sample = 3'd2;
            else if (pos >= thresholds[4:0])   fixed_y_sample = 3'd1;
            else                               fixed_y_sample = 3'd0;
        end
    endfunction
    // S_FIND_ROW registers exactly the old row width and delta on the
    // same edge the ROM samples their combinational next values.
    // The descriptor (ent.flipy) is stable until next S_LOAD.
    wire [8:0] row_delta_next = row_dy_q[8:0] - row_top_sel;
    wire [2:0] row_sample_q;
    // State-exclusive reads: X at S_MAP, Y at S_FIND_ROW.
    // The next states consume the registered word; no extra latency.
    sg_sprite_scale_shared_rom scale_rom(
       .clk(clk),
       .x_read(!reset && !cache_invalidate_active && state==S_MAP),
       .y_read(!reset && !cache_invalidate_active && state==S_FIND_ROW),
       .x_addr(chunk_span[5:0]),
       .y_width(row_width_exact[4:0]), .y_offset(row_delta_next[4:0]),
       .y_flip(ent.flipy), .x_q(x_param_q), .y_q(row_sample_q));

    always_comb begin
        // SDRAM words are little-endian byte lanes. MAME readbit() consumes
        // bit 7 first in each byte, so byte-swap each 16-bit plane and index
        // from bit 15 down to bit 0.
        plane0 = {gfx_lo[7:0],   gfx_lo[15:8]};
        plane1 = {gfx_lo[23:16], gfx_lo[31:24]};
        plane2 = {gfx_hi[7:0],   gfx_hi[15:8]};
        plane3 = {gfx_hi[23:16], gfx_hi[31:24]};
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            hblank_d <= 1'b1;
            display_page <= 1'b0;
            work_page <= 1'b1;
            render_ready <= 1'b0;
            ready_page <= 1'b1;
            ready_y <= '0;
            build_y <= '0;
`ifndef SYNTHESIS
            overrun_count <= '0;
            diag_line_overrun <= 1'b0;
`endif
            state <= S_IDLE;
            map_req <= 1'b0;
            gfx_req <= 1'b0;
            gfx_pair_req <= 1'b0;
            gfx_pair_addr <= '0;
            cache_invalidate_active <= 1'b1;
            cache_invalidate_index <= '0;
`ifndef SYNTHESIS
            map_cache_hits<=0;map_cache_misses<=0;
            gfx_cache_hits<=0;gfx_cache_misses<=0;
`endif
            spr_base <= '0;
            chunk_x <= '0;
            chunk_y <= '0;
            plot_x <= '0;
            plot_dx_q <= '0;
            src_x_fixed <= '0;
            src_x_step <= '0;
            zx_sz <= '0;
            zy_sz <= '0;
            sx <= '0;
            sy <= '0;
            curx <= '0;
            chw <= '0;
            chunk_cursor <= '0;
            chunk_flip_q <= 1'b0;
            map_px <= '0;
            src_row <= '0;
            row_delta <= '0; row_width <= '0; row_dy_q <= '0;
            code <= '0;
            gfx_lo <= '0;
            gfx_hi <= '0;
        end else begin
            hblank_d <= hblank;
            map_req <= 1'b0;
            gfx_req <= 1'b0;
            gfx_pair_req <= 1'b0;

            // At the start of a raster line, promote the completed line that
            // was prepared during the preceding line.
            if (line_start && render_ready && ready_y == vcnt) begin
                display_page <= ready_page;
                render_ready <= 1'b0;
            end

            if (cache_invalidate_active) begin
                // RAM-friendly single-write-port cache validity clear.
                // Do not execute rendering states until *all* valid bits
                // are zero. Immutable ROM data/tag contents need no reset.
                map_cache_valid[cache_invalidate_index] <= 1'b0;
                if (cache_invalidate_index < (GFX_CACHE_N/2)) begin
                    gfx_even_valid[cache_invalidate_index[GFX_CACHE_BITS-2:0]] <= 1'b0;
                end
                if (cache_invalidate_index == (MAP_CACHE_N-1))
                    cache_invalidate_active <= 1'b0;
                else
                    cache_invalidate_index <= cache_invalidate_index + 1'b1;
            end else begin
            case (state)
                S_IDLE: begin
                    if (line_start) begin
                        y_i = (vcnt == 9'd261) ? 0 : (vcnt + 1);
                        if (y_i >= V_FIRST && y_i < (V_FIRST + V_VISIBLE)) begin
                            build_y <= y_i[8:0];
                            // If the just-finished page is promoted now, the
                            // previous display page becomes the next work page.
                            if (render_ready && ready_y == vcnt)
                                work_page <= display_page;
                            else
                                work_page <= ~display_page;
                            state <= S_CLEAR;
                        end
                    end
                end

                S_CLEAR: begin
                    // One-cycle packed validity clear. Previously 320
                    // clocks of three independent line-buffer clears.
                    spr_base <= 9'd0;
                    state <= S_LOAD;
                end

                S_LOAD: begin
                    // Break the asynchronous 4-word sprite RAM mux / decode
                    // from the zoom and position arithmetic on the next clock.
                    // This is a genuine additional renderer cycle per entry,
                    // not a timing exception: spr_base is stable in both states.
                    // MAME: offs < spriteram_words-4, offs += 4.
                    // SGJOY328: spr_base is aligned to four 16-bit words for its
                    // complete lifetime (reset=0; advancement +=4 only).
                    // Address bits [1:0] are constant for each of the four
                    // parallel bank reads; no address adder or carry chain
                    // belongs on the 96MHz spr_base -> ent.flipy path.
                    // The Verilog address is EXACTLY the old +0/+1/+2/+3.
                    // Descriptor bank reads capture on this same edge.
                    state <= S_DECODE;
                end

                S_DECODE: begin
                    if (ent.tilenum == 13'd0) begin
                        // SGJOY300: skip redundant S_ADV_SPR, preserving
                        // identical sprite-order and last-live-entry bound.
                        if (spr_base >= (SPR_WORDS - 8)) begin
                            state <= S_DONE;
                        end else begin
                            spr_base <= spr_base + 10'd4;
                            state <= S_LOAD;
                        end
                    end else begin
                        zx_sz <= {1'b0, ent.zoomx} + 8'd1;
                        zy_sz <= {1'b0, ent.zoomy} + 8'd1;
                        x_i = ent.xpos;
                        y_i = ent.ypos + 4; // MAME screen_update_spacegun y_offs
                        if (x_i > 16'h140) x_i = x_i - 16'h200;
                        if (y_i > 16'h140) y_i = y_i - 16'h200;
                        sx <= x_i;
                        sy <= y_i;
                        // SGV3-123: use exact MAME signed dy and zoom coverage
                        // here instead of after S_GEOM + S_ROW_BOUNDS.
                        // Preserve the original EMPTY entry path and
                        // pipeline entry timing. If this sprite cannot touch
                        // the raster, S_FIND_ROW would always reject it.
                        dy_i = $signed({1'b0, build_y}) - y_i;
                        // SGV3-210: reject wholly off-screen X as early as off-row Y.
                        // The signed interval [x, x+zoomx+1) is invisible at
                        // either screen orientation, so no map/GFX fetch or plot
                        // may contribute a visible pixel. Keep visible clipping
                        // and MAME sprite order completely unchanged.
                        if (dy_i < 0 || dy_i >= ({1'b0,ent.zoomy} + 8'd1) ||
                            x_i >= H_VISIBLE ||
                            (x_i + ({1'b0,ent.zoomx} + 8'd1)) <= 0) begin
                            if (spr_base >= (SPR_WORDS - 8)) begin
                                state <= S_DONE;
                            end else begin
                                spr_base <= spr_base + 10'd4;
                                state <= S_LOAD;
                            end
                        end else state <= S_GEOM;
                    end
                end

                S_GEOM: begin
                    // Keep the original capture edge and cycles. An X or Z
                    // flipscreen follows the old procedural-else behavior.
                    if (!flipscreen) begin
                        chunk_cursor <= $signed(sx);
                        chunk_flip_q <= 1'b0;
                    end else begin
                        chunk_cursor <= $signed(H_VISIBLE) - $signed(sx);
                        chunk_flip_q <= 1'b1;
                    end
                    row_bound3_q <= row_b3_sum[7:1];
                    state <= S_ROW_BOUNDS;
                end

                S_ROW_BOUNDS: begin
                    // b3 was captured on S_GEOM, with the same stable Z.
                    // Remaining two sums capture on this original edge.
                    row_bound5_q <= row_b5_sum[8:1];
                    row_bound7_q <= row_b7_sum[8:1];
                    // Same source build_y and sy, output registered for next state.
                    row_dy_q <= $signed({1'b0, build_y}) - $signed(sy);
                    state <= S_FIND_ROW;
                end

                S_FIND_ROW: begin
                    // SGJOY02 stage A: choose the MAME zoom row with original
                    // floor boundaries. Register its relative position and
                    // height before the expensive seven-way pixel scaler.
                    // The signed 11-bit dy is in [0,zy_sz) iff its
                    // top three bits are zero and its low eight are < zy_sz.
                    // Select bounds first, then do each subtraction once.
                    if ((~|row_dy_q[10:8]) && (row_dy_q[7:0] < zy_sz)) begin
                        row_delta <= row_delta_next;
                        row_width <= row_width_exact;
                        chunk_y <= row_chunk_sel;
                        state <= S_ROW_SCALE;
                    end else begin
                        // Off-raster sprite: advance directly in same cycle.
                        if (spr_base >= (SPR_WORDS - 8)) begin
                            state <= S_DONE;
                        end else begin
                            spr_base <= spr_base + 10'd4;
                            state <= S_LOAD;
                        end
                    end
                end

                S_ROW_SCALE: begin
                    // SGJOY02 stage B: exact previous subrow arithmetic,
                    // but only small registered row_delta/row_width feed it.
                    // Remainder 0 <= row_delta < row_width, no division.
                    // MAME 0.289 fixed-point dy, using constant threshold LUT.
                    // Binary addresses use synchronous ROM. Unknowns in
                    // simulation follow the exact old procedural default;
                    // only binary selectors exist in hardware.
                    case (^{row_width[4:0],row_delta[4:0],ent.flipy})
                        1'b0,1'b1: src_row <= row_sample_q;
                        default: src_row <= fixed_y_sample(row_width[4:0],row_delta[4:0],ent.flipy);
                    endcase
                    chunk_x <= 2'd0;
                    state <= S_MAP;
                end

                S_MAP: begin
                    // Unflipped position is the interval start; flipped
                    // position is the new cursor (interval end mirrored).
                    curx <= chunk_flip_q ? chunk_next : chunk_cursor;
                    chw <= chunk_span;
                    chunk_cursor <= chunk_next;
                    map_px <= ent.flipx ? ~chunk_x : chunk_x;
                    state <= S_MAP_CHECK;
                end

                S_MAP_CHECK: begin
                    // Stable chunk width was registered by S_MAP one cycle ago.
                    // Both 16.16 constants latch here before any graphics fetch.
                    {src_x_fixed,src_x_step} <= x_param_value;
                    cx_i = $signed(curx);
                    cw_i = chw;
                    if (cw_i <= 0 || cx_i >= H_VISIBLE || (cx_i + cw_i) <= 0) begin
                        state <= S_ADV_CHUNK;
                    end else begin
                        if (map_cache_hit) begin
                            code <= map_cache_data_q;
                            state <= S_GFX0;
`ifndef SYNTHESIS
                            map_cache_hits<=map_cache_hits+1;
`endif
                        end else begin
                            map_addr<=map_cache_key;
                            map_req<=1'b1;
                            state<=S_MAP_WAIT;
`ifndef SYNTHESIS
                            map_cache_misses<=map_cache_misses+1;
`endif
                        end
                    end
                end

                S_MAP_WAIT: begin
                    // SDRAM burst client requires read_req to remain asserted
                    // until read_done. A one-cycle pulse can leave the client
                    // stuck in DONE and lose every subsequent sprite fetch.
                    map_req <= 1'b1;
                    if (map_ack) begin
                        map_req <= 1'b0;
                        // Match MAME exactly: 0xffff spritemap words are
                        // diagnosed as bad chunks but are still passed to the
                        // 16x8 gfx decoder. With 0x10000 Space Gun sprite
                        // elements, code 0xffff is a real address, not a
                        // transparent sentinel.
                        map_cache_tag_hi[map_addr[MAP_CACHE_BITS-1:0]]<=map_addr[17];
                        map_cache_valid[map_addr[MAP_CACHE_BITS-1:0]]<=1'b1;
                        code <= map_data;
                        state <= S_GFX0;
                    end
                end

                S_GFX0: begin
                    if (USE_PAIRED_GFX) begin
                        if (gfx_cache_hit0 && gfx_cache_hit1) begin
                            gfx_lo <= gfx_even_data_q;
                            gfx_hi <= gfx_odd_data_q;
                            plot_x<=7'd0;
                            plot_dx_q<=curx;
                            src_x_fixed<=(ent.flipx^flipscreen)
                                ?src_x_fixed:21'd0;
                            state<=((gfx_even_data_q | gfx_odd_data_q) == 32'd0) ? S_ADV_CHUNK : S_PLOT;
                        end else begin
                            gfx_pair_addr<=gfx_cache_key0;
                            gfx_pair_req<=1'b1;
                            state<=S_GFXPAIR_WAIT;
                        end
                    end else if (gfx_cache_hit0) begin
                        gfx_lo<=gfx_even_data_q;
                        state<=S_GFX1;
`ifndef SYNTHESIS
                        gfx_cache_hits<=gfx_cache_hits+1;
`endif
                    end else begin
                        gfx_addr<=gfx_cache_key0;
                        gfx_req<=1'b1;
                        state<=S_GFX0_WAIT;
`ifndef SYNTHESIS
                        gfx_cache_misses<=gfx_cache_misses+1;
`endif
                    end
                end

                S_GFXPAIR_WAIT: begin
                    // Fetch both 32-bit planar words in ONE 64-bit
                    // SDRAM transaction; pair request held until ACK.
                    gfx_pair_req<=1'b1;
                    if(gfx_pair_ack)begin
                        gfx_pair_req<=1'b0;
                        gfx_lo<=gfx_pair_data[31:0];
                        gfx_hi<=gfx_pair_data[63:32];
                        gfx_even_valid[gfx_cache_hash(gfx_pair_addr)]<=1'b1;
                        // Paired burst updates common even tag/valid for both halves.
                        plot_x<=7'd0;
                        plot_dx_q<=curx;
                        src_x_fixed<=(ent.flipx^flipscreen)
                            ?src_x_fixed:21'd0;
                        state<=(gfx_pair_data == 64'd0) ? S_ADV_CHUNK : S_PLOT;
                    end
                end
                S_GFX0_WAIT: begin
                    gfx_req <= 1'b1;
                    if (gfx_ack) begin
                        gfx_req <= 1'b0;
                        gfx_even_valid[gfx_cache_hash(gfx_addr)]<=1'b1;
                        gfx_lo <= gfx_data;
                        state <= S_GFX1;
                    end
                end

                S_GFX1: begin
                    if (gfx_cache_hit1) begin
                        gfx_hi<=gfx_odd_data_q;
                        plot_x<=7'd0;
                        plot_dx_q<=curx;
                        src_x_fixed<=(ent.flipx^flipscreen)
                            ?src_x_fixed:21'd0;
                        state<=S_PLOT;
`ifndef SYNTHESIS
                        gfx_cache_hits<=gfx_cache_hits+1;
`endif
                    end else begin
                        gfx_addr<=gfx_cache_key1;
                        gfx_req<=1'b1;
                        state<=S_GFX1_WAIT;
`ifndef SYNTHESIS
                        gfx_cache_misses<=gfx_cache_misses+1;
`endif
                    end
                end

                S_GFX1_WAIT: begin
                    gfx_req <= 1'b1;
                    if (gfx_ack) begin
                        gfx_req <= 1'b0;
                        gfx_hi <= gfx_data;
                        plot_x <= 7'd0;
                        plot_dx_q <= curx;
                        // First destination X: prefetch line occupancy while
                        // waiting for the second 32-bit graphics fetch.
                        src_x_fixed <= (ent.flipx ^ flipscreen)
                                     ? src_x_fixed : 21'd0;
                        state <= S_PLOT;
                    end
                end

                S_PLOT: begin
                    if (plot_x >= chw) begin
                        state <= S_ADV_CHUNK;
                    end else begin
                        // MAME 0.289: source_index = (srcx_fixed >> 16).
                        // On a flipped chunk, the start was (width-1)*dx,
                        // NOT 15 - the unflipped source index.
                        // Occupancy and payload write are the same edge,
                        // including the same clipping and transparent test.
                        nib = plot_occ_nib;
                        dx_i = $signed(plot_dx_q);
                        if (occ_write) begin
                            // MAME priority-masked sprites are drawn front-to-back:
                            // first opaque sprite pixel wins even under a background.
                            lb_payload[{work_page,dx_i[8:0]}] <= {ent.pri,ent.color,nib};
                        end
                        // SGJOY302: SAME exact 4-plane priority/pixel write,
                        // but advance the next source sample and destination
                        // occupancy register in this clock. This removes the
                        // otherwise unconditional S_SCALE_ADV clock per pixel.
                        plot_dx_q <= next_plot_dx;
                        plot_x <= plot_x + 7'd1;
                        src_x_fixed <= scale_x_next;
                        // Last pixel is already written: avoid an extra
                        // S_PLOT boundary-test cycle. Skip to next chunk.
                        if (({1'b0,plot_x}+8'd1) >= chw)
                            state <= S_ADV_CHUNK;
                        else
                            state <= S_PLOT;
                    end
                end

                S_SCALE_ADV: begin
                    // A single 21-bit +/- step per destination pixel;
                    // substantially faster than restoring quotient loops.
                    src_x_fixed <= scale_x_next;
                    plot_x <= plot_x + 7'd1;
                    // Next pixel X was registered at S_PLOT. Prefetch line
                    // occupancy in this existing cycle (no extra time).
                    state <= S_PLOT;
                end

                S_ADV_CHUNK: begin
                    if (chunk_x == 2'd3) begin
                        // Final chunk: no need to spend an extra S_ADV_SPR.
                        if (spr_base >= (SPR_WORDS - 8)) begin
                            state <= S_DONE;
                        end else begin
                            spr_base <= spr_base + 10'd4;
                            state <= S_LOAD;
                        end
                    end else begin
                        chunk_x <= chunk_x + 2'd1;
                        state <= S_MAP;
                    end
                end

                S_ADV_SPR: begin
                    if (spr_base >= (SPR_WORDS - 8)) begin
                        state <= S_DONE;
                    end else begin
                        spr_base <= spr_base + 10'd4;
                        state <= S_LOAD;
                    end
                end

                S_DONE: begin
                    ready_page <= work_page;
                    ready_y <= build_y;
                    render_ready <= 1'b1;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
            end // cache_invalidate_active=0: safe to render

`ifndef SYNTHESIS
            // Development-only deadline observation; no FPGA state.
            if (!cache_invalidate_active && line_start && state != S_IDLE && state != S_DONE)
                overrun_count <= overrun_count + 16'd1;
            // Private diagnostic: clear only observation, not original
            // overrun_count, line rendering FSM, buffer page or SDRAM traffic.
            if (diag_clear) diag_line_overrun <= 1'b0;
            else if (!cache_invalidate_active && line_start && state != S_IDLE && state != S_DONE)
                diag_line_overrun <= 1'b1;
`endif
        end
    end

    always_comb begin
        if (!hblank && !vblank &&
            vcnt >= V_FIRST && vcnt < (V_FIRST + V_VISIBLE) &&
            hcnt < H_VISIBLE) begin
            pix_opaque = lb_use_q;
            pix_index = lb_use_q ? lb_idx_q : 12'h000;
            pix_pri   = lb_use_q ? lb_pri_q : 1'b0;
        end else begin
            pix_index  = 12'h000;
            pix_pri    = 1'b0;
            pix_opaque = 1'b0;
        end
    end
endmodule

// Four physical-depth banks, with explicit five-bit SDP slices.
// Valid bits are independent: invalidate only valid, never mutate payload.
module sg_pack_exact_sdp #(parameter integer WIDTH=70)(
 input wire clk,input wire [12:0] rd_addr,output wire [WIDTH-1:0] rd_q,
 input wire we,input wire [12:0] wr_addr,input wire [WIDTH-1:0] wr_data);
 wire [WIDTH-1:0] bank_q [0:3];
 logic [1:0] bank_rd_q;
 always_ff @(posedge clk) bank_rd_q <= rd_addr[12:11];
 genvar b,k;
 generate for(b=0;b<4;b=b+1) begin:bank
   for(k=0;k<WIDTH/5;k=k+1) begin:slice5
     (* ramstyle = "M10K" *) logic [4:0] mem [0:2047];
     logic [4:0] rd;
     always_ff @(posedge clk) begin
       rd <= mem[rd_addr[10:0]];
       if(we && wr_addr[12:11]==b) mem[wr_addr[10:0]] <= wr_data[5*k+:5];
     end
     assign bank_q[b][5*k+:5] = rd;
   end
 end endgenerate
 assign rd_q = bank_q[bank_rd_q];
endmodule

// Independent work/display SDP memories. Both carry exactly the same
// occupancy. No page-distinct invariant; both may read the same address.
// Read-during-write must remain old data, as with original NBA occupancy.
// 32 words per page, 16 pixels each; only 20 words per page are visible.
module spacegun_sprite_occ_dupcopy #(parameter integer H_VISIBLE=320)(
    input wire clk,reset,work_page,display_page,
    input wire work_read,input wire signed [11:0] work_x,
    input wire [8:0] display_x,input wire clear,write_en,
    input wire [8:0] write_x,
    output wire work_taken,display_opaque
);
    (* ramstyle = "M10K" *) logic [15:0] work_mem [0:63];
    (* ramstyle = "M10K" *) logic [15:0] display_mem [0:63];
    logic [31:0] chunk_valid0,chunk_valid1;
    wire [5:0] work_word={work_page,work_x[8:4]};
    wire [5:0] display_word={display_page,display_x[8:4]};
    wire [5:0] write_word={work_page,write_x[8:4]};
    wire work_in_range=(work_x>=0 && work_x<H_VISIBLE);
    logic [15:0] work_q,display_q;
    logic work_range_q,work_valid_q,display_range_q,display_valid_q;
    logic [3:0] work_lane_q,display_lane_q;
    logic forward_q;
    logic [3:0] forward_lane_q;
    wire [15:0] old_work=work_valid_q?work_q:16'h0;
    wire [15:0] write_mask=16'h1<<write_x[3:0];
    wire [15:0] forward_mask=forward_q?(16'h1<<forward_lane_q):16'h0;
    // On a repeated same-word RMW, incorporate the immediately preceding
    // simultaneous write. Do NOT forward it into the old-data work read.
    wire [15:0] write_data=old_work|forward_mask|write_mask;
    assign work_taken=work_range_q?old_work[work_lane_q]:1'b1;
    assign display_opaque=display_range_q?(display_valid_q?display_q[display_lane_q]:1'b0):1'b0;
    always_ff @(posedge clk) begin
        if (work_read && work_in_range) work_q<=work_mem[work_word];
        if (write_en) work_mem[write_word]<=write_data;
    end
    always_ff @(posedge clk) begin
        display_q<=display_mem[display_word];
        if (write_en) display_mem[write_word]<=write_data;
    end
    always_ff @(posedge clk) begin
        display_range_q<=display_x<H_VISIBLE;
        display_lane_q<=display_x[3:0];
        display_valid_q<=(display_page ? chunk_valid1[display_x[8:4]] : chunk_valid0[display_x[8:4]]);
        if (reset) begin
            work_range_q<=1'b1;
            work_valid_q<=1'b0;
            work_lane_q<=4'h0;
            forward_q<=1'b0;
            forward_lane_q<=4'h0;
        end else if (work_read) begin
            work_range_q<=1'b0;
            if (work_in_range) work_range_q<=1'b1;
            work_valid_q<=(work_page ? chunk_valid1[work_x[8:4]] : chunk_valid0[work_x[8:4]]);
            work_lane_q<=work_x[3:0];
            forward_q<=write_en && write_word==work_word;
            forward_lane_q<=write_x[3:0];
        end
        // No reset on occupancy: the original clears one page in S_CLEAR.
        if (clear) begin
            if (work_page) chunk_valid1<='0;
            else chunk_valid0<='0;
        end else if (write_en) begin
            if(work_page) chunk_valid1[write_x[8:4]]<=1'b1;
            else chunk_valid0[write_x[8:4]]<=1'b1;
        end
    end
endmodule

`default_nettype wire


// P073: time-multiplex disjoint X/Y scale lookup states into 256x38 ROM.
// X: 64 exact words at 192..255. Y: eight exact 3-bit samples per word,
// widths 0..16 => 136 words; wider inputs are identical to width zero.
module sg_sprite_scale_shared_rom(
 input wire clk,input wire x_read,input wire y_read,
 input wire [5:0] x_addr,input wire [4:0] y_width,input wire [4:0] y_offset,
 input wire y_flip,output wire [37:0] x_q,output wire [2:0] y_q);
 (* ramstyle = "M10K" *) logic [37:0] table_mem [0:255];
 logic [37:0] rd_q;
 logic [2:0] y_lane;
 wire [7:0] y_addr=(y_width>5'd16)?8'd0:{y_width,y_offset[4:2]};
 wire [7:0] rd_addr=x_read?{2'b11,x_addr}:y_addr;
 initial begin
     table_mem[0]=38'h0000ffffff;
     table_mem[1]=38'h0000ffffff;
     table_mem[2]=38'h0000ffffff;
     table_mem[3]=38'h0000ffffff;
     table_mem[4]=38'h0000ffffff;
     table_mem[5]=38'h0000ffffff;
     table_mem[6]=38'h0000ffffff;
     table_mem[7]=38'h0000ffffff;
     table_mem[8]=38'h0000ffffc0;
     table_mem[9]=38'h0000ffffff;
     table_mem[10]=38'h0000ffffff;
     table_mem[11]=38'h0000ffffff;
     table_mem[12]=38'h0000ffffff;
     table_mem[13]=38'h0000ffffff;
     table_mem[14]=38'h0000ffffff;
     table_mem[15]=38'h0000ffffff;
     table_mem[16]=38'h0000fff120;
     table_mem[17]=38'h0000ffffff;
     table_mem[18]=38'h0000ffffff;
     table_mem[19]=38'h0000ffffff;
     table_mem[20]=38'h0000ffffff;
     table_mem[21]=38'h0000ffffff;
     table_mem[22]=38'h0000ffffff;
     table_mem[23]=38'h0000ffffff;
     table_mem[24]=38'h0000fc54a8;
     table_mem[25]=38'h0000ffffff;
     table_mem[26]=38'h0000ffffff;
     table_mem[27]=38'h0000ffffff;
     table_mem[28]=38'h0000ffffff;
     table_mem[29]=38'h0000ffffff;
     table_mem[30]=38'h0000ffffff;
     table_mem[31]=38'h0000ffffff;
     table_mem[32]=38'h00001948b0;
     table_mem[33]=38'h0000ffffff;
     table_mem[34]=38'h0000ffffff;
     table_mem[35]=38'h0000ffffff;
     table_mem[36]=38'h0000ffffff;
     table_mem[37]=38'h0000ffffff;
     table_mem[38]=38'h0000ffffff;
     table_mem[39]=38'h0000ffffff;
     table_mem[40]=38'h000031b870;
     table_mem[41]=38'h0000ffffc6;
     table_mem[42]=38'h0000ffffff;
     table_mem[43]=38'h0000ffffff;
     table_mem[44]=38'h0000ffffff;
     table_mem[45]=38'h0000ffffff;
     table_mem[46]=38'h0000ffffff;
     table_mem[47]=38'h0000ffffff;
     table_mem[48]=38'h00004daa70;
     table_mem[49]=38'h0000fff18d;
     table_mem[50]=38'h0000ffffff;
     table_mem[51]=38'h0000ffffff;
     table_mem[52]=38'h0000ffffff;
     table_mem[53]=38'h0000ffffff;
     table_mem[54]=38'h0000ffffff;
     table_mem[55]=38'h0000ffffff;
     table_mem[56]=38'h00006e2a70;
     table_mem[57]=38'h0000fc6354;
     table_mem[58]=38'h0000ffffff;
     table_mem[59]=38'h0000ffffff;
     table_mem[60]=38'h0000ffffff;
     table_mem[61]=38'h0000ffffff;
     table_mem[62]=38'h0000ffffff;
     table_mem[63]=38'h0000ffffff;
     table_mem[64]=38'h00008eac78;
     table_mem[65]=38'h00001ce55c;
     table_mem[66]=38'h0000ffffff;
     table_mem[67]=38'h0000ffffff;
     table_mem[68]=38'h0000ffffff;
     table_mem[69]=38'h0000ffffff;
     table_mem[70]=38'h0000ffffff;
     table_mem[71]=38'h0000ffffff;
     table_mem[72]=38'h00008a9c38;
     table_mem[73]=38'h000018d51b;
     table_mem[74]=38'h0000ffffc7;
     table_mem[75]=38'h0000ffffff;
     table_mem[76]=38'h0000ffffff;
     table_mem[77]=38'h0000ffffff;
     table_mem[78]=38'h0000ffffff;
     table_mem[79]=38'h0000ffffff;
     table_mem[80]=38'h00008a9c38;
     table_mem[81]=38'h00003546db;
     table_mem[82]=38'h0000fff1c6;
     table_mem[83]=38'h0000ffffff;
     table_mem[84]=38'h0000ffffff;
     table_mem[85]=38'h0000ffffff;
     table_mem[86]=38'h0000ffffff;
     table_mem[87]=38'h0000ffffff;
     table_mem[88]=38'h0000aa9c38;
     table_mem[89]=38'h00005546e2;
     table_mem[90]=38'h0000fc718d;
     table_mem[91]=38'h0000ffffff;
     table_mem[92]=38'h0000ffffff;
     table_mem[93]=38'h0000ffffff;
     table_mem[94]=38'h0000ffffff;
     table_mem[95]=38'h0000ffffff;
     table_mem[96]=38'h0000a69c38;
     table_mem[97]=38'h000051b6e2;
     table_mem[98]=38'h00001c634d;
     table_mem[99]=38'h0000ffffff;
     table_mem[100]=38'h0000ffffff;
     table_mem[101]=38'h0000ffffff;
     table_mem[102]=38'h0000ffffff;
     table_mem[103]=38'h0000ffffff;
     table_mem[104]=38'h0000a71c38;
     table_mem[105]=38'h000071b8e2;
     table_mem[106]=38'h000018e354;
     table_mem[107]=38'h0000ffffc7;
     table_mem[108]=38'h0000ffffff;
     table_mem[109]=38'h0000ffffff;
     table_mem[110]=38'h0000ffffff;
     table_mem[111]=38'h0000ffffff;
     table_mem[112]=38'h0000a71c38;
     table_mem[113]=38'h00006db8aa;
     table_mem[114]=38'h000038d554;
     table_mem[115]=38'h0000fff1c6;
     table_mem[116]=38'h0000ffffff;
     table_mem[117]=38'h0000ffffff;
     table_mem[118]=38'h0000ffffff;
     table_mem[119]=38'h0000ffffff;
     table_mem[120]=38'h0000a71c38;
     table_mem[121]=38'h00006e38aa;
     table_mem[122]=38'h000035551c;
     table_mem[123]=38'h0000fc718e;
     table_mem[124]=38'h0000ffffff;
     table_mem[125]=38'h0000ffffff;
     table_mem[126]=38'h0000ffffff;
     table_mem[127]=38'h0000ffffff;
     table_mem[128]=38'h0000c71e38;
     table_mem[129]=38'h00008e3aaa;
     table_mem[130]=38'h000055571c;
     table_mem[131]=38'h00001c738e;
     table_mem[132]=38'h0000ffffff;
     table_mem[133]=38'h0000ffffff;
     table_mem[134]=38'h0000ffffff;
     table_mem[135]=38'h0000ffffff;
     table_mem[136]=38'h0000000000;
     table_mem[137]=38'h0000000000;
     table_mem[138]=38'h0000000000;
     table_mem[139]=38'h0000000000;
     table_mem[140]=38'h0000000000;
     table_mem[141]=38'h0000000000;
     table_mem[142]=38'h0000000000;
     table_mem[143]=38'h0000000000;
     table_mem[144]=38'h0000000000;
     table_mem[145]=38'h0000000000;
     table_mem[146]=38'h0000000000;
     table_mem[147]=38'h0000000000;
     table_mem[148]=38'h0000000000;
     table_mem[149]=38'h0000000000;
     table_mem[150]=38'h0000000000;
     table_mem[151]=38'h0000000000;
     table_mem[152]=38'h0000000000;
     table_mem[153]=38'h0000000000;
     table_mem[154]=38'h0000000000;
     table_mem[155]=38'h0000000000;
     table_mem[156]=38'h0000000000;
     table_mem[157]=38'h0000000000;
     table_mem[158]=38'h0000000000;
     table_mem[159]=38'h0000000000;
     table_mem[160]=38'h0000000000;
     table_mem[161]=38'h0000000000;
     table_mem[162]=38'h0000000000;
     table_mem[163]=38'h0000000000;
     table_mem[164]=38'h0000000000;
     table_mem[165]=38'h0000000000;
     table_mem[166]=38'h0000000000;
     table_mem[167]=38'h0000000000;
     table_mem[168]=38'h0000000000;
     table_mem[169]=38'h0000000000;
     table_mem[170]=38'h0000000000;
     table_mem[171]=38'h0000000000;
     table_mem[172]=38'h0000000000;
     table_mem[173]=38'h0000000000;
     table_mem[174]=38'h0000000000;
     table_mem[175]=38'h0000000000;
     table_mem[176]=38'h0000000000;
     table_mem[177]=38'h0000000000;
     table_mem[178]=38'h0000000000;
     table_mem[179]=38'h0000000000;
     table_mem[180]=38'h0000000000;
     table_mem[181]=38'h0000000000;
     table_mem[182]=38'h0000000000;
     table_mem[183]=38'h0000000000;
     table_mem[184]=38'h0000000000;
     table_mem[185]=38'h0000000000;
     table_mem[186]=38'h0000000000;
     table_mem[187]=38'h0000000000;
     table_mem[188]=38'h0000000000;
     table_mem[189]=38'h0000000000;
     table_mem[190]=38'h0000000000;
     table_mem[191]=38'h0000000000;
     table_mem[192]=38'h0000000000;
     table_mem[193]=38'h0000000000;
     table_mem[194]=38'h0000000000;
     table_mem[195]=38'h1555555555;
     table_mem[196]=38'h2000040000;
     table_mem[197]=38'h2666633333;
     table_mem[198]=38'h2aaa92aaaa;
     table_mem[199]=38'h2db6c24924;
     table_mem[200]=38'h3000020000;
     table_mem[201]=38'h31c701c71c;
     table_mem[202]=38'h3333099999;
     table_mem[203]=38'h345d11745d;
     table_mem[204]=38'h3555395555;
     table_mem[205]=38'h3627213b13;
     table_mem[206]=38'h36db512492;
     table_mem[207]=38'h3777711111;
     table_mem[208]=38'h3800010000;
     table_mem[209]=38'h387800f0f0;
     table_mem[210]=38'h38e370e38e;
     table_mem[211]=38'h394340d794;
     table_mem[212]=38'h399920cccc;
     table_mem[213]=38'h39e780c30c;
     table_mem[214]=38'h3a2e30ba2e;
     table_mem[215]=38'h3a6f20b216;
     table_mem[216]=38'h3aaa30aaaa;
     table_mem[217]=38'h3ae140a3d7;
     table_mem[218]=38'h3b13089d89;
     table_mem[219]=38'h3b424097b4;
     table_mem[220]=38'h3b6d989249;
     table_mem[221]=38'h3b95608d3d;
     table_mem[222]=38'h3bbb408888;
     table_mem[223]=38'h3bdef08421;
     table_mem[224]=38'h3c00008000;
     table_mem[225]=38'h0000000000;
     table_mem[226]=38'h0000000000;
     table_mem[227]=38'h0000000000;
     table_mem[228]=38'h0000000000;
     table_mem[229]=38'h0000000000;
     table_mem[230]=38'h0000000000;
     table_mem[231]=38'h0000000000;
     table_mem[232]=38'h0000000000;
     table_mem[233]=38'h0000000000;
     table_mem[234]=38'h0000000000;
     table_mem[235]=38'h0000000000;
     table_mem[236]=38'h0000000000;
     table_mem[237]=38'h0000000000;
     table_mem[238]=38'h0000000000;
     table_mem[239]=38'h0000000000;
     table_mem[240]=38'h0000000000;
     table_mem[241]=38'h0000000000;
     table_mem[242]=38'h0000000000;
     table_mem[243]=38'h0000000000;
     table_mem[244]=38'h0000000000;
     table_mem[245]=38'h0000000000;
     table_mem[246]=38'h0000000000;
     table_mem[247]=38'h0000000000;
     table_mem[248]=38'h0000000000;
     table_mem[249]=38'h0000000000;
     table_mem[250]=38'h0000000000;
     table_mem[251]=38'h0000000000;
     table_mem[252]=38'h0000000000;
     table_mem[253]=38'h0000000000;
     table_mem[254]=38'h0000000000;
     table_mem[255]=38'h0000000000;
 end
 always_ff @(posedge clk) begin
   if(x_read || y_read) rd_q<=table_mem[rd_addr];
   if(y_read) y_lane<={y_offset[1:0],y_flip};
 end
 assign x_q=rd_q;
 assign y_q=rd_q[3*y_lane+:3];
endmodule

// P075: explicit M10K SDP mirrors implement independent old-data reads.
module sg_descriptor_dual_sdp (
 input wire clk,cpu_en,input wire [7:0] cpu_addr,input wire cpu_write,
 input wire [1:0] cpu_byteena,input wire [15:0] cpu_din,
 input wire desc_en,input wire [7:0] desc_addr,
 output wire [15:0] cpu_q,desc_q
);
 wire [1:0] wb = {2{cpu_en && cpu_write}} & cpu_byteena;
 sg_descriptor_sdp cpu_mem(.clk(clk),.wr_addr(cpu_addr),.wr_byteena(wb),.wr_data(cpu_din),
  .rd_en(cpu_en),.rd_addr(cpu_addr),.rd_q(cpu_q));
 sg_descriptor_sdp desc_mem(.clk(clk),.wr_addr(cpu_addr),.wr_byteena(wb),.wr_data(cpu_din),
  .rd_en(desc_en),.rd_addr(desc_addr),.rd_q(desc_q));
endmodule

module sg_descriptor_sdp(
 input wire clk,input wire [7:0] wr_addr,input wire [1:0] wr_byteena,
 input wire [15:0] wr_data,input wire rd_en,input wire [7:0] rd_addr,
 output wire [15:0] rd_q
);
`ifdef SYNTHESIS
 altsyncram #(
  .operation_mode("DUAL_PORT"),.intended_device_family("Cyclone V"),
  .ram_block_type("M10K"),.width_a(16),.width_b(16),
  .widthad_a(8),.widthad_b(8),.numwords_a(256),.numwords_b(256),
  .width_byteena_a(2),.byte_size(8),
  .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),
  .outdata_reg_b("UNREGISTERED"),.clock_enable_input_a("BYPASS"),
  .clock_enable_input_b("BYPASS"),.clock_enable_output_b("BYPASS"),
  .read_during_write_mode_mixed_ports("OLD_DATA"),
  .power_up_uninitialized("TRUE"),.lpm_type("altsyncram")
 ) ram(.clock0(clk),.address_a(wr_addr),.data_a(wr_data),
  .byteena_a(wr_byteena),.wren_a(|wr_byteena),.address_b(rd_addr),
  .rden_b(rd_en),.q_b(rd_q));
`else
 reg [15:0] mem[0:255];
 reg [15:0] q;
 always @(posedge clk) begin
  if(rd_en) q<=mem[rd_addr];
  if(wr_byteena[0]) mem[wr_addr][7:0]<=wr_data[7:0];
  if(wr_byteena[1]) mem[wr_addr][15:8]<=wr_data[15:8];
 end
 assign rd_q=q;
`endif
endmodule
