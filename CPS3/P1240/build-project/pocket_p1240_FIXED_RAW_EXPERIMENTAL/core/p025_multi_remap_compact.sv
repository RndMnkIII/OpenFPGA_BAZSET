// Exact parallel legacy map. All regions are 512KiB aligned; the low 19
// address bits are invariant on any accepted request.
module p025_multi_remap_compact(
 input logic [1:0] profile, input logic hot_layout,hot_upper, input logic [26:0] vaddr, input logic [4:0] nbytes,
 output logic valid, output logic [1:0] bank, output logic [25:0] paddr
);
 wire [7:0] page=vaddr[26:19];
 wire [4:0] low_sum={1'b0,vaddr[3:0]}+nbytes;
 wire page_cross=(&vaddr[18:4])&&(low_sum>5'd16);
 function automatic logic fits(input logic [7:0] p,input logic carry,input logic [7:0] limit);
  fits=(p<limit)&&(!carry||p<limit-8'd1);
 endfunction
 wire enable_map=profile!=3&&nbytes!=0&&nbytes<=16;
 wire r_small=enable_map&&(fits(page,page_cross,8'd1)||(page>=8'd1&&fits(page,page_cross,8'd2))||(page>=8'd2&&fits(page,page_cross,8'd3)));
 wire r_shadow=enable_map&&page>=8'd16&&fits(page,page_cross,8'd32);
 wire r_p1hot=enable_map&&profile==1&&hot_layout&&page>=8'd32&&fits(page,page_cross,8'd48);
 wire r_program=enable_map&&page>=8'd32&&(profile==0?fits(page,page_cross,8'd48):fits(page,page_cross,8'd64))&&!(profile==1&&hot_layout&&page<8'd48);
 wire r_tail=enable_map&&profile==2&&page>=8'd152&&fits(page,page_cross,8'd160);
 wire r_gfx=enable_map&&page>=8'd64&&(profile==2?fits(page,page_cross,8'd152):fits(page,page_cross,8'd136));
 wire r_pp=enable_map&&page>=8'd192&&fits(page,page_cross,8'd196);
 wire r_c2lo=enable_map&&profile==2&&page>=8'd224&&fits(page,page_cross,8'd232);
 wire r_c2hi=enable_map&&profile==2&&page>=8'd232&&fits(page,page_cross,8'd240);
 wire r_char=enable_map&&profile!=2&&page>=8'd224&&fits(page,page_cross,8'd240);
 wire r_snapshot=enable_map&&page>=8'd240&&fits(page,page_cross,8'd241);
 wire [6:0] pg=page[6:0];
 wire [6:0] small_base=(profile==2)?7'd96:7'd72;
 wire [6:0] translated=
   ({7{r_small}} & (small_base+pg)) |
   ({7{r_shadow}} & (pg+(profile==2?7'd84:7'd76))) |
   ({7{r_p1hot}} & (pg+7'd76)) |
   ({7{r_program}} & (pg+(profile==0?7'd76:7'd96))) |
   ({7{r_tail}} & (pg-7'd24)) |
   ({7{r_gfx}} & (pg-7'd64)) |
   ({7{r_pp}} & (pg-7'd68)) |
   ({7{r_c2lo}} & (pg-7'd8)) |
   ({7{r_c2hi}} & (pg-7'd116)) |
   ({7{r_char}} & (pg-7'd20)) |
   ({7{r_snapshot}} & (small_base+pg-7'd109));
 assign valid=r_small||r_shadow||r_p1hot||r_program||r_tail||r_gfx||r_pp||r_c2lo||r_c2hi||r_char||r_snapshot;
 assign bank={r_tail,r_program&&profile!=0};
 assign paddr={translated,vaddr[18:0]&{19{valid}}};
endmodule


