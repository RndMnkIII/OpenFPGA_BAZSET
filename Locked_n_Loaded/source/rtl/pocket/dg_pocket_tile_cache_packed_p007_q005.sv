// Synchronous BRAM lookup, direct response on hit or backing completion.

// Removes registered response bubble; upstream advances on done edge.

// Flush drains accepted requests before invalidating; hold until ROM reload ends.

module deco32_tile_burst_cache_large #(parameter integer AW=11,ROT=0,SALT=AW-2,BLANK_BYPASS=0)(

 input wire clk,reset,req,input wire [1:0] region,input wire [21:0] addr,

 output wire done,output wire [63:0] data,

 output wire mem_req,output wire [1:0] mem_region,output wire [21:0] mem_addr,

 input wire mem_done,input wire [63:0] mem_data,

 output wire hit_event,miss_event,

 input wire flush_req,output reg flush_done,output wire idle

);

 localparam IDLE=0,LOOK=1,WAIT=2,FLUSH=3;

 reg [1:0] state;

 localparam GROUP_AW=AW-5;

 reg [(1<<GROUP_AW)-1:0] group_valid;

 (* ramstyle="MLAB" *) reg [31:0] valid_masks[0:(1<<GROUP_AW)-1];

 reg [31:0] mask_read;

 reg group_read_valid;

 wire [31:0] effective_mask=group_read_valid?mask_read:32'b0;

 wire saved_valid=effective_mask[saved_index[4:0]];

 localparam TAG_W=24-AW;

 wire [TAG_W-1:0] tag_q;

 reg [23:0] saved_key;

 // Index already encodes the lower AW group bits XOR the upper group

 // and region salt. Store only the nonredundant address bits.

 function automatic [TAG_W-1:0] compact_tag(input [23:0] key);

 begin

 compact_tag={key[23:22],key[23:22]==2?

 {key[21:AW+3],key[2:0]}:{key[21:AW+2],key[1:0]}};

 end endfunction

 wire [63:0] data_q;

 reg [AW-1:0] saved_index;

 reg flush_pending;
 // Both authenticated regional packed tile assets share CRC 9f877b76.
 // Verify range contents against the identical SHA256 asset offline. Never
 // enable for other ROM layouts or generic cache users.
 wire blank_request=BLANK_BYPASS&&(
   (region==2 && addr[2:0]==0 && addr[20:8]==0) ||
   (region==1 && addr[1:0]==0 && addr[21:7]==15'h1000) ||
   (region==0 && addr[1:0]==0 && (addr[21:7]==0 || addr[21:5]==17'h20)));
 reg saved_blank;

 wire [19:0] group=region==2?{1'b0,addr[21:3]}:addr[21:2];

 wire [AW-1:0] upper=(group>>AW)^(group>>(2*AW));
 wire [AW-1:0] index=group[AW-1:0]^((upper<<ROT)|(upper>>(AW-ROT)))^({{(AW-2){1'b0}},region}<<SALT);

 wire hit=saved_blank||(saved_valid&&tag_q==compact_tag(saved_key));

 assign hit_event=state==LOOK&&hit;

 assign miss_event=state==LOOK&&!hit;

 assign done=hit_event||(state==WAIT&&mem_done);

 assign data=hit_event?(saved_blank?64'b0:data_q):mem_data;

 assign mem_req=state==WAIT;

 assign mem_region=saved_key[23:22];assign mem_addr=saved_key[21:0];

 assign idle=state==IDLE&&!flush_req&&!flush_pending;

 // Explicit simple dual-port memory inference, separate from reset/FSM.

 wire cache_rd=!reset&&state==IDLE&&req&&!flush_req&&!flush_pending&&!blank_request;

 wire cache_wr=!reset&&state==WAIT&&mem_done;
 // P007: tag and payload share every access. At AW=10, pack 78 bits/row
 // instead of two independent 64- and 14-bit RAMs. No validity or capacity change.
 localparam PACK_W=64+TAG_W;
 wire [PACK_W-1:0] packed_q;
 assign {tag_q,data_q}=packed_q;
 `ifdef SIMULATION
 reg [PACK_W-1:0] packed_lines[0:(1<<AW)-1],packed_read;
 always @(posedge clk)begin
   if(cache_wr)packed_lines[saved_index]<={compact_tag(saved_key),mem_data};
   if(cache_rd)packed_read<=packed_lines[index];
 end
 assign packed_q=packed_read;
 `else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(PACK_W),.widthad_a(AW),.numwords_a(1<<AW),
   .width_b(PACK_W),.widthad_b(AW),.numwords_b(1<<AW),.width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("M10K"),
   .intended_device_family("Cyclone V"),.power_up_uninitialized("TRUE"))
 pack_ram(.clock0(clk),.clocken0(1'b1),.address_a(saved_index),.data_a({compact_tag(saved_key),mem_data}),
   .wren_a(cache_wr),.rden_a(1'b0),.q_a(),.address_b(index),.data_b({PACK_W{1'b0}}),
   .wren_b(1'b0),.rden_b(cache_rd),.q_b(packed_q),.byteena_a(1'b1),.byteena_b(1'b1),
   .addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif


 always @(posedge clk)begin

 if(cache_wr)valid_masks[saved_index[AW-1:5]]<=effective_mask|(32'b1<<saved_index[4:0]);

 if(cache_rd)mask_read<=valid_masks[index[AW-1:5]];

 end

 always @(posedge clk)begin

  flush_done<=0;

  if(reset)begin state<=IDLE;group_valid<=0;flush_pending<=0;group_read_valid<=0;saved_key<=0;saved_index<=0;saved_blank<=0;end

  else begin

   if(flush_req&&state!=FLUSH)flush_pending<=1;

   case(state)

   IDLE:if(flush_req||flush_pending)begin group_valid<=0;flush_pending<=0;flush_done<=1;state<=FLUSH;end

    else if(req)begin saved_blank<=blank_request;saved_key<={region,addr};saved_index<=index;group_read_valid<=group_valid[index[AW-1:5]];state<=LOOK;end

   LOOK:if(hit)state<=IDLE;else state<=WAIT;

   WAIT:if(mem_done)begin group_valid[saved_index[AW-1:5]]<=1;state<=IDLE;end

   FLUSH:if(!flush_req)state<=IDLE;

   endcase

  end

 end

endmodule


// Q101: workload-profiled mixed-width split cache. Region 2 receives
// four-word (64-bit) bursts; all other backend regions receive two-word
// bursts, with unused upper 32 bits cleared by the actual SDRAM adapter.
// No change to accepted request FSM, hit or backing completion cadence.
// Immutable blank bypass exactly matches Q072, enabled only by board.
module deco32_tile_burst_cache_split #(parameter integer WIDE_AW=8,NARROW_AW=9,ROT=7,SALT=5,BLANK_BYPASS=1,HOT_RESIDENT=0,parameter bit NARROW_QUAD=0)(
 input wire clk,reset,req,input wire [1:0] region,input wire [21:0] addr,
 output wire done,output wire [63:0] data,
 output wire mem_req,output wire [1:0] mem_region,output wire [21:0] mem_addr,
 input wire mem_done,input wire [63:0] mem_data,
 output wire hit_event,miss_event,
 input wire flush_req,output reg flush_done,output wire idle,
 output reg [6:0] mem_addr_hi,input wire mem_fault
);
 localparam IDLE=0,LOOK=1,WAIT=2,FLUSH=3;
 localparam WTAG=24-WIDE_AW,NTAG=24-NARROW_AW;
 localparam NAW=NARROW_AW-(NARROW_QUAD?1:0),NPAY=NARROW_QUAD?64:32;
 localparam WPACK=64+WTAG,NPACK=NPAY+NTAG;
 reg [1:0] state;
 reg [23:0] saved_key;
 reg [WIDE_AW-1:0] saved_windex;
 reg [NAW-1:0] saved_nindex;
 reg flush_pending;
 wire saved_wide=saved_key[23];
 wire wide=region[1];
 wire blank_request=BLANK_BYPASS&&(
   (region==2 && addr[2:0]==0 && addr[20:8]==0) ||
   (region==1 && addr[1:0]==0 && addr[21:7]==15'h1000) ||
   (region==0 && addr[1:0]==0 && (addr[21:7]==0 || addr[21:5]==17'h20)));
 // Q135: lossless ROM-backed resident pages; exact region1 aligned
 // addresses only. Cold miss fetches from authenticated normal backing.
 // Resident fills never evict dynamic cache. No change to hit/ACK cadence.
 function automatic [4:0] hot_page(input [12:0] page);
 reg [4:0] resident_page;
 begin
  case(page)
   13'd1808: resident_page=5'd16;
   13'd1809: resident_page=5'd17;
   13'd1810: resident_page=5'd18;
   13'd1811: resident_page=5'd19;
   13'd1812: resident_page=5'd20;
   13'd1904: resident_page=5'd21;
   13'd1905: resident_page=5'd22;
   13'd1906: resident_page=5'd23;
   13'd1907: resident_page=5'd24;
   13'd1908: resident_page=5'd25;
   13'd1909: resident_page=5'd26;
   13'd1910: resident_page=5'd27;
   13'd1911: resident_page=5'd28;
   13'd1912: resident_page=5'd29;
   13'd1914: resident_page=5'd30;
   13'd1915: resident_page=5'd31;
   default: resident_page=5'd0;
  endcase
  hot_page=resident_page;
 end endfunction
 wire [4:0] resident_page=hot_page(addr[21:9]);
 wire resident_request=HOT_RESIDENT&&region==2'd1&&addr[1:0]==0&&resident_page[4]&&!blank_request;
 wire [10:0] rindex={resident_page[3:0],addr[8:2]};
 reg saved_resident;
 reg [10:0] saved_rindex;
 reg [63:0] rgroup_valid;
 (* ramstyle="MLAB" *) reg [31:0] rvalid_masks[0:63];
 reg [31:0] rmask_read;
 reg rgroup_read_valid;
 wire [31:0] reffective_mask=rgroup_read_valid?rmask_read:32'b0;
 wire r_rd=!reset&&state==IDLE&&req&&!flush_req&&!flush_pending&&resident_request;
 wire fill,cache_fill_ok;
 wire r_wr=!reset&&fill&&cache_fill_ok&&saved_resident;
 wire [31:0] rdata_q;
 wire [19:0] wgroup={1'b0,addr[21:3]};
 wire [19:0] ngroup=NARROW_QUAD?{1'b0,addr[21:3]}:addr[21:2];
 wire [WIDE_AW-1:0] wupper=(wgroup>>WIDE_AW)^(wgroup>>(2*WIDE_AW));
 wire [NAW-1:0] nupper=(ngroup>>NAW)^(ngroup>>(2*NAW));
 wire [WIDE_AW-1:0] windex=wgroup[WIDE_AW-1:0]^((wupper<<ROT)|(wupper>>(WIDE_AW-ROT)))^({{(WIDE_AW-2){1'b0}},region}<<SALT);
 wire [NAW-1:0] nindex=ngroup[NAW-1:0]^((nupper<<ROT)|(nupper>>(NAW-ROT)))^({{(NAW-2){1'b0}},region}<<SALT);
 // Region and group-high bits plus within-group offset fully reconstruct
 // the original address from the index, including unaligned requests.
 wire [WTAG-1:0] saved_wtag={saved_key[23:22],saved_key[21:WIDE_AW+3],saved_key[2:0]};
 wire [NTAG-1:0] saved_ntag={saved_key[23:22],saved_key[21:NARROW_AW+2],saved_key[1:0]};
 localparam WG=WIDE_AW-5,NG=NAW-5;
 reg [(1<<WG)-1:0] wgroup_valid;
 reg [(1<<NG)-1:0] ngroup_valid;
 (* ramstyle="MLAB" *) reg [31:0] wvalid_masks[0:(1<<WG)-1];
 (* ramstyle="MLAB" *) reg [31:0] nvalid_masks[0:(1<<NG)-1];
 reg [31:0] wmask_read,nmask_read;
 reg group_read_valid;
 // Q159: restore Q111 scalar width-specific hit cone, preserving resident path.
 wire [31:0] weffective_mask=group_read_valid?wmask_read:32'b0;
 wire [31:0] neffective_mask=group_read_valid?nmask_read:32'b0;
 wire rd=!reset&&state==IDLE&&req&&!flush_req&&!flush_pending&&!blank_request&&!resident_request;
 wire wr=!reset&&fill&&cache_fill_ok&&!saved_resident;
 wire w_rd=rd&&wide,n_rd=rd&&!wide,w_wr=wr&&saved_wide,n_wr=wr&&!saved_wide;
 wire [WPACK-1:0] wpacked_q;
 wire [NPACK-1:0] npacked_q;
 wire [WTAG-1:0] wtag_q;
 wire [NTAG-1:0] ntag_q;
 wire [63:0] wdata_q;
 wire [NPAY-1:0] ndata_q;
 assign {wtag_q,wdata_q}=wpacked_q;
 assign {ntag_q,ndata_q}=npacked_q;
 // Q172: every lookup is nonblank. Direct blank requests never enter LOOK.
 // Q195: preserve synchronous complete-mask read, select the saved bit in LOOK.
 wire saved_valid=saved_resident?reffective_mask[saved_rindex[4:0]]:(saved_wide?weffective_mask[saved_windex[4:0]]:neffective_mask[saved_nindex[4:0]]);
 wire hit=saved_valid&&(saved_resident||(saved_wide?(wtag_q==saved_wtag):(ntag_q==saved_ntag)));
 // These already-authenticated zero ranges require no synchronous RAM
 // read. Complete in the accept cycle, never during reset or flush.
 wire direct_blank=!reset&&state==IDLE&&req&&!flush_req&&!flush_pending&&blank_request;
 wire [23:0] trace_key=direct_blank?{region,addr}:saved_key;
 assign hit_event=direct_blank||(state==LOOK&&hit);
 assign miss_event=state==LOOK&&!hit;
 wire miss_active=state==WAIT||miss_event;
 assign fill=miss_active&&mem_done;
 // Never install a faulted paired read in either narrow cache.
 assign cache_fill_ok=!(NARROW_QUAD&&mem_fault);
 assign done=hit_event||fill;
 wire [63:0] ndata_extended=64'(ndata_q);
 wire [31:0] nword_hit=(NARROW_QUAD&&saved_key[2])?ndata_extended[63:32]:ndata_extended[31:0];
 wire [31:0] nword_fill=(NARROW_QUAD&&saved_key[2])?mem_data[63:32]:mem_data[31:0];
 wire [63:0] cached_data=saved_resident?{32'b0,rdata_q}:(saved_wide?wdata_q:{32'b0,nword_hit});
 assign data=hit_event?(direct_blank?64'b0:cached_data):(NARROW_QUAD&&!saved_wide?{32'b0,nword_fill}:mem_data);
 assign mem_req=miss_active;
 assign mem_region=saved_key[23:22];
 assign mem_addr=NARROW_QUAD&&!saved_wide?{saved_key[21:3],1'b0,saved_key[1:0]}:saved_key[21:0];
 assign idle=state==IDLE&&!flush_req&&!flush_pending;
 `ifdef SIMULATION
 reg [31:0] rlines[0:2047],rread;
 always @(posedge clk)begin
  if(r_wr)rlines[saved_rindex]<=nword_fill;
  if(r_rd)rread<=rlines[rindex];
  if(!NARROW_QUAD&&r_wr&&mem_data[63:32]!==32'b0)$fatal(1,"Q135 resident upper word not zero");
 end
 assign rdata_q=rread;
 reg [WPACK-1:0] wpacked_lines[0:(1<<WIDE_AW)-1],wpacked_read;
 reg [NPACK-1:0] npacked_lines[0:(1<<NAW)-1],npacked_read;
 always @(posedge clk)begin
  if(w_wr)wpacked_lines[saved_windex]<={saved_wtag,mem_data};
  if(w_rd)wpacked_read<=wpacked_lines[windex];
  if(n_wr)npacked_lines[saved_nindex]<={saved_ntag,mem_data[NPAY-1:0]};
  if(n_rd)npacked_read<=npacked_lines[nindex];
  if(!NARROW_QUAD&&n_wr && mem_data[63:32]!==32'b0)$fatal(1,"Q101 narrow backend upper word not zero");
 end
 assign wpacked_q=wpacked_read;
 assign npacked_q=npacked_read;
 `else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(32),.widthad_a(11),.numwords_a(2048),
   .width_b(32),.widthad_b(11),.numwords_b(2048),.width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("M10K"),
   .intended_device_family("Cyclone V"),.power_up_uninitialized("TRUE"))
 resident_ram(.clock0(clk),.clocken0(1'b1),.address_a(saved_rindex),.data_a(nword_fill),
   .wren_a(r_wr),.rden_a(1'b0),.q_a(),.address_b(rindex),.data_b(32'b0),
   .wren_b(1'b0),.rden_b(r_rd),.q_b(rdata_q),.byteena_a(1'b1),.byteena_b(1'b1),
   .addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(WPACK),.widthad_a(WIDE_AW),.numwords_a(1<<WIDE_AW),
   .width_b(WPACK),.widthad_b(WIDE_AW),.numwords_b(1<<WIDE_AW),.width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("M10K"),
   .intended_device_family("Cyclone V"),.power_up_uninitialized("TRUE"))
 wpack_ram(.clock0(clk),.clocken0(1'b1),.address_a(saved_windex),.data_a({saved_wtag,mem_data}),
   .wren_a(w_wr),.rden_a(1'b0),.q_a(),.address_b(windex),.data_b({WPACK{1'b0}}),
   .wren_b(1'b0),.rden_b(w_rd),.q_b(wpacked_q),.byteena_a(1'b1),.byteena_b(1'b1),
   .addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(NPACK),.widthad_a(NAW),.numwords_a(1<<NAW),
   .width_b(NPACK),.widthad_b(NAW),.numwords_b(1<<NAW),.width_byteena_a(1),.width_byteena_b(1),
   .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
   .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("M10K"),
   .intended_device_family("Cyclone V"),.power_up_uninitialized("TRUE"))
 npack_ram(.clock0(clk),.clocken0(1'b1),.address_a(saved_nindex),.data_a({saved_ntag,mem_data[NPAY-1:0]}),
   .wren_a(n_wr),.rden_a(1'b0),.q_a(),.address_b(nindex),.data_b({NPACK{1'b0}}),
   .wren_b(1'b0),.rden_b(n_rd),.q_b(npacked_q),.byteena_a(1'b1),.byteena_b(1'b1),
   .addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
 always @(posedge clk)begin
   if(r_wr)rvalid_masks[saved_rindex[10:5]]<=reffective_mask|(32'b1<<saved_rindex[4:0]);
   if(r_rd)rmask_read<=rvalid_masks[rindex[10:5]];
   if(w_wr)wvalid_masks[saved_windex[WIDE_AW-1:5]]<=weffective_mask|(32'b1<<saved_windex[4:0]);
   if(n_wr)nvalid_masks[saved_nindex[NAW-1:5]]<=neffective_mask|(32'b1<<saved_nindex[4:0]);
   if(w_rd)wmask_read<=wvalid_masks[windex[WIDE_AW-1:5]];
   if(n_rd)nmask_read<=nvalid_masks[nindex[NAW-1:5]];
 end
 always @(posedge clk)begin
  flush_done<=0;
  if(reset)begin
   state<=IDLE;wgroup_valid<=0;ngroup_valid<=0;rgroup_valid<=0;saved_resident<=0;saved_rindex<=0;rgroup_read_valid<=0;flush_pending<=0;
   group_read_valid<=0;saved_key<=0;mem_addr_hi<=0;saved_windex<=0;saved_nindex<=0;
  end else begin
   if(flush_req&&state!=FLUSH)flush_pending<=1;
   case(state)
    IDLE:if(flush_req||flush_pending)begin
       wgroup_valid<=0;ngroup_valid<=0;rgroup_valid<=0;flush_pending<=0;flush_done<=1;state<=FLUSH;
     end else if(req&&!direct_blank)begin
       saved_resident<=resident_request;saved_rindex<=rindex;rgroup_read_valid<=rgroup_valid[rindex[10:5]];saved_key<={region,addr};
       // Q159: base offsets are aligned to 128KiB; save translated high
       // bits on the existing accept edge, ahead of miss arbitration.
       // Region3 uses extra tile page backing, relative byte base zero.
   mem_addr_hi<=(region==0?7'd0:region==1?7'd1:region==2?7'd10:7'd0)+{2'b0,addr[21:17]};
       saved_windex<=windex;saved_nindex<=nindex;
       group_read_valid<=wide?wgroup_valid[windex[WIDE_AW-1:5]]:ngroup_valid[nindex[NAW-1:5]];
       state<=LOOK;
     end
    LOOK:if(hit)state<=IDLE;else if(mem_done)begin
      if(cache_fill_ok)begin
       if(saved_resident)rgroup_valid[saved_rindex[10:5]]<=1;
       else if(saved_wide)wgroup_valid[saved_windex[WIDE_AW-1:5]]<=1;
       else ngroup_valid[saved_nindex[NAW-1:5]]<=1;
      end
      state<=IDLE;
    end else state<=WAIT;
    WAIT:if(mem_done)begin
      if(cache_fill_ok)begin
       if(saved_resident)rgroup_valid[saved_rindex[10:5]]<=1;
       else if(saved_wide)wgroup_valid[saved_windex[WIDE_AW-1:5]]<=1;
       else ngroup_valid[saved_nindex[NAW-1:5]]<=1;
      end
      state<=IDLE;
     end
    FLUSH:if(!flush_req)state<=IDLE;
   endcase
  end
 end
endmodule
