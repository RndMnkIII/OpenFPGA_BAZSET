// Platform-only composition: APF transport + sequential byte guard.
// One host transaction per reset, word aligned, same sys clock at sink.
module arcade_apf_boot_guard #(parameter integer BYTES=64,FIFO_AW=4,BYTE_INTERVAL=1)(
 input wire host_clk,sys_clk,reset,
 input wire [31:0] host_addr,host_data,input wire host_wr,host_complete,
 output wire write_enable,output wire [26:0] write_addr,output wire [7:0] write_data,
 output wire game_reset,loaded,failed);
 wire download,byte_wr,host_error,drained; wire sys_reset;
 arcade_reset_release sys_por(sys_clk,reset,1'b1,sys_reset);
 wire [26:0] byte_addr;
 wire [7:0] byte_data;
 reg seen=0,finished=0;
 (* async_reg="true" *) reg [1:0] err_sync=0;
 wire start=download&&!seen;
 wire finish=drained&&!finished;
 wire guard_failed;
 assign failed=guard_failed||err_sync[1];
 always @(posedge sys_clk or posedge sys_reset)
  if(sys_reset)begin seen<=0;finished<=0;err_sync<=0;end
  else begin
    err_sync<={err_sync[0],host_error};
    if(download)seen<=1;
    if(drained)finished<=1;
  end
 arcade_apf_loader #(.BYTES(BYTES),.AW(FIFO_AW),.BYTE_INTERVAL(BYTE_INTERVAL)) transport(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),.addr(host_addr),.data(host_data),
  .wr(host_wr),.complete(host_complete),.wait_byte(!seen||failed),
  .download(download),.byte_wr(byte_wr),.byte_addr(byte_addr),.byte_data(byte_data),
  .host_error(host_error),.drained(drained));
 arcade_stream_guard #(.PAYLOAD_BYTES(BYTES),.ADDR_W(27)) guard(
  .clk(sys_clk),.reset_n(!sys_reset),.start(start),.finish(finish),.abort_load(err_sync[1]),
  .valid(byte_wr),.addr(byte_addr),.data(byte_data),
  .write_enable(write_enable),.write_addr(write_addr),.write_data(write_data),
  .loading(),.loaded(loaded),.failed(guard_failed),.game_reset(game_reset));
endmodule

