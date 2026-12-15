// U872 PRIVATE main 68000 MAME 0x680001 LOW-byte NMI1 register.
// GP2 original decode main_cs[15] = 0x680000 word.
// Do not acknowledge UDS-only, CPU7 IACK, loader, inactive game or read.
// Correct 68000 DTACK remains asserted until AS release.
module gp2_mame_main_nmi1_write #(
 parameter BAD_UDS_ACCEPT=0
)(
 input wire clk,reset,active,rom_loaded,ioctl_download,
 input wire[23:0]main_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire[2:0]main_fc,input wire[15:0]main_data_out,
 output reg main_dtack_n,output reg trigger_write,
 output reg[7:0]trigger_data
);
wire enabled=active&&rom_loaded&&!reset&&!ioctl_download;
wire valid_write=enabled&&main_cs[15]&&!main_as_n&&!main_rw_n&&
 (BAD_UDS_ACCEPT?!main_uds_n:!main_lds_n)&&main_fc!=3'b111;
reg done_cycle=0;
always @(posedge clk)begin
 trigger_write<=0;
 if(!enabled)begin
  main_dtack_n<=1;done_cycle<=0;trigger_data<=0;
 end else if(main_as_n)begin
  main_dtack_n<=1;done_cycle<=0;
 end else if(valid_write&&!done_cycle)begin
  main_dtack_n<=0;done_cycle<=1;trigger_write<=1;
  trigger_data<=main_data_out[7:0];
 end
end
endmodule
