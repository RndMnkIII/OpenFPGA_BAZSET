// Diamond Run 6809->Z80 shared generic 8-bit sound command latch.
// MAME generic_latch_8_device: main writes at 3A00, sound Z80 reads at C800.
// No inferred main LS259 reset, no invented NMI/IRQ/queue/ready feedback.
// Distinct from the Z80 timer IRQ at 240 Hz. No claim of actual audio yet.
module diamrun_sound_latch (
  input  wire       clk,
  input  wire       reset,
  input  wire       main_sound_write_accepted,
  input  wire [7:0] main_write_data,
  output reg  [7:0] last_command
);
    always @(posedge clk) begin
        if (reset)
            last_command <= 8'h00;
        else if (main_sound_write_accepted)
            last_command <= main_write_data;
    end
endmodule
