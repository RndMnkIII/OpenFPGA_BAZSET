module tb;
 reg gclk=0,mclk=0,reset=1; always #10 gclk=~gclk; always #41 mclk=~mclk;
 reg [15:0] pcm=0;
 wire [15:0] dst;wire lrck,dac;
 family_pocket_mailbox #(.W(16)) m(.src_clk(gclk),.dst_clk(mclk),.reset(reset),.src_data(pcm),.dst_data(dst));
 family_pocket_i2s i(.mclk(mclk),.reset(reset),.pcm(dst),.lrck(lrck),.dac(dac));
 integer n,b,passes=0;reg [15:0] expected,left,right;
 task check(input [15:0] sample);
 begin
  pcm=sample;
  repeat(1600)@(negedge mclk);
  // I2S transmitter emits each data word one bit after LRCK transition.
  // Capture the 16 full data bits on the opposite (stable) edge of MCLK.
  while(i.count!=8'd8) @(posedge mclk);
  for(b=0;b<16;b=b+1)begin
   while(i.count!=(8+(b*4)))@(posedge mclk);
   left[15-b]=dac;
  end
  while(i.count!=8'd136)@(posedge mclk);
  for(b=0;b<16;b=b+1)begin
   while(i.count!=(136+(b*4)))@(posedge mclk);
   right[15-b]=dac;
  end
  if(left!==sample || right!==sample)$fatal(1,"I2S sample %h got L %h R %h",sample,left,right);
  passes=passes+1;
 end
 endtask
 initial begin
  repeat(20)@(posedge mclk);reset=0;
  check(16'd0);check(16'd897);check(16'd3298);check(16'd3911);check(16'd602);check(16'd0);
  $display("PASS %0d stereo PCM words, including HeliFire measured nonzero samples and silence",passes);$finish;
 end
 initial begin #10000000;$fatal(1,"timeout");end
endmodule
