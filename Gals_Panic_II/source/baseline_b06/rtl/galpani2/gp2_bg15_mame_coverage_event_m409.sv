// M409 source-only probe: reproduce MAME BG15 accepted write -> 256x256
// girl coverage pixel mapping. Not selected/integrated in current RBF.
// Caller must prove native decoder task/parameter/dest match. No fabricated MCU reply.
// Byte-partial writes require actual post-merge pixel, never guess from bus lanes.
module gp2_bg15_mame_coverage_event_m409(
 input wire clk,reset,active,pending,task_param_match,
 input wire width_256,height_256,
 input wire sub_as_n,sub_dtack_n,sub_rw_n,
 input wire[23:1]sub_word_addr,
 input wire[23:0]decode_dest_byte,
 input wire[1:0]byte_enable,
 input wire[15:0]write_data,merged_data,
 input wire merged_valid,
 output reg accepted_event=0,partial_unresolved=0,
 output reg[15:0]coverage_pixel=0,
 output reg pixel_present=0,
 output reg[15:0]total_covered_writes=0
);
wire[23:0]addr={sub_word_addr,1'b0};
wire dest_region=decode_dest_byte>=24'h400000 && decode_dest_byte<24'h500000;
wire wr_region=addr>=24'h400000 && addr<24'h500000;
wire[23:0]delta=addr-decode_dest_byte;
// Real 512-word BG15 stride = 0x400 bytes; 256x256 picture uses x<256.
// Division/multiplication by powers of two are only wires in FPGA.
wire within_image=dest_region&&wr_region&&addr>=decode_dest_byte&&
 delta[23:18]==6'd0&&!delta[9]&&!delta[0];
wire enabled=active&&!reset&&pending&&task_param_match&&width_256&&height_256;
wire accepted=enabled&&!sub_as_n&&!sub_rw_n&&!sub_dtack_n&&
 (|byte_enable)&&within_image;
wire[15:0]final_pen=(byte_enable==2'b11)?write_data:merged_data;
reg served=0;
always @(posedge clk)begin
 accepted_event<=0;
 partial_unresolved<=0;
 if(reset||!active)begin
  served<=0;coverage_pixel<=0;pixel_present<=0;
  total_covered_writes<=0;
 end else if(sub_as_n)served<=0;
 else if(accepted&&!served)begin
  served<=1;
  if(byte_enable==2'b11||merged_valid)begin
   coverage_pixel<={delta[17:10],delta[8:1]};
   pixel_present<=(final_pen & 16'h7fff)>16'd1;
   accepted_event<=1;
   if(total_covered_writes!=16'hffff)
    total_covered_writes<=total_covered_writes+1'b1;
  end else partial_unresolved<=1;
 end
end
endmodule
