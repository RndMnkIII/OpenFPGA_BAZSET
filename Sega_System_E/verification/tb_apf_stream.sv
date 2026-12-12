`timescale 1ns/1ps
module tb;
 reg h=0,b=0,reset_n=0,slot_req=0,allcomplete=0,bridge_wr=0,host_reset_n=0;
 always #6.734 h=~h;always #9.312 b=~b;
 reg [15:0] slot_id=16;reg [31:0] slot_size=303108,bridge_addr,bridge_data;
 wire slot_ack,slot_ok,begin_image,end_image,byte_valid,byte_ready,setup_done,running,error;
 wire [7:0] byte_data;wire complete,load_err,local_we,write_req;
 wire [18:0] wa,la;wire [7:0] wd,ld;reg write_ack=0;reg [18:0] addr=0;
 reg [3:0] wait_count=0;integer ext=0,loc=0,accepted=0,wordidx,i;
 systeme_apf_stream #(.WORDS(75777),.AB(11)) dut(.host_clk(h),.board_clk(b),.reset_n(reset_n),
 .host_reset_n(host_reset_n),.slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .allcomplete(allcomplete),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
 .begin_image(begin_image),.end_image(end_image),.byte_valid(byte_valid),.byte_ready(byte_ready),.byte_data(byte_data),
 .image_complete(complete),.image_error(load_err),.sink_idle(write_req==write_ack),.setup_done(setup_done),.running(running),.error(error));
 systeme_rom_stream loader(.clk(b),.reset(!reset_n),.begin_load(begin_image),.end_load(end_image),.valid(byte_valid),.addr(addr),.data(byte_data),
 .ready(byte_ready),.error(load_err),.complete(complete),.write_addr(wa),.write_data(wd),.write_req(write_req),
 .write_ack(write_ack),.local_we(local_we),.local_addr(la),.local_data(ld),.load_active());
 always @(posedge b)begin
  if(!reset_n||begin_image)addr<=0;else if(byte_valid&&byte_ready)begin
    if(byte_data!==addr[7:0])$fatal(1,"wrong endian/order at %h data=%h",addr,byte_data);
    addr<=addr+1;accepted<=accepted+1;
  end
  if(write_req!=write_ack)begin
   if(wait_count==8)begin
    if(wa!==ext[18:0]||wd!==ext[7:0])$fatal(1,"bad write");
    write_ack<=write_req;wait_count<=0;ext<=ext+1;
   end else wait_count<=wait_count+1;
  end
  if(local_we)begin if(la!==19'h48000+loc||ld!==(loc&255))$fatal(1,"bad key/meta");loc<=loc+1;end
 end
 task request(input [15:0] id,input [31:0] len,input expected);
 begin @(negedge h);slot_req=1;slot_id=id;slot_size=len;
 wait(slot_ack);if(slot_ok!==expected)$fatal(1,"slot admission");
 @(negedge h);slot_req=0;repeat(5)@(negedge h);end endtask
 initial begin
  repeat(10)@(negedge h);reset_n=1;repeat(10)@(negedge h);
  request(15,303108,0);request(16,303104,0);request(16,303108,1);
  for(wordidx=0;wordidx<75777;wordidx=wordidx+1) begin
   @(negedge h);bridge_addr=32'h10000000+4*wordidx;
   bridge_data={8'(4*wordidx),8'(4*wordidx+1),8'(4*wordidx+2),8'(4*wordidx+3)};
   bridge_wr=1;@(negedge h);bridge_wr=0;
   // 4 bytes/1.08 us, modeled host payload rate ~3.7 MB/s.
   repeat(79)@(negedge h);
   if(error)$fatal(1,"transfer error at %d",wordidx);
  end
  @(negedge h);allcomplete=1;@(negedge h);allcomplete=0;
  wait(setup_done); if(running||accepted!=303108||ext!=294912||loc!=8196)$fatal(1,"completion counts");
  @(negedge h);host_reset_n=1;repeat(4)@(negedge h);if(!running)$fatal(1,"not running");
  $display("PASS APF slot rejection + full 303108 byte CDC transfer, endian, acknowledge drain, setup/run gating");$finish;
 end
 initial begin #120000000;$fatal(1,"timeout");end
endmodule
