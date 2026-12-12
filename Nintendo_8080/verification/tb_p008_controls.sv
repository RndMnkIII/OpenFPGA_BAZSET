module tb;
 reg clk=0; always #5 clk=~clk;
 reg reset=1; reg [15:0] p1=0,p2=0;
 wire [23:0] rgb;wire de,skip,hs,vs,ready,fault;wire signed [15:0] pcm;
 n8080_adapter dut(.clk(clk),.reset(reset),.run_enable(1'b0),.begin_load(1'b0),.finish_load(1'b0),.byte_valid(1'b0),.byte_data(8'd0),.pause(1'b0),.p1(p1),.p2(p2),.ready(ready),.fault(fault),.video_rgb(rgb),.video_de(de),.video_skip(skip),.video_hs(hs),.video_vs(vs),.audio(pcm));
 reg [7:0] profile;
 integer n,k,t=0;
 initial begin
  force dut.profile=profile; 
  for(n=0;n<5;n=n+1)begin
   case(n) 0:profile=0;1:profile=1;2:profile=4;3:profile=7;4:profile=10;endcase
   for(k=0;k<16;k=k+1)begin
    p1=1<<k;p2=0;#20;
    if(profile==0)begin
     if(dut.in2[7] !== (k==14) || dut.in2[2] !== (k==15) || dut.in2[3] !== (k==8) || dut.in2[0] !== (k==4))$fatal(1,"Sheriff key %d",k);
    end else if(profile==10)begin
     if(dut.family_in2 !== ((k==14)?8'h80:(k==15)?8'h04:(k==8)?8'h08:0))$fatal(1,"Heli start %d",k);
     if(dut.family_in0 !== ((k==4)?8'h10:(k==3)?8'h01:(k==2)?8'h02:(k==0)?8'h04:(k==1)?8'h08:0))$fatal(1,"Heli motion %d",k);
    end else begin
     if(dut.family_in0 !== ((k==14)?8'h80:(k==15)?8'h08:(k==8)?8'h10:((k==4)||(profile==7&&k==0))?8'h01:(k==3)?8'h04:(k==2)?8'h02:0))$fatal(1,"Space profile %d key %d",profile,k);
     if(dut.family_in1 !== ((k==5)?8'h08:(k==6)?8'h10:(k==7)?8'h20:0))$fatal(1,"Space game selection key %d",k);
    end
    t=t+1;
   end
   p1=0;p2=16'h4000;#20;if(profile==0?dut.in2[7]!==1'b1:profile==10?dut.family_in2[7]!==1'b1:dut.family_in0[7]!==1'b1)$fatal;
   p2=16'h8000;#20;if(profile==0?dut.in2[3]!==1'b1:profile==10?dut.family_in2[3]!==1'b1:dut.family_in0[4]!==1'b1)$fatal;
   t=t+2;
  end
  $display("PASS %d individual actual APF key/profile tests plus P2 credit/start",t);$finish;
 end
endmodule
