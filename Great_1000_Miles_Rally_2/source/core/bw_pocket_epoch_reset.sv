// Physical clock epoch reset: asynchronous assertion, local synchronous release.
// Keep two real FF stages. This resets only PLL/memory epoch, not host game reset.
module bw_pocket_epoch_reset(
    input wire clk, input wire raw_reset, output wire local_reset
);
    (* async_reg="true", preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] hold=2'b11;
    always @(posedge clk or posedge raw_reset)
      if(raw_reset) hold <= 2'b11;
      else hold <= {hold[0],1'b0};
    assign local_reset=hold[1];
endmodule
