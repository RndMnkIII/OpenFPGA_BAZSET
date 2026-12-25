/*
    CPS3 custom sound device

    Reference: MAME 0.288, src/mame/capcom/cps3_a.cpp.

    The device has sixteen signed 8-bit PCM voices.  A voice is evaluated once
    per native sample tick (42.954545 MHz / 3 / 384).  sample_cen is supplied
    by the integration layer so the register/mixer core remains independent of
    the board clock generator.

    The ROM port reads one 128-bit cache line.  rom_data has the byte/halfword
    ordering produced by a JTFRAME 128-bit big-endian cache lane.  The helper
    below first applies the same per-dword halfword swap used by CPS3's other
    wide lanes.  The MRA interleaves each GFX flash pair as {chip0,chip1},
    whereas MAME's little-endian m_user5 image is {chip1,chip0}; the final
    adjacent-byte XOR converts the downloaded MRA stream to that sound image.
*/

module jtcps3_sound(
    input                    rst,
    input                    clk,

    // Halfword CPU register port. cpu_addr is (byte offset >> 1).
    input                    cpu_cs,
    input                    cpu_rd,
    input                    cpu_wr,
    input              [8:0] cpu_addr,
    input             [15:0] cpu_din,
    input              [1:0] cpu_dsn,   // active low, {high byte,low byte}
    output reg        [15:0] cpu_dout,

    input                    sample_cen,
    output reg signed [15:0] pcm_l,
    output reg signed [15:0] pcm_r,
    output reg               sample,
    output                   busy,
    output [3:0] qos_voice,
    output [3:0] qos_budget_voice,
    output reg               underrun,

    // Last populated 2 MiB GFX bank (zero based), from MRA header byte 0x19.
    // Invalid sample addresses produce silence and never reach SDRAM.
    input              [5:0] gfx_max_bank,

    // 128-bit read-only line port, JTFRAME request/ok protocol.
    output            [26:4] rom_addr,
    output                   rom_rd,
    input            [127:0] rom_data,
    input                    rom_ok
);

// 0x000-0x1ff: 16 voices x 16 halfwords.  Two coherent copies give the CPU
// and sequential mixer one read port each.  The CPU mirror's two byte
// lanes share one M10K-shaped 16-bit array, with original byte strobes.
// CPU never asserts read and write together; no_rw_check lets Quartus ignore
// the otherwise unobservable same-address read-during-write value.
(* ramstyle = "M10K, no_rw_check" *) reg [15:0] regs_cpu[0:255];
// Single-clock old-data mix mirror; MLAB cannot guarantee old data.
// Packed byte enables preserve halfword write masks.
`ifndef ALTERA_RESERVED_QIS
(* ramstyle = "M10K" *) reg [15:0] regs_mix[0:255];
`endif
integer ri;
initial begin
    for( ri=0; ri<256; ri=ri+1 ) begin
        regs_cpu[ri] = 16'd0;

    end
`ifndef ALTERA_RESERVED_QIS
    for( ri=0; ri<256; ri=ri+1 ) begin
        regs_mix[ri] = 16'd0;
    end
`endif
end

reg [15:0] key;
reg [15:0] key_work;
reg        key_wr_pending;
reg [15:0] key_wr_din;
reg  [1:0] key_wr_dsn;

// MAME stores frac in a u32.  Seventeen bits are sufficient because
// (frac & 0xfff) + step can reach 0x10ffe.
(* ramstyle = "M10K, no_rw_check" *) reg [48:0] voice_state_mem[0:15];
reg [48:0] voice_state_q;
reg [15:0] voice_state_live;
wire [31:0] current_voice_pos = voice_state_live[voice] ? voice_state_q[48:17] : 32'd0;
wire [16:0] current_voice_frac = voice_state_live[voice] ? voice_state_q[16:0] : 17'd0;
// P1055: prepare raw fraction advance before the state RAM write.
// Live flag is deliberately evaluated at ST_ADDRESS (not earlier):
// CPU retrigger may clear it during the intervening configuration walk.
reg [11:0] frac_raw_hold;
reg [16:0] frac_raw_next;
wire frac_hold_at_end=calc_reached_end && !cfg_loop_en;
wire [16:0] frac_write_value=voice_state_live[voice] ?
    (frac_hold_at_end?{5'd0,frac_raw_hold}:frac_raw_next) :
    (frac_hold_at_end?17'd0:{1'b0,cfg_step});
always @(posedge clk) begin
    voice_state_q <= voice_state_mem[voice];
    if(rst)begin frac_raw_hold<=0;frac_raw_next<=0;end
    else if(state==ST_ADVANCE)begin
        frac_raw_hold<=voice_state_q[11:0];
        frac_raw_next<={5'd0,voice_state_q[11:0]}+{1'b0,cfg_step};
    end
    if(!rst && state==ST_ADDRESS)
        voice_state_mem[voice] <= {calc_selected,frac_write_value};
end

`ifdef ALTERA_RESERVED_QIS
wire [15:0] mix_raw;
`else
reg [15:0] mix_raw;
`endif
reg mix_invalid;
wire [15:0] mix_q=mix_invalid?16'd0:mix_raw;
reg  [7:0] mix_raddr;
wire [15:0] cpu_reg_q = regs_cpu[cpu_addr[7:0]];
// P1155: The physical 256x16 M10K already has room for direct CPU
// addresses. Preserve its full depth, OLD_DATA collision semantics, and
// read/write validity masks while eliminating compact-slot address adders.
function mix_included;
    input [3:0] addr;
    begin
        case(addr)
            4'h2,4'h3,4'h5,4'h6,4'h7,4'h9,4'ha,4'hb,4'he,4'hf: mix_included=1'b1;
            default: mix_included=1'b0;
        endcase
    end
endfunction
wire mix_write_valid=mix_included(cpu_addr[3:0]);
wire mix_read_valid=mix_included(mix_raddr[3:0]);
wire [7:0] mix_wa=cpu_addr[7:0];
wire [7:0] mix_ra=mix_raddr;
wire reg_wr = !rst && cpu_cs && cpu_wr && cpu_addr < 9'h100;
always @(posedge clk) begin
`ifndef ALTERA_RESERVED_QIS
    mix_raw <= regs_mix[mix_ra];
`endif
    mix_invalid <= !mix_read_valid;
    if( reg_wr && !cpu_dsn[1] ) begin
        regs_cpu[cpu_addr[7:0]][15:8] <= cpu_din[15:8];
`ifndef ALTERA_RESERVED_QIS
        if(mix_write_valid) regs_mix[mix_wa][15:8] <= cpu_din[15:8];
`endif
    end
    if( reg_wr && !cpu_dsn[0] ) begin
        regs_cpu[cpu_addr[7:0]][7:0] <= cpu_din[7:0];
`ifndef ALTERA_RESERVED_QIS
        if(mix_write_valid) regs_mix[mix_wa][7:0] <= cpu_din[7:0];
`endif
    end
end

`ifdef ALTERA_RESERVED_QIS
// One 16-bit M10K, same synchronous OLD_DATA read/collision timing.
wire [1:0] mix_be = ~cpu_dsn;
altsyncram #(
    .operation_mode("DUAL_PORT"),
    .width_a(16), .widthad_a(8), .numwords_a(256),
    .width_b(16), .widthad_b(8), .numwords_b(256),
    .width_byteena_a(2), .width_byteena_b(1), .byte_size(8),
    .address_reg_b("CLOCK0"), .outdata_reg_b("UNREGISTERED"),
    .read_during_write_mode_mixed_ports("OLD_DATA"),
    .ram_block_type("M10K"), .power_up_uninitialized("FALSE"),
    .intended_device_family("Cyclone V")
) mix_packed (
    .clock0(clk), .clocken0(1'b1),
    .address_a(mix_wa), .data_a(cpu_din),
    .wren_a(reg_wr && (|mix_be) && mix_write_valid),
    .address_b(mix_ra), .q_b(mix_raw),
    .rden_b(1'b1), .aclr0(1'b0), .aclr1(1'b0),
    .byteena_a(mix_be), .byteena_b(1'b1)
);
`endif
reg [31:0] cfg_start, cfg_loop, cfg_end;
reg [15:0] cfg_step;
reg signed [15:0] cfg_vol_r, cfg_vol_l;
reg        cfg_loop_en;
reg [31:0] calc_pos, calc_absolute, calc_looped, calc_selected;
reg [26:0] calc_byte_addr;
reg        calc_reached_end, calc_sample_in_bounds;

reg  [3:0] voice;
reg  [3:0] cfg_idx;
reg [26:0] fetch_byte_addr;
reg  [3:0] state;

reg [15:0] line_valid;
// Per-voice cache lines are read synchronously.  voice remains stable for the
// complete register/configuration walk before ST_CALC consumes line_q.
(* ramstyle = "M10K, no_rw_check" *) reg [150:0] line_store[0:15];
reg [150:0] line_q;
wire line_store_we = state==ST_ROM_WAIT && rom_ok;
always @(posedge clk) begin
    line_q <= line_store[voice];
    if( line_store_we )
        line_store[voice] <= {fetch_byte_addr[26:4],rom_data};
end

reg signed [7:0]  pcm_byte;
reg signed [28:0] accum_l, accum_r;
reg signed [15:0] result_l, result_r;
reg        result_valid;
reg        publish_pending;
reg [11:0] publish_count;

// Publish every completed mix at a fixed offset from its native tick.  This
// leaves 374/375 clocks before the following tick while removing cache-latency
// jitter from the sample strobe.  A missed deadline is exceptional and sticky.
localparam [11:0] PUBLISH_COUNT = 12'd2200;

localparam [3:0]
    ST_IDLE      = 4'd0,
    ST_VOICE     = 4'd1,
    ST_CFG_WAIT  = 4'd2,
    ST_CFG_CAP   = 4'd3,
    ST_ADVANCE   = 4'd4,
    ST_ADDRS     = 4'd5,
    ST_SELECT    = 4'd6,
    ST_ADDRESS   = 4'd7,
    ST_FETCH     = 4'd8,
    ST_ROM_WAIT  = 4'd9,
    ST_ROM_DROP  = 4'd10,
    ST_MAC_L     = 4'd11,
    ST_MAC_R     = 4'd12,
    ST_DONE      = 4'd13;

assign busy     = state != ST_IDLE;
assign qos_voice=voice;
// Conservative snapshot of the upper bound on active keys for this mix.
// A full 128-clock slot is retained for all skipped voices (each takes one
// clock) and the monitor's separate 16-clock allowance is untouched.
// P1055: nibble populations shadow CPU key commit at the same
// edge, so sample snapshot observes exactly the same population but
// excludes the first popcount level from the key->qos_floor path.
function [2:0] popkey4;
    input [3:0] n;
    begin
        popkey4={2'b0,n[0]}+{2'b0,n[1]}+{2'b0,n[2]}+{2'b0,n[3]};
    end
endfunction
reg [2:0] key_n0,key_n1,key_n2,key_n3;
always @(posedge clk) begin
    if(rst) begin key_n0<=0;key_n1<=0;key_n2<=0;key_n3<=0;end
    else if(key_wr_pending) begin
        if(!key_wr_dsn[0]) begin
            key_n0<=popkey4(key_wr_din[3:0]);
            key_n1<=popkey4(key_wr_din[7:4]);
        end
        if(!key_wr_dsn[1]) begin
            key_n2<=popkey4(key_wr_din[11:8]);
            key_n3<=popkey4(key_wr_din[15:12]);
        end
    end
end
wire [3:0] key_lo={1'b0,key_n0}+{1'b0,key_n1};
wire [3:0] key_hi={1'b0,key_n2}+{1'b0,key_n3};
wire [4:0] key_n={1'b0,key_lo}+{1'b0,key_hi};
reg [3:0] qos_floor;
reg qos_full; // distinguishes all sixteen active from fifteen
// P1049: exact registered max(voice,qos_floor). Neither counter
// decreases within a mix; each can advance at most one step per edge.
// Compute the new snapshot directly and retire/skip credit at the same
// edge as the corresponding counters (not one stale cycle later).
reg [3:0] qos_budget_q;
wire qos_start_mix=state==ST_IDLE && sample_cen && !publish_pending;
wire qos_retire_voice=(state==ST_FETCH && calc_reached_end && !cfg_loop_en) || state==ST_MAC_R;
// P1055: rolling bit-zero key snapshot removes voice-index mux from
// voice feedback. Preserve the full key_work snapshot for diagnostics.
reg [15:0] key_walk;
wire qos_skip_voice=state==ST_VOICE && !key_walk[0];
wire qos_voice_advance=(qos_retire_voice || qos_skip_voice) && voice!=4'd15;
always @(posedge clk) begin
    if(rst) key_walk<=0;
    else if(qos_start_mix) key_walk<=key;
    else if(qos_voice_advance) key_walk<={1'b0,key_walk[15:1]};
end
wire qos_budget_advance=(qos_budget_q!=4'd15) &&
    (((qos_retire_voice || qos_skip_voice) && voice!=4'd15 && qos_budget_q==voice) ||
     (qos_retire_voice && !qos_full && qos_floor!=4'd15 && qos_budget_q==qos_floor));
assign qos_budget_voice=qos_budget_q;
always @(posedge clk) begin
    if(rst) qos_budget_q <= 0;
    else if(qos_start_mix) qos_budget_q <= key_n[4] ? 4'd0 : ~key_n[3:0];
    else if(qos_budget_advance) qos_budget_q <= qos_budget_q + 1'b1;
end
assign rom_rd   = state == ST_ROM_WAIT;
assign rom_addr = fetch_byte_addr[26:4];

function [3:0] cfg_reg;
    input [3:0] idx;
    begin
        case(idx)
            4'd0: cfg_reg = 4'h2; // start low
            4'd1: cfg_reg = 4'h3; // start high
            4'd2: cfg_reg = 4'h5; // loop enable
            4'd3: cfg_reg = 4'h6; // step
            4'd4: cfg_reg = 4'h7; // loop low
            4'd5: cfg_reg = 4'h9; // loop high
            4'd6: cfg_reg = 4'ha; // end low
            4'd7: cfg_reg = 4'hb; // end high
            4'd8: cfg_reg = 4'he; // volume right
            default: cfg_reg = 4'hf; // volume left
        endcase
    end
endfunction

// Convert a raw JTFRAME wide-lane line into logical MRA byte order, then map
// {chip0,chip1} to MAME's host-LE m_user5 order {chip1,chip0}.  For each raw
// dword, JTFRAME presents the two 16-bit halves in reverse order relative to
// the 32-bit big-endian word.
function [7:0] line_sample;
    input [127:0] raw;
    input   [3:0] byte_off;
    reg   [127:0] logical_line;
    reg     [3:0] lane;
    begin
        logical_line = {
            {raw[ 15:  0],raw[ 31: 16]},
            {raw[ 47: 32],raw[ 63: 48]},
            {raw[ 79: 64],raw[ 95: 80]},
            {raw[111: 96],raw[127:112]}
        };
        lane = byte_off;
        case(lane)
            4'h0: line_sample=logical_line[127:120];
            4'h1: line_sample=logical_line[119:112];
            4'h2: line_sample=logical_line[111:104];
            4'h3: line_sample=logical_line[103: 96];
            4'h4: line_sample=logical_line[ 95: 88];
            4'h5: line_sample=logical_line[ 87: 80];
            4'h6: line_sample=logical_line[ 79: 72];
            4'h7: line_sample=logical_line[ 71: 64];
            4'h8: line_sample=logical_line[ 63: 56];
            4'h9: line_sample=logical_line[ 55: 48];
            4'ha: line_sample=logical_line[ 47: 40];
            4'hb: line_sample=logical_line[ 39: 32];
            4'hc: line_sample=logical_line[ 31: 24];
            4'hd: line_sample=logical_line[ 23: 16];
            4'he: line_sample=logical_line[ 15:  8];
            default: line_sample=logical_line[7:0];
        endcase
    end
endfunction

function signed [15:0] sat16;
    input signed [28:0] value;
    reg   signed [28:0] scaled;
    begin
        scaled = value >>> 8;
        if( scaled > 29'sd32767 )
            sat16 = 16'sh7fff;
        else if( scaled < -29'sd32768 )
            sat16 = 16'sh8000;
        else
            sat16 = scaled[15:0];
    end
endfunction

wire [31:0] pos_advanced =
    current_voice_pos + {27'd0,current_voice_frac[16:12]};
wire [31:0] absolute_from_pos = cfg_start + calc_pos;
wire [31:0] looped_from_pos = calc_pos + cfg_loop - cfg_end;
wire        reached_from_addrs = calc_absolute >= cfg_end;
wire [31:0] selected_from_addrs =
    reached_from_addrs && cfg_loop_en ? calc_looped : calc_pos;
wire [31:0] linear_byte_addr =
    cfg_start - 32'h0040_0000 + calc_selected;
wire        sample_in_bounds =
    linear_byte_addr[31:27]==0 &&
    gfx_max_bank <= 6'd31 &&
    linear_byte_addr[26:21] <= gfx_max_bank;
wire [26:0] physical_byte_addr =
    27'h200_0000 + linear_byte_addr[26:0];

// A single signed multiplier is shared by the two channel MAC states.
// P1049: preselect coefficient in the already scheduled fetch
// state, and switch channels on the left MAC edge. Removes FSM state
// mux from the multiplier/accumulator D path without adding cycles.
reg signed [15:0] mac_volume;
always @(posedge clk) begin
    if(rst) mac_volume <= 0;
    else if(state==ST_FETCH) mac_volume <= cfg_vol_r;
    else if(state==ST_MAC_L) mac_volume <= cfg_vol_l;
end
wire signed [23:0] mac_product = pcm_byte * mac_volume;

reg [15:0] next_key;
integer vi;
always @* begin
    next_key = key;
    if( key_wr_pending ) begin
        if( !key_wr_dsn[1] ) next_key[15:8] = key_wr_din[15:8];
        if( !key_wr_dsn[0] ) next_key[ 7:0] = key_wr_din[ 7:0];
    end
end

always @(posedge clk) begin
    sample <= 0;

    if( rst ) begin
        key       <= 0;
        key_work  <= 0;
        qos_floor <= 0;
        qos_full <= 1'b0;
        key_wr_pending <= 0;
        key_wr_din <= 0;
        key_wr_dsn <= 2'b11;
        cpu_dout  <= 0;
        pcm_l     <= 0;
        pcm_r     <= 0;
        result_l  <= 0;
        result_r  <= 0;
        result_valid <= 0;
        publish_pending <= 0;
        publish_count <= 0;
        underrun  <= 0;
        state      <= ST_IDLE;
        voice      <= 0;
        cfg_idx    <= 0;
        mix_raddr  <= 0;
        fetch_byte_addr <= 0;
        line_valid <= 0;
        pcm_byte   <= 0;
        accum_l    <= 0;
        accum_r    <= 0;
        cfg_start  <= 0;
        cfg_loop   <= 0;
        cfg_end    <= 0;
        cfg_step   <= 0;
        cfg_vol_r  <= 0;
        cfg_vol_l  <= 0;
        cfg_loop_en<= 0;
        calc_pos   <= 0;
        calc_absolute <= 0;
        calc_looped <= 0;
        calc_selected <= 0;
        calc_byte_addr <= 0;
        calc_reached_end <= 0;
        calc_sample_in_bounds <= 0;
        voice_state_live <= 0;
    end else begin
        // Key-on fans out to the position/fraction state of all 16 voices.
        // Register only this write payload so the SH-2 address decoder is not
        // part of every voice register's 96-MHz D path.  Back-to-back writes
        // remain ordered; readback bypasses the pending update below.
        key_wr_pending <= cpu_cs && cpu_wr && cpu_addr==9'h100;
        if( cpu_cs && cpu_wr && cpu_addr==9'h100 ) begin
            key_wr_din <= cpu_din;
            key_wr_dsn <= cpu_dsn;
        end

        // CPU register readback.  Unknown registers read as zero.  A MOV.L at
        // byte 0x200 therefore observes {key,16'h0000}, as in MAME.
        if( cpu_cs && cpu_rd ) begin
            if( cpu_addr < 9'h100 )
                cpu_dout <= cpu_reg_q;
            else if( cpu_addr == 9'h100 )
                cpu_dout <= key_wr_pending ? next_key : key;
            else
                cpu_dout <= 0;
        end

        if( sample_cen && (state!=ST_IDLE || publish_pending) )
            underrun <= 1;

        if( publish_pending ) begin
            if( publish_count!=0 )
                publish_count <= publish_count - 1'd1;
            else if( result_valid ) begin
                pcm_l <= result_l;
                pcm_r <= result_r;
                sample <= 1;
                result_valid <= 0;
                publish_pending <= 0;
            end else begin
                // Keep waiting rather than publishing an incomplete mix.  The
                // sticky flag makes any breach visible in simulation/debug.
                underrun <= 1;
            end
        end

        case(state)
            ST_IDLE: if( sample_cen && !publish_pending ) begin
                key_work <= key;
                qos_floor <= key_n[4] ? 4'd0 : ~key_n[3:0];
                qos_full <= key_n[4];
                voice    <= 0;
                accum_l  <= 0;
                accum_r  <= 0;
                publish_pending <= 1;
                publish_count <= PUBLISH_COUNT;
                state    <= ST_VOICE;
            end

            ST_VOICE: begin
                if( !key_walk[0] ) begin
                    if( voice==4'd15 )
                        state <= ST_DONE;
                    else begin
                        voice <= voice + 1'd1;
                        state <= ST_VOICE;
                    end
                end else begin
                    cfg_idx   <= 0;
                    mix_raddr <= {voice,cfg_reg(0)};
                    state     <= ST_CFG_WAIT;
                end
            end

            // One wait state lets the synchronous second RAM port settle.
            ST_CFG_WAIT: state <= ST_CFG_CAP;

            ST_CFG_CAP: begin
                case(cfg_idx)
                    4'd0: cfg_start[15:0]  <= mix_q;
                    4'd1: cfg_start[31:16] <= mix_q;
                    4'd2: cfg_loop_en      <= mix_q[0];
                    4'd3: cfg_step         <= mix_q;
                    4'd4: cfg_loop[15:0]   <= mix_q;
                    4'd5: cfg_loop[31:16]  <= mix_q;
                    4'd6: cfg_end[15:0]    <= mix_q;
                    4'd7: cfg_end[31:16]   <= mix_q;
                    4'd8: cfg_vol_r        <= mix_q;
                    default: cfg_vol_l     <= mix_q;
                endcase
                if( cfg_idx==4'd9 )
                    state <= ST_ADVANCE;
                else begin
                    cfg_idx   <= cfg_idx + 1'd1;
                    mix_raddr <= {voice,cfg_reg(cfg_idx+1'd1)};
                    state     <= ST_CFG_WAIT;
                end
            end

            // Break the position/end/address datapath into fabric-clock stages.
            // The mixer has ample time between native sample ticks, and this
            // avoids asking a 32-bit add/compare/select/address chain to close
            // in a single 96 MHz cycle.
            ST_ADVANCE: begin
                calc_pos <= pos_advanced;
                state <= ST_ADDRS;
            end

            ST_ADDRS: begin
                calc_absolute <= absolute_from_pos;
                calc_looped   <= looped_from_pos;
                state <= ST_SELECT;
            end

            ST_SELECT: begin
                calc_reached_end <= reached_from_addrs;
                calc_selected <= selected_from_addrs;
                state <= ST_ADDRESS;
            end

            ST_ADDRESS: begin
                // MAME keeps key asserted at end.  It only omits this voice's
                // contribution until software changes the key/registers.
                voice_state_live[voice] <= 1;
                calc_byte_addr <= physical_byte_addr;
                calc_sample_in_bounds <= sample_in_bounds;
                state <= ST_FETCH;
            end

            ST_FETCH: begin
                fetch_byte_addr <= calc_byte_addr;
                if( calc_reached_end && !cfg_loop_en ) begin
                    if(qos_full) qos_full <= 1'b0;
                    else if(qos_floor!=4'd15) qos_floor <= qos_floor + 1'b1;
                    if( voice==4'd15 )
                        state <= ST_DONE;
                    else begin
                        voice <= voice + 1'd1;
                        state <= ST_VOICE;
                    end
                end else if( !calc_sample_in_bounds ) begin
                    pcm_byte <= 0;
                    state <= ST_MAC_L;
                end else if( line_valid[voice] &&
                    line_q[150:128]==calc_byte_addr[26:4] ) begin
                    pcm_byte <= line_sample(line_q[127:0],
                                            calc_byte_addr[3:0]);
                    state <= ST_MAC_L;
                end else begin
                    state <= ST_ROM_WAIT;
                end
            end

            ST_ROM_WAIT: if( rom_ok ) begin
                line_valid[voice] <= 1;
                pcm_byte <= line_sample(rom_data,fetch_byte_addr[3:0]);
                state <= ST_ROM_DROP;
            end

            // Do not accept a held acknowledgement as the next request.
            ST_ROM_DROP: if( !rom_ok ) state <= ST_MAC_L;

            ST_MAC_L: begin
                accum_l <= accum_l + {{5{mac_product[23]}},mac_product};
                state   <= ST_MAC_R;
            end

            ST_MAC_R: begin
                if(qos_full) qos_full <= 1'b0;
                    else if(qos_floor!=4'd15) qos_floor <= qos_floor + 1'b1;
                accum_r <= accum_r + {{5{mac_product[23]}},mac_product};
                if( voice==4'd15 )
                    state <= ST_DONE;
                else begin
                    voice <= voice + 1'd1;
                    state <= ST_VOICE;
                end
            end

            ST_DONE: begin
                result_l     <= sat16(accum_l);
                result_r     <= sat16(accum_r);
                result_valid <= 1;
                state        <= ST_IDLE;
            end

            default: state <= ST_IDLE;
        endcase

        // Key writes are intentionally after the mixer updates: a rising edge
        // wins if software retriggers a voice while it is being evaluated.
        if( key_wr_pending ) begin
            for( vi=0; vi<16; vi=vi+1 )
                if( next_key[vi] && !key[vi] ) begin
                    voice_state_live[vi] <= 0;
                    line_valid[vi] <= 0;
                end
            key <= next_key;
        end
    end
end

endmodule
