// DDRAM-compatible (64-bit, burst 1) slave on the Pocket's 16-bit SDRAM, pipelined and bank interleaved.
// From the Sega System 16 port. clk 48 / 70 MHz, SDRAM clock = inverted clk, CL2, burst length 4, auto precharge. Requests complete in order.
// Read data is captured on the FALLING edge of clk (valid ~1.5 clocks + clock-out delay + tAC after READ). SLOW_RCD: tRCD 2 clocks (70 MHz).
// One request per 4 clocks across banks (data bus limit), one per 7 clocks within a bank.
module ddram_sdram #(parameter [28:0] BASE_W = 29'h07800000, parameter int INIT_N = 12000, parameter bit SLOW_RCD = 0) (
    input  logic        clk, init,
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

    logic [15:0] icnt = '0;
    logic  [8:0] rcnt = '0;
    logic        ref_due = 1'b0, run = 1'b0;
    logic  [3:0] ref_wait = '0;

    // one accepted request waiting for its ACT
    logic        p_v = 1'b0, p_we = 1'b0;
    logic [21:0] p_w = '0;
    logic [63:0] p_d = '0;
    logic  [7:0] p_m = '0;
    // request whose column command is due this clock
    logic        c_v = 1'b0, c_we = 1'b0;
    logic  [1:0] c_ba = '0;
    logic  [7:0] c_col = '0;
    logic [63:0] c_d = '0;
    logic  [7:0] c_m = '0;

    logic  [3:0] bank_t [4];   // clocks until the bank may be activated again
    logic  [3:0] rd_t = '0, wr_t = '0;          // clocks until an ACT for a read / write fits the data bus
    logic  [5:0] cap = '0;                      // read data pipeline
    logic  [5:0] last = '0;
    logic  [1:0] wbeat = '0;
    logic        wr_on = 1'b0, dq_oe = 1'b0;
    logic [63:0] wd = '0;
    logic  [7:0] wm = '0;
    logic [15:0] dq_o = '0;
    logic [15:0] dq_i = '0;   // I/O-cell capture register (FAST_INPUT_REGISTER): keeps pin-to-flop delay fixed and short
    always_ff @(negedge clk) dq_i <= dram_dq;
    logic        rcd = 1'b0;  // extra tRCD clock pending

    wire [28:0] rel = addr - BASE_W;
    // bank from the 256 KB chunk, folded with the 1 MB half, so tile planes and sprite hi/lo land apart
    wire  [1:0] p_ba  = p_w[16:15] ^ p_w[18:17];
    wire [12:0] p_row = {p_w[21:17], p_w[14:7]};        // column = {p_w[6:0], beat}
    wire        p_go  = run && p_v && !ref_due && ref_wait == 0 && !c_v && bank_t[p_ba] == 0 &&
                        (p_we ? wr_t == 0 : rd_t == 0);
    wire        all_idle = !p_go && !c_v && !wr_on && cap == 0 && bank_t[0] == 0 && bank_t[1] == 0 &&
                           bank_t[2] == 0 && bank_t[3] == 0;

    assign dram_dq  = dq_oe ? dq_o : 16'hzzzz;
    assign dram_cke = 1'b1;
    assign busy     = !run || p_v;

    always_ff @(posedge clk) begin
        {dram_ras_n, dram_cas_n, dram_we_n} <= NOP;
        dq_oe      <= 1'b0;
        dram_dqm   <= 2'b00;
        dout_ready <= 1'b0;
        if (rcnt == 9'd370) begin rcnt <= '0; ref_due <= 1'b1; end else rcnt <= rcnt + 9'd1;
        for (int i = 0; i < 4; i++) if (bank_t[i] != 0) bank_t[i] <= bank_t[i] - 4'd1;
        if (rd_t != 0) rd_t <= rd_t - 4'd1;
        if (wr_t != 0) wr_t <= wr_t - 4'd1;
        if (ref_wait != 0) ref_wait <= ref_wait - 4'd1;

        // read capture: command registered at t, beats in dq_i at t+2.5 .. t+5.5, moved to dout one clock later
        cap  <= {cap[4:0], 1'b0};
        last <= {last[4:0], 1'b0};
        if (cap[2] || cap[3] || cap[4] || cap[5]) dout <= {dq_i, dout[63:16]};
        if (last[5]) dout_ready <= 1'b1;

        // write beats 1 .. 3
        if (wr_on) begin
            dq_oe    <= 1'b1;
            dq_o     <= wd[{wbeat, 4'd0} +: 16];
            dram_dqm <= ~wm[{wbeat, 1'b0} +: 2];
            wbeat    <= wbeat + 2'd1;
            if (wbeat == 2'd3) wr_on <= 1'b0;
        end

        if (!p_v && run && (rd || we)) begin
            p_v <= 1'b1; p_we <= we; p_w <= rel[21:0]; p_d <= din; p_m <= be;
        end

        if (init) begin
            run <= 1'b0; ready <= 1'b0; icnt <= '0; dram_dqm <= 2'b11; p_v <= 1'b0; c_v <= 1'b0;
            wr_on <= 1'b0; cap <= '0; last <= '0;
            for (int i = 0; i < 4; i++) bank_t[i] <= '0;
        end else if (!run) begin            // 200 us, precharge all, 2 refresh, mode: CL2, burst 4
            icnt <= icnt + 16'd1;
            if (icnt < 16'(INIT_N)) dram_dqm <= 2'b11;
            if (icnt == 16'(INIT_N)) begin {dram_ras_n, dram_cas_n, dram_we_n} <= PRE; dram_a <= 13'h400; end
            if (icnt == 16'(INIT_N + 8) || icnt == 16'(INIT_N + 20)) {dram_ras_n, dram_cas_n, dram_we_n} <= REF;
            if (icnt == 16'(INIT_N + 32)) begin {dram_ras_n, dram_cas_n, dram_we_n} <= MRS; dram_a <= 13'h022; dram_ba <= 2'b00; end
            if (icnt == 16'(INIT_N + 40)) begin run <= 1'b1; ready <= 1'b1; ref_due <= 1'b0; end
        end else if (c_v && rcd) begin
            rcd <= 1'b0;
        end else if (c_v) begin             // column command (tRCD = 1 clock, 2 with SLOW_RCD)
            {dram_ras_n, dram_cas_n, dram_we_n} <= c_we ? WR : RD;
            dram_ba <= c_ba;
            dram_a  <= {2'b00, 1'b1, c_col[7:0], 2'b00};          // A10 = auto precharge
            c_v     <= 1'b0;
            if (c_we) begin
                dq_oe <= 1'b1; dq_o <= c_d[15:0]; dram_dqm <= ~c_m[1:0];
                wd <= c_d; wm <= c_m; wbeat <= 2'd1; wr_on <= 1'b1;
            end else begin
                cap[0] <= 1'b1; last[0] <= 1'b1;
            end
        end else if (p_go) begin
            {dram_ras_n, dram_cas_n, dram_we_n} <= ACT;
            dram_a  <= p_row; dram_ba <= p_ba;
            c_v <= 1'b1; rcd <= SLOW_RCD; c_we <= p_we; c_ba <= p_ba; c_col <= {1'b0, p_w[6:0]}; c_d <= p_d; c_m <= p_m;
            p_v <= 1'b0;
            if (p_we) begin bank_t[p_ba] <= SLOW_RCD ? 4'd11 : 4'd9; rd_t <= 4'd6; wr_t <= 4'd4; end
            else      begin bank_t[p_ba] <= SLOW_RCD ? 4'd8 : 4'd6; rd_t <= 4'd3; wr_t <= 4'd8; end
        end else if (ref_due && all_idle) begin
            {dram_ras_n, dram_cas_n, dram_we_n} <= REF;
            ref_due <= 1'b0; ref_wait <= 4'd5;
        end
    end
endmodule
