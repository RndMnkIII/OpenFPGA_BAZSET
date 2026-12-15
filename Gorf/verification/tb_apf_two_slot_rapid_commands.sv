`timescale 1ns/1ps
// Synthetic host test of existing APF command RTL plus original generic asset adapter.
// Donor source and vendor primitive model are referenced in place, not redistributed.
module tb_apf_two_slot_rapid_commands;
 parameter integer LITTLE=0, C_HALF=101;
 reg bc=0,cc=0,rst=0,wr=0,rd=0,cread=0;
 always #5 bc=~bc;
 always #C_HALF cc=~cc;
 reg [31:0] addr=0,data=0;
 reg [2:0] cindex=0;
 wire [31:0] response,cdata,cdata1; wire cvalid1;
 wire req,ack,ok,complete,host_reset_n,setup,active,cvalid;
 wire [15:0] sid;
 wire [31:0] size;
 reg run1=0,run2=0;
 always @(posedge bc) begin run1<=active;run2<=run1;end
 wire setup_for_host=setup && !host_reset_n;

 core_bridge_cmd handler(
  .clk(bc),.reset_n(host_reset_n),.bridge_endian_little(LITTLE!=0),
  .bridge_addr(addr),.bridge_rd(rd),.bridge_rd_data(response),
  .bridge_wr(wr),.bridge_wr_data(data),.status_boot_done(rst),
  .status_setup_done(setup_for_host),.status_running(run2),
  .dataslot_requestread_ack(1'b1),.dataslot_requestread_ok(1'b0),
  .dataslot_requestwrite(req),.dataslot_requestwrite_id(sid),
  .dataslot_requestwrite_size(size),.dataslot_requestwrite_ack(ack),
  .dataslot_requestwrite_ok(ok),.dataslot_allcomplete(complete),
  .savestate_supported(1'b0),.savestate_addr(32'd0),.savestate_size(32'd0),
  .savestate_maxloadsize(32'd0),.savestate_start_ack(1'b0),
  .savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b0),
  .savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),
  .savestate_load_err(1'b0),.target_dataslot_read(1'b0),.target_dataslot_write(1'b0),
  .target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
  .target_dataslot_id(16'd0),.target_dataslot_slotoffset(32'd0),
  .target_dataslot_bridgeaddr(32'd0),.target_dataslot_length(32'd0),
  .target_buffer_param_struct(32'd0),.target_buffer_resp_struct(32'd0),
  .datatable_addr(10'd0),.datatable_wren(1'b0),.datatable_data(32'd0));
 apf_two_asset_barrier #(.WORDS0(8),.WORDS1(5)) adapter(
  bc,cc,rst,req,sid,size,ack,ok,wr,addr,data,LITTLE!=0,complete,
  host_reset_n,setup,active,cread,cread,cindex,cindex,cdata,cdata1,cvalid,cvalid1);

 function automatic [31:0] swap(input [31:0] x);
  swap={x[7:0],x[15:8],x[23:16],x[31:24]};
 endfunction
 wire [31:0] decoded_response = LITTLE ? swap(response) : response;
 task write_raw(input [31:0] a,input [31:0] w);
 begin @(negedge bc);addr=a;data=w;wr=1;@(negedge bc);wr=0;end
 endtask
 task write_control(input [31:0] a,input [31:0] w);
 begin write_raw(a,LITTLE ? swap(w):w); end
 endtask
 task command(input [15:0] code,input [15:0] expected);
 integer n;
 begin
  write_control(32'hf8000000,{16'h434d,code});
  addr=32'hf8000000;rd=1;n=0;
  #1;
  while(decoded_response[31:16]!==16'h4f4b && n<100)
   begin @(negedge bc);#1;n=n+1;end
  if(decoded_response!=={16'h4f4b,expected})
    $fatal(1,"cmd=%h actual=%h expected=%h",code,decoded_response,expected);
  rd=0;repeat(4) @(negedge bc);
 end endtask
 task slot(input [31:0] id,input [31:0] bytes,input [15:0] expected);
 begin write_control(32'hf8000020,id);write_control(32'hf8000024,bytes);
  command(16'h0082,expected);end
 endtask
 task wait_active(input bit want);
 integer k;
 begin
  k=0;
  while(active!==want && k<2000) begin @(negedge bc);#1;k=k+1;end
  if(active!==want) $fatal(1,"host reset transition timed out, wanted %0d",want);
  repeat(4) @(negedge bc);
 end endtask
 task check_ready;
 begin repeat(8) @(negedge bc);addr=32'hf8001000;rd=1;#1;
  if(decoded_response!==32'h636d0140) $fatal(1,"ready notification absent: %h",decoded_response);
  rd=0;write_control(32'hf8001000,32'h6f6b0000);
 end endtask
 task verify_pattern(input [31:0] pattern);
 begin
  for(integer i=0;i<8;i=i+1)begin
   @(negedge cc);cread=1;cindex=i;
   @(posedge cc);#1;
   if(!active || !cvalid || cdata!==(pattern+i)) $fatal(1,"bad read %0d %h",i,cdata);
   if(i<5 && (!cvalid1 || cdata1!==(32'h50607080+i))) $fatal(1,"second slot bad read %0d %h",i,cdata1);
   if(i>=5 && cvalid1) $fatal(1,"second slot bounds failure");
  end
  @(negedge cc);cread=0;
 end endtask
 initial begin
  #2;rst=0;#30;rst=1;repeat(8)@(negedge bc);
  command(0,2);command(16'h0011,0);command(0,2);
  if(active) $fatal(1,"early run");
  command(16'h0010,0);
  slot(17,32,1);slot(16,31,1);slot(32'h00010010,32,1);
  slot(16,32,0);
  write_raw(32'h10000000,32'habcdef01);
  command(16'h008f,0);command(0,2);
  if(setup || active) $fatal(1,"partial accepted");
  slot(16,32,0);
  for(integer i=0;i<8;i=i+1)
   write_raw(32'h10000000+4*i,LITTLE ? 32'h10203040+i:swap(32'h10203040+i));
  command(16'h008f,0);command(0,2);
  if(setup || active) $fatal(1,"missing second asset released setup");
  command(16'h0011,0);command(0,2);
  if(active) $fatal(1,"missing second asset released runtime");
  command(16'h0010,0);
  slot(17,20,0);
  for(integer j=0;j<5;j=j+1)
   write_raw(32'h20000000+4*j,LITTLE ? 32'h50607080+j:swap(32'h50607080+j));
  command(16'h008f,0);command(0,3);check_ready;
  command(16'h0011,0);wait_active(1);command(0,4);
  verify_pattern(32'h10203040);
  slot(16,32,1);write_raw(32'h10000000,32'hdeadbeef);
  verify_pattern(32'h10203040);
  command(16'h0010,0);wait_active(0);command(0,3);
  check_ready;
  command(16'h0011,0);wait_active(1);command(0,4);
  verify_pattern(32'h10203040);
  // The actual host command handler can accept EXIT before the core-domain
  // stop acknowledgment when the core clock is much slower than the bridge.
  // Confirm a real stopped interval and eventual restart with both data slots.
  command(16'h0010,0);
  if(!active) $fatal(1,"stress precondition: stop already acknowledged");
  command(16'h0011,0);
  wait_active(0);
  wait_active(1);
  command(0,4);
  verify_pattern(32'h10203040);
  // A subsequent reset entering again after a deferred exit cancels restart.
  command(16'h0010,0);
  command(16'h0011,0);
  command(16'h0010,0);
  wait_active(0);
  repeat(10) begin @(posedge cc);#1;if(active) $fatal(1,"cancelled host restart escaped reset");end
  command(0,3);
  command(16'h0011,0);wait_active(1);command(0,4);
  verify_pattern(32'h10203040);
  $display("PASS: actual APF rapid command restart and cancellation, LITTLE=%0d C_HALF=%0d",LITTLE,C_HALF);
  $finish;
 end
 initial begin #1000000;$fatal(1,"watchdog");end
endmodule
