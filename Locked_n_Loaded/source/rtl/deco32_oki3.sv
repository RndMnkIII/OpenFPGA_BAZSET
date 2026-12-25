// SPDX-License-Identifier: GPL-3.0-or-later
// Board-specific OKI3 interface, BAZSET Toki ADPCM donor retained unchanged.
// Memory interface is zero-wait only for simulation or a suitable cache.
// US MAME ROM half swap is explicit; actual PCB banking remains unknown.
module deco32_oki3(
 input wire clk,reset,sample_enable,command_write,
 input wire [7:0] command,
 input wire japan,
 output wire [18:0] table_addr,
 input wire [47:0] table_data,
 output wire [18:0] addr0,addr1,addr2,addr3,
 input wire [7:0] data0,data1,data2,data3,
 output wire [7:0] status,
 output wire signed [15:0] pcm,
 output wire pcm_valid,
 output wire [3:0] busy
);
 wire [6:0] id;
 wire [17:0] va0,va1,va2,va3;
 wire bank=!japan;
 assign table_addr={bank,8'b0,id,3'b0};
 assign addr0={bank,va0};
 assign addr1={bank,va1};
 assign addr2={bank,va2};
 assign addr3={bank,va3};
 toki_okim6295_4voice chip(
 .clk_sys(clk),.reset(reset),.sample_enable(sample_enable),
 .command_write(command_write),.command(command),.sample_table_index(id),
 .sample_table_start(table_data[41:24]),.sample_table_end(table_data[17:0]),
 .voice_rom_addr0(va0),.voice_rom_addr1(va1),.voice_rom_addr2(va2),.voice_rom_addr3(va3),
 .voice_rom_data0(data0),.voice_rom_data1(data1),.voice_rom_data2(data2),.voice_rom_data3(data3),
 .status(status),.mixed_pcm16(pcm),.mix_valid(pcm_valid),.voice_busy(busy),
 .ignored_busy_starts(),.rejected_invalid_commands());
endmodule

// Exact reference sample clock: 32.22 MHz / 32 / 132. Fractional enable,
// no generated clock. Parameterized system clock for eventual PLL choice.
module deco32_oki_ce #(parameter integer SYS_HZ=28000000, parameter integer DIV=4224)(
 input wire clk,reset,
 output reg ce
);
 localparam integer MOD=SYS_HZ/100*DIV/100; // unused; full width ratio below
 localparam [63:0] DEN=64'(SYS_HZ)*DIV;
 localparam integer W=$clog2(DEN);
 reg [W-1:0] phase;
 wire [W:0] next={1'b0,phase}+32220000;
 always @(posedge clk)begin
   if(reset)begin phase<=0;ce<=0;end
   else if(next>=DEN)begin phase<=next-DEN;ce<=1;end
   else begin phase<=next;ce<=0;end
 end
endmodule
