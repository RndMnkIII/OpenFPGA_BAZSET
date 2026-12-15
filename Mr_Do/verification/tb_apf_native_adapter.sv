module tbadapter;
 reg hc=0,mc=0,sc=0,por=1,locked=0,run=0,req=0,wr=0,done=0,menu=0;
 reg [15:0] id=0;
 reg [31:0] size=0,addr=0,data=0,pad1=0,pad2=0;
 wire boot,setup,err,ack,ok,de,hs,vs,pix,grst;
 wire [23:0] rgb;wire [15:0] audio;
 always #13 hc=~hc;always #5 mc=~mc;always #10 sc=~sc;
 arcade_apf_native_adapter #(.LOAD_BYTES(8)) dut(hc,mc,sc,por,locked,run,req,id,size,addr,data,wr,done,pad1,pad2,menu,boot,setup,err,ack,ok,rgb,de,hs,vs,pix,audio,grst);
 task word(input [31:0] a,input [31:0] d);
  begin @(negedge hc);wr=1;addr=a;data=d;@(negedge hc);wr=0;end
 endtask
 initial begin
  repeat(8)@(negedge hc);por=0;locked=1;
  wait(boot);
  @(negedge hc);req=1;id=0;size=9;#1;if(!ack||ok)$fatal(1,"bad size");
  @(negedge hc);req=0;@(negedge hc);req=1;size=8;#1;if(!ok)$fatal(1,"valid slot denied");
  @(negedge hc);req=0;
  word(0,0);word(4,0);
  @(negedge hc);done=1;@(negedge hc);done=0;
  wait(setup);#1;if(err||!grst||audio!==0)$fatal(1,"setup state");
  @(negedge hc);run=1;wait(!grst);
  // Known synthetic controller bits: connected type, P1 up and A; P2 start.
  pad1=32'h10000011;pad2=32'h10008000;
  repeat(30)@(posedge sc);
  if(dut.pads[15:0]!==16'h0018||dut.pads[31:16]!==16'h0040)$fatal(1,"controller CDC/mapping %h",dut.pads);
  locked=0;#1;if(!grst||audio!==0)$fatal(1,"lock loss not muted");
  $display("PASS: end-to-end APF slot, synthetic asset, run gate, controller CDC and lock loss");$finish;
 end
 initial begin #200000;$fatal(1,"timeout");end
endmodule

