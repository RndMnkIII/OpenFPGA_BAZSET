//////////////////////////////////////////////////////////////////
//                                                              //
//  Register Bank for Amber Core                                //
//                                                              //
//  This file is part of the Amber project                      //
//  http://www.opencores.org/project,amber                      //
//                                                              //
//  Description                                                 //
//  Contains 37 32-bit registers, 16 of which are visible       //
//  ina any one operating mode. Registers use real flipflops,   //
//  rather than SRAM. This makes sense for an FPGA              //
//  implementation, where flipflops are plentiful.              //
//                                                              //
//  Author(s):                                                  //
//      - Conor Santifort, csantifort.amber@gmail.com           //
//                                                              //
//////////////////////////////////////////////////////////////////
//                                                              //
// Copyright (C) 2010 Authors and OPENCORES.ORG                 //
//                                                              //
// This source file may be used and distributed without         //
// restriction provided that this copyright statement is not    //
// removed from the file and that any derivative work contains  //
// the original copyright notice and the associated disclaimer. //
//                                                              //
// This source file is free software; you can redistribute it   //
// and/or modify it under the terms of the GNU Lesser General   //
// Public License as published by the Free Software Foundation; //
// either version 2.1 of the License, or (at your option) any   //
// later version.                                               //
//                                                              //
// This source is distributed in the hope that it will be       //
// useful, but WITHOUT ANY WARRANTY; without even the implied   //
// warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR      //
// PURPOSE.  See the GNU Lesser General Public License for more //
// details.                                                     //
//                                                              //
// You should have received a copy of the GNU Lesser General    //
// Public License along with this source; if not, download it   //
// from http://www.opencores.org/lgpl.shtml                     //
//                                                              //
//////////////////////////////////////////////////////////////////

// P007 explicit 6 x 32x16 altdpram blocks; three independent asynchronous reads.
// Standalone candidate: do not integrate until actual primitive mapping and
// full ARM cycle/boot equivalence have been qualified. Three independent
// asynchronous read ports, single legal decoded write, no added read latency.
// Decoder contract: onehot0 i_reg_bank_wen and firq_predecode consistent.
// Reset uses a 26-bit valid mask rather than resetting 3 x 32 x 32 RAM bits.
module dg_pocket_arm_register_bank_mlab(
 input wire i_clk,i_reset,i_fetch_stall,
 input wire [1:0] i_mode_idec,i_mode_exec,
 input wire [3:0] i_mode_rds_exec,
 input wire i_user_mode_regs_load,i_firq_not_user_mode,
 input wire [3:0] i_rm_sel,i_rds_sel,i_rn_sel,
 input wire i_pc_wen,input wire [14:0] i_reg_bank_wen,
 input wire [23:0] i_pc,input wire [31:0] i_reg,
 input wire [3:0] i_status_bits_flags,
 input wire i_status_bits_irq_mask,i_status_bits_firq_mask,
 output wire [31:0] o_rm,o_rs,o_rd,o_rn,o_pc
);
 localparam [1:0] USR=0,FIRQ=1,IRQ=2,SVC=3;
 localparam [31:0] INVALID_VALUE=32'hdeadbeef;
 // Q013 direct physical encoding, no offset adders:
 // user r0..r14 = 0..14; FIRQ r8..r14 = 24..30;
 // SVC r13/r14 = 17/16; IRQ r13/r14 = 19/18; r15 = 31 (no RAM write).
 // Address holes are never written.  RDS predecode independently selects
 // FIRQ r8..r12 and r13/r14 mode, exactly like the original bank.
 function automatic [4:0] reg_addr(input [3:0] sel,input [1:0] mode,input firq_r8);
  reg bank_hi, bank_pair;
  begin
   bank_pair=(sel==13||sel==14)&&(mode==SVC||mode==IRQ);
   bank_hi=sel[3]&&((sel<13&&firq_r8)||((sel==13||sel==14)&&mode==FIRQ)||sel==15);
   reg_addr=bank_pair?{3'b100,mode==IRQ,sel[0]}:{bank_hi,sel};
  end
 endfunction
 // The existing decoder invariant guarantees at most one active bit.
 // OR encoding avoids building a priority tree while preserving enabled writes.
 wire [14:0] wen=i_reg_bank_wen;
 wire [3:0] write_sel={|(wen&15'h7f00),|(wen&15'h70f0),|(wen&15'h4ccc),|(wen&15'h2aaa)};
 wire [1:0] write_mode=i_user_mode_regs_load?USR:i_mode_idec;
 wire [4:0] wa=reg_addr(write_sel,write_mode,i_firq_not_user_mode);
 wire write_en=!i_reset&&!i_fetch_stall&&|i_reg_bank_wen;
 wire [1:0] rds_mode=i_mode_rds_exec[0]?USR:i_mode_rds_exec[3]?SVC:i_mode_rds_exec[1]?IRQ:FIRQ;
 wire [4:0] rm_addr=reg_addr(i_rm_sel,i_mode_exec,i_mode_exec==FIRQ);
 wire [4:0] rn_addr=reg_addr(i_rn_sel,i_mode_exec,i_mode_exec==FIRQ);
 wire [4:0] rds_addr=reg_addr(i_rds_sel,rds_mode,i_mode_rds_exec[2]);
 wire [31:0] raw_rm,raw_rn,raw_rds;
 reg [4:0] last_addr;
 reg [31:0] last_data;
 reg last_valid=0;
 genvar lane;
 generate for(lane=0;lane<2;lane=lane+1)begin:halves
  dg_pocket_arm_lutram16_p007 rm(.clk(i_clk),.we(write_en),.wa(wa),.ra(rm_addr),.wd(i_reg[lane*16+:16]),.q(raw_rm[lane*16+:16]));
  dg_pocket_arm_lutram16_p007 rn(.clk(i_clk),.we(write_en),.wa(wa),.ra(rn_addr),.wd(i_reg[lane*16+:16]),.q(raw_rn[lane*16+:16]));
  dg_pocket_arm_lutram16_p007 rds(.clk(i_clk),.we(write_en),.wa(wa),.ra(rds_addr),.wd(i_reg[lane*16+:16]),.q(raw_rds[lane*16+:16]));
 end endgenerate
 reg [31:0] valid=0;
 reg [23:0] pc_value=24'hc0ffee;
 always @(posedge i_clk)begin
  if(i_reset)begin valid<=0;pc_value<=0;last_valid<=0;end
  else if(!i_fetch_stall)begin
   if(write_en)begin valid[wa]<=1;last_valid<=1;last_addr<=wa;last_data<=i_reg;end
   if(i_pc_wen)pc_value<=i_pc;
  end
 end
 // Parallel mutually exclusive controls collapse nested invalid, forwarding
 // and PC mux trees without changing combinational latency or collision behavior.
 wire rm_pc=i_rm_sel==15,rn_pc=i_rn_sel==15,rds_pc=i_rds_sel==15;
 wire rm_live=!rm_pc&&valid[rm_addr];
 wire rn_live=!rn_pc&&valid[rn_addr];
 wire rds_live=!rds_pc&&valid[rds_addr];
 wire rm_fwd=last_valid&&last_addr==rm_addr;
 wire rn_fwd=last_valid&&last_addr==rn_addr;
 wire rds_fwd=last_valid&&last_addr==rds_addr;
 wire [31:0] rm_data=({32{rm_live&&rm_fwd}}&last_data)
                    |({32{rm_live&&!rm_fwd}}&raw_rm)
                    |({32{!rm_pc&&!rm_live}}&INVALID_VALUE);
 wire [31:0] rn_data=({32{rn_live&&rn_fwd}}&last_data)
                    |({32{rn_live&&!rn_fwd}}&raw_rn)
                    |({32{!rn_pc&&!rn_live}}&INVALID_VALUE);
 wire [31:0] rds_data=({32{rds_live&&rds_fwd}}&last_data)
                     |({32{rds_live&&!rds_fwd}}&raw_rds)
                     |({32{!rds_pc&&!rds_live}}&INVALID_VALUE);
 assign o_pc={6'd0,pc_value,2'd0};
 assign o_rm=({32{rm_pc}}&{i_status_bits_flags,i_status_bits_irq_mask,i_status_bits_firq_mask,pc_value,i_mode_exec})|rm_data;
 assign o_rn=({32{rn_pc}}&o_pc)|rn_data;
 assign o_rs=({32{rds_pc}}&o_pc)|rds_data;
 assign o_rd=({32{rds_pc}}&{i_status_bits_flags,i_status_bits_irq_mask,i_status_bits_firq_mask,i_pc,i_mode_exec})|rds_data;
 // Enforce the reachable decoder invariant in simulation; never silently
 // claim equivalence for arbitrary multiwrite masks or inconsistent mode.
 `ifdef SIMULATION
 always @(posedge i_clk)if(write_en)begin
  if((i_reg_bank_wen&(i_reg_bank_wen-15'd1))!=0)$fatal(1,"illegal multiwrite");
  if(i_firq_not_user_mode!=(!i_user_mode_regs_load&&i_mode_idec==FIRQ))$fatal(1,"illegal FIRQ predecode");
 end
 `endif
endmodule


// Async-read 32x16 RAM with no combinational clock or extra read-cycle latency.
// Latest-write forwarding lives in the outer bank, not replicated per port.
module dg_pocket_arm_lutram16_p007(input wire clk,we,input wire [4:0] wa,ra,input wire [15:0] wd,output wire [15:0] q);
`ifdef SIMULATION
 reg [15:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(16),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress(ra),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule
