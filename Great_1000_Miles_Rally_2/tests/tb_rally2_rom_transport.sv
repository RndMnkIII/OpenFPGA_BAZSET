module tb_rally2_rom_transport;
 reg clk=0; always #5 clk=~clk;
 reg rst=1,load=0,wr=0,req=0; reg [26:0] wa=0; reg [15:0] wd=0,a=0;
 wire old_ready,new_ready; wire [7:0] old_data,new_data;
 wire sreq; wire [24:0] saddr; reg ack=0; reg [63:0] burst;
 function automatic [7:0] pattern(input integer n);
  pattern=(n ^ (n>>8) ^ (n>>13) ^ 32'h5a);
 endfunction
 integer j,k,waited;
 kaneko_toybox_rom ref_reader(.clk(clk),.rst(rst),.ioctl_download(load),.ioctl_wr(wr),.ioctl_index(16'd0),.ioctl_dout(wd),.ioctl_addr(wa),.req(req),.addr(a),.ready(old_ready),.data(old_data));
 kaneko_tilerom #(.NREQ(1),.SDR_AW(25),.LINES(2)) new_reader(.clk(clk),.rst(rst),.req_addr({8'd0,(a^16'h0001)}),.base_addr(25'h1488000),.req_data(new_data),.port_ready(new_ready),.sdr_req(sreq),.sdr_addr(saddr),.sdr_ack(ack),.sdr_dout(burst));
 always @(negedge clk) begin
   ack=0;
   if(sreq) begin
    if(saddr<25'h1488000 || saddr>=25'h1490000) $fatal(1,"range");
    for(integer i=0;i<8;i=i+1) burst[i*8+:8]=pattern((saddr-25'h1488000)*2+i);
    ack=1;
   end
 end
 initial begin
   repeat(3) @(negedge clk);
   load=1;
   for(j=0;j<32768;j=j+1) begin
    wa=27'h2910000+j*2; wd={pattern(j*2+1),pattern(j*2)}; wr=1; @(negedge clk);
   end
   wr=0;load=0;rst=0;req=1;
   for(k=0;k<65536;k=k+1) begin
    a=(k*7919)&16'hffff; waited=0;
    do begin @(posedge clk); #1; waited=waited+1; if(waited>20) $fatal(1,"timeout"); end while(!(old_ready&&new_ready));
    if(old_data!==new_data) $fatal(1,"mismatch %h %h %h",a,old_data,new_data);
    @(negedge clk);
   end
   $display("PASS_RALLY2_ROM_TRANSPORT all 65536 byte addresses, synthetic data"); $finish;
 end
endmodule
