// APF word writes to synchronous stream contract. One transfer per platform reset.
// Host must obey the exact contiguous byte count; overflow fails closed.
module asuka_pocket_host_stream #(parameter integer BYTES=2359296, AW=10)(
 input wire host_clk,clk_sys,platform_reset,
 input wire [31:0] bridge_addr,bridge_data,
 input wire bridge_wr,bridge_complete,
 input wire stream_ready,
 output wire stream_start,stream_finish,stream_valid,
 output wire [24:0] stream_addr,
 output wire [7:0] stream_data,
 output wire stream_error
);
 wire download,drained,host_error;
 wire [26:0] full_addr;
 reg download_d=0,drained_d=0;
 (* async_reg="true" *) reg [1:0] reset_pipe=2'b11;
 always @(posedge clk_sys or posedge platform_reset)
  if(platform_reset)reset_pipe<=2'b11;else reset_pipe<={reset_pipe[0],1'b0};
 wire local_reset=reset_pipe[1];
 (* async_reg="true" *) reg err1=0,err2=0;
 always @(posedge clk_sys or posedge local_reset) begin
  if(local_reset) begin download_d<=0;drained_d<=0;err1<=0;err2<=0;end
  else begin download_d<=download;drained_d<=drained;err1<=host_error;err2<=err1;end
 end
 assign stream_addr=full_addr[24:0];
 assign stream_error=err2&&!local_reset;
 assign stream_start=download&&!download_d&&!err2&&!local_reset;
 assign stream_finish=drained&&!drained_d&&!err2&&!local_reset;
 asuka_pocket_host_loader #(.BYTES(BYTES),.AW(AW)) loader(
  .host_clk(host_clk),.sys_clk(clk_sys),.reset(platform_reset),
  .addr(bridge_addr),.data(bridge_data),.wr(bridge_wr),.complete(bridge_complete),
  .wait_byte(!stream_ready),.download(download),.byte_wr(stream_valid),
  .byte_addr(full_addr),.byte_data(stream_data),.host_error(host_error),.drained(drained)
 );
endmodule
