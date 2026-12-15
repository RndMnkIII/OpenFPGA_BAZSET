`timescale 1ns/1ps
// Synthetic-only test. No ROMs or game-specific memory map.
module tb_apf_rapid_reset;
  parameter integer B_HALF=3, C_HALF=31;
  reg bc=0,cc=0,rst=0;
  always #(B_HALF) bc=~bc;
  always #(C_HALF) cc=~cc;
  reg req=0,wr=0,complete=0,hrst=0,rd=0;
  reg [15:0] id=0;
  reg [31:0] size=0,addr=0,data=0;
  reg [2:0] ri=0;
  wire ack,ok,setup,active,valid;
  wire [31:0] q;
  apf_external_asset_adapter dut(bc,cc,rst,req,id,size,ack,ok,wr,addr,data,
      1'b1,complete,hrst,setup,active,rd,ri,q,valid);

  task request_slot;
    begin
      @(negedge bc);req=1;id=16;size=32;complete=0;
      repeat(2) @(posedge bc);#1;
      if(ack!==1 || ok!==1) $fatal(1,"slot admission failed");
      @(negedge bc);req=0;
    end
  endtask
  task write_word(input integer i,input [31:0] w);
    begin @(negedge bc);wr=1;addr=32'h10000000+4*i;data=w;
      @(negedge bc);wr=0;end
  endtask
  task complete_slot;
    begin @(negedge bc);complete=1;repeat(4) @(posedge bc);#1; end
  endtask
  task fill;
    begin
      request_slot;
      for(integer i=0;i<8;i=i+1) write_word(i,32'h76543210+i);
      complete_slot;
      if(setup!==1 || active!==0) $fatal(1,"ready state failed");
    end
  endtask
  task await_active(input bit wanted);
    integer n;
    begin
      n=0;
      while(active!==wanted && n<100) begin @(posedge cc);#1;n=n+1;end
      if(active!==wanted) $fatal(1,"active timeout waiting for %0d",wanted);
    end
  endtask
  task read_words;
    begin
      for(integer i=0;i<8;i=i+1) begin
        @(negedge cc);rd=1;ri=i;
        @(posedge cc);#1;
        if(active!==1 || valid!==1 || q!==(32'h76543210+i))
          $fatal(1,"read mismatch word %0d",i);
      end
      @(negedge cc);rd=0;
    end
  endtask
  initial begin
    #1;rst=0;#(4*C_HALF+4*B_HALF);rst=1;
    // A premature exit while loading remains an error. It must not be
    // transformed into a deferred start by the rapid-restart correction.
    request_slot;write_word(0,32'h76543210);
    @(negedge bc);hrst=1;
    repeat(10) @(negedge bc);
    complete_slot;
    if(setup!==0 || active!==0) $fatal(1,"premature exit accepted");
    @(negedge bc);hrst=0;
    repeat(5) @(negedge bc);

    fill;
    @(negedge bc);hrst=1;
    await_active(1);
    read_words;
    // A single bridge-cycle reset assertion is shorter than a full stop
    // round trip. A subsequent valid reset exit must not disappear.
    @(negedge bc);hrst=0;
    @(negedge bc);hrst=1;
    await_active(0);
    await_active(1);
    read_words;
    // A reset exit cancelled by another reset entry must not restart.
    @(negedge bc);hrst=0;
    @(negedge bc);hrst=1;
    @(negedge bc);hrst=0;
    await_active(0);
    repeat(20) begin @(posedge cc);#1;
      if(active!==0) $fatal(1,"cancelled restart escaped reset");
    end
    @(negedge bc);hrst=1;await_active(1);read_words;
    $display("PASS: rapid stop/restart and cancellation, B_HALF=%0d C_HALF=%0d",B_HALF,C_HALF);
    $finish;
  end
  initial begin #1000000; $fatal(1,"watchdog"); end
endmodule
