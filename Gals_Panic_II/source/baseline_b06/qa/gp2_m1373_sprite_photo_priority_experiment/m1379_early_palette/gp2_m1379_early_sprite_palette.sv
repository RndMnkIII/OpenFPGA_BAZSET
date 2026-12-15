// SPDX-License-Identifier: GPL-3.0-only
// U885 PRIVATE GP2 MAME CPU1 palette 0x388000..0x38ffff, xGRB_555.
// Verified against mamedev/mame galpani2.cpp and galpani2_v.cpp.
// 16K words, one CPU 68000 bus owner, one synchronous KC002 pixel read.
// IMPORTANT: NOT integrated into fulltop; original U855 port0 still owns
// main_cs[5] and MUST be excluded before any future BRAM promotion.
// Does not claim original ROM sprite RGB or MiSTer frame parity.
module gp2_m1379_early_sprite_palette #(
 parameter BAD_GRB_SWAP=0
)(
 input wire clk,reset,active,rom_loaded,ioctl_download,
 input wire [23:1] main_addr,
 input wire [23:0] main_cs,
 input wire main_as_n,main_rw_n,main_uds_n,main_lds_n,
 input wire [2:0] main_fc,
 input wire [15:0] main_wdata,
 output wire [15:0] main_rdata,
 output reg main_dtack_n,
 input wire [13:0] spr_pixel,
 input wire [1:0] spr_priority,
 input wire spr_valid,video_de,
 output wire [23:0] raw_rgb,
 output wire raw_valid,
 output wire [1:0] raw_class,
 output wire raw_de
);
reg served=0, served_read=0;
reg [15:0] main_rdata_hold=0;
wire [7:0] cpu_hi_q,cpu_lo_q,pixel_hi_q,pixel_lo_q;
assign main_rdata = served_read ? {cpu_hi_q,cpu_lo_q} : main_rdata_hold;
initial main_dtack_n=1;
wire enabled=active&&rom_loaded&&!reset&&!ioctl_download;
wire cs=main_cs[5]&&(main_addr>=23'h1c4000)&&(main_addr<=23'h1c7fff);
wire access=enabled&&!main_as_n&&(main_fc!=3'b111)&&
 (!main_uds_n||!main_lds_n)&&cs;
wire [13:0] cpu_index=main_addr[14:1];
wire [15:0] pal_pixel_q={pixel_hi_q,pixel_lo_q};
reg [13:0] spr_pixel_q;
reg spr_valid_q,de_q;
reg[1:0] spr_priority_q;

function automatic [23:0] grb_to_rgb(input [15:0] v);
 reg [4:0] r,g,b;
 begin
  r=BAD_GRB_SWAP?v[14:10]:v[9:5];
  g=BAD_GRB_SWAP?v[9:5]:v[14:10];
  b=v[4:0];
  grb_to_rgb={{r,r[4:2]},{g,g[4:2]},{b,b[4:2]}};
 end
endfunction
// Two explicit synchronous read ports for Cyclone V memory inference:
// Port A: CPU (read OR byte-enabled write), Port B: raster palette read.
// Explicit true dual-port M10K avoids replicated inferred RAMs.
wire cpu_read=access&&!served&&main_rw_n;
wire cpu_write=access&&!served&&!main_rw_n;
genvar lane;
generate for(lane=0;lane<2;lane=lane+1)begin:physical_palette
 wire [7:0] cq,pq;
 wire we=cpu_write&&(lane==0?!main_lds_n:!main_uds_n);
 altsyncram ram(
 .clock0(clk),.address_a(cpu_index),.data_a(main_wdata[lane*8+:8]),
 .wren_a(we),.rden_a(cpu_read),.q_a(cq),
 .address_b(spr_pixel),.data_b(8'd0),.wren_b(1'b0),.rden_b(1'b1),.q_b(pq),
 .byteena_a(1'b1),.byteena_b(1'b1),.aclr0(1'b0),.aclr1(1'b0),
 .addressstall_a(1'b0),.addressstall_b(1'b0),
 .clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),.eccstatus());
 defparam ram.numwords_a=16384,ram.widthad_a=14,ram.width_a=8,
 ram.numwords_b=16384,ram.widthad_b=14,ram.width_b=8,
 ram.operation_mode="BIDIR_DUAL_PORT",ram.intended_device_family="Cyclone V",
 ram.lpm_type="altsyncram",ram.ram_block_type="M10K",
 ram.address_reg_b="CLOCK0",ram.indata_reg_b="CLOCK0",ram.wrcontrol_wraddress_reg_b="CLOCK0",
 ram.rdcontrol_reg_b="CLOCK0",ram.outdata_reg_a="UNREGISTERED",ram.outdata_reg_b="UNREGISTERED",
 ram.power_up_uninitialized="FALSE",ram.read_during_write_mode_mixed_ports="OLD_DATA",
 ram.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",ram.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ";
 if(lane==0)begin assign cpu_lo_q=cq;assign pixel_lo_q=pq;end
 else begin assign cpu_hi_q=cq;assign pixel_hi_q=pq;end
end endgenerate
always @(posedge clk) begin
 // CPU/graphics outputs keep same synchronous response edge.

 spr_pixel_q<=spr_pixel;
 spr_priority_q<=spr_priority;


 spr_valid_q<=spr_valid;


 de_q<=video_de;
 if(!enabled)begin served<=0;served_read<=0;main_dtack_n<=1;main_rdata_hold<=0;end
 else if(main_as_n)begin
  served<=0;main_dtack_n<=1;
  if(served_read)main_rdata_hold<={cpu_hi_q,cpu_lo_q};
  served_read<=0;
 end
 else if(access&&!served)begin
  served<=1;main_dtack_n<=0;
  if(main_rw_n)served_read<=1;
 end
end
// First edge of palette read; consumed by the next compositor edge.
assign raw_valid=enabled&&de_q&&spr_valid_q&&(spr_pixel_q!=0);
assign raw_rgb=raw_valid?grb_to_rgb(pal_pixel_q):24'd0;
assign raw_class=spr_priority_q;
assign raw_de=enabled&&de_q;
endmodule
