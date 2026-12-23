// P516-like program PSRAM1; 46MiB SDR graphics, 16MiB PSRAM2 graphics, 2MiB SD. Direct shadow.
// Independent P517 feasibility prototype. No production/Quartus integration.
// Profile3 RAW only. Legacy profiles 0..2 use exact P516 mapper.
// SD is a distinct endpoint, never a physical bank code.
module p517_runtime_map(
 input logic [1:0] profile,input logic p2_si,input logic pp_enable,hot_upper,
 input logic runtime_active,backend_req,backend_ready,backend_wr,fault,
 input logic [2:0] backend_owner,input logic [26:0] backend_addr,
 input logic [5:0] nbytes,
 output logic mapped,phys_req,sd_req,pair_physical,map_fault,
 output logic [1:0] phys_bank,output logic [25:0] phys_addr,
 output logic [20:0] sd_offset,output logic [31:0] sd_file_offset
);
 logic legacy_mapped,legacy_req,legacy_pair,legacy_fault;
 logic [1:0] legacy_bank;logic [25:0] legacy_addr;
 logic [25:0] legacy_actual;
 logic legacy_pp_ok;
 p025_multi_remap_compact old(.profile,.hot_layout(pp_enable),.hot_upper,.vaddr(backend_addr),.nbytes(nbytes[4:0]),.valid(legacy_mapped),.bank(legacy_bank),.paddr(legacy_actual));
 assign legacy_pp_ok=(backend_addr[26:24]!=3'd6)||(pp_enable&&backend_owner==3'd2&&!backend_wr);
 assign legacy_pair=(backend_owner==0||backend_owner==4)&&legacy_bank==0&&!backend_addr[4]&&legacy_mapped;
 assign legacy_addr={legacy_actual[25:1],legacy_pair};
 assign legacy_req=backend_req&&runtime_active&&backend_ready&&legacy_mapped&&legacy_pp_ok&&!fault;
 assign legacy_fault=backend_req&&runtime_active&&backend_ready&&(!legacy_mapped||!legacy_pp_ok)&&!fault;
 logic [27:0] a;
 logic cold;logic [1:0] cold_slot;
 p519_sd_regions cold_map(.profile,.p2_si,.region(backend_addr[25:21]-5'd16),.cold,.slot(cold_slot));
 logic span_valid,sd_sel;
 logic [25:0] actual_addr;
 assign a={1'b0,backend_addr};
 
 assign span_valid=(nbytes==16 && backend_addr[3:0]==0)||(nbytes==32 && backend_addr[4:0]==0);
 // P728: parallel page decode for profile3. Each region has 512 KiB
 // alignment. Low 19 bits pass through unchanged on physical mappings.
 wire [7:0] p3_page=backend_addr[26:19];
 wire p3_en=runtime_active&&!pp_enable&&span_valid&&backend_owner<=4;
 wire p3_small=p3_en&&((p3_page==0&&backend_owner==3&&!backend_wr)||
      (p3_page>=1&&p3_page<3&&(backend_owner==3||(backend_owner==4&&!backend_wr))));
 wire p3_shadow=p3_en&&p3_page>=16&&p3_page<32&&((backend_owner==0&&!backend_wr)||backend_owner==2);
 wire p3_prog=p3_en&&p3_page>=32&&p3_page<64&&backend_owner==3&&!backend_wr;
 wire p3_prog_ps1=p3_prog&&p3_page>=36;
 wire p3_gfx=p3_en&&p3_page>=64&&p3_page<192&&!backend_wr&&(backend_owner==1||backend_owner==2||backend_owner==3);
 wire p3_gfx_sd=p3_gfx&&cold;
 wire p3_gfx_ph=p3_gfx&&!cold;
 wire p3_gfx_ps1=1'b0;
 wire p3_gfx_ps2=p3_gfx_ph&&((p3_page>=112&&p3_page<132)||(p3_page>=172&&p3_page<176));
 wire p3_chr=p3_en&&p3_page>=224&&p3_page<240&&((backend_owner==0&&!backend_wr)||backend_owner==2);
 wire p3_snap=p3_en&&p3_page==240&&backend_owner==2;
 wire p3_valid=p3_small||p3_shadow||p3_prog||p3_gfx||p3_chr||p3_snap;
 wire p3_physical=p3_valid&&!p3_gfx_sd;
 // P752: the 2MiB region translation is independent of access permission.
 // Decode the five high physical bits from the six-bit virtual region,
 // then qualify once. All ordinary regions preserve the low page bits.
 function automatic [4:0] translate_region(input [5:0] region);
   case(region)
     6'd16, 6'd43: translate_region=5'd0;
     6'd9, 6'd17: translate_region=5'd1;
     6'd10, 6'd18: translate_region=5'd2;
     6'd11, 6'd19, 6'd28: translate_region=5'd3;
     6'd8, 6'd12, 6'd29: translate_region=5'd4;
     6'd13, 6'd21, 6'd30: translate_region=5'd5;
     6'd14, 6'd22, 6'd31: translate_region=5'd6;
     6'd15, 6'd23, 6'd32: translate_region=5'd7;
     6'd24: translate_region=5'd8;
     6'd33: translate_region=5'd9;
     6'd34: translate_region=5'd10;
     6'd35: translate_region=5'd11;
     6'd36: translate_region=5'd12;
     6'd37: translate_region=5'd13;
     6'd38: translate_region=5'd14;
     6'd39: translate_region=5'd15;
     6'd40, 6'd47: translate_region=5'd16;
     6'd20, 6'd41: translate_region=5'd17;
     6'd26, 6'd42: translate_region=5'd18;
     6'd25: translate_region=5'd19;
     6'd27, 6'd44: translate_region=5'd20;
     6'd45: translate_region=5'd21;
     6'd46: translate_region=5'd22;
     6'd4: translate_region=5'd23;
     6'd5: translate_region=5'd24;
     6'd6: translate_region=5'd25;
     6'd7: translate_region=5'd26;
     6'd56: translate_region=5'd27;
     6'd57: translate_region=5'd28;
     6'd58: translate_region=5'd29;
     6'd59: translate_region=5'd30;
     6'd0, 6'd60: translate_region=5'd31;
     default: translate_region=5'd0;
   endcase
 endfunction
 wire [4:0] region_phys=translate_region(p3_page[7:2]);
 wire [6:0] p3_translated={region_phys,(p3_snap ? 2'b11 : p3_page[1:0])}
                           & {7{p3_physical}};
 // P1056: all translations preserve bits [18:1]; qualify this common
 // lane once after the independent high decode. Pair/bit0 is unaffected.
 logic [25:0] raw_phys_addr;
 logic low_addr_enable;
 always_comb begin
  low_addr_enable=legacy_mapped;
  mapped=legacy_mapped;phys_req=legacy_req;pair_physical=legacy_pair;map_fault=legacy_fault;
  phys_bank=legacy_bank;raw_phys_addr=legacy_addr;sd_req=0;sd_offset=0;sd_file_offset=0;
  actual_addr=0;sd_sel=0;
  if(profile==3)begin
   low_addr_enable=p3_physical;
   mapped=p3_valid;
   phys_bank={p3_gfx_ps2,p3_prog_ps1||p3_gfx_ps1};
   actual_addr={p3_translated,(backend_addr[18:0]&{19{p3_physical}})};
   sd_sel=p3_gfx_sd;
   if(p3_gfx_sd)sd_offset=backend_addr[20:0];
   pair_physical=!backend_addr[4]&&((backend_owner==0&&(p3_shadow||p3_chr))||(backend_owner==4&&p3_small));
   raw_phys_addr={actual_addr[25:1],pair_physical};
   phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!sd_sel&&!fault;
   sd_req=backend_req&&runtime_active&&backend_ready&&mapped&&sd_sel&&!fault;
   map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
   end else if(cold && a>=28'h2000000 && a<(profile==2?28'h5000000:28'h4400000))begin
     mapped=span_valid&&!backend_wr;phys_req=0;pair_physical=0;
     sd_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
     map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end else if(profile==0 && !p2_si && a>=28'h3e00000 && a<28'h4200000)begin
    // P1138 NG regions 15/16 are resident, but retain the old cold
    // read-only aligned 16/32-byte permission and non-paired contract.
    // Runtime adapter issues exactly 16 bytes; 32-byte mapper shape is
    // retained for interface parity, not a new multi-beat transaction.
    low_addr_enable=1'b1;
    mapped=span_valid&&!backend_wr;pair_physical=0;phys_bank=0;
    raw_phys_addr={backend_addr[25:21]-5'd16,backend_addr[20:1],1'b0};
    phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
    map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end else if(profile==0 && p2_si && a>=28'h4200000 && a<28'h4400000)begin
    low_addr_enable=1'b1;
    // P921 Red Earth only. Move region17 to bank2 and reuse its SDR space.
    mapped=span_valid&&!backend_wr;pair_physical=0;phys_bank=2;
    raw_phys_addr=26'(a-28'h4200000);
    phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
    map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end else if(profile==0 && p2_si && a>=28'h6200000 && a<28'h6400000)begin
    low_addr_enable=1'b1;
    mapped=span_valid&&pp_enable&&backend_owner==2&&!backend_wr;
    pair_physical=0;phys_bank=0;raw_phys_addr=26'h2200000+26'(a-28'h6200000);
    phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
    map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end else if(profile==2 && p2_si && a>=28'h1000000 && a<28'h1100000)begin
    // P1270 SI-only: hot 1 MiB of SH-2 code in SDRAM instead of slow PSRAM1.
    low_addr_enable=1'b1;
    mapped=span_valid&&!backend_wr&&backend_owner==3;pair_physical=0;phys_bank=0;
    raw_phys_addr=26'h1100000+26'(a-28'h1000000);
    phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
    map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end else if(profile==2 && p2_si && a>=28'h3100000 && a<28'h3200000)begin
    // P1270 SI-only: the displaced, never-observed graphics 1 MiB in PSRAM2.
    low_addr_enable=1'b1;
    mapped=span_valid&&!backend_wr;pair_physical=0;phys_bank=2;
    raw_phys_addr=26'h0800000+26'(a-28'h3100000);
    phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
    map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end else if(profile==2 && p2_si && a>=28'h4400000 && a<28'h4800000)begin
    low_addr_enable=1'b1;
    // P916 SI-only: two 2 MiB graphics regions move to PSRAM2 above tail.
    mapped=span_valid&&!backend_wr;pair_physical=0;
    phys_bank=2;raw_phys_addr=26'h0400000+26'(a-28'h4400000);
    phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
    map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end else if(profile==2 && p2_si && a>=28'h6200000 && a<28'h6600000)begin
    low_addr_enable=1'b1;
    // Hot scale extension, immutable VDMA-only. Original PP first 2MiB
    // remains at 62MiB, remaining 4MiB occupies vacated SDRAM regions.
    mapped=span_valid&&pp_enable&&backend_owner==2&&!backend_wr;
    pair_physical=0;phys_bank=0;raw_phys_addr=26'h2400000+26'(a-28'h6200000);
    phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&!fault;
    map_fault=backend_req&&runtime_active&&backend_ready&&!mapped&&!fault;
  end
  phys_addr={raw_phys_addr[25:19],(backend_addr[18:1]&{18{low_addr_enable}}),raw_phys_addr[0]};
 end
endmodule

// Loader writes all but the SD tail; on_sd=1 means no physical write.
// Tail data must be checked against exact immutable file identity and CRC before release.
// offset excludes 32-byte header.
module p517_stream_map(input logic [1:0] profile,input logic p2_si,input logic hot_layout,input logic [31:0] offset,
 output logic valid,on_sd,output logic [1:0] bank,output logic [25:0] paddr,output logic [31:0] sd_file_offset);
 logic cold;logic [1:0] cold_slot;
 wire [31:0] gfx=offset-(profile==0?32'h00880000:32'h01080000);
 p519_sd_regions cold_map(.profile,.p2_si,.region(gfx[25:21]),.cold,.slot(cold_slot));
 logic legacy_valid;logic [1:0] legacy_bank;logic [25:0] legacy_addr;
 p025_stream_map old(.profile,.hot_layout,.offset,.valid(legacy_valid),.bank(legacy_bank),.paddr(legacy_addr));
 // P1056 common 512 KiB offset lane; preserve legacy invalid output.
 logic [25:0] raw_paddr;
 always_comb begin
  valid=legacy_valid;bank=legacy_bank;raw_paddr=legacy_addr;on_sd=0;sd_file_offset=0;
  if(profile==3)begin
   valid=!hot_layout&&offset[3:0]==0&&offset<32'h05080000;
   bank=0;raw_paddr=0;
   if(valid)begin
    if(offset<32'h00080000)raw_paddr=26'h3e00000+26'(offset);
    else if(offset<32'h00280000)begin bank=0;raw_paddr=26'h0800000+26'(offset-32'h00080000);end
    else if(offset<32'h01080000)begin bank=1;raw_paddr=26'(offset-32'h00080000);end
    else if(offset>=32'h01880000&&offset<32'h01a80000)begin bank=0;raw_paddr={5'd17,gfx[20:0]};end
    else if(offset>=32'h02280000&&offset<32'h02480000)begin bank=0;raw_paddr={5'd19,gfx[20:0]};end
    else if(offset>=32'h04680000&&offset<32'h04880000)begin bank=2;raw_paddr={5'd0,gfx[20:0]};end
    else if(offset<32'h02280000)raw_paddr=26'(offset-32'h01080000);
    else if(offset<32'h02880000)begin
     case(gfx[25:21]) 5'd9:raw_paddr={5'd17,gfx[20:0]};5'd10:raw_paddr={5'd18,gfx[20:0]};default:raw_paddr={5'd20,gfx[20:0]};endcase
    end else if(offset<32'h03280000)begin bank=2;raw_paddr=26'(offset-32'h02280000);end
    else if(offset<32'h04e80000)raw_paddr=26'(offset-32'h02080000);
    else raw_paddr={5'd16,gfx[20:0]};
   end
  end
  if(profile==2 && p2_si && offset[3:0]==0)begin
    if(offset>=32'h00080000 && offset<32'h00180000)begin
      valid=1;bank=0;raw_paddr=26'h1100000+26'(offset-32'h00080000);
    end else if(offset>=32'h02180000 && offset<32'h02280000)begin
      valid=1;bank=2;raw_paddr=26'h0800000+26'(offset-32'h02180000);
    end else if(offset>=32'h03480000 && offset<32'h03880000)begin
      valid=1;bank=2;raw_paddr=26'h0400000+26'(offset-32'h03480000);
    end else if(hot_layout && offset>=32'h04280000 && offset<32'h04680000)begin
      valid=1;bank=0;raw_paddr=26'h2400000+26'(offset-32'h04280000);
    end
  end
  if(profile==0 && p2_si && offset[3:0]==0)begin
    if(offset>=32'h02a80000 && offset<32'h02c80000)begin
      valid=1;bank=2;raw_paddr=26'(offset-32'h02a80000);
    end else if(hot_layout && offset>=32'h02e80000 && offset<32'h03080000)begin
      valid=1;bank=0;raw_paddr=26'h2200000+26'(offset-32'h02e80000);
    end
  end
  if(valid && offset>=(profile==0?32'h00880000:32'h01080000) &&
     gfx<(profile==3?32'h04000000:profile==2?32'h03000000:32'h02400000) && cold)begin
    on_sd=1;bank=0;raw_paddr=0;sd_file_offset=offset+32;
  end

  paddr={raw_paddr[25:19],(offset[18:0]&{19{!on_sd&&(profile!=3||valid)}})};
 end
endmodule

// Independent readback map: 512KiB segment decoder (not the write-side comparator).
module p517_readback_map(input logic [1:0] profile,input logic p2_si,input logic hot_layout,input logic [31:0] offset,
 output logic valid,on_sd,output logic [1:0] bank,output logic [25:0] paddr,output logic [31:0] sd_file_offset);
 logic cold;logic [1:0] cold_slot;
 wire [31:0] gfx=offset-(profile==0?32'h00880000:32'h01080000);
 p519_sd_regions cold_map(.profile,.p2_si,.region(gfx[25:21]),.cold,.slot(cold_slot));
 logic legacy_valid;logic [1:0] legacy_bank;logic [25:0] legacy_addr;
 logic [12:0] page;
 logic [6:0] translated_page;
 p025_readback_map old(.profile,.hot_layout,.offset,.valid(legacy_valid),.bank(legacy_bank),.paddr(legacy_addr));
 // P1056 common 512 KiB offset lane; independent readback validation.
 logic [25:0] raw_paddr;
 always_comb begin
  valid=legacy_valid;bank=legacy_bank;raw_paddr=legacy_addr;on_sd=0;sd_file_offset=0;
  page=offset[31:19];translated_page=0;
  if(profile==3)begin
   valid=!hot_layout&&offset[3:0]==0&&page<=13'd160;bank=0;raw_paddr=0;
   if(valid)begin
    if(page==0)translated_page=7'd124;
    else if(page<=13'd4)translated_page=7'd16+7'(page)-1;
    else if(page<=13'd32)begin bank=1;translated_page=7'(page)-1;end
    else if(page>=13'd49&&page<=13'd52)begin bank=0;translated_page=7'd68+{5'd0,gfx[20:19]};end
     else if(page>=13'd69&&page<=13'd72)begin bank=0;translated_page=7'd76+{5'd0,gfx[20:19]};end
    else if(page>=13'd141&&page<=13'd144)begin bank=2;translated_page={5'd0,gfx[20:19]};end
    else if(page<=13'd68)translated_page=7'(page)-33;
    else if(page<=13'd80)begin
      case(gfx[25:21]) 5'd9:translated_page=7'd68+{5'd0,gfx[20:19]};5'd10:translated_page=7'd72+{5'd0,gfx[20:19]};default:translated_page=7'd80+{5'd0,gfx[20:19]};endcase
    end else if(page<=13'd100)begin bank=2;translated_page=7'(page)-69;end
    else if(page<=13'd156)translated_page=7'(page)-65;
    else translated_page=7'd64+{5'd0,gfx[20:19]};
    if(!on_sd)raw_paddr={translated_page,offset[18:0]};
   end
  end
  if(profile==2 && p2_si && offset[3:0]==0)begin
    if(page>=13'd1 && page<13'd3)begin
      valid=1;bank=0;translated_page=7'(page)+7'd33;raw_paddr={translated_page,offset[18:0]};
    end else if(page>=13'd67 && page<13'd69)begin
      valid=1;bank=2;translated_page=7'(page)-7'd51;raw_paddr={translated_page,offset[18:0]};
    end else if(page>=13'd105 && page<13'd113)begin
      valid=1;bank=2;translated_page=7'(page)-7'd97;raw_paddr={translated_page,offset[18:0]};
    end else if(hot_layout && page>=13'd133 && page<13'd141)begin
      valid=1;bank=0;translated_page=7'(page)-7'd61;raw_paddr={translated_page,offset[18:0]};
    end
  end
  if(profile==0 && p2_si && offset[3:0]==0)begin
    if(page>=13'd85 && page<13'd89)begin
      valid=1;bank=2;translated_page=7'(page)-7'd85;raw_paddr={translated_page,offset[18:0]};
    end else if(hot_layout && page>=13'd93 && page<13'd97)begin
      valid=1;bank=0;translated_page=7'(page)-7'd25;raw_paddr={translated_page,offset[18:0]};
    end
  end
  if(valid && offset>=(profile==0?32'h00880000:32'h01080000) &&
     gfx<(profile==3?32'h04000000:profile==2?32'h03000000:32'h02400000) && cold)begin
    on_sd=1;bank=0;raw_paddr=0;sd_file_offset=offset+32;
  end

  paddr={raw_paddr[25:19],(offset[18:0]&{19{valid&&!on_sd}})};
 end
endmodule

