module tb_packed_mem;
reg clk=0;always #5 clk=~clk;
reg cen=0,cwe=0,men=0,mwe=0;
reg [1:0] be=0;reg [14:0] ca=0;reg [15:0] cd=0,ma=0;reg [7:0] md=0;
wire [15:0] orig_cpu,pack_cpu;
wire [7:0] orig_mcu,pack_mcu;
kaneko_mcuram a(.clk(clk),.cpu_en(cen),.cpu_we(cwe),.cpu_be(be),.cpu_addr(ca),.cpu_din(cd),.cpu_dout(orig_cpu),.mcu_en(men),.mcu_we(mwe),.mcu_addr(ma),.mcu_din(md),.mcu_dout(orig_mcu));
kaneko_mcuram_packed_round2 b(.clk(clk),.cpu_en(cen),.cpu_we(cwe),.cpu_be(be),.cpu_addr(ca),.cpu_din(cd),.cpu_dout(pack_cpu),.mcu_en(men),.mcu_we(mwe),.mcu_addr(ma),.mcu_din(md),.mcu_dout(pack_mcu));
reg pw=0;reg [14:0] pa=0,pb=0;reg [7:0] pd=0;
wire [7:0] par,pbr,pan,pbn;
kaneko_dp8 #(.AW(15),.N(32768)) p0(.clk(clk),.a_addr(pa),.a_din(pd),.a_we(pw),.a_q(par),.b_addr(pb),.b_q(pbr));
bw_palette_lane_packed p1(.clk(clk),.a_addr(pa),.a_din(pd),.a_we(pw),.a_q(pan),.b_addr(pb),.b_q(pbn));
integer check_count=0;
initial begin
for(integer i=0;i<32768;i++)begin
 @(negedge clk);cen=1;cwe=1;be=3;ca=15'(i);cd=16'(i*37+16'h2345);pw=1;pa=15'(i);pd=8'(i^(i>>7));
end
@(negedge clk);pw=0;
for(integer i=0;i<65536;i++)begin
 cen=1;cwe=1;be=(i&1)?2'b01:2'b10;ca=15'(((i>>1)+8192)%32768);cd=16'(i*13+16'h1234);
 men=1;mwe=1;ma=16'(i);md=8'(i^(i>>8)^8'hbb);
 @(negedge clk);
end
cwe=0;mwe=0;
for(integer i=0;i<65536;i++)begin
 ca=15'((i*7919)%32768);ma=16'((i*7919)%65536);pa=15'((i*87)%32768);pb=15'((i*7)%32768);
 @(posedge clk);#1;
 if(orig_cpu!==pack_cpu || orig_mcu!==pack_mcu || par!==pan || pbr!==pbn)$fatal(1,"mismatch %d",i);
 if($isunknown(orig_cpu)||$isunknown(orig_mcu)||$isunknown(par)||$isunknown(pbr))$fatal(1,"unknown data");
 check_count+=4;
 @(negedge clk);
end
$display("PASS_PACKED_MEM_AB compared=%0d",check_count);$finish;
end
endmodule
