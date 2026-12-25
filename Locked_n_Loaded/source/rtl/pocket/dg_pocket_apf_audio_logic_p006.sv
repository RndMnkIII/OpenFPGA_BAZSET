// APF signed stereo I2S. Audio source submits fold_audio result one CPU cycle
// after its mix_valid; FIFO carries a complete L/R pair to 12.288MHz MCLK.
// No internally generated clock; divide MCLK by four with a clock enable.
module dg_pocket_apf_audio(
 input wire cpu_clk,cpu_cold_reset,mix_valid,
 input wire signed [15:0] audio_l,audio_r,
 input wire mclk,audio_cold_reset,
 output wire scal_audmclk,
 output reg scal_auddac,scal_audlrck,
 output wire overflow,output reg underrun
);
 reg sample_ce;
 always @(posedge cpu_clk)begin
  if(cpu_cold_reset)sample_ce<=0;else sample_ce<=mix_valid;
 end
 wire avail,valid;
 wire signed [15:0] fifo_l,fifo_r;
 wire fifo_empty_fault;
 reg [1:0] div;
 reg [4:0] bit_index;
 reg [15:0] cur_l,cur_r;
 reg started;
 wire fetch=(div==3&&scal_audlrck&&bit_index==28);
 wire pop=fetch&&avail;
 assign scal_audmclk=mclk;
 dg_pocket_audio_cdc fifo(
  .src_clk(cpu_clk),.src_reset(cpu_cold_reset),.src_valid(sample_ce),
  .src_l(audio_l),.src_r(audio_r),.src_ready(),.overflow(overflow),
  .dst_clk(mclk),.dst_reset(audio_cold_reset),.dst_pop(pop),
  .dst_available(avail),.dst_valid(valid),.dst_l(fifo_l),.dst_r(fifo_r),.underflow(fifo_empty_fault));
 always @(posedge mclk)begin
  if(audio_cold_reset)begin
   div<=0;bit_index<=0;scal_auddac<=0;scal_audlrck<=0;
   cur_l<=0;cur_r<=0;started<=0;underrun<=0;
  end else begin
   div<=div+1'b1;
   // Fetch is right-channel spacer bit 28. Both current shift words
   // finished at bit 15. The FIFO valid response arrives next MCLK,
   // still in the spacer window and before right bit 31. Load the
   // exhausted words directly; no next-pair register or late copy.
   if(fetch&&!avail)begin cur_l<=0;cur_r<=0;if(started)underrun<=1;end
   if(valid)begin cur_l<=fifo_l;cur_r<=fifo_r;started<=1;end
   // SCLK falls on div=3 -> 0. LRCK changes on the last spacer
   // bit, one logical SCLK before the following sample's MSB.
   if(div==3)begin
    if(bit_index<16)begin
     // Sequential MSB-first serializer; no variable bit selector.
     if(scal_audlrck) begin scal_auddac<=cur_r[15];cur_r<={cur_r[14:0],1'b0};end
     else begin scal_auddac<=cur_l[15];cur_l<={cur_l[14:0],1'b0};end
    end
    else scal_auddac<=0;
    bit_index<=bit_index+1'b1;
    if(bit_index==31)begin
     scal_audlrck<=~scal_audlrck;
    end
   end
  end
 end
endmodule
