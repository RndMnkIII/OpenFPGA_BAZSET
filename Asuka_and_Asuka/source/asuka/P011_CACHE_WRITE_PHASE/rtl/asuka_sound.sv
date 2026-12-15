// Asuka & Asuka sound subsystem: Z80 + YM2151 + MSM5205 + PC060HA.
module asuka_sound #(
    parameter [24:0] SND_RGN_BASE = 25'h100000,
    parameter [24:0] MSM_RGN_BASE = 25'h230000
)(

 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input logic reset_dl,
 output wire snd_dl_busy,storage_error,storage_loaded,
    input logic clk_sys, reset, pause, rom_loading,
    input logic m_port_cs, m_comm_cs, m_wr, m_rd,
    input logic [7:0] m_din,
    output logic [7:0] m_dout,
    input logic ioctl_rom, ioctl_wr,
    input logic [24:0] ioctl_addr,
    input logic [7:0] ioctl_data,
    output logic sample_req,
    output logic [23:1] sample_addr,
    input logic sample_ready,
    input logic [15:0] sample_dout,
    output logic signed [15:0] audio_l, audio_r
);

// Pocket P002: sound program ROM resides in external async SRAM.
logic [7:0] snd_ram [0:4095];
wire snd_dl = ioctl_rom && ioctl_addr >= SND_RGN_BASE &&
              ioctl_addr < (SND_RGN_BASE + 25'h10000);
wire [15:0] snd_dl_addr = ioctl_addr - SND_RGN_BASE;

logic [15:0] za;
logic [7:0] zdo, zdi;
logic mreq_n, iorq_n, rd_n, wr_n;
wire ym_irq, ciu_nmi, ciu_reset;
wire [1:0] rom_bank;

z80_sound_wrapper u_z80(
    .clk_sys(clk_sys), .reset(reset | rom_loading),
    .cpu_a(za), .cpu_din(zdi), .cpu_dout(zdo),
    .cpu_mreq_n(mreq_n), .cpu_iorq_n(iorq_n),
    .cpu_rd_n(rd_n), .cpu_wr_n(wr_n),
    .int_req(ym_irq), .nmi_req(ciu_nmi), .cpu_reset_req(ciu_reset),
    .pause(pause), .cpu_ce()
);

wire mem = ~mreq_n;
wire rom_fixed_cs = mem && (za < 16'h4000);
wire rom_bank_cs  = mem && (za >= 16'h4000) && (za <= 16'h7fff);
wire ram_cs       = mem && (za >= 16'h8000) && (za <= 16'h8fff);
wire ym_reg_cs    = mem && (za == 16'h9000);
wire ym_data_cs   = mem && (za == 16'h9001);
wire s_port_cs    = mem && (za == 16'ha000);
wire s_comm_cs    = mem && (za == 16'ha001);
wire adpcm_addr_cs= mem && (za == 16'hb000);
wire adpcm_start_cs=mem && (za == 16'hc000);
wire adpcm_stop_cs =mem && (za == 16'hd000);

wire [15:0] rom_addr = rom_fixed_cs ? za : {rom_bank,za[13:0]};
wire [7:0] rom_q;
logic [7:0] ram_q;
logic [15:0] adpcm_pos;
always_ff @(posedge clk_sys) begin

    if (ram_cs && !wr_n) snd_ram[za[11:0]] <= zdo;
    ram_q <= snd_ram[za[11:0]];
end

// Only platform reset clears the storage transaction; game reset preserves ROM.
 pocket_sound_sram #(.WITH_MSM(0)) external_sound_rom(
  .clk(clk_sys),.reset(reset_dl),.download(ioctl_rom),
  .load_valid(ioctl_wr&&snd_dl),.load_byte_addr({1'b0,snd_dl_addr}),.load_byte(ioctl_data),
  .load_ready(),.load_busy(snd_dl_busy),.loaded(storage_loaded),.error(storage_error),
  .z_req(rom_fixed_cs||rom_bank_cs),.z_addr(rom_addr),.z_data(rom_q),.z_valid(),
  .m_req(1'b0),.m_addr(16'd0),.m_data(),.m_valid(),
  .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
 wire [7:0] ym_dout, ciu_sdout;
always_comb begin
    if      (rom_fixed_cs || rom_bank_cs) zdi = rom_q;
    else if (ram_cs)                      zdi = ram_q;
    else if (ym_reg_cs || ym_data_cs)     zdi = ym_dout;
    else if (s_comm_cs)                   zdi = ciu_sdout;
    else                                  zdi = 8'hff;
end

pc060ha_ciu u_ciu(
    .clk(clk_sys), .reset(reset),
    .m_port_cs(m_port_cs), .m_comm_cs(m_comm_cs),
    .m_wr(m_wr), .m_rd(m_rd), .m_din(m_din), .m_dout(m_dout),
    .s_port_cs(s_port_cs), .s_comm_cs(s_comm_cs),
    .s_wr(s_port_cs ? ~wr_n : (s_comm_cs && ~wr_n)),
    .s_rd(s_comm_cs && ~rd_n), .s_din(zdo), .s_dout(ciu_sdout),
    .slave_nmi(ciu_nmi), .slave_reset(ciu_reset),
    .cmd_stb(), .cmd_byte()
);

wire signed [15:0] ym_l, ym_r;
ym2151_wrapper u_ym(
    .clk_sys(clk_sys), .reset(reset),
    .ym_reg_cs(ym_reg_cs), .ym_data_cs(ym_data_cs),
    .cpu_wr_n(wr_n), .din(zdo), .dout(ym_dout),
    .irq_req(ym_irq), .rom_bank(rom_bank),
    .snd_test(1'b0), .pause(pause),
    .scr_en(1'b0), .scr_cs_n(1'b1), .scr_wr_n(1'b1),
    .scr_a0(1'b0), .scr_din(8'd0), .cen_o(),
    .audio_l(ym_l), .audio_r(ym_r)
);

// MSM5205: 384 kHz chip clock, S48_4B => 8 kHz ADPCM nibble rate.
logic [6:0] msm_div;
wire cen_384k = (msm_div == 7'd124) & ~pause;

logic msm_reset;
logic nibble_low;
logic [7:0] msm_hold;
logic [15:0] msm_line;
logic [14:0] msm_tag, msm_req_tag;
logic msm_valid, msm_busy;
wire [14:0] msm_word = adpcm_pos[15:1];
wire msm_hit = msm_valid && (msm_tag == msm_word);
wire [7:0] msm_byte = adpcm_pos[0] ? msm_line[7:0] : msm_line[15:8];
wire [3:0] msm_din = nibble_low ? msm_hold[3:0] : msm_byte[7:4];

always_ff @(posedge clk_sys) begin
    sample_req <= 1'b0;
    if (reset) begin sample_addr<='0; msm_line<=0; msm_tag<=0; msm_req_tag<=0; msm_valid<=0; msm_busy<=0; end
    else begin
        if (!msm_reset && !msm_hit && !msm_busy) begin sample_addr<={8'd0,msm_word}; msm_req_tag<=msm_word; sample_req<=1; msm_busy<=1; end
        if (sample_ready && msm_busy) begin msm_line<=sample_dout; msm_tag<=msm_req_tag; msm_valid<=1; msm_busy<=0; end
    end
end
wire signed [11:0] msm_sound;
wire msm_sample;
wire msm_irq;

jt5205 #(.INTERPOL(0), .VCLK_CEN(1)) u_msm(
    .rst(reset | msm_reset), .clk(clk_sys), .cen(cen_384k),
    .sel(2'd2), .din(msm_din), .sound(msm_sound),
    .sample(msm_sample), .irq(msm_irq), .vclk_o()
);

logic adpcm_addr_w_d, adpcm_start_w_d, adpcm_stop_w_d;
wire adpcm_addr_w  = adpcm_addr_cs  && !wr_n;
wire adpcm_start_w = adpcm_start_cs && !wr_n;
wire adpcm_stop_w  = adpcm_stop_cs  && !wr_n;
always_ff @(posedge clk_sys) begin
    adpcm_addr_w_d  <= adpcm_addr_w;
    adpcm_start_w_d <= adpcm_start_w;
    adpcm_stop_w_d  <= adpcm_stop_w;
    if (reset) begin
        adpcm_pos <= 16'd0;
        msm_reset <= 1'b1;
        nibble_low <= 1'b0;
        msm_hold <= 8'd0;
        msm_div <= 7'd0;
    end else begin
        if (msm_div == 7'd124) msm_div <= 7'd0;
        else msm_div <= msm_div + 7'd1;
        if (adpcm_addr_w && !adpcm_addr_w_d)
            adpcm_pos <= {zdo,adpcm_pos[7:0]};
        if (adpcm_start_w && !adpcm_start_w_d) begin
            msm_reset <= 1'b0;
            nibble_low <= 1'b0;
        end
        if (adpcm_stop_w && !adpcm_stop_w_d) begin
            msm_reset <= 1'b1;
            adpcm_pos <= {adpcm_pos[15:8],8'h00};
            nibble_low <= 1'b0;
        end
        if (msm_irq && !msm_reset && !pause) begin
            if (!nibble_low) begin
                msm_hold <= msm_byte;
                adpcm_pos <= adpcm_pos + 16'd1;
                nibble_low <= 1'b1;
            end else begin
                nibble_low <= 1'b0;
            end
        end
    end
end

// MAME routes each YM channel at 0.25 and MSM5205 at 0.5 to mono.
wire signed [16:0] ym_sum = $signed(ym_l) + $signed(ym_r);
wire signed [16:0] ym_quarter = ym_sum >>> 2;
wire signed [16:0] msm_half = $signed({msm_sound,4'b0000}) >>> 1;
wire signed [17:0] mix = $signed(ym_quarter) + $signed(msm_half);
always_comb begin
    if (mix > 18'sd32767) begin
        audio_l = 16'sh7fff; audio_r = 16'sh7fff;
    end else if (mix < -18'sd32768) begin
        audio_l = 16'sh8000; audio_r = 16'sh8000;
    end else begin
        audio_l = mix[15:0]; audio_r = mix[15:0];
    end
end
endmodule
