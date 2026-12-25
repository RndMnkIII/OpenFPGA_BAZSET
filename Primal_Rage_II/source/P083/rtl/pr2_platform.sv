// PR2 platform integration; no game data or platform diagnostics.
`default_nettype none
module pr2_platform #(parameter DEFERRED_TABLE=0) (
 input wire hclk,clk1,clk2,clk3,clk_sdram_pin,clkvid,hreset,nreset,sdram_reset,guest_reset,pause,
 input wire ds_update,input wire [15:0] ds_id,input wire [31:0] ds_size,input wire ds_allcomplete,
 input wire table_valid,input wire [3:0] table_mask,input wire table_invalidate,input wire table_failed,
 input wire bridge_wr,bridge_rd,input wire [31:0] bridge_addr,bridge_wdata,
 output wire [31:0] bridge_rdata,
 output wire target_valid,target_write,input wire target_ready,target_done,input wire [2:0] target_error,
 output wire [15:0] target_id,output wire [31:0] target_offset,target_bridge,target_length,
 output wire boot_ready,boot_fault,game_reset_out,is_paused,
 output wire diagnostic_revision_verified,diagnostic_dinosaurs_on,
 output wire diagnostic_vram_guard_fault,diagnostic_transport_fault,
 output wire [5:0] diagnostic_reset_bits,
 output wire [2:0] diagnostic_board_bits,diagnostic_vram_bits,
 output wire [3:0] diagnostic_init_hist,
 output wire [3:0] diagnostic_cpu_hist,
  output wire [3:0] diagnostic_cpu_request_hist,
 output wire [2:0] diagnostic_storage_hist,
 output wire [3:0] diagnostic_first_watchdog,
 output wire [2:0] diagnostic_watchdog_phase,
 output wire diagnostic_mount_ready,diagnostic_mount_fault,
 input wire [11:0] p1,p2,input wire service,test_mode,input wire [7:0] dsw_active_low,
 output wire [7:0] video_r,video_g,video_b,output wire video_ce,hs,vs,hblank,vblank,interlace,
 output wire [15:0] audio_l,audio_r,output wire audio_tick,
 input wire graphics_ready,
 output wire vram_rd,vram_we,output wire [24:0] vram_addr,output wire [7:0] vram_count,vram_be,
 output wire [63:0] vram_din,input wire vram_busy,vram_ready,input wire [63:0] vram_dout,
 output wire [16:0] disk_sram_a,output wire [15:0] disk_sram_q,output wire disk_sram_oe,input wire [15:0] disk_sram_d,
 output wire disk_sram_oe_n,disk_sram_we_n,
 input wire cache_enable,cache_reset2,output wire cache_req,cache_we,output wire [22:0] cache_addr,output wire [31:0] cache_din,
 input wire cache_done,input wire [31:0] cache_dout,
 inout wire [15:0] SDRAM_DQ,output wire [12:0] SDRAM_A,output wire SDRAM_DQML,SDRAM_DQMH,
 output wire [1:0] SDRAM_BA,output wire SDRAM_nCS,SDRAM_nWE,SDRAM_nRAS,SDRAM_nCAS,SDRAM_CKE,SDRAM_CLK
);
 wire [3:0] mounted_h;
 wire mount_ready,session_fault,disable_h;
 assign diagnostic_mount_ready=mount_ready;
 assign diagnostic_mount_fault=session_fault;
 pr2_host_control #(.DEFERRED_TABLE(DEFERRED_TABLE)) host(.hclk(hclk),.reset(hreset),.ds_update(ds_update),.ds_id(ds_id),.ds_size(ds_size),
  .ds_allcomplete(ds_allcomplete),.table_valid(table_valid),.table_mask(table_mask),.table_invalidate(table_invalidate),.table_failed(table_failed),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_wdata(bridge_wdata),
  .mounted(mounted_h),.session_locked(),.session_fault(session_fault),.disable_dinosaurs(disable_h),.all_ready(mount_ready));
 // Independent stable control levels; mounted geometry is frozen before ready.
 (* async_reg="true" *) reg [1:0] ready_n=0,disable_n=0,reset_n=3,pause_n=0,graphics_n=0,session_n=0;
 always @(posedge clk1) begin
  if(nreset)begin ready_n<=0;disable_n<=0;reset_n<=3;pause_n<=0;graphics_n<=0;session_n<=0;end
  else begin ready_n<={ready_n[0],mount_ready};disable_n<={disable_n[0],disable_h};
   reset_n<={reset_n[0],guest_reset};pause_n<={pause_n[0],pause};graphics_n<={graphics_n[0],graphics_ready};
   session_n<={session_n[0],session_fault};end
 end
 wire boot_owns,loader_failed,keys_ready,eeprom_ready,revision_verified,ee_wr;
 wire [63:0] key_a,key_b;
 wire [8:0] ee_addr; wire [31:0] ee_data; wire [3:0] ee_be;
 wire b_req,b_rsp_ready;wire [31:0] b_encoded;
 wire cmd_valid,cmd_ready,core_release,boot_failed;wire [1:0] cmd_op;
 wire [15:0] cmd_slot;wire [31:0] cmd_offset,cmd_data;
 wire n_req_ready,n_busy,n_rsp_valid,n_rsp_last,n_rsp_error,n_payload_ready;
 wire [31:0] n_rsp_data;
 wire g_cancel,g_req,g_write,g_rsp_ready,g_payload_valid,g_payload_last;
 wire [31:0] g_lba,g_payload_data;
 wire h_cancel,h_req_valid,h_req_write,h_req_ready,h_busy,h_payload_valid,h_payload_last,h_payload_ready,h_rsp_valid,h_rsp_last,h_rsp_error,h_rsp_ready;
 wire [31:0] h_req_lba,h_payload_data,h_rsp_data;
 assign diagnostic_revision_verified=revision_verified;
 assign diagnostic_dinosaurs_on=!disable_h;
 assign boot_ready=core_release&&!loader_failed&&ready_n[1];
 assign boot_fault=loader_failed||session_n[1];
 pr2_pull_boot loader(.clk(clk1),.reset(nreset),.mounted({4{ready_n[1]}}),.graphics_ready(graphics_n[1]),
  .core_release(core_release),.boot_failed(boot_failed),.block_busy(n_busy),.boot_owns(boot_owns),.failed(loader_failed),
  .keys_ready(keys_ready),.eeprom_ready(eeprom_ready),.revision_verified(revision_verified),.key_a(key_a),.key_b(key_b),
  .ee_wr(ee_wr),.ee_addr(ee_addr),.ee_data(ee_data),.ee_be(ee_be),
  .req_valid(b_req),.req_ready(boot_owns&&n_req_ready),.req_encoded(b_encoded),
  .rsp_valid(n_rsp_valid&&boot_owns),.rsp_last(n_rsp_last),.rsp_error(n_rsp_error),.rsp_data(n_rsp_data),.rsp_ready(b_rsp_ready),
  .cmd_valid(cmd_valid),.cmd_ready(cmd_ready),.cmd_op(cmd_op),.cmd_slot(cmd_slot),.cmd_offset(cmd_offset),.cmd_data(cmd_data));
 block_cdc_mailbox transport(.nclk(clk1),.hclk(hclk),.n_reset(nreset),.h_reset(hreset),
  .n_cancel(loader_failed||session_n[1]||(!boot_owns&&g_cancel)),
  .n_req_valid(boot_owns?b_req:g_req),.n_req_write(!boot_owns&&g_write),
  .n_req_lba(boot_owns?b_encoded:{2'b01,(|g_lba[31:30])?30'h3fffffff:g_lba[29:0]}),
  .n_req_ready(n_req_ready),.n_busy(n_busy),.n_payload_valid(!boot_owns&&g_payload_valid),
  .n_payload_last(g_payload_last),.n_payload_data(g_payload_data),.n_payload_ready(n_payload_ready),
  .n_rsp_valid(n_rsp_valid),.n_rsp_last(n_rsp_last),.n_rsp_error(n_rsp_error),.n_rsp_data(n_rsp_data),
  .n_rsp_ready(boot_owns?b_rsp_ready:g_rsp_ready),
  .h_cancel(h_cancel),.h_req_valid(h_req_valid),.h_req_write(h_req_write),.h_req_lba(h_req_lba),
  .h_req_ready(h_req_ready),.h_busy(h_busy),.h_payload_valid(h_payload_valid),.h_payload_last(h_payload_last),
  .h_payload_data(h_payload_data),.h_payload_ready(h_payload_ready),.h_rsp_valid(h_rsp_valid),.h_rsp_last(h_rsp_last),
  .h_rsp_error(h_rsp_error),.h_rsp_data(h_rsp_data),.h_rsp_ready(h_rsp_ready));
 // P081: 30 MB of the two PSRAMs caches the fighters, arena and music (pr2_disk_l2)
 wire w_valid,w_ready,w_done,w_l2,w_quiet,w_room,l2_hit,l2_hold,l2_ev,wb_wr;wire [2:0] w_error;wire [15:0] w_id;
 wire [31:0] w_offset,w_length,wb_addr,wb_data;wire [9:0] l2_slot,w_slot;wire [22:0] l2_evlba;wire [13:0] l2_line;wire l2_lineok,l2_use,l2_wait;
 pr2_disk_l2 disk_cache(.clk(hclk),.reset(hreset),.mem_ready(cache_enable),.w_valid(w_valid),.w_l2(w_l2),.w_slot(w_slot),
  .w_ready(w_ready),.w_done(w_done),.w_error(w_error),.w_id(w_id),.w_offset(w_offset),.w_length(w_length),
  .w_quiet(w_quiet),.w_room(w_room),.hold(l2_hold),.q_line(l2_line),.q_ok(l2_lineok),.q_use(l2_use),.inflt(l2_wait),.q_hit(l2_hit),.q_slot(l2_slot),
  .ev_valid(l2_ev),.ev_lba(l2_evlba),.wb_wr(wb_wr),.wb_addr(wb_addr),.wb_data(wb_data),
  .t_valid(target_valid),.t_ready(target_ready),.t_done(target_done),.t_error(target_error),.t_id(target_id),
  .t_offset(target_offset),.t_length(target_length),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_wdata(bridge_wdata),
  .clk2(clk2),.reset2(cache_reset2),.aux_req(cache_req),.aux_we(cache_we),.aux_addr(cache_addr),.aux_din(cache_din),
  .aux_done(cache_done),.aux_dout(cache_dout));
 pr2_multislot_window #(.READ_ONLY(1)) window(.clk(hclk),.reset(hreset),.guest_cancel(h_cancel),.media_change(session_fault),
  .mounted(mounted_h),.req_encoded(h_req_lba),.media_writable(1'b0),.req_valid(h_req_valid),.req_write(h_req_write),
  .req_ready(h_req_ready),.payload_valid(h_payload_valid),.payload_last(h_payload_last),.payload_data(h_payload_data),
  .payload_ready(h_payload_ready),.rsp_valid(h_rsp_valid),.rsp_last(h_rsp_last),.rsp_error(h_rsp_error),
  .rsp_data(h_rsp_data),.rsp_ready(h_rsp_ready),.target_valid(w_valid),.target_write(target_write),
  .target_ready(w_ready),.target_done(w_done),.target_error(w_error),.target_id(w_id),
  .target_offset(w_offset),.target_bridge(target_bridge),.target_length(w_length),
  .l2_hit(l2_hit),.l2_hold(l2_hold),.l2_slot(l2_slot),.l2_line(l2_line),.l2_lineok(l2_lineok),.l2_use(l2_use),.l2_wait(l2_wait),.f_l2(w_l2),.f_l2slot(w_slot),
  .l2_quiet(w_quiet),.l2_room(w_room),.l2_ev(l2_ev),.l2_evlba(l2_evlba),
  .bridge_wr(wb_wr),.bridge_rd(bridge_rd),.bridge_addr(wb_addr),.bridge_wdata(wb_data),
  .bridge_rdata(bridge_rdata),.busy(h_busy),
  .sram_a(disk_sram_a),.sram_q(disk_sram_q),.sram_oe(disk_sram_oe),.sram_d(disk_sram_d),.sram_oe_n(disk_sram_oe_n),.sram_we_n(disk_sram_we_n));
 pr2_arcade_logic_platform arcade(
  .clk1(clk1),.clk2(clk2),.clk3(clk3),.clk_sdram_pin(clk_sdram_pin),.clkvid(clkvid),.rst(nreset),.sdram_reset(sdram_reset),.guest_reset(reset_n[1]),.pause(pause_n[1]),
  .media_ready(ready_n[1]&&!loader_failed),.media_change(session_n[1]),.media_readonly(1'b1),
  .keys_ready(keys_ready),.eeprom_ready(eeprom_ready),.graphics_ready(graphics_n[1]),.media_size(64'd1081737216),
  .cat_key_a(key_a),.cat_key_b(key_b),.revision_verified(revision_verified),.disable_dinosaurs(disable_n[1]),
  .p1(p1),.p2(p2),.service(service),.test_mode(test_mode),.dsw_active_low(dsw_active_low),
  .ee_wr(ee_wr),.ee_addr(ee_addr),.ee_host_addr(9'b0),.ee_data(ee_data),.ee_be(ee_be),.ee_dirty_clear(1'b0),
  .ee_host_data(),.ee_dirty(),.ee_write_accepted(),
  .cmd_valid(cmd_valid),.cmd_ready(cmd_ready),.cmd_op(cmd_op),.cmd_slot(cmd_slot),.cmd_offset(cmd_offset),.cmd_data(cmd_data),
  .core_release(core_release),.boot_failed(boot_failed),.slots_loaded(),
  .diagnostic_vram_guard_fault(diagnostic_vram_guard_fault),.diagnostic_transport_fault(diagnostic_transport_fault),
  .diagnostic_reset_bits(diagnostic_reset_bits),
  .diagnostic_board_bits(diagnostic_board_bits),.diagnostic_vram_bits(diagnostic_vram_bits),
  .diagnostic_init_hist(diagnostic_init_hist),
  .diagnostic_cpu_hist(diagnostic_cpu_hist),
   .diagnostic_cpu_request_hist(diagnostic_cpu_request_hist),
  .diagnostic_storage_hist(diagnostic_storage_hist),
  .diagnostic_first_watchdog(diagnostic_first_watchdog),
 .diagnostic_watchdog_phase(diagnostic_watchdog_phase),
  .video_r(video_r),.video_g(video_g),.video_b(video_b),.video_ce(video_ce),.hs(hs),.vs(vs),.hblank(hblank),.vblank(vblank),.interlace(interlace),
  .audio_l(audio_l),.audio_r(audio_r),.audio_tick(audio_tick),.is_paused(is_paused),.game_reset_out(game_reset_out),
  .block_cancel(g_cancel),.block_busy(n_busy||boot_owns),.block_req_valid(g_req),.block_req_write(g_write),
  .block_lba(g_lba),.block_req_ready(!boot_owns&&n_req_ready),.block_rsp_valid(!boot_owns&&n_rsp_valid),
  .block_rsp_last(n_rsp_last),.block_rsp_error(n_rsp_error),.block_rsp_data(n_rsp_data),.block_rsp_ready(g_rsp_ready),
  .block_payload_valid(g_payload_valid),.block_payload_last(g_payload_last),.block_payload_data(g_payload_data),
  .block_payload_ready(!boot_owns&&n_payload_ready),
  .vram_rd(vram_rd),.vram_we(vram_we),.vram_addr(vram_addr),.vram_count(vram_count),.vram_be(vram_be),
  .vram_din(vram_din),.vram_busy(vram_busy),.vram_ready(vram_ready),.vram_dout(vram_dout),
  .SDRAM_DQ(SDRAM_DQ),.SDRAM_A(SDRAM_A),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),.SDRAM_BA(SDRAM_BA),
  .SDRAM_nCS(SDRAM_nCS),.SDRAM_nWE(SDRAM_nWE),.SDRAM_nRAS(SDRAM_nRAS),.SDRAM_nCAS(SDRAM_nCAS),.SDRAM_CKE(SDRAM_CKE),.SDRAM_CLK(SDRAM_CLK));
endmodule
`default_nettype wire

