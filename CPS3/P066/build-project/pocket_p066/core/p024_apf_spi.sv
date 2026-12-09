// Adapter connecting the authorized physical APF SPI receiver and patched
// APF command handler to the P004 ordered ingress. All ports use host_clk.
// No vendor support for application slot reads, savestates, or deferred loads.
// Common/configuration reset must be held by the physical parent separately
// from reset-enter/exit (these are queued events, not bridge resets).
module p008_apf_spi(
 input logic host_clk,bridge_reset,
 input logic rd,wr,
 input logic [31:0] bridge_addr,bridge_data,
 output wire [31:0] read_data,
 input logic host_online,host_fault,host_setup,host_running,
 input logic [15:0] boot_status_diag,runtime_diag,runtime_progress_diag,
 input logic map_diag_active,input logic [15:0] map_diag,pair_diag,wait_diag,qos_diag,bank_diag,extra_diag,cpu_diag,
 output logic begin_valid,
 output wire [15:0] begin_slot,
 output wire [47:0] begin_size,
 input logic begin_response,
 input logic [1:0] begin_status,
 output wire bridge_valid,
 output wire host_finish,reset_enter,reset_exit
);
 wire req,reset_enter_cmd,reset_exit_cmd,finish_cmd;
 logic sent=0;
 // Request signal is held by template parser until genuine response.
 // While offline no request is enqueued; answer retry, not success.
 wire reject=host_fault;
 wire available=host_online&&!host_fault&&!bridge_reset;
 wire ack=req&&(reject||!available||begin_response);
 wire [1:0] status=reject ? 2'd1 : !available ? 2'd2 : begin_status;
 always_ff @(posedge host_clk) begin
   if(bridge_reset||!req) sent<=0;
   else if(begin_valid) sent<=1;
 end
 assign begin_valid=req&&!sent&&available;
 // Commands and data table occupy F8; everything else goes through full
 // address validation in the receiver (no address aliasing or truncation).
 assign bridge_valid=wr&&bridge_addr[31:24]!=8'hf8&&!bridge_reset;
 // APF reset enter before clocks are online is already satisfied by hard reset.
 // Other offline events are deliberately not admitted; a host must wait for
 // setup before loading/running. The game stays held until valid reset exit.
 assign reset_enter=reset_enter_cmd&&available;
 assign reset_exit=reset_exit_cmd&&available;
 assign host_finish=finish_cmd&&available;
 p008_core_bridge_cmd cmd(
 .clk(host_clk),.config_reset(bridge_reset),.status_boot_diag(boot_status_diag),.status_load_fault(host_fault),.runtime_diag,.runtime_progress_diag,.map_diag_active,.map_diag,.pair_diag,.wait_diag,.qos_diag,.bank_diag,.extra_diag,.cpu_diag,.reset_n(),.bridge_endian_little(1'b0),.bridge_addr,.bridge_rd(rd),
 .bridge_rd_data(read_data),.bridge_wr(wr),.bridge_wr_data(bridge_data),
 .status_boot_done(available),.status_setup_done(host_setup&&available),
 .status_running(host_running&&available),.dataslot_requestread(),.dataslot_requestread_id(),
 .dataslot_requestread_ack(1'b1),.dataslot_requestread_ok(1'b0),
 .dataslot_requestwrite(req),.dataslot_requestwrite_id(begin_slot),
 .dataslot_requestwrite_size(begin_size),.dataslot_requestwrite_ack(ack),
 .dataslot_requestwrite_status(status),.event_reset_enter(reset_enter_cmd),
 .event_reset_exit(reset_exit_cmd),.event_allcomplete(finish_cmd),
 .dataslot_update(),.dataslot_update_id(),.dataslot_update_size(),.dataslot_allcomplete(),
 .rtc_epoch_seconds(),.rtc_date_bcd(),.rtc_time_bcd(),.rtc_valid(),
 .savestate_supported(1'b0),.savestate_addr(32'b0),.savestate_size(32'b0),.savestate_maxloadsize(32'b0),
 .osnotify_inmenu(),.savestate_start(),.savestate_start_ack(1'b1),.savestate_start_busy(1'b0),
 .savestate_start_ok(1'b0),.savestate_start_err(1'b1),
 .savestate_load(),.savestate_load_ack(1'b1),.savestate_load_busy(1'b0),
 .savestate_load_ok(1'b0),.savestate_load_err(1'b1),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),
 .target_dataslot_openfile(1'b0),.target_dataslot_ack(),.target_dataslot_done(),.target_dataslot_err(),
 .target_dataslot_id(16'b0),.target_dataslot_slotoffset(32'b0),.target_dataslot_bridgeaddr(32'b0),
 .target_dataslot_length(32'b0),.target_buffer_param_struct(32'b0),.target_buffer_resp_struct(32'b0),
 .datatable_addr(10'b0),.datatable_wren(1'b0),.datatable_data(32'b0),.datatable_q());
endmodule


// Independent configuration-only APF reset, driven by the direct clock.
// PLL failure cannot hold command register access in reset.
module p024_apf_poweron(input wire clk,output wire reset);
  reg [7:0] startup = 8'b0;
  always @(posedge clk) startup <= {startup[6:0],1'b1};
  assign reset = !startup[7];
endmodule
