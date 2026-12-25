/* CPS3 Character-RAM tile copy-on-write mapper.
 *
 * Character DMA updates complete 256-byte tiles (verified over every Red Earth
 * activation in a 100-second MAME trace).  Keep the visible copy selected by a
 * one-bit version table while DMA writes the other physical copy.  During
 * vertical blank, commit flips every dirty tile before the new sprite snapshot
 * is published.
 */
module p464_char_cow_epoch #(
    parameter [26:4] PRIMARY_BASE = 23'h700000,
    parameter [26:4] SHADOW_BASE  = 23'h080000
)(
    input              rst,
    input              clk,
    output             init_done,
    input              clear_enable,
    // Transactional metadata port.  Requests are level-sensitive and must be
    // held until their one-cycle acknowledgement.  Only one request may be
    // asserted at a time and no request is accepted while meta_busy is high.
    input              lookup_req,
    input      [14:0]  lookup_tile,
    output reg         lookup_ack,
    output reg         lookup_committed_bank,
    output reg         lookup_dirty,
    output reg         lookup_read_bank,
    output reg         lookup_write_bank,
    input              mark_req,
    input      [14:0]  mark_tile,
    output reg         mark_ack,
    output             meta_busy,
    input              commit,
    output reg         commit_busy,
    output reg         commit_done,
    input      [26:4]  logical_addr,
    input              logical_rd,
    output     [127:0] logical_data,
    output             logical_ok,
    output     [26:4]  physical_addr,
    output             physical_rd,
    input      [127:0] physical_data,
    input              physical_ok
);

// Eight {dirty, active physical bank} entries share one 12-bit address.  They
// are implemented as eight independent 4096x2 true-dual-port banks rather than
// one 4096x16 read/modify/write RAM.  A mark therefore enables exactly one
// physical bank and cannot overwrite the other seven lanes with a stale word.
// A commit enables every dirty bank in parallel.  The explicit read/capture/
// write pipeline takes about 12288 clocks and retains the same total 65536
// metadata bits as the packed implementation.
wire [15:0] dma_q, render_q;
integer k;

function [1:0] get_lane;
    input [15:0] word;
    input [2:0] lane;
    begin
        get_lane = word[{lane,1'b0} +: 2];
    end
endfunction

function [7:0] dirty_lanes;
    input [15:0] word;
    integer n;
    begin
        for(n=0;n<8;n=n+1) dirty_lanes[n] = word[n*2+1];
    end
endfunction

function [15:0] commit_word;
    input [15:0] word;
    integer n;
    reg [1:0] state;
    begin
        commit_word = word;
        for(n=0;n<8;n=n+1) begin
            state = word[n*2 +: 2];
            commit_word[n*2 +: 2] = {1'b0,~state[0]};
        end
    end
endfunction

function [15:0] mark_word;
    input [15:0] word;
    integer n;
    reg [1:0] state;
    begin
        mark_word = word;
        for(n=0;n<8;n=n+1) begin
            state = word[n*2 +: 2];
            mark_word[n*2 +: 2] = {1'b1,state[0]};
        end
    end
endfunction

// Renderer transaction state.  Metadata is synchronous: first latch the
// logical row, then latch its committed bank, and only then launch the physical
// cache request.  Both the row and bank must remain immutable until ok drops;
// a vertical-blank commit is allowed to update the live metadata meanwhile.
localparam R_IDLE=0, R_META=1, R_WAIT=2, R_DROP=3;
reg [1:0] rstt;
reg [18:0] saved_line;
reg        saved_bank;
reg [26:4] pre_addr;
reg        pre_valid;

`ifndef ALTERA_RESERVED_QIS
reg [15:0] tile_state[0:4095];
reg [15:0] dma_q_sim, render_q_sim;
assign dma_q    = dma_q_sim;
assign render_q = render_q_sim;
initial begin for(k=0;k<4096;k=k+1) tile_state[k]=16'd0; end
`endif

localparam [3:0] C_IDLE=0, C_LOOK=1, C_LOOK_DROP=2,
                 C_MARK=3, C_MARK_WRITE=4, C_MARK_DROP=5,
                 C_READ=6, C_CAPTURE=7, C_WRITE=8, C_CLEAR=9,
                 C_EMPTY=10, C_SKIP=11;
// Metadata state alone is synchronously reset. The shell holds this local
// reset for at least two rising sys_clk edges, then synchronizes release.
// A fixed synchronous reset mux avoids the Quartus preset+clear latch
// created by asynchronously loading C_CLEAR or C_IDLE from clear_enable.
// Before the first reset clock, expose the initial state immediately.
// After that clock, use the sampled state just as the original does. This
// retains baseline behavior if the title mode changes during held reset.
reg [3:0] cst_reg;
reg rst_sampled = 1'b0;
wire [3:0] cst = rst && !rst_sampled ? (clear_enable ? C_CLEAR : C_IDLE) : cst_reg;
reg [11:0] scan;
// Conservative region summary: 32 physical regions of 128 metadata groups.
// Every successful mark dirties its region. Warm or interrupted reset marks
// all regions possibly dirty; a completed cold clear/commit proves none.
// No extra RAM, min/max comparison, priority encoder or renderer-path logic.
reg [31:0] dirty_regions;
wire [4:0] next_region=scan[11:7]+5'd1;
wire last_group=scan==12'hfff;
wire last_region=scan[11:7]==5'd31;
wire next_region_dirty=dirty_regions[next_region];
always @(posedge clk) begin
    if(rst) dirty_regions<=32'hffffffff;
    else if((cst==C_CLEAR && last_group) ||
            (cst==C_WRITE && last_group) ||
            (cst==C_SKIP && last_region)) dirty_regions<=32'h0;
    else if(cst==C_MARK_WRITE) dirty_regions[op_word[11:7]]<=1'b1;
end
reg [11:0] op_word;
reg [ 2:0] op_lane;
reg [15:0] rmw_word;

// Present the request address during its acceptance cycle.  Both inferred RAM
// and the explicit altsyncram register the address, so dma_q is valid during
// C_LOOK/C_MARK without relying on a combinational/stale metadata value.
wire [11:0] idle_addr = commit ? 12'd0 :
                        lookup_req ? lookup_tile[14:3] : mark_tile[14:3];
wire [11:0] state_addr = cst==C_IDLE ? idle_addr :
                         (cst==C_READ || cst==C_CAPTURE ||
                          cst==C_WRITE || cst==C_CLEAR) ? scan : op_word;
wire [1:0] selected_lane = get_lane(dma_q,op_lane);
wire [7:0] mark_lane_we = 8'b00000001 << op_lane;
wire [7:0] state_we = (rst&&clear_enable) ? 8'b0 : (cst==C_CLEAR) ? 8'hff : cst==C_WRITE ? dirty_lanes(rmw_word) :
                      cst==C_MARK_WRITE ? mark_lane_we : 8'b0;
wire [15:0] state_d = cst==C_CLEAR ? 16'b0 : cst==C_WRITE ? commit_word(rmw_word)
                                   : mark_word(rmw_word);
assign meta_busy = cst != C_IDLE;
assign init_done = !rst && cst!=C_CLEAR;

// All next-state decisions are the original cycle-for-cycle transitions.
// Dynamic selection of the initial state now occurs in an ordinary D mux.
always @(posedge clk) begin
    rst_sampled <= rst;
    if(rst) cst_reg <= clear_enable ? C_CLEAR : C_IDLE;
    else case(cst_reg)
        C_CLEAR: if(scan==12'hfff) cst_reg<=C_IDLE;
        C_IDLE: begin
            if(commit) begin
                if(dirty_regions==0) cst_reg<=C_EMPTY;
                else if(dirty_regions[0]) cst_reg<=C_CAPTURE;
                else cst_reg<=C_SKIP;
            end
            else if(lookup_req) cst_reg<=C_LOOK;
            else if(mark_req) cst_reg<=C_MARK;
        end
        C_LOOK: cst_reg<=C_LOOK_DROP;
        C_LOOK_DROP: if(!lookup_req) cst_reg<=C_IDLE;
        C_MARK: cst_reg<=C_MARK_WRITE;
        C_MARK_WRITE: cst_reg<=C_MARK_DROP;
        C_MARK_DROP: if(!mark_req) cst_reg<=C_IDLE;
        C_READ: cst_reg<=C_CAPTURE;
        C_CAPTURE: cst_reg<=C_WRITE;
        C_WRITE: begin
            if(last_group) cst_reg<=C_IDLE;
            else if((&scan[6:0]) && !next_region_dirty) cst_reg<=C_SKIP;
            else cst_reg<=C_READ;
        end
        C_SKIP: begin
            if(last_region) cst_reg<=C_IDLE;
            else cst_reg<=next_region_dirty ? C_READ : C_SKIP;
        end
        C_EMPTY: cst_reg<=C_IDLE;
        default: cst_reg<=C_IDLE;
    endcase
end

// Transaction output registers and scan/data storage retain original
// asynchronous reset assertion. Original metadata write gating is unchanged.
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        scan<=0; op_word<=0; op_lane<=0; rmw_word<=0;
        commit_busy<=0; commit_done<=0;
        lookup_ack<=0; mark_ack<=0;
        lookup_committed_bank<=0; lookup_dirty<=0;
        lookup_read_bank<=0; lookup_write_bank<=1;
    end else begin
        commit_done <= 0;
        lookup_ack  <= 0;
        mark_ack    <= 0;

        case(cst)
            C_CLEAR: begin
                if(scan==12'hfff) scan<=0;
                else scan<=scan+12'd1;
            end
            C_IDLE: begin
                if(commit) begin
                    commit_busy<=1; scan<=0;
                end else if(lookup_req) begin
                    op_word<=lookup_tile[14:3];
                    op_lane<=lookup_tile[2:0];
                end else if(mark_req) begin
                    op_word<=mark_tile[14:3];
                    op_lane<=mark_tile[2:0];
                end
            end
            C_LOOK: begin
                lookup_committed_bank <= selected_lane[0];
                lookup_dirty          <= selected_lane[1];
                lookup_read_bank      <= selected_lane[1]
                                       ? ~selected_lane[0] : selected_lane[0];
                lookup_write_bank     <= ~selected_lane[0];
                lookup_ack            <= 1;
            end
            C_MARK: rmw_word <= dma_q;
            C_MARK_WRITE: mark_ack <= 1;
            C_CAPTURE: rmw_word<=dma_q;
            C_WRITE: begin
                if(last_group) begin
                    commit_busy<=0; commit_done<=1;
                end else scan<=scan+12'd1;
            end
            C_SKIP: begin
                if(last_region) begin
                    commit_busy<=0; commit_done<=1;
                end else scan<={next_region,7'b0};
            end
            C_EMPTY: begin
                commit_busy<=0; commit_done<=1;
            end
            default: ;
        endcase
    end
end

`ifdef ALTERA_RESERVED_QIS
// Quartus 17 otherwise replicates an inferred two-read/one-write array into
// two simple-dual-port memories.  Each lane is one true-dual-port 4096x2 M10K:
// port A belongs to the renderer, port B to DMA marking/commit scanning.
genvar bank;
generate for(bank=0;bank<8;bank=bank+1) begin : g_tile_state
altsyncram tile_state_ram (
    // R_DROP may query a hinted successor while the old physical response is
    // still held.  physical_addr continues to use saved_line/saved_bank until
    // physical_ok has fallen and exact-line validation enables prelaunch, so
    // this metadata-only read cannot switch the acknowledged 128-bit row.
    .address_a       ((rstt==R_IDLE || rstt==R_DROP) ?
                      logical_addr[22:11] : saved_line[18:7]),
    .address_b       (state_addr),
    .clock0          (clk),
    .clock1          (clk),
    .data_a          (2'b0),
    .data_b          (state_d[bank*2 +: 2]),
    .wren_a          (1'b0),
    .wren_b          (state_we[bank]),
    .rden_a          (1'b1),
    // Never ask the physical port to read and write simultaneously.  state_d
    // comes from rmw_word, captured one whole state before write enable.
    .rden_b          (cst!=C_WRITE && cst!=C_MARK_WRITE && cst!=C_CLEAR),
    .q_a             (render_q[bank*2 +: 2]),
    .q_b             (dma_q[bank*2 +: 2]),
    .aclr0           (1'b0),
    .aclr1           (1'b0),
    .addressstall_a  (1'b0),
    .addressstall_b  (1'b0),
    .byteena_a       (1'b1),
    .byteena_b       (1'b1),
    .clocken0        (1'b1),
    .clocken1        (1'b1),
    .clocken2        (1'b1),
    .clocken3        (1'b1),
    .eccstatus       ()
);
defparam
    tile_state_ram.address_reg_a = "CLOCK0",
    tile_state_ram.address_reg_b = "CLOCK1",
    tile_state_ram.clock_enable_input_a = "BYPASS",
    tile_state_ram.clock_enable_input_b = "BYPASS",
    tile_state_ram.clock_enable_output_a = "BYPASS",
    tile_state_ram.clock_enable_output_b = "BYPASS",
    tile_state_ram.intended_device_family = "Cyclone V",
    tile_state_ram.lpm_type = "altsyncram",
    tile_state_ram.numwords_a = 4096,
    tile_state_ram.numwords_b = 4096,
    tile_state_ram.operation_mode = "BIDIR_DUAL_PORT",
    tile_state_ram.outdata_aclr_a = "NONE",
    tile_state_ram.outdata_aclr_b = "NONE",
    tile_state_ram.outdata_reg_a = "UNREGISTERED",
    tile_state_ram.outdata_reg_b = "UNREGISTERED",
    tile_state_ram.power_up_uninitialized = "FALSE",
    tile_state_ram.ram_block_type = "M10K",
    // DMA marks the same entry it is reading, while the renderer may read that
    // entry through the other port.  Both readers must keep seeing the old
    // active-bank bit until the vertical-blank commit; DONT_CARE can otherwise
    // route individual 128-bit rows to opposite physical copies.
    tile_state_ram.read_during_write_mode_port_a = "NEW_DATA_NO_NBE_READ",
    // Same-port read-during-write is intentionally disabled by rden_b during
    // every write.  Keep the supported Cyclone-V setting; it is never observed.
    tile_state_ram.read_during_write_mode_port_b = "NEW_DATA_NO_NBE_READ",
    tile_state_ram.read_during_write_mode_mixed_ports = "OLD_DATA",
    tile_state_ram.widthad_a = 12,
    tile_state_ram.widthad_b = 12,
    tile_state_ram.width_a = 2,
    tile_state_ram.width_b = 2,
    tile_state_ram.width_byteena_a = 1,
    tile_state_ram.width_byteena_b = 1;
end endgenerate
`else
always @(posedge clk) begin
    render_q_sim <= tile_state[(rstt==R_IDLE || rstt==R_DROP) ?
                                           logical_addr[22:11]
                                            : saved_line[18:7]];
end

always @(posedge clk) begin
    dma_q_sim <= tile_state[state_addr];
    if(state_we[0]) tile_state[state_addr][ 1: 0] <= state_d[ 1: 0];
    if(state_we[1]) tile_state[state_addr][ 3: 2] <= state_d[ 3: 2];
    if(state_we[2]) tile_state[state_addr][ 5: 4] <= state_d[ 5: 4];
    if(state_we[3]) tile_state[state_addr][ 7: 6] <= state_d[ 7: 6];
    if(state_we[4]) tile_state[state_addr][ 9: 8] <= state_d[ 9: 8];
    if(state_we[5]) tile_state[state_addr][11:10] <= state_d[11:10];
    if(state_we[6]) tile_state[state_addr][13:12] <= state_d[13:12];
    if(state_we[7]) tile_state[state_addr][15:14] <= state_d[15:14];
end
`endif

wire [1:0] render_lane = get_lane(render_q,saved_line[6:4]);
wire [1:0] pre_lane    = get_lane(render_q,pre_addr[10:8]);
wire prelaunch = init_done && rstt==R_DROP && !physical_ok && logical_rd &&
                 pre_valid && pre_addr==logical_addr &&
                 !commit && !commit_busy;

always @(posedge clk, posedge rst) begin
    if(rst) begin
        rstt<=R_IDLE; saved_line<=0; saved_bank<=0;
        pre_addr<=0; pre_valid<=0;
    end else if(!init_done)begin
        rstt<=R_IDLE; saved_line<=0; saved_bank<=0;
        pre_addr<=0; pre_valid<=0;
    end else begin
        if(commit || commit_busy) pre_valid<=0;
        case(rstt)
        R_IDLE: if(logical_rd && !commit && !commit_busy) begin
            saved_line<=logical_addr[22:4];
            pre_valid<=0;
            rstt<=R_META;
        end
        R_META: begin
            saved_bank<=render_lane[0];
            // The synchronous metadata address was registered while R_IDLE
            // accepted logical_rd, hence render_lane is valid throughout this
            // cycle.  Launch the physical cache read now and accept even its
            // earliest possible response instead of inserting an idle cycle.
            rstt<=physical_ok ? R_DROP : R_WAIT;
        end
        R_WAIT: if(physical_ok) rstt<=R_DROP;
        R_DROP: begin
            // The broker's mandatory low phase presents the successor address
            // without asserting logical_rd.  Register it alongside the
            // synchronous metadata result; a later exact-line comparison is
            // the validity token, so an abort or changed successor is safe.
            if(!logical_rd && !commit && !commit_busy) begin
                pre_addr<=logical_addr;
                pre_valid<=1;
            end
            if(!physical_ok) begin
              if(logical_rd && !commit && !commit_busy) begin
                // A complete low phase has retired the old cache request.
                saved_line<=logical_addr[22:4];
                if(prelaunch) begin
                    // Metadata was looked up while rd was low.  physical_rd is
                    // already asserted combinationally for this acceptance
                    // edge, so retain its bank and wait for the cache response.
                    saved_bank<=pre_lane[0];
                    pre_valid<=0;
                    rstt<=R_WAIT;
                end else begin
                    // Missing/stale hint: retain the proven fast-rearm path.
                    pre_valid<=0;
                    rstt<=R_META;
                end
              end else if(!logical_rd) begin
                pre_valid<=0;
                rstt<=R_IDLE;
              end
            end
        end
        default: rstt<=R_IDLE;
        endcase
    end
end

wire [18:0] physical_line = prelaunch ? pre_addr[22:4] : saved_line;
wire physical_bank = prelaunch ? pre_lane[0] :
                     rstt==R_META ? render_lane[0] : saved_bank;
assign physical_addr = (physical_bank ? SHADOW_BASE : PRIMARY_BASE)
                     + {4'd0,physical_line};
assign physical_rd   = init_done && (rstt==R_META || rstt==R_WAIT || prelaunch);
assign logical_data  = physical_data;
assign logical_ok    = physical_rd && physical_ok;

endmodule
