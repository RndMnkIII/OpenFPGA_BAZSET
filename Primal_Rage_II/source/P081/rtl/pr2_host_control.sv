// APF deferload slot mount and menu setting owner, host clock only.
// DEFERRED_TABLE=1 uses audited APF datatable sizes as the primary mount witness.
// A raw 008A size mismatch is a separate negative witness until corrected;
// an 008A after lock is a new media epoch and must fail closed.
`default_nettype none
module pr2_host_control #(
 parameter DEFERRED_TABLE=0, parameter integer MOUNT_WATCHDOG_HALF_BITS=14
)(
 input wire hclk,reset,
 input wire ds_update,input wire [15:0] ds_id,input wire [31:0] ds_size,input wire ds_allcomplete,
 input wire bridge_wr,input wire [31:0] bridge_addr,bridge_wdata,
 output reg [3:0] mounted,output reg session_locked,session_fault,
 output reg disable_dinosaurs,output wire all_ready,
 input wire table_valid,input wire [3:0] table_mask,input wire table_invalidate,
 input wire table_failed
);
 wire [31:0] expected=ds_id==0?32'd524288:ds_id==1?32'd1081737216:
                      ds_id==2?32'd16675840:32'd2560;
 assign all_ready=session_locked&&!session_fault&&(&mounted);

 generate if(!DEFERRED_TABLE) begin: legacy
  always @(posedge hclk) begin
   if(reset)begin mounted<=0;session_locked<=0;session_fault<=0;end
   else begin
    if(ds_update&&ds_id<4)begin
     if(session_locked)begin mounted[ds_id[1:0]]<=0;session_fault<=1;end
     else mounted[ds_id[1:0]]<=ds_size==expected;
    end
    if(ds_allcomplete&&(&mounted)&&!ds_update&&!session_fault)session_locked<=1;
   end
  end
 end else begin: deferred
  reg seen_complete;
  reg [3:0] invalid_update;
  // Count only after firmware has explicitly completed asset setup.
  // No deadline is imposed on pre-008F asset selection or host setup.
  // 2^28 host cycles = ~3.62 s at 74.25 MHz; two table sweeps need <1 ms.
  reg [MOUNT_WATCHDOG_HALF_BITS-1:0] wait_lo,wait_hi;
  wire mount_expired=(&wait_lo)&&(&wait_hi);
  // Valid is a current scanner level, never a historical pulse. The
  // invalidation gate also covers the edge on which scanner valid clears.
  wire full_snapshot=table_valid&&!table_invalidate&&(&table_mask);
  wire required_update=ds_update&&ds_id<4;
  wire can_lock=(seen_complete||ds_allcomplete)&&full_snapshot&&!required_update&&
                !(|invalid_update)&&!session_fault;
  always @(posedge hclk) begin
   if(reset||session_locked||session_fault||can_lock||!(seen_complete||ds_allcomplete)) begin
    wait_lo<=0;wait_hi<=0;
   end else if(!mount_expired)begin
    wait_lo<=wait_lo+1'b1;
    if(&wait_lo)wait_hi<=wait_hi+1'b1;
   end
  end
  always @(posedge hclk) begin
   if(reset)begin
    mounted<=0;session_locked<=0;session_fault<=0;
    seen_complete<=0;invalid_update<=0;
   end else if(session_locked)begin
    // No safe same-size retarget detection exists once reads begin. Keep
    // the original fail-closed rule for any required 008A after lock.
    if(required_update)begin mounted[ds_id[1:0]]<=0;session_fault<=1;end
    else if(table_failed&&!table_invalidate)begin mounted<=table_mask;session_fault<=1;end
   end else begin
    // Host 008F and independently scanned table can arrive in either order.
    if(ds_allcomplete)seen_complete<=1;
    if(table_valid&&!table_invalidate)mounted<=table_mask;
    if(required_update)begin
     invalid_update[ds_id[1:0]]<=ds_size!=expected;
     mounted[ds_id[1:0]]<=ds_size==expected;
    end
    if(can_lock)begin
     mounted<=4'hf;session_locked<=1;
    end else if((seen_complete||ds_allcomplete)&&mount_expired)begin
     mounted<=0;session_fault<=1;
    end
   end
  end
 end endgenerate
 always @(posedge hclk) begin
  if(reset)disable_dinosaurs<=0;
  else if(bridge_wr&&bridge_addr==32'h10000100&&bridge_wdata<=1)
   disable_dinosaurs<=bridge_wdata[0];
 end
endmodule
`default_nettype wire

