// M451 GP2 PISCES MAME-HLE coverage RAM; UNSELECTED source-only.
// Accepts only the proven M409 256x256 post-merge accepted-word event.
// Does not infer an MCU ACK, decoder-ready, VBlank or fake protection response.
// Sequential scrub of all 8192 bytes before first use or any new picture.
// One event per clock; writes pipeline one cycle, not on the CPU's DTACK path.
// Scan reads are acknowledged only after any pending write has committed.
module gp2_pisces_coverage_ram_m451(
 input wire clk,reset,active,clear_start,
 input wire accepted_event,
 input wire[15:0] coverage_pixel,
 input wire pixel_present,
 output reg clear_busy=0,
 output reg ready=0,
 output reg lost_event=0,
 output reg[15:0] events_seen=0,
 input wire cov_req,
 input wire[12:0]cov_byte_addr,
 output reg cov_ack=0,
 output wire[7:0]cov_data
);

reg[12:0]clear_ptr=0;
reg clear_start_d=0;
reg wr_pending=0;
reg[12:0]wr_idx=0;
reg[7:0]wr_mask=0;
reg wr_present=0;
reg cov_served=0;
wire[12:0]ev_idx=coverage_pixel[15:3];
wire[7:0]ev_mask=8'h80>>coverage_pixel[2:0];
// P006: direct bit writes, no asynchronous read-modify-write path.
wire enabled=active&&!reset&&!(clear_start&&!clear_start_d);
wire clear_do=enabled&&clear_busy;
wire write_do=enabled&&!clear_busy&&wr_pending;
wire scan_read=enabled&&!clear_busy&&cov_req&&!cov_served&&!wr_pending&&!accepted_event;
wire [12:0] write_idx=clear_do?clear_ptr:wr_idx;
wire [7:0] scan_q;
reg data_live=0;
always @(posedge clk) begin
 if(reset||!active) data_live<=0;
 else if(scan_read) data_live<=1;
end
assign cov_data=data_live?scan_q:8'd0;
genvar b;
generate for(b=0;b<8;b=b+1)begin: bit_plane
 (* ramstyle="M10K" *) reg bits[0:8191];
 reg q;
 always @(posedge clk)begin
  if(clear_do||(write_do&&wr_mask[b]))bits[write_idx]<=clear_do?1'b0:wr_present;
  if(scan_read)q<=bits[cov_byte_addr];
 end
 assign scan_q[b]=q;
end endgenerate
always @(posedge clk) begin
 clear_start_d<=clear_start;
 cov_ack<=0;
 if(reset||!active)begin
  clear_ptr<=0;clear_busy<=1;ready<=0;
  wr_pending<=0;wr_idx<=0;wr_mask<=0;wr_present<=0;
  cov_served<=0;events_seen<=0;lost_event<=0;
 end else if(clear_start&&!clear_start_d)begin
  // Invalidate old image immediately, even if a scan read was pending.
  clear_ptr<=0;clear_busy<=1;ready<=0;
  wr_pending<=0;cov_served<=0;events_seen<=0;
  // A fresh picture re-arms the error latch; any write during the
  // exact clear request is rejected and recorded as lost.
  // Old picture's registered M409 event can coincide with this clear
  // or remain for ONE subsequent SYS clock. The selected 32768-entry
  // upstream FIFO is RESET on new picture and blocks any NEW replay
  // until this full scrub finishes. Therefore these boundary events
  // necessarily belong to the cancelled old-picture epoch, not the
  // current picture. Never permanently poison the next picture.
  lost_event<=0;
 end else if(clear_busy)begin
  if(clear_ptr==13'd8191)begin
   clear_busy<=0;ready<=1;
  end else clear_ptr<=clear_ptr+1'b1;
  // The first clock after new-picture clear may still carry the
  // M409 registered accepted_event from the cancelled old FIFO replay.
  // Preserve fail-closed sticky loss for ALL later unexpected writes.
  if(accepted_event && !clear_start_d)lost_event<=1;
  if(!cov_req)cov_served<=0;
 end else begin
  wr_pending<=accepted_event;
  if(accepted_event)begin
   wr_idx<=ev_idx;wr_mask<=ev_mask;wr_present<=pixel_present;
   if(events_seen!=16'hffff)events_seen<=events_seen+1'b1;
  end
  if(!cov_req)cov_served<=0;
  else if(!cov_served&&!wr_pending&&!accepted_event)begin
   cov_ack<=1;
   cov_served<=1;
  end
 end
end
endmodule
