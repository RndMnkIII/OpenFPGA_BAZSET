`timescale 1ns/1ps
module tb_rom_stream;
reg clk=0; always #5 clk=~clk;
reg reset=1,begin_load=0,end_load=0,valid=0;
reg [18:0] addr=0;
reg [7:0] data=0;
wire ready,error,complete,load_active,write_req,local_we;
wire [18:0] write_addr,local_addr;
wire [7:0] write_data,local_data;
reg write_ack=0;
systeme_rom_stream dut(.*);
integer ext=0, loc=0, delay_c=0, i;
always @(posedge clk) begin
 if(reset) begin write_ack<=0;delay_c<=0;ext<=0;loc<=0;end
 else begin
  if(write_req!=write_ack)begin
   if(delay_c==3)begin
    if(write_addr!==ext[18:0] || write_data!==(ext & 255))begin
      // Width-normalized comparison below is the definitive byte check.
      if(write_addr!==ext[18:0] || write_data!==ext[7:0])$fatal(1,"write routing");
    end
    write_ack<=write_req;delay_c<=0;ext<=ext+1;
   end else delay_c<=delay_c+1;
  end
  if(local_we)begin
   if(local_addr!==19'h48000+loc || local_data!==local_addr[7:0])$fatal(1,"local routing");
   loc<=loc+1;
  end
 end
end
task start;begin @(negedge clk);begin_load=1;@(negedge clk);begin_load=0;end endtask
task finish;begin @(negedge clk);end_load=1;@(negedge clk);end_load=0;end endtask
task put(input integer n);begin
 @(negedge clk);while(!ready)@(negedge clk);
 valid=1;addr=n;data=n[7:0];@(negedge clk);valid=0;
end endtask
initial begin
 repeat(3)@(negedge clk);reset=0;
 start;put(1);if(!error)$fatal(1,"wrong address accepted");
 @(negedge clk);reset=1;repeat(2)@(negedge clk);reset=0;
 start;put(0);finish;if(!error||complete)$fatal(1,"truncated session accepted");
 @(negedge clk);reset=1;repeat(2)@(negedge clk);reset=0;
 start;for(i=0;i<19'h4a004;i=i+1)put(i);
 repeat(8)@(negedge clk);finish;
 if(error||!complete||load_active||ext!=19'h48000||loc!=8196)$fatal(1,"completion counts %0d %0d",ext,loc);
 $display("PASS 303108 bytes, 294912 external writes, 8196 local writes, bad address and truncation rejected");
 $finish;
end
initial begin #30000000;$fatal(1,"timeout");end
endmodule
