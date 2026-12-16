// Current-frame sprite scanout candidate. Caller issues frame_prepare
// only after sprite DMA and table updates are stable in vblank.
// Descriptor/mask build during vblank, then render next visible line.
// No whole-frame sprite buffer; one line of latency only.
module deco32_sprite_scanline_diag_drain #(parameter integer SLOT_AW=4)(
 input wire clk,reset,diag_cold_reset,ce_pixel,quiesce,output wire sprite_idle,input wire [8:0] h,v,
 input wire frame_prepare,frame_odd,output wire prepare_ready,prepare_accept,descriptor_read_active,input wire [15:0] sprite_ctrl,
 output wire table_req,output wire [2:0] table_sel,output wire [12:0] table_addr,
 input wire table_valid,input wire [15:0] table_data,
 output wire rom_req,output wire [22:0] rom_addr,input wire rom_valid,input wire [63:0] rom_data,
 input wire [8:0] scan_x,scan_y,output wire [9:0] scan_pixel,
 output reg [15:0] missed_lines,output wire diag_miss_event,output reg prepare_fault,output wire frame_ready,output wire [815:0] diag_sprite_page
);
 localparam P_IDLE=0,P_WALK=1,P_DRAIN=2,P_END=3,P_BUILD=4;
 reg [2:0] pstate;
 reg current_frame,prep_epoch_valid;
 wire frame_boundary=ce_pixel&&h==0&&v==248;
 wire walk_busy,walk_done,command_valid,command_ready;
 wire [146:0] command_data;
 wire desc_valid,desc_ready;wire [204:0] desc_data;
 wire loaded,overflow,engine_busy,engine_done;wire [13:0] descriptor_count;
 localparam L_IDLE=0,L_CLEAR=1,L_START=2,L_RENDER=3,L_PREP=4;
 reg [2:0] lstate;
 localparam SLOTS=1<<SLOT_AW;
 // Pack the 40 real eight-pixel groups per scanline instead of 64.
 localparam LINE_DEPTH=SLOTS*40;
 localparam LINE_AW=$clog2(LINE_DEPTH);
 wire [LINE_AW-1:0] render_base=(LINE_AW'(render_slot)<<5)+(LINE_AW'(render_slot)<<3);
 wire [LINE_AW-1:0] front_base=(LINE_AW'(front_bank)<<5)+(LINE_AW'(front_bank)<<3);
 reg front_valid,rd_valid_q;
 reg [SLOT_AW-1:0] front_bank,rd_bank_q;
 reg [SLOTS-1:0] slot_valid;
 reg [8:0] slot_tag[0:SLOTS-1];
 reg [8:0] next_line;
 wire [SLOT_AW-1:0] render_slot=line_tag[SLOT_AW-1:0],next_slot=next_line[SLOT_AW-1:0],target_slot=target[SLOT_AW-1:0];
 wire active_line=v>=8&&v<248;
 wire next_late=active_line&&next_line<=v;
 wire target_ahead=next_line<248&&(v>=248||v<8||next_line>v);
 wire render_ahead=v>=248||v<8||line_tag>v;
 wire can_start=!quiesce&&frame_ready&&target_ahead&&!slot_valid[next_slot]&&!(front_valid&&front_bank==next_slot);
 reg [8:0] line_tag,front_tag;
 reg [5:0] clear_index;
 reg [2:0] rd_lane;
 wire [9:0] lane_q[0:7];
 wire visible_window=v>=7&&v<247;
 wire [8:0] target=v+1'b1;
 wire boundary=ce_pixel&&h==441;
 assign diag_miss_event=!reset&&boundary&&visible_window&&!quiesce&&!(frame_ready&&slot_valid[target_slot]&&slot_tag[target_slot]==target);
 assign prepare_ready=!quiesce&&pstate==P_IDLE&&lstate==L_IDLE&&!engine_busy&&
    (v>=248||v<7)&&command_ready&&!frame_boundary;
 assign prepare_accept=frame_prepare&&prepare_ready;
 assign descriptor_read_active=(pstate==P_WALK)||prepare_accept;
 wire pixel_valid,pixel_valid2;wire [8:0] pixel_x,pixel_pen,pixel_pen2;wire [8:0] pixel_x2=pixel_x+1'b1;wire [7:0] pixel_y;
 assign sprite_idle=quiesce&&pstate==P_IDLE&&lstate==L_IDLE&&!engine_busy&&!walk_busy&&!table_req&&!rom_req&&command_ready;
 assign frame_ready=current_frame&&loaded&&!overflow;
 assign scan_pixel=front_valid&&rd_valid_q&&rd_bank_q==front_bank?lane_q[rd_lane]:10'b0;
 deco32_sprite_command_walk walk(.clk(clk),.reset(reset),.start(prepare_accept),.frame_odd(frame_odd),.sprite_ctrl(sprite_ctrl),
 .busy(walk_busy),.done(walk_done),.table_req(table_req),.table_sel(table_sel),.table_addr(table_addr),.table_valid(table_valid),.table_data(table_data),
 .command_valid(command_valid),.command_ready(command_ready),.command_data(command_data));
 deco32_sprite_line_prepare_lut prep(.clk(clk),.reset(reset),.command_valid(command_valid),.command_ready(command_ready),.command_data(command_data),
 .desc_valid(desc_valid),.desc_ready(desc_ready),.desc_data(desc_data));
 deco32_sprite_line_engine_mask4 #(.AW(13),.CAPACITY(5120)) engine(.clk(clk),.reset(reset),.load_start(prepare_accept),.load_end(pstate==P_END),.load_valid(desc_valid),.load_data(desc_data),.load_ready(desc_ready),
 .loaded(loaded),.overflow(overflow),.count(descriptor_count),.start(lstate==L_START),.line_y(line_tag[7:0]),.busy(engine_busy),.done(engine_done),
 .rom_req(rom_req),.rom_addr(rom_addr),.rom_valid(rom_valid),.rom_data(rom_data),.pixel_valid(pixel_valid),.pixel_valid2(pixel_valid2),.pixel_ready(lstate==L_RENDER),
 .pixel_x(pixel_x),.pixel_y(pixel_y),.pixel_pen(pixel_pen),.pixel_pen2(pixel_pen2));
 // All adjacent writes share a group except the lane 7 to lane 0 wrap.
 wire [LINE_AW-1:0] common_wa=render_base+LINE_AW'(lstate==L_CLEAR?clear_index:pixel_x[8:3]);
 wire [LINE_AW-1:0] wrap_wa=render_base+LINE_AW'(pixel_x2[8:3]);
 genvar i;
 generate
 for(i=0;i<8;i=i+1)begin:lanes
  localparam [2:0] I=i;
  wire clear=lstate==L_CLEAR;
  wire w1=lstate==L_RENDER&&pixel_valid&&pixel_x<320&&pixel_x[2:0]==I&&pixel_y==line_tag;
  wire w2=lstate==L_RENDER&&pixel_valid2&&pixel_x2<320&&pixel_x2[2:0]==I&&pixel_y==line_tag;
  wire [LINE_AW-1:0] wa=(i==0&&w2&&!clear)?wrap_wa:common_wa;
  wire [LINE_AW-1:0] ra=front_base+LINE_AW'(scan_x<320?scan_x[8:3]:6'd0);
  wire [9:0] wd=clear?10'b0:(w1?{1'b1,pixel_pen}:{1'b1,pixel_pen2});
  wire [9:0] q;reg visible_q;
  always @(posedge clk)visible_q<=scan_x<320;
  dg498_line_ram #(.AW(LINE_AW),.DW(10),.DEPTH(LINE_DEPTH)) mem(.clk(clk),.we(clear||w1||w2),.wa(wa),.ra(ra),.wd(wd),.q(q));
  assign lane_q[i]=visible_q?q:10'b0;

 end
 endgenerate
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
  if(reset)begin lstate<=L_IDLE;front_bank<=0;front_valid<=0;front_tag<=0;line_tag<=0;clear_index<=0;rd_bank_q<=0;rd_valid_q<=0;rd_lane<=0;missed_lines<=0;slot_valid<=0;next_line<=8;end
  else begin
   rd_lane<=scan_x[2:0];rd_bank_q<=front_bank;rd_valid_q<=front_valid&&scan_y<240&&front_tag==scan_y+9'd8;
   case(lstate)
    L_IDLE:if(frame_ready&&next_late)next_line<=v+1'b1;
     else if(can_start&&!frame_boundary&&!prepare_accept)begin line_tag<=next_line;next_line<=next_line+1'b1;clear_index<=0;lstate<=L_CLEAR;end
    L_CLEAR:if(clear_index==39)lstate<=L_START;else clear_index<=clear_index+1'b1;
    L_START:lstate<=L_RENDER;
    L_RENDER:if(engine_done)begin
     if(frame_ready&&render_ahead&&!(boundary&&visible_window&&line_tag==target))begin slot_valid[render_slot]<=1;slot_tag[render_slot]<=line_tag;end
     lstate<=L_IDLE;
    end
    default:lstate<=L_IDLE;
   endcase
   if(boundary)begin
    if(active_line)slot_valid[v[SLOT_AW-1:0]]<=0;
    if(visible_window&&!quiesce)begin
     front_bank<=target_slot;front_tag<=target;
     if(frame_ready&&slot_valid[target_slot]&&slot_tag[target_slot]==target)front_valid<=1;
     else begin front_valid<=0;missed_lines<=missed_lines+1'b1;end
    end else front_valid<=0;
   end
   if(frame_boundary||prepare_accept)begin slot_valid<=0;next_line<=8;front_valid<=0;end
  end
 end
 assign diag_sprite_page=816'b0;
endmodule



// Pack scanline slots into shallow physical M10K banks; one synchronous read
// and one independent write per cycle, same-clock OLD_DATA as before.
module dg498_line_ram #(parameter integer AW=12,DW=10,DEPTH=2560)(
 input wire clk,we,input wire [AW-1:0] wa,ra,input wire [DW-1:0] wd,output wire [DW-1:0] q);
 localparam integer BA=AW<10?AW:10, BDEPTH=1<<BA, NB=(DEPTH+BDEPTH-1)/BDEPTH;
 localparam integer BW=NB<=1?1:$clog2(NB);
 wire [AW-1:0] wb=wa>>BA,rb=ra>>BA;
 reg [BW-1:0] read_bank;
 wire [DW-1:0] bank_q[0:NB-1];
 always @(posedge clk)read_bank<=rb[BW-1:0];
 genvar b;
 generate for(b=0;b<NB;b=b+1)begin:bank
  localparam integer REM=DEPTH-b*BDEPTH;
  localparam integer WORDS=REM<BDEPTH?REM:BDEPTH;
  localparam integer SA=WORDS<=1?1:$clog2(WORDS);
  dg297_line_ram #(.AW(SA),.DW(DW),.DEPTH(1<<SA)) ram(
   .clk(clk),.we(we&&wb==b),.wa(wa[SA-1:0]),.ra(ra[SA-1:0]),.wd(wd),.q(bank_q[b]));
 end endgenerate
 assign q=bank_q[read_bank];
endmodule
