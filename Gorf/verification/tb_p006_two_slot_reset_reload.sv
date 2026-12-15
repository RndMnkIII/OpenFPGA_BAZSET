`timescale 1ns/1ps
// Synthetic ordinary reset/reload qualification, not a real game memory map.
// Deliberately avoids rapid stop/restart while the CDC acknowledgement is in flight.
module tb_p006_two_slot_reset_reload;
  parameter integer BH=5, CH=7;
  reg bc=0, cc=0, rst=1, req=0, wr=0, complete=0, hrst=0, rd=0;
  reg [15:0] sid=0;
  reg [31:0] size=0, addr=0, data=0;
  reg [2:0] ix=0;
  wire ack, ok, setup, active, v0, v1;
  wire [31:0] q0, q1;
  localparam [31:0] BASE0=32'h10000000, BASE1=32'h20000000;
  always #(BH) bc=~bc;
  always #(CH) cc=~cc;
  apf_two_asset_barrier #(.WORDS0(8), .WORDS1(5)) dut(
    bc,cc,rst,req,sid,size,ack,ok,wr,addr,data,1'b1,complete,hrst,
    setup,active,rd,rd,ix,ix,q0,q1,v0,v1);

  // Caller provides a clean host idle condition on global reset; no assumptions
  // are made about unrelated host command RTL during global reset.
  task reset_all;
  begin
    @(negedge bc); rst=0; hrst=0; req=0; wr=0; complete=0;
    #1;
    if (setup!==0 || active!==0 || v0!==0 || v1!==0)
      $fatal(1,"registered readiness/valid survived global reset");
    repeat(6) @(negedge bc); rst=1;
    repeat(10) @(negedge bc);
    if (setup!==0 || active!==0) $fatal(1,"stale readiness after power-on reset");
  end endtask

  task slot(input [15:0] id,input [31:0] bytes,input bit allowed);
  begin
    @(negedge bc); req=1; sid=id; size=bytes; complete=0;
    repeat(3) @(posedge bc); #1;
    if (ack!==1 || ok!==allowed) $fatal(1,"slot %h/%0d ack=%b ok=%b",id,bytes,ack,ok);
    @(negedge bc); req=0;
    repeat(2) @(negedge bc);
    if(ack!==0 || ok!==0) $fatal(1,"slot handshake did not clear");
  end endtask

  task word_write(input [31:0] a,input [31:0] w);
  begin @(negedge bc); addr=a; data=w; wr=1; @(negedge bc); wr=0; end
  endtask

  task fill(input [31:0] base,input integer n,input [31:0] pattern);
  begin
    for(integer i=0;i<n;i=i+1) word_write(base+4*i,pattern+i);
  end endtask

  task finish_load;
  begin @(negedge bc); complete=1; repeat(10) @(negedge bc); end
  endtask

  task run(input bit value);
  begin @(negedge bc); hrst=value; repeat(30) @(negedge bc); end
  endtask

  task inactive_reads;
  begin
    for(integer i=0;i<8;i=i+1) begin
      @(negedge cc); rd=1; ix=i;
      @(posedge cc); #1;
      if(active!==0 || v0!==0 || v1!==0)
        $fatal(1,"inactive read marked valid index %0d",i);
    end
    @(negedge cc); rd=0;
  end endtask

  task verify(input [31:0] p0,input [31:0] p1);
  begin
    if(active!==1) $fatal(1,"expected active state");
    for(integer i=0;i<8;i=i+1) begin
      @(negedge cc); ix=i; rd=1;
      @(posedge cc); #1;
      if(v0!==1 || q0!==(p0+i)) $fatal(1,"first slot mismatch %d",i);
      if(i<5 && (v1!==1 || q1!==(p1+i))) $fatal(1,"second slot mismatch %d",i);
      if(i>=5 && v1!==0) $fatal(1,"second slot out-of-range marked valid %d",i);
    end
    @(negedge cc); rd=0;
  end endtask

  initial begin
    reset_all; inactive_reads;
    // No slot is implicitly admitted by an unknown ID or wrong byte count.
    slot(16'hbeef,32,0); slot(17,19,0); finish_load;
    if(setup!==0) $fatal(1,"invalid slot request admitted");

    // Reverse request order must behave like the normal order. No missing-slot
    // access may become valid, even with runtime requested.
    slot(17,20,1); fill(BASE1,5,32'h12340000); finish_load;
    if(setup!==0) $fatal(1,"second slot alone enabled setup");
    run(1); inactive_reads; run(0);

    // A selected, in-range but unaligned word poisons that load. It cannot
    // accidentally mark the barrier ready, and a fresh request can recover.
    slot(16,32,1); word_write(BASE0+1,32'h87654321); finish_load;
    if(setup!==0) $fatal(1,"unaligned transfer accepted");
    run(1); inactive_reads; run(0);

    // Two outstanding valid requests, writes interleaved by address. Each
    // physical store must keep its own word count and preserve payload order.
    slot(16,32,1); slot(17,20,1);
    for(integer i=0;i<8;i=i+1) begin
      if(i<5) word_write(BASE1+4*i,32'h24680000+i);
      word_write(BASE0+4*i,32'haced0000+i);
    end
    finish_load;
    if(setup!==1 || active!==0) $fatal(1,"interleaved load not accepted");
    run(1); verify(32'haced0000,32'h24680000);

    // Ordinary host stop after acknowledgement: setup remains valid and an
    // asserted read input while stopped must not produce a valid read result.
    run(0); inactive_reads;
    if(setup!==1) $fatal(1,"normal stop invalidated verified data");
    run(1); verify(32'haced0000,32'h24680000);

    // Global reset is stronger than host stop: both verified stores must lose
    // readiness. Their physical RAM bytes may remain, but cannot be exposed.
    @(negedge cc); rd=1; ix=0;
    @(posedge cc); #1;
    if(v0!==1 || v1!==1) $fatal(1,"expected active reads before reset");
    reset_all; inactive_reads;
    run(1); inactive_reads; run(0);

    // Reset in the middle of a second asset after the first was completed.
    // The first completion may not leak across reset into a later transaction.
    slot(16,32,1); fill(BASE0,8,32'h00010000); finish_load;
    slot(17,20,1); fill(BASE1,3,32'h00020000);
    reset_all; inactive_reads;
    slot(17,20,1); fill(BASE1,5,32'h00030000); finish_load;
    if(setup!==0) $fatal(1,"first slot readiness leaked across interrupted load reset");
    run(1); inactive_reads; run(0);
    slot(16,32,1); fill(BASE0,8,32'h00040000); finish_load;
    if(setup!==1) $fatal(1,"full recovery setup missing");
    run(1); verify(32'h00040000,32'h00030000);
    $display("PASS: synthetic two-slot reset, reversed/interleaved loading, inactive reads and recovery BH=%0d CH=%0d",BH,CH);
    $finish;
  end
  initial begin #300000; $fatal(1,"watchdog"); end
endmodule
