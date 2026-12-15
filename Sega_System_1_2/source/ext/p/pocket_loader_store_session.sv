// Generic load path with a backpressurable storage sink and explicit flush.
// All sink signals are synchronous to sys_clk; sink_done is permitted only
// during sink_flush, and confirms all accepted writes are durably visible.
module pocket_loader_store_session #(
 parameter integer PAYLOAD_BYTES=524288, FIFO_AW=9, DIP_HEADER_BUNDLE=0
)(
 input wire host_clk,sys_clk,reset,host_run,word_wr,host_complete,
 input wire [31:0] word_addr,word_data,
 output wire word_ready,host_fault,session_fault,loaded,game_ready,
 output wire [31:0] sysmode,
 output wire [7:0] dip0,dip1,
 input wire sink_ready,sink_done,sink_fault,
 output wire sink_write,sink_flush,
 output wire [24:0] sink_addr,
 output wire [7:0] sink_byte
);
 wire drained,stream_fault,router_ready,router_error,bwr,rwr;
 wire [26:0] ba; wire [7:0] bd;
 (* async_reg="true" *) reg [1:0] rst_pipe=2'b11,run_pipe=0;
 reg committed=0,store_error=0;
 always @(posedge sys_clk or posedge reset)
  if(reset)rst_pipe<=2'b11;
  else rst_pipe<={rst_pipe[0],1'b0};
 wire sr=rst_pipe[1]; // Only the local synchronously released barrier may gate sys data.
 // Capture host run qualification in its source domain so host reset/control
 // gates never appear as ordinary data paths into the system run synchronizer.
 wire run_reset_h;
 pocket_reset_release host_reset(.clk(host_clk),.assert_reset(reset),.local_reset(run_reset_h));
 (* preserve *) reg run_source_h=0;
 always @(posedge host_clk or posedge run_reset_h)
  if(run_reset_h)run_source_h<=0;else run_source_h<=host_run;
 always @(posedge sys_clk or posedge sr)
  if(sr)run_pipe<=0;else run_pipe<={run_pipe[0],run_source_h};
 wire bad=stream_fault||router_error||store_error||sink_fault;
 wire byte_ready=!sr&&!bad&&(ba<8||sink_ready);
 pocket_word_ingress #(.BYTES(PAYLOAD_BYTES+8),.FIFO_AW(FIFO_AW)) ingress(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),.word_wr(word_wr),.host_complete(host_complete),
  .word_addr(word_addr),.word_data(word_data),.word_ready(word_ready),.host_fault(host_fault),
  .byte_ready(byte_ready),.byte_wr(bwr),.byte_addr(ba),.byte_data(bd),.drained(drained),.sys_fault(stream_fault)
 );
 sega_pocket_slot_router #(.PAYLOAD_BYTES(PAYLOAD_BYTES),.DIP_HEADER_BUNDLE(DIP_HEADER_BUNDLE)) route(
  .clk(sys_clk),.reset(sr),.byte_wr(bwr&&!bad),.complete(drained&&!bad),
  .byte_addr(ba),.byte_data(bd),.ready(router_ready),.error(router_error),
  .sysmode(sysmode),.dip0(dip0),.dip1(dip1),.rom_write(rwr),.rom_addr(sink_addr),.rom_byte(sink_byte)
 );
 assign session_fault=!sr&&bad;
 assign sink_write=!sr&&!bad&&rwr;
 assign sink_flush=!sr&&!bad&&drained&&router_ready&&!committed;
 assign loaded=!sr&&!bad&&drained&&router_ready&&committed;
 assign game_ready=loaded&&run_pipe[1];
 always @(posedge sys_clk or posedge sr) begin
  if(sr)begin committed<=0;store_error<=0;end

  else if(sink_fault || (sink_done&&!sink_flush))begin committed<=0;store_error<=1;end
  else if(sink_flush&&sink_done)committed<=1;
 end
endmodule
