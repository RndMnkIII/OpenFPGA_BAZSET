// Pocket-only adapter: fixed-size ROM downloads contain zero padding after
// the legacy decrypt tables. Classify the complete exact 256-byte interval
// instead of the trailing bytes of the entire payload.
// Original Type1/Type2 datapaths and rad pipeline retained from
// source/rtl/SEGASYS1_PRGDEC.v; this module changes detection only.
module SEGASYS1_PRGDEC_POCKET(
 input wire clk,
 input wire mrom_m1,
 input wire [14:0] mrom_ad,
 output wire [7:0] mrom_dt,
 output wire [14:0] rad,
 input wire [7:0] rdt,
 input wire ROMCL,
 input wire [24:0] ROMAD,
 input wire [7:0] ROMDT,
 input wire ROMEN
);
 localparam [24:0] TABLE_START=25'h58400, TABLE_END=25'h58500;
 localparam [1:0] NONE=2'd0, TYPE1=2'd1, TYPE2=2'd2, INVALID=2'd3;
 wire in_table=ROMAD>=TABLE_START && ROMAD<TABLE_END;
 wire [7:0] offset=ROMAD[7:0];
 reg epoch_seen=0;
 reg [8:0] table_count=0;
 reg table_complete=0;
 reg table_fault=0;
 reg first_any=0,second_any=0;
 reg t1_invalid=0,t2_invalid=0,swap_invalid=0;
 reg [1:0] detected_mode=NONE;

 // Valid table writes are byte-ordered and bounded. Gating the legacy
 // ROM address decode by the exact interval also prevents upper aliases.
 wire table_accept=ROMEN&&in_table&&epoch_seen&&!table_complete&&!table_fault
                   && table_count=={1'b0,offset};
 wire [7:0] od0,od1;
 wire [14:0] dummy;
 SEGASYS1_DECT1 t1(clk,mrom_m1,mrom_ad,od0,rad,rdt,ROMCL,ROMAD,ROMDT,table_accept);
 SEGASYS1_DECT2 t2(clk,mrom_m1,mrom_ad,od1,dummy,rdt,ROMCL,ROMAD,ROMDT,table_accept);

 // The first half of a type1 table contains only bits A8 (the original
 // type1 datapath masks precisely those bits); the second half is absent
 // and zero-padded. The first half of type2 contains XOR bits 55 and the
 // second half contains permutation indices 0..23. All zero = no table.
 // Require exact ordered capture of both halves; ambiguous patterns fail
 // closed rather than silently selecting a potentially unrelated decoder.
 wire next_first_any=first_any||(!offset[7]&&ROMDT!=0);
 wire next_second_any=second_any||(offset[7]&&ROMDT!=0);
 wire next_t1_invalid=t1_invalid||(!offset[7]&&(ROMDT&8'h57)!=0);
 wire next_t2_invalid=t2_invalid||(!offset[7]&&(ROMDT&8'hAA)!=0);
 wire next_swap_invalid=swap_invalid||(offset[7]&&ROMDT>=8'd24);

 always @(posedge ROMCL) if(ROMEN) begin
  if(ROMAD==25'd0)begin
   epoch_seen<=1; table_count<=0; table_complete<=0; table_fault<=0;
   first_any<=0;second_any<=0;t1_invalid<=0;t2_invalid<=0;swap_invalid<=0;
   detected_mode<=NONE;
  end else if(!table_fault)begin
   if(in_table)begin
    if(!table_accept)begin table_fault<=1;detected_mode<=INVALID;end
    else begin
     table_count<=table_count+1'b1;
     first_any<=next_first_any;second_any<=next_second_any;
     t1_invalid<=next_t1_invalid;t2_invalid<=next_t2_invalid;swap_invalid<=next_swap_invalid;
     if(offset==8'hff)begin
      table_complete<=1;
      if(!next_first_any&&!next_second_any)detected_mode<=NONE;
      else if(next_first_any&&!next_second_any&&!next_t1_invalid)detected_mode<=TYPE1;
      else if(next_second_any&&!next_t2_invalid&&!next_swap_invalid)detected_mode<=TYPE2;
      else begin table_fault<=1;detected_mode<=INVALID;end
     end
    end
   end else if(!table_complete&&((ROMAD>=TABLE_END)||table_count!=0))begin
    // Out-of-range tail before seeing the entire table is malformed.
    // Short synthetic legacy tests that never reach the table use NONE.
    table_fault<=1;detected_mode<=INVALID;
   end
  end
 end
 assign mrom_dt=detected_mode==TYPE1 ? od0 :
                detected_mode==TYPE2 ? od1 :
                detected_mode==INVALID ? 8'hff : rdt;
endmodule

