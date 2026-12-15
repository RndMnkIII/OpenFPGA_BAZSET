// GP2 MAME current actual scanline IRQs into TWO independent 68k IPL buses.
// Support FC=111 interrupt acknowledge and VPA auto-vector (no synthetic DTACK).
// Private verification candidate; do not enable without authentic FX68K IACK.
module gp2_mame_dual_irq #(parameter BAD_MAIN_128_LEVEL=0,parameter BAD_IGNORE_MCU7=0)(
 input wire clk,reset,gp2_active,game_ready,ioctl_download,
 input wire line_start,input wire[8:0]line_y,
 input wire main_as_n,sub_as_n,
 input wire sub_mcu_irq7,
 output wire sub_mcu_iack7,
 input wire[2:0]main_fc,sub_fc,
 input wire[2:0]main_ack_level,sub_ack_level,
 output wire[2:0]main_ipl_n,sub_ipl_n,
 output wire main_vpa_n,sub_vpa_n,
 output wire[6:0]main_pending,sub_pending
);
reg[6:0]pm=0,ps=0;
reg miack_hold=0,siack_hold=0;
wire enabled=gp2_active&&game_ready&&!reset&&!ioctl_download;
wire[2:0]levelm=pm[6]?3'd6:pm[5]?3'd5:pm[4]?3'd4:pm[3]?3'd3:3'd0;
wire[2:0]levels=(sub_mcu_irq7&&!BAD_IGNORE_MCU7)?3'd7:ps[6]?3'd6:ps[5]?3'd5:ps[4]?3'd4:ps[3]?3'd3:3'd0;
assign main_ipl_n=enabled?~levelm:3'b111;
assign sub_ipl_n=enabled?~levels:3'b111;
wire m_iack=enabled&&!main_as_n&&main_fc==3'b111;
wire s_iack=enabled&&!sub_as_n&&sub_fc==3'b111;
wire m_ack_valid=(main_ack_level>=3 && main_ack_level<=6) && pm[main_ack_level];
wire s_ack_valid=(sub_ack_level==7) ? (sub_mcu_irq7&&!BAD_IGNORE_MCU7) : ((sub_ack_level>=3 && sub_ack_level<=6) && ps[sub_ack_level]);
assign sub_mcu_iack7=s_iack&&!siack_hold&&s_ack_valid&&sub_ack_level==3'd7;
assign main_vpa_n=!(m_iack&&(m_ack_valid||miack_hold));
assign sub_vpa_n=!(s_iack&&(s_ack_valid||siack_hold));
assign main_pending=pm;
assign sub_pending=ps;
reg[6:0]nm,ns;
always @*begin
 nm=pm;ns=ps;
 if(line_start&&enabled)begin
  case(line_y)
   9'd0:begin nm[6]=1;ns[3]=1;end
   9'd128:begin
    nm[3]=1;nm[BAD_MAIN_128_LEVEL?5:4]=1;ns[4]=1;
   end
   9'd240:begin nm[5]=1;ns[5]=1;end
   default:begin end
  endcase
 end
 if(m_iack&&!miack_hold&&m_ack_valid)nm[main_ack_level]=0;
 if(s_iack&&!siack_hold&&s_ack_valid&&sub_ack_level!=3'd7)ns[sub_ack_level]=0;
end
always @(posedge clk)begin
 if(!enabled)begin
  pm<=0;ps<=0;miack_hold<=0;siack_hold<=0;
 end else begin
  pm<=nm;ps<=ns;
  if(main_as_n)miack_hold<=0;
  else if(m_iack&&m_ack_valid)miack_hold<=1;
  if(sub_as_n)siack_hold<=0;
  else if(s_iack&&s_ack_valid)siack_hold<=1;
 end
end
endmodule
