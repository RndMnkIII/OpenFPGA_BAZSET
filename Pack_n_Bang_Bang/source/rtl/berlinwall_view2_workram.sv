// SPDX-License-Identifier: GPL-3.0-only
// BW-002 VIEW2 0xC00000..0xC03FFF exact MAME 0.289 vram_map:
// offsets 0x0000-0x0fff: tile VRAM layer1; 0x1000-0x1fff: layer0;
// offsets 0x2000-0x2fff: scroll table1; 0x3000-0x3fff: table0.
// 8192 16-bit words; 68000 upper/lower byte write enables preserved.
// No tile line renderer, priorities or on-FPGA dual-port timing yet.
module berlinwall_view2_workram(
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,
 output wire [15:0] cpu_read_data,
 output wire cpu_write_pulse,
 output wire [12:0] cpu_word_addr,
 output wire [1:0] view2_bank,
 output wire tile_dirty,
 output wire [9:0] dirty_tile,
 input wire [12:0] video_word_addr,
 output wire [15:0] video_word_data,
 // Second independent VIDEO read address for simultaneous VIEW2 layers;
 // synthesizability proven in Icarus; dedicated BRAM inference/FIT OPEN.
 input wire [12:0] video_word_addr_other,
 output wire [15:0] video_word_data_other
);
 assign selected=!as_n && (!uds_n||!lds_n)
       && cpu_byte_addr>=24'hc00000 && cpu_byte_addr<=24'hc03ffe;
 assign cpu_word_addr=(cpu_byte_addr-24'hc00000)>>1;
 assign view2_bank=cpu_word_addr[12:11]; // 0 VRAM1,1 VRAM0,2 SCROLL1,3 SCROLL0
 reg [15:0] bank[0:8191];
 integer k;
 initial for(k=0;k<8192;k=k+1)bank[k]=16'h0000;
 reg held=0;
 assign cpu_write_pulse=selected && !read_n && !held;
 assign tile_dirty=cpu_write_pulse && !cpu_word_addr[12];
 assign dirty_tile=cpu_word_addr[10:1];
 always @(posedge clk_sys)begin
    if(reset || as_n || (uds_n&&lds_n))held<=0;
    else if(selected)held<=1;
    if(cpu_write_pulse && !reset)begin
      if(!uds_n)bank[cpu_word_addr][15:8]<=cpu_write_data[15:8];
      if(!lds_n)bank[cpu_word_addr][7:0]<=cpu_write_data[7:0];
    end
 end
 assign cpu_read_data=bank[cpu_word_addr];
 assign video_word_data=bank[video_word_addr];
 assign video_word_data_other=bank[video_word_addr_other];
endmodule
