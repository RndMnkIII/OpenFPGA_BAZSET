// SPDX-License-Identifier: GPL-3.0-or-later
// Pending (NOT top-level integrated) Kaneko BW002 Berlin Wall / Pack'n Bang
// interrupt controller, pinned MAME0.289 kaneko16_state::interrupt.
//
// scanline64  -> level4 IRQ (sprite RAM translation)
// scanline144 -> level3 IRQ (second sprite RAM translation)
// scanline224 -> level5 IRQ (vblank sprite buffer copy)
//
// MAME uses M68000 HOLD_LINE, i.e. pending level remains until 68000 IACK.
// The shared CPU/DTACK/IACK wire connection is a separate source gate.
// This block never invents IRQs for other board modes.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bw002_scanline_irq(
 input wire clk,input wire reset,input wire bw002_active,
 input wire line_start,input wire [8:0] scanline,
 input wire cpu_irq_ack,
 output wire [2:0] m68k_ipl_n,
 output wire [2:0] pending_levels_5_4_3,
 output wire sprite_buffer_copy_pulse
);
 logic pending5=1'b0, pending4=1'b0, pending3=1'b0;
 logic ack_was_high=1'b0;
 // The 68000 interrupt acknowledge bus cycle can occupy several clk ticks.
 // A single acknowledge transaction must retire only ONE pending IRQ.
 always_ff @(posedge clk)
  if(reset||!bw002_active)ack_was_high<=1'b0;
  else ack_was_high<=cpu_irq_ack;
 wire irq5_event=bw002_active && line_start && scanline==9'd224;
 wire irq4_event=bw002_active && line_start && scanline==9'd64;
 wire irq3_event=bw002_active && line_start && scanline==9'd144;
 // An interrupt acknowledge removes ONLY the highest pending level.
 // New events on the same tick take precedence over acknowledge clearing.
 always_ff @(posedge clk)begin
  if(reset||!bw002_active)begin
   pending5<=1'b0;
   pending4<=1'b0;
   pending3<=1'b0;
  end else begin
   if(cpu_irq_ack&&!ack_was_high)begin
    if(pending5)pending5<=1'b0;
    else if(pending4)pending4<=1'b0;
    else if(pending3)pending3<=1'b0;
   end
   if(irq5_event)pending5<=1'b1;
   if(irq4_event)pending4<=1'b1;
   if(irq3_event)pending3<=1'b1;
  end
 end
 wire [2:0] asserted_level=pending5?3'd5:
                            pending4?3'd4:
                            pending3?3'd3:3'd0;
 assign pending_levels_5_4_3={pending5,pending4,pending3};
 assign m68k_ipl_n=asserted_level==3'd0 ? 3'b111 : ~asserted_level;
 assign sprite_buffer_copy_pulse=irq5_event;
endmodule
`default_nettype wire
