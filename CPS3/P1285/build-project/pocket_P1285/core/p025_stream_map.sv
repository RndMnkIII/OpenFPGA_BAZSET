// P520 direct page-index loader map, same physical locations as P519.
module p025_stream_map(input logic [1:0] profile,input logic hot_layout,input logic [31:0] offset,
 output logic valid,output logic [1:0] bank,output logic [25:0] paddr);
 logic [7:0] page;
 logic [6:0] phys_page;
 logic [7:0] prog_end,total;
 always_comb begin
  page=offset[26:19];
  prog_end=profile==0?8'd17:8'd33;
  total=profile==0?8'd89:profile==1?8'd105:8'd129;
  bank=0;phys_page=0;
  valid=offset[31:27]==0&&offset[3:0]==0;
  if(profile==3)begin
   valid=valid&&(page<(hot_layout?8'd163:8'd161));
   if(page==0)phys_page=7'd124;
   else if(page<33)begin bank=1;phys_page=7'(page-1);end
   else if(page<69)phys_page=7'(page-33);
   else if(page<101)begin bank=2;phys_page=7'(page-69);end
   else if(page<161)phys_page=7'(page-65);
   else phys_page=7'(page-39);
  end else begin
   valid=valid&&(page<(total+(hot_layout?8'd4:8'd0)));
   if(page==0)phys_page=profile==2?7'd96:7'd72;
   else if(page<prog_end)begin
    if(profile==0)phys_page=7'(page+107);
    else if(profile==1&&hot_layout&&page<17)phys_page=7'(page+107);
    else begin bank=1;phys_page=7'(page-1);end
   end else if(page>=total)phys_page=7'(page-total+124);
   else if(profile==2&&page>=121)begin bank=2;phys_page=7'(page-121);end
   else phys_page=7'(page-prog_end);
  end
  paddr={phys_page,offset[18:0]};
 end
endmodule

// Independently derived direct physical readback map. Intentionally avoids
// the write-side virtual translator so the verifier can detect map defects.
module p025_readback_map(input logic [1:0] profile,input logic hot_layout,input logic [31:0] offset,
 output logic valid,output logic [1:0] bank,output logic [25:0] paddr);
 logic [31:0] pe,lim,g;
 always_comb begin
  g=offset-32'h01080000;
  pe=profile==0?32'h00880000:32'h01080000;
  lim=(profile==0?32'h02c80000:profile==1?32'h03480000:32'h04080000)+(hot_layout?32'h00200000:32'd0);
  valid=profile!=3&&offset[3:0]==0&&offset<lim;
  bank=0;paddr=0;
  if(profile==3)begin
   valid=offset[3:0]==0&&offset<(hot_layout?32'h05180000:32'h05080000);
   if(valid)begin
    if(offset<32'h00080000)paddr=26'(offset+32'h03e00000);
    else if(offset<32'h01080000)begin bank=1;paddr=26'(offset-32'h00080000);end
    else if(g<32'h01200000)paddr=26'(g);
    else if(g<32'h02200000)begin bank=2;paddr=26'(g-32'h01200000);end
    else if(g<32'h04000000)paddr=26'(g-32'h01000000);
    else paddr=26'(g-32'h04000000+32'h03d00000);
   end
  end else if(valid)begin
   if(offset<32'h00080000)begin
    bank=0;
    paddr=26'(offset)+(profile==0?26'h2400000:profile==1?26'h2400000:26'h3000000);
   end else if(offset<pe)begin bank=(profile==0 || (profile==1 && hot_layout && offset<32'h00880000))?2'd0:2'd1;paddr=(bank==0?26'h3600000:26'd0)+26'(offset-32'h00080000);end
   else if(profile==1 && offset>=32'h03480000)begin bank=0;paddr=26'h3e00000+26'(offset-32'h03480000);end
   else if(profile==2 && offset>=32'h04080000)begin bank=0;paddr=26'h3e00000+26'(offset-32'h04080000);end
   else if(profile==2 && offset>=32'h03c80000)begin bank=2;paddr=26'(offset-32'h03c80000);end
   else if(profile==0 && offset>=32'h02c80000)begin bank=0;paddr=26'h3e00000+26'(offset-32'h02c80000);end
   else begin bank=0;paddr=26'(offset-pe);end
  end
 end
endmodule
