// SPDX-License-Identifier: GPL-3.0-only
// Original BW-002 high-colour bitmap control registers, MAME 0.289:
// 480000/1: 16-bit scroll RAM, 500001: brightness byte,
// 580001: 8-bit bitmap select (bits 0..4 page, bit 5 flip).
// This is register/CPU semantics; actual 32-page BG15 compositor is OPEN.
module berlinwall_bg15_control(
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,
 output reg [15:0] cpu_read_data,
 output wire cpu_write_pulse,
 output reg [15:0] scroll_word,
 output reg [7:0] bright_byte,
 output reg [7:0] select_byte,
 output wire [4:0] bitmap_page,
 output wire bitmap_flip
);
 wire cycle = !as_n && (!uds_n || !lds_n);
 wire is_scroll=cycle && cpu_byte_addr==24'h480000;
 wire is_bright=cycle && cpu_byte_addr==24'h500000 && !lds_n;
 wire is_select=cycle && cpu_byte_addr==24'h580000 && !lds_n;
 assign selected=is_scroll||is_bright||is_select;
 reg held=1'b0;
 assign cpu_write_pulse=selected && !read_n && !held;
 assign bitmap_page=select_byte[4:0];
 assign bitmap_flip=select_byte[5];
 always @* begin
   if(is_scroll)cpu_read_data=scroll_word;
   else if(is_bright)cpu_read_data={8'hff,bright_byte};
   else if(is_select)cpu_read_data={8'hff,select_byte};
   else cpu_read_data=16'hffff;
 end
 always @(posedge clk_sys)begin
   if(reset)begin
     scroll_word<=16'h0000;
     bright_byte<=8'h00;
     select_byte<=8'h00;
     held<=0;
   end else begin
     if(as_n || (uds_n && lds_n))held<=0;
     else if(selected)held<=1;
     if(cpu_write_pulse) begin
       if(is_scroll)begin
         if(!uds_n)scroll_word[15:8]<=cpu_write_data[15:8];
         if(!lds_n)scroll_word[7:0]<=cpu_write_data[7:0];
       end
       if(is_bright)bright_byte<=cpu_write_data[7:0];
       if(is_select)select_byte<=cpu_write_data[7:0];
     end
   end
 end
endmodule
