// U734 source-only original MAME aligned burst line buffers, not production RTL.
// Ports 4/5/6 of unified SDRAM x2 must be muxed to these THREE independent modules
// ONLY in GP2 profile. Line data are valid only after complete 80/81 SDRAM bursts.
module gp2_bg_line_sdram_dma #(parameter LAYER=0)(
 input wire clk,reset,active,rom_loaded,
 input wire frame_prime,line_start,
 input wire committed_write,input wire[24:0] committed_addr,
 input wire[15:0] committed_data,input wire[1:0] committed_be,
 input wire[7:0]raster_y,
 input wire[8:0]raster_x,
 input wire[15:0]scrollx0,scrolly0,scrollx1,scrolly1,
 output reg sdr_req,
 output reg[24:0]sdr_addr,
 input wire sdr_ack,input wire[63:0]sdr_data,
 output reg[15:0]pixel_word,
 output reg pixel_valid,
 output reg[15:0]line_late,lines_completed,
 output wire line_prefetch_busy
);
// M1821: register physical commit atomically, isolating fast ACK and address mux.
(* preserve *) reg committed_write_q=0;
(* preserve *) reg [24:0] committed_addr_q=0;
(* preserve *) reg [15:0] committed_data_q=0;
(* preserve *) reg [1:0] committed_be_q=0;
always @(posedge clk) begin
 committed_write_q<=active&&rom_loaded&&!reset&&committed_write;
 committed_addr_q<=committed_addr;
 committed_data_q<=committed_data;
 committed_be_q<=committed_be;
end
localparam[1:0] IDLE=0,REQ=1,DROP=2;
reg [1:0]state=IDLE;
reg [6:0]fetch_ix=0,fetch_limit=0;
reg [7:0]fetch_y=0,display_y=0;
// Ready metadata aliases the completed fill: any refill clears ready.
wire [7:0]ready_y=fetch_y;
 // M1475: only a real early-line CE commits the active display line.
 // raster_y changes 7 clocks before that CE, so it is not itself a deadline.
 reg [7:0] committed_y=0;
 reg committed_valid=0;
 wire [7:0] deadline_y=line_start?raster_y:committed_y;
 wire deadline_valid=line_start||committed_valid;
 wire missed_current=(LAYER!=0)&&deadline_valid&&!frame_prime&&
                     deadline_y<8'd239&&fetch_y<=deadline_y;
reg [15:0]fetch_sx0=0,fetch_sy0=0,fetch_sx1=0,fetch_sy1=0;
reg readbank=0,fillbank=1,ready=0,read_valid=0;
wire readybank=fillbank;
reg[1:0] read_offset=0,fill_offset=0;
wire [1:0]ready_offset=fill_offset;

wire[15:0]read0,read1;
// M403: capture SDRAM beat/row/bank atomically, then write inferred M10K on
// following 48 MHz core edge; no changes to request or ACK protocol.
reg[63:0]m403_data_q=0;
reg[6:0]m403_addr_q=0;
reg m403_wr0_q=0,m403_wr1_q=0;
reg[1:0]read_lane=0;
reg readbank_d=0,read_valid_d=0;
wire [6:0]rdbeat=({1'b0,raster_x}+{6'd0,read_offset})>>2;
wire[1:0]rdlane=(raster_x[1:0]+read_offset);
wire plan_valid;wire[24:0]plan_addr;wire[1:0]plan_offset;
 // M540: a second purely combinational address calculation for next beat.
 // Existing shared SDRAM request stays deasserted until ACK has dropped.
 wire[6:0] next_ix=fetch_ix+7'd1;
 wire next_plan_valid;wire[24:0]next_plan_addr;wire[1:0]next_unused_lane;
wire [7:0] fetched_physical_y=fetch_y+(LAYER==1?fetch_sy0[7:0]:fetch_sy1[7:0])+8'd11;
wire [8:0] source_x=(LAYER==1?fetch_sx0[8:0]+9'd67:fetch_sx1[8:0]+9'd66);
generate if(LAYER==1 || LAYER==2)begin:shared_bg8_plan
  // GP2 physical BG8 has a 512-word circular row. The current
  // and next aligned burst differ only in the low 7-bit word group.
  wire [7:0] region_prefix=(LAYER==1)?8'hc8:8'hc9;
  // P011: REQ without an asserted request is reachable only for first beat.
  // DROP uses registered last SDRAM address: increment its circular group.
  wire [6:0] burst_group=source_x[8:2];
  wire [6:0] next_burst_group=sdr_addr[8:2]+7'd1;
  wire valid_y=fetch_y<8'd240;
  wire [6:0] limit_ix=(source_x[1:0]==0)?7'd80:7'd81;
  assign plan_valid=valid_y && fetch_ix<limit_ix;
  assign next_plan_valid=valid_y && next_ix<limit_ix;
  assign plan_addr=valid_y?{region_prefix,fetched_physical_y,burst_group,2'b00}:25'd0;
  assign next_plan_addr=valid_y?{region_prefix,fetched_physical_y,next_burst_group,2'b00}:25'd0;
  assign plan_offset=valid_y?source_x[1:0]:2'd0;
  assign next_unused_lane=plan_offset;
 end else begin:generic_plan
 gp2_raster_3layer_burst_addr u_precalc_next_beat(
  .line_y(fetch_y),.scrollx0(fetch_sx0),.scrolly0(fetch_sy0),
  .scrollx1(fetch_sx1),.scrolly1(fetch_sy1),
  .layer(LAYER[1:0]),.burst_ix(next_ix),
  .valid(next_plan_valid),.sdram_word_base(next_plan_addr),
  .first_pixel_lane(next_unused_lane));

gp2_raster_3layer_burst_addr u_plan(
 .line_y(fetch_y),.scrollx0(fetch_sx0),.scrolly0(fetch_sy0),
 .scrollx1(fetch_sx1),.scrolly1(fetch_sy1),
 .layer(LAYER[1:0]),.burst_ix(fetch_ix),
 .valid(plan_valid),.sdram_word_base(plan_addr),
 .first_pixel_lane(plan_offset));
end endgenerate
wire enabled=active&&rom_loaded&&!reset;
assign line_prefetch_busy=(state!=IDLE);
wire scroll_match=(LAYER==0) ||
 (LAYER==1 ? (fetch_sx0[8:0]==scrollx0[8:0] && fetch_sy0[7:0]==scrolly0[7:0]) :
             (fetch_sx1[8:0]==scrollx1[8:0] && fetch_sy1[7:0]==scrolly1[7:0]));
wire same_row_write=committed_write_q && ((LAYER==1&&committed_addr_q[24:17]==8'hc8)||(LAYER==2&&committed_addr_q[24:17]==8'hc9)) && committed_addr_q[16:9]==fetched_physical_y;
wire [6:0] source_group_delta=committed_addr_q[8:2]-source_x[8:2];
wire [8:0] source_delta={source_group_delta,committed_addr_q[1:0]};
wire row_hit=same_row_write&&(source_group_delta<((source_x[1:0]==0)?7'd80:7'd81));

// M1723: direct byte-lane write forwarding to prefetched and displayed bank.
// A display write uses physical row/scroll latched when that row was selected.
// The future row and displayed row may need independent write ports.
reg [8:0] display_source_x=0;
reg [7:0] display_source_y=0;
wire [6:0] display_group_delta=committed_addr_q[8:2]-display_source_x[8:2];
wire [8:0] display_delta={display_group_delta,committed_addr_q[1:0]};
wire display_hit=enabled&&committed_write_q&&read_valid&&
 ((LAYER==1&&committed_addr_q[24:17]==8'hc8)||(LAYER==2&&committed_addr_q[24:17]==8'hc9))&&
 committed_addr_q[16:9]==display_source_y&&
 (display_group_delta<((display_source_x[1:0]==0)?7'd80:7'd81));

// M1737: ACK captures a new burst for the following edge, so an earlier
// beat patch can use the RAM port on the ACK edge itself. Current-beat
// CPU writes merge into the outstanding read result before publication.
wire fill_port_busy=m403_wr0_q||m403_wr1_q;
wire current_hit=row_hit&&state==REQ&&source_delta[8:2]==fetch_ix;
wire current_writeback=row_hit&&state==DROP&&source_delta[8:2]==fetch_ix&&fill_port_busy;
wire patch_fill=(state!=IDLE)&&
 ((source_delta[8:2]<fetch_ix)||(state==DROP&&source_delta[8:2]==fetch_ix))&&!fill_port_busy;
reg [7:0] beat_be=0;
// P011: pre-ACK patch bytes share m403_data_q with ACK result.
// Those lifetimes cannot overlap: DROP commits ACK buffer before next REQ.
wire [7:0] commit_mask={6'd0,committed_be_q}<<(source_delta[1:0]*2);
wire [63:0] commit_word={4{committed_data_q}};
wire [63:0] fresh_beat,writeback_beat;
genvar j;
generate for(j=0;j<8;j=j+1)begin:merge_byte
 assign fresh_beat[j*8+:8]=(current_hit&&commit_mask[j])?commit_word[j*8+:8]:
     beat_be[j]?m403_data_q[j*8+:8]:sdr_data[j*8+:8];
 assign writeback_beat[j*8+:8]=(current_writeback&&commit_mask[j])?commit_word[j*8+:8]:m403_data_q[j*8+:8];
end endgenerate
always @(posedge clk)begin
 if(!enabled||state!=REQ||(sdr_req&&sdr_ack))beat_be<=0;
 else if(current_hit)begin
  beat_be<=beat_be|commit_mask;

 end
end

// One deferred write for a collision with the single-cycle fill write port.
// Preserve age/order: deferred write drains before a new patch to that bank.
reg defer_valid=0,defer_bank=0;
reg[6:0] defer_addr=0;
reg[1:0] defer_lane=0,defer_be=0;
reg[15:0] defer_data=0;
wire patch_target_bank=(state==IDLE)?readybank:fillbank;
wire earlier_hit=state!=IDLE&&source_delta[8:2]<fetch_ix;
wire patch_eligible=enabled&&row_hit&&
 ((ready&&state==IDLE)||earlier_hit||(state==DROP&&source_delta[8:2]==fetch_ix&&!fill_port_busy))&&
 !dirty_row&&!frame_prime&&(!line_start||(state==IDLE&&ready&&ready_y==raster_y&&scroll_match));
wire defer_drain=enabled&&defer_valid&&!frame_prime&&
 !(defer_bank?m403_wr1_q:m403_wr0_q);
wire pending_same=defer_valid&&defer_bank==patch_target_bank;
wire new_busy=patch_target_bank?m403_wr1_q:m403_wr0_q;
wire patch_ready=patch_eligible&&!new_busy&&!pending_same;
wire defer_accept=patch_eligible&&(new_busy||pending_same)&&
 (!defer_valid||defer_drain)&&!line_start;
wire patch_handled=patch_ready||defer_accept;
always @(posedge clk)begin
 if(!enabled||frame_prime||(line_start&&state==IDLE))defer_valid<=0;
 else begin
  if(defer_drain)defer_valid<=0;
  if(defer_accept)begin
   defer_valid<=1;defer_bank<=patch_target_bank;
   defer_addr<=source_delta[8:2];defer_lane<=source_delta[1:0];
   defer_be<=committed_be_q;defer_data<=committed_data_q;
  end
 end
end
// A deferred patch must finish before the ready bank becomes a display bank.
// If its port is unexpectedly occupied at that boundary, fail closed.
wire defer0=defer_drain&&!defer_bank;
wire defer1=defer_drain&&defer_bank;
wire direct0=patch_ready&&!patch_target_bank;
wire direct1=patch_ready&&patch_target_bank;
wire display_patch=display_hit&&!frame_prime&&
 !(line_start&&state==IDLE&&!line_match)&&
 !(patch_ready&&patch_target_bank==readbank)&&
 !(defer_drain&&defer_bank==readbank)&&
 !(readbank?m403_wr1_q:m403_wr0_q);
wire disp0=display_patch&&!readbank,disp1=display_patch&&readbank;
wire[6:0] wa0=defer0?defer_addr:direct0?source_delta[8:2]:disp0?display_delta[8:2]:m403_addr_q;
wire[6:0] wa1=defer1?defer_addr:direct1?source_delta[8:2]:disp1?display_delta[8:2]:m403_addr_q;
wire[7:0] be0=defer0?({6'd0,defer_be}<<(defer_lane*2)):direct0?commit_mask:disp0?commit_mask:8'hff;
wire[7:0] be1=defer1?({6'd0,defer_be}<<(defer_lane*2)):direct1?commit_mask:disp1?commit_mask:8'hff;
wire[63:0] wd0=defer0?{4{defer_data}}:(direct0||disp0)?commit_word:writeback_beat;
wire[63:0] wd1=defer1?{4{defer_data}}:(direct1||disp1)?commit_word:writeback_beat;
gp2_m1730_lane_ram_p004 b0(.clk(clk),.wa(wa0),.ra(rdbeat),.lane(rdlane),.wd(wd0),
 .we(defer0||direct0||disp0||m403_wr0_q),.be(be0),.q(read0));
gp2_m1730_lane_ram_p004 b1(.clk(clk),.wa(wa1),.ra(rdbeat),.lane(rdlane),.wd(wd1),
 .we(defer1||direct1||disp1||m403_wr1_q),.be(be1),.q(read1));
reg dirty_row=0;
wire line_match=ready&&ready_y==raster_y&&scroll_match&&!dirty_row&&!(row_hit&&!patch_ready)&&(!defer_valid||defer_drain);
wire [15:0]selected=readbank_d?read1:read0;
// M1836: same-pixel registered write forwarding at the final pixel register.
reg [6:0] read_beat_d=0;
wire [15:0] old_pixel=selected;
wire direct_pixel_hit=display_hit&&read_valid_d&&(readbank_d==readbank)&&
 display_delta[8:2]==read_beat_d&&display_delta[1:0]==read_lane;
wire [15:0] forwarded_pixel={
 (direct_pixel_hit&&committed_be_q[1])?committed_data_q[15:8]:old_pixel[15:8],
 (direct_pixel_hit&&committed_be_q[0])?committed_data_q[7:0]:old_pixel[7:0]};
initial begin
 sdr_req=0;sdr_addr=0;pixel_word=0;pixel_valid=0;
 line_late=0;lines_completed=0;
end
always @(posedge clk)begin
 m403_wr0_q<=enabled&&state==REQ&&sdr_req&&sdr_ack&&!fillbank;
 m403_wr1_q<=enabled&&state==REQ&&sdr_req&&sdr_ack&&fillbank;
 if(enabled&&state==REQ&&sdr_req&&sdr_ack)begin
  m403_data_q<=fresh_beat;
  m403_addr_q<=fetch_ix;
 end else if(enabled&&current_hit)begin
  // No ACK: save just committed byte lanes. ACK branch above supersedes these.
  for(integer j=0;j<8;j=j+1)
   if(commit_mask[j])m403_data_q[j*8+:8]<=commit_word[j*8+:8];
 end
 read_lane<=rdlane;
 readbank_d<=readbank;
 read_valid_d<=enabled&&read_valid&&display_y==raster_y;
 read_beat_d<=rdbeat;
 pixel_word<=forwarded_pixel;
 pixel_valid<=read_valid_d;
 if(!enabled)begin
  state<=IDLE;fetch_ix<=0;fetch_limit<=0;
  sdr_req<=0;sdr_addr<=0;
  readbank<=0;fillbank<=1;
  ready<=0;read_valid<=0;display_y<=0;
  line_late<=0;lines_completed<=0;committed_y<=0;committed_valid<=0;dirty_row<=0;
 end else begin
  // A write to a not-yet-requested later beat is fetched normally.
  // Never exempt the current beat (read and write ordering may overlap).
  if(row_hit&&!patch_handled&&!current_hit&&!current_writeback&&!(state!=IDLE&&source_delta[8:2]>fetch_ix))dirty_row<=1;
  if(frame_prime)committed_valid<=0;
  else if(line_start)begin committed_y<=raster_y;committed_valid<=1;end
  // Explicit frame prime fills line0 BEFORE line0 is displayed.
  // At line_start of visible y: display already-ready y, prefetch y+1.
  if(frame_prime || line_start)begin
   if(line_start)begin
    if(line_match)begin
      readbank<=readybank;
      read_offset<=ready_offset;
      display_y<=raster_y;
      display_source_x<=source_x;display_source_y<=fetched_physical_y;
      read_valid<=1;
      ready<=0;
    end else begin
      read_valid<=0;
      if(line_late!=16'hffff)line_late<=line_late+1'b1;
    end
   end
   if(state==IDLE)begin
    fetch_y<=frame_prime?8'd0:((raster_y==8'd239)?8'd0:(raster_y+8'd1));
    fetch_sx0<=scrollx0;fetch_sy0<=scrolly0;
    fetch_sx1<=scrollx1;fetch_sy1<=scrolly1;
    fetch_ix<=0;dirty_row<=0;
    fillbank<=frame_prime?~readbank:(line_match?~readybank:~readbank);
    ready<=0;
    state<=REQ;
   end
  end
  case(state)
   REQ:begin
    if(!sdr_req)begin
     if(plan_valid)begin
      sdr_addr<=plan_addr;
      if(fetch_ix==0)fill_offset<=plan_offset;
      sdr_req<=1;
     end else begin
      state<=IDLE;
      sdr_req<=0;
     end
    end
    if(sdr_req&&sdr_ack)begin
     // M403: write data already captured and committed on next clk edge.
     sdr_req<=0;
     state<=DROP;
    end
   end
   DROP:begin
    if(!sdr_ack)begin
     if(fetch_ix==((LAYER==0)?7'd79:(fill_offset==0?7'd79:7'd80)))begin
      if(missed_current)begin
       // Never expose a partially rendered or late line. Reuse the fill
       // bank for the NEXT display line immediately after the final ACK.
       // No extra RAM, no extra requests for already missed rows.
       fetch_y<=deadline_y+8'd1;
       fetch_sx0<=scrollx0;fetch_sy0<=scrolly0;
       fetch_sx1<=scrollx1;fetch_sy1<=scrolly1;
       fetch_ix<=0;ready<=0;state<=REQ;dirty_row<=0;
      end else begin
       state<=IDLE;
       ready<=1;
      end
      if(lines_completed!=16'hffff)lines_completed<=lines_completed+1'b1;
     end else begin
      fetch_ix<=next_ix;
       if(next_plan_valid)begin
        // Previous burst request has been low for full ACK deassertion.
        // Launch the *next* native BG8 burst now, no extra setup clock.
        state<=REQ;sdr_addr<=next_plan_addr;sdr_req<=1;
       end else begin state<=IDLE;sdr_req<=0;end
     end
    end
   end
   default:begin end
  endcase
 end
end
endmodule

module gp2_m1730_lane_ram_p004(input wire clk,input wire[6:0]wa,ra,input wire[1:0]lane,input wire[63:0]wd,input wire we,input wire[7:0]be,output wire[15:0]q);
 wire[63:0] raw_q;
 // The consumer only uses one 16-bit pixel lane from the 64-bit beat.
 // Register that lane alongside the RAM read address, and forward only
 // its two bytes. Same old-data RAM read and same cycle as the original.
 reg[1:0] bypass=0,lane_q=0;
 reg[15:0] bypass_data=0;
 always @(posedge clk)begin
  lane_q<=lane;
  bypass<=we&&wa==ra?be[{lane,1'b0}+:2]:2'b00;
  bypass_data<=wd[{lane,4'b0}+:16];
 end
 wire[15:0] raw_pixel=raw_q[{lane_q,4'b0}+:16];
 genvar i;generate for(i=0;i<2;i=i+1)begin:g
 assign q[i*8+:8]=bypass[i]?bypass_data[i*8+:8]:raw_pixel[i*8+:8];
 end endgenerate
 altsyncram ram(
  .clock0(clk),.address_a(wa),.data_a(wd),.wren_a(we),
  .rden_a(1'b0),.q_a(),.address_b(ra),.data_b(64'd0),
  .wren_b(1'b0),.rden_b(1'b1),.q_b(raw_q),
  .byteena_a(be),.byteena_b(1'b1),
  .aclr0(1'b0),.aclr1(1'b0),.addressstall_a(1'b0),.addressstall_b(1'b0),
  .clocken0(1'b1),.clocken1(1'b1),.clocken2(1'b1),.clocken3(1'b1),.eccstatus()
 );
 defparam ram.numwords_a=128,ram.widthad_a=7,ram.width_a=64,
  ram.numwords_b=128,ram.widthad_b=7,ram.width_b=64,
  ram.intended_device_family="Cyclone V",ram.lpm_type="altsyncram",
  ram.operation_mode="DUAL_PORT",ram.address_reg_b="CLOCK0",
  ram.outdata_reg_b="UNREGISTERED",ram.power_up_uninitialized="TRUE",
  ram.read_during_write_mode_mixed_ports="OLD_DATA",
  ram.width_byteena_a=8,ram.width_byteena_b=1,ram.byte_size=8,
  ram.ram_block_type="M10K";
endmodule
