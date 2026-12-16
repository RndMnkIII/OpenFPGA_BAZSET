// Reusable Pocket platform boundary for a single externally supplied board.
// No board implementation, game assets, raster generation or target pin assignment.
// Native video uses sys_clk; controller words already registered in host_clk.
// Slot sink must accept every write_enable on sys_clk without backpressure.
module pocket_apf_boundary #(
 parameter integer BYTES=64,
 parameter integer FIFO_AW=4,
 parameter [15:0] SLOT_ID=16'd0,
 parameter [31:0] ASSET_WINDOW_BYTES=32'h01000000
)(
 input wire host_clk,sys_clk,mclk,config_reset,clock_ok,
 inout wire bridge_spimosi,bridge_spimiso,bridge_spiclk,
 input wire bridge_spiss,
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
 wire wr,rd_strobe,valid,endian;
 wire [31:0] addr,wd,rd;
 io_bridge_peripheral bridge(host_clk,!config_reset,endian,addr,valid,rd_strobe,rd,wr,wd,
 bridge_spimosi,bridge_spimiso,bridge_spiclk,bridge_spiss);
 pocket_apf_bus_boundary #(.BYTES(BYTES),.FIFO_AW(FIFO_AW),.SLOT_ID(SLOT_ID),.ASSET_WINDOW_BYTES(ASSET_WINDOW_BYTES)) bus(
 .host_clk(host_clk),.sys_clk(sys_clk),.mclk(mclk),.config_reset(config_reset),.clock_ok(clock_ok),
 .bridge_addr(addr),.bridge_wr_data(wd),.bridge_wr(wr),.bridge_rd(rd_strobe),.bridge_rd_data(rd),.bridge_endian_little(endian),
 .key1(key1),.key2(key2),.pixel_ce(pixel_ce),.native_hs(native_hs),.native_vs(native_vs),.native_de(native_de),
 .native_rgb(native_rgb),.pcm_l(pcm_l),.pcm_r(pcm_r),.diagnostic_alt_page(diagnostic_alt_page),
 .setup_done(setup_done),.run_reset(run_reset),.write_enable(write_enable),.write_addr(write_addr),.write_data(write_data),
 .diagnostic_word(diagnostic_word),.pressed1(pressed1),.pressed2(pressed2),.connected1(connected1),.connected2(connected2),
 .video_hs(video_hs),.video_vs(video_vs),.video_de(video_de),.video_skip(video_skip),.video_rgb(video_rgb),
 .lrck(lrck),.dac(dac),.video_fault(video_fault));
endmodule
