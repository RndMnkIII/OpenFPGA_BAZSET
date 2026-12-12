module tb;
reg clk=0,reset=1,begin_load=0,finish_load=0,valid=0;reg [7:0] data=0;
wire ready,fault,loading,dl,wr;wire [7:0] id,d1,d2,idx,dout;wire [24:0] addr;reg [7:0] bytes[0:19463];integer i;
n8080_ingress dut(clk,reset,begin_load,finish_load,valid,data,ready,fault,loading,id,d1,d2,dl,wr,idx,dout,addr);
task tick;begin #1 clk=1;#1 clk=0;end endtask
task load(input integer mode);begin
begin_load=1;tick;begin_load=0;
for(i=0;i<19464;i=i+1)begin data=bytes[i];if(mode==1&&i==123)data=data^1;if(mode==2&&i==0)data=255;valid=1;tick;end
valid=0;finish_load=1;tick;finish_load=0;tick;tick;
if(mode==0)begin if(!ready||fault)$fatal(1,"valid failed");end else if(ready||!fault)$fatal(1,"invalid accepted");
end endtask
initial begin
tick;reset=0;$readmemh("spacefev.hex",bytes);load(0);load(1);load(2);load(0);$display("PASS valid->corrupt CRC->unsupported selector->valid recovery");$finish;
end
endmodule
