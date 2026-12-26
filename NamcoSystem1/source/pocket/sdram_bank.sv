// DDRAM-compatible (64-bit, burst 1) slave on the Pocket's 16-bit SDRAM with overlapped bank access.
// clk = 49.152 MHz, SDRAM clock = inverted clk, CL2, read burst 4, single writes, auto precharge.
// A read is accepted every 4 clocks when it targets a free bank; answers return in order, 8 clocks after accept.
// Read data is captured on the falling edge (middle of the data window) by the input registers in the pins.
module sdram_bank #(parameter [28:0] BASE_W = 29'h07800000) (
    input  logic        clk, init,            // init = !pll_locked
    output logic        busy,
    input  logic        rd, we,
    input  logic [28:0] addr,
    input  logic [63:0] din,
    input  logic  [7:0] be,
    output logic [63:0] dout,
    output logic        dout_ready,
    output logic        ready,
    output logic [12:0] dram_a,
    output logic  [1:0] dram_ba,
    inout  wire  [15:0] dram_dq,
    output logic  [1:0] dram_dqm,
    output logic        dram_cke, dram_ras_n, dram_cas_n, dram_we_n
);
    localparam [2:0] NOP = 3'b111, ACT = 3'b011, RD = 3'b101, WR = 3'b100, PRE = 3'b010, REF = 3'b001, MRS = 3'b000;

    wire [28:0] rel = addr - BASE_W;
    wire [20:0] w   = rel[20:0];              // 64-bit word index (16 MB)
    // XOR hash: ROM rows of one scan line share their low bits, so the bank also takes tile / sprite code bits
    wire  [1:0] bk  = w[1:0] ^ w[4:3] ^ w[6:5] ^ w[8:7];

    logic [15:0] icnt = '0;
    logic  [8:0] rcnt = '0;
    logic        ref_due = 1'b0, dq_oe = 1'b0;
    logic [15:0] dq_o = '0;
    logic  [3:0] bcnt [4];                    // clocks until a bank may be activated again
    initial for (int i = 0; i < 4; i++) bcnt[i] = 4'd0;
    logic  [1:0] gap = '0;                    // command / data bus spacing between reads
    logic  [7:0] v = '0;                      // read pipeline, one bit per clock since accept
    logic  [3:0] wn = '0;                     // write sequencer (0 = idle)
    logic  [3:0] rfc = '0;                    // refresh recovery
    logic [12:0] col_r = '0;
    logic  [1:0] bank_r = '0;
    logic [63:0] d = '0;
    logic  [7:0] m = '0;

    logic [15:0] dq_n = '0;
    always_ff @(negedge clk) dq_n <= dram_dq;

    assign dram_dq  = dq_oe ? dq_o : 16'hzzzz;
    assign dram_cke = 1'b1;

    wire banks_idle = bcnt[0] == 0 && bcnt[1] == 0 && bcnt[2] == 0 && bcnt[3] == 0;
    wire quiet      = v == 0 && banks_idle && wn == 0 && rfc == 0;
    wire rd_ok      = gap == 0 && bcnt[bk] == 0 && wn == 0 && rfc == 0;
    assign busy     = !ready || ref_due || (we ? !quiet : !rd_ok);

    wire take_rd = !init && ready && rd && !busy;
    wire take_wr = !init && ready && we && !busy;

    always_ff @(posedge clk) begin
        {dram_ras_n, dram_cas_n, dram_we_n} <= NOP;
        dq_oe      <= 1'b0;
        dram_dqm   <= 2'b00;
        dout_ready <= v[7];
        v          <= {v[6:0], take_rd};
        if (gap != 0) gap <= gap - 2'd1;
        if (rfc != 0) rfc <= rfc - 4'd1;
        for (int i = 0; i < 4; i++) if (bcnt[i] != 0) bcnt[i] <= bcnt[i] - 4'd1;
        if (rcnt == 9'd370) begin rcnt <= '0; ref_due <= 1'b1; end else rcnt <= rcnt + 9'd1;
        if (v[4] || v[5] || v[6] || v[7]) dout <= {dq_n, dout[63:16]};

        if (init) begin
            icnt <= '0; ready <= 1'b0; dram_dqm <= 2'b11; v <= '0; wn <= '0; ref_due <= 1'b0;
        end else if (!ready) begin            // 200 us, precharge all, 2 refresh, mode: CL2, BL4, single write
            icnt <= icnt + 16'd1;
            ref_due <= 1'b0;
            if (icnt < 16'd12000) dram_dqm <= 2'b11;
            if (icnt == 16'd12000) begin {dram_ras_n, dram_cas_n, dram_we_n} <= PRE; dram_a <= 13'h400; end
            if (icnt == 16'd12008 || icnt == 16'd12020) {dram_ras_n, dram_cas_n, dram_we_n} <= REF;
            if (icnt == 16'd12032) begin {dram_ras_n, dram_cas_n, dram_we_n} <= MRS; dram_a <= 13'h222; dram_ba <= 2'b00; end
            if (icnt == 16'd12040) ready <= 1'b1;
        end else begin
            if (take_rd) begin
                {dram_ras_n, dram_cas_n, dram_we_n} <= ACT;
                dram_a <= {2'b00, w[20:10]}; dram_ba <= bk;
                col_r <= {2'b00, 1'b1, w[9:2], 2'b00}; bank_r <= bk;   // A10 = auto precharge
                gap <= 2'd3;
                bcnt[bk] <= 4'd8;
            end
            if (v[1]) begin
                {dram_ras_n, dram_cas_n, dram_we_n} <= RD;
                dram_a <= col_r; dram_ba <= bank_r;
            end
            if (take_wr) begin
                {dram_ras_n, dram_cas_n, dram_we_n} <= ACT;
                dram_a <= {2'b00, w[20:10]}; dram_ba <= bk;
                col_r <= {2'b00, 1'b0, w[9:2], 2'b00}; bank_r <= bk; d <= din; m <= be;
                wn <= 4'd1;
            end
            if (wn != 0) begin
                wn <= wn + 4'd1;
                if (wn >= 4'd2 && wn <= 4'd5) begin            // four single writes, precharge on the last
                    {dram_ras_n, dram_cas_n, dram_we_n} <= WR;
                    dram_a <= col_r | {2'b00, wn == 4'd5, 10'd0} | {11'd0, 2'(wn - 4'd2)};
                    dram_ba <= bank_r;
                    dq_oe <= 1'b1;
                    dq_o <= d[{2'(wn - 4'd2), 4'd0} +: 16];
                    dram_dqm <= ~m[{2'(wn - 4'd2), 1'b0} +: 2];
                end
                if (wn == 4'd9) wn <= '0;
            end
            if (ref_due && quiet) begin
                {dram_ras_n, dram_cas_n, dram_we_n} <= REF;
                ref_due <= 1'b0; rfc <= 4'd5;
            end
        end
    end
endmodule
