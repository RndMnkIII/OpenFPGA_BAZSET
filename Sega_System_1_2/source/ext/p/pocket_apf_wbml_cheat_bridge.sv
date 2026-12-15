// P001 APF game-exclusive WBML mask bridge; isolated candidate.
// Only exact system-domain identity 2 + active board may authorize writes.
// Ordinary Reset Enter/board-ready loss clears all options immediately.
// Real load epoch additionally clears sticky faults and the score taint.
// APF donor samples pmp_rd_data before asserting the read strobe.
module pocket_apf_wbml_cheat_bridge #(
 parameter [31:0] MASK_ADDR=32'hf9100010
)(
 input wire host_clk,sys_clk,epoch_reset,
 input wire host_fault,sys_fault,session_ready,
 input wire [1:0] wbml_variant,
 input wire bridge_rd,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 output wire bridge_hit,
 output wire [31:0] bridge_rd_data,
 output wire eligible_host,eligible_sys,
 output wire [6:0] selected_mask,applied_mask,
 output wire update_busy,cheat_clear,cheat_enable,
 output wire [128:0] cheat_code,
 output wire cheat_tainted
);
 // Faults are synchronous levels held by the enclosing loader until epoch.
 // Capture each locally so an observed fault cannot reopen the same epoch.
 // The load epoch is generated in host_clk; assert immediately but
 // release only in sys_clk before clearing local sticky state.
 wire sys_epoch_reset;
 pocket_reset_release er(.clk(sys_clk),.assert_reset(epoch_reset),.local_reset(sys_epoch_reset));
 reg host_block=0,sys_block=0;
 always @(posedge host_clk or posedge epoch_reset)
  if(epoch_reset)host_block<=0;
  else if(host_fault)host_block<=1;
 always @(posedge sys_clk or posedge sys_epoch_reset)
  if(sys_epoch_reset)sys_block<=0;
  else if(sys_fault)sys_block<=1;
 // Identity guard and ready originate in the system domain. Deasserting
 // readiness flushes pending toggles/data; assert asynchronously, release
 // through the two local synchronizers (no unsynchronized host admission).
 wire authorized=session_ready&&(wbml_variant==2'd2);
 wire flush=epoch_reset||sys_epoch_reset||host_fault||sys_fault||host_block||sys_block||!authorized;
 wire host_reset,sys_reset;
 pocket_reset_release hr(.clk(host_clk),.assert_reset(flush),.local_reset(host_reset));
 pocket_reset_release sr(.clk(sys_clk),.assert_reset(flush),.local_reset(sys_reset));
 // Host read/write gating only uses locally conditioned reset (async assert, sync release).
 assign eligible_host=!host_reset;
 // Source shadow provides immediate coherent host read-modify-write behavior.
 // Mailbox transmits latest requested state, not every intermediate UI write.
 reg [6:0] shadow=7'd0,sent=7'd0;
 wire tx_ready,rx_valid;
 wire signed [15:0] rx_unused,rx_word;
 wire tx_valid=eligible_host&&(shadow!=sent);
 assign bridge_hit=bridge_addr==MASK_ADDR;
 assign bridge_rd_data=bridge_hit?{25'd0,eligible_host?shadow:7'd0}:32'd0;
 always @(posedge host_clk or posedge host_reset)begin
  if(host_reset)begin shadow<=0;sent<=0;end
  else begin
   if(eligible_host&&bridge_wr&&bridge_hit)shadow<=bridge_data[6:0];
   if(tx_ready&&tx_valid)sent<=shadow;
  end
 end
 pocket_stereo_mailbox mask_mailbox(
  .src_clk(host_clk),.dst_clk(sys_clk),.reset(flush),
  .src_valid(tx_valid),.src_ready(tx_ready),.src_left(16'd0),
  .src_right({9'd0,shadow}),.dst_ready(1'b1),.dst_valid(rx_valid),
  .dst_left(rx_unused),.dst_right(rx_word)
 );
 pocket_wbml_cheat_records records(
  // All async causes enter sr only; ordinary CPU, reader and record data
  // use the local release signal, never the raw host epoch or flush.
  .clk(sys_clk),.reset(sys_reset),.session_start(1'b0),
  .session_ready(session_ready),.transport_fault(1'b0),.wbml_variant(wbml_variant),
  .option_write(rx_valid&&!sys_reset),.requested_mask(rx_word[6:0]),
  .selected_mask(selected_mask),.applied_mask(applied_mask),
  .update_busy(update_busy),.eligible(eligible_sys),.cheat_clear(cheat_clear),
  .cheat_enable(cheat_enable),.cheat_code(cheat_code)
 );
 // Save policy: once a patch is active in a session, preserve that fact even
 // after disable, ordinary reset, or fault, and prevent first-cycle save race.
 reg ever_active=0;
 always @(posedge sys_clk or posedge sys_epoch_reset)
  if(sys_epoch_reset)ever_active<=0;
  else if(cheat_enable)ever_active<=1;
 assign cheat_tainted=ever_active||cheat_enable;
endmodule

