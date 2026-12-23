// P015: ordered CPU/DMA source adapter for P014 synchronous sparse palette.
// Two in-flight completion tags cover local overlap and arbitrary fallback latency.
// CPU ACK is durable completion, DMA READY is admission (donor convention).
module p015_sparse_bridge(
 input logic clk,rst,cpu_access,cpu_write,
 input logic [16:0] cpu_addr,
 input logic [15:0] cpu_data,
 input logic [1:0] cpu_dsn,
 output logic cpu_ack, output logic [15:0] cpu_rdata,
 input logic dma_valid,input logic [16:0] dma_addr,input logic [15:0] dma_data,
 output logic dma_ready,
 output logic src_valid,src_write,
 output logic [16:0] src_addr,output logic [15:0] src_data,
 output logic [1:0] src_mask,
 input logic src_ready,src_done,src_fault,terminal_fault,
 input logic [15:0] src_result,
 output logic bridge_fault
);
 typedef enum logic [1:0] {IDLE,SEND,WAIT_DONE,ACK} state_t;
 state_t state;
 logic [16:0] a;logic [15:0] d;logic [1:0] m;logic w;
 logic abandoned;
 // A two-entry FIFO of CPU-vs-DMA completion tags. All responses ordered.
 logic tag_head,tag_tail;logic [1:0] count;
 logic fault_sticky;
 wire legitimate_done=src_done&&count!=0;
 wire incoming_fault=terminal_fault||src_fault||(src_done&&count==0);
 wire healthy=!rst&&!fault_sticky&&!incoming_fault;
 wire space=count<2||legitimate_done;
 wire accept=src_valid&&src_ready;
 wire cpu_accept=accept&&state==SEND;
 wire cpu_retire=legitimate_done&&tag_head;
 assign bridge_fault=!rst&&(fault_sticky||incoming_fault);
 always_comb begin
  src_valid=healthy&&space&&((state==IDLE&&dma_valid)||(state==SEND&&cpu_access));
  src_write=state==IDLE||w;
  src_addr=state==IDLE?dma_addr:a;
  src_data=state==IDLE?dma_data:d;
  src_mask=state==IDLE?2'b11:m;
  dma_ready=healthy&&space&&state==IDLE&&src_ready;
  cpu_ack=healthy&&state==ACK&&cpu_access;
 end
 // CPU payload is private until the admitted IDLE->SEND transition.
 // While IDLE every public source payload selects live DMA; sample CPU
 // fields even when terminal/permission/ready denies admission. No command
 // is issued and no ACK/state/tag retirement is modified. The exact CPU
 // payload is latched on the same edge as any successful IDLE->SEND.
 always_ff @(posedge clk)begin
  if(rst)begin a<=0;d<=0;m<=0;w<=0;end
  else if(state==IDLE)begin a<=cpu_addr;d<=cpu_data;m<=~cpu_dsn;w<=cpu_write;end
 end
 always_ff @(posedge clk)begin
  if(rst)begin state<=IDLE;cpu_rdata<=0;
   count<=0;tag_head<=0;tag_tail<=0;fault_sticky<=0;abandoned<=0;
  end else if(!fault_sticky)begin
   if(incoming_fault) fault_sticky<=1;
   else begin
    case({accept,legitimate_done})
     2'b10:begin if(count==0)tag_head<=cpu_accept;else tag_tail<=cpu_accept;count<=count+1'b1;end
     2'b01:begin tag_head<=tag_tail;count<=count-1'b1;end
     2'b11:begin
      if(count==1)tag_head<=cpu_accept;
      else begin tag_head<=tag_tail;tag_tail<=cpu_accept;end
     end
     default:;
    endcase
    case(state)
     // Do not switch an already offered stalled DMA command to CPU before admission.
     IDLE:if(cpu_access&&(!dma_valid||accept))begin state<=SEND;abandoned<=0;end
     SEND:if(!cpu_access)state<=IDLE;else if(cpu_accept)state<=WAIT_DONE;
     WAIT_DONE:begin
      if(!cpu_access)abandoned<=1;
      if(cpu_retire)begin
       if(!w)cpu_rdata<=src_result;
       state<=cpu_access&&!abandoned?ACK:IDLE;
      end
     end
     ACK:if(!cpu_access)state<=IDLE;
     default:state<=IDLE;
    endcase
   end
  end
 end
endmodule
