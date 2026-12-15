module tb_oki_cache_ab;
reg clk=0;always #5 clk=~clk;
reg rst=1;reg [23:0] a=0,pa=0;reg [3:0] pm=0;
reg ad=0,cap=0;reg [1:0] voice=0;
wire [7:0] ro,rn;wire rdo,rdn,preo,pren,qo,qn;
wire [24:0] ao,an;reg bo=0,bn=0;reg [63:0] doo,dnn;
function automatic [7:0] data_for(input integer n);data_for=8'(n^(n>>8)^(n>>16));endfunction
kaneko_okicache old(.clk(clk),.rst(rst),.req_addr(a),.req_adpcm(ad),.adpcm_capture(cap),.req_voice(voice),.preload_addr(pa),.preload_mask(pm),.preload_ready(preo),.base_addr(25'd0),.req_data(ro),.ready(rdo),.sdr_req(qo),.sdr_addr(ao),.sdr_ack(bo),.sdr_dout(doo));
gp2_pocket_okicache_p009 newc(.clk(clk),.rst(rst),.req_addr(a),.req_adpcm(ad),.adpcm_capture(cap),.req_voice(voice),.preload_addr(pa),.preload_mask(pm),.preload_ready(pren),.base_addr(25'd0),.req_data(rn),.ready(rdn),.sdr_req(qn),.sdr_addr(an),.sdr_ack(bn),.sdr_dout(dnn));
always @(negedge clk)begin
 bo=0;bn=0;
 if(qo)begin for(integer i=0;i<8;i++)doo[i*8+:8]=data_for(ao*2+i);bo=1;end
 if(qn)begin for(integer i=0;i<8;i++)dnn[i*8+:8]=data_for(an*2+i);bn=1;end
end
integer checks=0,hits=0;
initial begin
 repeat(4)@(negedge clk);rst=0;
 for(integer j=0;j<16384;j++)begin
 @(negedge clk);
 voice=2'(j/16);ad=(j%13!=0);cap=ad&&(j%4==0);
 a=ad?24'(((j/256)*16384)+(voice*1024)+(j%256)):24'(j%64);
 pa=24'((j/64)*8192+128);pm=(j%23==0)?4'b1111:0;
 if(j%2048==0)begin rst=1;repeat(3)@(negedge clk);rst=0;end
 for(integer k=0;k<12;k++)begin @(posedge clk);#1;
  if(rdo!==rdn||preo!==pren||qo!==qn||(qo&&ao!==an)||(rdo&&ro!==rn))
   $fatal(1,"cache AB mismatch j=%0d k=%0d a=%h ready=%b%b req=%b%b addr=%h/%h pre=%b%b data=%h/%h",j,k,a,rdo,rdn,qo,qn,ao,an,preo,pren,ro,rn);
  if(rdn)begin if(rn!==data_for(a))$fatal(1,"data wrong");hits++;end
  checks++;
 end
 end
 $display("PASS_OKI_CACHE_AB cycles=%0d hits=%0d",checks,hits);$finish;
end
endmodule
