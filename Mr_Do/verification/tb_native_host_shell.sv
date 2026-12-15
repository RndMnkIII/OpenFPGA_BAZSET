module tbhost;
 reg hc=0,mc=0,sc=0,reset=1,wr=0,complete=0,soft_req=0;
 reg [31:0] addr=0,data=0;
 wire loaded,failed,grst;
 wire [23:0] rgb;
 wire de,hs,vs,pix;
 wire [15:0] pcm;
 always #13 hc=~hc;
 always #5 mc=~mc;
 always #10 sc=~sc;
 arcade_native_host_shell #(.LOAD_BYTES(8)) dut(hc,mc,sc,reset,addr,data,wr,complete,16'b0,16'b0,1'b0,soft_req,rgb,de,hs,vs,pix,pcm,loaded,failed,grst);
 task word(input [31:0] a,input [31:0] d);
  begin @(negedge hc);addr=a;data=d;wr=1;@(negedge hc);wr=0;end
 endtask
 initial begin
  repeat(12)@(negedge hc); reset=0;
  repeat(12)@(negedge hc);if(!grst||loaded||pcm!==0)$fatal(1,"preload state");
  word(0,0);word(4,0);
  @(negedge hc);complete=1;@(negedge hc);complete=0;
  wait(loaded);#1;if(grst||failed)$fatal(1,"release");
  if(dut.model.dsw1!==8'hDF||dut.model.dsw2!==8'hFF||dut.model.user_flip!==1'b0)
    $fatal(1,"DIP default mismatch %h %h %b",dut.model.dsw1,dut.model.dsw2,dut.model.user_flip);
  $display("PASS: upright, rack test OFF, 3 lives, normal coinage, flip OFF before CPU release.");
  repeat(100)@(posedge sc);
  soft_req=1;#1;if(!grst||pcm!==0)$fatal(1,"soft_req reset mute");
  soft_req=0;#1;if(grst||!loaded)$fatal(1,"soft_req reset recovery");
  if(dut.model.dsw1!==8'hDF||dut.model.dsw2!==8'hFF)$fatal(1,"DIP lost on reset");
  $display("PASS: full licensed HDL elaborated with synthetic host transport, clock and reset");$finish;
 end
 initial begin #100000;$fatal(1,"timeout");end
endmodule



