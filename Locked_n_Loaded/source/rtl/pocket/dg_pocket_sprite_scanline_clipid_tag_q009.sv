// P007 isolated 48-slot/4-bit quotient-tag candidate; SLOT_AW must be 6.
// Same native scanline state, table handshake, quiesce, and publication.
// CLIP_DICT=1 requires native DMA/clip-table epoch lock; CLIP_DICT=0 fallback.
// Compile together with original scanline file (shared dg498_line_ram helper).
// Current-frame sprite scanout candidate. Caller issues frame_prepare
// only after sprite DMA and table updates are stable in vblank.
// Descriptor/mask build during vblank, then render next visible line.
// No whole-frame sprite buffer; one line of latency only.
module dg_pocket_sprite_scanline_native #(parameter integer SLOT_AW=6,parameter integer CLIP_DICT=1,parameter bit ROM_FAULT_GUARD=0,parameter bit PREDECODE_RASTER=0)(
 input wire clk,reset,diag_cold_reset,ce_pixel,quiesce,output wire sprite_idle,input wire [8:0] h,v,
 input wire frame_prepare,frame_odd,output wire prepare_ready,prepare_accept,descriptor_read_active,input wire [15:0] sprite_ctrl,
 output wire table_req,output wire [2:0] table_sel,output wire [12:0] table_addr,
 input wire table_valid,input wire [15:0] table_data,
 output wire rom_req,output wire [22:0] rom_addr,input wire rom_valid,input wire [63:0] rom_data,input wire rom_fault,
 input wire [8:0] scan_x,scan_y,output wire [9:0] scan_pixel,
 output reg [15:0] missed_lines,output wire diag_miss_event,output reg prepare_fault,output wire frame_ready,output wire [815:0] diag_sprite_page,
 input wire sprite_frame_marker,input wire [8:0] raster_target,input wire raster_visible,raster_window,raster_line_end
);
 localparam P_IDLE=0,P_WALK=1,P_DRAIN=2,P_END=3,P_BUILD=4;
 reg [2:0] pstate;
 reg current_frame,prep_epoch_valid;
 wire frame_boundary=ce_pixel&&(PREDECODE_RASTER?sprite_frame_marker:(h==0&&v==248));
 wire walk_busy,walk_done,command_valid,command_ready;
 wire [146:0] command_data;
 wire [3:0] command_clip_id;reg [3:0] desc_clip_id;
 always @(posedge clk)if(command_valid&&command_ready)desc_clip_id<=command_clip_id;
 wire desc_valid,desc_ready;wire [204:0] desc_data;
 wire loaded,overflow,engine_busy,engine_done;wire [13:0] descriptor_count;
 localparam L_IDLE=0,L_CLEAR=1,L_START=2,L_RENDER=3,L_PREP=4;
 reg [2:0] lstate;
 // Native-only: retain an empty/transparent line completion during clear.
 reg early_engine_done;
 wire line_engine_done=engine_done||((CLIP_DICT!=0)&&early_engine_done);
 localparam SLOTS=48;
 // 48 = 3*16; the high five line bits map modulo 3 using a tiny truth table.
 // Keeping the low nibble yields exact line modulo 48, no large divider.
 // Encode line / 48 and line % 48 together.  The quotient is stored
 // per slot; low nibble is already identified by the slot index.
 // For equal slot indices, quotient equality is iff complete line equality.
 function automatic [9:0] slot_info(input [8:0] line);
  reg [5:0] q_r;
  begin
   case(line[8:4])
    5'd0: q_r=6'd0;
    5'd1: q_r=6'd1;
    5'd2: q_r=6'd2;
    5'd3: q_r=6'd4;
    5'd4: q_r=6'd5;
    5'd5: q_r=6'd6;
    5'd6: q_r=6'd8;
    5'd7: q_r=6'd9;
    5'd8: q_r=6'd10;
    5'd9: q_r=6'd12;
    5'd10: q_r=6'd13;
    5'd11: q_r=6'd14;
    5'd12: q_r=6'd16;
    5'd13: q_r=6'd17;
    5'd14: q_r=6'd18;
    5'd15: q_r=6'd20;
    5'd16: q_r=6'd21;
    5'd17: q_r=6'd22;
    5'd18: q_r=6'd24;
    5'd19: q_r=6'd25;
    5'd20: q_r=6'd26;
    5'd21: q_r=6'd28;
    5'd22: q_r=6'd29;
    5'd23: q_r=6'd30;
    5'd24: q_r=6'd32;
    5'd25: q_r=6'd33;
    5'd26: q_r=6'd34;
    5'd27: q_r=6'd36;
    5'd28: q_r=6'd37;
    5'd29: q_r=6'd38;
    5'd30: q_r=6'd40;
    5'd31: q_r=6'd41;
    default: q_r=0;
   endcase
   slot_info={q_r,line[3:0]};
  end
 endfunction
 // Pack the 40 real eight-pixel groups per scanline instead of 64.
 localparam LINE_DEPTH=SLOTS*40;
 localparam LINE_AW=$clog2(LINE_DEPTH);
 // Q157: capture slot bases on the same edges as their parent line/bank.
 // Eliminates modulo-decoder and base-add logic from eight RAM write/read cones.
 reg [LINE_AW-1:0] render_base,front_base;
 wire [LINE_AW-1:0] next_base=(LINE_AW'(next_slot)<<5)+(LINE_AW'(next_slot)<<3);
 wire [LINE_AW-1:0] target_base=(LINE_AW'(target_slot)<<5)+(LINE_AW'(target_slot)<<3);
 reg front_valid,rd_valid_q;
 reg [SLOT_AW-1:0] front_bank,rd_bank_q;
 reg [SLOTS-1:0] slot_valid;
 // Q009: 48 four-bit tags move to two asynchronous-read MLABs.
 // The original valid bitmap still handles publish/release/reset priority.
 wire [3:0] target_tag;
 wire tag_we=!reset&&lstate==L_RENDER&&line_engine_done&&frame_ready&&render_ahead&&
   !(boundary&&visible_window&&line_tag==target);
 dg_q009_sprite_slot_tag tagram(.clk(clk),.we(tag_we),.wa(render_slot),
  .ra(target_slot),.wd(render_info[9:6]),.q(target_tag));
 reg [8:0] next_line;
 reg [9:0] render_info;
 wire [9:0] next_info=slot_info(next_line),target_info=slot_info(target),release_info=slot_info(v);
 wire [5:0] render_slot=render_info[5:0],next_slot=next_info[5:0],target_slot=target_info[5:0];
 wire active_line=PREDECODE_RASTER?raster_visible:(v>=8&&v<248);
 wire next_late=active_line&&next_line<=v;
 wire target_ahead=next_line<248&&(!active_line||next_line>v);
 wire render_ahead=!active_line||line_tag>v;
 wire front_reserved=front_valid||(visible_window&&front_tag==target);
 wire can_start=!quiesce&&frame_ready&&target_ahead&&!slot_valid[next_slot]&&!(front_reserved&&front_bank==next_slot)&&!(active_line&&next_slot==release_info[5:0]);
 reg [8:0] line_tag,front_tag;
 reg [5:0] clear_index;
 reg [2:0] rd_lane;
 wire [9:0] line_sample;
 wire visible_window=PREDECODE_RASTER?raster_window:(v>=7&&v<247);
 wire [8:0] target=PREDECODE_RASTER?raster_target:(v+1'b1);
 wire boundary=ce_pixel&&(PREDECODE_RASTER?raster_line_end:(h==441));
 assign diag_miss_event=!reset&&boundary&&visible_window&&!quiesce&&!(frame_ready&&((slot_valid[target_slot]&&target_tag==target_info[9:6])||completed_target_now));
 // Q165: a registered completion on the exact scanline commit edge
 // has already drained every pixel write. Native 48-slot path can
 // expose that completed slot directly, without publishing its tag
 // or bitmap bit. The normal front ownership guard protects it.
 // Used only in the existing visible, nonquiescent boundary branch.
 wire completed_target_now=(CLIP_DICT==1)&&(SLOT_AW==6)&&
   lstate==L_RENDER&&line_engine_done&&line_tag==target;
 assign prepare_ready=!quiesce&&pstate==P_IDLE&&lstate==L_IDLE&&!engine_busy&&
    (v>=248||v<7)&&command_ready&&!frame_boundary;
 assign prepare_accept=frame_prepare&&prepare_ready;
 assign descriptor_read_active=(pstate==P_WALK)||prepare_accept;
 wire pixel_valid,pixel_valid2;wire [8:0] pixel_x,pixel_pen,pixel_pen2;wire [8:0] pixel_x2;wire [7:0] pixel_y;
 assign sprite_idle=quiesce&&pstate==P_IDLE&&lstate==L_IDLE&&!engine_busy&&!walk_busy&&!table_req&&!rom_req&&command_ready;
 assign frame_ready=current_frame&&loaded&&!overflow;
 assign scan_pixel=front_valid&&rd_valid_q&&rd_bank_q==front_bank?line_sample:10'b0;
 deco32_sprite_command_walk #(.CACHE_CLIP(CLIP_DICT!=0),.CACHE_FORMAT(CLIP_DICT!=0)) walk(.clk(clk),.reset(reset),.start(prepare_accept),.frame_odd(frame_odd),.sprite_ctrl(sprite_ctrl),
 .busy(walk_busy),.done(walk_done),.table_req(table_req),.table_sel(table_sel),.table_addr(table_addr),.table_valid(table_valid),.table_data(table_data),
 .command_valid(command_valid),.command_ready(command_ready),.command_data(command_data),.command_clip_id(command_clip_id));
 deco32_sprite_line_prepare_lut #(.DEFER_STEPS(CLIP_DICT!=0)) prep(.clk(clk),.reset(reset),.command_valid(command_valid),.command_ready(command_ready),.command_data(command_data),
 .desc_valid(desc_valid),.desc_ready(desc_ready),.desc_data(desc_data));
 generate if(CLIP_DICT)begin:g_clip
 dg_pocket_sprite_line_engine_clipdict #(.AW(13),.CAPACITY(5120),.ROM_FAULT_GUARD(ROM_FAULT_GUARD)) engine(.clk(clk),.reset(reset),.load_start(prepare_accept),.load_end(pstate==P_END),.load_valid(desc_valid),.load_data(desc_data),.load_clip_id(desc_clip_id),.load_ready(desc_ready),
 .loaded(loaded),.overflow(overflow),.count(descriptor_count),.start(lstate==L_CLEAR&&clear_index==6'd0),.render_enable(lstate==L_RENDER||(lstate==L_CLEAR&&clear_index==6'd39)),.line_y(line_tag[7:0]),.busy(engine_busy),.done(engine_done),
 .rom_req(rom_req),.rom_addr(rom_addr),.rom_valid(rom_valid),.rom_data(rom_data),.rom_fault(rom_fault),.pixel_valid(pixel_valid),.pixel_valid2(pixel_valid2),.pixel_ready(1'b1),
 .pixel_x(pixel_x),.pixel_y(pixel_y),.pixel_pen(pixel_pen),.pixel_pen2(pixel_pen2),.pixel_x_plus1(pixel_x2));
 end else begin:g_plain
 // Preserve the donor engine's original combinational adjacent coordinate.
 assign pixel_x2=pixel_x+1'b1;
 deco32_sprite_line_engine_mask4 #(.AW(13),.CAPACITY(5120)) engine(.clk(clk),.reset(reset),.load_start(prepare_accept),.load_end(pstate==P_END),.load_valid(desc_valid),.load_data(desc_data),.load_ready(desc_ready),
 .loaded(loaded),.overflow(overflow),.count(descriptor_count),.start(lstate==L_START),.line_y(line_tag[7:0]),.busy(engine_busy),.done(engine_done),
 .rom_req(rom_req),.rom_addr(rom_addr),.rom_valid(rom_valid),.rom_data(rom_data),.pixel_valid(pixel_valid),.pixel_valid2(pixel_valid2),.pixel_ready(lstate==L_RENDER),
 .pixel_x(pixel_x),.pixel_y(pixel_y),.pixel_pen(pixel_pen),.pixel_pen2(pixel_pen2));
 end endgenerate
 // All adjacent writes share a group except the lane 7 to lane 0 wrap.
 wire [LINE_AW-1:0] common_wa=render_base+LINE_AW'(lstate==L_CLEAR?clear_index:pixel_x[8:3]);
 wire [LINE_AW-1:0] wrap_wa=render_base+LINE_AW'(pixel_x2[8:3]);
 // Q163: adjacent pixels have opposite parity; retain independent writes.
 // Move the lane select into each parity RAM's native 10-bit read address.
 // Clear all four byte lanes in both parity banks on the old L_CLEAR edge.
 genvar i,p;
 generate if(CLIP_DICT)begin:g_packed_lines
  wire clear=lstate==L_CLEAR;
  wire valid_first=lstate==L_RENDER&&pixel_valid&&pixel_x<320&&pixel_y==line_tag;
  wire valid_second=lstate==L_RENDER&&pixel_valid2&&pixel_x2<320&&pixel_y==line_tag;
  wire [LINE_AW-1:0] read_group=front_base+LINE_AW'(scan_x<320?scan_x[8:3]:6'd0);
  wire [LINE_AW+1:0] narrow_ra={read_group,scan_x[2:1]};
  wire [9:0] parity_q[0:1];
  reg visible_q;
  always @(posedge clk)visible_q<=scan_x<320;
  for(p=0;p<2;p=p+1)begin:parity
   localparam [0:0] P=p;
   wire first_here=pixel_x[0]==P;
   wire selected_valid=first_here?valid_first:valid_second;
   wire [3:0] lane_mask=first_here?(4'b1<<pixel_x[2:1]):(4'b1<<pixel_x2[2:1]);
   wire [3:0] be=clear?4'hf:(selected_valid?lane_mask:4'b0);
   // Coordinate-only selection retains Q162's early address steering.
   wire [LINE_AW-1:0] wa=(p==0&&pixel_x[2:0]==3'd7&&!clear)?wrap_wa:common_wa;
   wire [9:0] pen_word=clear?10'b0:(first_here?{1'b1,pixel_pen}:{1'b1,pixel_pen2});
   dg_q163_sprite_parity_ram #(.AW(LINE_AW)) mem(.clk(clk),.wa(wa),.ra(narrow_ra),.be(be),.wd({4{pen_word}}),.q(parity_q[p]));
  end
  assign line_sample=visible_q?parity_q[rd_lane[0]]:10'b0;
 end else begin:g_legacy_lines
  wire [9:0] lane_q[0:7];
 for(i=0;i<8;i=i+1)begin:lanes
  localparam [2:0] I=i;
  wire clear=lstate==L_CLEAR;
  wire w1=lstate==L_RENDER&&pixel_valid&&pixel_x<320&&pixel_x[2:0]==I&&pixel_y==line_tag;
  wire w2=lstate==L_RENDER&&pixel_valid2&&pixel_x2<320&&pixel_x2[2:0]==I&&pixel_y==line_tag;
  // Lane zero writes the following group exactly when x is lane seven.
  // In the native branch compute address steering from coordinate only,
  // not late pixel/ROM/coverage validity. No-write address is unobserved.
  // Clear and fallback selection are unchanged.
  wire wrap_select=CLIP_DICT?(pixel_x[2:0]==3'd7&&!clear):(w2&&!clear);
  wire [LINE_AW-1:0] wa=(i==0&&wrap_select)?wrap_wa:common_wa;
  wire [LINE_AW-1:0] ra=front_base+LINE_AW'(scan_x<320?scan_x[8:3]:6'd0);
  wire [9:0] wd=clear?10'b0:(w1?{1'b1,pixel_pen}:{1'b1,pixel_pen2});
  wire [9:0] q;reg visible_q;
  always @(posedge clk)visible_q<=scan_x<320;
  dg498_line_ram #(.AW(LINE_AW),.DW(10),.DEPTH(LINE_DEPTH)) mem(.clk(clk),.we(clear||w1||w2),.wa(wa),.ra(ra),.wd(wd),.q(q));
  assign lane_q[i]=visible_q?q:10'b0;

 end
  assign line_sample=lane_q[rd_lane];
 end endgenerate
 always @(posedge clk)begin
  if(reset)begin pstate<=P_IDLE;current_frame<=0;prepare_fault<=0;prep_epoch_valid<=0;end
  else begin
   if(frame_boundary)begin current_frame<=0;prep_epoch_valid<=0;end
   if(!quiesce&&frame_prepare&&!prepare_accept)prepare_fault<=1;
   case(pstate)
    P_IDLE:if(prepare_accept)begin current_frame<=0;prep_epoch_valid<=1;pstate<=P_WALK;end
    P_WALK:if(walk_done)pstate<=P_DRAIN;
    P_DRAIN:if(command_ready)pstate<=P_END;
    P_END:pstate<=P_BUILD;
    P_BUILD:if(overflow)begin prepare_fault<=1;pstate<=P_IDLE;end
     else if(loaded)begin current_frame<=prep_epoch_valid&&!frame_boundary;pstate<=P_IDLE;end
    default:pstate<=P_IDLE;
   endcase
  end
 end
 always @(posedge clk)begin
  if(reset)begin early_engine_done<=0;lstate<=L_IDLE;front_bank<=0;front_valid<=0;front_tag<=0;line_tag<=0;render_info<=0;render_base<=0;front_base<=0;clear_index<=0;rd_bank_q<=0;rd_valid_q<=0;rd_lane<=0;missed_lines<=0;slot_valid<=0;next_line<=8;end
  else begin
   rd_lane<=scan_x[2:0];rd_bank_q<=front_bank;rd_valid_q<=front_valid&&scan_y<240&&front_tag==scan_y+9'd8;
   if(CLIP_DICT!=0&&lstate==L_CLEAR&&engine_done)early_engine_done<=1;
   case(lstate)
    L_IDLE:if(frame_ready&&next_late)next_line<=target;
     else if(can_start&&!frame_boundary&&!prepare_accept)begin early_engine_done<=0;line_tag<=next_line;render_info<=next_info;render_base<=next_base;next_line<=next_line+1'b1;clear_index<=0;lstate<=L_CLEAR;end
    L_CLEAR:if(clear_index==39)lstate<=(CLIP_DICT!=0)?L_RENDER:L_START;else clear_index<=clear_index+1'b1;
    L_START:lstate<=L_RENDER;
    L_RENDER:if(line_engine_done)begin
     if(frame_ready&&render_ahead&&!(boundary&&visible_window&&line_tag==target))begin slot_valid[render_slot]<=1;end
     lstate<=L_IDLE;
    end
    default:lstate<=L_IDLE;
   endcase
   if(boundary)begin
    if(active_line)slot_valid[release_info[5:0]]<=0;
    if(visible_window&&!quiesce)begin
     front_bank<=target_slot;front_base<=target_base;front_tag<=target;
     if(frame_ready&&((slot_valid[target_slot]&&target_tag==target_info[9:6])||
        completed_target_now))front_valid<=1;
     else begin front_valid<=0;missed_lines<=missed_lines+1'b1;end
    end else front_valid<=0;
   end
   if(frame_boundary||prepare_accept)begin slot_valid<=0;next_line<=8;front_valid<=0;end
  end
 end
 assign diag_sprite_page=816'b0;
endmodule

// One 32x4 MLAB per slot-address high bit, both asynchronous reads.
module dg_q009_sprite_slot_tag(input wire clk,we,input wire [5:0] wa,ra,
 input wire [3:0] wd,output wire [3:0] q);
 wire [3:0] lo,hi;
 dg_q009_slot_tag_mlab bank0(.clk(clk),.we(we&&!wa[5]),.wa(wa[4:0]),.ra(ra[4:0]),.wd(wd),.q(lo));
 dg_q009_slot_tag_mlab bank1(.clk(clk),.we(we&&wa[5]),.wa(wa[4:0]),.ra(ra[4:0]),.wd(wd),.q(hi));
 assign q=ra[5]?hi:lo;
endmodule

module dg_q009_slot_tag_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [3:0] wd,output wire [3:0] q);
`ifdef SIMULATION
 reg [3:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(4),.widthad(5),.numwords(32),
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

// Q163 original local mixed-width line memory, derived from existing
// Q014 OLD_DATA single-clock primitive contract, not an external RTL import.
// 2048x40 logical write / 8192x10 read at AW=11; byte enables are 10 bits.
module dg_q163_sprite_parity_ram #(parameter integer AW=11)(
 input wire clk,input wire [AW-1:0] wa,input wire [AW+1:0] ra,
 input wire [3:0] be,input wire [39:0] wd,output wire [9:0] q);
`ifdef SIMULATION
 reg [39:0] mem[0:(1<<AW)-1];
 reg [9:0] qr=0;
 initial for(integer i=0;i<(1<<AW);i=i+1)mem[i]=0;
 always @(posedge clk)begin
  for(integer i=0;i<4;i=i+1)if(be[i])mem[wa][i*10+:10]<=wd[i*10+:10];
  qr<=mem[ra[AW+1:2]][ra[1:0]*10+:10];
 end
 assign q=qr;
`else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(40),.widthad_a(AW),.numwords_a(1<<AW),
 .width_b(10),.widthad_b(AW+2),.numwords_b(1<<(AW+2)),.width_byteena_a(4),.width_byteena_b(1),
 .byte_size(10),.address_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),
 .read_during_write_mode_mixed_ports("OLD_DATA"),.ram_block_type("M10K"),
 .intended_device_family("Cyclone V"),.power_up_uninitialized("FALSE")
 ) ram(.clock0(clk),.clocken0(1'b1),.address_a(wa),.data_a(wd),.wren_a(|be),.rden_a(1'b0),.q_a(),
 .address_b(ra),.data_b(10'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(q),
 .byteena_a(be),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
`endif
endmodule
