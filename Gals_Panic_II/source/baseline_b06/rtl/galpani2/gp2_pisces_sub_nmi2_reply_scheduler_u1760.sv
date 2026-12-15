// Gals Panic 2 Kaneko PISCES HLE main-RAM KANEKO reply scheduler.
// PRIVATE source-only candidate, not wired into U1750.
// MAME PR16308: process_sub_queue() always invokes write_kaneko(), including
// empty or unsupported job lists, after the entire NMI2 queue operation.
// Current U1750 wrongly gates signature on queue_done && !unsupported && !badptr.
// Existing KANEKO worker retains its RAM-test pattern guard and P0 physical ownership.
module gp2_pisces_sub_nmi2_reply_scheduler_private(
 input wire clk,reset,active,rom_loaded,download,
 input wire trigger_write,input wire[7:0]trigger_data,
 input wire sub_queue_busy,
 input wire main_queue_busy,main_dma_busy,main_rd_req,main_wr_req,
 input wire reply_worker_busy,
 output wire reply_launch,
 output wire reply_pending,
 output wire waiting_for_sub_queue,
 output reg overflow=1'b0
);
localparam IDLE=2'd0,WAIT_QUEUE=2'd1,READY=2'd2;
reg[1:0]state=IDLE;
reg old_bit=0;
reg saw_queue_active=0;
wire enabled=active && rom_loaded && !download && !reset;
wire rising=trigger_write && trigger_data[0] && !old_bit;
assign waiting_for_sub_queue=state==WAIT_QUEUE;
assign reply_pending=state==READY;
assign reply_launch=enabled && reply_pending &&
 !sub_queue_busy && !main_queue_busy && !main_dma_busy &&
 !main_rd_req && !main_wr_req && !reply_worker_busy;
always @(posedge clk)begin
 if(!enabled)begin
  state<=IDLE;
  old_bit<=0;
  saw_queue_active<=0;
  overflow<=0;
 end else begin
  if(trigger_write)old_bit<=trigger_data[0];
  if(rising && state!=IDLE)overflow<=1;
  case(state)
   IDLE:if(rising)begin state<=WAIT_QUEUE;saw_queue_active<=0;end
   WAIT_QUEUE:begin
    if(sub_queue_busy)saw_queue_active<=1;
    else if(saw_queue_active)state<=READY;
   end
   READY:if(reply_launch)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
end
endmodule
