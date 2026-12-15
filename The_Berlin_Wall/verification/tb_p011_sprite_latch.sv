module tb;
reg clk=0;always #5 clk=~clk;
reg rst=1,as_n=1,uds_n=1,lds_n=1,read_n=1,cap=0,busy=0;
reg [23:0] a=0;reg[15:0] wd=0;
reg [11:0] va=0;wire[15:0] vq;wire init;
reg[15:0] live[0:4095],buffered[0:4095],expected[0:4095];
integer checks=0,seed=812,phys;
berlinwall_banked_fpga_memory dut(.clk_sys(clk),.reset(rst),.cpu_byte_addr(a),.as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),.read_n(read_n),.cpu_write_data(wd),.initialized(init),.layer0_tile_index(10'b0),.layer1_tile_index(10'b0),.layer0_scroll_index(11'b0),.layer1_scroll_index(11'b0),.sprite_capture(cap),.sprite_render_busy(busy),.sprite_video_word_addr(va),.sprite_video_word_data(vq),.palette_video_word_addr(11'b0));
task write_word(input integer ix,input [15:0] v,input [1:0] bytes);
begin
 @(negedge clk);a=24'h30e000+2*ix;wd=v;as_n=0;read_n=0;uds_n=!bytes[1];lds_n=!bytes[0];
 #1;phys=dut.physical_spr_addr[11:0];
 if(bytes[1])live[phys][15:8]=v[15:8];if(bytes[0])live[phys][7:0]=v[7:0];
 @(negedge clk);as_n=1;uds_n=1;lds_n=1;read_n=1;
 @(negedge clk);
end endtask
task latch;
begin
 @(negedge clk);if(!dut.capture_ok)begin cap=1;#1;if(!dut.capture_ok)$fatal(1,"capture not ready");end else cap=1;
 for(integer j=0;j<4096;j++)begin expected[j]=live[j];buffered[j]=live[j];end
 @(negedge clk);cap=0;busy=1;
end endtask
task check(input integer index);
begin @(negedge clk);va=index;@(negedge clk);if(vq!==expected[index])$fatal(1,"snapshot mismatch addr=%x actual=%x expected=%x",index,vq,expected[index]);checks++;end endtask
initial begin
 for(integer j=0;j<4096;j++)begin live[j]=0;buffered[j]=0;expected[j]=0;end
 repeat(4)@(negedge clk);rst=0;wait(init);
 for(integer j=0;j<4096;j++)write_word(j,j^16'h1234,2'b11);
 for(integer frame=0;frame<5;frame++)begin
  latch;
  for(integer j=0;j<4096;j++)begin
   check(j);
   if(j%7==0)write_word($urandom(seed)%4096,$urandom(seed),1+($urandom(seed)%3));
  end
  @(negedge clk);busy=0;
  for(integer j=0;j<2500;j++)write_word($urandom(seed)%4096,$urandom(seed),1+($urandom(seed)%3));
  repeat(10000)@(negedge clk);
  if(dut.copying)$fatal(1,"refresh stuck");
 end
 $display("PASS %0d exact captured-frame words, writes across rendering and refresh",checks);$finish;
end
endmodule

