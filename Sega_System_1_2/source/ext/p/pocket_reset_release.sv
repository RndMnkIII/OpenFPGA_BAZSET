// Generic asynchronous assertion / synchronous local release.
// Standalone integration candidate, not yet wired into the APF shell.
module pocket_reset_release (
  input wire clk,
  input wire assert_reset,
  output wire local_reset
);
  (* async_reg="true" *) reg [1:0] pipe = 2'b11;
  always @(posedge clk or posedge assert_reset)
    if (assert_reset) pipe <= 2'b11;
    else pipe <= {pipe[0],1'b0};
  assign local_reset = pipe[1];
endmodule
