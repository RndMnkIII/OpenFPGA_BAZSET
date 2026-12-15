// SPDX-License-Identifier: GPL-3.0-only
// BW-002 0x30E000-0x30FFFF original VU-002 sprite work RAM.
// CPU offset permuted by MAME 0.289 berlwall_spriteram_r/w before
// reaching physical 4096x16 RAM. Original ROM bytes never patched.
// BRINGUP: asynchronous video read port, not yet timing-qualified
// for final MiSTer SDRAM + sprite renderer/line buffer.
module berlinwall_sprite_workram(
 input wire clk_sys,
 input wire reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n, uds_n, lds_n, read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,
 output wire [15:0] cpu_read_data,
 output wire [11:0] physical_word_addr,
 output wire cpu_write_pulse,
 input wire [11:0] video_word_addr,
 output wire [15:0] video_word_data
);
 wire active=!as_n && (!uds_n || !lds_n);
 assign selected=active && (cpu_byte_addr>=24'h30e000)
                        && (cpu_byte_addr<=24'h30fffe);
 wire [15:0] translated;
 wire [7:0] unused_reg;
 wire unused_enable;
 wire [15:0] local_word=(cpu_byte_addr-24'h30e000)>>1;
 kaneko_bw002_sprite_address mame_bw002_scramble (
   .ram_word_offset(local_word),.reg_word_offset(8'b0),
   .physical_ram_word(translated),.physical_reg_word(unused_reg),
   .reg_enable(unused_enable));
 assign physical_word_addr=translated[11:0];
 reg [15:0] ram [0:4095];
 integer k;
 initial begin
   for(k=0;k<4096;k=k+1)ram[k]=16'h0000;
 end
 reg transaction_held=0;
 assign cpu_write_pulse=selected && !read_n && !transaction_held;
 always @(posedge clk_sys) begin
   if(reset || as_n || (uds_n && lds_n)) transaction_held<=0;
   else if(selected) transaction_held<=1;
   if(cpu_write_pulse && !reset)begin
     if(!uds_n) ram[physical_word_addr][15:8]<=cpu_write_data[15:8];
     if(!lds_n) ram[physical_word_addr][7:0]<=cpu_write_data[7:0];
   end
 end
 assign cpu_read_data=ram[physical_word_addr];
 assign video_word_data=ram[video_word_addr];
endmodule
