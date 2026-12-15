// SPDX-License-Identifier: BSD-3-Clause
// Basic board-side sound and interrupt functions. Reference: ninjakd2.cpp.
module licensed_upl_clock_ce #(
 parameter integer SYS_HZ=24000000,
 parameter integer TARGET_HZ=16300
)(
 input wire clk,reset,
 output reg ce
);
 reg [31:0] phase;
 wire [32:0] sum={1'b0,phase}+TARGET_HZ;
 always @(posedge clk)begin
  if(reset)begin phase<=0;ce<=0;end
  else if(sum>=SYS_HZ)begin phase<=sum-SYS_HZ;ce<=1;end
  else begin phase<=sum;ce<=0;end
 end
endmodule

module licensed_upl_irq_latch(
 input wire clk,reset,vblank,cpu_irq_ack,
 input wire command_write,
 input wire [7:0] command_data,
 output reg main_irq,
 output wire [7:0] irq_vector,
 output reg [7:0] sound_latch
);
 reg vblank_prev;
 assign irq_vector=8'hd7;
 always @(posedge clk)begin
  if(reset)begin main_irq<=0;vblank_prev<=0;sound_latch<=0;end
  else begin
   vblank_prev<=vblank;
   if(cpu_irq_ack)main_irq<=0;
   if(vblank&&!vblank_prev)main_irq<=1;
   if(command_write)sound_latch<=command_data;
  end
 end
endmodule

// PCM ROM data is expected to be stable by the next sample enable.
// A 0x00 byte terminates the sample. The 64 KiB region must not wrap.
module licensed_upl_pcm(
 input wire clk,reset,sample_ce,trigger,
 input wire [7:0] trigger_page,
 output reg [15:0] rom_address,
 input wire [7:0] rom_data,
 output reg active,
 output reg signed [15:0] sample
);
 reg end_pending;
 always @(posedge clk)begin
  if(reset)begin rom_address<=0;active<=0;sample<=0;end_pending<=0;end
  else if(trigger)begin rom_address<={trigger_page,8'h00};active<=1;end_pending<=0;sample<=0;end
  else if(sample_ce&&active)begin
   if(end_pending||rom_data==0)begin active<=0;sample<=0;end_pending<=0;end
   else begin
    sample<={1'b0,rom_data,7'b0};
    if(rom_address==16'hffff)end_pending<=1;
    else rom_address<=rom_address+1;
   end
  end
 end
endmodule

