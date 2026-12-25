// P005: CPU-only upper16 plus renderer-inaccessible row0/2 low16 tails.
// 25-bit logical word map: 0x1600000..0x1608aff, physical SRAM 0x10000..0x18aff.
// Isolated candidate; all tails use one aligned two-word SRAM burst.
// CPU request held until done; low16 RAM remains local, independent of this proxy.
// Clear once per cold configuration, preserve through warm game reset/reload.
module dg_pocket_video_upper_store_rowtail_p005(
 input wire clk,cold_reset,clear_start,
 output wire clear_ready,output reg initialized,clear_fault,
 input wire req,write,input wire [5:0] dev,input wire [23:0] offset,
 input wire [31:0] wdata,input wire [3:0] mask,
 output wire ready,idle,output reg done,fault,output reg [31:0] rdata,
 output reg mem_req,mem_write,output reg [24:0] mem_addr,
 output reg [2:0] mem_words,output reg [63:0] mem_wdata,
 output reg [7:0] mem_mask,
 input wire mem_done,mem_fault,input wire [63:0] mem_rdata
);
 localparam [24:0] BASE=25'h1600000, LAST=25'h1608afc;
 localparam IDLE=0,CLEAR=1,CLEAR_GAP=2,ACCESS=3,WAIT_DROP=4;
 reg [2:0] state;
 reg [15:0] local_index;
 reg mapped,tail_access;
 reg tail_hold;
 wire [3:0] enabled_mask=tail_access?mask:{2'b0,mask[3:2]};
 always @* begin
  mapped=1;tail_access=0;
  case(dev)
   14:begin tail_access=offset[13];local_index=tail_access?16'h0800+{4'b0,offset[12:2],1'b0}:{5'b0,offset[12:2]};end
   15:local_index=16'h1800+{5'b0,offset[12:2]};
   16:begin tail_access=offset[13];local_index=tail_access?16'h2800+{4'b0,offset[12:2],1'b0}:16'h2000+{5'b0,offset[12:2]};end
   17:local_index=16'h3800+{5'b0,offset[12:2]};
   18:local_index=16'h4000+{7'b0,offset[10:2]};
   19:local_index=16'h4200+{6'b0,offset[11:2]};
   20:local_index=16'h4600+{6'b0,offset[11:2]};
   21:local_index=16'h4a00+{3'b0,offset[14:2]};
   22:local_index=16'h6a00+{3'b0,offset[14:2]};
   24:local_index=16'h8a00+{8'b0,offset[9:2]};
   default:begin local_index=0;mapped=0;end
  endcase
 end
 assign clear_ready=!cold_reset&&state==IDLE&&!initialized;
 assign ready=!cold_reset&&state==IDLE&&initialized;
 assign idle=state==IDLE;
 always @(posedge clk) begin
  done<=0;fault<=0;
  if(cold_reset)begin
   state<=IDLE;initialized<=0;clear_fault<=0;rdata<=0;tail_hold<=0;
   mem_req<=0;mem_write<=0;mem_addr<=0;mem_words<=0;mem_wdata<=0;mem_mask<=0;
  end else case(state)
   IDLE:
    if(clear_start&&clear_ready)begin
     clear_fault<=0;mem_req<=1;mem_write<=1;mem_addr<=BASE;mem_words<=4;mem_wdata<=0;mem_mask<=8'hff;
     state<=CLEAR;
    end else if(req&&ready)begin
     if(!mapped)begin done<=1;fault<=1;rdata<=0;state<=WAIT_DROP;end
     else if(write&&enabled_mask==0)begin done<=1;rdata<=0;state<=WAIT_DROP;end
     else begin
      mem_req<=1;mem_write<=write;mem_addr<=BASE+{9'b0,local_index};mem_words<=tail_access?3'd2:3'd1;tail_hold<=tail_access;
      mem_wdata<=tail_access?{32'b0,wdata}:{48'b0,wdata[31:16]};
      mem_mask<=write?{4'b0,enabled_mask}:(tail_access?8'h0f:8'h03);state<=ACCESS;
     end
    end
   CLEAR:if(mem_done)begin
    mem_req<=0;
    if(mem_fault)begin clear_fault<=1;state<=IDLE;end
    else if(mem_addr==LAST)begin initialized<=1;state<=IDLE;end
    else begin mem_addr<=mem_addr+25'd4;state<=CLEAR_GAP;end
   end
   CLEAR_GAP:begin mem_req<=1;state<=CLEAR;end
   ACCESS:if(mem_done)begin
    mem_req<=0;done<=1;fault<=mem_fault;rdata<=mem_fault?32'b0:(tail_hold?mem_rdata[31:0]:{mem_rdata[15:0],16'b0});state<=WAIT_DROP;
   end
   WAIT_DROP:if(!req)state<=IDLE;
   default:begin state<=IDLE;mem_req<=0;initialized<=0;clear_fault<=1;end
  endcase
 end
endmodule
