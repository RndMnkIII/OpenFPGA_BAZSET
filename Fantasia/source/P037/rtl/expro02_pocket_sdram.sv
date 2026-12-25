// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02 Pocket P002, MAME address map/B96 scheduling unchanged.
// Related 48-MHz pll clocks: clk 0ps, clk_mem +10417ps, clk_cap +5208ps.
// No Pocket CS pin: SDRAM controller CS is permanently active.
// reset is cold reset only; keep memory alive across game reload/run reset.
module expro02_pocket_sdram(
 input  wire clk,clk_mem,clk_cap,reset,
 output wire ready,
 input  wire [22:0] ext_a_addr,
 input  wire ext_a_we,input wire [1:0] ext_a_be,input wire [15:0] ext_a_din,
 input  wire ext_a_req,ext_a_new,
 output wire ext_a_ack, output wire [15:0] ext_a_dout, output wire ext_idle,
 input  wire [22:0] spr_addr,input wire spr_req,
 output wire spr_busy,spr_valid,output wire [15:0] spr_q,output wire spr_done,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,output wire [1:0] dram_dqm,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 inout wire [15:0] dram_dq
);
 wire cs_unused;
 wire idle_raw,ready_raw,ack_raw,sbusy_raw,svalid_raw,sdone_raw;
 wire [12:0] dram_a_raw;
 wire [1:0] dram_ba_raw,dram_dqm_raw;
 wire cke_raw,ras_raw,cas_raw,we_raw;
 // Asynchronous assertion remains effective even when PLL clocks stop.
 // Two clock edges of synchronous reset are forced after restart.
 // Only the dedicated memory clock is forwarded, never reset-gated.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
 reg [1:0] cold_pipe=2'b11;
 always @(posedge clk or posedge reset) begin
   if(reset) cold_pipe<=2'b11;
   else cold_pipe<={cold_pipe[0],1'b0};
 end
 wire cold_reset=reset||cold_pipe[1];
 assign ready=!cold_reset&&ready_raw;
 assign ext_idle=ready&&idle_raw&&!ext_a_ack;
 assign ext_a_ack=!cold_reset&&ack_raw;
 assign spr_busy=!cold_reset&&sbusy_raw;
 assign spr_valid=!cold_reset&&svalid_raw;
 assign spr_done=!cold_reset&&sdone_raw;
 // Pin safety is now the engine output FF async reset, not a wide reset-data mux.
 assign dram_a=dram_a_raw; assign dram_ba=dram_ba_raw;
 assign dram_dqm=dram_dqm_raw;
 assign dram_cke=cke_raw;
 assign dram_ras_n=ras_raw;
 assign dram_cas_n=cas_raw;
 assign dram_we_n=we_raw;
 expro02_pocket_sdram_external u_ext(
    .clk(clk),.clk_mem(clk_mem),.clk_cap(clk_cap),.reset(cold_reset),
    .a_addr(ext_a_addr),.a_we(ext_a_we),.a_be(ext_a_be),.a_din(ext_a_din),
    .a_req(ext_a_req),.a_new(ext_a_new),.a_ack(ack_raw),.a_dout(ext_a_dout),
    .ready(ready_raw),.dbg_idle(idle_raw),
    .b_addr(23'd0),.b_req(1'b0),.b_busy(),.b_valid(),.b_dout(),.b_done(),
    .s_addr(spr_addr),.s_req(spr_req),.s_busy(sbusy_raw),.s_valid(svalid_raw),
    .s_dout(spr_q),.s_done(sdone_raw),
    .DRAM_CLK(dram_clk),.DRAM_ADDR(dram_a_raw),.DRAM_BA(dram_ba_raw),
    .DRAM_CKE(cke_raw),.DRAM_CS_N(cs_unused),.DRAM_RAS_N(ras_raw),
    .DRAM_CAS_N(cas_raw),.DRAM_WE_N(we_raw),.DRAM_DQ(dram_dq),.DRAM_DQM(dram_dqm_raw));
endmodule

// Source: B96 rtl/sdram_cntl_proven.sv (first module only).
// GPLv3 project source. B96 sprite 0,1,16,17 sequencing preserved exactly.
// B7 isolated Fantasia adapter around the hardware-proven Galmedes/MiSTer SDRAM engine.
// B7 focused physical-model gates passed; this adapter is now the production SDRAM path.
module expro02_pocket_sdram_external #(
    parameter integer CLK_HZ = 48_000_000,
    parameter integer BURST_WORDS = 256
)(
    input  logic        clk,
    input  logic        clk_mem,
    input  logic        clk_cap,
    input  logic        reset,
    input  logic [22:0] a_addr,
    input  logic        a_we,
    input  logic [1:0]  a_be,
    input  logic [15:0] a_din,
    input  logic        a_req,
    input  logic        a_new,
    output logic        a_ack,
    output logic [15:0] a_dout,
    output logic        dbg_idle,
    output wire         ready,
    input  logic [22:0] b_addr,
    input  logic        b_req,
    output logic        b_busy,
    output logic        b_valid,
    output logic [15:0] b_dout,
    output logic        b_done,
    input  logic [22:0] s_addr,
    input  logic        s_req,
    output logic        s_busy,
    output logic        s_valid,
    output logic [15:0] s_dout,
    output logic        s_done,
    output logic        DRAM_CLK,
    output logic [12:0] DRAM_ADDR,
    output logic [1:0]  DRAM_BA,
    output logic        DRAM_CKE,
    output logic        DRAM_CS_N,
    output logic        DRAM_RAS_N,
    output logic        DRAM_CAS_N,
    output logic        DRAM_WE_N,
    inout  wire [15:0]  DRAM_DQ,
    output logic [1:0]  DRAM_DQM
);

  // Match the proven Galmedes power-up contract: let SDRAM_CLK run before
  // dropping init. Production will feed this module power_reset, not user reset.
  logic [13:0] init_count = 14'd0; // 10000 clocks (~208 us) before SDRAM init
  logic [8:0] init_settle = 9'd0;
  logic       init_r = 1'b1;
  logic       init_ready = 1'b0;
  always_ff @(posedge clk) begin
    if (reset) begin
      init_count <= 14'd0;
      init_settle <= 9'd0;
      init_r <= 1'b1;
      init_ready <= 1'b0;
    end else if (init_count != 14'd9999) begin
      init_count <= init_count + 14'd1;
      init_settle <= 9'd0;
      init_r <= 1'b1;
      init_ready <= 1'b0;
    end else begin
      init_r <= 1'b0;
      if (!init_ready) begin
        if (init_settle == 9'd511) init_ready <= 1'b1;
        else init_settle <= init_settle + 9'd1;
      end
    end
  end

  assign ready = init_ready && !reset;

  // ---------------- Port A: held request -> canonical toggle request --------
  logic [22:0] p0_addr;
  logic        p0_we;
  logic [1:0]  p0_be;
  logic [15:0] p0_din;
  logic        req0 = 1'b0;
  wire         ack0;
  wire [15:0]  dout0;
  logic        a_inflight = 1'b0;
  logic        a_blocked = 1'b0;
  logic        a_new_pending = 1'b0;
  logic        s_active = 1'b0;

  always_ff @(posedge clk) begin
    a_ack <= 1'b0;
    if (reset) begin
      req0 <= 1'b0;
      a_inflight <= 1'b0;
      a_blocked <= 1'b0;
      a_new_pending <= 1'b0;
      a_dout <= 16'h0000;
    end else begin
      if (!a_req) begin
        a_blocked <= 1'b0;
        a_new_pending <= 1'b0;
      end else if (a_new) begin
        a_new_pending <= 1'b1;
      end

      if (a_inflight) begin
        if (ack0 == req0) begin
          a_dout <= dout0;
          a_ack <= 1'b1;
          a_inflight <= 1'b0;
          a_blocked <= 1'b1;
        end
      end else if (init_ready && a_req && !s_active && !(s_req && !s_blocked) && (!a_blocked || a_new || a_new_pending)) begin
        p0_addr <= a_addr;
        p0_we   <= a_we;
        p0_be   <= a_be;
        p0_din  <= a_din;
        req0 <= ~req0;
        a_inflight <= 1'b1;
        a_blocked <= 1'b0;
        a_new_pending <= 1'b0;
      end
    end
  end

  // ---------------- Port B + sprite row scheduler ---------------------------
  localparam integer CHUNK_WORDS = 8;
  localparam integer CHUNKS = BURST_WORDS / CHUNK_WORDS;
  logic [22:0] b_base, p3_addr;
  logic [5:0] b_chunk = 6'd0;
  logic [8:0] b_words = 9'd0;
  logic req3 = 1'b0; wire ack3;
  logic b_active=1'b0, b_wait_ack=1'b0, b_blocked=1'b0;
  logic [22:0] s_base, p2_addr;
  logic req2=1'b0; wire ack2; wire [15:0] dout2;
  logic s_wait_ack=1'b0, s_blocked=1'b0;
  logic [1:0] s_idx=2'd0;
  logic [2:0] s_words=3'd0;
  // A same-page VU-002 row can gather 0,1,16,17 under one ACTIVE.
  // Arbitrary crossing addresses retain B96 four-BL1 behaviour.
  logic s_gather=1'b0,s_last_pending=1'b0;
  logic [15:0] s_last;

  wire [15:0] burst_dout; wire burst_dout_valid;
  assign b_busy=b_active; assign s_busy=s_active;
  assign dbg_idle=init_ready && !a_inflight && !b_active && !s_active &&
                  (ack0==req0) && (ack2==req2) && (ack3==req3);
  always_ff @(posedge clk) begin
    b_valid<=1'b0; b_done<=1'b0; s_valid<=1'b0; s_done<=1'b0;
    if(reset) begin
      req3<=0; b_chunk<=0; b_words<=0; b_active<=0; b_wait_ack<=0; b_blocked<=0; b_dout<=0;
      req2<=0; s_active<=0; s_wait_ack<=0; s_blocked<=0; s_idx<=0; s_words<=0; s_dout<=0; s_gather<=0; s_last_pending<=0; s_last<=0;
    end else begin
      if(!b_req) b_blocked<=1'b0;
      if(!s_req) s_blocked<=1'b0;
      if(init_ready && !s_active && s_req && !s_blocked) begin
        s_base<=s_addr; s_active<=1'b1; s_idx<=2'd0; s_words<=0;
        // P034: same-page gather disabled. On Pocket hardware (and reproduced in the
        // P033 simulator) it delivered sprite word n+1 for beat n. Use the B96
        // hardware-proven four independent BL1 reads for every sprite row.
        s_gather<=1'b0; s_last_pending<=0;
        if(!b_wait_ack) begin p2_addr<=s_addr; req2<=~req2; s_wait_ack<=1; end
      end
      if(init_ready && !b_active && b_req && !b_blocked) begin
        b_base<=b_addr; b_chunk<=0; b_words<=0; b_active<=1'b1;
        if(!s_wait_ack && !s_active && !(s_req && !s_blocked)) begin
          p3_addr<=b_addr; req3<=~req3; b_wait_ack<=1'b1;
        end
      end
      if(burst_dout_valid && b_wait_ack) begin
        b_dout<=burst_dout; b_valid<=1'b1; b_words<=b_words+9'd1;
      end
      if(b_wait_ack && (ack3==req3)) begin
        b_wait_ack<=1'b0;
        if(b_chunk==CHUNKS-1) begin
          b_done<=1'b1; b_active<=1'b0; b_blocked<=1'b1;
          if(s_active) begin p2_addr<=s_base; req2<=~req2; s_wait_ack<=1; end
        end else begin
          b_chunk<=b_chunk+6'd1;
          if(s_active) begin p2_addr<=s_base; req2<=~req2; s_wait_ack<=1; end
          else begin
            p3_addr<=b_base+((b_chunk+6'd1)<<3); req3<=~req3; b_wait_ack<=1'b1;
          end
        end
      end
      // A video request may be admitted on the same edge that the other
      // client's final acknowledgement retires. Both handlers see the old
      // *_active values, so the newly active client can have no outstanding
      // toggle. Dispatch any admitted request whenever the shared bus is idle.
      if (!s_wait_ack && !b_wait_ack) begin
        if (s_active) begin
          p2_addr<=s_base; req2<=~req2; s_wait_ack<=1;
        end else if (b_active && !(s_req && !s_blocked)) begin
          p3_addr<=b_base+(b_chunk<<3); req3<=~req3; b_wait_ack<=1;
        end
      end
      // Engine streams interior read words by owner; no port-B overlap.
      // Stage final word until ack retires (preserves external DONE+VALID).
      if(s_wait_ack && s_gather && burst_dout_valid) begin
        if(s_words<3) begin
          s_dout<=burst_dout; s_valid<=1'b1; s_words<=s_words+3'd1;
        end else begin s_last<=burst_dout; s_last_pending<=1; end
      end
      if(s_wait_ack && (ack2==req2)) begin
        if(s_gather) begin
          s_dout<=s_last; s_valid<=1'b1; s_words<=s_words+3'd1;
          s_done<=1'b1; s_active<=1'b0; s_wait_ack<=1'b0; s_blocked<=1'b1; s_last_pending<=0;
          if(b_active && !b_wait_ack) begin
            p3_addr<=b_base+{14'd0,b_chunk,3'd0}; req3<=~req3; b_wait_ack<=1'b1;
          end
        end else begin
        // Four independent acknowledged BL1 reads. No consecutive page READ
        // commands or burst replay in the sprite path. Same address layout
        // as MAME's packed TL/TR cells. Keep reservation through all 4 words.
        s_dout<=dout2; s_valid<=1'b1; s_words<=s_words+3'd1;
        if(s_idx!=2'd3) begin
          case(s_idx)
            2'd0: p2_addr<=s_base+23'd1;
            2'd1: p2_addr<=s_base+23'd16;
            default: p2_addr<=s_base+23'd17;
          endcase
          s_idx<=s_idx+2'd1; req2<=~req2;
        end else begin
          s_done<=1'b1; s_active<=1'b0; s_wait_ack<=1'b0; s_blocked<=1'b1;
          if(b_active && !b_wait_ack) begin
            p3_addr<=b_base+(b_chunk<<3); req3<=~req3; b_wait_ack<=1'b1;
          end
        end
        end
      end
    end
  end

  // ---------------- Hardware-proven SDRAM engine ---------------------------
  wire dqml, dqmh;
  expro02_pocket_sdram_engine #(
    .LINEAR_MAP(1'b1),
    .RT_PRIORITY(1'b1),
    .STARVE_LIMIT(3'd2),
    .SPRITE_RESERVE(1'b1),
    .BURST_TAIL_CYCLES(4'd2), .SPRITE_STRIDE16_GATHER(1'b0)
  ) u_sdram (
    .SDRAM_DQ(DRAM_DQ),
    .SDRAM_A(DRAM_ADDR),
    .SDRAM_DQML(dqml), .SDRAM_DQMH(dqmh),
    .SDRAM_BA(DRAM_BA), .SDRAM_nCS(DRAM_CS_N),
    .SDRAM_nWE(DRAM_WE_N), .SDRAM_nRAS(DRAM_RAS_N),
    .SDRAM_nCAS(DRAM_CAS_N), .SDRAM_CLK(DRAM_CLK),
    .SDRAM_CKE(DRAM_CKE),
    .pin_reset(reset), .init(init_r), .clk(clk),
    .clk_mem(clk_mem), .clk_cap(clk_cap),
    .addr0({1'b0,p0_addr}),
    .wrl0(p0_we && p0_be[0]), .wrh0(p0_we && p0_be[1]),
    .din0(p0_din), .dout0(dout0), .req0(req0), .ack0(ack0),
    .addr1(24'd0), .wrl1(1'b0), .wrh1(1'b0),
    .din1(16'd0), .dout1(), .req1(1'b0), .ack1(),
    .addr2({1'b0,p2_addr}), .wrl2(1'b0), .wrh2(1'b0),
    .din2(16'd0), .dout2(dout2), .req2(req2), .ack2(ack2),
    .len2(s_gather ? 4'd4 : 4'd1), .lock2(s_wait_ack),
    .addr3({1'b0,p3_addr}), .len3(4'd8),
    .req3(req3), .ack3(ack3),
    .burst_dout(burst_dout), .burst_dout_valid(burst_dout_valid)
  );

  assign DRAM_DQM = {dqmh,dqml};

// synthesis translate_off
  initial begin
    if ((BURST_WORDS % CHUNK_WORDS) != 0)
      $fatal(1, "sdram_cntl_proven: BURST_WORDS must be divisible by 8");
  end
  always_ff @(posedge clk) begin
    if (!reset && s_wait_ack && s_gather && (ack2==req2) && (!s_last_pending||s_words!=3))
      $fatal(1, "gather row acknowledged without four data beats");
    if (!reset && s_wait_ack && s_gather && burst_dout_valid && s_last_pending)
      $fatal(1, "gather row delivered extra data");
    if (!reset && b_wait_ack && burst_dout_valid && (b_words >= BURST_WORDS))
      $fatal(1, "sdram_cntl_proven: received more than BURST_WORDS beats");
    if (!reset && s_done && s_words!=3'd4)
      $fatal(1, "sprite row did not deliver exactly four acknowledged words");
    if (!reset && b_done && (b_words != BURST_WORDS))
      $fatal(1, "sdram_cntl_proven: b_done at %0d beats, expected %0d", b_words, BURST_WORDS);
  end
// synthesis translate_on

endmodule
