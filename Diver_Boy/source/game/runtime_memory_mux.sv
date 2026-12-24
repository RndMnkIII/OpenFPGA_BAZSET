// Three-client round-robin runtime arbiter. CPU R/W; video word and audio byte R/O.
// One outstanding transaction, stable payload through backpressure, no new RAM.
module runtime_memory_mux(
 input wire clk,reset,quiesce,
 output wire drain_idle,
 input wire cpu_valid,input wire[20:0] cpu_addr,input wire cpu_write,input wire[15:0] cpu_data,input wire[1:0] cpu_be,
 output wire cpu_ready,output reg cpu_reply,output reg[15:0] cpu_rdata,
 input wire video_valid,input wire[20:0] video_addr,output wire video_ready,output reg video_reply,output reg[63:0] video_rdata,
 input wire audio_valid,input wire[21:0] audio_addr,output wire audio_ready,output reg audio_reply,output reg[7:0] audio_rdata,
 output wire mem_burst4, // video owner always reads one aligned 4-word row
 output reg mem_valid,output reg[20:0] mem_addr,output reg mem_write,output reg[15:0] mem_data,output reg[1:0] mem_be,
 input wire mem_ready,mem_reply,input wire[63:0] mem_rdata
);
 // mem_valid already encodes ISSUE; only waiting distinguishes WAIT_REPLY.
 reg waiting;
 reg[1:0] owner,pick;
 wire idle=!mem_valid&&!waiting;
 reg audio_low;
 assign mem_burst4=mem_valid&&owner==2'd1;
 always @* begin
  pick=2'd3;
  if(!quiesce)case(owner)
   2:if(cpu_valid)pick=0;else if(video_valid)pick=1;else if(audio_valid)pick=2;
   0:if(video_valid)pick=1;else if(audio_valid)pick=2;else if(cpu_valid)pick=0;
   default:if(audio_valid)pick=2;else if(cpu_valid)pick=0;else if(video_valid)pick=1;
  endcase
 end
 // Only quiesce new grants; captured ISSUE/WAIT_REPLY must run to completion.
 assign drain_idle=idle&&!cpu_reply&&!video_reply&&!audio_reply;
 assign cpu_ready=!reset&&idle&&pick==0;
 assign video_ready=!reset&&idle&&pick==1;
 assign audio_ready=!reset&&idle&&pick==2;
 task complete;
 begin
  case(owner)
   0:begin cpu_reply<=1;cpu_rdata<=mem_rdata[15:0];end
   1:begin video_reply<=1;video_rdata<=mem_rdata;end
   2:begin audio_reply<=1;audio_rdata<=audio_low?mem_rdata[7:0]:mem_rdata[15:8];end
   default:begin end
  endcase
  waiting<=0;
 end
 endtask
 always @(posedge clk)begin
  if(reset)begin waiting<=0;owner<=2;audio_low<=0;mem_valid<=0;mem_addr<=0;mem_write<=0;mem_data<=0;mem_be<=0;cpu_reply<=0;video_reply<=0;audio_reply<=0;cpu_rdata<=0;video_rdata<=0;audio_rdata<=0;end
  else begin
   cpu_reply<=0;video_reply<=0;audio_reply<=0;
   if(mem_valid)begin
    if(mem_ready)begin mem_valid<=0;if(mem_reply)complete();else waiting<=1;end
   end else if(waiting)begin
    if(mem_reply)complete();
   end else if(pick!=3)begin
     owner<=pick;mem_valid<=1;
     case(pick)
      0:begin mem_addr<=cpu_addr;mem_write<=cpu_write;mem_data<=cpu_data;mem_be<=cpu_be;end
      1:begin mem_addr<=video_addr;mem_write<=0;mem_data<=0;mem_be<=2'b11;end
      2:begin mem_addr<=audio_addr[21:1];audio_low<=audio_addr[0];mem_write<=0;mem_data<=0;mem_be<=2'b11;end
      default:begin end
     endcase
    end
  end
 end
endmodule
