module tb_scroll_visible;
reg clk=0; always #5 clk=~clk;
reg [14:0] cpu_addr=0; reg [15:0] cpu_din=0;
reg c0=0,c1=0,uds=0,lds=0;
reg [10:0] s0=0,s1=0,s2=0,s3=0;
wire [15:0] rc0,rc1,nc0,nc1;
wire [15:0] rq0,rq1,rq2,rq3,nq0,nq1,nq2,nq3;
vmem_reference old(.clk(clk),.cpu_addr(cpu_addr),.cpu_din(cpu_din),.we_vram0(c0),.we_vram1(c1),.we_spr(1'b0),.we_pal(1'b0),.uds(uds),.lds(lds),.q_vram0(rc0),.q_vram1(rc1),
 .c0_t0_addr(10'b0),.c0_t1_addr(10'b0),.c1_t0_addr(10'b0),.c1_t1_addr(10'b0),.c0_s0_addr(s0),.c0_s1_addr(s1),.c1_s0_addr(s2),.c1_s1_addr(s3),.c0_s0_q(rq0),.c0_s1_q(rq1),.c1_s0_q(rq2),.c1_s1_q(rq3),.spr_addr(12'b0),.pal_addr(15'b0));
kaneko_bonk_vmem4 newmem(.clk(clk),.cpu_addr(cpu_addr),.cpu_din(cpu_din),.we_vram0(c0),.we_vram1(c1),.we_spr(1'b0),.we_pal(1'b0),.uds(uds),.lds(lds),.q_vram0(nc0),.q_vram1(nc1),
 .c0_t0_addr(10'b0),.c0_t1_addr(10'b0),.c1_t0_addr(10'b0),.c1_t1_addr(10'b0),.c0_s0_addr(s0),.c0_s1_addr(s1),.c1_s0_addr(s2),.c1_s1_addr(s3),.c0_s0_q(nq0),.c0_s1_q(nq1),.c1_s0_q(nq2),.c1_s1_q(nq3),.spr_addr(12'b0),.pal_addr(15'b0));
integer writes=0,reads=0;
task writeword(input integer ch,pg,idx,input [15:0] val,input [1:0] be);
begin @(negedge clk); c0=(ch==0);c1=(ch==1);cpu_addr=15'(4096+pg*2048+idx);cpu_din=val;{uds,lds}=be; @(posedge clk);#1;writes++;end endtask
initial begin
for(integer c=0;c<2;c++)for(integer p=0;p<2;p++)for(integer i=0;i<512;i++)begin
 writeword(c,p,i,16'(i*19+c*1607+p*2309),3);
 writeword(c,p,i,16'(i*13+c*101+p*53),i%2?2'b01:2'b10);
end
// The compact memory ignores writes to upper scroll pages even if its CPU select were asserted.
for(integer c=0;c<2;c++)for(integer p=0;p<2;p++)for(integer i=512;i<2048;i++)writeword(c,p,i,16'hdead,3);
@(negedge clk);c0=0;c1=0;uds=0;lds=0;
for(integer i=0;i<512;i++)begin
 s0=11'(i);s1=11'((i*3)%512);s2=11'(511-i);s3=11'((i*5)%512);
 @(posedge clk);#1;
 if({nq0,nq1,nq2,nq3}!=={rq0,rq1,rq2,rq3} || $isunknown({nq0,nq1,nq2,nq3}))$fatal(1,"video mismatch %d",i);
 reads+=4;
 @(negedge clk);
end
for(integer p=0;p<2;p++)for(integer i=0;i<512;i++)begin
 cpu_addr=15'(4096+p*2048+i);
 @(posedge clk);#1;
 if({nc0,nc1}!=={rc0,rc1} || $isunknown({nc0,nc1}))$fatal(1,"cpu mismatch %d %d",p,i);
 reads+=2;
 @(negedge clk);
end
$display("PASS_SCROLL_VISIBLE_AB writes=%0d compared_words=%0d",writes,reads);$finish;
end
endmodule
