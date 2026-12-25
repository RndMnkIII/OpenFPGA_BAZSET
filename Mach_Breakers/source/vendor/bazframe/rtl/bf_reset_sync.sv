// Generic async assertion, synchronous release. Individual scalar stages avoid
// a packed-vector shift that syntactically reuses the output reset stage.
module bf_reset_sync #(parameter integer STAGES = 2) (
    input wire clk,
    input wire arst_n,
    output wire rst_n
);
    wire [STAGES:0] chain;
    assign chain[0]=1'b1;
    genvar i;
    generate for(i=0;i<STAGES;i=i+1) begin : g_stage
        (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg q;
        always @(posedge clk or negedge arst_n) begin
            if(!arst_n) q<=1'b0;
            else q<=chain[i];
        end
        assign chain[i+1]=q;
    end endgenerate
    assign rst_n=chain[STAGES];
    initial if(STAGES<1) $fatal(1,"STAGES must be positive");
endmodule
