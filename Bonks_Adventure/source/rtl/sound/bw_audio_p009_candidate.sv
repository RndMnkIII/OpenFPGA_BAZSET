// Bonk dual-OKI subsystem. MAME 0.226: two M6295 at 16 MHz / 8, PIN7_LOW.
// Sample delivery uses the hardware-proven B.Rap per-voice runway cache while
// retaining Bonk's own MAME-derived bank maps and ROM bases.
`timescale 1ns/1ps
module bw_audio_p009_candidate #(parameter integer SDR_AW=25,parameter [SDR_AW:1] BASE0=25'h500000,parameter [SDR_AW:1] BASE1=25'h580000,parameter bit BLOODWAR_MAP=1'b0)(
 input wire clk,input wire rst,input wire wr0,input wire wr1,input wire [7:0] din,input wire bank0_we,input wire bank1_we,input wire [3:0] bank_data,
 output wire [7:0] q0,output wire [7:0] q1,output wire signed [15:0] mono,
 output wire [1:0] sdr_req,output wire [1:0][SDR_AW:1] sdr_addr,input wire [1:0] sdr_ack,input wire [1:0][63:0] sdr_dout
);
 reg [3:0] b0;
 localparam int BANK1_W=BLOODWAR_MAP?2:4;
 reg [BANK1_W-1:0] b1;
 wire [3:0] bank1_padded=4'(b1);
 always_ff @(posedge clk) begin
  if(rst) begin b0<=0;b1<=0; end
  else begin if(bank0_we)b0<=bank_data;if(bank1_we)b1<=bank_data[BANK1_W-1:0];end
 end

 wire [17:0] a0,a1,pre0,pre1;
 wire [23:0] ra0,ra1,pra0,pra1;
 kaneko_bonk_oki_map #(.BLOODWAR_MAP(BLOODWAR_MAP)) u_map(.chip0_addr(a0),.chip1_addr(a1),.bank0(b0),.bank1(bank1_padded),.region0_addr(ra0),.region1_addr(ra1));
 kaneko_bonk_oki_map #(.BLOODWAR_MAP(BLOODWAR_MAP)) u_pre_map(.chip0_addr(pre0),.chip1_addr(pre1),.bank0(b0),.bank1(bank1_padded),.region0_addr(pra0),.region1_addr(pra1));

 wire [7:0] rd0,rd1;
 wire ready0,ready1;
 wire adpcm0,adpcm1,cap0,cap1;
 wire [1:0] voice0,voice1;
 wire [3:0] pmask0,pmask1;
 wire pready0,pready1;

 // B.Rap-proven protected four-line runway per active voice. Each Bonk OKI
 // owns an independent SDRAM port, so neither chip can evict the other's data.
 gp2_pocket_okicache_p009 #(.SDR_AW(SDR_AW),.ADDR_BITS(21)) u_cache0(
  .clk(clk),.rst(rst),.req_addr(ra0),.req_adpcm(adpcm0),.adpcm_capture(cap0),.req_voice(voice0),
  .preload_addr(pra0),.preload_mask(pmask0),.preload_ready(pready0),.base_addr(BASE0),
  .req_data(rd0),.ready(ready0),.sdr_req(sdr_req[0]),.sdr_addr(sdr_addr[0]),.sdr_ack(sdr_ack[0]),.sdr_dout(sdr_dout[0]));
 gp2_pocket_okicache_p009 #(.SDR_AW(SDR_AW),.ADDR_BITS(BLOODWAR_MAP?21:22)) u_cache1(
  .clk(clk),.rst(rst),.req_addr(ra1),.req_adpcm(adpcm1),.adpcm_capture(cap1),.req_voice(voice1),
  .preload_addr(pra1),.preload_mask(pmask1),.preload_ready(pready1),.base_addr(BASE1),
  .req_data(rd1),.ready(ready1),.sdr_req(sdr_req[1]),.sdr_addr(sdr_addr[1]),.sdr_ack(sdr_ack[1]),.sdr_dout(sdr_dout[1]));

 reg [4:0] div;
 always_ff @(posedge clk) begin if(rst)div<=5'd0;else div<=(div==5'd23)?5'd0:(div+5'd1);end
 wire cen=(div==0);
 wire signed [13:0] s0,s1;
 wire sample0,sample1;

 jt6295 #(.INTERPOL(0),.SAMPLE(1)) u0(
  .rst(rst),.clk(clk),.cen(cen),.ss(1'b0),.wrn(~wr0),.din(din),.dout(q0),
  .rom_addr(a0),.rom_adpcm(adpcm0),.adpcm_capture(cap0),.rom_voice(voice0),
  .preload_addr(pre0),.preload_mask(pmask0),.preload_ready(pready0),
  .rom_data(rd0),.rom_ok(ready0),.sound(s0),.sound_raw(),.sample(sample0));
 jt6295 #(.INTERPOL(0),.SAMPLE(1)) u1(
  .rst(rst),.clk(clk),.cen(cen),.ss(1'b0),.wrn(~wr1),.din(din),.dout(q1),
  .rom_addr(a1),.rom_adpcm(adpcm1),.adpcm_capture(cap1),.rom_voice(voice1),
  .preload_addr(pre1),.preload_mask(pmask1),.preload_ready(pready1),
  .rom_data(rd1),.rom_ok(ready1),.sound(s1),.sound_raw(),.sample(sample1));

 wire signed [14:0] native_sum=$signed({s0[13],s0})+$signed({s1[13],s1});
 wire pcm_ce;
 kaneko_mame_cubic_resampler_round3 u_resample(.clk(clk),.rst(rst),.native_ce(sample0),.native_sum(native_sum),.pcm_out(mono),.pcm_ce(pcm_ce));
endmodule
