// DDRAM-compatible (64-bit, burst 1) slave on the Pocket's 16-bit SDRAM. clk = 48 MHz, SDRAM clock = inverted clk, CL2.
module ddram_sdram #(parameter [28:0] BASE_W = 29'h07800000) (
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
    typedef enum logic [2:0] {S_INIT, S_IDLE, S_RCD, S_WR, S_RD, S_WAIT} st_t;
    st_t st = S_INIT;
    logic [15:0] icnt = '0;
    logic  [8:0] rcnt = '0;
    logic        ref_due = 1'b0, is_we = 1'b0, dq_oe = 1'b0;
    logic  [3:0] n = '0;
    logic [21:0] w = '0;                    // 64-bit word index (32 MB)
    logic [63:0] d = '0;
    logic  [7:0] m = '0;
    logic [15:0] dq_o = '0;
    wire  [28:0] rel = addr - BASE_W;

    assign dram_dq = dq_oe ? dq_o : 16'hzzzz;
    assign dram_cke = 1'b1;
    assign busy = st != S_IDLE || ref_due;

    always_ff @(posedge clk) begin
        {dram_ras_n, dram_cas_n, dram_we_n} <= NOP;
        dq_oe <= 1'b0;
        dram_dqm <= 2'b00;
        dout_ready <= 1'b0;
        if (rcnt == 9'd370) begin rcnt <= '0; ref_due <= 1'b1; end else rcnt <= rcnt + 9'd1;
        if (init) begin
            st <= S_INIT; icnt <= '0; ready <= 1'b0; dram_dqm <= 2'b11;
        end else case (st)
            S_INIT: begin                   // 200 us, precharge all, 2 refresh, mode: CL2 burst 1
                icnt <= icnt + 16'd1;
                if (icnt < 16'd12000) dram_dqm <= 2'b11;
                if (icnt == 16'd12000) begin {dram_ras_n, dram_cas_n, dram_we_n} <= PRE; dram_a <= 13'h400; end
                if (icnt == 16'd12008 || icnt == 16'd12020) {dram_ras_n, dram_cas_n, dram_we_n} <= REF;
                if (icnt == 16'd12032) begin {dram_ras_n, dram_cas_n, dram_we_n} <= MRS; dram_a <= 13'h020; dram_ba <= 2'b00; end
                if (icnt == 16'd12040) begin st <= S_IDLE; ready <= 1'b1; ref_due <= 1'b0; end
            end
            S_IDLE: begin
                if (ref_due) begin
                    {dram_ras_n, dram_cas_n, dram_we_n} <= REF;
                    ref_due <= 1'b0; n <= 4'd4; st <= S_WAIT;
                end else if (rd || we) begin
                    is_we <= we; w <= rel[21:0]; d <= din; m <= be;
                    {dram_ras_n, dram_cas_n, dram_we_n} <= ACT;
                    dram_a <= rel[20:8]; dram_ba <= 2'b00;      // row; col = {word[7:0], beat}
                    n <= '0; st <= S_RCD;
                end
            end
            S_RCD: st <= is_we ? S_WR : S_RD;
            S_WR: begin
                {dram_ras_n, dram_cas_n, dram_we_n} <= WR;
                dram_a <= {2'b00, n[1:0] == 2'd3, w[7:0], n[1:0]};
                dq_oe <= 1'b1;
                dq_o <= d[{n[1:0], 4'd0} +: 16];
                dram_dqm <= ~m[{n[1:0], 1'b0} +: 2];
                n <= n + 4'd1;
                if (n == 4'd3) begin n <= 4'd3; st <= S_WAIT; end
            end
            S_RD: begin                     // READ n is registered at step n; its data is captured at step n+2 (CL2 on the inverted clock)
                if (n < 4'd4) begin
                    {dram_ras_n, dram_cas_n, dram_we_n} <= RD;
                    dram_a <= {2'b00, n[1:0] == 2'd3, w[7:0], n[1:0]};
                end
                if (n >= 4'd2) dout <= {dram_dq, dout[63:16]};
                n <= n + 4'd1;
                if (n == 4'd5) begin dout_ready <= 1'b1; n <= 4'd1; st <= S_WAIT; end
            end
            S_WAIT: if (n == 4'd0) st <= S_IDLE; else n <= n - 4'd1;
            default: st <= S_IDLE;
        endcase
    end
endmodule
