// SPDX-License-Identifier: MIT
// Copyright (c) 2026 PSX Pocket contributors
//
// SDRAM controller for the Pocket PSX core, written from a behavioural
// specification of the port contract the MiSTer PSX core expects (same ports
// as MiSTer's sdram.sv, so it is a drop-in for psx_native_memory). The old
// controller is GPL-3.0-or-later and cannot share a bitstream with the
// GPL-2.0-only GTE.
//
// One access at a time on a single 16-bit SDR chip (AS4C32M16 class: 4 banks,
// 8192 rows, 1024 columns), CAS latency 2 or 3 (CAS_LATENCY), burst 2, single-location writes,
// clocked by clk3x (clk) with the chip clock inverted. Requests arrive from
// clk1x (clk_base) registers as one-clk1x pulses; ready/data for clk1x
// consumers are presented so they appear at the first clk1x edge after the
// event and last exactly one clk1x cycle.
//
// Byte address map: [9:1] column A8..A0, [25] column A9, [22:10] row,
// [24:23] bank, [26] chip (only with CS_TIED_LOW=0).
//
// Every access opens one row and closes it with auto-precharge on its last
// READ/WRITE, so nothing ever touches a precharging bank. After an access the
// next ACTIVE/REFRESH waits: 12 clk after a single read, 13 after a 4-word
// read, 4 after the last WRITE, 9 after a REFRESH (tRFC 80 ns).
`default_nettype none
module psx_sdram_ctrl #(
    parameter CS_TIED_LOW = 1,   // one chip: nCS held low, address bit 26 unused
    parameter integer POWERUP_CYCLES = 20480,   // >= 200 us at 101.6 MHz
    parameter integer REFRESH_CYCLES = 780,     // 8192 per 64 ms
    parameter integer CHAIN_LIMIT = 32,         // dmafifo words per row opening
    // CAS latency: 2 (as built so far) or 3. The AS4C32M16MSA-6 datasheet
    // allows CL2 only at tCK >= 12 ns; at 101.6 MHz (9.84 ns) it needs CL3.
    // CL3 delays every read beat by one clk, the same capture window, one
    // clk later (the read tags pass through one extra stage). That clk moves
    // read completion past a clk1x hand-off edge: reads, cache fills, DMA and
    // ch3 reads each take one clk1x (29.5 ns) longer; writes do not.
    parameter integer CAS_LATENCY = 2,
    // SPU_FIRST: a pending ch3 (SPU RAM) request is served right after
    // refresh, ahead of the DMA FIFO, ch1 and ch2, and ends a DMA FIFO write
    // chain. The SPU has a hard 768-clk1x sample deadline and waits for each
    // access; served last, a DMA burst or CPU traffic can starve it (audio
    // underflow seen on hardware, WipEout CD music). SPU RAM shares no
    // addresses with main RAM, so no ordering between channels changes.
    parameter integer SPU_FIRST = 0,
    // OPEN_ROW (CL3 only): rows stay open after an access instead of closing
    // with auto-precharge. An access to the open row of its bank issues its
    // READ on the idle edge (no ACTIVE): with CL3 its data then makes the
    // same clk1x edge as a CL2 access. An access to another row of an open
    // bank first precharges it (one clk1x slower than now). Main RAM
    // alternates 1 KB rows between banks 0 and 1 (address bit 10), so two
    // main-RAM rows are open at once; BIOS and SPU RAM still close their
    // rows. A refresh first precharges all banks.
    parameter integer OPEN_ROW = 0,
    // Optional reset-only channel-2 admission and posted-completion tag.
    // Legacy instantiations retain their original protocol when disabled.
    parameter integer RESET_WRITE_HANDSHAKE = 0
) (
    input  wire         init,
    input  wire         clk,
    input  wire         clk_sdram_pin,
    input  wire         clk_base,
    input  wire         SDRAM_EN,
    inout  wire [15:0]  SDRAM_DQ,
    output wire [12:0]  SDRAM_A,
    output wire         SDRAM_DQML,
    output wire         SDRAM_DQMH,
    output wire [1:0]   SDRAM_BA,
    output wire         SDRAM_nCS,
    output wire         SDRAM_nWE,
    output wire         SDRAM_nRAS,
    output wire         SDRAM_nCAS,
    output wire         SDRAM_CKE,
    output wire         SDRAM_CLK,
    input  wire         refreshForce,
    output reg          ram_idle = 0,
    input  wire [26:0]  ch1_addr,
    output reg  [127:0] ch1_dout = 0,
    output reg  [31:0]  ch1_dout32 = 0,
    input  wire [15:0]  ch1_din,
    input  wire         ch1_req,
    input wire ch1_retained,
    output reg ch1_capture_toggle = 0,
    input  wire         ch1_rnw,
    input  wire         ch1_dma,
    input  wire [1:0]   ch1_cntDMA,
    input  wire         ch1_cache,
    output reg          ch1_ready = 0,
    output reg  [3:0]   cache_wr = 0,
    output reg  [31:0]  cache_data = 0,
    output reg  [10:0]   cache_addr = 0,
    output reg          dma_wr = 0,
    output reg          dma_reqprocessed = 0,
    output reg  [31:0]  dma_data = 0,
    input  wire [26:0]  ch2_addr,
    output reg  [31:0]  ch2_dout = 0,
    input  wire [31:0]  ch2_din,
    input  wire         ch2_req,
    input  wire         ch2_rnw,
    input  wire [3:0]   ch2_be,
    output reg          ch2_ready = 0,
    input  wire [26:0]  ch3_addr,
    output reg  [31:0]  ch3_dout = 0,
    input  wire [31:0]  ch3_din,
    input  wire         ch3_req,
    input  wire         ch3_rnw,
    input  wire [3:0]   ch3_be,
    output wire         ch3_ready,
    input  wire [26:0]  dmafifo_adr,
    input  wire [31:0]  dmafifo_data,
    input  wire         dmafifo_empty,
    output reg          dmafifo_read = 0,
    // Related clk_base-domain attempt sideband. One full clk_base pulse;
    // selected proves that the actual selected payload is the retained reset word.
    // The sideband bypasses only request *observation*, never physical write gating.
    input  wire         reset_write_attempt,
    input  wire         reset_write_selected,
    // Evaluation response held until the next attempted word (accept or reject).
    // Tag is acknowledged using the same posted-write phase handoff as ch2_ready.
    output reg          reset_write_result_toggle = 0,
    output reg          reset_write_admitted = 0,
    output reg          reset_write_ack = 0
);
    // ---------------------------------------------------------------- pins
    localparam [2:0] C_NOP = 3'b111, C_ACT = 3'b011, C_READ = 3'b101, C_WRITE = 3'b100,
                     C_PRE = 3'b010, C_REF = 3'b001, C_MRS = 3'b000;
    (* useioff = 1 *) reg [2:0]  cmd = C_NOP;
    (* useioff = 1 *) reg [12:0] a = 0;
    (* useioff = 1 *) reg [1:0]  ba = 0;
    (* useioff = 1 *) reg [1:0]  dqm = 0;
    (* useioff = 1 *) reg        ncs = 0;
    (* useioff = 1 *) reg [15:0] dq_out = 0;
    (* useioff = 1 *) reg        dq_oe = 0;
    (* useioff = 1 *) reg [15:0] dq_in = 0;

    assign {SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE} = SDRAM_EN ? cmd : 3'bzzz;
    assign SDRAM_A = SDRAM_EN ? a : 13'bz;
    assign SDRAM_BA = SDRAM_EN ? ba : 2'bz;
    assign {SDRAM_DQMH, SDRAM_DQML} = SDRAM_EN ? dqm : 2'bzz;
    assign SDRAM_nCS = SDRAM_EN ? (CS_TIED_LOW ? 1'b0 : ncs) : 1'bz;
    assign SDRAM_DQ = (SDRAM_EN && dq_oe) ? dq_out : 16'bz;
    assign SDRAM_CKE = 1'b1;

    // Chip clock = inverted clk from a DDR output cell.
    altddio_out #(
        .extend_oe_disable("OFF"), .intended_device_family("Cyclone V"), .invert_output("OFF"),
        .lpm_hint("UNUSED"), .lpm_type("altddio_out"), .oe_reg("UNREGISTERED"),
        .power_up_high("OFF"), .width(1)
    ) clock_out (
        .datain_h(1'b0), .datain_l(1'b1), .outclock(clk_sdram_pin), .dataout(SDRAM_CLK),
        .aclr(1'b0), .aset(1'b0), .oe(SDRAM_EN), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0));

    always @(posedge clk) dq_in <= SDRAM_DQ;

    // ------------------------------------------------------- clk1x phase
    // base_toggle flips on every clk1x edge. At a clk edge, after_base is
    // high when the previous clk edge was a clk1x edge; before_base is high
    // one edge later, i.e. right before the next clk1x edge. Outputs read by
    // clk1x logic change only on before_base edges, so each lasts exactly one
    // clk1x cycle and is seen at the next clk1x edge.
    reg base_toggle = 0, base_seen = 0, before_base = 0;
    always @(posedge clk_base) base_toggle <= ~base_toggle;
    wire after_base = base_toggle ^ base_seen;
    // Receiver owns acknowledgment and deduplicates retained first offers.
    reg ch1_retained_seen=0;
    wire retained_mode=(ch1_retained === 1'b1);

    // ------------------------------------------------------------ requests
    reg pend1 = 0, pend2 = 0, pend3 = 0, pend3_new = 0;
    wire ch1_offer=ch1_req && (!retained_mode || (!ch1_retained_seen && !pend1));
    reg pend2_reset_write = 0;     // tag accompanies actual captured payload
    reg reset_word_outstanding = 0; // from capture until tagged clk_base ACK
    reg reset_attempt_seen = 0;  // do not evaluate a stretched attempt twice
    wire reset_attempt = RESET_WRITE_HANDSHAKE != 0 && (reset_write_attempt === 1'b1);
    wire reset_selected = RESET_WRITE_HANDSHAKE != 0 && (reset_write_selected === 1'b1);
    wire reset_attempt_new = reset_attempt && !reset_attempt_seen;
    wire reset_can_capture;
    wire ch2_capture_req;
    // With CL3 a clk1x request starts one clk after its capture on the
    // after_base edge (pend1/pend2), so no clk1x request line reaches the pin
    // registers in one clk (clk3x timing). Its data still makes the same
    // before_base edge: the bench's CL3 minimum latencies are unchanged and
    // the means move by under 0.1 clk1x. With CL2 that clk would cost a clk1x
    // cycle, so CL2 keeps starting on the capture edge.
    localparam LATE_START = CAS_LATENCY == 3;
    wire req1 = pend1 || (!LATE_START && after_base && ch1_offer);
    wire req2 = pend2 || (!LATE_START && after_base && ch2_capture_req);
    wire req3 = pend3;           // ch3 is taken one clk after capture
    // Row address of the access an idle edge would start, in the same
    // priority. It is put on the pins on every idle edge: with a NOP or
    // REFRESH command the chip ignores the address, so the pin registers
    // need not wait for the refresh and init decisions (clk3x timing).
    // ch1_req / ch2_req select without after_base (CL2): a request still
    // high on a later edge of its clk1x cycle was taken (the controller is
    // busy for at least five edges) or is pending, so on an idle edge it
    // selects the same channel as req1 / req2.
    // With LATE_START (CL3) the controller also works from registered copies
    // of the DMA FIFO head and of a captured ch3 request, so the FIFO's RAM
    // output and the ch3 source mux do not reach the pin registers in one
    // clk either. The head register pops the FIFO itself (one word per two
    // clks at most, ahead of the 4-clk chained write slots).
    reg        head_v = 0;
    reg [26:0] head_adr = 0;
    reg [31:0] head_data = 0;
    // Isolated timing experiment: unconditional phase sample plus valid-bit commit.
    // The effective payload exactly mirrors the original held value on every edge.
    reg [63:0] ch3_payload_sample = 0, ch3_payload_hold = 0;
    reg ch3_capture_pending = 0;
    wire [63:0] ch3_payload_q = ch3_capture_pending ? ch3_payload_sample : ch3_payload_hold;
    wire [26:0] ch3_adr_q = ch3_payload_q[63:37];
    reg ch1_dma_q = 0, ch1_cache_q = 0; reg [1:0] ch1_cnt_q = 0;
    reg [26:0] ch1_adr_q = 0, ch2_adr_q = 0;   // address captured with pend1 / pend2
    // CL3 captures the entire held CPU write bundle at request acceptance.
    // No clk1x write data/BE mux reaches the clk3x service stage directly.
    reg [31:0] ch2_din_q = 0;
    reg [3:0]  ch2_be_q = 0;
    reg        ch2_rnw_q = 0;
    wire [31:0] ch3_din_q = ch3_payload_q[36:5];
    wire [3:0] ch3_be_q = ch3_payload_q[4:1];
    wire ch3_rnw_q = ch3_payload_q[0];
    wire        fifo_v    = LATE_START ? head_v : !dmafifo_empty;
    wire [26:0] fifo_adr  = LATE_START ? head_adr : dmafifo_adr;
    wire [31:0] fifo_data = LATE_START ? head_data : dmafifo_data;
    wire [26:0] ch3_a     = LATE_START ? ch3_adr_q : ch3_addr;
    wire        spu_first = SPU_FIRST != 0 && pend3;
    wire [26:0] ch1_a     = LATE_START ? ch1_adr_q : ch1_addr;
    wire ch1_dma_sel = LATE_START ? ch1_dma_q : ch1_dma;
    wire ch1_cache_sel = LATE_START ? ch1_cache_q : ch1_cache;
    wire [1:0] ch1_cnt_sel = LATE_START ? ch1_cnt_q : ch1_cntDMA;
    wire [26:0] ch2_a     = LATE_START ? ch2_adr_q : ch2_addr;
    wire        need_ref;
    wire [1:0]  next_st;
    wire [26:0] idle_addr = spu_first ? ch3_a : fifo_v ? fifo_adr : (pend1 || (!LATE_START && ch1_offer)) ? ch1_a
                          : (pend2 || (!LATE_START && ch2_capture_req)) ? ch2_a : ch3_a;

    // ------------------------------------------------------------- refresh
    reg [10:0] ref_timer = REFRESH_CYCLES[10:0];
    reg [3:0]  ref_owed = 0;
    reg        force_d = 0, force_pend = 0;
    reg        init_q = 1;   // OPEN_ROW: init registered once (clk1x source)
    wire force_rise = refreshForce && !force_d;

    // ------------------------------------------------------ init sequence
    reg [14:0] power_wait = 0;
    reg        power_done = 0;   // power_wait reached POWERUP_CYCLES (registered: clk3x timing)
    reg [5:0]  init_step = 0;
    reg        ready = 0;
    wire reset_init_active = init_q /* P080: registered for every row mode */;
    // The production native controller uses CL3 closed row. Reject instead of
    // silently accepting an incompatible mode, initialization, a selected
    // but externally masked write, a busy pending slot or an old tagged word.
    assign reset_can_capture = reset_attempt_new && reset_selected && LATE_START &&
                              OPEN_ROW == 0 && ready && !reset_init_active && SDRAM_EN &&
                              ch2_req && !ch2_rnw && !pend2 && !reset_word_outstanding;
    // Do not let a rejected selected reset request reach the ordinary capture
    // branch. Never overwrite an accepted tagged word. Upstream reset-only
    // ownership keeps unrelated CH2 offers away while its pending slot is held.
    assign ch2_capture_req = ch2_req && (reset_selected ? reset_can_capture : !pend2_reset_write);

    // -------------------------------------------------------- access state
    localparam [3:0] OP_IDLE = 0, OP_READ1 = 1, OP_READ4 = 2, OP_WRITE = 3, OP_WRITE1 = 4, OP_REFRESH = 5, OP_PRE = 6;
    // Read result kinds
    localparam [2:0] K_CH1 = 1, K_CH2 = 2, K_CH3 = 3, K_CACHE = 4, K_DMA = 5;
    reg [3:0]  op = OP_IDLE;
    reg [3:0]  step = 0;
    reg [3:0]  last = 0;                  // step at which op returns to idle
    reg [2:0]  kind = 0;
    reg [26:0] addr = 0;
    // Closed-row CL3 burst column advances by exactly two halfwords per READ.
    // Capture the initial upper eight column bits with the accepted channel 1
    // address and advance once per actual READ command. Bit 0 stays equal to
    // the starting column; carry out is intentionally discarded (9-bit column).
    // Avoid step subtraction + column addition on the same pin-launch edge.
    reg [7:0] read4_col_hi = 0;
    reg [31:0] wdata = 0;
    reg [3:0]  wbe = 0;
    reg        from_fifo = 0;
    reg [5:0]  chain = 0;
    reg [1:0]  cnt = 0;
    reg        ch3_write = 0;
    wire       busy = op != OP_IDLE;
    // Closed-row DMA: physical READ count is exactly the requested length.
    // The existing four-word path completes at step 12; when the final
    // read is advanced by two/four clocks, advance the row-close wait by
    // the same amount. Cache and scalar paths remain unchanged.
    wire [3:0] read4_final_step = (OPEN_ROW == 0 && kind == K_DMA) ?
          (cnt == 2'd1 ? 4'd4 : cnt == 2'd2 ? 4'd6 : 4'd8) : 4'd8;

    wire [12:0] row = row_of(addr);
    wire [1:0]  bank = bank_of(addr);
    function [12:0] column(input [26:0] at, input [8:0] add, input autopre);
        reg [8:0] low;
        begin
            low = at[9:1] + add;
            column = {2'b00, autopre && !keep_open(at), at[25], low};
        end
    endfunction
    // OPEN_ROW address map: bank = {[24], [10]}, row = {[23], [22:11]}, so
    // main RAM alternates 1 KB rows between banks 0 and 1 (BIOS shares those
    // banks in other rows; SPU RAM uses banks 2 and 3). Plain bit selects:
    // no logic in front of the bank and row pin registers.
    function [1:0] bank_of(input [26:0] at);
        bank_of = OPEN_ROW != 0 ? {at[24], at[10]} : at[24:23];
    endfunction
    function [12:0] row_of(input [26:0] at);
        row_of = OPEN_ROW != 0 ? {at[23], at[22:11]} : at[22:10];
    endfunction
    // Only main RAM keeps rows open. BIOS runs from the I-cache, and SPU
    // reads jump between voices, so an open row there would mostly cost a
    // PRECHARGE first.
    function keep_open(input [26:0] at);
        keep_open = OPEN_ROW != 0 && at[24:23] == 2'd0;
    endfunction

    // Open main-RAM rows (OPEN_ROW; entry = address bit 10: bank 0 or 1) and
    // the registered row state of each waiting access: ST_EMPTY bank closed,
    // ST_HIT its row is open, ST_MISS another row is (or may be) open. The
    // state is computed one edge ahead from registered addresses (ch1: from
    // the request at its capture edge); the table only changes while an
    // access runs, so it is current on every idle edge. CPU reads (ch1) and
    // writes (ch2) compare rows; DMA FIFO and ch3 accesses to an open bank
    // simply precharge it first.
    integer i;
    localparam [1:0] ST_EMPTY = 0, ST_HIT = 1, ST_MISS = 2;
    reg [1:0]  open_v = 0;
    reg [11:0] open_row [0:1];
    initial begin open_row[0] = 0; open_row[1] = 0; end
    function [1:0] row_state(input [26:0] at);
        row_state = (at[24] || !open_v[at[10]]) ? ST_EMPTY
                  : keep_open(at) && open_row[at[10]] == at[22:11] ? ST_HIT : ST_MISS;
    endfunction
    function [1:0] bank_state(input [26:0] at);
        bank_state = !at[24] && open_v[at[10]] ? ST_MISS : ST_EMPTY;
    endfunction
    reg [1:0] st1 = 0, st2 = 0, st3 = 0, stf = 0;
    // OPEN_ROW: a forced refresh waits one edge in force_pend, so the clk1x
    // refreshForce input does not reach the pin registers' decisions.
    assign need_ref = ref_owed != 0 || force_pend; // P080: forced refresh always waits one edge in force_pend
    // row state of the access an idle edge would start (idle_addr's priority)
    assign next_st = spu_first ? st3 : fifo_v ? stf : pend1 ? st1 : pend2 ? st2 : pend3 ? st3 : ST_EMPTY;
    // OPEN_ROW: the idle edge's open-row READ (ch1 read, row already open)
    // from registered state only. With ch1 chosen the row state is st1, so
    // a HIT never takes the precharge branch; deciding the column address
    // here keeps that branch's compare out of the a[] pin-register path
    // (clk3x timing). Same pins and commands as deciding it in the branch.
    wire open_hit1 = OPEN_ROW != 0 && !need_ref && !spu_first && !fifo_v && req1
                     && st1 == ST_HIT && ch1_rnw;

    // synthesis translate_off
    initial if (OPEN_ROW != 0 && CAS_LATENCY != 3) $error("psx_sdram_ctrl: OPEN_ROW needs CAS_LATENCY 3 (registered request path)");
    // synthesis translate_on

    // Read capture pipeline: a READ issued at edge e has beat 0 in dq_in
    // after e+CAS_LATENCY+1 and beat 1 one edge later; the word is complete
    // at edge e+CAS_LATENCY+3. For CL3 the tags wait one edge in q_*.
    reg        q_v = 0;
    reg [2:0]  q_kind = 0;
    reg [1:0]  q_index = 0, q_first = 0, q_cnt = 0;
    reg [10:0]  q_line = 0;
    reg [4:0]  rd_v = 0;
    // The tags become one 5 x 17 shift-tap RAM. Left AUTO, the fitter put it
    // in an MLAB (a whole LAB for 85 bits) once the save-state build filled
    // the M10K (#883/#885), and kept it there with a block free; it was an
    // M10K in the release fits.
    (* ramstyle = "M10K" *) reg [2:0]  rd_kind [0:4];
    (* ramstyle = "M10K" *) reg [1:0]  rd_index [0:4];
    (* ramstyle = "M10K" *) reg [1:0]  rd_first [0:4];
    (* ramstyle = "M10K" *) reg [10:0]  rd_line [0:4];
    (* ramstyle = "M10K" *) reg [1:0]  rd_cnt [0:4];
    reg [15:0] low_half = 0;
    initial for (i = 0; i < 5; i = i + 1) begin
        rd_kind[i] = 0; rd_index[i] = 0; rd_first[i] = 0; rd_line[i] = 0; rd_cnt[i] = 0;
    end
    wire        word_done = rd_v[4];
    wire [31:0] word = {dq_in, low_half};
    // Closed-row CL3 returns the last word six clk3x edges after READ.
    // A new stream cannot issue a READ before the preceding final word
    // returns. q_kind/q_first/q_line/q_cnt are immutable between READs
    // of a single stream, so only its per-word index needs a pipeline.
    // Preserve the original tagged path for experimental CL2/open-row
    // configurations. The implementation below is selected by constants.
    localparam COMPACT_TAGS = CAS_LATENCY == 3 && OPEN_ROW == 0;
    reg [9:0] index_pipe = 0;
    wire [2:0]  wk = COMPACT_TAGS ? q_kind : rd_kind[4];
    wire [1:0]  wj = COMPACT_TAGS ? index_pipe[9:8] : rd_index[4];
    wire [1:0]  first_tag = COMPACT_TAGS ? q_first : rd_first[4];
    wire [10:0]  line_tag = COMPACT_TAGS ? q_line : rd_line[4];
    wire [1:0]  count_tag = COMPACT_TAGS ? q_cnt : rd_cnt[4];
    // synthesis translate_off
    // Retain original tag shadow in simulation as an exact assertion at
    // every returned word, including cache overfetch and scalar traffic.
    always @(posedge clk) if (SDRAM_EN && COMPACT_TAGS && word_done) begin
        if ({wk,wj,first_tag,line_tag,count_tag} !==
            {rd_kind[4],rd_index[4],rd_first[4],rd_line[4],rd_cnt[4]})
            $fatal(1,"compact SDRAM tag changed before final old word");
    end
    // synthesis translate_on

    // clk1x events waiting for the next before_base edge
    reg p_ch1 = 0, p_ch2 = 0, p_ch3 = 0, p_dmarp = 0;
    reg p_reset_write_ack = 0;
    reg [31:0] ch1_word = 0, ch2_word = 0;
    reg [2:0]  ch3_delay = 0;             // ch3 read ready 4 clk after the data

    // clk1x-facing values, copied into clk1x registers like the core's own
    // memory interface expects; a ch3 write's ready skips that register.
    reg x_ch1_ready = 0, x_ch2_ready = 0, x_dma_reqprocessed = 0, x_dma_wr = 0;
    reg x_reset_write_ack = 0;
    reg x_ch3_read = 0, x_ch3_write = 0, p_ch3w = 0, ch3_read_ready = 0;
    reg [31:0] x_ch1_dout32 = 0, x_ch2_dout = 0, x_dma_data = 0;
    always @(posedge clk_base) begin
        ch1_ready <= x_ch1_ready; ch1_dout32 <= x_ch1_dout32;
        ch2_ready <= x_ch2_ready; ch2_dout <= x_ch2_dout;
        reset_write_ack <= x_reset_write_ack && !reset_init_active;
        dma_reqprocessed <= x_dma_reqprocessed; dma_wr <= x_dma_wr; dma_data <= x_dma_data;
        ch3_read_ready <= x_ch3_read;
    end
    assign ch3_ready = ch3_read_ready || x_ch3_write;

    // DMA words for the clk1x stream
    // At most a READ4's words wait here (they drain one per clk1x), so the
    // ring never holds eight and a write never hits the word being read:
    // no read-during-write pass-through logic (simulation checks it).
    (* ramstyle = "MLAB, no_rw_check" *) reg [31:0] dma_q [0:7];
    reg [2:0]  dma_w = 0, dma_r = 0;
    reg [3:0]  dma_n = 0;
    initial for (i = 0; i < 8; i = i + 1) dma_q[i] = 0;

    // Same-edge views of events raised by the read pipeline
    wire ev_ch1_word  = word_done && (wk == K_CH1 || (wk == K_CACHE && wj == 0));
    // A cache fill is ready once its second word is in the cache RAM.
    reg  cache_second = 0;
    wire ev_ch1_ready = (word_done && wk == K_CH1) || cache_second;
    wire ev_ch2       = word_done && wk == K_CH2;
    wire ev_dma_word  = word_done && wk == K_DMA && wj <= count_tag;
    wire ev_ch3       = ch3_delay == 1;

    // P080: decided at step 2 from the same registers step 3 used to read, so the row compare
    // no longer sits in front of the a[10] pin register. addr, chain and the FIFO head are
    // stable from step 2 to step 3; a refresh or SPU request raised in between waits one word.
    reg chain_ok = 0;
    always @(posedge clk)
        chain_ok <= from_fifo && fifo_v && fifo_adr[24:10] == addr[24:10]
                    && chain != CHAIN_LIMIT[5:0] && ref_owed == 0 && !force_pend && !spu_first;
    always @(posedge clk) begin
        reg took1, took2, start_ch1w, start_ch2, start_dmarp, start_ch3w, take_fifo;
        reg start_reset_write;
        reg [3:0] chosen;
        reg [26:0] sel_adr;
        reg [1:0] sel_st;
        reg [2:0] sel_kind;
        took1 = 0; took2 = 0; start_ch1w = 0; start_ch2 = 0; start_dmarp = 0; start_ch3w = 0; take_fifo = 0;
        start_reset_write = 0;
        chosen = OP_IDLE; sel_adr = 0; sel_st = ST_EMPTY; sel_kind = 0;
        if (SDRAM_EN) begin
            base_seen <= base_toggle;
            before_base <= after_base;
            force_d <= refreshForce;
            init_q <= init;
            if (force_rise) force_pend <= 1;

            // ch3 requests become eligible one clk after capture.
            // Sample data independent of the distant request-enable cone.
            if (after_base) ch3_payload_sample <= {ch3_addr, ch3_din, ch3_be, ch3_rnw};
            if (ch3_capture_pending) ch3_payload_hold <= ch3_payload_sample;
            ch3_capture_pending <= after_base && ch3_req;
            if (after_base && ch3_req) pend3_new <= 1;
            if (pend3_new) begin pend3 <= 1; pend3_new <= 0; end

            // Refresh interval
            if (ref_timer == 0) begin
                ref_timer <= REFRESH_CYCLES[10:0] - 1'b1;
                if (ref_owed != 4'd8) ref_owed <= ref_owed + 1'b1;
            end else ref_timer <= ref_timer - 1'b1;

            // Defaults for one-cycle pin and strobe outputs
            cmd <= C_NOP;
            dq_oe <= 0;
            dqm <= 2'b00;
            dmafifo_read <= 0;
            cache_wr <= 0;

            // ---------------------------------------------- read results
            rd_v <= {rd_v[3:0], CAS_LATENCY == 3 ? q_v : 1'b0};
            if (COMPACT_TAGS) index_pipe <= {index_pipe[7:0],q_index};
            for (i = 4; i > 0; i = i - 1) begin
                rd_kind[i] <= rd_kind[i-1]; rd_index[i] <= rd_index[i-1]; rd_first[i] <= rd_first[i-1];
                rd_line[i] <= rd_line[i-1]; rd_cnt[i] <= rd_cnt[i-1];
            end
            rd_kind[0] <= CAS_LATENCY == 3 ? q_kind : 3'd0;
            if (CAS_LATENCY == 3) begin
                rd_index[0] <= q_index; rd_first[0] <= q_first; rd_line[0] <= q_line; rd_cnt[0] <= q_cnt;
                q_v <= 0;
            end
            if (rd_v[3]) low_half <= dq_in;
            if (ch3_delay != 0) ch3_delay <= ch3_delay - 1'b1;
            cache_second <= word_done && wk == K_CACHE && wj == 1;
            if (word_done) begin
                ch1_dout[wj*32 +: 32] <= word;
                case (wk)
                    K_CH1: ch1_word <= word;
                    K_CH2: ch2_word <= word;
                    K_CH3: begin ch3_dout <= word; ch3_delay <= 4; end
                    K_CACHE: begin
                        if (wj == 0) ch1_word <= word;
                        if ({1'b0, first_tag} + wj <= 3) begin
                            cache_wr <= 4'b0001 << (first_tag + wj);
                            cache_data <= word;
                            cache_addr <= line_tag;
                        end
                    end
                    default: ;
                endcase
            end

            // --------------------------------------------------- accesses
            if (init_q /* P080: registered for every row mode */) begin
                ready <= 0; power_wait <= 0; power_done <= 0; init_step <= 0;
                op <= OP_IDLE; rd_v <= 0; q_v <= 0; ch3_delay <= 0; open_v <= 0;
            end else if (!ready) begin
                if (!power_done) begin
                    power_wait <= power_wait + 1'b1;
                    if (power_wait == POWERUP_CYCLES[14:0] - 1'b1) power_done <= 1;
                end else begin
                    init_step <= init_step + 1'b1;
                    case (init_step)
                        0:  begin cmd <= C_PRE; a <= 13'h0400; end            // all banks
                        3:  cmd <= C_REF;
                        13: cmd <= C_REF;
                        23: begin cmd <= C_MRS; a <= CAS_LATENCY == 3 ? 13'h0231 : 13'h0221; ba <= 2'b00; end // BL2, CL2/3, single writes
                        27: begin ready <= 1; ref_timer <= REFRESH_CYCLES[10:0]; ref_owed <= 0; end
                        default: ;
                    endcase
                end
            end else if (busy) begin
                step <= step + 1'b1;
                if (step == last) op <= OP_IDLE;
                case (op)
                    OP_READ1: if (step == 2) begin
                        cmd <= C_READ; a <= column(addr, 9'd0, 1'b1); ba <= bank;
                        if (CAS_LATENCY == 3) begin q_v <= 1; q_kind <= kind; q_index <= 0; end
                        else begin rd_v[0] <= 1; rd_kind[0] <= kind; rd_index[0] <= 0; end
                    end
                    OP_READ4: if ((step == 2 || step == 4 || step == 6 || step == 8) && step <= read4_final_step) begin
                        cmd <= C_READ;
                        if (COMPACT_TAGS) begin
                            a <= {2'b00, (step == read4_final_step), addr[25], read4_col_hi, addr[1]};
                            read4_col_hi <= read4_col_hi + 8'd1;
                        end else a <= column(addr, {step[3:1] - 3'd1, 1'b0}, step == read4_final_step);
                        ba <= bank;
                        if (CAS_LATENCY == 3) begin
                            q_v <= 1; q_kind <= kind; q_index <= step[3:1] - 3'd1;
                            q_first <= addr[3:2]; q_line <= addr[14:4]; q_cnt <= cnt;
                        end else begin
                            rd_v[0] <= 1; rd_kind[0] <= kind; rd_index[0] <= step[3:1] - 3'd1;
                            rd_first[0] <= addr[3:2]; rd_line[0] <= addr[14:4]; rd_cnt[0] <= cnt;
                        end
                    end
                    OP_WRITE1: if (step == 2) begin
                        cmd <= C_WRITE; a <= column(addr, 9'd0, 1'b1); ba <= bank;
                        dq_out <= wdata[15:0]; dq_oe <= 1; dqm <= 2'b00;
                        start_ch1w = 1;
                    end
                    OP_WRITE: if (step == 2) begin
                        cmd <= C_WRITE; a <= column(addr, 9'd0, 1'b0); ba <= bank;
                        dq_out <= wdata[15:0]; dq_oe <= 1; dqm <= ~wbe[1:0];
                    end else if (step == 3) begin
                        // Second halfword. A waiting FIFO word in the same row
                        // is chained instead of closing the row.
                        cmd <= C_WRITE; ba <= bank;
                        dq_out <= wdata[31:16]; dq_oe <= 1; dqm <= ~wbe[3:2];
                        if (ch3_write) start_ch3w = 1;
                        if (chain_ok) begin
                            a <= {2'b00, 1'b0, addr[25], addr[9:2], 1'b1};
                            addr <= fifo_adr; wdata <= fifo_data; wbe <= 4'b1111;
                            take_fifo = 1; chain <= chain + 1'b1;
                            step <= 2; op <= OP_WRITE;
                        end else a <= {2'b00, !keep_open(addr), addr[25], addr[9:2], 1'b1};
                    end
                    default: ;
                endcase
            end else begin
                // Idle: refresh, then dmafifo, ch1, ch2, ch3 (SPU_FIRST: ch3 right after refresh).
                a <= open_hit1 ? column(ch1_a, 9'd0, 1'b0) : row_of(idle_addr); ba <= bank_of(idle_addr); ncs <= idle_addr[26];
                if (OPEN_ROW != 0 && (need_ref ? open_v != 0 : next_st == ST_MISS)) begin
                    // Close the open row(s) first; the access (or refresh) is
                    // chosen again on the idle edge after tRP and then opens
                    // its row as usual.
                    cmd <= C_PRE; a[10] <= need_ref;
                    if (need_ref) open_v <= 0; else open_v[idle_addr[10]] <= 0;
                    op <= OP_PRE; step <= 1; last <= 1;
                end else if (need_ref) begin
                    chosen = OP_REFRESH;
                    cmd <= C_REF;
                    if (force_pend) begin
                        force_pend <= force_rise;
                        if (ref_owed == 0) ref_timer <= REFRESH_CYCLES[10:0];
                        else ref_owed <= ref_owed - 1'b1 + (ref_timer == 0);
                    end else ref_owed <= ref_owed - 1'b1 + (ref_timer == 0 && ref_owed != 4'd8);
                    last <= 8;
                end else if (spu_first) begin
                    sel_adr = ch3_a; sel_st = st3;
                    pend3 <= 0;
                    addr <= ch3_a; wdata <= LATE_START ? ch3_din_q : ch3_din; wbe <= LATE_START ? ch3_be_q : ch3_be;
                    cmd <= C_ACT;
                    if (LATE_START ? ch3_rnw_q : ch3_rnw) begin chosen = OP_READ1; kind <= K_CH3; last <= 11; end
                    else begin chosen = OP_WRITE; from_fifo <= 0; ch3_write <= 1; last <= 6; end
                end else if (fifo_v) begin
                    sel_adr = fifo_adr; sel_st = stf;
                    chosen = OP_WRITE;
                    addr <= fifo_adr; wdata <= fifo_data; wbe <= 4'b1111;
                    from_fifo <= 1; ch3_write <= 0; chain <= 0; take_fifo = 1; last <= 6;
                    cmd <= C_ACT;
                end else if (req1) begin
                    sel_adr = ch1_a; sel_st = st1; sel_kind = ch1_dma_sel ? K_DMA : ch1_cache_sel ? K_CACHE : K_CH1;
                    took1 = 1; pend1 <= 0;
                    addr <= ch1_a; cnt <= ch1_cnt_sel;
                    if (COMPACT_TAGS) read4_col_hi <= ch1_a[9:2];
                    cmd <= C_ACT;
                    if (!ch1_rnw) begin
                        chosen = OP_WRITE1; wdata <= {16'b0, ch1_din}; last <= 5;
                    end else if (ch1_dma_sel) begin
                        chosen = ch1_cnt_sel==2'd0 && OPEN_ROW==0 ? OP_READ1 : OP_READ4; kind <= K_DMA; last <= OPEN_ROW != 0 ? 4'd12 : ch1_cnt_sel==2'd0 ? 4'd11 :
                               ch1_cnt_sel==2'd1 ? 4'd8 : ch1_cnt_sel==2'd2 ? 4'd10 : 4'd12;
                        start_dmarp = 1;
                    end else if (ch1_cache_sel) begin
                        chosen = OP_READ4; kind <= K_CACHE; last <= 12;
                    end else begin
                        chosen = OP_READ1; kind <= K_CH1; last <= 11;
                    end
                end else if (req2) begin
                    sel_adr = ch2_a; sel_st = st2;
                    took2 = 1; pend2 <= 0;
                    pend2_reset_write <= 0;
                    addr <= ch2_a; wdata <= LATE_START ? ch2_din_q : ch2_din; wbe <= LATE_START ? ch2_be_q : ch2_be;
                    cmd <= C_ACT;
                    if (LATE_START ? ch2_rnw_q : ch2_rnw) begin chosen = OP_READ1; kind <= K_CH2; last <= 11; end
                    else begin
                        chosen = OP_WRITE; from_fifo <= 0; ch3_write <= 0; last <= 6;
                        start_ch2 = 1;                      // ordinary posted write ACK
                        start_reset_write = pend2_reset_write; // tagged completion of same stored payload
                    end
                end else if (req3) begin
                    sel_adr = ch3_a; sel_st = st3;
                    pend3 <= 0;
                    addr <= ch3_a; wdata <= LATE_START ? ch3_din_q : ch3_din; wbe <= LATE_START ? ch3_be_q : ch3_be;
                    cmd <= C_ACT;
                    if (LATE_START ? ch3_rnw_q : ch3_rnw) begin chosen = OP_READ1; kind <= K_CH3; last <= 11; end
                    else begin chosen = OP_WRITE; from_fifo <= 0; ch3_write <= 1; last <= 6; end
                end
                if (chosen != OP_IDLE) begin op <= chosen; step <= 1; end
                if (OPEN_ROW != 0 && chosen != OP_IDLE) begin
                    if (chosen == OP_REFRESH) begin
                    end else if (sel_st == ST_HIT) begin
                        if (took1 && ch1_rnw) begin
                            // CPU/DMA read: first READ now, the access goes on from step 3
                            // (ch1 is the idle edge's choice, so ba already holds its bank)
                            cmd <= C_READ; step <= 3;           // a: column(ch1_a) via open_hit1
                            q_v <= 1; q_kind <= sel_kind; q_index <= 0;
                            q_first <= ch1_a[3:2]; q_line <= ch1_a[14:4]; q_cnt <= ch1_cnt_sel;
                        end else cmd <= C_NOP;          // other accesses start at step 2 as usual
                    end else begin
                        if (keep_open(sel_adr)) begin open_v[sel_adr[10]] <= 1; open_row[sel_adr[10]] <= sel_adr[22:11]; end
                    end
                end
            end

            // DMA FIFO: pop the word taken (CL2), or keep the head register
            // filled (LATE_START); dmafifo_read pops on the next edge, so no
            // word is loaded while a pop is still pending.
            if (!LATE_START) begin
                if (take_fifo) dmafifo_read <= 1;
            end else begin
                if (take_fifo) head_v <= 0;
                stf <= bank_state(head_adr);
                if ((!head_v || take_fifo) && !dmafifo_empty && !dmafifo_read) begin
                    head_v <= 1; head_adr <= dmafifo_adr; head_data <= dmafifo_data; dmafifo_read <= 1;
                    stf <= bank_state(dmafifo_adr);
                end
            end

            // Requests not started this edge stay pending.
            if (after_base && !retained_mode) ch1_retained_seen <= 0;
            if (after_base && ch1_offer && !took1) begin
                pend1 <= 1; ch1_adr_q <= ch1_addr; ch1_dma_q <= ch1_dma; ch1_cache_q <= ch1_cache; ch1_cnt_q <= ch1_cntDMA;
                if (retained_mode && !(init_q /* P080: registered for every row mode */)) begin
                    ch1_retained_seen <= 1;
                    ch1_capture_toggle <= !ch1_capture_toggle;
                end
            end
            // This is the only receiver-owned acceptance point. An evaluated
            // attempt receives a negative response even when the real gated
            // ch2_req is absent. A positive response is produced in the very
            // same branch that stores the payload, never inferred later.
            if (after_base) begin
                reset_attempt_seen <= reset_attempt;
                if (reset_write_ack) reset_word_outstanding <= 0;
                if (reset_attempt_new) begin
                    reset_write_result_toggle <= !reset_write_result_toggle;
                    reset_write_admitted <= reset_selected && ch2_capture_req && !took2;
                end
            end
            if (after_base && ch2_capture_req && !took2) begin
                pend2 <= 1; ch2_adr_q <= ch2_addr;
                if (LATE_START) begin ch2_din_q <= ch2_din; ch2_be_q <= ch2_be; ch2_rnw_q <= ch2_rnw; end
                pend2_reset_write <= reset_can_capture;
                if (reset_can_capture) reset_word_outstanding <= 1;
            end
            // synthesis translate_off
            if (after_base && reset_selected && !reset_attempt)
                $fatal(1,"reset write selected without an attempt");
            if (after_base && ch2_req && !reset_selected && pend2_reset_write)
                $fatal(1,"unrelated CH2 offer conflicts with pending tagged reset write");
            if (start_reset_write && !reset_word_outstanding)
                $fatal(1,"tagged reset write started without a prior admission");
            // synthesis translate_on
            // Row states for the next idle edge (OPEN_ROW)
            st1 <= row_state(after_base && ch1_offer && !took1 ? ch1_addr : ch1_adr_q);
            // A write that has to wait only checks its bank (no row compare).
            st2 <= after_base && ch2_capture_req && !took2 ? row_state(ch2_addr) : bank_state(ch2_adr_q);
            st3 <= bank_state(ch3_adr_q);

            // ---------------------------------------- clk1x-facing outputs
            // Events wait for the next before_base edge; events of this very
            // edge are forwarded so nothing is a clk1x cycle late.
            if (before_base) begin
                x_ch1_ready <= p_ch1 || ev_ch1_ready || start_ch1w;
                if (p_ch1 || ev_ch1_ready) x_ch1_dout32 <= ev_ch1_word ? word : ch1_word;
                x_ch2_ready <= p_ch2 || ev_ch2 || start_ch2;
                x_reset_write_ack <= p_reset_write_ack || start_reset_write;
                p_reset_write_ack <= 0;
                if (ev_ch2) x_ch2_dout <= word;
                else if (p_ch2) x_ch2_dout <= ch2_word;
                x_ch3_read <= p_ch3 || ev_ch3;
                x_ch3_write <= p_ch3w || start_ch3w;
                p_ch3w <= 0;
                x_dma_reqprocessed <= p_dmarp || start_dmarp;
                p_ch1 <= 0; p_ch2 <= 0; p_ch3 <= 0; p_dmarp <= 0;
                // DMA stream: one word per clk1x cycle, oldest first
                // synthesis translate_off
                if (dma_n >= 7) $error("psx_sdram_ctrl: DMA ring nearly full (%0d)", dma_n);
                // synthesis translate_on
                if (dma_n != 0) begin
                    x_dma_wr <= 1; x_dma_data <= dma_q[dma_r]; dma_r <= dma_r + 1'b1;
                    dma_n <= dma_n - 1'b1 + ev_dma_word;
                    if (ev_dma_word) begin dma_q[dma_w] <= word; dma_w <= dma_w + 1'b1; end
                end else if (ev_dma_word) begin
                    x_dma_wr <= 1; x_dma_data <= word;
                end else x_dma_wr <= 0;
            end else begin
                if (ev_ch1_ready || start_ch1w) p_ch1 <= 1;
                if (ev_ch2 || start_ch2) p_ch2 <= 1;
                if (start_reset_write) p_reset_write_ack <= 1;
                if (ev_ch3) p_ch3 <= 1;
                if (start_ch3w) p_ch3w <= 1;
                if (start_dmarp) p_dmarp <= 1;
                if (ev_dma_word) begin
                    dma_q[dma_w] <= word; dma_w <= dma_w + 1'b1; dma_n <= dma_n + 1'b1;
                end
            end

            ram_idle <= ready && !busy && !pend1 && !pend2 && !pend3 && !pend3_new && !ch3_req
                        && !reset_word_outstanding
                        && ref_owed == 0 && ref_timer > 16 && dmafifo_empty && !head_v;

            // A cold init abandons the preceding boot epoch. Runtime guest
            // resets do not drive init; their accepted operations still drain.
            // Override request/response plumbing after its regular updates,
            // so a simultaneous capture or FIFO pop cannot leak into new boot.
            if (init_q /* P080: registered for every row mode */) begin
                pend1 <= 0; pend2 <= 0; pend3 <= 0; pend3_new <= 0;
                ch1_retained_seen <= 0;
                pend2_reset_write <= 0; reset_word_outstanding <= 0;
                p_reset_write_ack <= 0; x_reset_write_ack <= 0;
                // Keep result toggle/admitted continuous across physical init;
                // the cold-owner adapter re-baselines the toggle. Do not create
                // a phantom response by resetting the toggle mid-epoch.
                head_v <= 0; dmafifo_read <= 0;
                force_d <= 0; force_pend <= 0;
                p_ch1 <= 0; p_ch2 <= 0; p_ch3 <= 0; p_dmarp <= 0; p_ch3w <= 0;
                x_ch1_ready <= 0; x_ch2_ready <= 0;
                x_ch3_read <= 0; x_ch3_write <= 0; x_dma_reqprocessed <= 0; x_dma_wr <= 0;
                cache_second <= 0; cache_wr <= 0;
                dma_w <= 0; dma_r <= 0; dma_n <= 0;
                ram_idle <= 0;
            end
        end
    end
endmodule
`default_nettype wire
