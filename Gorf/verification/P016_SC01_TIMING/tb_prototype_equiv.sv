`timescale 1ns/1ps
module tb_prototype_equiv;
reg clk=0;always #5 clk=~clk;
reg reset=1,enabled=0,strobe=0,load_en=0;
reg [7:0] command_data=0;
reg [5:0] load_addr=0;
reg [47:0] load_data=0;
wire loaded,ready,valid,busy,overrun;
wire ref_loaded,ref_ready,ref_valid,ref_busy,ref_overrun;
wire signed [15:0] pcm,ref_pcm;
sc01_prototype dut(.*);
sc01_prototype_ref refdut(.clk(clk),.reset(reset),.enabled(enabled),.strobe(strobe),
 .command_data(command_data),.load_en(load_en),.load_addr(load_addr),.load_data(load_data),
 .loaded(ref_loaded),.ready(ref_ready),.valid(ref_valid),.busy(ref_busy),.overrun(ref_overrun),.pcm(ref_pcm));
reg [47:0] private_table[0:63];
reg signed [15:0] queue[0:19999];
integer i,cycles,n=0,n_ref=0,accepted=0,nonzero=0;
always @(posedge clk) begin
 if(enabled && !reset && dut.sample_ce) begin
  if(busy||ref_busy)$fatal(1,"sample deadline violated");
  accepted=accepted+1;
 end
 #1;
 if(!reset && enabled) begin
  if(ready!==ref_ready||loaded!==ref_loaded||overrun||ref_overrun)$fatal(1,"control mismatch");
  if(ref_valid)begin
   if(n_ref>=20000||^ref_pcm===1'bx)$fatal(1,"ref invalid");
   queue[n_ref]=ref_pcm;n_ref=n_ref+1;
  end
  if(valid)begin
   if(n>=n_ref||pcm!==queue[n])$fatal(1,"PCM mismatch at index %0d actual %0d reference %0d",n,pcm,queue[n]);
   if(pcm!=0)nonzero=nonzero+1;
   n=n+1;
  end
 end
end
task phone(input [7:0] data);
 begin
  @(negedge clk);command_data=data;strobe=1;
  @(negedge clk);strobe=0;cycles=0;
  while(!ready && cycles<6000000)begin @(negedge clk);cycles=cycles+1;end
  if(!ready)$fatal(1,"ready timeout");
  $display("Command %02x ready at %0d cycles",data,cycles);
 end
endtask
initial begin
 $readmemh("verification_private/private_sc01_params.hex",private_table);
 @(negedge clk);reset=0;
 for(i=0;i<64;i=i+1)begin load_en=1;load_addr=i;load_data=private_table[i];@(negedge clk);end
 load_en=0;if(!loaded||!ref_loaded)$fatal(1,"load");
 enabled=1;repeat(100)@(negedge clk);
 phone(8'h0b);phone(8'h51);phone(8'h80);
 while(busy||ref_busy||n!=accepted||n_ref!=accepted)@(negedge clk);
 if(n<10000||nonzero<100||n!=n_ref)$fatal(1,"counts");
 $display("PASS: %0d exact PCM outputs, %0d accepted, %0d nonzero, AR identical, zero overruns",n,accepted,nonzero);
 $finish;
end
endmodule
