// SPDX-License-Identifier: GPL-3.0-or-later
// Pocket lock qualifier: assert immediately when the physical lock/reset
// epoch becomes invalid, release each consumer on its own clock after two
// local rising edges. This is NOT a cross-domain clock enable.
module brap_pocket_lock_reset_candidate(
 input wire clk,
 input wire epoch_ok,
 output wire local_run
);
 (* ASYNC_REG="TRUE", preserve *) reg [1:0] run_pipe=2'b00;
 always @(posedge clk or negedge epoch_ok) begin
  if(!epoch_ok) run_pipe<=2'b00;
  else run_pipe<={run_pipe[0],1'b1};
 end
 assign local_run=run_pipe[1];
endmodule
