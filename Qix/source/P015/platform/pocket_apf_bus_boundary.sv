// Logical APF core_top adapter. The SDK apf_top owns physical SPI.
// Big-endian host bridge; external board and memory remain separate.
module pocket_apf_bus_boundary #(
 parameter integer BYTES=64,
 parameter integer FIFO_AW=4,
 parameter [15:0] SLOT_ID=16'd0,
 parameter [31:0] ASSET_WINDOW_BYTES=32'h01000000
)(
 input wire host_clk,sys_clk,mclk,config_reset,clock_ok,
 input wire [31:0] bridge_addr,bridge_wr_data,
 input wire bridge_wr,bridge_rd,
 output wire [31:0] bridge_rd_data,
 output wire bridge_endian_little,
 input wire [31:0] key1,key2,
 input wire pixel_ce,native_hs,native_vs,native_de,
 input wire [23:0] native_rgb,
 input wire [15:0] pcm_l,pcm_r,
 input wire diagnostic_alt_page,
 output wire setup_done,run_reset,write_enable,
 output wire [26:0] write_addr,
 output wire [7:0] write_data,
 output wire [31:0] diagnostic_word,
 output wire [15:0] pressed1,pressed2,
 output wire connected1,connected2,
 output wire video_hs,video_vs,video_de,video_skip,
 output wire [23:0] video_rgb,
 output wire lrck,dac,video_fault
);
 assign bridge_endian_little=1'b0;
 wire wr=bridge_wr,rd_strobe=bridge_rd;
 wire [31:0] addr=bridge_addr,wd=bridge_wr_data;
 wire [31:0] rd;
 assign bridge_rd_data=rd;

 wire apf_reset_n,req,ack,ok,complete;
 wire [15:0] req_id;
 wire [31:0] req_size;
 (* async_reg="true" *) reg [1:0] run_h=0,locked_h=0;
 always @(posedge host_clk or posedge config_reset)
  if(config_reset)begin run_h<=0;locked_h<=0;end
  else begin run_h<={run_h[0],!run_reset};locked_h<={locked_h[0],clock_ok};end
 core_bridge_cmd cmd(
 .clk(host_clk),.reset_n(apf_reset_n),.bridge_endian_little(bridge_endian_little),
 .bridge_addr(addr),.bridge_rd(rd_strobe),.bridge_rd_data(rd),.bridge_wr(wr),.bridge_wr_data(wd),
 .status_boot_done(locked_h[1]),.status_setup_done(setup_done&&!run_h[1]),.status_running(run_h[1]),
 .dataslot_requestread(),.dataslot_requestread_id(),.dataslot_requestread_ack(1'b1),.dataslot_requestread_ok(1'b0),
 .dataslot_requestwrite(req),.dataslot_requestwrite_id(req_id),.dataslot_requestwrite_size(req_size),
 .dataslot_requestwrite_ack(ack),.dataslot_requestwrite_ok(ok),
 .dataslot_update(),.dataslot_update_id(),.dataslot_update_size(),.dataslot_allcomplete(complete),
 .rtc_epoch_seconds(),.rtc_date_bcd(),.rtc_time_bcd(),.rtc_valid(),
 .savestate_supported(1'b0),.savestate_addr(32'b0),.savestate_size(32'b0),.savestate_maxloadsize(32'b0),
 .osnotify_inmenu(),.savestate_start(),.savestate_start_ack(1'b0),.savestate_start_busy(1'b0),
 .savestate_start_ok(1'b0),.savestate_start_err(1'b0),
 .savestate_load(),.savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b0),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_ack(),.target_dataslot_done(),.target_dataslot_err(),
 .target_dataslot_id(16'b0),.target_dataslot_slotoffset(32'b0),.target_dataslot_bridgeaddr(32'b0),.target_dataslot_length(32'b0),
 .target_buffer_param_struct(32'b0),.target_buffer_resp_struct(32'b0),
 .datatable_addr(10'b0),.datatable_wren(1'b0),.datatable_data(32'b0),.datatable_q());
 arcade_slot_session #(.BYTES(BYTES),.FIFO_AW(FIFO_AW),.SLOT_ID(SLOT_ID)) session(
 .host_clk(host_clk),.sys_clk(sys_clk),.config_reset(config_reset),.clock_ok(clock_ok),
 .slot_request(req),.slot_id(req_id),.slot_size(req_size),
 .host_addr(addr),.host_data(wd),.host_wr(wr&&addr<ASSET_WINDOW_BYTES),
 .all_complete(complete),.reset_exit(apf_reset_n),.slot_ack(ack),.slot_ok(ok),
 .setup_done(setup_done),.run_reset(run_reset),.write_enable(write_enable),.write_addr(write_addr),.write_data(write_data),
 .diagnostic_word(diagnostic_word),.alt_page(diagnostic_alt_page));
 pocket_io_boundary boundary(
 .host_clk(host_clk),.sys_clk(sys_clk),.mclk(mclk),.config_reset(config_reset),.run_reset(run_reset),
 .key1(key1),.key2(key2),.pixel_ce(pixel_ce),.native_hs(native_hs),.native_vs(native_vs),.native_de(native_de),.native_rgb(native_rgb),
 .pcm_l(pcm_l),.pcm_r(pcm_r),.pressed1(pressed1),.pressed2(pressed2),.connected1(connected1),.connected2(connected2),
 .video_hs(video_hs),.video_vs(video_vs),.video_de(video_de),.video_skip(video_skip),.video_rgb(video_rgb),
 .lrck(lrck),.dac(dac),.video_fault(video_fault));
endmodule
