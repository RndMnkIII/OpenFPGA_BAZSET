// Original generic BAZSET clock-domain reset-release synchronizer.
// Asynchronous assertion; deassertion only following STAGES local edges.
module bazset_reset_release #(parameter integer STAGES=3)(
    input wire clk,input wire async_reset,output wire reset
);
    (* async_reg = "true" *) reg [STAGES-1:0] sync;
    always @(posedge clk or posedge async_reset)
        if(async_reset) sync<={STAGES{1'b1}};
        else sync<={sync[STAGES-2:0],1'b0};
    assign reset=sync[STAGES-1];
endmodule
