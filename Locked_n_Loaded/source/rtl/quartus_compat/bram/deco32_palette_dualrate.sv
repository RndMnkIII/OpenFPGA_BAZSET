// Byte-banked palette staging. A single synchronous read port serves CPU
// or the DMA; prefetch address zero on DMA start, then next index during
// each copy. Preserve the exact 2048-cycle DMA length and CPU read holds.
module deco32_palette_dualrate(
 input wire clk,render_clk,reset,cpu_rd,cpu_wr,dma_start,
 input wire [10:0] cpu_addr,pixel_addr,input wire [31:0] cpu_wdata,input wire [3:0] cpu_mask,
 output wire [31:0] cpu_rdata,output reg [23:0] pixel_rgb,output reg busy,output wire cpu_ready,output reg flash_pen_white
);
 reg [10:0] index;
 reg cpu_live=0;
 reg [31:0] cpu_hold;
 wire [31:0] stage_q;
 wire start=!reset&&!busy&&dma_start;
 wire read_cpu=!reset&&!busy&&!dma_start&&cpu_rd;
 wire write_cpu=!reset&&!busy&&!dma_start&&cpu_wr;
 wire read_enable=start||read_cpu||(!reset&&busy);
 wire [10:0] read_addr=busy?index+11'd1:start?11'd0:cpu_addr;
 assign cpu_ready=!busy&&!dma_start;
 assign cpu_rdata=cpu_live?stage_q:cpu_hold;
 genvar j;generate for(j=0;j<4;j=j+1)begin:lanes
 (* ramstyle="M10K" *) reg [7:0] mem[0:2047],q;
 always @(posedge clk)if(write_cpu&&cpu_mask[j])mem[cpu_addr]<=cpu_wdata[j*8+:8];
 always @(posedge clk)if(read_enable)q<=mem[read_addr];
 assign stage_q[j*8+:8]=q;
 end endgenerate
 (* ramstyle="M10K" *) reg [23:0] active[0:2047];
 always @(posedge clk)if(!reset&&busy)active[index]<={stage_q[7:0],stage_q[15:8],stage_q[23:16]};
 always @(posedge render_clk)pixel_rgb<=active[pixel_addr];
 // Observe the exact committed palette entry, not the trigger or staging write.
 always @(posedge clk)begin
  if(reset)flash_pen_white<=0;
  else if(busy&&index==11'h20f)flash_pen_white<=stage_q[23:0]==24'hffffff;
 end
 always @(posedge clk)begin
 if(start)begin if(cpu_live)cpu_hold<=stage_q;cpu_live<=0;end
 else if(read_cpu)cpu_live<=1;
 if(reset)begin busy<=0;index<=0;end
 else if(busy)begin if(index==2047)busy<=0;else index<=index+1'b1;end
 else if(dma_start)begin busy<=1;index<=0;end
 end
endmodule
