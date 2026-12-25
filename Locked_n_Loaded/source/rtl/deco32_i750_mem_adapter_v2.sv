// Single outstanding i750 byte/word transaction to shared 32-bit DVI RAM.
// No support for external ROM or misaligned word accesses; fail explicitly.
module deco32_i750_mem_adapter_v2(
 input wire clk,reset,
 input wire req,wr,byte_access,
 input wire [31:0] addr,
 input wire [15:0] wdata,
 output wire done,fault,
 output wire [15:0] rdata,
 output wire video_valid,video_write,
 output wire [17:0] video_addr,
 output wire [31:0] video_wdata,
 output wire [3:0] video_mask,
 input wire video_ready,video_done,video_fault,
 input wire [31:0] video_rdata
);
 reg pending;
 wire bad=addr>=32'h100000||(!byte_access&&addr[0]);
 assign video_valid=req&&!pending&&!bad;
 assign video_write=wr;
 assign video_addr=addr[19:2];
 assign video_wdata={16'b0,wdata}<<(8*addr[1:0]);
 assign video_mask=(byte_access?4'b0001:4'b0011)<<addr[1:0];
 assign done=(req&&bad&&!pending)||video_done;
 assign fault=(req&&bad&&!pending)||(video_done&&video_fault);
 wire [31:0] shifted=video_rdata>>(8*addr[1:0]);
 assign rdata=fault?16'b0:byte_access?{8'b0,shifted[7:0]}:shifted[15:0];
 always @(posedge clk)begin
  if(reset)pending<=0;
  else if(video_done)pending<=0;
  else if(video_valid&&video_ready)pending<=1;
 end
endmodule
