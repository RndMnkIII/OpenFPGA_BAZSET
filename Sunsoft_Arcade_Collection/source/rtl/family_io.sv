// BAZSET family endpoint decoder, based solely on the BSD MAME maps.
// The CPU chip-select layer identifies the coarse bank; this layer is exact.
module family_io(input [1:0] profile,input sub,input [15:0] addr,
 output reg [3:0] read_sel,write_sel);
 // read: 0 unmapped, 1 DSW1,2 DSW2,3 SYSTEM,4 P1,5 P2,6 IRQ,7 BUSACK,8 MCU
 // write: 0 unmapped,1 screen,2 coin,3 scroll0,4 scroll1,5 MCU packet,6 MCU reset,7 SN1,8 SN2
 always @* begin
 read_sel=0;write_sel=0;
 if(sub)begin
  if(profile==1)begin
   if(addr==16'hc000)write_sel=7;
   if(addr==16'hc001)write_sel=8;
  end else begin
   if(addr==16'hd801)write_sel=7;
   if(addr==16'hd802)write_sel=8;
  end
 end else if(profile==1)begin
  case(addr)
  16'he000:read_sel=2;16'he001:read_sel=1;16'he002:read_sel=4;16'he003:read_sel=5;
  16'he004:read_sel=7;16'he005:read_sel=3;
  16'he008:write_sel=2;16'he00c:write_sel=3;16'he00d:write_sel=4;16'he00e:write_sel=1;
  default:;
  endcase
 end else if(profile==0)begin
  case(addr)
  16'he000:read_sel=6;16'he001:read_sel=1;16'he002:read_sel=2;16'he003:read_sel=3;16'he004:read_sel=4;16'he005:read_sel=5;
  16'he008:write_sel=1;16'he009:write_sel=2;16'he00a:write_sel=3;16'he00b:write_sel=4;
  default:;
  endcase
 end else begin
  case(addr)
  16'hd800:read_sel=6;16'hd801:read_sel=1;16'hd802:read_sel=2;16'hd803:read_sel=3;16'hd804:read_sel=4;16'hd805:read_sel=5;
  16'hd806:if(profile==3)read_sel=8;
  16'hd808:write_sel=1;16'hd809:write_sel=2;16'hd80a:write_sel=3;16'hd80b:write_sel=4;
  16'hd80d:if(profile==3)write_sel=5;16'hd80c:if(profile==3)write_sel=6;
  default:;
  endcase
 end
 end
endmodule
