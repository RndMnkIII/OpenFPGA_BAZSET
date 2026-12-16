// P005 optional combinational address selector. No pipeline latency.
module dg_pocket_arm_addr_p005(
 input wire execute,fetch_abort,
 input wire [3:0] sel,
 input wire [31:0] pc,pc_plus4,alu_out,alu_out_pc_filtered,interrupt_vector,rn,address,
 output wire [31:0] next_address);
 // All three MTRANS +4 paths are mutually exclusive.
 wire [31:0] inc_source = sel==4'd5 ? address : sel==4'd6 ? alu_out : rn;
 wire [31:0] mtrans_plus4 = inc_source + 32'd4;
 // Explicit disjoint selects avoid nested priority logic for the remaining choices.
 wire take_pc = execute ? sel==4'd3 : fetch_abort;
 wire take_pc4 = execute ? sel==4'd0 : !fetch_abort;
 wire take_alu = execute && sel==4'd1;
 wire take_vector = execute && sel==4'd2;
 wire take_rn = execute && sel==4'd4;
 wire take_mtrans = execute && sel>=4'd5;
 assign next_address = ({32{take_pc}} & pc)
                      |({32{take_pc4}} & pc_plus4)
                      |({32{take_alu}} & alu_out_pc_filtered)
                      |({32{take_vector}} & interrupt_vector)
                      |({32{take_rn}} & rn)
                      |({32{take_mtrans}} & mtrans_plus4);
endmodule
