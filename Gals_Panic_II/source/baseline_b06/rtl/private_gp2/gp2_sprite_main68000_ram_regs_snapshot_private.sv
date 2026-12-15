// U877 PRIVATE GP2 original 68000 CPU1 sprite RAM/registers.
// 0x302000..303fff = 4096 words / 1024 sprite records.
// 0x304000..30401f = 16 sprite control/XY offset words.
// Main CPU main_addr is FX68K aligned word address [23:1] (NOT MAME odd byte).
// Independent synchronous single read port for EXISTING KC002 parser.
// NOT full GP2 renderer/mixer, no production QIP/RBF modifications.
module gp2_sprite_main68000_ram_regs_snapshot_private #(
 parameter BAD_UDS_ACCEPT=0
)(
 input wire clk,reset,active,rom_loaded,ioctl_download,
 input wire[23:1] main_addr,
 input wire[23:0] main_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire[2:0]main_fc,input wire[15:0]main_wdata,
 output wire[15:0]main_rdata,output reg main_dtack_n,
 input wire[11:0]parser_addr,output wire[15:0]parser_data,
 input wire[11:0]snapshot_addr,output wire[15:0]snapshot_data,
 output wire[255:0]regs_flat
);
(* ramstyle="M10K" *) reg [7:0] ram_parser_hi[0:4095],ram_parser_lo[0:4095];
(* ramstyle="M10K" *) reg [7:0] ram_snap_hi[0:4095],ram_snap_lo[0:4095];
reg [7:0] parser_hi_q,parser_lo_q,snap_hi_q,snap_lo_q,cpu_hi_q,cpu_lo_q;
reg [15:0] cpu_rdata_hold=0;
reg served_ram_read=0;
assign parser_data={parser_hi_q,parser_lo_q};
assign snapshot_data={snap_hi_q,snap_lo_q};
assign main_rdata=served_ram_read?{cpu_hi_q,cpu_lo_q}:cpu_rdata_hold;
reg [15:0]regs[0:15];
reg served=0;
wire enabled=active&&rom_loaded&&!reset&&!ioctl_download;
wire ram_window=main_cs[2]&&main_addr>=23'h181000&&main_addr<=23'h181fff;
wire reg_window=main_cs[3]&&main_addr>=23'h182000&&main_addr<=23'h18200f;
wire mem_access=enabled&&!main_as_n&&(main_fc!=3'b111)&&
 (BAD_UDS_ACCEPT?!main_uds_n:(!main_uds_n||!main_lds_n))&&
 (ram_window||reg_window);
// The FX68K word bus is [23:1]. Slice actual declared bits 12:1;
// selecting [11:0] would include nonexistent bit0 and corrupt RAM indexing.
wire[11:0]ra=main_addr[12:1];
wire[3:0]rr=main_addr[4:1];
genvar k;
generate for(k=0;k<16;k=k+1)begin: reg_flat
 assign regs_flat[k*16+:16]=regs[k];
end endgenerate
integer i;
initial begin
 for(i=0;i<4096;i=i+1)begin ram_parser_hi[i]=0;ram_parser_lo[i]=0;ram_snap_hi[i]=0;ram_snap_lo[i]=0; end
 for(i=0;i<16;i=i+1)regs[i]=16'd0;
end
// Three independent synchronous read ports using two replicated
// byte-write-capable true dual-port physical RAM banks.
always @(posedge clk) begin
 parser_hi_q<=ram_parser_hi[parser_addr];
 parser_lo_q<=ram_parser_lo[parser_addr];
 snap_hi_q<=ram_snap_hi[snapshot_addr];
 snap_lo_q<=ram_snap_lo[snapshot_addr];
 if(mem_access&&!served && ram_window) begin
  if(main_rw_n)begin
   cpu_hi_q<=ram_parser_hi[ra]; cpu_lo_q<=ram_parser_lo[ra];
  end else begin
   if(!main_uds_n)begin
    ram_parser_hi[ra]<=main_wdata[15:8]; ram_snap_hi[ra]<=main_wdata[15:8];
   end
   if(!main_lds_n)begin
    ram_parser_lo[ra]<=main_wdata[7:0]; ram_snap_lo[ra]<=main_wdata[7:0];
   end
  end
 end
end
always @(posedge clk)begin
 if(!enabled)begin served<=0;served_ram_read<=0;main_dtack_n<=1;cpu_rdata_hold<=0;end
 else if(main_as_n)begin
  served<=0;main_dtack_n<=1;
  if(served_ram_read)cpu_rdata_hold<={cpu_hi_q,cpu_lo_q};
  served_ram_read<=0;
 end
 else if(mem_access&&!served)begin
  served<=1;main_dtack_n<=0;
  if(main_rw_n)begin
   if(ram_window)served_ram_read<=1;
   else if(reg_window)begin cpu_rdata_hold<=regs[rr];served_ram_read<=0;end
  end else if(reg_window)begin
   if(!main_uds_n)regs[rr][15:8]<=main_wdata[15:8];
   if(!main_lds_n)regs[rr][7:0]<=main_wdata[7:0];
  end
 end
end
endmodule
