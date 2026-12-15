// MAME galpani2_mem2 CPU2 0x780001 LOW byte NMI2 trigger register.
// A write of 1 after a 0 triggers queued MCU jobs, held high does not repeat.
// This peripheral generates correct CPU2 DTACK only on valid 68k access.
module gp2_mame_sub_nmi2_write #(parameter BAD_UDS_ACCEPT=0)(
 input wire clk,reset,active,rom_loaded,ioctl_download,
 input wire [6:0]sub_cs,
 input wire sub_as_n,sub_rw_n,sub_uds_n,sub_lds_n,
 input wire[2:0]sub_fc,input wire[15:0]sub_data_out,
 output reg sub_dtack_n,output reg trigger_write,
 output reg[7:0]trigger_data
);
wire enabled=active&&rom_loaded&&!reset&&!ioctl_download;
wire valid_write=enabled&&sub_cs[3]&&!sub_as_n&&!sub_rw_n&&
 (BAD_UDS_ACCEPT?!sub_uds_n:!sub_lds_n)&&
 (sub_fc==3'b001||sub_fc==3'b101);
reg done_cycle=0;
always @(posedge clk)begin
 trigger_write<=0;
 if(!enabled)begin sub_dtack_n<=1;done_cycle<=0;trigger_data<=0;end
 else if(sub_as_n)begin sub_dtack_n<=1;done_cycle<=0;end
 else if(valid_write&&!done_cycle)begin
  sub_dtack_n<=0;done_cycle<=1;trigger_write<=1;
  trigger_data<=sub_data_out[7:0];
 end
end
endmodule
