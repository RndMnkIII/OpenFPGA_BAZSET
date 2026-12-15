// BAZSET independent address decoder for the Meathax Ikki hardware port.
// Hardware maps checked against MAME 0.289 markham.cpp (Uki, BSD-3-Clause)
// and ikki.cpp. No Rodimus source used.
module family_decode(input [1:0] profile,input sub,input [15:0] addr,output reg [2:0] bank,output reg [3:0] io_offset);
 localparam NONE=0,ROM=1,WORK=2,SHARED=3,VRAM=4,SPRITE=5,IO=6;
 always @* begin
 bank=NONE;io_offset=addr[3:0];
 if(!sub)begin
 if(addr<(profile==1?16'h6000:16'ha000))bank=ROM;
 else if(addr>=16'hc000&&addr<16'hc800)bank=WORK;
 else if(addr>=16'hc800&&addr<16'hd000)bank=profile==1?SPRITE:SHARED;
 else if(addr>=16'hd000&&addr<16'hd800)bank=VRAM;
 else if(profile==1&&addr>=16'hd800&&addr<16'he000)bank=SHARED;
 else if((profile==0||profile==1)&&addr[15:4]==12'he00)bank=IO;
 else if(profile>=2&&addr[15:4]==12'hd80)bank=IO;
 end else begin
 if(addr<(profile==0?16'h2000:16'h6000))bank=ROM;
 else if(profile==1&&addr>=16'h8000&&addr<16'h8800)bank=SHARED;
 else if(profile==1&&addr>=16'hc000&&addr<=16'hc003)bank=IO;
 else if(profile!=1&&addr>=16'hc000&&addr<16'hc800)bank=SPRITE;
 else if(profile!=1&&addr>=16'hc800&&addr<16'hd000)bank=SHARED;
 else if(profile!=1&&(addr==16'hd801||addr==16'hd802))bank=IO;
 end
 end
endmodule
