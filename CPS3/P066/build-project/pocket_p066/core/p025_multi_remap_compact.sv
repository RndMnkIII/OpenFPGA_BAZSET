// Capacity-only multi-title remapper; optimized equivalent of the generated table.
// Profile must be validated and frozen before any payload/runtime request.
module p025_multi_remap_compact(
 input logic [1:0] profile, input logic [26:0] vaddr, input logic [4:0] nbytes,
 output logic valid, output logic [1:0] bank, output logic [25:0] paddr
);
 logic [27:0] e,program_end,gfx_end;
 logic [25:0] small_base;
 logic [1:0] small_bank;
 always_comb begin
  e={1'b0,vaddr}+{23'b0,nbytes};
  program_end=profile==0?28'h1800000:28'h2000000;
  gfx_end=profile==2?28'h5000000:28'h4400000;
  small_base=profile==0?26'h0800000:profile==1?26'h2400000:26'h3000000;
  small_bank=profile==0?2'd2:2'd0;
  valid=0;bank=0;paddr=0;
  if(profile!=3 && nbytes!=0 && nbytes<=16) begin
   if(e<=28'h0080000) begin valid=1;bank=profile==0?2'd0:small_bank;paddr=(profile==0?26'h2400000:small_base)+26'(vaddr);end
   else if(vaddr>=27'h0080000 && e<=28'h0100000) begin valid=1;bank=profile==0?2'd0:small_bank;paddr=(profile==0?26'h2400000:small_base)+26'(vaddr);end
   else if(vaddr>=27'h0100000 && e<=28'h0180000) begin valid=1;bank=profile==0?2'd0:small_bank;paddr=(profile==0?26'h2400000:small_base)+26'(vaddr);end
   else if(vaddr>=27'h0800000 && e<=28'h1000000) begin valid=1;bank=2'd0;paddr=(profile==2?26'h3200000:26'h2e00000)+26'(vaddr-27'h0800000);end
   else if(vaddr>=27'h1000000 && e<=program_end) begin valid=1;bank=profile==0?2'd0:2'd1;paddr=(profile==0?26'h3600000:26'h0000000)+26'(vaddr-27'h1000000);end
   else if(vaddr>=27'h2000000 && e<=gfx_end) begin valid=1;bank=0;paddr=26'(vaddr-27'h2000000);end
   else if(vaddr>=27'h7000000 && e<=28'h7800000) begin valid=1;bank=profile==2?2'd2:2'd0;paddr=(profile==2?26'h0000000:26'h2600000)+26'(vaddr-27'h7000000);end
   else if(vaddr>=27'h7800000 && e<=28'h7880000) begin valid=1;bank=2'd0;paddr=(profile==0?26'h2400000:small_base)+26'h0180000+26'(vaddr-27'h7800000);end
  end
 end
endmodule
