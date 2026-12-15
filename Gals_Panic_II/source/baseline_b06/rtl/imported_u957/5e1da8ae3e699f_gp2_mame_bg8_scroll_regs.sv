// U756 actual MAME map 0x480000 BG8 x0, 0x440000 y0,
// 0x580000 BG8 x1, 0x540000 BG8 y1.
// Private 68000 internal peripheral RAM register file, not GP2 full CPU bus.
module gp2_mame_bg8_scroll_regs #(
 parameter BAD_SWAP_0_XY=0
)(
 input wire clk48,reset,active,game_ready,ioctl_download,
 input wire[23:1]main_addr,
 input wire[23:0]main_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire[2:0]main_fc,
 input wire[15:0]main_wdata,
 output reg[15:0]main_rdata,
 output reg main_dtack_n,
 output reg[15:0]scrollx0,scrolly0,scrollx1,scrolly1
);
wire enabled=active&&game_ready&&!reset&&!ioctl_download;
wire any_cs=main_cs[7]||main_cs[8]||main_cs[10]||main_cs[11];
wire cycle=enabled&&!main_as_n&&main_fc!=3'b111&&
 (!main_uds_n||!main_lds_n)&&any_cs;
reg served=0;
reg[15:0]current;
always @*begin
 if(BAD_SWAP_0_XY)begin
  if(main_cs[7])current=scrolly0;
  else if(main_cs[8])current=scrollx0;
  else if(main_cs[10])current=scrollx1;
  else current=scrolly1;
 end else begin
  if(main_cs[7])current=scrollx0;
  else if(main_cs[8])current=scrolly0;
  else if(main_cs[10])current=scrollx1;
  else current=scrolly1;
 end
end
reg[15:0]newval;
always @*begin
 newval=current;
 if(!main_uds_n)newval[15:8]=main_wdata[15:8];
 if(!main_lds_n)newval[7:0]=main_wdata[7:0];
end
always @(posedge clk48)begin
 if(!enabled)begin
  scrollx0<=0;scrolly0<=0;scrollx1<=0;scrolly1<=0;
  served<=0;main_dtack_n<=1;main_rdata<=0;
 end else if(main_as_n)begin served<=0;main_dtack_n<=1;end
 else if(cycle&&!served)begin
  served<=1;main_dtack_n<=0;main_rdata<=current;
  if(!main_rw_n)begin
   if(BAD_SWAP_0_XY)begin
    if(main_cs[7])scrolly0<=newval;
    else if(main_cs[8])scrollx0<=newval;
    else if(main_cs[10])scrollx1<=newval;
    else if(main_cs[11])scrolly1<=newval;
   end else begin
    if(main_cs[7])scrollx0<=newval;
    else if(main_cs[8])scrolly0<=newval;
    else if(main_cs[10])scrollx1<=newval;
    else if(main_cs[11])scrolly1<=newval;
   end
  end
 end
end
endmodule
