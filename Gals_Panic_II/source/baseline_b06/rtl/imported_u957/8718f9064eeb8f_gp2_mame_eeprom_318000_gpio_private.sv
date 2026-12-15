// GP2 actual MAME eeprom_r/w at 0x318000..01
// ROM/program CPU1 68000: data bit1 DI, bit2 CLK, bit3 CS; DO read bit0.
// MAME 16bit latch COMBINE_DATA on writes. Only LOW byte drives serial.
module gp2_mame_eeprom_gpio_318000 #(parameter BAD_INVERT_DO=0)(
 input wire clk,reset,gp_active,rom_loaded,ioctl_download,
 input wire[23:0]main_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire[2:0]main_fc,input wire[15:0]main_wdata,
 input wire eeprom_do,
 output wire eeprom_cs,eeprom_sk,eeprom_di,
 output reg main_dtack_n,output reg[15:0]main_read_data,
 output reg[15:0]eeprom_latch
);
reg served=0;
reg served_rw=1; // Read/write phase for continuous-AS 68000 RMW cycles
wire enabled=gp_active&&rom_loaded&&!reset&&!ioctl_download;
wire transaction=enabled&&main_cs[13]&&!main_as_n&&main_fc!=3'b111&&
 (!main_uds_n||!main_lds_n);
assign eeprom_cs=eeprom_latch[3];
assign eeprom_sk=eeprom_latch[2];
assign eeprom_di=eeprom_latch[1];
always @(posedge clk)begin
 if(!enabled)begin
  served<=0;main_dtack_n<=1;eeprom_latch<=0;main_read_data<=0;
 end else if(main_as_n || (main_uds_n && main_lds_n) ||
        (served && (main_rw_n != served_rw)))begin
  served<=0;main_dtack_n<=1;
 end
 else if(transaction&&!served)begin
  served<=1;served_rw<=main_rw_n;main_dtack_n<=0;
  if(main_rw_n)begin
   main_read_data<={eeprom_latch[15:1],BAD_INVERT_DO?!eeprom_do:eeprom_do};
  end else begin
   if(!main_uds_n)eeprom_latch[15:8]<=main_wdata[15:8];
   if(!main_lds_n)eeprom_latch[7:0]<=main_wdata[7:0];
  end
 end
end
endmodule
