`timescale 1ns/1ps
// GP2 original MAME main CPU1 sound ports c00001/c40001, LOW byte.
// New shared actual dual OKIM6295; read data as {FF,status}, write gated once
// per full bus transaction, ACK all mapped byte reads/writes fail-closed otherwise.
module gp2_mame_oki_sound_mmio_u1064(
 input wire clk,reset,active,rom_loaded,ioctl_download,
 input wire [23:0] main_cs,
 input wire main_as_n,main_rw_n,main_lds_n,
 input wire [2:0] main_fc,
 input wire [15:0] main_wdata,
 input wire [7:0] status0,status1,
 output reg dtack_n,output reg wr0,wr1,
 output wire [15:0] read_data
);
 wire ok0=main_cs[17],ok1=main_cs[18];
 wire txn=active&&rom_loaded&&!ioctl_download&&!reset &&
   !main_as_n&&!main_lds_n&&main_fc!=3'b111&&(ok0||ok1);
 reg seen=0;
 assign read_data={8'hff,ok0?status0:status1};
 always @(posedge clk)begin
  if(reset||!active||!rom_loaded||ioctl_download)begin
   seen<=0;dtack_n<=1;wr0<=0;wr1<=0;
  end else begin
   wr0<=0;wr1<=0;
   if(main_as_n)begin seen<=0;dtack_n<=1;end
   else if(txn&&!seen)begin
    seen<=1;dtack_n<=0;
    if(!main_rw_n)begin wr0<=ok0;wr1<=ok1;end
   end
  end
 end
endmodule
