// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall BW-002 original 68000 WRAM 0x200000..20ffff:
// 32768 words x 16bit, M10K-friendly independent byte arrays.
// CPU holds /AS until ready; one accepted write per transaction.
// Both read bytes synchronous at clk_sys, memory reset-to-zero sweep.
// Never patch the game executable or synthesize enormous FF RAM.
module berlinwall_cpu_wram_bram(
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,lds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,ready,
 output wire [15:0] cpu_read_data,
 output reg initialized=0
);
 assign selected=!as_n&&(!uds_n||!lds_n)&&
                  cpu_byte_addr>=24'h200000&&
                  cpu_byte_addr<=24'h20fffe;
 reg [14:0]clear_ptr=0;
 reg held=0;
 reg [7:0]high[0:32767],low[0:32767];
 reg [7:0]q_hi=0,q_lo=0;
 wire [14:0]word_index=cpu_byte_addr[15:1];
 wire clear_pass=!initialized&&!reset;
 wire [14:0]write_idx=clear_pass?clear_ptr:word_index;
 wire write_one=initialized&&selected&&!read_n&&!held;
 always @(posedge clk_sys)begin
    if(reset)begin
      initialized<=0;
      clear_ptr<=0;
      held<=0;
    end else if(!initialized)begin
      clear_ptr<=clear_ptr+15'd1;
      if(clear_ptr==15'd32767)initialized<=1;
      held<=0;
    end else if(!selected)held<=0;
    else held<=1;
    if(clear_pass || (write_one&&!uds_n))
      high[write_idx]<=clear_pass?8'd0:cpu_write_data[15:8];
    if(clear_pass || (write_one&&!lds_n))
      low[write_idx]<=clear_pass?8'd0:cpu_write_data[7:0];
    q_hi<=high[word_index];
    q_lo<=low[word_index];
 end
 assign cpu_read_data={q_hi,q_lo};
 assign ready=initialized&&selected&&held;
endmodule
