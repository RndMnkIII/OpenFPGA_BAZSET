// Standalone Pocket candidate (not integrated). 16-entry epoch clip-pair dictionary.
// Native board's existing write lock must hold all clip table words stable
// during command walk. Only 16 source rectangles; after clipping to viewport
// there can therefore be at most 16 distinct horizontal clip pairs per epoch.
// On a violated contract, overflow prevents publication; never alias a pair.
// SRAM width 83 ->69, identical registered descriptor read timing.
// Compute 16 active-range bits at MASK_CHECK from synchronous range RAM.
// 125-bit compact descriptor: all retained sprites intersect the viewport.
// Preserve original drawing order, source steps, clipping and pen wiring.
module dg_pocket_sprite_line_engine_clipdict #(parameter integer AW=13,parameter integer CAPACITY=5120,parameter bit ROM_FAULT_GUARD=0)(
 input wire clk,reset,load_start,load_end,load_valid,
 input wire [204:0] load_data,input wire [3:0] load_clip_id,output wire load_ready,
 output reg loaded,overflow,output reg [AW:0] count,
 input wire start,render_enable,input wire [7:0] line_y,output reg busy,done,
 output wire rom_req,output wire [22:0] rom_addr,input wire rom_valid,input wire [63:0] rom_data,input wire rom_fault,
 output wire pixel_valid,pixel_valid2,input wire pixel_ready,
 output wire [8:0] pixel_x,pixel_pen,pixel_pen2,output wire [7:0] pixel_y,
 output wire [8:0] pixel_x_plus1
);
 localparam IDLE=0,BUILD_READ=1,BUILD_WRITE=2,MASK_READ=3,MASK_CHECK=4,PIX_START=5,PIX_WAIT=6,STEP_READ=7;
 reg [2:0] state;
 reg loading;
 reg [AW-5:0] group_index;
 reg [7:0] y_q;
 wire [82:0] current;
 // Read the next descriptor speculatively during STEP_READ. Preserve the
 // current fully expanded descriptor for PIX_START, including a stall.
 // This cuts the coverage->descriptor-M10K read-enable combinational arc.
 reg [82:0] pix_desc;
 always @(posedge clk) if(!reset&&state==STEP_READ) pix_desc<=current;
 wire [10:0] pix_x11,pix_y11;
 wire [9:0] pix_w,pix_h;
 wire pix_fx,pix_fy;
 wire [15:0] pix_code;
 wire [4:0] pix_color;
 wire [8:0] pix_cl9,pix_cr9;
 assign {pix_x11,pix_y11,pix_w,pix_h,pix_fx,pix_fy,pix_code,pix_color,pix_cl9,pix_cr9}=pix_desc;
 wire [77:0] compressed_with_bounds;
 wire [68:0] compressed_current=compressed_with_bounds[77:9];
 // The original table index is already a unique address within the
 // locked clip-table epoch. No associative dictionary or priority encoder.
 wire [17:0] clip_q;
 wire [3:0] clip_index=load_clip_id;
 wire [17:0] clip_in={load_left,load_right};
 wire clip_accept=1'b1;
 wire clip_we=!reset&&load_valid&&load_ready&&count<CAPACITY;
 dg_q008_clip_mlab clipram(.clk(clk),.we(clip_we),.wa({1'b0,clip_index}),
  .ra({1'b0,compressed_current[3:0]}),.wd(clip_in),.q(clip_q));
 assign current={compressed_current[68:4],clip_q};
 `ifdef SIMULATION
 reg [15:0] clip_seen;
 reg [17:0] clip_reference[0:15];
 always @(posedge clk)begin
  if(reset||(load_start&&!busy&&state==IDLE))clip_seen<=0;
  else if(clip_we)begin
   if(clip_seen[clip_index]&&clip_reference[clip_index]!==clip_in)$fatal(1,"clip epoch contract violated");
   clip_seen[clip_index]<=1;clip_reference[clip_index]<=clip_in;
  end
 end
 `endif
 wire signed [15:0] load_x,load_y;wire [9:0] load_w,load_h;
 wire load_fx,load_fy;wire [15:0] load_tile,load_off,load_ctrl;
 wire [4:0] load_color;wire [9:0] load_cl,load_cr,load_ct,load_cb;
 wire [20:0] load_dx,load_dy;wire [7:0] load_top,load_bottom;
 assign {load_x,load_y,load_w,load_h,load_fx,load_fy,load_tile,load_off,load_ctrl,load_color,load_cl,load_cr,load_ct,load_cb,load_dx,load_dy,load_top,load_bottom}=load_data;
 wire [3:0] load_bank=load_ctrl[{load_tile[13:12],2'b00}+:4];
 wire [3:0] load_mapped=(load_bank[3:2]==2'b00||load_bank[3:2]==2'b11)?load_bank^4'hc:load_bank;
 wire [15:0] load_code={load_mapped,load_tile[11:0]}+load_off;
 wire [8:0] load_left=load_cl>319?9'd319:load_cl[8:0];
 wire [8:0] load_right=load_cr>319?9'd319:load_cr[8:0];
 wire [68:0] packed_desc={load_x[10:0],load_y[10:0],load_w,load_h,load_fx,load_fy,load_code,load_color,clip_index};
 // Q204: precompute only the critical right coverage endpoint on load.
 // Keep the original signed arithmetic and the original left computation.
 // The 78-bit store needs one less M10K slice per 1024-word bank than Q203.
 wire signed [11:0] load_sx=$signed(load_x[10:0]);
 wire signed [11:0] load_scr=$signed({3'b0,load_right});
 wire signed [11:0] load_xe=load_sx+$signed({2'b0,load_w})-12'sd1;
 wire signed [11:0] load_hi=load_xe<load_scr?load_xe:load_scr;
 wire [77:0] packed_with_bounds={packed_desc,load_hi[8:0]};
 `ifdef SIMULATION
 always @(posedge clk)if(!reset&&load_valid&&load_ready)begin
  if($signed(load_x)!=$signed(load_x[10:0])||$signed(load_y)!=$signed(load_y[10:0])||load_cl>319||load_top<8||load_bottom>247||load_top>load_bottom||load_tile[15])$fatal(1,"invalid compact descriptor");
 end
 `endif

 reg [15:0] consumed;
 reg pix_prefetch_valid;
 wire [15:0] mask_q=live_mask&~consumed;
 wire [15:0] range_q[0:15];
 reg [AW-5:0] last_group;
 wire first_group=state==IDLE&&start&&loaded&&!loading&&count!=0&&line_y>=8&&line_y<=247;
 // During PIX_WAIT the prefetched lane has already been reserved.
 // Its validity, not the following lane's found bit, decides group advance.
 wire advance_group=((state==MASK_CHECK&&!found)||
                     (!reset&&state==PIX_WAIT&&pix_done&&!pix_prefetch_valid))&&group_index!=0&&!(&occupied_full);
 wire [AW-5:0] range_read_group=first_group?last_group:
                        advance_group?(group_index-1'b1):group_index;



 // Q118: scan walks from last_group down to zero. Only the first
 // group can contain absent lanes. Fold them into the already-present
 // consumed mask at start, so the MASK_CHECK cone no longer needs
 // group comparisons or per-lane count eligibility. Exact multiples
 // of sixteen have a full top group.
 reg [15:0] initial_consumed;
 reg [15:0] live_mask;
 wire [3:0] lane;
 wire found;
 // Q088: balanced high-to-low 4x4 priority selection; no pipeline latency.
 wire g3=|mask_q[15:12],g2=|mask_q[11:8],g1=|mask_q[7:4],g0=|mask_q[3:0];
 wire p3=g3,p2=~g3&g2,p1=~(g3|g2)&g1,p0=~(g3|g2|g1)&g0;
 wire [3:0] nib=(mask_q[15:12]&{4{p3}})|(mask_q[11:8]&{4{p2}})|
                (mask_q[7:4]&{4{p1}})|(mask_q[3:0]&{4{p0}});
 assign found=g3|g2|g1|g0;
 assign lane={g3|g2,p3|p1,|nib[3:2],nib[3]|(~nib[2]&nib[1])};
 // Q107: direct one-hot winner for consumed flags. Do not decode lane.
 // Legal binary mask; all zero yields zero winner; found gates the state update.
 wire [3:0] nib_win={nib[3],nib[2]&~nib[3],nib[1]&(~|nib[3:2]),nib[0]&(~|nib[3:1])};
 wire [15:0] winner={nib_win&{4{p3}},nib_win&{4{p2}},
                     nib_win&{4{p1}},nib_win&{4{p0}}};
 genvar g;
 generate
 for(g=0;g<16;g=g+1)begin:ranges
  // Explicit Cyclone V M10K, same-clock registered read address.
  // Every lane is filled during descriptor loading, then read in parallel.
  // No read is consumed until MASK_CHECK after MASK_READ.
  dg297_line_ram #(.AW(AW-4),.DW(16),.DEPTH(1<<(AW-4))) range_ram(
   .clk(clk),.we(load_valid&&load_ready&&count<CAPACITY&&clip_accept&&count[3:0]==g),
   .wa(count[AW-1:4]),.ra(range_read_group),.wd(load_data[15:0]),.q(range_q[g]));
 end
 endgenerate
 always @*begin
  for(integer i=0;i<16;i=i+1)
   live_mask[i]=y_q>=range_q[i][15:8]&&y_q<=range_q[i][7:0];
 end
 reg [20:0] dx,dy;
 `ifdef SIMULATION
 reg [17:0] steps[0:1023];
 reg [17:0] dx_low,dy_low;
 initial $readmemh("rtl/quartus_compat/resume_dg362_conservative/deco32_sprite_step18.hex",steps);
 always @(posedge clk)if(state==STEP_READ)begin dx_low<=steps[w];dy_low<=steps[h];end
 `else
 wire [17:0] dx_low,dy_low;
 wire read_steps=state==STEP_READ;
 altsyncram #(

 .operation_mode("BIDIR_DUAL_PORT"),.width_a(18),.widthad_a(10),.numwords_a(1024),

 .width_b(18),.widthad_b(10),.numwords_b(1024),.width_byteena_a(1),.width_byteena_b(1),

 .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),

 .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),

 .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),

 .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),

 .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),

 .read_during_write_mode_mixed_ports("DONT_CARE"),

 .intended_device_family("Cyclone V"),.ram_block_type("M10K"),

 .init_file("rtl/deco32_sprite_step18.mif"),.init_file_layout("PORT_A"),.power_up_uninitialized("FALSE")

 ) step_rom(.clock0(clk),.clock1(clk),.clocken0(read_steps),.clocken1(read_steps),.clocken2(1'b1),.clocken3(1'b1),

 .address_a(w),.data_a(18'b0),.wren_a(1'b0),.rden_a(1'b1),.q_a(dx_low),

 .address_b(h),.data_b(18'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(dy_low),

 .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
 reg [2:0] dx_high,dy_high;
 function automatic [2:0] step_high(input [9:0] size);
 case(size)
 1:step_high=4;
 2:step_high=2;
 3,4:step_high=1;
 default:step_high=0;
 endcase
 endfunction
 always @(posedge clk)if(state==STEP_READ)begin
 dx_high<=step_high(w);dy_high<=step_high(h);
 end
 always @*begin dx={dx_high,dx_low};dy={dy_high,dy_low};end
 wire [10:0] x11,y11;wire [9:0] w,h;wire fx,fy;wire [15:0] code;
 wire [4:0] color;wire [8:0] cl9,cr9;
 assign {x11,y11,w,h,fx,fy,code,color,cl9,cr9}=current;
 wire signed [15:0] x={{5{x11[10]}},x11},y={{5{y11[10]}},y11};
 // Existing pen decoder maps bank C to zero; offset is the exact
 // predecoded 16-bit code (including nibble select and wrap).
 wire [15:0] tile=0,off=code,ctrl=16'hcccc;
 wire [9:0] cl={1'b0,cl9},cr={1'b0,cr9},ct=10'd8,cb=10'd247;
 assign load_ready=loading&&!busy&&state==IDLE;
 wire [39:0] occupied_full;
 wire raw_valid,raw_valid2;
 // Q160: exact registered adjacent coordinate avoids addition before the
 // coverage MLAB read, bank/address selection, write masks and right-edge gate.
 wire [8:0] second_x;
 // Q162: forward the same committed adjacent-coordinate register already
 // used by coverage, instead of rebuilding its carry chain in scanline RAM.
 assign pixel_x_plus1=second_x;
 // Q016: dedicate span-only MLAB replicas to avoid descriptor geometry
 // feeding the per-pixel occupancy write cone. No state or cycle added.
 wire skip_read=state==STEP_READ;
 wire [5:0] read_group0=pixel_x[8:3];
 wire [5:0] read_group1=second_x[8:3];
 wire [7:0] read_occ0,read_occ1,skip_occ0,skip_occ1;
 wire covered_current=pixel_x<320&&read_occ0[pixel_x[2:0]];
 wire covered_next=second_x<320&&read_occ1[second_x[2:0]];
 assign pixel_valid=raw_valid&&pixel_x<320&&!covered_current;
 assign pixel_valid2=raw_valid2&&second_x<320&&!covered_next;
 dg_q016_sprite_occupancy_adj occ(.clk(clk),.clear(reset||(start&&state==IDLE)),
  .read0(read_group0),.read1(read_group1),.q0(read_occ0),.q1(read_occ1),
  .skip0(left_group),.skip1(right_group),.sq0(skip_occ0),.sq1(skip_occ1),
  .set0(pixel_ready&&pixel_valid),.set1(pixel_ready&&pixel_valid2),
  .bit0(pixel_x[2:0]),.bit1(second_x[2:0]),.full(occupied_full));
 `ifdef SIMULATION
 always @(posedge clk)if(!reset&&skip_read&&(pixel_valid||pixel_valid2))$fatal(1,"coverage read/write phase overlap");
 `endif
 // The right endpoint shares the descriptor read; left remains exact Q202.
 // Split left signed max at the eight-pixel group boundary.
 wire signed [11:0] sx=$signed(x11);
 wire signed [11:0] scl=$signed({2'b0,cl});
 wire signed [8:0] sx_g=$signed(sx[11:3]),cl_g=$signed(scl[11:3]);
 wire left_take_sprite_group=sx_g>cl_g;
 wire left_take_sprite_low=left_take_sprite_group||((sx_g==cl_g)&&(sx[2:0]>scl[2:0]));
 wire [8:0] left_bound={left_take_sprite_group?sx[8:3]:scl[8:3],left_take_sprite_low?sx[2:0]:scl[2:0]};
 wire [8:0] right_bound=compressed_with_bounds[8:0];
 // Conservative group-based skip: every eight-pixel group touched by
 // this tile must be fully opaque. Partial groups never cause false skips.
 wire [7:0] low_mask=8'hff<<left_bound[2:0];
 wire [7:0] high_mask=8'hff>>(7-right_bound[2:0]);
 // Only the two edge groups require partial-byte comparisons.
 // Interior groups are either fully covered or not, independent of edge masks.
 wire [5:0] left_group=left_bound[8:3],right_group=right_bound[8:3];
 wire [7:0] left_occ=skip_occ0;
 wire [7:0] right_occ=skip_occ1;
 wire [7:0] edge_mask=low_mask&(left_group==right_group?high_mask:8'hff);
 wire left_ok=left_group>right_group||left_group>=40||((left_occ&edge_mask)==edge_mask);
 wire right_ok=left_group>=right_group||right_group>=40||((right_occ&high_mask)==high_mask);
 // Q012: shared 8-wide edge masks; comparators are per block and low index,
 // not per pixel group. Identical strict interior coverage result.
 wire interior_ok;
 dg_q012_sprite_interior_cover interior(.left_group(left_group),.right_group(right_group),
  .occupied_full(occupied_full),.all_ok(interior_ok));
 wire fully_covered=left_ok&&right_ok&&interior_ok;
 // A fully covered descriptor never starts pix. Its successor in this
 // same group is already the stable MASK_CHECK winner. Read and consume
 // it now, retaining the synchronous step-ROM read on the following edge.
 // Speculative next-lane reservation is independent of coverage.
 wire pix_done;
 dg_pocket_sprite_pixels_narrow_p006 #(.ROM_FAULT_GUARD(ROM_FAULT_GUARD)) pix(.clk(clk),.reset(reset),.start(state==PIX_START&&render_enable),
 .tile_x({{5{pix_x11[10]}},pix_x11}),.tile_y({{5{pix_y11[10]}},pix_y11}),.width(pix_w),.height(pix_h),.flip_x(pix_fx),.flip_y(pix_fy),.line_y(y_q),.dx_pre(dx),.dy_pre(dy),
 .tile(tile),.tile_offset(pix_code),.sprite_ctrl(ctrl),.color(pix_color),.clip_l({1'b0,pix_cl9}),.clip_r({1'b0,pix_cr9}),.clip_t(ct),.clip_b(cb),
 .busy(),.done(pix_done),.rom_req(rom_req),.rom_addr(rom_addr),.rom_valid(rom_valid),.rom_data(rom_data),.rom_fault(rom_fault),
 .pixel_valid(raw_valid),.pixel_valid2(raw_valid2),.pixel_ready(pixel_ready),.covered_current(covered_current),.covered_next(covered_next),.pixel_x(pixel_x),.pixel_y(pixel_y),.pixel_pen(pixel_pen),.pixel_pen2(pixel_pen2),.pixel_x_plus1(second_x));
 // Bank the descriptor store at 1024 words. Each bank has a synchronous
 // read, and only the selected read bank updates. No extra cycle.
 dg_pocket_sprite_desc_store_clipdict #(.AW(AW),.CAPACITY(CAPACITY),.DW(78)) descriptor_ram(
  .clk(clk),.we(!reset&&load_valid&&load_ready&&count<CAPACITY&&clip_accept),
  .wa(count[AW-1:0]),.wd(packed_with_bounds),
  // The current descriptor is latched by pix on PIX_START. The next
  // unconsumed lane's descriptor may be read on that same edge, without
  // changing the selected lane or any external ROM transaction.
  .re(!reset&&(state==MASK_CHECK||state==STEP_READ)&&found),.ra({group_index,lane}),.q(compressed_with_bounds));
 always @(posedge clk)begin
  done<=0;
  if(reset)begin state<=IDLE;loading<=0;loaded<=0;overflow<=0;count<=0;last_group<='1;initial_consumed<=0;busy<=0;group_index<=0;y_q<=0;consumed<=16'hffff;pix_prefetch_valid<=0;end
  else begin
   if(load_start&&!busy&&state==IDLE)begin loading<=1;loaded<=0;overflow<=0;count<=0;last_group<='1;initial_consumed<=0;end
   if(load_valid&&load_ready)begin
    if(count==CAPACITY||!clip_accept)overflow<=1;
    else begin
     // Q159: keep first-group index and absent-lane mask alongside count.
     // Match count's assignment priority even if load_start and load_valid coincide.
     count<=count+1'b1;
     last_group<=count[AW-1:4];
     initial_consumed<=count[3:0]==0?16'hfffe:(initial_consumed<<1);
    end
   end
   case(state)
    IDLE:if(load_end&&loading)begin
     loading<=0;
     if(!overflow)begin
      loaded<=1;
     end
    end else if(start&&loaded&&!loading)begin
     if(count==0||line_y<8||line_y>247)done<=1;
     else begin y_q<=line_y;group_index<=last_group;consumed<=initial_consumed;busy<=1;state<=MASK_CHECK;end
    end
    MASK_READ:begin consumed<=0;state<=MASK_CHECK;end
    MASK_CHECK:if(&occupied_full)begin done<=1;busy<=0;state<=IDLE;end else if(found)begin
     consumed<=consumed|winner;state<=STEP_READ;
    end else if(group_index==0)begin done<=1;busy<=0;state<=IDLE;end
    else begin group_index<=group_index-1'b1;consumed<=0;state<=MASK_CHECK;end
    STEP_READ:begin
     // Reserve the successor on the exact read edge, independently of
     // fully_covered. If current needs drawing, pix_desc and this flag
     // retain its successor across PIX_START stalls and PIX_WAIT.
     pix_prefetch_valid<=found;
     if(found) consumed<=consumed|winner;
     if(fully_covered)begin
      if(found&&!(&occupied_full)) state<=STEP_READ;
      else if((&occupied_full)||(!found&&group_index==0))begin done<=1;busy<=0;state<=IDLE;end
      else state<=MASK_CHECK;
     end else state<=PIX_START;
    end
    // Descriptor and step lookups can run during the slot clear.
    // pix_desc holds the current descriptor; successor prefetch is already safe.
    PIX_START:if(render_enable)state<=PIX_WAIT;
    PIX_WAIT:if(pix_done)begin
     // At this edge pixel completion and all occupancy writes from that
     // descriptor are visible. A prefetched same-group lane is still the
     // original MASK_CHECK winner. Skip only its redundant descriptor read.
     if(pix_prefetch_valid&&!(&occupied_full))begin
      // Lane was already reserved and read in STEP_READ, so do not consume again.
      state<=STEP_READ;
     // Q165 isolated: pix_done is registered after the last write.
     // Remaining mask and occupancy are stable. Skip MASK_CHECK
     // only when it would terminate (full or last group exhausted).
     end else if((&occupied_full)||group_index==0)begin
      done<=1;busy<=0;state<=IDLE;
     end else begin
      // Next range address registers on this same completed-pixel edge.
      group_index<=group_index-1'b1;consumed<=0;state<=MASK_CHECK;
     end
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule

module dg_pocket_sprite_desc_store_clipdict #(parameter integer AW=13,CAPACITY=5120,DW=69)(
 input wire clk,we,re,input wire [AW-1:0] wa,ra,input wire [DW-1:0] wd,output wire [DW-1:0] q);
 generate if(AW==13 && CAPACITY==5120 && (DW==69||DW==78||DW==87))begin:packed69
  dg_pocket_sprite_desc_slice_clipdict #(.AW(13),.CAPACITY(5120),.DW(DW),.BA(10)) main_bits(.clk(clk),.we(we),.re(re),.wa(wa),.ra(ra),.wd(wd),.q(q));
 end else begin:original
 localparam integer BA=AW<10?AW:10, DEPTH=1<<BA, BANKS=(CAPACITY+DEPTH-1)/DEPTH;
 localparam integer BW=BANKS<=1?1:$clog2(BANKS);
 wire [DW-1:0] bank_q[0:BANKS-1];
 reg [BW-1:0] read_bank;
 wire [AW-1:0] wb=wa>>BA,rb=ra>>BA;
 always @(posedge clk) if(re)read_bank<=rb[BW-1:0];
 genvar b;
 for(b=0;b<BANKS;b=b+1)begin:bank
  localparam integer WORDS=(CAPACITY-b*DEPTH)<DEPTH?(CAPACITY-b*DEPTH):DEPTH;
  (* ramstyle="M10K" *) reg [DW-1:0] mem[0:WORDS-1];
  reg [DW-1:0] data_q;
  always @(posedge clk)begin
   if(we&&wb==b)mem[wa[BA-1:0]]<=wd;
   if(re&&rb==b)data_q<=mem[ra[BA-1:0]];
  end
  assign bank_q[b]=data_q;
 end
 assign q=bank_q[read_bank];
end endgenerate
endmodule

module dg_pocket_sprite_desc_slice_clipdict #(parameter AW=13,CAPACITY=5120,DW=80,BA=10)(
 input wire clk,we,re,input wire [AW-1:0] wa,ra,input wire [DW-1:0] wd,output wire [DW-1:0] q);
 localparam DEPTH=1<<BA, NB=(CAPACITY+DEPTH-1)/DEPTH, BW=$clog2(NB);
 wire [AW-1:0] wb=wa>>BA,rb=ra>>BA;
 reg [NB-1:0] bank_select;
 wire [DW-1:0] words_q[0:NB-1];
 // Q012 one-hot registered bank select; data output mux shares decode.
 always @(posedge clk)if(re)bank_select<=(NB'(1)<<rb[BW-1:0]);
 genvar b;
 generate for(b=0;b<NB;b=b+1)begin:bank
  localparam N=(CAPACITY-b*DEPTH)<DEPTH?CAPACITY-b*DEPTH:DEPTH;
  localparam SA=$clog2(N);
  (* ramstyle="M10K" *) reg [DW-1:0] words[0:(1<<SA)-1];
  reg [DW-1:0] d;
  always @(posedge clk)begin
   if(we&&wb==b)words[wa[SA-1:0]]<=wd;
   if(re&&rb==b)d<=words[ra[SA-1:0]];
  end
  assign words_q[b]=d;
 end endgenerate
 reg [DW-1:0] merged;
 always @* begin
  merged={DW{1'b0}};
  for(integer k=0;k<NB;k=k+1)
   merged=merged|(words_q[k]&{DW{bank_select[k]}});
 end
 assign q=merged;
endmodule

// Adjacent pixel pair ONLY: read1 is read0 or read0+1 modulo 64.
// Reduces two pixel read copies per parity bank to one, while independent
// descriptor span reads retain separate replicas. No new pipeline stage.
module dg_q016_sprite_occupancy_adj(
 input wire clk,clear,input wire [5:0] read0,read1,
 output wire [7:0] q0,q1,input wire set0,set1,
 input wire [5:0] skip0,skip1,output wire [7:0] sq0,sq1,
 input wire [2:0] bit0,bit1,output wire [39:0] full);
 wire [7:0] pixbank[0:1],sbank0[0:1],sbank1[0:1];
 assign q0=read0<40?pixbank[read0[0]]:8'hff;
 assign q1=read1<40?pixbank[read1[0]]:8'hff;
 assign sq0=skip0<40?sbank0[skip0[0]]:8'hff;
 assign sq1=skip1<40?sbank1[skip1[0]]:8'hff;
 genvar b,g;
 generate for(b=0;b<2;b=b+1)begin:bank
  reg [19:0] valid_map,full_map;
  wire [4:0] a0=read0[5:1],a1=read1[5:1];
  wire [4:0] sa0=skip0[5:1],sa1=skip1[5:1];
  wire w0=set0&&read0<40&&read0[0]==b;
  wire w1=set1&&read1<40&&read1[0]==b;
  // The odd group in an adjacent pair always uses a0. Even group uses
  // a1 only if read0 is odd (including 63->0 wrap), otherwise a0.
  wire [4:0] pixel_ra=b==1?a0:(read0[0]?a1:a0);
  wire [7:0] raw,sraw0,sraw1;
  wire [7:0] pixel_old=pixel_ra<20&&valid_map[pixel_ra]?raw:8'd0;
  assign pixbank[b]=pixel_old;
  assign sbank0[b]=sa0<20&&valid_map[sa0]?sraw0:8'd0;
  assign sbank1[b]=sa1<20&&valid_map[sa1]?sraw1:8'd0;
  // Any write to this parity bank is necessarily to pixel_ra. If both
  // lanes write this bank they share the same word, exactly as before.
  wire [7:0] write_mask0=8'b1<<bit0,write_mask1=8'b1<<bit1;
  wire [7:0] wd=pixel_old|(w0?write_mask0:8'd0)|(w1?write_mask1:8'd0);
  // Q160: fullness predicates are prepared independently of late pixel-valid.
  // On a write edge, select complete-group status directly rather than
  // reducing the late write-data bus after mask gating.
  wire full_only0=&(pixel_old|write_mask0);
  wire full_only1=&(pixel_old|write_mask1);
  wire full_both=&(pixel_old|write_mask0|write_mask1);
  wire full_next=(w0&&full_only0)||(w1&&full_only1)||(w0&&w1&&full_both);
  wire write_any=w0||w1;
  wire we=!clear&&write_any;
  // Decode the coverage group only once, independently of late lane
  // write-valid. Both map vectors receive monotonic one-hot set masks.
  // full_next implies write_any; the clear branch already has priority.
  wire [19:0] map_select=20'b1<<pixel_ra;
  dg_q007_occ_mlab pixelmem(.clk(clk),.we(we),.wa(pixel_ra),.ra(pixel_ra),.wd(wd),.q(raw));
  dg_q007_occ_mlab sm0(.clk(clk),.we(we),.wa(pixel_ra),.ra(sa0),.wd(wd),.q(sraw0));
  dg_q007_occ_mlab sm1(.clk(clk),.we(we),.wa(pixel_ra),.ra(sa1),.wd(wd),.q(sraw1));
  always @(posedge clk)begin
   if(clear)begin valid_map<=0;full_map<=0;end
   else begin
    valid_map<=valid_map|(map_select&{20{write_any}});
    // The one-hot group decode is shared, and late full_next directly
    // qualifies the set mask. No second we qualifier (it is implied).
    full_map<=full_map|(map_select&{20{full_next}});
   end
  end
  for(g=0;g<20;g=g+1)begin:full_bits
    assign full[2*g+b]=full_map[g];
  end
 `ifdef SIMULATION
  always @(posedge clk)if(!clear&&((w0&&pixel_ra!=a0)||(w1&&pixel_ra!=a1)))
    $fatal(1,"adjacent occupancy write address mismatch");
 `endif
 end endgenerate
 `ifdef SIMULATION
 wire [5:0] next_group=read0+6'd1;
 always @(posedge clk)if(!clear&&read1!=read0&&read1!=next_group)
   $fatal(1,"nonadjacent pixel read on specialized occupancy");
 `endif
endmodule

module dg_q007_occ_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [7:0] wd,output wire [7:0] q);
`ifdef SIMULATION
 reg [7:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(8),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress(ra),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule

module dg_q008_clip_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [17:0] wd,output wire [17:0] q);
`ifdef SIMULATION
 reg [17:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(18),.widthad(5),.numwords(32),
   .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
   .lpm_type("altdpram"),.use_eab("ON"),
   .indata_reg("INCLOCK"),.wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
   .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
   .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),
   .width_byteena(1)) ram(
   .wren(we),.data(wd),.wraddress(wa),.inclock(clk),.inclocken(1'b1),
   .rden(1'b1),.rdaddress(ra),.wraddressstall(1'b0),.rdaddressstall(1'b0),
   .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule

module dg_q012_sprite_interior_cover(input wire [5:0] left_group,right_group,
 input wire [39:0] occupied_full, output wire all_ok);
 wire [7:0] after_left,before_right;
 wire [4:0] block_ok;
 genvar l,b;
 generate for(l=0;l<8;l=l+1)begin:edge_lane
  assign after_left[l]=l>left_group[2:0];
  assign before_right[l]=l<right_group[2:0];
 end
 for(b=0;b<5;b=b+1)begin:block
  wire block_after=left_group[5:3]<b;
  wire block_left=left_group[5:3]==b;
  wire block_before=right_group[5:3]>b;
  wire block_right=right_group[5:3]==b;
  wire [7:0] inside_mask=({8{block_after}}|({8{block_left}}&after_left))&
   ({8{block_before}}|({8{block_right}}&before_right));
  assign block_ok[b]=&(occupied_full[b*8+:8]|~inside_mask);
 end endgenerate
 assign all_ok=&block_ok;
endmodule
