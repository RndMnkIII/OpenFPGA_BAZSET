// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02 Pocket P002 logical board boundary.
// Physical APF/CDC, Pocket PLL, external PHYs and video/audio output binding
// are intentionally separate. Inputs here are synchronous to 48 MHz clk.
module expro02_pocket_board #(
 parameter logic [22:0] IMAGE_WORDS=fantasia_pkg::FAMILY_IMAGE_WORDS,
 parameter logic [22:0] CLEAR_FIRST=fantasia_pkg::MR_FGFB,
 parameter logic [22:0] CLEAR_LAST=fantasia_pkg::MR_END-23'd1
)(
 input logic clk,power_reset,memory_ready,run_enable,run_status,external_fault,
 input logic asset_start,asset_word_valid,
 input logic [31:0] asset_word_addr,asset_word_data,
 output logic asset_word_ready,input logic asset_end,
 output logic setup_ready,asset_start_ready,asset_start_ready_status,game_reset_out,guest_reset_active_out,av_warm_reset_out,output logic fault,output logic [7:0] board_metadata,
 input logic video_rotate180,video_flip,pause,input logic [15:0] dsw1,dsw2,system_in,
 output logic ce_pix,hblank,vblank,hsync,vsync,
 output logic [8:0] hcount,vcount,
 output logic out_ce,out_on,output logic [8:0] out_x,out_y,output logic [23:0] rgb_out,
 output logic signed [19:0] pcm_out,output logic ce_sample,
 output logic [22:0] ext_a_addr,output logic ext_a_we,output logic [1:0] ext_a_be,
 output logic [15:0] ext_a_din,output logic ext_a_req,ext_a_new,
 input logic ext_a_ack,input logic [15:0] ext_a_dout,input logic ext_idle,
 output logic [22:0] spr_addr,output logic spr_req,input logic spr_busy,spr_valid,
 input logic [15:0] spr_q,input logic spr_done,
 output logic ps0_req,ps0_wr,output logic [16:0] ps0_addr,output logic [4:0] ps0_count,
 output logic [15:0] ps0_wdata,output logic [1:0] ps0_be,input logic ps0_ready,ps0_rsp,
 input logic [15:0] ps0_rdata,
 output logic ps1_req,ps1_wr,output logic [16:0] ps1_addr,output logic [15:0] ps1_wdata,
 input logic ps1_ready,ps1_rsp,input logic [15:0] ps1_rdata,
 output logic [7:0] ps1_count,output logic [255:0] ps1_burst_wdata
);
 // P032 diag nets
 logic [23:0] rgb_core; logic [63:0] dbg_spr,dbg_v2; logic dbg_fb_miss;
 import fantasia_pkg::*;
 wire session_reset,parser_start,parser_abort,clear_start,prime_valid,game_reset_raw;
 wire guest_reset_intent,guest_reset_active;
 // SYS-local cancellation: all guest-internal synchronous responses and
 // write strobes are qualified by local lifecycle status, not raw APF
 // POR/PLL. Raw cancellation remains at the outbound I/O boundary.
 wire guest_retained_cancel=!setup_ready||!run_status;
 wire session_asset_start_ready,session_asset_start_ready_status;
 // Raw safety stops new offers immediately. Registered coherent reset keeps
 // them stopped until every local guest reset branch has left reset.
 wire game_io_block=game_reset_raw||guest_reset_intent||guest_reset_active;
 // No raw run_enable/POR/PLL path into guest synchronous receive/BRAM D.
 // Local cancellation covers normal stop/fault before the next SYS edge;
 // a hard board reset asynchronously asserts the local intent and also
 // drops setup_ready. Keep the same registered guest epoch release guard.
 wire guest_response_block=guest_retained_cancel||guest_reset_intent||guest_reset_active;
 wire stream_done,parser_fault,dl_download,dl_wr,dl_wait;
 wire [26:0] dl_addr;wire [15:0] dl_dout;
 wire dl_busy,dl_complete,dl_overflow;wire [31:0] dl_written,dl_accepted;
 wire [22:0] ld_addr;wire ld_we,ld_req,ld_new,ld_ack;wire [1:0] ld_be;wire [15:0] ld_din;
 wire [22:0] clear_addr;wire clear_req,clear_new,clear_busy,clear_done,clear_ack;
 wire transport_idle,port_ack,transport_fault,deadline_fault;
 wire [15:0] port_q;
 wire [22:0] pa_addr;wire pa_we,pa_req,pa_new;wire [1:0] pa_be;wire [15:0] pa_din;
 wire [22:0] game_addr;wire game_we,game_req,game_new,game_ack;wire [1:0] game_be;wire [15:0] game_din;
 wire [22:0] pixel_word;wire pixel_valid;wire [31:0] pixel_data;wire prep_valid;wire [7:0] prep_y;
 wire fill_busy,prime_ready,sprite_allow,core_spr_req;
 wire hist_rd,hist_wr,hist_busy,hist_valid,history_drained,guest_hist_busy;wire [28:0] hist_addr;wire [7:0] hist_count;
 wire [63:0] hist_wdata,hist_rdata;
 wire [7:0] prime_y=(video_rotate180^video_flip)?8'd223:8'd0;
 assign game_reset_out=game_io_block;
 assign guest_reset_active_out=guest_reset_active;
 // AV warm-reset request is SYS-qualified and has no direct raw APF POR/PLL
 // or memory-ready combinational fanin. The separate hard board reset is
 // asynchronous safe assertion even with a stopped SYS or MCLK.
 assign av_warm_reset_out=guest_reset_intent||guest_reset_active;
 // Reload requires an actually reset guest, not just asynchronously blocked offers.
 assign asset_start_ready=session_asset_start_ready&&guest_reset_active;
 assign asset_start_ready_status=session_asset_start_ready_status&&guest_reset_active;
 assign spr_req=core_spr_req&&sprite_allow&&!game_io_block;
 expro02_pocket_session #(.IMAGE_WORDS({9'd0,IMAGE_WORDS})) session(
  .clk(clk),.power_reset(power_reset),.memory_ready(memory_ready),.run_enable(run_enable),.run_status(run_status),.asset_start(asset_start),
  .transport_idle(transport_idle),.fill_busy(fill_busy),.hist_busy(hist_busy),.spr_busy(spr_busy),
  .history_drained(history_drained),
  .dl_busy(dl_busy),.clear_busy(clear_busy),.stream_done(stream_done),.dl_complete(dl_complete),
  .clear_done(clear_done),.prime_ready(prime_ready),.dl_written(dl_written),.dl_accepted(dl_accepted),
  .parser_fault(parser_fault),.dl_fault(dl_overflow),.transport_fault(transport_fault||external_fault),.deadline_fault(deadline_fault),
  .asset_start_ready(session_asset_start_ready),.asset_start_ready_status(session_asset_start_ready_status),.session_reset(session_reset),.parser_start(parser_start),.parser_abort(parser_abort),
  .clear_start(clear_start),.prime_valid(prime_valid),.setup_ready(setup_ready),.game_reset(game_reset_raw),.fault(fault),.guest_reset_intent(guest_reset_intent));
 expro02_pocket_asset_parser #(.BODY_BYTES({8'd0,IMAGE_WORDS,1'b0})) parser(.clk(clk),.reset(session_reset||parser_abort),.start(parser_start),
  .word_valid(asset_word_valid),.word_addr(asset_word_addr),.word_data(asset_word_data),.word_ready(asset_word_ready),
  .end_session(asset_end),.ioctl_wait(dl_wait),.ioctl_download(dl_download),.ioctl_wr(dl_wr),
  .ioctl_addr(dl_addr),.ioctl_dout(dl_dout),.board_metadata(board_metadata),.stream_done(stream_done),.fault(parser_fault));
 rom_downloader #(.EXPECTED_WORDS({9'd0,IMAGE_WORDS})) downloader(.clk(clk),.reset(session_reset),
  .ioctl_download(dl_download),.ioctl_index(16'd0),.ioctl_addr(dl_addr),.ioctl_dout(dl_dout),.ioctl_wr(dl_wr),
  .ioctl_wait(dl_wait),.sd_ack(ld_ack),.pa_addr(ld_addr),.pa_we(ld_we),.pa_be(ld_be),.pa_din(ld_din),.pa_req(ld_req),.pa_new(ld_new),
  .busy(dl_busy),.complete(dl_complete),.overflow(dl_overflow),.words_written(dl_written),.words_accepted(dl_accepted));
 fantasia_fb_init #(.FIRST_ADDR(CLEAR_FIRST),.LAST_ADDR(CLEAR_LAST)) clear(.clk(clk),.reset(session_reset),.start(clear_start),.ack(clear_ack),
  .addr(clear_addr),.req(clear_req),.txn_new(clear_new),.busy(clear_busy),.done(clear_done));
 baz_expro02_porta_owner owner(.clk(clk),.power_reset(session_reset),.load_selected(dl_download),.load_busy(dl_busy),
  .clear_busy(clear_busy),.transport_idle(transport_idle),.sd_ack(port_ack),
  .game_addr(game_addr),.load_addr(ld_addr),.clear_addr(clear_addr),.game_we(game_we),
  .game_req(game_req&&!game_io_block),.game_new(game_new&&!game_io_block),.game_be(game_be),.game_din(game_din),.load_din(ld_din),
  .load_req(ld_req),.load_new(ld_new),.clear_req(clear_req),.clear_new(clear_new),
  .pa_addr(pa_addr),.pa_we(pa_we),.pa_req(pa_req),.pa_new(pa_new),.pa_be(pa_be),.pa_din(pa_din),
  .game_ack(game_ack),.load_ack(ld_ack),.clear_ack(clear_ack),.sprite_allow(sprite_allow));
 expro02_pocket_memory_fabric memory_fabric(.clk(clk),.reset(session_reset),
  .a_addr(pa_addr),.a_we(pa_we),.a_be(pa_be),.a_din(pa_din),.a_req(pa_req),.a_new(pa_new),.a_ack(port_ack),.a_dout(port_q),.owner_idle(transport_idle),
  .ext_a_addr(ext_a_addr),.ext_a_we(ext_a_we),.ext_a_be(ext_a_be),.ext_a_din(ext_a_din),.ext_a_req(ext_a_req),.ext_a_new(ext_a_new),
  .ext_a_ack(ext_a_ack),.ext_a_dout(ext_a_dout),.ext_idle(ext_idle),
  .prime_valid(prime_valid),.prime_y(prime_y),.prime_ready(prime_ready),.prefetch_valid(prep_valid&&!game_io_block),.prefetch_y(prep_y),
  .fill_busy(fill_busy),.pixel_addr(pixel_word[15:0]),.pixel_data(pixel_data),.pixel_valid(pixel_valid),.deadline_fault(deadline_fault),
  .ps0_req(ps0_req),.ps0_wr(ps0_wr),.ps0_addr(ps0_addr),.ps0_count(ps0_count),.ps0_wdata(ps0_wdata),.ps0_be(ps0_be),
  .ps0_ready(ps0_ready),.ps0_rsp(ps0_rsp),.ps0_rdata(ps0_rdata),
  .hist_rd(hist_rd&&!game_io_block),.hist_wr(hist_wr&&!game_io_block),.hist_addr(hist_addr),.hist_count(hist_count),.hist_wdata(hist_wdata),
  .hist_busy(hist_busy),.hist_rvalid(hist_valid),.hist_rdata(hist_rdata),
  .ps1_req(ps1_req),.ps1_wr(ps1_wr),.ps1_addr(ps1_addr),.ps1_wdata(ps1_wdata),.ps1_ready(ps1_ready),.ps1_rsp(ps1_rsp),.ps1_rdata(ps1_rdata),
  .transport_fault(transport_fault),.ps1_count(ps1_count),.ps1_burst_wdata(ps1_burst_wdata),
  .history_drained(history_drained),
  .guest_hist_rd(hist_rd),.guest_hist_wr(hist_wr),.guest_hist_busy(guest_hist_busy));
 fantasia_core core(.clk(clk),.reset(guest_reset_intent),.cpu_hold_reset(guest_reset_intent),.guest_write_cancel(guest_response_block),.guest_retained_cancel(guest_retained_cancel),.guest_hard_reset(power_reset),.guest_reset_active(guest_reset_active),.board_mode(board_metadata[3:0]),
  .hs_profile(4'd0),.video_rotate180(video_rotate180),.video_flip(video_flip),.pause(pause),.force_60hz(1'b0),.video_diag_view(3'd0),
  .hs_save_req(1'b0),.hs_clear_req(1'b0),.ioctl_download(1'b0),.ioctl_upload(1'b0),.ioctl_wr(1'b0),.ioctl_addr(27'd0),.ioctl_dout(16'd0),
  .ioctl_index(16'd0),.hs_ioctl_din(),.hs_upload_req(),.hs_busy_save(),.hs_save_done(),.hs_save_refused(),.hs_clear_done(),.hs_restored(),.hs_no_file(),
  .mr_addr(game_addr),.mr_req(game_req),.mr_new(game_new),.mr_wr(game_we),.mr_be(game_be),.mr_dout(game_din),.mr_ack(game_ack&&!guest_response_block),.mr_q(port_q),
  .bitmap_prefetch_valid(prep_valid),.bitmap_prefetch_y(prep_y),
  .fb_b_addr(pixel_word),.fb_b_req(),.fb_b_busy(fill_busy),.fb_b_valid(pixel_valid&&!guest_response_block),.fb_b_q(pixel_data),.fb_b_done(1'b0),
  .spr_b_addr(spr_addr),.spr_b_req(core_spr_req),.spr_b_busy(spr_busy),.spr_b_valid(spr_valid&&!guest_response_block),.spr_b_q(spr_q),.spr_b_done(spr_done&&!guest_response_block),
  .hist_mem_rd(hist_rd),.hist_mem_wr(hist_wr),.hist_mem_addr(hist_addr),.hist_mem_count(hist_count),.hist_mem_wdata(hist_wdata),
  .hist_mem_busy(guest_hist_busy||guest_response_block),.hist_mem_rvalid(hist_valid&&!guest_response_block),.hist_mem_rdata(hist_rdata),
  .dsw1(dsw1),.dsw2(dsw2),.system_in(system_in),.ce_pix(ce_pix),.hcount(hcount),.vcount(vcount),.hblank(hblank),.vblank(vblank),
  .hsync(hsync),.vsync(vsync),.video_on(),.pen_out(),.rgb_out(rgb_core),.out_ce(out_ce),.out_on(out_on),.out_x(out_x),.out_y(out_y),
  .pcm_out(pcm_out),.ce_sample(ce_sample),.iack(),.debug_cpu_req(),.debug_cpu_addr(),.debug_cpu_ack(),.debug_cpu_grant(),
  .debug_cpu_raw_ack(),.debug_cpu_dtack(),.debug_tile_activity(),.debug_sprite_activity(),.debug_video_mem_activity(),
  .debug_fb_line_miss(dbg_fb_miss),.debug_oki_activity(),.debug_sprite_bus(dbg_spr),.debug_view2_bus(dbg_v2),.debug_fb_bus(),
  .debug_cpu_extreset(),.debug_cpu_pwrup(),.debug_cpu_tstate(),.debug_tick());
// P032 on-screen graphics diagnostic. Per output line, at the start (out_x 0..15):
//  x 0-3 RED    = sprite line not ready at display start (missed deadline)
//  x 4-7 GREEN  = VIEW2 tilemap line not ready at display start
//  x 8-11 YELLOW= sprite row rejected (incomplete SDRAM row fetch)
//  x12-15 CYAN  = bitmap/framebuffer line miss
logic [3:0] dsticky,dshow; logic [8:0] last_x;
wire [3:0] dpulse={dbg_fb_miss,dbg_spr[60],dbg_v2[63],dbg_spr[63]};
always_ff @(posedge clk) begin
 if(power_reset)begin dsticky<=0;dshow<=0;last_x<=0;end
 else begin
  if(out_ce)last_x<=out_x;
  if(out_ce&&out_x==9'd0&&last_x!=9'd0)begin dshow<=dsticky|dpulse;dsticky<=0;end
  else dsticky<=dsticky|dpulse;
 end
end
always_comb begin
 rgb_out=rgb_core;
 if(out_on&&out_x<9'd16&&dshow[out_x[3:2]])
  case(out_x[3:2]) 2'd0:rgb_out=24'hff0000; 2'd1:rgb_out=24'h00ff00; 2'd2:rgb_out=24'hffff00; default:rgb_out=24'h00ffff; endcase
end
endmodule
