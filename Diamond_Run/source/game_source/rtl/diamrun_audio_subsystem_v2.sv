// DR-B69 Diamond Run production-source original sound subsystem.
// One sound command latch + original-ROM Z80 + two genuine JT03 YM2203 + mono.
// The host supplies read-only sound ROM and memory data; no invented data,
// DDR/SDRAM access, unverified physical mixer scaling or 48k resampler here.
// To be instantiated by future verified DiamondRun MiSTer top; not a standalone core.
module diamrun_audio_subsystem_v2 #(
    parameter integer ROM_WAIT = 0
) (
    input wire clk_sys,
    input wire reset,
    input wire cen_z80_3m,
    input wire cen_ym_1p5,
    input wire sound_irq_240hz,
    input wire main_sound_write_accepted,
    input wire [7:0] main_write_data,
    input wire [7:0] rom_read_data,
    input wire rom_ready,
    input wire [7:0] ram_read_data,

    output wire [14:0] rom_addr,
    output wire [10:0] ram_addr,
    output wire [7:0] ram_write_data,
    output wire rom_read,
    output wire ram_read,
    output wire ram_write,
    output wire [7:0] command_latch,

    output wire [15:0] sound_cpu_addr,
    output wire [7:0] sound_cpu_data,
    output wire [7:0] sound_cpu_rdata,
    output wire latch_read,
    output wire ym0_write,
    output wire ym1_write,
    output wire ym_reg_addr,
    output wire z80_opcode_fetch,
    output wire z80_inta,
    output wire [31:0] irq_request_count,
    output wire [31:0] irq_ack_count,
    output wire signed [15:0] audio_mono,
    output wire signed [15:0] ym0_fm, ym1_fm,
    output wire [9:0] ym0_psg, ym1_psg,
    output wire [7:0] ym0_psg_a, ym0_psg_b, ym0_psg_c,
    output wire [7:0] ym1_psg_a, ym1_psg_b, ym1_psg_c,
    output wire ym0_sample, ym1_sample,
    output wire audio_sample,
    output wire mix_clip_positive,
    output wire mix_clip_negative,
    output wire fifo_overflow,
    output wire [31:0] ym_writes_in,
    output wire [31:0] ym_writes_done,
    output wire [31:0] ym0_writes_done,
    output wire [31:0] ym1_writes_done,
    output wire [4:0] ym_pending
);
    diamrun_sound_latch command (
      .clk(clk_sys),
      .reset(reset),
      .main_sound_write_accepted(main_sound_write_accepted),
      .main_write_data(main_write_data),
      .last_command(command_latch)
    );
    diamrun_sound_cpu_frontend #(.ROM_WAIT(ROM_WAIT)) sound_cpu (
      .clk_sys(clk_sys),.reset(reset),
      .cen_z80_3m(cen_z80_3m),
      .sound_irq_240hz(sound_irq_240hz),
      .rom_data(rom_read_data),.rom_ready(rom_ready),
      .ram_data(ram_read_data),
      .sound_latch(command_latch),
      .z80_addr(sound_cpu_addr),
      .z80_wdata(sound_cpu_data),
      .z80_rdata(sound_cpu_rdata),
      .rom_addr(rom_addr),
      .ram_addr(ram_addr),
      .rom_read(rom_read),
      .ram_read(ram_read),
      .ram_write(ram_write),
      .latch_read(latch_read),
      .ym0_write(ym0_write),
      .ym1_write(ym1_write),
      .ym_reg_addr(ym_reg_addr),
      .z80_opcode_fetch(z80_opcode_fetch),
      .z80_inta(z80_inta),
      .irq_request_count(irq_request_count),
      .irq_ack_count(irq_ack_count)
    );
    assign ram_write_data = sound_cpu_data;
    // Expose both raw chip channels and exact sample strobes for MAME reference checks.
    diamrun_dual_ym2203_v2 chips (
      .clk_sys(clk_sys),.reset(reset),.cen_ym_1p5(cen_ym_1p5),
      .ym0_write(ym0_write),.ym1_write(ym1_write),
      .ym_reg_addr(ym_reg_addr),.z80_wdata(sound_cpu_data),
      .ym0_fm(ym0_fm),.ym1_fm(ym1_fm),
      .ym0_psg(ym0_psg),.ym1_psg(ym1_psg),
      .ym0_psg_a(ym0_psg_a),.ym0_psg_b(ym0_psg_b),.ym0_psg_c(ym0_psg_c),
      .ym1_psg_a(ym1_psg_a),.ym1_psg_b(ym1_psg_b),.ym1_psg_c(ym1_psg_c),
      .mono_sample(audio_mono),
      .mix_clip_positive(mix_clip_positive),
      .mix_clip_negative(mix_clip_negative),
      .ym0_sample(ym0_sample),.ym1_sample(ym1_sample),
      .write_overflow(fifo_overflow),
      .writes_in(ym_writes_in),.writes_done(ym_writes_done),
      .writes0(ym0_writes_done),.writes1(ym1_writes_done),
      .pending(ym_pending)
    );
    // B192: original two JT03 sound chip sample strobes do NOT coincide
    // (real original ROM B78 counted zero both-high pulses); AND always
    // masks the audio_sample event. Report an event when EITHER chip updates.
    // This is not itself the MiSTer 192kHz DAC sample pulse; output is mixed
    // by the JTFRAME rc mixer from independent PSG/FM channel ports.
    // B628 SOURCE-ONLY accepted sound transaction guards.
    // Opt-in simulation checks. Never alter 6809/Z80 clocks, YM enables,
    // hardware sound path or ROM: synthesizable output is unchanged.
    // Invoke source tests with macro BAZSET_DIAMRUN_VERIFY_SOUND.
`ifdef BAZSET_DIAMRUN_VERIFY_SOUND
    always @(posedge clk_sys) if (!reset) begin
      if(cen_z80_3m && latch_read && sound_cpu_rdata !== command_latch)
        $fatal(1,"B628_SOUND_LATCH_READ_DATA_MISMATCH");
      if(ym0_write && ym1_write)
        $fatal(1,"B628_TWO_YM_CHIPS_WRITTEN_ON_ONE_ACCEPTED_EDGE");
      if(fifo_overflow)
        $fatal(1,"B628_SOUND_YM_FIFO_OVERFLOW");
      if(ym_writes_done > ym_writes_in)
        $fatal(1,"B628_SOUND_YM_COMMIT_EXCEEDS_ACCEPTED");
    end
`endif
    assign audio_sample=ym0_sample || ym1_sample;
endmodule
