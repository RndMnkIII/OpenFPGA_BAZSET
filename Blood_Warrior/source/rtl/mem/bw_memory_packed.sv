// SPDX-License-Identifier: GPL-3.0-or-later
// Blood Warrior Pocket memory Round 2 experiment. No production selection.
`timescale 1ns/1ps
`default_nettype none

// One physical TDP bank: width/depth are a documented native M10K shape.
// The timing/modes are intentionally identical to donor palette / MCU RAM.
// Both ports may write; a_en,b_en retain donor read enables.
module bw_packed_native_bank #(parameter integer W=5,AW=11, parameter MIXED_RDW="DONT_CARE")(
 input wire clk,input wire a_en,input wire [AW-1:0] a_addr,input wire [W-1:0] a_din,
 input wire a_we,output wire [W-1:0] a_q,
 input wire b_en,input wire [AW-1:0] b_addr,input wire [W-1:0] b_din,
 input wire b_we,output wire [W-1:0] b_q
);
`ifndef VERILATOR
 altsyncram ram(
  .clock0(clk),.clock1(clk),
  .address_a(a_addr),.data_a(a_din),.wren_a(a_we),.rden_a(a_en),.q_a(a_q),
  .address_b(b_addr),.data_b(b_din),.wren_b(b_we),.rden_b(b_en),.q_b(b_q),
  .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
  .byteena_a(1'b1),.byteena_b(1'b1),.clocken0(1'b1),.clocken1(1'b1),
  .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
 );
 defparam ram.numwords_a=(1<<AW),ram.widthad_a=AW,ram.width_a=W,
  ram.numwords_b=(1<<AW),ram.widthad_b=AW,ram.width_b=W,
  ram.intended_device_family="Cyclone V",ram.lpm_type="altsyncram",
  ram.ram_block_type="M10K",ram.operation_mode="BIDIR_DUAL_PORT",
  ram.outdata_reg_a="CLOCK0",ram.outdata_reg_b="UNREGISTERED",
  ram.power_up_uninitialized="TRUE",
  ram.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
  ram.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
  ram.read_during_write_mode_mixed_ports=MIXED_RDW,
  ram.width_byteena_a=1,ram.width_byteena_b=1;
`else
 reg [W-1:0] mem[0:(1<<AW)-1];reg [W-1:0] aq,bq;
 always @(posedge clk) if(a_en)begin aq<=mem[a_addr];if(a_we)mem[a_addr]<=a_din;end
 always @(posedge clk) if(b_en)begin bq<=mem[b_addr];if(b_we)mem[b_addr]<=b_din;end
 assign a_q=aq;assign b_q=bq;
`endif
endmodule

module bw_packed_group #(parameter integer W=5,AW=11,FULL_AW=15, parameter MIXED_RDW="DONT_CARE")(
 input wire clk,input wire a_en,input wire [FULL_AW-1:0] a_addr,input wire [W-1:0] a_din,
 input wire a_we,output wire [W-1:0] a_q,
 input wire b_en,input wire [FULL_AW-1:0] b_addr,input wire [W-1:0] b_din,
 input wire b_we,output wire [W-1:0] b_q
);
 localparam integer BANK_BITS=FULL_AW-AW,N=1<<BANK_BITS;
 wire [W-1:0] aq[0:N-1],bq[0:N-1];
 reg [BANK_BITS-1:0] a_sel0,a_sel1,b_sel0;
 always @(posedge clk) begin
  if(a_en)a_sel0<=a_addr[FULL_AW-1:AW];a_sel1<=a_sel0;
  if(b_en)b_sel0<=b_addr[FULL_AW-1:AW];
 end
 genvar i;
 generate for(i=0;i<N;i=i+1)begin:g
  bw_packed_native_bank #(.W(W),.AW(AW),.MIXED_RDW(MIXED_RDW)) u(.clk(clk),.a_en(a_en),
   .a_addr(a_addr[AW-1:0]),.a_din(a_din),.a_we(a_we&&(a_addr[FULL_AW-1:AW]==BANK_BITS'(i))),
   .a_q(aq[i]),.b_en(b_en),.b_addr(b_addr[AW-1:0]),.b_din(b_din),
   .b_we(b_we&&(b_addr[FULL_AW-1:AW]==BANK_BITS'(i))),.b_q(bq[i]));
 end endgenerate
 `ifndef VERILATOR
 // A has registered input and output in donor primitive. B input only.
 assign a_q=aq[a_sel1];
 `else
 // Donor's behavioral RAM uses one edge latency on both ports.
 assign a_q=aq[a_sel0];
 `endif
 assign b_q=bq[b_sel0];
endmodule

// Preserve each 8-bit CPU byte enable and every bit. Per byte lane:
// 16 native 2048x5 banks + 8 native 4096x2 + 4 native 8192x1 = 28 blocks.
module bw_tdp_lane_packed #(parameter integer FULL_AW=15, parameter MIXED_RDW="DONT_CARE")(
 input wire clk,input wire a_en,input wire [FULL_AW-1:0] a_addr,input wire [7:0] a_din,
 input wire a_we,output wire [7:0] a_q,
 input wire b_en,input wire [FULL_AW-1:0] b_addr,input wire [7:0] b_din,
 input wire b_we,output wire [7:0] b_q
);
 bw_packed_group #(.W(5),.AW(11),.FULL_AW(FULL_AW),.MIXED_RDW(MIXED_RDW)) g5(.clk(clk),.a_en(a_en),.a_addr(a_addr),.a_din(a_din[4:0]),.a_we(a_we),.a_q(a_q[4:0]),.b_en(b_en),.b_addr(b_addr),.b_din(b_din[4:0]),.b_we(b_we),.b_q(b_q[4:0]));
 bw_packed_group #(.W(2),.AW(12),.FULL_AW(FULL_AW),.MIXED_RDW(MIXED_RDW)) g2(.clk(clk),.a_en(a_en),.a_addr(a_addr),.a_din(a_din[6:5]),.a_we(a_we),.a_q(a_q[6:5]),.b_en(b_en),.b_addr(b_addr),.b_din(b_din[6:5]),.b_we(b_we),.b_q(b_q[6:5]));
 bw_packed_group #(.W(1),.AW(13),.FULL_AW(FULL_AW),.MIXED_RDW(MIXED_RDW)) g1(.clk(clk),.a_en(a_en),.a_addr(a_addr),.a_din(a_din[7]),.a_we(a_we),.a_q(a_q[7]),.b_en(b_en),.b_addr(b_addr),.b_din(b_din[7]),.b_we(b_we),.b_q(b_q[7]));
endmodule

module bw_palette_lane_packed(
 input wire clk,input wire [14:0] a_addr,input wire [7:0] a_din,
 input wire a_we,output wire [7:0] a_q,
 input wire [14:0] b_addr,output wire [7:0] b_q
);
 bw_tdp_lane_packed u(.clk(clk),.a_en(1'b1),.a_addr(a_addr),.a_din(a_din),.a_we(a_we),.a_q(a_q),
 .b_en(1'b1),.b_addr(b_addr),.b_din(8'd0),.b_we(1'b0),.b_q(b_q));
endmodule

// One 512x16 TDP per live scroll layer, with two independent CPU byte masks.
// The renderer always receives old data on coincident CPU write/video read.
// CPU A same-port output while writing is not consumed by 68000 bus.
module bw_scroll_dp16_packed(
 input wire clk,input wire [8:0] a_addr,input wire [15:0] a_din,
 input wire [1:0] a_be,output wire [15:0] a_q,
 input wire [8:0] b_addr,output wire [15:0] b_q
);
`ifndef VERILATOR
 altsyncram ram(
  .clock0(clk),.clock1(clk),
  .address_a(a_addr),.data_a(a_din),.wren_a(|a_be),.rden_a(1'b1),.q_a(a_q),
  .address_b(b_addr),.data_b(16'd0),.wren_b(1'b0),.rden_b(1'b1),.q_b(b_q),
  .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
  .byteena_a(a_be),.byteena_b(2'b11),.clocken0(1'b1),.clocken1(1'b1),
  .clocken2(1'b1),.clocken3(1'b1),.eccstatus()
 );
 defparam ram.numwords_a=512,ram.widthad_a=9,ram.width_a=16,
  ram.numwords_b=512,ram.widthad_b=9,ram.width_b=16,
  ram.intended_device_family="Cyclone V",ram.lpm_type="altsyncram",
  ram.ram_block_type="M10K",ram.operation_mode="BIDIR_DUAL_PORT",
  ram.outdata_reg_a="UNREGISTERED",ram.outdata_reg_b="UNREGISTERED",
  ram.power_up_uninitialized="TRUE",ram.byte_size=8,
  ram.read_during_write_mode_port_a="NEW_DATA_NO_NBE_READ",
  ram.read_during_write_mode_port_b="NEW_DATA_NO_NBE_READ",
  ram.read_during_write_mode_mixed_ports="OLD_DATA",
  ram.width_byteena_a=2,ram.width_byteena_b=2;
`else
 reg [15:0] mem[0:511];reg [15:0] aq,bq;
 always @(posedge clk)begin
  aq<=mem[a_addr];bq<=mem[b_addr];
  if(a_be[0])mem[a_addr][7:0]<=a_din[7:0];
  if(a_be[1])mem[a_addr][15:8]<=a_din[15:8];
 end
 assign a_q=aq;assign b_q=bq;
`endif
endmodule
`default_nettype wire

// Native mixer addresses only words 0000..03ff and 4000..7fff.
// CPU-only gap is serviced by external SRAM bus, not this memory.
module bw_palette_sparse_lane_round3(
 input wire clk,input wire [14:0] a_addr,input wire [7:0] a_din,
 input wire a_we,output wire [7:0] a_q,
 input wire [14:0] b_addr,output wire [7:0] b_q
);
 wire a_hi=a_addr[14],a_lo=!(|a_addr[14:10]);
 wire [7:0] alo,ahi,blo,bhi;
 reg a_hi0,a_hi1,b_hi0;
 always @(posedge clk)begin a_hi0<=a_hi;a_hi1<=a_hi0;b_hi0<=b_addr[14];end
 kaneko_dp8 #(.AW(10),.N(1024),.MIXED_RDW("OLD_DATA")) low(.clk(clk),.a_addr(a_addr[9:0]),.a_din(a_din),.a_we(a_we&&a_lo),.a_q(alo),.b_addr(b_addr[9:0]),.b_q(blo));
 kaneko_dp8 #(.AW(14),.N(16384),.MIXED_RDW("OLD_DATA")) high(.clk(clk),.a_addr(a_addr[13:0]),.a_din(a_din),.a_we(a_we&&a_hi),.a_q(ahi),.b_addr(b_addr[13:0]),.b_q(bhi));
 `ifndef VERILATOR
 assign a_q=a_hi1?ahi:alo;
 `else
 assign a_q=a_hi0?ahi:alo;
 `endif
 assign b_q=b_hi0?bhi:blo;
endmodule
