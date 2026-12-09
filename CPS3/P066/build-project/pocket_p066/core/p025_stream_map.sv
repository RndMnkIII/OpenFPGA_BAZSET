// P025 payload stream offset to exact physical 16-byte block.
module p025_stream_map(input logic [1:0] profile,input logic [31:0] offset,
 output logic valid,output logic [1:0] bank,output logic [25:0] paddr);
 logic [31:0] prog_end,total;
 logic [26:0] virt;
 logic span_valid,physical_valid;
 always_comb begin
  prog_end=profile==0?32'h00880000:32'h01080000;
  total=prog_end+(profile==2?32'h03000000:32'h02400000);
  span_valid=profile!=3&&offset[3:0]==0&&offset<total;
  virt=0;
  if(offset<32'h00080000)virt=27'(offset);
  else if(offset<prog_end)virt=27'(offset-32'h00080000+32'h01000000);
  else if(offset<total)virt=27'(offset-prog_end+32'h02000000);
  valid=span_valid&&physical_valid;
 end
 p025_multi_remap_compact map(.profile,.vaddr(virt),.nbytes(5'd16),.valid(physical_valid),.bank,.paddr);
endmodule
// Independently derived direct physical readback map. Intentionally avoids
// the write-side virtual translator so the verifier can detect map defects.
module p025_readback_map(input logic [1:0] profile,input logic [31:0] offset,
 output logic valid,output logic [1:0] bank,output logic [25:0] paddr);
 logic [31:0] pe,lim;
 always_comb begin
  pe=profile==0?32'h00880000:32'h01080000;
  lim=profile==0?32'h02c80000:profile==1?32'h03480000:32'h04080000;
  valid=profile!=3&&offset[3:0]==0&&offset<lim;
  bank=0;paddr=0;
  if(valid)begin
   if(offset<32'h00080000)begin
    bank=0;
    paddr=26'(offset)+(profile==0?26'h2400000:profile==1?26'h2400000:26'h3000000);
   end else if(offset<pe)begin bank=profile==0?2'd0:2'd1;paddr=(profile==0?26'h3600000:26'h0)+26'(offset-32'h00080000);end
   else begin bank=0;paddr=26'(offset-pe);end
  end
 end
endmodule
