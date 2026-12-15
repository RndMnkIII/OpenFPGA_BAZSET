// SPDX-License-Identifier: GPL-3.0-only
// Kaneko16 MAME 0.289 coin_lockout_w(u8):
// data bits 0/1 rising-edge coin meter, ~data bits2/3 hardware lockout.
// Original BW002 address map: 0x700000 even UPPER byte only (8-bit register).
// No inference of game credit bookkeeping from hardware meter pulses.
module berlinwall_coin_meter(
 input wire clk_sys,reset,
 input wire [23:0] cpu_byte_addr,
 input wire as_n,uds_n,read_n,
 input wire [15:0] cpu_write_data,
 output wire selected,
 output wire cpu_write_pulse,
 output reg [7:0] last_data,
 output wire [1:0] lockout,
 output reg [31:0] meter0,
 output reg [31:0] meter1
);
 assign selected=!as_n && !uds_n && !read_n && cpu_byte_addr==24'h700000;
 reg held=0;
 assign cpu_write_pulse=selected && !held;
 wire [7:0] next_data=cpu_write_data[15:8];
 assign lockout=~last_data[3:2];
 always @(posedge clk_sys) begin
    if(reset)begin
       held<=0;
       last_data<=8'h0c; // boot default physically unlocked, no counters
       meter0<=0;meter1<=0;
    end else begin
       if(as_n || uds_n)held<=0;
       else if(selected)held<=1;
       if(cpu_write_pulse)begin
         if(next_data[0]&&!last_data[0])meter0<=meter0+1'b1;
         if(next_data[1]&&!last_data[1])meter1<=meter1+1'b1;
         last_data<=next_data;
       end
    end
 end
endmodule
