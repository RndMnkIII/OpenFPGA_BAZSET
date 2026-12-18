module p522_dynamic_mode(
 input logic clk,rst,
 input logic table_write,
 input logic [7:0] table_word,
 input logic [31:0] table_data,
 input logic boot_complete,
 output logic dynamic_mode,
 output logic mode_valid,
 output logic mixed_mode
);
 logic seen_dynamic,seen_legacy,seen_size,invalid_dynamic;
 logic [4:0] slot_index;
 wire id_write=table_write&&table_word[7:6]==0&&!table_word[0];
 wire len_write=table_write&&table_word[7:6]==0&&table_word[0];
 wire [4:0] index=table_word[5:1];
 wire legacy=table_data>=103&&table_data<=118;
 always_ff @(posedge clk)begin
  if(rst)begin seen_dynamic<=0;seen_legacy<=0;seen_size<=0;invalid_dynamic<=0;slot_index<=0;dynamic_mode<=0;mode_valid<=0;mixed_mode<=0;end
  else if(!mode_valid)begin
   if(id_write&&legacy)seen_legacy<=1;
   if(id_write&&table_data==119)begin
    if(seen_dynamic&&slot_index!=index)invalid_dynamic<=1;
    else begin seen_dynamic<=1;slot_index<=index;end
   end
   if(id_write&&seen_dynamic&&slot_index==index&&table_data!=119)invalid_dynamic<=1;
   // Seed is absent and must announce zero size; reject a pre-existing seed.
   if(len_write&&seen_dynamic&&slot_index==index)begin seen_size<=1;if(table_data!=0)invalid_dynamic<=1;end
   // Existing APF boot ordering: all table writes complete before 008F.
   if(boot_complete)begin
    mode_valid<=1;mixed_mode<=seen_dynamic&&(seen_legacy||invalid_dynamic||!seen_size||table_write);
    dynamic_mode<=seen_dynamic&&!seen_legacy&&!invalid_dynamic&&seen_size&&!table_write;
   end
  end
 end
endmodule
