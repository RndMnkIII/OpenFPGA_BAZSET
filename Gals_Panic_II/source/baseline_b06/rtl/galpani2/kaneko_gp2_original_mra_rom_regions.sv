// SPDX-License-Identifier: GPL-3.0-only
// GP2 original MAME 0.289 six ROM regions in ONE index0 HPS stream.
// Addresses are NOT CPU bus addresses; they're the MRA stream byte
// positions. All data comes solely from the existing merged user ZIP.
// Unconnected donor, NOT yet the live game backend / not bootable.
`timescale 1ns/1ps
`default_nettype none
module kaneko_gp2_original_mra_rom_regions(
 input wire gp2_profile_valid,
 input wire [26:0] absolute_rom_byte_addr,
 output logic [5:0] region_onehot,
 output logic [25:0] local_region_byte_addr,
 output wire in_bounds,
 output wire invalid_addr
);
 localparam [26:0] TOTAL=27'h2a00000;
 localparam [26:0] MAIN_END=27'h0100000;
 localparam [26:0] SUB_END=27'h0140000;
 localparam [26:0] BG_END=27'h2140000;
 localparam [26:0] SPR_END=27'h25c0000;
 localparam [26:0] OKI1_END=27'h2700000;
 wire rom_addr_valid=absolute_rom_byte_addr<TOTAL;
 assign in_bounds=gp2_profile_valid && rom_addr_valid;
 assign invalid_addr=gp2_profile_valid && !rom_addr_valid;
 always_comb begin
   region_onehot=6'b0;
   local_region_byte_addr=26'h0;
   if(in_bounds) begin
     if(absolute_rom_byte_addr<MAIN_END)begin
       region_onehot[0]=1'b1;
       local_region_byte_addr=absolute_rom_byte_addr[25:0];
     end else if(absolute_rom_byte_addr<SUB_END)begin
       region_onehot[1]=1'b1;
       local_region_byte_addr=absolute_rom_byte_addr-27'h0100000;
     end else if(absolute_rom_byte_addr<BG_END)begin
       region_onehot[2]=1'b1;
       local_region_byte_addr=absolute_rom_byte_addr-27'h0140000;
     end else if(absolute_rom_byte_addr<SPR_END)begin
       region_onehot[3]=1'b1;
       local_region_byte_addr=absolute_rom_byte_addr-27'h2140000;
     end else if(absolute_rom_byte_addr<OKI1_END)begin
       region_onehot[4]=1'b1;
       local_region_byte_addr=absolute_rom_byte_addr-27'h25c0000;
     end else begin
       region_onehot[5]=1'b1;
       local_region_byte_addr=absolute_rom_byte_addr-27'h2700000;
     end
   end
 end
endmodule
`default_nettype wire
