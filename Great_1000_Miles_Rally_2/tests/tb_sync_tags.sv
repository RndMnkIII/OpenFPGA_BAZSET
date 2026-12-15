module tb_sync_tags;
reg clk=0;always #5 clk=~clk;
reg rst=1;reg [24:0] a=0;
wire [7:0] ro,rn;wire vo,vn,qo,qn;
wire [24:0] ao,an;reg bo=0,bn=0;reg [63:0] doo,dnn;
function automatic [7:0] data_for(input integer n); data_for=8'(n^(n>>8)^(n>>16));endfunction
kaneko_tilerom #(.NREQ(1),.SDR_AW(25),.LINES(256),.REQ_W(25)) old(.clk(clk),.rst(rst),.req_addr(a),.base_addr(25'd0),.req_data(ro),.port_ready(vo),.sdr_req(qo),.sdr_addr(ao),.sdr_ack(bo),.sdr_dout(doo));
kaneko_tilerom_sync_tags #(.NREQ(1),.SDR_AW(25),.LINES(256),.REQ_W(25)) newc(.clk(clk),.rst(rst),.req_addr(a),.base_addr(25'd0),.req_data(rn),.port_ready(vn),.sdr_req(qn),.sdr_addr(an),.sdr_ack(bn),.sdr_dout(dnn));
always @(negedge clk)begin
bo=0;bn=0;
if(qo)begin for(integer i=0;i<8;i++)doo[i*8+:8]=data_for(ao*2+i);bo=1;end
if(qn)begin for(integer i=0;i<8;i++)dnn[i*8+:8]=data_for(an*2+i);bn=1;end
end
integer comparisons=0,waited,wait_sum=0,max_wait=0;
reg got_o,got_n;
initial begin
repeat(4)@(negedge clk);rst=0;
for(integer i=0;i<32768;i++)begin
 @(negedge clk);a=25'(((i%1024)*8) ^ ((i/1024)*25'h101000) ^ (i%8));
 if(i%4096==0&&i!=0)begin rst=1;repeat(3)@(negedge clk);rst=0;end
 got_o=0;got_n=0;waited=0;
 do begin
 @(posedge clk);#1;waited++;
 if(vo)begin if(ro!==data_for(a))$fatal(1,"original wrong %h",a);got_o=1;end
 if(vn)begin if(rn!==data_for(a))$fatal(1,"new wrong %h",a);got_n=1;end
 if(waited>30)$fatal(1,"timeout %h",a);
 end while(!got_o||!got_n);
 comparisons++;wait_sum+=waited;if(waited>max_wait)max_wait=waited;
end
$display("PASS_SYNC_TAGS comparisons=%0d max_cycles=%0d",comparisons,max_wait);$finish;
end
endmodule
