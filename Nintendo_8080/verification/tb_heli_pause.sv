module tb;
reg clk=0,reset=1,pause=0;reg [8:0] h=0;reg [7:0] v=240;wire [23:0] rgb;
n8080_heli_video dut(clk,reset,pause,1'b1,h,v,1'b0,1'b0,1'b0,3'd0,rgb);
task tick;begin #1 clk=1;#1 clk=0;end endtask
task oneframe(output reg [63:0] hash);integer x,y;begin hash=64'h123456789abcdef0;for(y=0;y<256;y=y+1)for(x=0;x<320;x=x+1)begin h=x;v=y;tick;if(x<256&&y>=16&&y<240)hash=(hash^rgb)*64'd1099511628211;end end endtask
reg [63:0] a,b,c,d,e;
integer x,y;
initial begin
tick;reset=0;for(y=240;y<256;y=y+1)for(x=0;x<320;x=x+1)begin h=x;v=y;tick;end
oneframe(a);oneframe(a);oneframe(b);
pause=1;oneframe(c);oneframe(d);if(c!==d)$fatal(1,"paused scanout changed %h %h",c,d);
pause=0;oneframe(e);oneframe(a);if(a===e)$fatal(1,"resume did not progress");
$display("PASS Heli background stable at pause %h and progresses on resume %h",c,a);$finish;
end
endmodule
