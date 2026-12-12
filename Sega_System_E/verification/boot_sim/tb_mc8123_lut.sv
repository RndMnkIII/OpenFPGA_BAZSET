module tb;
 reg clk=0,m1;reg [15:0] a=0;reg [7:0] prog_d,key_d;wire [7:0] d;wire [12:0] key_a;
 integer f,m,k,v;
 MC8123_rom_decrypt dut(.clk(clk),.m1(m1),.a(a),.d(d),.prog_d(prog_d),.key_a(key_a),.key_d(key_d));
 initial begin
  f=$fopen("mc8123_lut.bin","wb");
  for(m=0;m<2;m=m+1)for(k=0;k<256;k=k+1)for(v=0;v<256;v=v+1)begin
   m1=m;key_d=k;prog_d=v;#2;clk=1;#2;
   if(^d===1'bx)$fatal(1,"Unknown decrypted byte");
   $fwrite(f,"%c",d);clk=0;#1;
  end
  $fclose(f);$display("PASS 131072 decrypt LUT combinations from original Verilog");$finish;
 end
endmodule
