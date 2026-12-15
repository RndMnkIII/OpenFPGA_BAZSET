// SPDX-License-Identifier: GPL-3.0-only
// BW-002 palette RAM 0x400000..0x400FFF per MAME kaneko16.cpp.
// Palette MAME configuration: xGRB_555, 2048 words.
// This stores original 16-bit color words with exact byte lane writes.
// The palette pixel consumer and video framebuffer are NOT connected.
module berlinwall_palette_workram(
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,
 output wire [15:0] cpu_read_data,
 output wire write_pulse,
 output wire [10:0] cpu_word_addr,
 input wire [10:0] pixel_word_addr,
 output wire [15:0] pixel_word_data,
 output wire [14:0] pixel_grb555
);
 assign selected=!as_n && (!uds_n||!lds_n) &&
                  cpu_byte_addr>=24'h400000 && cpu_byte_addr<=24'h400ffe;
 assign cpu_word_addr=(cpu_byte_addr-24'h400000)>>1;
 reg [15:0] palette [0:2047];
 integer k;
 initial begin
    for(k=0;k<2048;k=k+1)palette[k]=16'h0000;
 end
 reg held=1'b0;
 assign write_pulse=selected && !read_n && !held;
 always @(posedge clk_sys) begin
    if(reset || as_n || (uds_n && lds_n)) held<=1'b0;
    else if(selected) held<=1'b1;
    if(write_pulse && !reset)begin
       if(!uds_n) palette[cpu_word_addr][15:8]<=cpu_write_data[15:8];
       if(!lds_n) palette[cpu_word_addr][7:0]<=cpu_write_data[7:0];
    end
 end
 assign cpu_read_data=palette[cpu_word_addr];
 assign pixel_word_data=palette[pixel_word_addr];
 assign pixel_grb555=pixel_word_data[14:0];
endmodule
