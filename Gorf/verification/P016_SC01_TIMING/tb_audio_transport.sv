`timescale 1ns/1ps
module tb_audio_transport;
reg sys_clk=0,mclk=0,reset=1;
always #34.91 sys_clk=~sys_clk;
always #40.69 mclk=~mclk;
reg signed [15:0] base_pcm=0,voice_pcm=0;
reg enabled=1,running=1;
wire signed [15:0] mixed_pcm;
wire [15:0] pcm;
wire lrck,dac;
speech_mixer mixer(.*);
gorf_pocket_mailbox #(.W(16)) mbx(.src_clk(sys_clk),.dst_clk(mclk),.reset(reset),.src_data(mixed_pcm),.dst_data(pcm));
gorf_pocket_i2s serializer(.mclk(mclk),.reset(reset),.pcm(pcm),.lrck(lrck),.dac(dac));
reg previous_lrck=1;
integer tick=0,frames=0,right_frames=0,nonzero=0;
reg [15:0] shift=0,left_expected=0;
reg tracking=0;
always @(negedge mclk) begin
 #1;
 if(reset)begin previous_lrck=1;tick=0;tracking=0;shift=0;end
 else if(lrck!=previous_lrck)begin
  previous_lrck=lrck;tick=0;shift=0;tracking=1;
  if(!lrck)left_expected=pcm;
  if(dac!==0)$fatal(1,"missing I2S one-bit delay");
 end else if(tracking)begin
  tick=tick+1;
  if(tick%4==0 && tick<=64)begin
   shift={shift[14:0],dac};
   if(tick==64)begin
    if(shift!==left_expected)$fatal(1,"serial word mismatch");
    if(lrck)right_frames=right_frames+1;
    else begin frames=frames+1;if(shift!=0)nonzero=nonzero+1;end
   end
  end
  if(tick%4==0 && tick>64 && dac!==0)$fatal(1,"nonzero pad bit");
 end
end
task drive(input signed [15:0] base,voice,input signed [15:0] expected);
begin
 @(negedge sys_clk);base_pcm=base;voice_pcm=voice;
 repeat(30)@(posedge mclk);#2;
 if(pcm!==expected)$fatal(1,"mailbox/mixer mismatch actual %0d expected %0d",$signed(pcm),expected);
 repeat(520)@(negedge mclk);
end
endtask
initial begin
 repeat(4)@(negedge mclk);#2;reset=0;
 drive(0,0,0);drive(16'sh1234,16'sh2222,16'sh2345);
 drive(-2000,-3001,-3501);drive(32760,200,32767);drive(-32760,-200,-32768);
 drive(0,16'sh7fff,16383);drive(0,16'sh8000,-16384);
 enabled=0;drive(16'sh55aa,1234,16'sh55aa);
 running=0;drive(3123,-1234,0);
 if(frames<12||right_frames<12||nonzero<8)$fatal(1,"too few frames");
 $display("PASS: mailbox and I2S decoded %0d left/%0d right words, %0d nonzero left, signed saturation and mute",frames,right_frames,nonzero);
 $finish;
end
endmodule

