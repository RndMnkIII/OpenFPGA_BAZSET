// Diamond Run system/video shared-clock proposal.
// Original MAME native pixel 6MHz, Z80 3MHz, YM2203 1.5MHz, sound IRQ 240Hz.
// 24MHz sys is original B01 tested /4 pixel, 48MHz sys is candidate /8.
// Keeps sys and video on same clock and phase-aligned enables.
// SDRAM integer multiple, STA, real CPU E/Q bus and V3.3 CRT NOT certified.
module diamrun_clock_enables_v2 #(
  parameter integer SYS_HZ=24000000
) (
  input wire clk_sys,reset,
  output wire ce_pixel_6m,
  output wire ce_6809_input_6m,
  output wire ce_z80_3m,
  output wire ce_ym2203_1m5,
  output wire sound_irq_240hz
);
  localparam integer PIX_DIV=SYS_HZ/6000000;
  localparam integer Z80_DIV=SYS_HZ/3000000;
  localparam integer YM_DIV=SYS_HZ/1500000;
  localparam integer IRQ_DIV=SYS_HZ/240;
  localparam integer PHASE_BITS=SYS_HZ==24000000 ? 4 : 5;
  reg [PHASE_BITS-1:0] phase=0;
  reg [31:0] irq_counter=0;
  assign ce_pixel_6m=((phase & (PIX_DIV-1))==(PIX_DIV-1));
  assign ce_6809_input_6m=ce_pixel_6m;
  assign ce_z80_3m=((phase & (Z80_DIV-1))==(Z80_DIV-1));
  assign ce_ym2203_1m5=(phase==(YM_DIV-1));
  assign sound_irq_240hz=(irq_counter==(IRQ_DIV-1));
  initial begin
    if (SYS_HZ!=24000000 && SYS_HZ!=48000000)
      $error("B58 untested clock domain: only exactly 24MHz or 48MHz supported");
  end
  always @(posedge clk_sys)begin
    if(reset)begin phase<=0;irq_counter<=0;end
    else begin
      phase<=phase+1'b1;
      irq_counter<=sound_irq_240hz?0:irq_counter+1'b1;
    end
  end
endmodule
