// Original MAME galpani2_mcu_init_w at MAIN 68000 0x640001, byte only.
// 68k AS and LOW-byte LDS required; DTACK one event per AS until release.
// Reset/loader/profile/interrupt FC7 must block peripheral.
module gp2_mame_main_mcu_init_mmio_m825 #(parameter BAD_USE_UDS=0)(
 input wire clk,reset,active,game_ready,ioctl_download,
 input wire[23:0]main_cs,
 input wire mcu_copy_done, // actual 3 MAIN P0 ACK reads + 3 SUB P0 ACK writes complete
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire[2:0]main_fc,
 output reg main_dtack_n,output reg init_strobe
);
reg served=0;
wire valid=active&&game_ready&&!reset&&!ioctl_download&&
 main_cs[14]&&!main_as_n&&!main_rw_n&&
 (BAD_USE_UDS?!main_uds_n:!main_lds_n)&&main_fc!=3'b111;
always @(posedge clk)begin
 init_strobe<=0;
 if(reset||!active||!game_ready||ioctl_download)begin
   main_dtack_n<=1;served<=0;
 end else if(main_as_n)begin
   main_dtack_n<=1;served<=0;
 end else if(valid&&!served)begin
   // Only request original MCU INIT once per actual CPU1 write AS.
   // MAME's init_w() copies all six bytes before its MMIO write returns.
   init_strobe<=1;served<=1;main_dtack_n<=1;
 end else if(valid&&served&&mcu_copy_done)begin
   // ONLY real physical P0 accepted MAIN reads and SUB writes can
   // release the original 68000. Prevent CPU erasing the source
   // at 0x100010 before the 6-byte INIT source copy completes.
   main_dtack_n<=0;
 end
end
endmodule
