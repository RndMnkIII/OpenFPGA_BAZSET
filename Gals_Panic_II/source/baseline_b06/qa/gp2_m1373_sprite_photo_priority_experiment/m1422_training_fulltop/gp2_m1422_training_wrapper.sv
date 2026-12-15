// GP2-only validated boot probes. Capture the authentic downloaded words;
// never allow an old or incomplete sample set to release the two CPUs.
module gp2_m1422_training_wrapper(
 input wire clk,reset,pll_locked,rom_loaded,
 input wire ioctl_download,ioctl_wr,input wire[15:0]ioctl_index,
 input wire[26:0]ioctl_addr,input wire[15:0]ioctl_dout,
 output wire rd_req,output wire[24:0]rd_addr,input wire rd_ack,input wire[63:0]rd_data,
 output wire[1:0]capture_sel,output wire done,failed,output wire[3:0]passing_phases);
wire[639:0]expected;wire[249:0]probe_addrs;
wire all_seen,done_raw,fail_raw;wire[3:0]pass_raw;
wire eligible=rom_loaded&&all_seen&&pll_locked&&!reset;
gp2_m1418_probe_capture capture(.clk(clk),.reset(reset),.ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),.ioctl_index(ioctl_index),.ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),.expected(expected),.probe_addrs(probe_addrs),.all_seen(all_seen));
gp2_m1419_sdram_autotrain #(.AW(25),.BURSTS(10),.USE_ADDR_TABLE(1)) trainer(.clk(clk),.rst(!eligible),.start(eligible),.expected(expected),.probe_addrs(probe_addrs),.rd_req(rd_req),.rd_addr(rd_addr),.rd_ack(rd_ack),.rd_data(rd_data),.capture_sel(capture_sel),.done(done_raw),.failed(fail_raw),.passing_phases(pass_raw));
assign done=eligible&&done_raw;
assign failed=rom_loaded&&pll_locked&&!reset&&(!all_seen||fail_raw);
assign passing_phases=eligible?pass_raw:4'd0;
endmodule
