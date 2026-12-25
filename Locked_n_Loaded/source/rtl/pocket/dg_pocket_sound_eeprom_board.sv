// Exact Dragon Gun EEPROM CPU-pin wrapper with narrow host save interface.
module dg_pocket_sound_eeprom_board #(parameter integer CLK_HZ=28000000)(
 input wire clk,reset,cold_reset,cpu_wr,input wire [7:0] wdata,output wire [7:0] rdata,
 input wire stage_begin,stage_we,input wire [5:0] stage_addr,input wire [15:0] stage_data,
 input wire restore_commit,output wire restore_ready,restore_accepted,
 input wire [5:0] snapshot_addr,output wire [15:0] snapshot_word,
 output wire [31:0] revision,input wire save_commit,input wire [31:0] saved_revision,
 output wire dirty
);
 reg [2:0] pins;
 wire do_bit;
 always @(posedge clk)begin
  if(reset)pins<=0;else if(cpu_wr)pins<=wdata[2:0];
 end
 assign rdata={7'h7f,do_bit};
 dg_pocket_sound_eeprom93c46 #(.CLK_HZ(CLK_HZ)) ee(
 .clk(clk),.rst(reset),.cold_reset(cold_reset),.cs(pins[2]),.sk(pins[1]),.di(pins[0]),.do_out(do_bit),
 .stage_begin(stage_begin),.stage_we(stage_we),.stage_addr(stage_addr),.stage_data(stage_data),
 .restore_commit(restore_commit),.restore_ready(restore_ready),.restore_accepted(restore_accepted),
 .snapshot_addr(snapshot_addr),.snapshot_word(snapshot_word),.revision(revision),
 .save_commit(save_commit),.saved_revision(saved_revision),.dirty_clr(1'b0),.dirty(dirty),
 .dbg_state(),.dbg_busy(),.dbg_wen());
endmodule
