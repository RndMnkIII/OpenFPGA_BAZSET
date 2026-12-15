// Dedicated Tier1 68000-board OKI using ORIGINAL b07 Kaneko chips.
// Shared SDRAM x2 port 0 replaces the Family OKI port in Tier mode, not added.
// Magic Crystal sample region size 0x40000, max_bank=1, aliases all excess.
// Explosive Breaker region 0x100000, max_bank=7; 2MHz PIN7 high.
// Wing Force's Z80-controlled 1MHz OKI is NOT enabled in this module.
module kaneko_unified_tier1_oki #(
 parameter integer SDR_AW=25
)(
 input wire clk,reset,active,
 input wire [7:0] game_id,
 input wire [SDR_AW:1] rom_base,
 input wire oki_we,
 input wire [7:0] oki_din,
 output wire [7:0] oki_q,
 input wire [2:0] oki_bank,
 input wire [9:0] ym0_sound,ym1_sound,
 input wire sdr_ack,
 input wire [63:0] sdr_dout,
 output wire sdr_req,
 output wire [SDR_AW:1] sdr_addr,
 output wire signed [15:0] audio_mono,
 output wire signed [13:0] oki_raw
);
 wire sound_active=active&&((game_id<=8'h01)||(game_id==8'h03));
 reg [5:0] oki_div=0;
 always @(posedge clk) begin
  if(oki_div==6'd47) oki_div<=6'd0;
  else oki_div<=oki_div+6'd1;
 end
 wire oki_ce=(oki_div==0)||((game_id!=8'h03)&&(oki_div==24));
 wire [17:0] sample_addr;
 wire [23:0] region_addr;
 wire [7:0] rom_data;
 wire [0:0] rom_ok;
 wire signed [13:0] oki_snd;
 kaneko_oki_bank u_original_b07_bank(
   .max_bank((game_id==8'h01)?3'd1:(game_id==8'h03)?3'd3:3'd7),
   .chip_addr(sample_addr),.bank(oki_bank),.region_addr(region_addr));
 kaneko_tilerom #(.NREQ(1),.SDR_AW(SDR_AW)) u_original_b07_sample_fetch(
  .clk(clk),.rst(reset||!sound_active),
  .req_addr(region_addr),.base_addr(rom_base),
  .req_data(rom_data),.port_ready(rom_ok),
  .sdr_req(sdr_req),.sdr_addr(sdr_addr),
  .sdr_ack(sdr_ack),.sdr_dout(sdr_dout));
 b07_jt6295 u_original_b07_oki(
  .rst(reset||!sound_active),.clk(clk),.cen(oki_ce),
  .ss(1'b1),.wrn(~(sound_active&&oki_we)),
  .din(oki_din),.dout(oki_q),
  .rom_addr(sample_addr),.rom_data(rom_data),.rom_ok(rom_ok[0]),
  .sound(oki_snd),.sample());
 // Same b07 non-Z80 default 100% gain and DC filter.
 wire [10:0] ym_sum={1'b0,ym0_sound}+{1'b0,ym1_sound};
 wire signed [11:0] ym_ctr=$signed({1'b0,ym_sum})-12'sd1024;
 wire signed [16:0] ym_part_dc={{3{ym_ctr[11]}},ym_ctr,2'd0};
 wire signed [16:0] ym_part_raw;
 kaneko_dcblock #(.W(17)) u_b07_ac_couple(
  .clk(clk),.rst(reset||!sound_active),
  .din(ym_part_dc),.dout(ym_part_raw));
 wire signed [16:0] oki_part_raw={{3{oki_snd[13]}},oki_snd};
 wire signed [16:0] ym_part,oki_part;
 kaneko_volume #(.W(17)) u_b07_music(
  .gain64(8'd64),.din(ym_part_raw),.dout(ym_part));
 kaneko_volume #(.W(17)) u_b07_sfx(
  .gain64(8'd64),.din(oki_part_raw),.dout(oki_part));
 wire signed [16:0] snd_mix=ym_part+oki_part;
 wire signed [20:0] snd_gain=$signed({{4{snd_mix[16]}},snd_mix})*21'sd4;
 wire [15:0] final_sample=(snd_gain>21'sd32767)?16'h7fff:
                    (snd_gain< -21'sd32768)?16'h8000:snd_gain[15:0];
 assign audio_mono=sound_active ? final_sample : 16'd0;
assign oki_raw=sound_active?oki_snd:14'd0;
endmodule
