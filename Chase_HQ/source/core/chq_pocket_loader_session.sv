// CDC ingress to recovered Chase B01 download seam. No APF pin/slot layer.
// word_data is MSB-first; word_addr is zero-based offset, not APF address.
// Shared cold session reset; ordinary game reset must not reset memory.
module chq_pocket_loader_session #(
 parameter integer IMAGE_BYTES=32'h00830000, FIFO_AW=9
)(
 input wire host_clk,sys_clk,reset,host_run,
 input wire word_wr,host_complete,
 input wire [31:0] word_addr,word_data,
 output wire word_ready,host_fault,session_fault,loaded,game_ready,
 output wire ioctl_download,ioctl_wr,
 output wire [24:0] ioctl_addr,
 output wire [7:0] ioctl_dout,ioctl_index,
 input wire ioctl_wait
);
 (* async_reg="true" *) reg [1:0] rst_pipe=2'b11,run_pipe=0;
 always @(posedge sys_clk or posedge reset)
  if(reset)rst_pipe<=2'b11;else rst_pipe<={rst_pipe[0],1'b0};
 wire sr=rst_pipe[1];
 always @(posedge sys_clk or posedge sr)
  if(sr)run_pipe<=0;else run_pipe<={run_pipe[0],host_run};
 wire [26:0] ba;
 wire bw,drained,stream_fault;
 reg committed=0,early_run=0;
 assign session_fault=!sr&&(stream_fault||early_run);
 assign loaded=!sr&&committed&&!session_fault;
 assign game_ready=loaded&&run_pipe[1];
 // Keep runtime clients disabled until all accepted bytes are retired.
 assign ioctl_download=!sr&&!loaded;
 assign ioctl_wr=!sr&&!session_fault&&bw;
 assign ioctl_addr=ba[24:0];
 assign ioctl_index=0;
 pocket_word_ingress #(.BYTES(IMAGE_BYTES),.FIFO_AW(FIFO_AW)) ingress(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),
  .word_wr(word_wr),.host_complete(host_complete),.word_addr(word_addr),.word_data(word_data),
  .word_ready(word_ready),.host_fault(host_fault),
  .byte_ready(!sr&&!session_fault&&!ioctl_wait),.byte_wr(bw),
  .byte_addr(ba),.byte_data(ioctl_dout),.drained(drained),.sys_fault(stream_fault)
 );
 always @(posedge sys_clk or posedge sr)
  if(sr)begin committed<=0;early_run<=0;end
  else if(stream_fault||early_run)committed<=0;
  else if(run_pipe[1]&&!committed)begin early_run<=1;committed<=0;end
  else if(drained&&!ioctl_wait)committed<=1;
endmodule
