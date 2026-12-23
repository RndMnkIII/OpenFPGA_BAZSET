// Adapter connecting the authorized physical APF SPI receiver and patched
// APF command handler to the P004 ordered ingress. All ports use host_clk.
// P517 runtime SD read transport, one sole target-command owner; no savestates or deferred boot pulls.
// Common/configuration reset must be held by the physical parent separately
// from reset-enter/exit (these are queued events, not bridge resets).
module p008_apf_spi(
 input logic host_clk,bridge_reset,
 input logic rd,wr,
 input wire trace_read_ready,trace_publish,
 input wire trace_save_busy,
 output wire trace_exit_stop,
 input wire [7:0] trace_publish_word,
 input wire [31:0] trace_publish_size,
 input logic [31:0] bridge_addr,bridge_data,
 output wire [31:0] read_data,
 input logic host_online,host_fault,host_setup,host_running,
 input logic [15:0] boot_status_diag,runtime_diag,runtime_progress_diag,
 input logic map_diag_active,input logic [15:0] map_diag,pair_diag,wait_diag,qos_diag,bank_diag,extra_diag,cpu_diag,parallel_diag,
 output logic begin_valid,
 output wire [15:0] begin_slot,
 output wire [47:0] begin_size,
 input logic begin_response,
 input logic [1:0] begin_status,
 output wire bridge_valid,
 output wire host_finish,reset_enter,reset_exit,
 input logic diag_open,diag_write,
 input logic archive_reserve,archive_commit,archive_capture_full,
 input logic [3:0] archive_commit_page,input logic [15:0] archive_present,
 input logic archive_busy,input logic [15:0] uploaded_present,
 output wire upload_begin,upload_cancel,upload_write,output wire [3:0] upload_page,upload_write_page,
 output wire [11:0] upload_offset,output wire [31:0] upload_data,
 output wire archive_allocate_valid,output wire [3:0] archive_allocate_page,
 output wire archive_commit_allow,archive_commit_abort,
 output wire archive_slot_full,archive_table_ready,
 output wire [15:0] archive_read_ready,
 output wire diag_done,output wire [2:0] diag_err,
 output wire [1:0] diag_dock,output wire diag_rtc_valid,output wire [31:0] diag_date,diag_time,
 input wire diag_target_open,diag_target_write,
 output wire [31:0] diag_epoch,
 output wire dynamic_mode,mode_valid,mixed_mode,
 input wire sd_target_read,input wire [15:0] sd_target_id,
 input wire [31:0] sd_target_offset,sd_target_addr,sd_target_length,
 output wire sd_target_ack,sd_target_done,output wire [2:0] sd_target_err,
 output wire sd_slot0_update,sd_slot0_begin
);
 wire req,reset_enter_cmd,reset_exit_cmd,finish_cmd;
 wire read_req; wire [15:0] read_id;
 wire upload_old_allowed,upload_empty_allowed;
 wire report_slot=begin_slot>=16'd103&&begin_slot<=16'd118;
 wire dynamic_slot=begin_slot==16'd119;
 wire publish_report_size;
 wire [7:0] report_size_word;
 wire [31:0] report_length;
 // Target command diagnostics had no enabled producer in P516. Preserve that
 // effective value independently of the new SD command stream.
 wire [2:0] target_diag_err=3'd0;
 assign diag_done=1'b0;
 wire slot_update; wire [15:0] slot_update_id;
 logic slot_update_d,req_d;
 always_ff @(posedge host_clk) begin
   if(bridge_reset) begin slot_update_d<=0;req_d<=0;end
   else begin slot_update_d<=slot_update;req_d<=req;end
 end
 assign sd_slot0_update=slot_update&&!slot_update_d&&slot_update_id==16'd0&&!bridge_reset;
 assign sd_slot0_begin=req&&!req_d&&begin_slot==16'd0&&!bridge_reset;
 wire table_write=wr&&bridge_addr[31:24]==8'hf8&&bridge_addr[15:12]==4'h2&&bridge_addr[11:8]==0&&bridge_addr[1:0]==0;
 // P585: only ROM slot 0 is packaged. Old diagnostic slots are rejected,
 // never forwarded to the game, and never publish a data-table mutation.
 assign dynamic_mode=1'b0;
 assign mode_valid=1'b1;
 assign mixed_mode=1'b0;
 assign archive_allocate_valid=1'b0;
 assign archive_allocate_page=4'b0;
 assign archive_commit_allow=1'b0;
 assign archive_commit_abort=1'b0;
 assign archive_slot_full=1'b0;
 assign archive_table_ready=1'b0;
 assign archive_read_ready=16'b0;
 assign publish_report_size=trace_publish;
 assign report_size_word=trace_publish_word;
 assign report_length=trace_publish_size;
 assign diag_err=3'd6;
 // P1185: the host may request the diagnostic file before Record Stop.
 // Wait only for the recorder; other slot requests keep original behavior.
 // A bounded timeout always denies the unfinished read (preserve old file).
 wire trace_read_req=read_req&&read_id==16'd103;
 reg [10:0] trace_exit_wait;
 wire trace_exit_timeout=&trace_exit_wait;
 assign trace_exit_stop=trace_read_req&&trace_save_busy&&!trace_exit_timeout;
 wire trace_read_ack=read_req&&(!trace_read_req||!trace_save_busy||trace_exit_timeout);
 wire archive_read_allowed=trace_read_req&&trace_read_ready&&!trace_save_busy&&!trace_exit_timeout;
 always_ff @(posedge host_clk)begin
   if(bridge_reset||!trace_read_req)trace_exit_wait<=0;
   else if(trace_save_busy&&!trace_exit_timeout)trace_exit_wait<=trace_exit_wait+1'b1;
 end
 logic sent=0;
 // Request signal is held by template parser until genuine response.
 // While offline no request is enqueued; answer retry, not success.
 wire reject=host_fault;
 wire available=host_online&&!host_fault&&!bridge_reset;
 wire ack=req&&(report_slot||dynamic_slot||reject||!available||begin_response);
 logic report_sent;
 assign upload_page=4'(begin_slot-16'd103);
 wire [1:0] status=(report_slot||dynamic_slot) ? (begin_slot==16'd103&&!bridge_reset?2'd0:2'd1) : reject ? 2'd1 : !available ? 2'd2 : begin_status;
 assign upload_begin=req&&!report_sent&&!bridge_reset&&begin_slot==16'd103&&begin_size!=48'd0;
 assign upload_cancel=(req&&!report_sent&&!upload_begin)||finish_cmd||reset_enter_cmd||reset_exit_cmd;
 assign upload_write=wr&&bridge_addr>=32'h20000400&&bridge_addr<32'h20000804&&!bridge_reset;
 assign upload_write_page=bridge_addr[15:12];
 assign upload_offset=bridge_addr[11:0];
 assign upload_data=bridge_data;
 always_ff @(posedge host_clk) begin
   if(bridge_reset||!req)report_sent<=0;
   else if(report_slot)report_sent<=1;
 end
 always_ff @(posedge host_clk) begin
   if(bridge_reset||!req) sent<=0;
   else if(begin_valid) sent<=1;
 end
 assign begin_valid=req&&!sent&&available&&!report_slot&&!dynamic_slot;
 // Commands and data table occupy F8; everything else goes through full
 // address validation in the receiver (no address aliasing or truncation).
 // SD aperture must stay excluded even during reset, other profiles or late/drained fills.
 assign bridge_valid=wr&&bridge_addr[31:24]!=8'hf8&&bridge_addr[31:12]!=20'hf7000&&bridge_addr[31:16]!=16'h2000&&bridge_addr[31:16]!=16'h2001&&bridge_addr[31:16]!=16'h2002&&bridge_addr[31:16]!=16'h1100&&!bridge_reset;
 // APF reset enter before clocks are online is already satisfied by hard reset.
 // Other offline events are deliberately not admitted; a host must wait for
 // setup before loading/running. The game stays held until valid reset exit.
 assign reset_enter=reset_enter_cmd&&available;
 assign reset_exit=reset_exit_cmd&&available;
 assign host_finish=finish_cmd&&available;
 p008_core_bridge_cmd cmd(
 .clk(host_clk),.config_reset(bridge_reset),.status_boot_diag(boot_status_diag),.status_load_fault(host_fault),.runtime_diag,.runtime_progress_diag,.map_diag_active,.map_diag,.pair_diag,.wait_diag,.qos_diag,.bank_diag,.extra_diag,.cpu_diag,.parallel_diag,.reset_n(),.bridge_endian_little(1'b0),.bridge_addr,.bridge_rd(rd),
 .bridge_rd_data(read_data),.bridge_wr(wr),.bridge_wr_data(bridge_data),
 .status_boot_done(available),.status_setup_done(host_setup&&available),
 .status_running(host_running&&available),.dataslot_requestread(read_req),.dataslot_requestread_id(read_id),
 .dataslot_requestread_ack(trace_read_ack),.dataslot_requestread_ok(archive_read_allowed),
 .dataslot_requestwrite(req),.dataslot_requestwrite_id(begin_slot),
 .dataslot_requestwrite_size(begin_size),.dataslot_requestwrite_ack(ack),
 .dataslot_requestwrite_status(status),.event_reset_enter(reset_enter_cmd),
 .event_reset_exit(reset_exit_cmd),.event_allcomplete(finish_cmd),
 .dataslot_update(slot_update),.dataslot_update_id(slot_update_id),.dataslot_update_size(),.dataslot_allcomplete(),
 .rtc_epoch_seconds(diag_epoch),.rtc_date_bcd(diag_date),.rtc_time_bcd(diag_time),.rtc_valid(diag_rtc_valid),.diagnostic_dock(diag_dock),
 .savestate_supported(1'b0),.savestate_addr(32'b0),.savestate_size(32'b0),.savestate_maxloadsize(32'b0),
 .osnotify_inmenu(),.savestate_start(),.savestate_start_ack(1'b1),.savestate_start_busy(1'b0),
 .savestate_start_ok(1'b0),.savestate_start_err(1'b1),
 .savestate_load(),.savestate_load_ack(1'b1),.savestate_load_busy(1'b0),
 .savestate_load_ok(1'b0),.savestate_load_err(1'b1),
 .target_dataslot_read(sd_target_read),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),
 .target_dataslot_openfile(1'b0),.target_dataslot_ack(sd_target_ack),.target_dataslot_done(sd_target_done),.target_dataslot_err(sd_target_err),
 .target_dataslot_id(sd_target_id),.target_dataslot_slotoffset(sd_target_offset),.target_dataslot_bridgeaddr(sd_target_addr),
 .target_dataslot_length(sd_target_length),.target_buffer_param_struct(dynamic_mode?32'h20020000:32'h20000100),.target_buffer_resp_struct(32'b0),
 .datatable_addr({2'b0,report_size_word}),.datatable_wren(publish_report_size),.datatable_data(report_length),.datatable_q());
endmodule


// Independent configuration-only APF reset, driven by the direct clock.
// PLL failure cannot hold command register access in reset.
module p024_apf_poweron(input wire clk,output wire reset);
  reg [7:0] startup = 8'b0;
  always @(posedge clk) startup <= {startup[6:0],1'b1};
  assign reset = !startup[7];
endmodule


// P431 multi-pending APF archive allocator. Old files' lengths are never
// cleared/rewritten; only the 64-byte size of an in-session committed page
// may be published. The selected page is reserved throughout formatting.
// P471 cycle-equivalent vectorized allocator, no RAM / changed slot policy.
module p431_report_allocator(
 input logic clk,rst,host_write,
 input logic [7:0] host_word,input logic [31:0] host_data,
 input logic capture_reserve,capture_commit,
 input logic [3:0] commit_page,input logic [15:0] capture_present,uploaded_present,
 input logic [3:0] upload_request_page,output wire upload_old_allowed,upload_empty_allowed,
 output wire allocate_valid,output wire [3:0] allocate_page,
 output wire commit_allow,commit_abort,
 output wire publish,output wire [7:0] publish_word,output wire [31:0] publish_size,
 output wire [15:0] read_ready,
 output wire full,ready
);
 logic [15:0] known,seen,occupied,dirty,published,old_length64;
 logic [4:0] index_slot[0:15];
 logic table_fault,host_write_d,reserved;
 logic [3:0] reserved_page;
 wire [15:0] eligible=known&seen&~occupied;
 wire [15:0] free_mask=eligible&~capture_present;
 wire [15:0] dirty_mask=eligible&capture_present&dirty;
 wire have_free=|free_mask,have_dirty=|dirty_mask;
 // Balanced smallest-index selection; zero when mask is empty.
 function automatic [3:0] lowest(input [15:0] m);
  logic [7:0] half;logic [3:0] quad;logic [1:0] pair;
  logic h,q,p;
  begin
   h=!(|m[7:0]);half=h?m[15:8]:m[7:0];
   q=!(|half[3:0]);quad=q?half[7:4]:half[3:0];
   p=!(|quad[1:0]);pair=p?quad[3:2]:quad[1:0];
   lowest=(|m)?{h,q,p,!pair[0]}:4'b0;
  end
 endfunction
 wire [3:0] free_slot=lowest(free_mask),dirty_slot=lowest(dirty_mask);
 wire [15:0] blocked_mask=occupied|capture_present;
 wire reservation_blocked=blocked_mask[reserved_page];
 wire valid_word=host_word[7:6]==0;
 wire id_write=host_write&&valid_word&&!host_word[0];
 wire len_write=host_write&&valid_word&&host_word[0];
 // IDs are decimal 103..118 = hex 67..76. Share large comparisons.
 wire id_prefix6=host_data[31:4]==28'd6;
 wire id_prefix7=host_data[31:4]==28'd7;
 wire nonzero=|host_data,length64=host_data==32'd64;
 wire [15:0] id_match,index_match;
 genvar i;
 generate
 for(i=0;i<16;i=i+1)begin:g
  localparam [7:0] ID=103+i;
  assign id_match[i]=((ID[7:4]==6)?id_prefix6:id_prefix7)&&(host_data[3:0]==ID[3:0]);
  assign index_match[i]=known[i]&&index_slot[i]==host_word[5:1];
  always_ff @(posedge clk)begin
   if(rst)index_slot[i]<=0;
   else if(id_write&&id_match[i]&&!known[i])index_slot[i]<=host_word[5:1];
  end
 end
 endgenerate
 wire [15:0] add_id={16{id_write}}&id_match&~known;
 wire [15:0] id_conflict={16{id_write}}&known&(id_match^index_match);
 wire [15:0] match_len={16{len_write}}&index_match;
 wire [15:0] new_occupied=match_len&~capture_present&{16{nonzero}};
 wire [15:0] bad_capture_length=match_len&capture_present&{16{nonzero}}&~(published&{16{length64}});
 wire [15:0] refresh_mask=match_len&capture_present&{16{!nonzero}};
 wire good_commit=capture_commit&&commit_allow&&commit_page==reserved_page;
 wire [15:0] commit_mask={16{good_commit}}&(16'b1<<commit_page);
 wire [15:0] publish_mask={16{publish}}&(16'b1<<dirty_slot);
 assign ready=(&(known&seen))&&!table_fault;
 assign full=ready&&!have_free&&!reserved;
 assign allocate_valid=ready&&have_free&&!reserved;
 assign allocate_page=free_slot;
 assign commit_allow=reserved&&ready&&!reservation_blocked&&!host_write&&!host_write_d;
 assign commit_abort=reserved&&(!ready||reservation_blocked);
 assign publish=ready&&have_dirty&&!host_write&&!host_write_d;
 // Old index_word bit0 is exactly known[id], even when publish false.
 assign publish_word={2'b0,index_slot[dirty_slot],(have_dirty||known[0])};
 assign publish_size=32'd64;
 assign upload_old_allowed=!table_fault&&known[upload_request_page]&&seen[upload_request_page]&&occupied[upload_request_page]&&old_length64[upload_request_page]&&!uploaded_present[upload_request_page]&&!capture_present[upload_request_page];
 assign upload_empty_allowed=!table_fault&&known[upload_request_page]&&seen[upload_request_page]&&!occupied[upload_request_page]&&!capture_present[upload_request_page]&&!(reserved&&reserved_page==upload_request_page);
 assign read_ready=ready?((capture_present&published&~dirty&~occupied)|(uploaded_present&occupied&old_length64)):16'b0;
 always_ff @(posedge clk)begin
  if(rst)begin
   known<=0;seen<=0;occupied<=0;dirty<=0;published<=0;old_length64<=0;
   table_fault<=0;host_write_d<=0;reserved<=0;reserved_page<=0;
  end else begin
   host_write_d<=host_write;
   known<=known|add_id;
   seen<=seen|match_len;
   old_length64<=(old_length64&~match_len)|(match_len&~capture_present&{16{length64}});
   occupied<=occupied|new_occupied|bad_capture_length;
   dirty<=(dirty&~publish_mask)|commit_mask|refresh_mask;
   published<=(published|publish_mask)&~commit_mask;
   table_fault<=table_fault||(capture_commit&&!good_commit)||(|id_conflict)||(|bad_capture_length)||(reserved&&new_occupied[reserved_page]);
   if(capture_reserve&&allocate_valid)begin reserved<=1;reserved_page<=free_slot;end
   if(commit_abort||good_commit)reserved<=0;
  end
 end
endmodule

