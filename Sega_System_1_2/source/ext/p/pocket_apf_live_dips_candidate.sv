// P001 isolated APF live DIP register + atomic epoch-scoped CDC.
// host_loaded must be the host-domain durable setup_done from the loader.
// sys_defaults is stable from the loaded header *before* host_loaded asserts
// and remains stable until epoch_reset: bundled-data capture, constrain physical path.
// host_run_raw is vendor Reset Exit state. Feed host_run_qualified to loader;
// gate vendor's visible setup_done by config_initialized_host. Never gate running
// with pending updates after start; each live DIP snapshot crosses atomically.
// Sticky per-domain fault levels flush both sides; only epoch_reset may re-arm.
module pocket_apf_live_dips_candidate #(
 parameter [31:0] DIP_ADDR=32'hfa000100
)(
 input wire host_clk,sys_clk,epoch_reset,
 input wire host_loaded,host_fault,sys_fault,
 input wire host_run_raw,
 input wire [15:0] sys_defaults, // {dip1,dip0}; default bytes are little endian
 input wire bridge_rd,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 output wire bridge_hit,
 output wire [31:0] bridge_rd_data,
 output wire config_initialized_host,config_caught_up_host,host_run_qualified,
 output wire config_valid_sys,
 output wire [15:0] sys_dips
);
 reg host_block=0,sys_block=0;
 reg initialized;
 // Sticky fault/revocation flags must be separately cleared by the loader epoch.
 always @(posedge host_clk or posedge epoch_reset)
  if(epoch_reset)host_block<=0;
  else if(host_fault||(initialized&&!host_loaded))host_block<=1;
 // Raw epoch assertions must stop at a system-local two-stage reset barrier.
 wire sys_epoch_reset;
 pocket_reset_release epoch_sys_reset(.clk(sys_clk),.assert_reset(epoch_reset),.local_reset(sys_epoch_reset));
 always @(posedge sys_clk or posedge sys_epoch_reset)
  if(sys_epoch_reset)sys_block<=0;
  else if(sys_fault)sys_block<=1;
 wire flush=epoch_reset||host_fault||sys_fault||host_block||sys_block;

 wire host_reset,sys_reset;
 pocket_reset_release hr(.clk(host_clk),.assert_reset(flush),.local_reset(host_reset));
 pocket_reset_release sr(.clk(sys_clk),.assert_reset(flush),.local_reset(sys_reset));
 reg [15:0] shadow,sent;
 reg sent_valid,started;
 wire tx_ready,tx_dst_valid;
 wire [15:0] tx_dst_unused,tx_dst_word;
 wire tx_valid=config_initialized_host&&(!sent_valid||(shadow!=sent));
 wire wr_hit=bridge_wr&&bridge_hit;
 assign bridge_hit=(bridge_addr==DIP_ADDR);
 // Raw composite cross-domain flush asserts conditioned local resets immediately.
 // Use only the locally released barrier for host data, SPI RMW and run gates.
 assign config_initialized_host=initialized&&!host_reset&&host_loaded;
 // Host shadow readback is immediate (no stale read from the destination).
 // High half reserved zero; external APF masks preserve other DIP bits.
 // Donor SPI bridge samples current pmp_rd_data before pmp_rd pulse.
 assign bridge_rd_data=bridge_hit?{16'h0000,config_initialized_host?shadow:16'hffff}:32'd0;
 assign config_caught_up_host=config_initialized_host&&sent_valid&&(shadow==sent)&&tx_ready&&!wr_hit;
 assign host_run_qualified=host_run_raw&&started&&config_initialized_host;

 pocket_stereo_mailbox tx(
  .src_clk(host_clk),.dst_clk(sys_clk),.reset(flush),
  .src_valid(tx_valid),.src_ready(tx_ready),
  .src_left(16'd0),.src_right(shadow),
  .dst_valid(tx_dst_valid),.dst_ready(1'b1),
  .dst_left(tx_dst_unused),.dst_right(tx_dst_word)
 );
 always @(posedge host_clk or posedge host_reset)begin
  if(host_reset)begin initialized<=0;shadow<=16'hffff;sent<=16'hffff;sent_valid<=0;started<=0;end
  else begin
   if(!initialized&&host_loaded)begin
    // Header defaults are from immutable committed header. A write on this
    // first cycle is not accepted: APF setup_done must be gated by initialized.
    shadow<=sys_defaults;initialized<=1;
   end else if(config_initialized_host&&wr_hit)shadow<=bridge_data[15:0];
   if(tx_valid&&tx_ready)begin sent<=shadow;sent_valid<=1;end
   if(!host_run_raw||!config_initialized_host)started<=0;
   else if(config_caught_up_host)started<=1;
  end
 end
 reg [15:0] applied;
 reg applied_valid;
 always @(posedge sys_clk or posedge sys_reset)
  if(sys_reset)begin applied<=16'hffff;applied_valid<=0;end
  else if(tx_dst_valid)begin applied<=tx_dst_word;applied_valid<=1;end
 assign config_valid_sys=applied_valid&&!sys_reset;
 assign sys_dips=config_valid_sys?applied:16'hffff;
endmodule

