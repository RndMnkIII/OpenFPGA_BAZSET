// P011: APF score link; immutable host bank survives game reset.
module toki_pocket_score_runtime(
 input wire hc,sc,host_running,game_ready,region_known,japan,
 input wire load_req,input wire [31:0] load_size,output wire load_ok,
 input wire read_req,output wire read_ok,read_ack,input wire allcomplete,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_data,output wire [31:0] bridge_read,
 input wire save_request,output wire save_pulse,
 input wire [7:0] restore_index,output wire [7:0] restore_byte,output wire restore_valid,
 output wire [7:0] snapshot_index,input wire [7:0] snapshot_byte,
 input wire snapshot_valid,snapshot_completed,game_failed,
 output wire pending,output wire [31:0] status
);
 wire [1:0] host_region;
 toki_core_pcm_cdc_T932 #(.W(2)) region_link(sc,hc,{region_known,japan},host_region);
 wire hknown=host_region[1],hjapan=host_region[0];
 wire hsave_ready,ssave_valid;
 wire save_dummy;
 toki_pocket_score_cdc #(.W(1)) save_link(hc,save_request,1'b1,hsave_ready,sc,ssave_valid,save_dummy,1'b1);
 assign save_pulse=ssave_valid&&game_ready;
 wire [7:0] host_restore_index,host_restore_byte,host_snap_index,host_snap_byte;
 wire slot_valid,slot_busy,slot_ready,slot_done,slot_fail,slot_rejected;
 wire hcopy_busy,scopy_busy,game_record_valid,game_record_japan,host_record_valid,host_record_japan;
 wire host_abort,game_abort;
 reg hstart=0,hconsume=0,build=0,issued=0,published=0;
 reg await_recopy=0,copy_went_busy=0,ack=0;
 reg sys_wait=0,ack_seen=0;
 (* async_reg="true" *) reg [1:0] ack_s=0,wait_h=0;
 assign pending=sys_wait;
 // Keep old game-side restore record until the actual transaction has
 // completed. A replacement is then copied only from a validated host bank.
 always @(posedge sc)begin
  ack_s<={ack_s[0],ack};
  if(snapshot_completed)begin sys_wait<=1;ack_seen<=ack_s[1];end
  else if(sys_wait&&ack_s[1]!=ack_seen)sys_wait<=0;
 end
 always @(posedge hc)wait_h<={wait_h[0],sys_wait};
 assign restore_valid=game_record_valid&&region_known&&game_record_japan==japan&&!sys_wait;
 toki_pocket_score_copy h2s(hc,hstart,slot_valid,hjapan,host_restore_index,host_restore_byte,hcopy_busy,
  sc,snapshot_completed,restore_index,restore_byte,game_record_valid,game_record_japan,game_abort);
 toki_pocket_score_copy s2h(sc,snapshot_completed,snapshot_valid,japan,snapshot_index,snapshot_byte,scopy_busy,
  hc,hconsume,host_snap_index,host_snap_byte,host_record_valid,host_record_japan,host_abort);
 // Don't let an exit request starve a pending snapshot. Delay acknowledgement
 // until the bank is ready; return a permanent no-data result only when idle.
 wire allow_read=!wait_h[1]&&!await_recopy&&!host_record_valid&&!issued;
 assign read_ack=read_req&&allow_read&&!slot_busy;
 toki_pocket_score_slot slot(.clk(hc),.cold_reset(1'b0),.host_running(host_running),
  .region_known(hknown),.japan(hjapan),.load_req(load_req),.load_size(load_size),.load_ok(load_ok),
  .read_req(read_req&&allow_read),.read_ok(read_ok),.allcomplete(allcomplete),
  .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),.bridge_read(bridge_read),
  .snapshot_start(build),.snapshot_valid(host_record_valid&&host_record_japan==hjapan),
  .snapshot_byte(host_snap_byte),.snapshot_index(host_snap_index),.snapshot_ready(slot_ready),
  .snapshot_done(slot_done),.snapshot_failed(slot_fail),.restore_index(host_restore_index),
  .restore_byte(host_restore_byte),.restore_valid(slot_valid),.busy(slot_busy),.rejected(slot_rejected));
 // Start the first valid restore copy once; re-publish after each save
 // outcome (even on failure, when the old immutable bank is still valid).
 always @(posedge hc)begin
  hstart<=0;hconsume<=0;build<=0;
  if(host_record_valid&&!issued&&slot_ready&&!hcopy_busy)begin build<=1;issued<=1;end
  if(slot_done||slot_fail||host_abort)begin
   hconsume<=1;issued<=0;published<=0;await_recopy<=1;copy_went_busy<=0;
  end
  if(slot_valid&&!published&&!hcopy_busy&&!slot_busy&&!slot_done&&!slot_fail&&!host_abort)begin
   hstart<=1;published<=1;
  end
  if(await_recopy)begin
   if(hcopy_busy)copy_went_busy<=1;
   if((copy_went_busy&&!hcopy_busy)||(!slot_valid&&!slot_busy&&!hcopy_busy))begin
    await_recopy<=0;ack<=~ack;copy_went_busy<=0;
   end
  end
 end
 reg saved=0,failed=0;
 wire [1:0] game_report;
 toki_core_pcm_cdc_T932 #(.W(2)) report_link(sc,hc,{game_failed,game_ready},game_report);
 always @(posedge hc)begin
  if(save_request&&hsave_ready)begin saved<=0;failed<=0;end
  if(slot_done)saved<=1;
  if(slot_fail||host_abort||game_report[1])failed<=1;
 end
 // "saved" here means a validated RAM snapshot, not durable SD write.
 assign status={25'b0,game_report[0],hsave_ready,slot_rejected,failed,saved,wait_h[1]||slot_busy,slot_valid};
endmodule

