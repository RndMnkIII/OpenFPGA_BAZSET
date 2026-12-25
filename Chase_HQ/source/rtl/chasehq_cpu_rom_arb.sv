// =============================================================================
// chasehq_cpu_rom_arb.sv
// Two-client arbiter for SDRAM port1 (the dedicated single-word CPU read port
// that Superman/Gigandes use for their 68000 program fetch).
//
// Chase H.Q. has TWO 68000s, so unlike the single-CPU sibling cores it can't
// wire one CPU straight to port1. This arbiter round-robins main/sub program
// fetches onto that one port. It is deliberately NOT chasehq_burst_mux: these
// are single-word random reads with no burst streaming, so the whole
// burst_dout_valid/beat-accumulator path (and the same-cycle accept race that
// had to be fixed there) simply doesn't apply.
//
// Client protocol (level-based, matches how the CPUs' DTACK is generated):
//   x_req   held high for the duration of the bus cycle wanting a ROM word
//   x_valid goes high once x_dout holds the word for THIS x_req, and stays
//           high until x_req drops -- so the CPU side can just use it as
//           "DTACK may now assert".
// Port-1 side is the usual sdram.sv toggle protocol: flip sd_req to start,
// the transfer is complete when sd_ack == sd_req, sd_dout valid at that point.
// =============================================================================

`timescale 1ns / 1ps

module chasehq_cpu_rom_arb (
    input  logic        clk,
    input  logic        reset,

    input  logic        a_req,
    input  logic [24:1] a_addr,
    output logic [15:0] a_dout,
    output logic        a_valid,

    input  logic        b_req,
    input  logic [24:1] b_addr,
    output logic [15:0] b_dout,
    output logic        b_valid,

    output logic [24:1] sd_addr,
    output logic        sd_req,
    input  logic        sd_ack,
    input  logic [15:0] sd_dout
);

    typedef enum logic [1:0] { S_IDLE, S_WAIT } state_t;
    state_t state;

    logic serving;   // 0 = A currently in flight, 1 = B
    logic last_b;    // round-robin: who went last
    // Address belonging to the transaction currently in S_WAIT.  The CPU
    // address bus is not guaranteed to remain unchanged until SDRAM returns;
    // using the live bus here can associate a returned word with the next
    // CPU cycle and poison the small cache.
    logic [24:1] serving_addr;
    localparam int CACHE_LINES = 8;
    logic        a_cache_valid [0:CACHE_LINES-1];
    logic        b_cache_valid [0:CACHE_LINES-1];
    logic [24:1] a_cache_addr  [0:CACHE_LINES-1];
    logic [24:1] b_cache_addr  [0:CACHE_LINES-1];
    logic [15:0] a_cache_data  [0:CACHE_LINES-1];
    logic [15:0] b_cache_data  [0:CACHE_LINES-1];
    wire [2:0] a_cache_idx = a_addr[4:2];
    wire [2:0] b_cache_idx = b_addr[4:2];

    always_ff @(posedge clk) begin
        if (reset) begin
            state   <= S_IDLE;
            sd_req  <= 1'b0;
            a_valid <= 1'b0;
            b_valid <= 1'b0;
            serving <= 1'b0;
            last_b  <= 1'b0;
            serving_addr <= '0;
            for (integer ci = 0; ci < CACHE_LINES; ci = ci + 1) begin
                a_cache_valid[ci] <= 1'b0;
                b_cache_valid[ci] <= 1'b0;
            end
        end else begin
            // A completed read stays valid only as long as the CPU is still
            // in that bus cycle; dropping req arms the next fetch.
            if (!a_req) a_valid <= 1'b0;
            if (!b_req) b_valid <= 1'b0;

            case (state)
            S_IDLE: begin
                // Round-robin so a tight loop in one CPU can't starve the
                // other. Only start a fetch for a request that isn't already
                // satisfied, otherwise a held req would refetch forever.
                if (a_req && !a_valid && a_cache_valid[a_cache_idx] &&
                    (a_cache_addr[a_cache_idx] == a_addr)) begin
                    a_dout  <= a_cache_data[a_cache_idx];
                    a_valid <= 1'b1;
                end else if (b_req && !b_valid && b_cache_valid[b_cache_idx] &&
                             (b_cache_addr[b_cache_idx] == b_addr)) begin
                    b_dout  <= b_cache_data[b_cache_idx];
                    b_valid <= 1'b1;
                end else if (a_req && !a_valid && (!(b_req && !b_valid) || last_b)) begin
                    sd_addr <= a_addr;
                    serving_addr <= a_addr;
                    sd_req  <= ~sd_req;
                    serving <= 1'b0;
                    last_b  <= 1'b0;
                    state   <= S_WAIT;
                end else if (b_req && !b_valid) begin
                    sd_addr <= b_addr;
                    serving_addr <= b_addr;
                    sd_req  <= ~sd_req;
                    serving <= 1'b1;
                    last_b  <= 1'b1;
                    state   <= S_WAIT;
                end
            end

            S_WAIT: if (sd_ack == sd_req) begin
                if (!serving) begin
                    a_dout  <= sd_dout;
                    if (a_req && (a_addr == serving_addr)) begin
                        a_cache_valid[serving_addr[4:2]] <= 1'b1;
                        a_cache_addr[serving_addr[4:2]]  <= serving_addr;
                        a_cache_data[serving_addr[4:2]]  <= sd_dout;
                    end
                    // Guard against the CPU having ended its cycle while the
                    // read was in flight -- don't assert valid for a bus
                    // cycle that no longer exists.
                    a_valid <= a_req && (a_addr == serving_addr);
                end else begin
                    b_dout  <= sd_dout;
                    if (b_req && (b_addr == serving_addr)) begin
                        b_cache_valid[serving_addr[4:2]] <= 1'b1;
                        b_cache_addr[serving_addr[4:2]]  <= serving_addr;
                        b_cache_data[serving_addr[4:2]]  <= sd_dout;
                    end
                    b_valid <= b_req && (b_addr == serving_addr);
                end
                state <= S_IDLE;
            end
            endcase
        end
    end

endmodule
