// Lean synchronous APF BRIDGE frontend. Raw writes cannot be backpressured.
// RX FIFO absorbs bursts; overflow or invalid sequence is a hard, sticky fault.
// The SPI transport must supply coherent read/write strobes in this clock.
// A single direct ROM uses slot 0 and a 64MiB aperture at 0x10000000.
module dg_pocket_apf_bus #(
 parameter integer FIFO_ABITS=8,
 parameter [31:0] ASSET_BASE=32'h10000000,
 parameter [15:0] SLOT_BASE=16'd0,
 parameter [25:0] ROM_BYTES=26'h15d0010
)(
 input wire clk,reset,bridge_wr,bridge_rd,
 input wire [31:0] bridge_addr,bridge_wr_data,
 output wire [31:0] bridge_rd_data,
 input wire boot_ready,game_ready,load_fault,
 output reg load_request,
 output wire run_enable,
 output reg ingress_fault,
 output reg in_menu,
 output reg host_valid,output reg [2:0] host_op,
 output wire [15:0] host_slot_id,output wire [47:0] host_size_bytes,
 output wire [31:0] host_byte_offset,output reg [31:0] host_wdata,
 output wire host_auth_ok,
 input wire host_ready,host_done,host_error,
 output reg cfg_valid,input wire cfg_ready,
 output wire [3:0] cfg_speed_ui,output wire cfg_test_mode,
 output wire [15:0] cfg_dip_switch,
 output reg region_jp,
 output reg flash_disabled,
 output reg aux_cmd_valid,aux_cmd_write,
 output wire [47:0] aux_cmd_size,
 input wire aux_cmd_done,input wire [15:0] aux_cmd_result,
 output reg aux_complete,input wire aux_complete_done,input wire [15:0] aux_complete_result,
 input wire aux_restore_hold,aux_fault
);
 localparam [31:0] CMD=32'hf8000000,PARAM0=32'hf8000020,PARAM1=32'hf8000024;
 localparam [31:0] SETTINGS=32'h20000000,REGION=32'h20000004;
 // Same gfx/system clock as the overlay. Active-low enable keeps the default on.
 localparam [31:0] FLASH_CFG=32'h20000008;
 always @(posedge clk)begin
  if(reset)flash_disabled<=1'b0;
  else if(bridge_wr&&bridge_addr==FLASH_CFG)flash_disabled<=bridge_wr_data[0];
 end
 localparam [2:0] BEGIN=0,SLOT=1,WRITE=2,COMPLETE=3,ABORT=4;
 localparam [3:0] IDLE=0,START=1,OPEN=2,QUEUE_READ=3,WAIT_WRITE=4,
                  FINISH=5,ABORT_WAIT=6;
 reg [3:0] state;
 // The host command interface never reads the raw parameter registers:
 // PARAM0 bits 15:0 are used only for ROM-slot range, NVRAM ID, and in_menu.
 // PARAM0 high and PARAM1 high only indicate an oversized ROM/NVRAM transfer.
 // Keep the raw 25-bit legal ROM size, classify unusable high bits on write.
 reg param_slot_rom,param_slot_nv,param_menu,param0_hi,param1_hi;
 reg [3:0] param_slot_index,host_slot_index;
 reg host_slot_present;
 reg [25:0] param_size_lo;
 assign host_slot_id=host_slot_present?(SLOT_BASE+{12'b0,host_slot_index}):16'b0;
 // APF NVRAM (the sole aux recipient) admits only 128 or 448 write bytes,
 // and ignores the size for reads. Preserve these classes for every command.
 // Class 0 is invalid; class 3 is an exact empty optional save. Malformed lengths
 // remain distinct from empty and cannot be admitted as a valid length.
 reg [1:0] aux_size_class;
 assign aux_cmd_size=aux_size_class==2'd1 ? 48'd128:
                     aux_size_class==2'd2 ? 48'd448:aux_size_class==2'd3 ? 48'd0:48'hffffffffffff;
 reg [15:0] cmd_result;
 reg cmd_busy,session,slot_active,complete_pending,abort_sent,host_run;
 reg aux_cmd_pending,all_complete,aux_complete_seen,rom_complete_seen;
 reg [15:0] aux_result,rom_result;
 // The ROM aperture is 2^26 bytes. Count 32-bit words, not byte addresses.
 reg [23:0] received_words,sent_words,held_words;
 reg [22:0] held_size_chunks;
 wire [23:0] slot_words={held_size_chunks,1'b0};
 wire [31:0] received_bytes={6'b0,received_words,2'b0};
 assign host_byte_offset={6'b0,held_words,2'b0};
 assign host_size_bytes={22'b0,held_size_chunks,3'b0};
 reg [FIFO_ABITS:0] wp,rp;
 (* ramstyle="M10K" *) reg [31:0] fifo[0:(1<<FIFO_ABITS)-1];
 // Table M10K data and validity/control share the same registered read edge.
 wire [31:0] table_q;
 reg table_selected;
 reg [31:0] non_table_data;
 wire table_wr=!reset&&bridge_wr&&bridge_addr[31:8]==24'hf80020&&bridge_addr[1:0]==0;
 wire table_rd=!reset&&bridge_rd&&bridge_addr[31:8]==24'hf80020&&bridge_addr[1:0]==0;
 // Only advertise an auxiliary slot when the host actually declared its ID.
 wire table_entry_nvram,table_entry_valid;
 wire table_raw=table_rd&&!table_entry_nvram&&table_entry_valid;
 assign bridge_rd_data=table_selected?table_q:non_table_data;
 `ifdef SIMULATION
 reg [31:0] table_words[0:63];
 reg [31:0] table_read_q;
 always @(posedge clk) begin
  if(table_wr)table_words[bridge_addr[7:2]]<=bridge_wr_data;
  if(table_raw)table_read_q<=table_words[bridge_addr[7:2]];
 end
 assign table_q=table_read_q;
 `else
 altsyncram #(.operation_mode("DUAL_PORT"),.width_a(32),.widthad_a(6),.numwords_a(64),
  .width_b(32),.widthad_b(6),.numwords_b(64),.width_byteena_a(1),.width_byteena_b(1),
  .address_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),.outdata_reg_b("UNREGISTERED"),.read_during_write_mode_mixed_ports("OLD_DATA"),
  .ram_block_type("M10K"),.intended_device_family("Cyclone V"),.power_up_uninitialized("FALSE"))
 table_ram(.clock0(clk),.clocken0(1'b1),.address_a(bridge_addr[7:2]),.data_a(bridge_wr_data),
  .wren_a(table_wr),.rden_a(1'b0),.q_a(),.byteena_a(1'b1),.addressstall_a(1'b0),
  .address_b(bridge_addr[7:2]),.data_b(32'b0),.wren_b(1'b0),.rden_b(table_raw),.q_b(table_q),
  .byteena_b(1'b1),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
 `endif
 reg [7:0] meta_group_valid;
 wire [2:0] meta_group=bridge_addr[7:5];
 wire [15:0] meta_raw;
 wire [15:0] meta_default=16'b0;
 wire [15:0] meta_q=meta_group_valid[meta_group]?meta_raw:meta_default;
 assign table_entry_valid=meta_q[bridge_addr[4:2]];
 assign table_entry_nvram=meta_q[{2'b10,bridge_addr[4:3]}];
 wire [15:0] meta_word_mask=16'h0001<<bridge_addr[4:2];
 wire [15:0] meta_nv_mask=16'h0100<<bridge_addr[4:3];
 wire [15:0] meta_word_next=meta_q|meta_word_mask;
 wire [15:0] meta_next=bridge_addr[2]?meta_word_next:
    (meta_word_next&~meta_nv_mask)|
    ((bridge_wr_data==32'd2)?meta_nv_mask:16'b0);
 dg_q009_apf_meta_mlab metadata(.clk(clk),.we(table_wr),
    .wa({2'b0,meta_group}),.ra({2'b0,meta_group}),.wd(meta_next),.q(meta_raw));
 always @(posedge clk) if(reset)meta_group_valid<=0;
 else if(table_wr)meta_group_valid[meta_group]<=1;
 reg [31:0] target_status;
 reg target_announced;
 // Equal high pointer and different low bits means partially filled.
 wire empty=wp==rp;
 wire full=(wp[FIFO_ABITS]!=rp[FIFO_ABITS])&&(wp[FIFO_ABITS-1:0]==rp[FIFO_ABITS-1:0]);
 wire asset_write=bridge_wr && bridge_addr>=ASSET_BASE && bridge_addr<ASSET_BASE+32'h04000000;
 wire valid_write=slot_active&&!complete_pending&&!ingress_fault&&
                  bridge_addr==ASSET_BASE+received_bytes&&
                  // During slot_active, held size cannot change and received starts at zero.
                  // It increments only while below slot_words, so != is exact here.
                  received_words!=slot_words&&!full;
 wire accept_write=asset_write&&valid_write;
 wire size_hi=param0_hi||param1_hi;
 wire valid_slot=param_slot_rom&&!size_hi&&param_size_lo==ROM_BYTES;
 wire [1:0] param_aux_class=size_hi?2'd0:param_size_lo==26'd128 ? 2'd1:
                             param_size_lo==26'd448 ? 2'd2:param_size_lo==26'd0 ? 2'd3:2'd0;
 wire [15:0] input_slot=bridge_wr_data[15:0];
 wire [15:0] input_slot_index=input_slot-SLOT_BASE;
 wire input_slot_rom=input_slot==SLOT_BASE;
 wire [15:0] requested_command=bridge_wr_data[15:0];
 wire new_command=bridge_wr&&bridge_addr==CMD&&bridge_wr_data[31:16]==16'h434d;
 assign run_enable=boot_ready&&host_run&&!ingress_fault&&!load_fault&&!aux_restore_hold&&!aux_fault;
 // Stage independently compares accepted bytes against fixed regional CRCs;
 // this signal permits commit request, never bypasses hardware authentication.
 assign host_auth_ok=!ingress_fault&&!load_fault;
 reg [20:0] cfg_desired,cfg_held;
 reg cfg_dirty,region_locked;
 assign {cfg_speed_ui,cfg_test_mode,cfg_dip_switch}=cfg_held;
 always @(posedge clk) begin
  if(reset) begin cfg_desired<={4'd5,1'b0,16'hbfff};cfg_held<={4'd5,1'b0,16'hbfff};
   cfg_dirty<=0;cfg_valid<=0;region_jp<=0;region_locked<=0;
  end else begin
   if(cfg_valid&&cfg_ready) cfg_valid<=0;
   if(cfg_dirty&&(!cfg_valid||cfg_ready)) begin
    cfg_held<=cfg_desired;cfg_valid<=1;cfg_dirty<=0;
   end
   if(bridge_wr&&bridge_addr==SETTINGS) begin cfg_desired<=bridge_wr_data[20:0];cfg_dirty<=1;end
   // Region locked from first session request; changing active ROM region
   // must require a fresh cold boot / complete asset reload.
   if(load_request||session||boot_ready)region_locked<=1;
   if(bridge_wr&&bridge_addr==REGION&&!region_locked&&!load_request&&!session&&!boot_ready)
    region_jp<=bridge_wr_data[0];
  end
 end
 always @(posedge clk) begin
  if(reset) begin table_selected<=0;non_table_data<=0;target_status<=0;target_announced<=0;end
  else if(bridge_rd) begin
   table_selected<=table_raw;
   case(bridge_addr)
    CMD:non_table_data<=cmd_busy?32'h42550000:{16'h4f4b,cmd_result};
    32'hf8000004:non_table_data<=32'h00000020;
    32'hf8000008:non_table_data<=32'h00000040;
    32'hf8001000:non_table_data<=target_status;
    32'hf8001004:non_table_data<=32'hf8000060;
    32'hf8001008:non_table_data<=32'hf8000080;
    32'hf8000040:non_table_data<=0; // no grayscale / savestate capability
    SETTINGS:non_table_data<={11'b0,cfg_desired};
    REGION:non_table_data<={31'b0,region_jp};
    FLASH_CFG:non_table_data<={31'b0,flash_disabled};
    default:if(bridge_addr[31:8]==24'hf80020&&bridge_addr[1:0]==0)
      non_table_data<=
        table_entry_nvram?(bridge_addr[2]?32'd448:32'd2):
        32'd0;
     else non_table_data<=0;
   endcase
  end
  if(!reset) begin
   if(boot_ready&&!ingress_fault&&!load_fault&&!aux_restore_hold&&!aux_fault&&!target_announced) begin
    target_status<=32'h636d0140;target_announced<=1;
   end else if(bridge_wr&&bridge_addr==32'hf8001000&&target_announced &&
                (bridge_wr_data[31:16]==16'h6275||bridge_wr_data[31:16]==16'h6f6b))
    target_status<=bridge_wr_data;
  end
 end
 always @(posedge clk) begin
  if(reset) begin
   state<=IDLE;param_slot_rom<=0;
   param_slot_nv<=0;param_menu<=0;param0_hi<=0;param1_hi<=0;
   param_slot_index<=4'(16'd0-SLOT_BASE);param_size_lo<=0;cmd_result<=0;cmd_busy<=0;
   session<=0;slot_active<=0;complete_pending<=0;abort_sent<=0;host_run<=0;
   received_words<=0;sent_words<=0;wp<=0;rp<=0;
   load_request<=0;ingress_fault<=0;in_menu<=0;
   host_valid<=0;host_op<=0;host_slot_present<=0;host_slot_index<=0;held_size_chunks<=0;
   held_words<=0;host_wdata<=0;
   aux_cmd_valid<=0;aux_cmd_write<=0;aux_size_class<=0;aux_cmd_pending<=0;
   aux_complete<=0;all_complete<=0;aux_complete_seen<=0;rom_complete_seen<=0;aux_result<=0;rom_result<=0;
  end else begin
   aux_cmd_valid<=0;aux_complete<=0;
   if(aux_cmd_pending&&aux_cmd_done)begin aux_cmd_pending<=0;cmd_busy<=0;cmd_result<=aux_cmd_result;end
   if(all_complete&&aux_complete_done)begin aux_complete_seen<=1;aux_result<=aux_complete_result;end
   if(all_complete&&aux_complete_seen&&rom_complete_seen)begin
    cmd_busy<=0;cmd_result<=(aux_result!=0)?aux_result:rom_result;all_complete<=0;
   end
   if(bridge_wr&&bridge_addr==PARAM0)begin
    param_slot_rom<=input_slot_rom;param_slot_nv<=input_slot==16'd2;
    param_slot_index<=input_slot_index[3:0];param_menu<=input_slot[0];
    param0_hi<=|bridge_wr_data[31:16];
   end
   if(bridge_wr&&bridge_addr==PARAM1)begin
    param_size_lo<=bridge_wr_data[25:0];param1_hi<=|bridge_wr_data[31:26];
   end
   if(accept_write) begin
    fifo[wp[FIFO_ABITS-1:0]]<=bridge_wr_data;wp<=wp+1'b1;
    received_words<=received_words+24'd1;
   end
   if(host_valid&&host_ready) host_valid<=0;
   if(boot_ready&&!session&&!cmd_busy) load_request<=0;
   if((asset_write&&!valid_write)||load_fault) ingress_fault<=1;
   // Existing valid command is never altered during a stall; drain its
   // response before issuing ABORT. If the adapter itself autonomously
   // aborted on load_fault, an ABORT can safely receive invalid-op error.
   if(ingress_fault && state==IDLE && !abort_sent) begin
    slot_active<=0;host_run<=0;complete_pending<=0;cmd_busy<=0;cmd_result<=1;
    if(session) begin host_valid<=1;host_op<=ABORT;state<=ABORT_WAIT;end
    else begin abort_sent<=1;load_request<=0;end
   end else case(state)
    IDLE:begin
     if(complete_pending && empty && !slot_active && !ingress_fault) begin
      host_op<=COMPLETE;host_valid<=1;state<=FINISH;
     end else if(slot_active && !empty && !ingress_fault) begin
      // Synchronous read into held payload for RAM inference.
      host_wdata<=fifo[rp[FIFO_ABITS-1:0]];held_words<=sent_words;
      host_op<=WRITE;host_valid<=1;state<=QUEUE_READ;
     end
    end
    START:if(host_done)begin
     if(host_error) begin ingress_fault<=1;cmd_busy<=0;cmd_result<=1;state<=IDLE;end
     else begin session<=1;host_op<=SLOT;host_valid<=1;state<=OPEN;end
    end
    OPEN:if(host_done)begin
     state<=IDLE;cmd_busy<=0;cmd_result<=host_error?16'd1:16'd0;
     if(host_error) ingress_fault<=1;
     else begin slot_active<=1;received_words<=0;sent_words<=0;end
    end
    QUEUE_READ:if(host_valid&&host_ready) begin rp<=rp+1'b1;state<=WAIT_WRITE;end
    WAIT_WRITE:if(host_done) begin
     state<=IDLE;
     if(host_error) ingress_fault<=1;
     else begin
      sent_words<=sent_words+24'd1;
      if(sent_words+24'd1==slot_words) slot_active<=0;
     end
    end
    FINISH:if(host_done)begin
     state<=IDLE;rom_complete_seen<=1;rom_result<=host_error?16'd1:16'd0;
     complete_pending<=0;session<=0;if(host_error) ingress_fault<=1;
    end
    ABORT_WAIT:if(host_done)begin
     state<=IDLE;session<=0;abort_sent<=1;load_request<=0;cmd_busy<=0;cmd_result<=1;
    end
    default:state<=IDLE;
   endcase
   if(new_command && !cmd_busy) begin
    case(requested_command)
     16'h0000:cmd_result<=(!boot_ready||ingress_fault||load_fault||aux_fault||aux_restore_hold)?16'd2:(game_ready?16'd4:16'd3);
     16'h0010:begin host_run<=0;cmd_result<=0;end
     16'h0011:begin host_run<=1;cmd_result<=0;end
     16'h0080,16'h0082:begin
      if(param_slot_nv)begin
       if(state!=IDLE||slot_active||complete_pending||!empty)cmd_result<=2;
       else begin aux_cmd_valid<=1;aux_cmd_write<=requested_command==16'h0082;
        aux_size_class<=param_aux_class;aux_cmd_pending<=1;cmd_busy<=1;end
      end else if(requested_command==16'h0080)cmd_result<=1;
      else if(ingress_fault||!valid_slot) cmd_result<=1;
      else if(state!=IDLE||slot_active||complete_pending||!empty) cmd_result<=2;
      else begin
       cmd_busy<=1;load_request<=1;
       host_slot_present<=1;host_slot_index<=param_slot_index;held_size_chunks<=param_size_lo[25:3];
       host_valid<=1;
       if(session) begin host_op<=SLOT;state<=OPEN;end
       else begin host_op<=BEGIN;state<=START;end
      end
     end
     16'h008f:begin
      if(ingress_fault||(!session&&!boot_ready)||(session&&slot_active&&received_words!=slot_words)) begin
       cmd_result<=1;ingress_fault<=1;
      end else begin
       aux_complete<=1;all_complete<=1;aux_complete_seen<=0;aux_result<=0;
       rom_complete_seen<=!session;rom_result<=0;complete_pending<=session;
       cmd_busy<=1;
      end
     end
     16'h008a,16'h0090,16'h00b1,16'h00b2,16'h00b8:cmd_result<=0; // metadata/OS notifications
     16'h00b0:begin in_menu<=param_menu;cmd_result<=0;end
     default:cmd_result<=16'hffff;
    endcase
   end
  end
 end
endmodule

module dg_q009_apf_meta_mlab(input wire clk,we,input wire [4:0] wa,ra,input wire [15:0] wd,output wire [15:0] q);
`ifdef SIMULATION
 reg [15:0] mem[0:31];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(16),.widthad(5),.numwords(32),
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
