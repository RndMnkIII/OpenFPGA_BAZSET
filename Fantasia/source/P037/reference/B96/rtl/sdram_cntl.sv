// sdram_cntl.sv — SDRAM controller for the DE10-nano W9825G6KH (32MB, 16-bit)
// at 48MHz. Mode register: BL1 sequential, CL=3.
//
//  Port A (singles): CPU/OKI/VIEW2/sprite reads+writes. A single read/write
//    issues ACTIVE + READ/WRITE, latches the first word (CL3), then
//    terminates the burst via PRECHARGE (DQM masks the remainder of writes).
//  Port B (video): framebuffer line prefetch — one full-page READ streams
//    words; the controller counts 256 valid words then precharges.
//  Auto-refresh every 7.8125us with safe deferral until the active access completes.
module sdram_cntl #(
    parameter CLK_HZ = 48_000_000,
    parameter BURST_WORDS = 256
)(
    input  logic        clk,
    input  logic        reset,

    // port A: single access (hold a_req until a_ack)
    input  logic [22:0] a_addr,       // word address
    input  logic        a_we,
    input  logic [1:0]  a_be,         // byte enables: [1]=DQ15:8, [0]=DQ7:0
    input  logic [15:0] a_din,
    input  logic        a_req,
    input  logic        a_new,        // explicit first cycle of a new held request
    output logic        a_ack,        // read: data valid; write: accepted
    output logic [15:0] a_dout,
    output logic        dbg_idle,     // diagnostics: init done, in S_IDLE

    // port B: framebuffer burst (row-aligned word address)
    input  logic [22:0] b_addr,
    input  logic        b_req,        // hold until b_busy
    output logic        b_busy,
    output logic        b_valid,      // data word valid this tick
    output logic [15:0] b_dout,
    output logic        b_done,       // burst finished

    // SDRAM pins
    output logic [12:0] DRAM_ADDR,
    output logic [1:0]  DRAM_BA,
    output logic        DRAM_CKE,
    output logic        DRAM_CS_N,
    output logic        DRAM_RAS_N,
    output logic        DRAM_CAS_N,
    output logic        DRAM_WE_N,
    inout  logic [15:0] DRAM_DQ,
    output logic [1:0]  DRAM_DQM
);

  // W9825G6KH requires 8192 refreshes per 64ms: 7.8125us.  The active
  // controller clock is 48MHz, therefore 375 clock ticks between refreshes.
  localparam int REFRESH_INTERVAL = 375;    // 7.8125us @ 48MHz
  localparam int INIT_WAIT        = 20000;  // >200us power-up
  localparam [2:0] T_RCD = 3'd2;            // ACTIVE->READ/WRITE (ticks)
  localparam [2:0] T_CAS = 3'd3;            // READ->data valid  (CL3 + margin)

  localparam [3:0] CMD_NOP     = 4'b0111,
                   CMD_ACTIVE  = 4'b0011,
                   CMD_READ    = 4'b0101,
                   CMD_WRITE   = 4'b0100,
                   CMD_PRECH   = 4'b0010,
                   CMD_REFRESH = 4'b0001,
                   CMD_MODE    = 4'b0000;

  logic [3:0] cmd;
  logic [12:0] a;
  logic [1:0] ba, dqm;
  assign {DRAM_CS_N, DRAM_RAS_N, DRAM_CAS_N, DRAM_WE_N} = cmd;
  assign DRAM_ADDR = a;
  assign DRAM_BA = ba;
  assign DRAM_DQM = dqm;
  assign DRAM_CKE = 1'b1;

  typedef enum logic [3:0] { S_INIT, S_MRS, S_REFRESH, S_PRECH, S_IDLE,
                             S_A_ACTIVE, S_A_READ, S_A_CAPTURE, S_A_WRITE,
                             S_B_ACTIVE, S_B_READ, S_A_PRECH, S_B_PRECH } state_t;
  state_t state;

  logic [15:0] init_cnt;
  logic [3:0]  init_refresh_count;
  logic        init_sequence;
  logic [11:0] refresh_cnt;
  logic [2:0]  t;
  logic [8:0]  burst_cnt;      // BL1 read commands issued on port B
  logic [8:0]  burst_ret;      // captured words returned on port B
  logic        prech_req;
  logic [3:0]  bank_open;
  logic [12:0] bank_row [0:3];
  logic        prech_to_refresh;
  // A held Port-A request must not be accepted twice after ACK. The producer
  // supplies a_new when it intentionally begins the next transaction, so the
  // controller never has to guess transaction identity from bus-value changes.
  logic        a_blocked;
  logic        a_new_pending; // latch explicit new-transaction pulse until S_IDLE accepts it
  logic        b_blocked; // require b_req to drop after each burst before re-accept
  wire [1:0] a_req_bank = {1'b0, a_addr[22]};
  wire [12:0] a_req_row = a_addr[21:9];
  wire [1:0] b_req_bank = {1'b0, b_addr[22]};
  wire [12:0] b_req_row = b_addr[21:9];

  // Byte address: ports carry WORD addresses (a_addr is a 23-bit word
  // address, see header); the row/col/bank slicing below is the linear BYTE
  // map of the 32MB part {bank[24:23], row[22:10], col[9:0]}, so the word
  // address is shifted left once on latch.
  logic [24:0] ca_addr;
  logic        ca_we;
  logic [1:0]  ca_be;
  logic [15:0] ca_din;
  logic [24:0] cb_addr;
  wire refresh_due = (refresh_cnt >= REFRESH_INTERVAL[11:0]);
  wire b_grant = b_req && !b_blocked && !refresh_due && (state == S_IDLE);

  assign a_ack  = a_ack_r;
  logic a_ack_r;
  logic [15:0] a_dout_r;
  // Port-A read data MUST be registered at the ack edge, not passed through
  // from DRAM_DQ.  The SDRAM (inverted clock) drives BL1 read data only
  // during [mid-cycle K+4, mid-cycle K+5); the ack fires at posedge K+5,
  // which is the one FPGA edge safely inside that window.  Consumers act on
  // a_ack one clock later and would sample a tri-stated bus.  (Port B
  // already registers b_dout_r the same way.)
  assign a_dout = a_dout_r;
  assign b_busy = (state == S_B_PRECH) || (state == S_B_ACTIVE) || (state == S_B_READ);
  assign b_valid = b_valid_r;
  logic b_valid_r;
  assign b_dout = b_dout_r;
  logic [15:0] b_dout_r;
  assign b_done = b_done_r;
  logic b_done_r;
  assign dbg_idle = (state == S_IDLE);

  // Unconditional pin capture so Quartus can pack these flops into the DQ
  // input IOEs. Capture on the clk_sys falling edge, which is the SDRAM_CLK
  // rising edge. For a returned read beat this samples the PREVIOUS beat at
  // the end of its guaranteed tOH window, instead of trying to reach a
  // positive-edge register only ~4ns after worst-case tAC. The controller
  // already consumes dq_in on the following clk_sys positive edge, so the
  // externally visible Port-A/Port-B transaction timing is unchanged.
  logic [15:0] dq_in;
  always_ff @(negedge clk) dq_in <= DRAM_DQ;

  always_comb begin
    cmd = CMD_NOP; a = 13'd0; ba = 2'd0; dqm = 2'b11;
    unique case (state)
      S_INIT: ;
      // mode register load: full-page sequential burst, CL3
      // (A[2:0]=burst len 1, A3=0 sequential, A[6:4]=CL3, A[8:7]=0)
      // BL=1, sequential, CAS latency=3, burst read/write.  0x180 used
      // previously selected reserved mode bits and did not select CL3.
      S_MRS:      if (t == 0) begin cmd = CMD_MODE; a = 13'h030; ba = 2'b00; end
      S_IDLE:     ;
      // A refresh command is a one-clock command.  The remaining cycles are
      // NOPs while tRFC elapses; repeatedly asserting REFRESH is illegal.
      S_REFRESH:  if (t == 0) cmd = CMD_REFRESH;
      S_PRECH:    if (t == 0) begin cmd = CMD_PRECH; a[10] = 1'b1; dqm = 2'b00; end
      S_A_PRECH:  if (t == 0) begin cmd = CMD_PRECH; a[10] = 1'b0; ba = ca_addr[24:23]; dqm = 2'b00; end
      S_B_PRECH:  if (t == 0) begin cmd = CMD_PRECH; a[10] = 1'b0; ba = cb_addr[24:23]; dqm = 2'b00; end
      S_A_ACTIVE: begin cmd = CMD_ACTIVE;  a = ca_addr[22:10]; ba = ca_addr[24:23]; dqm = 2'b00; end
      // W9825G6KH has 512 word columns; ca_addr is a byte address
      // internally, so ca_addr[9:1] selects the complete word column.
      S_A_READ:   if (t == 0) begin cmd = CMD_READ;  a = {4'b0000, ca_addr[9:1]}; ba = ca_addr[24:23]; dqm = 2'b00; end
      S_A_CAPTURE: ;
      S_A_WRITE:  if (t == 0) begin cmd = CMD_WRITE; a = {4'b0000, ca_addr[9:1]}; ba = ca_addr[24:23]; dqm = {~ca_be[1], ~ca_be[0]}; end
      S_B_ACTIVE: begin cmd = CMD_ACTIVE;  a = cb_addr[22:10]; ba = cb_addr[24:23]; dqm = 2'b00; end
      // The framebuffer port is a sequence of BL1 reads. cb_addr is a byte
      // address internally, so [9:1] is the complete 9-bit word column.
      // The old [9:0] expression aliased column 256 onto column 0 in the
      // behavioral model and on the 512-word SDRAM row boundary.
      S_B_READ:   if (burst_cnt < BURST_WORDS) begin cmd = CMD_READ; a = {4'b0000, (cb_addr[9:1] + burst_cnt)}; ba = cb_addr[24:23]; dqm = 2'b00; end
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) begin
      state <= S_INIT; init_cnt <= 0; init_refresh_count <= 0; init_sequence <= 1'b1; refresh_cnt <= 0;
      t <= 0; burst_cnt <= 0; burst_ret <= 0; prech_req <= 0;
      bank_open <= 4'b0000; prech_to_refresh <= 1'b0; a_blocked <= 1'b0; a_new_pending <= 1'b0; b_blocked <= 1'b0;
      bank_row[0] <= 13'd0; bank_row[1] <= 13'd0; bank_row[2] <= 13'd0; bank_row[3] <= 13'd0;
      a_ack_r <= 0; b_valid_r <= 0; b_done_r <= 0; b_dout_r <= 16'h0000;
      a_dout_r <= 16'h0000;
      ca_addr <= 0; ca_we <= 0; ca_be <= 2'b11; ca_din <= 0; cb_addr <= 0;
    end else begin
      a_ack_r <= 0; b_valid_r <= 0; b_done_r <= 0;
      if (!a_req) begin
        a_blocked <= 1'b0;
        a_new_pending <= 1'b0;
      end else if (a_new) begin
        // The arbiter/downloader can announce a fresh transaction while the
        // controller is still in refresh or a Port-B burst. Remember it until
        // S_IDLE actually consumes the request; never lose a one-cycle pulse.
        a_new_pending <= 1'b1;
      end
      if (!b_req) b_blocked <= 1'b0;

      // Once a refresh becomes due, keep it pending until the controller
      // actually reaches an idle slot. Clearing the counter while a port-A
      // access or framebuffer burst is busy would silently skip that refresh.
      if ((state == S_IDLE) && refresh_due) refresh_cnt <= 12'd0;
      else if (!refresh_due) refresh_cnt <= refresh_cnt + 12'd1;

      unique case (state)
        S_INIT: begin
          init_cnt <= init_cnt + 16'd1;
          if (init_cnt >= INIT_WAIT[15:0]) begin
            t <= 0;
            state <= S_PRECH; // all banks precharged before MRS
            prech_req <= 1'b1;
            prech_to_refresh <= 1'b1;
          end
        end

        S_MRS: begin
          t <= t + 3'd1;
          if (t == 3'd1) begin  // hold tMRD (2 cycles) before the next command
            t <= 0;
            state <= S_IDLE;
          end
        end

        S_REFRESH: begin
          t <= t + 3'd1;
          if (t == 3'd6) begin  // tRFC/tRC recovery between refresh commands
            t <= 0;
            if (init_sequence) begin
              // Power-up only: exactly eight Auto Refresh commands before MRS.
              if (init_refresh_count == 4'd7) begin
                state <= S_MRS;
                init_refresh_count <= 0;
                init_sequence <= 1'b0;
                refresh_cnt <= 12'd0;
              end else begin
                init_refresh_count <= init_refresh_count + 1'b1;
              end
            end else begin
              // Runtime refresh is one command, followed by tRFC recovery,
              // then immediately back to arbitration.  The old code reused
              // the init counter here and emitted 8 REFRESH + MRS every time.
              state <= S_IDLE;
            end
          end
        end

        S_PRECH: begin
          prech_req <= 0;
          t <= t + 3'd1;
          if (t == 3'd1) begin
            t <= 3'd0;
            bank_open <= 4'b0000;
            state <= (init_sequence || prech_to_refresh) ? S_REFRESH : S_IDLE;
            prech_to_refresh <= 1'b0;
          end
        end

        S_A_PRECH: begin
          t <= t + 3'd1;
          if (t == 3'd1) begin
            bank_open[ca_addr[24:23]] <= 1'b0;
            t <= 3'd0;
            state <= S_A_ACTIVE;
          end
        end

        S_B_PRECH: begin
          t <= t + 3'd1;
          if (t == 3'd1) begin
            bank_open[cb_addr[24:23]] <= 1'b0;
            t <= 3'd0;
            state <= S_B_ACTIVE;
          end
        end

        S_IDLE: begin
          if (refresh_due) begin
            t <= 0;
            if (|bank_open) begin
              prech_to_refresh <= 1'b1;
              state <= S_PRECH;
            end else begin
              prech_to_refresh <= 1'b0;
              state <= S_REFRESH;
            end
          end else if (a_req && (!a_blocked || a_new || a_new_pending)) begin
            // Port A gets the first free transaction slot after a refresh or
            // framebuffer burst. a_new is asserted by the actual transaction
            // owner when a fresh request begins, including direct owner handoff
            // without a low a_req gap. This is the B4 first-read fix.
            ca_addr <= {a_addr, 1'b0}; ca_we <= a_we; ca_be <= a_be; ca_din <= a_din; t <= 0;
            a_new_pending <= 1'b0;
            if (bank_open[a_req_bank] && bank_row[a_req_bank] == a_req_row)
              state <= a_we ? S_A_WRITE : S_A_READ;
            else if (bank_open[a_req_bank])
              state <= S_A_PRECH;
            else
              state <= S_A_ACTIVE;
          end else if (b_grant) begin
            cb_addr <= {b_addr, 1'b0};
            burst_cnt <= 0; burst_ret <= 0; t <= 0;
            if (bank_open[b_req_bank] && bank_row[b_req_bank] == b_req_row)
              state <= S_B_READ;
            else if (bank_open[b_req_bank])
              state <= S_B_PRECH;
            else
              state <= S_B_ACTIVE;
          end
        end

        S_A_ACTIVE: begin
          bank_open[ca_addr[24:23]] <= 1'b1;
          bank_row[ca_addr[24:23]] <= ca_addr[22:10];
          t <= 0;
          state <= ca_we ? S_A_WRITE : S_A_READ;
        end

        S_A_READ: begin
          t <= t + 3'd1;
          if (t == T_CAS) begin
            // dq_in captures the physical DQ beat on this edge. Consume that
            // IOE register on the following clock rather than routing the pin
            // directly to a conditional fabric register.
            state <= S_A_CAPTURE;
            t <= 0;
          end
        end

        S_A_CAPTURE: begin
          a_ack_r <= 1;
          a_blocked <= 1'b1;
          a_dout_r <= dq_in;
          state <= S_IDLE;
          t <= 0;
        end

        S_A_WRITE: begin
          t <= t + 3'd1;
          if (t == T_RCD) begin
            a_ack_r <= 1;
            a_blocked <= 1'b1;
            state <= S_IDLE;
            t <= 0;
          end
        end

        S_B_ACTIVE: begin
          bank_open[cb_addr[24:23]] <= 1'b1;
          bank_row[cb_addr[24:23]] <= cb_addr[22:10];
          t <= 0;
          burst_cnt <= 0;
          burst_ret <= 0;
          // synthesis translate_off
          if ($test$plusargs("sdram_trace"))
            $display("[SD-BURST] base=%06x bank=%0d row=%0d col=%0d", cb_addr[23:1], cb_addr[24:23], cb_addr[22:10], cb_addr[9:1]);
          // synthesis translate_on
          state <= S_B_READ;
        end

        S_B_READ: begin
          // Issue exactly one BL1 READ per requested word, on consecutive
          // SDRAM clocks.  The old implementation filled CL3 by issuing four
          // duplicate READ(col0) commands, then aligned valid to the fourth
          // copy.  That was functionally convenient but was not the protocol
          // the hardware timing constraints claimed to cover.
          if (burst_cnt < BURST_WORDS) burst_cnt <= burst_cnt + 9'd1;
          if (t < 3'd4) begin
            t <= t + 3'd1;
          end else if (burst_ret < BURST_WORDS) begin
            // dq_in is the unconditional IOE capture.  With CL3 the first
            // physical beat is captured one FPGA edge before this consumer
            // edge; subsequent consecutive READs produce one word per edge.
            b_valid_r <= 1'b1;
            b_dout_r <= dq_in;
            burst_ret <= burst_ret + 9'd1;
            if (burst_ret == BURST_WORDS-1) begin
              b_done_r <= 1'b1;
              b_blocked <= 1'b1;
              state <= S_IDLE;
              t <= 0;
            end
          end
        end

        default: ;
      endcase
    end
  end

  // DQ drive: exactly the single BL1 port-A WRITE command.
  wire dq_drive = (state == S_A_WRITE) && (t == 0);
  assign DRAM_DQ = dq_drive ? ca_din : 16'hZZZZ;

endmodule
