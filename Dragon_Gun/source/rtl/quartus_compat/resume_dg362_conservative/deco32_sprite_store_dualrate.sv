// Byte-banked synchronous live RAM, pipelined one-cycle DMA per word after prefetch.
// Single read/write address on CPU side, read old data on simultaneous write.
module deco32_sprite_store_dualrate(
 input wire clk,render_clk,reset,cpu_rd,cpu_wr,dma_start,
 input wire [10:0] cpu_addr,render_addr,
 input wire [31:0] cpu_wdata,input wire [3:0] cpu_mask,
 output wire [31:0] cpu_rdata,output reg [31:0] render_data,
 output reg busy,output wire cpu_ready
);
 reg [10:0] index;

 reg cpu_live=0;
 reg [31:0] cpu_hold;
 wire start=!reset&&!busy&&dma_start;
 wire read_cpu=!reset&&!busy&&!dma_start&&cpu_rd;
 wire write_cpu=!reset&&!busy&&!dma_start&&cpu_wr;
 wire read_dma=start||(!reset&&busy&&index!=2047);
 wire copy_dma=!reset&&busy;
 wire [10:0] wr_addr=busy?index:cpu_addr;
 wire [10:0] rd_addr=start?11'd0:busy?index+11'd1:cpu_addr;
 wire [31:0] q;
 assign cpu_ready=!busy&&!dma_start;
 assign cpu_rdata=cpu_live ? q : cpu_hold;
 genvar i;
 generate for(i=0;i<4;i=i+1)begin:lanes
 (* ramstyle="M10K" *) reg [7:0] mem[0:2047],rd;
 always @(posedge clk)begin
  if(copy_dma||(write_cpu&&cpu_mask[i]))mem[wr_addr]<=copy_dma ? 8'b0 : cpu_wdata[i*8+:8];
  if(read_cpu||read_dma)rd<=mem[rd_addr];
 end
 assign q[i*8+:8]=rd;
 end endgenerate
 (* ramstyle="M10K" *) reg [31:0] buffered[0:2047];
 always @(posedge clk)if(copy_dma)buffered[index]<=q;
 always @(posedge render_clk)render_data<=buffered[render_addr];
 always @(posedge clk)begin
  if(start)begin if(cpu_live)cpu_hold<=q;cpu_live<=0;end
  else if(read_cpu)cpu_live<=1;
  if(reset)begin busy<=0;index<=0;end
  else if(busy)begin
   if(index==2047)busy<=0;else index<=index+1'b1;
  end else if(dma_start)begin busy<=1;index<=0;end
 end
endmodule
