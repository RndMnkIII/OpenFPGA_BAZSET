// SPDX-License-Identifier: GPL-3.0-or-later
// Address translation for the existing five-port Irem board interface.
// File layout is postprocessed board memory, not raw archival chip files.
// Graphics permutation and byte-lane equivalence are separate qualification gates.
module m77_rom_ports(
 input wire clk,reset,enable,
 input wire main_cs,input wire [17:0] main_addr,output wire main_ok,output wire [7:0] main_data,
 input wire snd_cs,input wire [15:0] snd_addr,output wire snd_ok,output wire [7:0] snd_data,
 input wire pcm_cs,input wire [15:0] pcm_addr,output wire pcm_ok,output wire [7:0] pcm_data,
 input wire tile_cs,input wire [15:0] tile_addr,output wire tile_ok,output wire [31:0] tile_data,
 input wire obj_cs,input wire [16:0] obj_addr,output wire obj_ok,output wire [31:0] obj_data,
 output wire mem_req,output wire [17:0] mem_word_addr,
 input wire mem_accept,mem_rvalid,input wire [31:0] mem_rdata,
 output wire idle,output wire range_error
);
 wire [19:0] a0={2'b00,main_addr};
 wire [19:0] a1=20'h30000+{4'b0,snd_addr};
 wire [19:0] a2=20'h40000+{4'b0,pcm_addr};
 wire [19:0] a3=20'h50000+{2'b0,tile_addr,2'b0};
 wire [19:0] a4=20'h70000+{1'b0,obj_addr,2'b0};
 wire valid_main=main_addr<18'h30000;
 wire valid_tile=!tile_addr[15];
 wire [4:0] cs={obj_cs,tile_cs&&valid_tile,pcm_cs,snd_cs,main_cs&&valid_main};
 wire [4:0] ok;
 wire [159:0] lines;
 assign range_error=enable&&((main_cs&&!valid_main)||(tile_cs&&!valid_tile));
 assign {obj_ok,tile_ok,pcm_ok,snd_ok,main_ok}=ok;
 assign main_data=lines[(main_addr[1:0]*8)+:8];
 assign snd_data=lines[32+(snd_addr[1:0]*8)+:8];
 assign pcm_data=lines[64+(pcm_addr[1:0]*8)+:8];
 assign tile_data=lines[96+:32];
 assign obj_data=lines[128+:32];
 rom_read_router #(.CLIENTS(5),.AW(20)) router(clk,reset,enable,cs,{a4,a3,a2,a1,a0},ok,lines,mem_req,mem_word_addr,mem_accept,mem_rvalid,mem_rdata,idle);
endmodule

