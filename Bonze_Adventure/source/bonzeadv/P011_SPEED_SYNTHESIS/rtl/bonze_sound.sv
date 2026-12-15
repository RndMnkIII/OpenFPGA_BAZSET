module bonze_sound #(
    parameter [24:0] SND_RGN_BASE = 25'h100000
)(

 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input logic reset_dl,
 output wire snd_dl_busy,storage_error,storage_loaded,
    input  logic clk_sys, reset, pause, rom_loading,
    input  logic m_port_cs, m_comm_cs, m_wr, m_rd,
    input  logic [7:0] m_din,
    output logic [7:0] m_dout,
    input  logic ioctl_rom, ioctl_wr,
    input  logic [24:0] ioctl_addr,
    input  logic [7:0] ioctl_data,
    output logic sample_req,
    output logic [23:1] sample_addr,
    input  logic sample_ready,
    input  logic [15:0] sample_dout,
    output logic signed [15:0] audio_l, audio_r
);

// 48 MHz / 12 = 4 MHz Z80; /6 = 8 MHz YM2610.
logic [3:0] div12 = 0;
always_ff @(posedge clk_sys) div12 <= (div12==11) ? 0 : div12+1'd1;
wire cen_z80 = (div12==0) & ~pause;
wire cen_ym  = ((div12==0)||(div12==6)) & ~pause;

logic [15:0] za;
logic [7:0] zdo, zdi;
logic mreq_n, iorq_n, rd_n, wr_n, m1_n;
wire syt_nmi_n, syt_audio_reset_n, ym_irq_n;
wire zreset_n = ~reset & syt_audio_reset_n & ~rom_loading;
wire int_ack = ~m1_n & ~iorq_n;
T80s u_z80(
    .RESET_n(zreset_n), .CLK(clk_sys), .CEN(cen_z80), .WAIT_n(1'b1),
    .INT_n(ym_irq_n), .NMI_n(syt_nmi_n), .BUSRQ_n(1'b1),
    .M1_n(m1_n), .MREQ_n(mreq_n), .IORQ_n(iorq_n),
    .RD_n(rd_n), .WR_n(wr_n), .RFSH_n(), .HALT_n(), .BUSAK_n(),
    .OUT0(1'b0), .A(za), .DI(int_ack ? 8'hff : zdi), .DO(zdo)
);

// Pocket P002: sound program ROM resides in external async SRAM.
logic [7:0] snd_ram [0:8191];
wire [7:0] rom_q;
logic [7:0] ram_q;
logic [1:0] rom_bank;
wire snd_dl = ioctl_rom && ioctl_addr>=SND_RGN_BASE && ioctl_addr<(SND_RGN_BASE+25'h10000);
wire [15:0] snd_dl_addr = ioctl_addr - SND_RGN_BASE;
wire [15:0] rom_addr = za[14] ? {rom_bank,za[13:0]} : {2'b00,za[13:0]};
wire ram_cs = ~mreq_n && (za>=16'hc000) && (za<=16'hdfff);

always_ff @(posedge clk_sys) begin

    if (ram_cs && !wr_n) snd_ram[za[12:0]] <= zdo;
    ram_q <= snd_ram[za[12:0]];
end
wire mem = ~mreq_n;
wire rom_cs = mem && !za[15];
wire ym_cs = mem && (za>=16'he000) && (za<=16'he003);
wire syt_port_cs = mem && (za==16'he200);
wire syt_comm_cs = mem && (za==16'he201);
wire bank_cs = mem && (za==16'hf200);
logic [7:0] ym_dout, syt_sdout;
wire bank_we = bank_cs && !wr_n;
logic bank_we_d;
always_ff @(posedge clk_sys) bank_we_d <= bank_we;

always_ff @(posedge clk_sys) begin
    if (reset) rom_bank <= 2'd0;
    else if (bank_we && !bank_we_d) rom_bank <= zdo[1:0];
end

always_comb begin
    if      (rom_cs)      zdi = rom_q;
    else if (ram_cs)      zdi = ram_q;
    else if (ym_cs)       zdi = ym_dout;
    else if (syt_comm_cs) zdi = syt_sdout;
    else                  zdi = 8'hff;
end

tc0140syt u_syt(
    .clk(clk_sys), .reset(reset), .slave_reset_n(zreset_n),
    .master_port_cs(m_port_cs & (m_wr|m_rd)), .master_comm_cs(m_comm_cs & (m_wr|m_rd)),
    .master_we(m_wr), .master_din(m_din), .master_dout(m_dout),
    .slave_port_cs(syt_port_cs & (~wr_n|~rd_n)), .slave_comm_cs(syt_comm_cs & (~wr_n|~rd_n)),
    .slave_we(~wr_n), .slave_din(zdo), .slave_dout(syt_sdout),
    .nmi_n(syt_nmi_n), .audio_reset_n(syt_audio_reset_n),
    .dbg_syt_nmi_en(), .dbg_syt_pending(), .dbg_syt_nmi_arm(),
    .dbg_syt_nmi_fall(), .dbg_syt_mport_wr(), .dbg_syt_mcomm_wr(),
    .dbg_syt_full_set(), .dbg_syt_last_mode()
);

// Stretch one Z80 write across three 8 MHz enables so JT2610 cannot miss it.
wire [1:0] ym_addr_b;
wire [7:0] ym_data_b;
wire ym_cs_n_b, ym_wr_n_b, ym_write_captured;
ym_write_bridge u_ym_bridge(
    .clk(clk_sys),.reset(reset),.cen_ym(cen_ym),.ym_cs(ym_cs),
    .z80_wr_n(wr_n),.z80_addr(za[1:0]),.z80_data(zdo),
    .jt_addr(ym_addr_b),.jt_data(ym_data_b),.jt_cs_n(ym_cs_n_b),
    .jt_wr_n(ym_wr_n_b),.write_captured(ym_write_captured));

wire [23:0] adpcmb_addr;
wire adpcmb_roe_n;
logic [15:0] pcm_line;
logic [23:1] pcm_tag;
logic pcm_valid, pcm_busy;
wire [18:0] pcm_byte = adpcmb_addr[18:0];
wire [23:1] pcm_word = {5'd0,pcm_byte[18:1]};
wire pcm_hit = pcm_valid && (pcm_tag==pcm_word);
wire [7:0] adpcmb_data = pcm_byte[0] ? pcm_line[7:0] : pcm_line[15:8];

always_ff @(posedge clk_sys) begin
    sample_req <= 1'b0;
    if (reset) begin
        pcm_valid<=0; pcm_busy<=0; sample_addr<='0;
    end else begin
        if (!adpcmb_roe_n && !pcm_hit && !pcm_busy) begin
            sample_addr <= pcm_word;
            sample_req <= 1'b1;
            pcm_tag <= pcm_word;
            pcm_busy <= 1'b1;
        end
        if (sample_ready && pcm_busy) begin
            pcm_line <= sample_dout;
            pcm_valid <= 1'b1;
            pcm_busy <= 1'b0;
        end
    end
end

wire signed [15:0] ym_l, ym_r;
wire [19:0] adpcma_addr;
wire [4:0] adpcma_bank;
wire adpcma_roe_n;
jt10 u_ym2610(
    .rst(reset), .clk(clk_sys), .cen(cen_ym),
    .din(ym_data_b),
    .addr(ym_addr_b),
    .cs_n(ym_cs_n_b), .wr_n(ym_wr_n_b),
    .dout(ym_dout), .irq_n(ym_irq_n),
    .adpcma_addr(adpcma_addr), .adpcma_bank(adpcma_bank),
    .adpcma_roe_n(adpcma_roe_n), .adpcma_data(8'h00),
    .adpcmb_addr(adpcmb_addr), .adpcmb_roe_n(adpcmb_roe_n), .adpcmb_data(adpcmb_data),
    .psg_A(), .psg_B(), .psg_C(), .fm_snd(), .psg_snd(),
    .snd_right(ym_r), .snd_left(ym_l), .snd_sample(), .ch_enable(6'b111111),
    .pan_gain_a_l(8'hff), .pan_gain_a_r(8'hff),
    .pan_gain_b_l(8'hff), .pan_gain_b_r(8'hff)
);

// PCB is mono. Average L/R, then apply 2x gain with explicit saturation.
// Previous 4x 16-bit shifting wrapped loud peaks and caused intermittent distortion.
wire signed [16:0] mono_sum = $signed(ym_l) + $signed(ym_r);
wire signed [15:0] mono = mono_sum >>> 1;
wire signed [16:0] mono_gain = $signed(mono) <<< 1;
always_comb begin
    if (mono_gain > 17'sd32767) begin audio_l = 16'sh7fff; audio_r = 16'sh7fff; end
    else if (mono_gain < -17'sd32768) begin audio_l = 16'sh8000; audio_r = 16'sh8000; end
    else begin audio_l = mono_gain[15:0]; audio_r = mono_gain[15:0]; end
end
// Only platform reset clears the ROM storage; game reset preserves it.
 pocket_sound_sram #(.WITH_MSM(0)) external_sound_rom(
  .clk(clk_sys),.reset(reset_dl),.download(ioctl_rom),
  .load_valid(ioctl_wr&&snd_dl),.load_byte_addr({1'b0,snd_dl_addr}),.load_byte(ioctl_data),
  .load_ready(),.load_busy(snd_dl_busy),.loaded(storage_loaded),.error(storage_error),
  .z_req(rom_cs),.z_addr(rom_addr),.z_data(rom_q),.z_valid(),
  .m_req(1'b0),.m_addr(16'd0),.m_data(),.m_valid(),
  .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
endmodule
