// Per-request boot snapshot. Parser reports it only after five failed polls.
module p027_boot_diag(input logic clk,reset,input logic [14:0] flags,output logic [15:0] status);
 (* async_reg="true", preserve *) logic [14:0] meta,sync;
 always_ff @(posedge clk)begin
   if(reset)begin meta<=0;sync<=0;end
   else begin meta<=flags;sync<=meta;end
 end
 assign status={1'b1,sync};
endmodule
