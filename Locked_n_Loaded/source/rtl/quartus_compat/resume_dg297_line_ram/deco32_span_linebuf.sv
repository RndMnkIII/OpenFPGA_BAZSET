// Two 320-pixel banks, eight independently writable lanes per bank.
// One span of 1..8 consecutive pixels per clock, arbitrary starting x.
// Only committed banks are read; ownership is managed by the line scheduler.
module deco32_span_linebuf #(parameter USE_MLAB=0) (
 input wire clk,
 input wire wr,wr_bank,input wire [8:0] wr_x,input wire [3:0] wr_count,
 input wire [63:0] wr_pens,input wire [10:0] wr_palette,
 input wire rd_bank,input wire [8:0] rd_x,
 output reg [11:0] rd_pixel
);
 wire [11:0] lane_read[0:7];
 reg [2:0] rd_lane;
 always @(posedge clk)rd_lane<=rd_x[2:0];
 always @* rd_pixel=lane_read[rd_lane];
 // Rotate the whole eight-pixel word once, instead of eight independent
 // indexed-byte selectors. Shared row arithmetic preserves 9-bit wrap.
 wire [63:0] rot1=wr_x[0]?{wr_pens[55:0],wr_pens[63:56]}:wr_pens;
 wire [63:0] rot2=wr_x[1]?{rot1[47:0],rot1[63:48]}:rot1;
 wire [63:0] rotated=wr_x[2]?{rot2[31:0],rot2[63:32]}:rot2;
 wire [5:0] group0=wr_x[8:3],group1=group0+6'd1;
 wire [6:0] wa0={1'b0,group0}+(wr_bank?7'd40:7'd0);
 wire [6:0] wa1={1'b0,group1}+(wr_bank?7'd40:7'd0);
 wire [6:0] ra={1'b0,rd_x[8:3]}+(rd_bank?7'd40:7'd0);
 genvar b;
 generate
 for(b=0;b<8;b=b+1)begin:lanes
  localparam [2:0] B=b;
  wire [11:0] q;
  wire [2:0] offset=B-wr_x[2:0];
  wire cross_group=B<wr_x[2:0];
  wire [5:0] group_x=cross_group?group1:group0;
  wire [6:0] wa=cross_group?wa1:wa0;
  wire [7:0] pen=rotated[b*8+:8];
  wire [10:0] index=wr_palette+{3'b0,pen};
  if(USE_MLAB)begin:distributed
   dg547_span_lane mem(.clk(clk),
    .we(wr&&{1'b0,offset}<wr_count&&group_x<40),.wa(wa),.ra(ra),.wd(pen?{1'b1,index}:12'b0),.q(q));
  end else begin:blockram
   dg297_line_ram #(.AW(7),.DW(12),.DEPTH(128)) mem(.clk(clk),
    .we(wr&&{1'b0,offset}<wr_count&&group_x<40),.wa(wa),.ra(ra),.wd(pen?{1'b1,index}:12'b0),.q(q));
  end
  assign lane_read[b]=q;
 end
 endgenerate
endmodule

module dg547_span_lane(input wire clk,we,input wire [6:0] wa,ra,input wire [11:0] wd,output reg [11:0] q);
 (* ramstyle="MLAB" *) reg [11:0] mem[0:127];
 initial begin for(integer i=0;i<128;i=i+1)mem[i]=0;q=0;end
 always @(posedge clk)begin
  if(we)mem[wa]<=wd;
  q<=mem[ra];
 end
endmodule
