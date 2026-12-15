// Real chip integration for documented 68000/Z80-era sound hardware.
// No original ROM or sample data. JT6295 interface is the COPIED DONOR
// variant with diagnostic ports; not a statement of upstream/PCB fidelity.
module mug_sound_chips #(
    parameter integer SYS_HZ = 60000000
)(
    input  logic        clk,
    input  logic        rst,
    input  logic        pause,
    input  logic        mute,
    input  logic        main_cmd_commit,
    input  logic [7:0]  main_cmd_data,

    output logic [14:0] zrom_addr,
    output logic        zrom_cs,
    input  logic [7:0]  zrom_data,
    input  logic        zrom_ok,

    // One in-flight byte read, address held from request to ready.
    // Provider must issue ready/data for that request, not a newer address.
    output logic        sample_rom_req,
    output logic [17:0] sample_rom_addr,
    output logic        sample_rom_adpcm,
    input  logic        sample_rom_ready,
    input  logic [7:0]  sample_rom_data,

    output logic signed [15:0] audio_l,audio_r,
    output logic        audio_sample_ce,
    output logic        halted, z80_waiting, latch_pending,
    output logic        latch_read,latch_collision,latch_overwrite,
    output logic        ym_write,oki_write,ym_irq_n,
    output logic        ym_sample,oki_sample,
    output logic        adpcm_capture,sample_late,
    output logic [17:0] chip_rom_addr,
    output logic [1:0]  chip_rom_voice,
    output logic        chip_rom_adpcm,
    output logic [3:0]  oki_busy,
    output logic signed [15:0] fm_l,fm_r,
    output logic signed [13:0] adpcm
);
    logic z80_ce,ym_ce,oki_ce,mix_ce,ym_half;
    // JT51's compact CSR registers only flush while CEN is enabled.
    // Keep YM reset active for 128 system clocks with enables forced on,
    // including if reset was only one clock long. No vendor modification.
    logic [6:0] startup_count;
    logic chip_reset,ym_p1,ym_chip_write,ym_pending,ym_pending_a0;
    logic [7:0] ym_pending_data;
    assign chip_reset = rst || startup_count != 7'd127;
    assign ym_p1 = ym_ce && ym_half && !pause;
    assign ym_chip_write = ym_pending && ym_p1 && !chip_reset;
    always_ff @(posedge clk) begin
        if(rst) startup_count <= 0;
        else if(startup_count != 7'd127) startup_count <= startup_count+1'b1;
        if(chip_reset) begin
            ym_pending <= 0;
            ym_pending_data <= 0;
            ym_pending_a0 <= 0;
        end else begin
            if(ym_chip_write) ym_pending <= 0;
            if(ym_write) begin
                ym_pending <= 1;
                ym_pending_data <= peripheral_din;
                ym_pending_a0 <= ym_peripheral_a0;
            end
        end
    end
    logic ym_peripheral_a0,ym_read,oki_read;
    logic [7:0] ym_dout,oki_dout,peripheral_din;
    logic [7:0] latch_value_unused;
    logic [15:0] bus_addr_unused;

    // Clock-enable only, never a fabric-derived clock. YM P1 must be
    // phase-aligned, so derive it from alternate actual full-rate events.
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(4000000)) z80_clock(clk,rst,z80_ce);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(3579545)) ym_clock(clk,rst,ym_ce);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(1122000)) oki_clock(clk,rst,oki_ce);
    baz_rational_ce #(.CLK_HZ(SYS_HZ),.RATE_HZ(48000)) mixer_clock(clk,rst,mix_ce);
    always_ff @(posedge clk) begin
        if(chip_reset) ym_half <= 1'b0;
        else if(ym_ce && !pause) ym_half <= !ym_half;
    end

    mug_sound_board z80 (
        .clk(clk),.rst(rst),.z80_cen_req(z80_ce && !pause && !chip_reset && !ym_pending),
        .main_cmd_commit(main_cmd_commit),.main_cmd_data(main_cmd_data),
        .zrom_addr(zrom_addr),.zrom_cs(zrom_cs),.zrom_data(zrom_data),.zrom_ok(zrom_ok),
        .ym_dout(ym_dout),.ym_irq_n(ym_irq_n),.oki_dout(oki_dout),
        .ym_a0(ym_peripheral_a0),.ym_write(ym_write),.ym_read(ym_read),
        .oki_write(oki_write),.oki_read(oki_read),.peripheral_din(peripheral_din),
        .halted(halted),.waiting(z80_waiting),.z80_cen(),.accept(),.bus_addr(bus_addr_unused),
        .latch_pending(latch_pending),.latch_value(latch_value_unused),
        .latch_read(latch_read),.latch_overwrite(latch_overwrite),.latch_collision(latch_collision)
    );

    // MMR samples on sys posedge, but YM busy flag is updated only
    // on P1. Stage one accepted CPU write and commit on exactly one P1;
    // stop CPU CE while pending to prevent loss or reordered reads.
    // JT6295 detects falling wrn at sys posedge, independent of CEN.
    jt51 fm (
        .rst(chip_reset),.clk(clk),.cen(chip_reset || (ym_ce && !pause)),
        .cen_p1(chip_reset || ym_p1),
        .cs_n(!ym_chip_write),.wr_n(!ym_chip_write),.a0(ym_pending_a0),
        .din(ym_pending_data),.dout(ym_dout),.ct1(),.ct2(),.irq_n(ym_irq_n),
        .sample(ym_sample),.left(fm_l),.right(fm_r),.xleft(),.xright()
    );

    logic chip_rom_ok;
    logic [7:0] chip_rom_data;
    // Donor extensions retained, no vendor modifications. PIN7 high is
    // MAME provisional configuration; /132 gives 8.5 kHz decoded cadence.
    // Select true native sample pulse, not donor nominal 48kHz at 1MHz.
    jt6295 #(.INTERPOL(0),.SAMPLE(1)) pcm (
        .rst(rst),.clk(clk),.cen(oki_ce && !pause),.ss(1'b1),
        .wrn(!oki_write),.din(peripheral_din),.dout(oki_dout),
        .rom_addr(chip_rom_addr),.rom_adpcm(chip_rom_adpcm),
        .adpcm_capture(adpcm_capture),.rom_voice(chip_rom_voice),
        .preload_addr(),.preload_mask(),.preload_ready(1'b1),
        .rom_data(chip_rom_data),.rom_ok(chip_rom_ok),
        .sound(adpcm),.sound_raw(),.sample(oki_sample),
        .dbg_busy(oki_busy),.dbg_start(),.dbg_stop(),.dbg_start_addr(),
        .dbg_stop_addr(),.dbg_ch_addr(),.dbg_ch_data(),.dbg_nibble(),
        .dbg_pipe_en(),.dbg_sample()
    );

    mug_sample_rom_hold sample_bus (
        .clk(clk),.rst(rst),.chip_addr(chip_rom_addr),
        .chip_adpcm(chip_rom_adpcm),.chip_capture(adpcm_capture),
        .chip_data(chip_rom_data),.chip_ok(chip_rom_ok),.late(sample_late),
        .req(sample_rom_req),.req_addr(sample_rom_addr),.req_adpcm(sample_rom_adpcm),
        .ready(sample_rom_ready),.rdata(sample_rom_data)
    );

    // Native chip outputs retained between updates; independent 48kHz
    // mixer clock. Not a claim of PCB DAC/filter response equivalence.
    mug_stereo_mixer mixer (
        .clk(clk),.rst(rst),.sample_ce(mix_ce),.mute(mute || chip_reset),.pause(pause),
        .fm_l(fm_l),.fm_r(fm_r),.adpcm(adpcm),
        .audio_l(audio_l),.audio_r(audio_r)
    );
    assign audio_sample_ce = mix_ce;
endmodule
