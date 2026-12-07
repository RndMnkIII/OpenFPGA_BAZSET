// SPDX-License-Identifier: GPL-2.0-or-later
// BAZSET Chack'n Pop - Taito 68705 HOST INTERFACE, not the MCU CPU.
// Fact source: pinned MAME 0.289 src/mame/shared/taito68705.{cpp,h}.
// Input mcu_pa_output is the effective PORT A pad output (MCU handles DDR).
// Input mcu_pb_output is the effective PORT B pad output (DDR/pullups resolved).
// The actual MC68705P5 CPU is deliberately NOT simulated by this module.
module chack_68705_link(
  input  logic       clk,
  input  logic       reset,
  input  logic       host_write,
  input  logic [7:0] host_din,
  input  logic       host_read,
  output logic [7:0] host_dout,
  output logic [7:0] host_status,
  input  logic       mcu_pa_write,
  input  logic [7:0] mcu_pa_output,
  input  logic       mcu_pb_write,
  input  logic [7:0] mcu_pb_output,
  output logic [7:0] mcu_pa_input,
  output logic [7:0] mcu_pc_input,
  output logic       mcu_irq
);
  logic host_flag, mcu_flag, latch_driven;
  logic [7:0] host_latch, mcu_latch, pa_out, pb_out;
  wire [7:0] pa_value = pa_out & (latch_driven ? host_latch : 8'hff);
  assign host_dout = mcu_latch;
  // Per chacknpop.cpp mcu_status_r:
  // bit 0 = host semaphore clear -> CPU may send command
  // bit 1 = MCU semaphore set -> CPU may read response
  assign host_status = {6'b0,mcu_flag,~host_flag};
  // Original Taito interface port C, upper bits tied high:
  assign mcu_pc_input = {6'h3f,~mcu_flag,host_flag};
  assign mcu_pa_input = latch_driven ? host_latch : 8'hff;
  assign mcu_irq = host_flag;

  always_ff @(posedge clk) begin
    if (reset) begin
      host_flag <= 1'b0;
      mcu_flag <= 1'b0;
      host_latch <= 8'hff;
      mcu_latch <= 8'hff;
      pa_out <= 8'hff;
      pb_out <= 8'hff;
      latch_driven <= 1'b0;
    end else begin
      if (host_write) begin
        host_flag <= 1'b1;
        host_latch <= host_din;
      end
      if (host_read) mcu_flag <= 1'b0;
      if (mcu_pa_write) pa_out <= mcu_pa_output;
      if (mcu_pb_write) begin
        // Rising PB1 acknowledges Z80 command and releases Port A latch.
        if (mcu_pb_output[1]) begin
          latch_driven <= 1'b0;
          if (!pb_out[1]) host_flag <= 1'b0;
        end else latch_driven <= 1'b1;
        // PB2 low sets response flag; falling edge captures old Port A pins.
        if (!mcu_pb_output[2]) begin
          mcu_flag <= 1'b1;
          if (pb_out[2]) mcu_latch <= pa_value;
        end
        pb_out <= mcu_pb_output;
      end
    end
  end
endmodule
