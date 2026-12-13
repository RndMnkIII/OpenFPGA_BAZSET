// Diamond Run B22 candidate dual-JT03 sound register interface (source only).
// Actual untouched GPLv3 JT12 / JT49 modules are supplied by provenance-pinned
// read-only donor path during simulation. Ship their GPL source+license when
// building a distributable source tree. No analog PSG/FM weighting proven.
module diamrun_dual_ym2203_v2 (
    input wire clk_sys,
    input wire reset,
    input wire cen_ym_1p5,
    input wire ym0_write,
    input wire ym1_write,
    input wire ym_reg_addr,
    input wire [7:0] z80_wdata,
    output wire signed [15:0] ym0_fm,ym1_fm,
    output wire [9:0] ym0_psg,ym1_psg,
    output wire [7:0] ym0_psg_a,ym0_psg_b,ym0_psg_c,
    output wire [7:0] ym1_psg_a,ym1_psg_b,ym1_psg_c,
    output wire signed [15:0] mono_sample,
    output wire mix_clip_positive,mix_clip_negative,
    output wire ym0_sample,ym1_sample,
    output wire write_overflow,
    output wire [31:0] writes_in,writes_done,writes0,writes1,
    output wire [4:0] pending
);
    wire [7:0] din;
    wire addr,cs0_n,cs1_n,wr_n;
    diamrun_ym2203_write_queue #(.DEPTH(16)) sync_write(
      .clk_sys(clk_sys),.reset(reset),.cen_ym_1p5(cen_ym_1p5),
      .ym0_write(ym0_write),.ym1_write(ym1_write),
      .ym_reg_addr(ym_reg_addr),.write_data(z80_wdata),
      .ym_data(din),.ym_addr(addr),
      .ym0_cs_n(cs0_n),.ym1_cs_n(cs1_n),.ym_wr_n(wr_n),
      .overflow_sticky(write_overflow),.enqueued(writes_in),
      .committed(writes_done),.committed0(writes0),.committed1(writes1),
      .queued(pending)
    );
    // MAME routes PSG A/B/C separately, each gain 0.40 and FM gain 0.20.
    // PSG PCM normalization is presently a *calibration placeholder*.
    diamrun_mono_route_mixer_auto_zero mix(
      .clk_sys(clk_sys),.reset(reset),.cen_ym_1p5(cen_ym_1p5),
      .psg0_a(ym0_psg_a),.psg0_b(ym0_psg_b),.psg0_c(ym0_psg_c),
      .psg1_a(ym1_psg_a),.psg1_b(ym1_psg_b),.psg1_c(ym1_psg_c),
      .fm0(ym0_fm),.fm1(ym1_fm),.mono(mono_sample),
      .overflow_positive(mix_clip_positive),.overflow_negative(mix_clip_negative)
    );
    // B228 original ROM/MAME idle: no FM key-on yet, MAME output is zero.
    // JT03 has a large nonzero idle DAC baseline that makes audio pops
    // even after the B211 signed DC treatment. Arm chip independently at
    // first real committed YM register0x28 FM key-on. Never cut release.
    wire signed [15:0] fm0_native_jt03, fm1_native_jt03;
    diamrun_ym2203_fm_boot_gate_b228 u_b228_true_fm_idle(
      .clk_sys(clk_sys), .reset(reset),.cen_ym_1p5(cen_ym_1p5),
      .ym_data(din),.ym_addr(addr),.ym_wr_n(wr_n),
      .ym0_cs_n(cs0_n),.ym1_cs_n(cs1_n),
      .raw_fm0(fm0_native_jt03),.raw_fm1(fm1_native_jt03),
      .fm0(ym0_fm),.fm1(ym1_fm),.armed0(),.armed1()
    );
    jt03 ym0(
      .rst(reset),.clk(clk_sys),.cen(cen_ym_1p5),.din(din),
      .addr(addr),.cs_n(cs0_n),.wr_n(wr_n),
      .dout(),.irq_n(),.IOA_in(8'hff),.IOB_in(8'hff),
      .IOA_out(),.IOB_out(),.IOA_oe(),.IOB_oe(),
      .psg_A(ym0_psg_a),.psg_B(ym0_psg_b),.psg_C(ym0_psg_c),.fm_snd(fm0_native_jt03),
      .psg_snd(ym0_psg),.snd(),.snd_sample(ym0_sample),.debug_view()
    );
    jt03 ym1(
      .rst(reset),.clk(clk_sys),.cen(cen_ym_1p5),.din(din),
      .addr(addr),.cs_n(cs1_n),.wr_n(wr_n),
      .dout(),.irq_n(),.IOA_in(8'hff),.IOB_in(8'hff),
      .IOA_out(),.IOB_out(),.IOA_oe(),.IOB_oe(),
      .psg_A(ym1_psg_a),.psg_B(ym1_psg_b),.psg_C(ym1_psg_c),.fm_snd(fm1_native_jt03),
      .psg_snd(ym1_psg),.snd(),.snd_sample(ym1_sample),.debug_view()
    );
endmodule
