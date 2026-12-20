// oki_m6295.sv â€” OKI MSM6295 ADPCM sound chip, modelled per MAME 0.289
// devices/sound/okim6295.cpp + okiadpcm.cpp.
//
//  - Master clock 2MHz (12/6), pin7 LOW => stream rate 2e6/165. Every stream
//    sample each playing voice consumes exactly ONE ADPCM nibble.
//  - Command protocol (write):
//      1xxx xxxx = latch sample number
//      abcd vvvv = start voices (abcd) at volume vvvv (only if not playing)
//      0abc d000 = stop voices
//  - Status read: 0xF0 | busy bits.
//  - Sample table at sample*8: 3B start, 3B stop (both &0x3FFFF);
//    voice starts only if start<stop; nibble count = 2*(stop-start+1);
//    ADPCM state resets; volume table {32,22,16,11,8,6,4,3,2,0..}.
//  - Nibble order within a byte: even sample index = HIGH nibble.
//  - Sample-ROM banking: a<0x30000 direct; else bank*0x10000+(a-0x30000).
//  - ADPCM: signal += diff_lookup[step*16+nib] clamp -2048..2047;
//    step += index_shift[nib&7] clamp 0..48.
module oki_m6295
  import fantasia_pkg::*;
(
    input  logic        clk,
    input  logic        reset,
    input  logic        ce_oki,       // 1-tick pulse per selected OKI master clock
    input  logic        pin7_high,    // HIGH => /132 stream divider, LOW => /165

    input  logic        cpu_wr,       // 1-tick pulse
    input  logic [7:0]  cpu_din,
    output logic [7:0]  cpu_dout,     // status, combinational

    input  logic [3:0]  bank,

    // memory backend port (internally arbitrated: table fetch > nibble fetch)
    output logic [22:0] mr_addr,
    output logic        mr_req,
    input  logic        mr_ack,
    input  logic [15:0] mr_q,

    output logic signed [19:0] pcm_out, // sum(signal*volnum); /32 => PCM
    output logic        ce_sample       // pulse per stream sample
);

  // Two signs share one unsigned magnitude. Every original nibble pair
  // was checked for exact arithmetic negation before folding this table.
  logic [11:0] diff_magnitude [0:49*8-1];
  initial $readmemh("rtl/oki_diff_magnitude12.hex", diff_magnitude);

  function automatic logic signed [15:0] folded_diff(input logic [5:0] step, input logic [3:0] nib);
    logic signed [15:0] positive;
    positive = $signed({4'b0000,diff_magnitude[{step,nib[2:0]}]});
    folded_diff = nib[3] ? -positive : positive;
  endfunction

  function automatic logic signed [6:0] index_shift(input logic [2:0] n);
    case (n) // {-1,-1,-1,-1, 2, 4, 6, 8}
      3'd0, 3'd1, 3'd2, 3'd3: index_shift = -7'sd1;
      3'd4: index_shift = 7'sd2;
      3'd5: index_shift = 7'sd4;
      3'd6: index_shift = 7'sd6;
      default: index_shift = 7'sd8;
    endcase
  endfunction

  // MAME's attenuation table uses 32 as the unity multiplier.  Five bits
  // cannot represent 32; the old declaration silently truncated volume 0 to
  // zero, muting every voice started at the normal maximum volume.
  function automatic logic [5:0] vol_num(input logic [3:0] x);
    case (x)
      4'd0: vol_num = 6'd32; 4'd1: vol_num = 6'd22; 4'd2: vol_num = 6'd16;
      4'd3: vol_num = 6'd11; 4'd4: vol_num = 6'd8;  4'd5: vol_num = 6'd6;
      4'd6: vol_num = 6'd4;  4'd7: vol_num = 6'd3;  4'd8: vol_num = 6'd2;
      default: vol_num = 6'd0;
    endcase
  endfunction

  function automatic logic [19:0] map_addr(input logic [17:0] a, input logic [3:0] selected_bank);
    logic [19:0] aa;
    aa = {2'b00, a};
    if (a >= 18'h30000) map_addr = ({4'b0, selected_bank} * 20'h10000) + (aa - 20'h30000);
    else                map_addr = aa;
  endfunction

  typedef struct packed {
    logic        playing;
    // Output one final decoded nibble after the voice becomes status-idle.
    logic        mix_tail;
    logic [17:0] byte_addr;
    logic [17:0] last_byte;
    logic        nib_phase; // 0=high nibble, 1=low nibble
    logic [5:0]  vol;
    logic signed [12:0] signal;
    logic [5:0]  step;
    logic [3:0]  nib;
    logic        nib_val;
    logic [3:0]  nib_bank;
  } voice_t;
  voice_t v [0:3];

  logic [7:0] command;        // 8'hFF = none
  logic [7:0] div165;
  // MSM6295 stream divider: pin7 LOW=/165, HIGH=/132.
  assign ce_sample = ce_oki && (pin7_high ? (div165 == 8'd131) : (div165 == 8'd164));

  // ---- table fetch FSM ----
  typedef enum logic [2:0] { TF_IDLE, TF_WAIT_PF, TF_W0, TF_W1, TF_W2, TF_APPLY } tfsm_t;
  tfsm_t tf;
  logic [3:0]  tf_voices;
  logic [7:0]  tf_cmd;
  logic [3:0]  tf_vol;
  logic [23:0] tf_start, tf_stop;
  wire [23:0] tf_stop_complete = {tf_stop[23:16], mr_q};
  wire [17:0] tf_start_addr = tf_start[17:0];
  wire [17:0] tf_stop_addr  = tf_stop_complete[17:0];

  // CPU writes are much faster than three serialized SDRAM table reads.  The
  // real chip/MAME resolves a start command synchronously, so keep up to one
  // pending command per voice here instead of letting a new command overwrite
  // an in-flight table lookup.
  logic [6:0] startq_cmd    [0:3];
  logic [3:0] startq_voices [0:3];
  logic [3:0] startq_vol    [0:3];
  // Queue always holds contiguous active entries; cancellation removes
  // empty entries immediately so repeat stop/start cannot starve free voices.
  logic [6:0] startq_cmd_next [0:3];
  logic [3:0] startq_voices_next [0:3], startq_vol_next [0:3];
  logic [2:0] startq_count_next;
  logic [2:0] startq_count;
  logic [3:0] voice_resv;

  wire [3:0] playing_mask = {v[3].playing, v[2].playing, v[1].playing, v[0].playing};
  wire [3:0] cpu_start_mask = cpu_din[7:4] & ~(playing_mask | voice_resv);
  wire       startq_pop = (tf == TF_IDLE) && (startq_count != 0);
  wire       startq_push_req = cpu_wr && (command != 8'hFF) && (|cpu_start_mask);
  wire       startq_push = startq_push_req && ((startq_count < 3'd4) || startq_pop);
  wire [3:0] cpu_stop_mask = (cpu_wr && (command == 8'hFF) && !cpu_din[7]) ? cpu_din[6:3] : 4'd0;
  wire       tf_apply_done = (tf == TF_APPLY) && mr_ack;

  // ---- nibble prefetch engine ----
  logic       pf_busy;        // request outstanding
  logic [1:0] pf_idx;         // voice this fetch belongs to
  logic [1:0] pf_sel;         // nibble selector: {phys_byte_parity, sample_parity}
  logic [3:0] pf_bank;  // bank tag captured when issuing a nibble read
  logic [1:0] pf_rr;          // round-robin pointer

  // Reserve busy bits as soon as the second command byte is accepted.  This
  // hides the external-memory table-fetch latency and matches the real chip's
  // effectively synchronous command semantics.
  assign cpu_dout = {4'hF, (playing_mask | voice_resv)};

  // P019 Pocket: per-voice products are registered (one clk of latency) to
  // break the 4x multiply + add chain; the core_top sample strobe is delayed
  // to match. Values only change on ce_sample, so the mix is unchanged.
  logic signed [19:0] mix;
  logic signed [19:0] prod_q [0:3];
  always_ff @(posedge clk)
    for (int i = 0; i < 4; i++)
      prod_q[i] <= (v[i].playing || v[i].mix_tail) ?
                   20'(v[i].signal * $signed({1'b0, v[i].vol})) : 20'sd0;
  always_comb mix = prod_q[0] + prod_q[1] + prod_q[2] + prod_q[3];
  assign pcm_out = mix;

  // A returned nibble is usable on the same stream edge. Otherwise require
  // its valid flag; never advance the ADPCM cursor on a memory underrun.
  wire [3:0] arriving_nib = (pf_sel == 2'b00) ? mr_q[15:12] :
                           (pf_sel == 2'b01) ? mr_q[11:8] :
                           (pf_sel == 2'b10) ? mr_q[7:4] : mr_q[3:0];
  wire [3:0] nib_ready;
  genvar gi;
  generate
  for(gi=0;gi<4;gi=gi+1) begin : gen_nib_ready
    assign nib_ready[gi] = v[gi].nib_val &&
      (v[gi].byte_addr[17:16] != 2'b11 || v[gi].nib_bank == bank);
  end
  endgenerate
  // combinational finder: next voice needing a nibble prefetch
  logic       pf_hit;
  logic [1:0] pf_next;
  logic [1:0] pf_cand;
  logic       pf_cand_ok;
  always_comb begin
    pf_hit = 0; pf_next = 0;
    for (int k = 0; k < 4; k++) begin
      pf_cand    = (pf_rr + k[1:0]) & 2'd3;
      pf_cand_ok = v[pf_cand].playing && !nib_ready[pf_cand];
      if (pf_cand_ok) begin
        pf_hit  = 1;
        pf_next = pf_cand;
      end
    end
  end

  wire [17:0] pf_logical = v[pf_next].byte_addr;
  wire [19:0] pf_phys = map_addr(pf_logical, bank);

  // Remove stale commands and preserve live command order. Because every
  // entry reserves disjoint voices, at most four nonempty entries can exist.
  always_comb begin
    startq_count_next = 0;
    for (int q=0;q<4;q++) begin
      startq_cmd_next[q] = 0;
      startq_voices_next[q] = 0;
      startq_vol_next[q] = 0;
    end
    for (int q=0;q<4;q++) begin
      if (q < startq_count && !(q==0 && startq_pop) &&
          |(startq_voices[q] & ~cpu_stop_mask)) begin
        startq_cmd_next[startq_count_next[1:0]] = startq_cmd[q];
        startq_voices_next[startq_count_next[1:0]] = startq_voices[q] & ~cpu_stop_mask;
        startq_vol_next[startq_count_next[1:0]] = startq_vol[q];
        startq_count_next = startq_count_next + 3'd1;
      end
    end
    if (startq_push) begin
      startq_cmd_next[startq_count_next[1:0]] = command[6:0];
      startq_voices_next[startq_count_next[1:0]] = cpu_start_mask;
      startq_vol_next[startq_count_next[1:0]] = cpu_din[3:0];
      startq_count_next = startq_count_next + 3'd1;
    end
  end
  always_ff @(posedge clk) begin
    if (reset) begin
      startq_count <= 0; voice_resv <= 0;
      for (int q=0;q<4;q++) begin
        startq_cmd[q] <= 0; startq_voices[q] <= 0; startq_vol[q] <= 0;
      end
    end else begin
      if (startq_pop || startq_push || |cpu_stop_mask) begin
        for (int q=0;q<4;q++) begin
          startq_cmd[q] <= startq_cmd_next[q];
          startq_voices[q] <= startq_voices_next[q];
          startq_vol[q] <= startq_vol_next[q];
        end
        startq_count <= startq_count_next;
      end
      voice_resv <= (voice_resv | (startq_push ? cpu_start_mask : 4'd0)) &
                    ~(cpu_stop_mask | (tf_apply_done ? tf_voices : 4'd0));
    end
  end

  always_ff @(posedge clk) begin
    if (reset) begin
      div165 <= 0; command <= 8'hFF;
      for (int i = 0; i < 4; i++) begin
        v[i] <= '0;
      end
      tf <= TF_IDLE; tf_voices <= 0;
      pf_busy <= 0; pf_rr <= 0; mr_req <= 0;
    end else begin
      if (ce_oki) div165 <= (div165 == (pin7_high ? 8'd131 : 8'd164)) ? 8'd0 : div165 + 8'd1;

      // ---------------- CPU command ----------------
      if (cpu_wr) begin
        if (command != 8'hFF) begin
          // The completed start is captured by startq_push above.  Keeping
          // table lookup scheduling separate prevents a later CPU command
          // from overwriting an in-flight SDRAM fetch.
          command <= 8'hFF;
        end else if (cpu_din[7]) begin
          command <= cpu_din & 8'h7F;
        end else begin
          for (int i = 0; i < 4; i++)
            if (cpu_din[3 + i]) begin
              v[i].playing <= 1'b0;
              v[i].mix_tail <= 1'b0;
            end
        end
      end

      // Pull one completed CPU start command into the table-fetch engine only
      // when it is idle.  A stop command can cancel reserved voices while the
      // request waits in this queue, so mask them again at dispatch time.
      if (|cpu_stop_mask) tf_voices <= tf_voices & ~cpu_stop_mask;
      if (startq_pop) begin
        if (|(startq_voices[0] & voice_resv & ~cpu_stop_mask)) begin
          tf_voices <= startq_voices[0] & voice_resv & ~cpu_stop_mask;
          tf_cmd    <= {1'b0, startq_cmd[0]};
          tf_vol    <= startq_vol[0];
          tf        <= TF_WAIT_PF;
        end
      end

      // ---------------- table fetch (has priority on the port) ----------------
      unique case (tf)
        // The table reader and the streaming prefetcher share mr_req/mr_addr.
        // Wait until an already-issued prefetch has received its own ack before
        // changing the address or interpreting subsequent return data.
        TF_WAIT_PF: if (!pf_busy) begin
          mr_req <= 0;
          tf     <= TF_W0;
        end
        TF_W0: begin
          mr_addr <= MR_OKI + {14'd0, tf_cmd[6:0], 2'b00};  // table at cmd*8 bytes = cmd*4 words
          mr_req  <= 1;
          tf      <= TF_W1;
        end
        TF_W1: if (mr_ack) begin
          tf_start <= {8'd0, mr_q};                       // bytes 0,1
          mr_addr  <= MR_OKI + {14'd0, tf_cmd[6:0], 2'b00} + 23'd1;
          tf       <= TF_W2;
        end
        TF_W2: if (mr_ack) begin
          tf_start <= {tf_start[15:0], mr_q[15:8]};       // +byte2 => {b0,b1,b2}
          tf_stop  <= {mr_q[7:0], 16'd0};                 // byte3 => {b3,0,0}
          mr_addr  <= MR_OKI + {14'd0, tf_cmd[6:0], 2'b00} + 23'd2;
          tf       <= TF_APPLY;
        end
        TF_APPLY: if (mr_ack) begin
          tf_stop <= {tf_stop[23:16], mr_q};              // +bytes 4,5 => {b3,b4,b5}
          mr_req  <= 0;
          // tf_stop is updated nonblocking above.  Compare against the
          // completed value explicitly; comparing the old register value
          // made every valid table entry appear to have an empty range.
          if (tf_start_addr < tf_stop_addr) begin
            for (int i = 0; i < 4; i++)
              if (tf_voices[i] && voice_resv[i] && !cpu_stop_mask[i]) begin
                v[i].playing <= 1;
                v[i].mix_tail <= 0;
                v[i].byte_addr <= tf_start_addr;
                v[i].last_byte <= tf_stop_addr;
                v[i].nib_phase <= 1'b0;
                v[i].vol     <= vol_num(tf_vol);
                v[i].signal  <= 0;
                v[i].step    <= 0;
                v[i].nib_val <= 0;
              end
          end
          tf <= TF_IDLE;
        end
        TF_IDLE: ;
        default: tf <= TF_IDLE;
      endcase

      // ---------------- nibble prefetch -------------------------------------
      // Completion is keyed by pf_busy, not by tf==IDLE: a CPU start command
      // may move tf into TF_WAIT_PF while this request is still outstanding.
      // Its ack must still retire the prefetch before the table reader can own
      // the shared ROM port.
      if (pf_busy) begin
        if (mr_ack) begin
          pf_busy <= 0;
          mr_req  <= 0;
          unique case (pf_sel)
            2'b00: v[pf_idx].nib <= mr_q[15:12];
            2'b01: v[pf_idx].nib <= mr_q[11:8];
            2'b10: v[pf_idx].nib <= mr_q[7:4];
            2'b11: v[pf_idx].nib <= mr_q[3:0];
          endcase
          v[pf_idx].nib_val <= 1;
          v[pf_idx].nib_bank <= pf_bank;
          pf_rr <= pf_rr + 2'd1;
        end
      end else if (tf == TF_IDLE && pf_hit) begin
        mr_addr <= MR_OKI + {4'd0, pf_phys[19:1]};
        mr_req  <= 1;
        pf_idx  <= pf_next;
        // A bank change may have left a stale buffered nibble. Once a
        // replacement request is issued, no old nibble is consumable.
        v[pf_next].nib_val <= 0;
        pf_bank <= bank;
        pf_sel  <= {pf_phys[0], v[pf_next].nib_phase};
        pf_busy <= 1;
      end

      // ---------------- decode one nibble per voice per sample --------------
      if (ce_sample) begin
        for (int i = 0; i < 4; i++) begin
          // Tail is valid for exactly one outgoing sample interval.
          v[i].mix_tail <= 1'b0;
          if (v[i].playing && !cpu_stop_mask[i] &&
              (nib_ready[i] || (pf_busy && mr_ack && pf_idx == i[1:0] &&
                (v[i].byte_addr[17:16] != 2'b11 || pf_bank == bank)))) begin
            v[i].signal <= clamp_sig($signed({{3{v[i].signal[12]}}, v[i].signal}) +
                                     folded_diff(v[i].step, nib_ready[i] ? v[i].nib : arriving_nib));
            v[i].step   <= clamp_stp($signed({1'b0, v[i].step}) + index_shift(nib_ready[i] ? v[i].nib[2:0] : arriving_nib[2:0]));
            if (v[i].nib_phase && v[i].byte_addr == v[i].last_byte) begin
              v[i].playing  <= 1'b0;
              v[i].mix_tail <= 1'b1;
            end
            else begin
              if (v[i].nib_phase) v[i].byte_addr <= v[i].byte_addr + 18'd1;
              v[i].nib_phase <= !v[i].nib_phase;
            end
            v[i].nib_val <= 0;
          end
        end
      end
    end
  end

  function automatic logic signed [12:0] clamp_sig(input logic signed [15:0] s);
    if (s > 16'sd2047)       clamp_sig = 13'sd2047;
    else if (s < -16'sd2048) clamp_sig = -13'sd2048;
    else                     clamp_sig = s[12:0];
  endfunction
  function automatic logic [5:0] clamp_stp(input logic signed [6:0] s);
    if (s > 7'sd48)      clamp_stp = 6'd48;
    else if (s < 7'sd0)  clamp_stp = 6'd0;
    else                 clamp_stp = s[5:0];
  endfunction

endmodule

