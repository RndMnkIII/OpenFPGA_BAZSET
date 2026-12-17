// One DECO16 plane, 320-pixel line fetch as up to 8-pixel spans.
// Synchronous tile/rowscroll BRAM read; external one-outstanding ROM port.
// Span consumers must accept before advance. Control regs latched per line.
// This is a functional fetch candidate, not a complete beam scheduler.
module deco32_tile_line_short(
 input wire clk,reset,start,input wire [1:0] plane,input wire [9:0] line_y,
 input wire [15:0] scroll_x,scroll_y,input wire [7:0] ctrl0,ctrl1,bank,
 output wire busy,output reg done,
 output wire [10:0] row_render_addr,tile_render_addr,
 input wire [15:0] row_render_data,tile_render_data,
 output wire rom_req,output wire [1:0] rom_region,output wire [21:0] rom_addr,
 input wire rom_done,input wire [63:0] rom_data,
 output wire span_valid,input wire span_ready,
 output wire [8:0] span_x,output wire [3:0] span_count,
 output wire [63:0] span_pens,output wire [10:0] span_palette
);
 localparam IDLE=0,ROW_ADDR=1,ROW_GET=2,COL_ADDR=3,COL_GET=4,TILE_ADDR=5,TILE_GET=6,ROM=7,EMIT=8;
 reg [3:0] state;
 reg [1:0] p_q;
 reg [8:0] x_q;
 // sx_q is scroll + current screen x, accumulated modulo 1024.
 reg [9:0] y_q,sx_q;
 reg [8:0] col_q;
 reg [15:0] tile_q,pairs[0:3];
 reg [7:0] c0_q,c1_q,bank_q;
 wire [10:0] ra,ca,ta,palette_base;
 wire [3:0] px,py;
 wire enabled,flip_x,flip_y;
 wire [1:0] gfx_mode;
 wire [15:0] code;
 wire [21:0] a0,a1,a2,a3;
 wire [63:0] pens;
 deco32_tile_coordinates coords(.x(10'b0),.y(y_q),.scroll_x({6'b0,sx_q}),.scroll_y(16'b0),.row_data(16'b0),.col_data({7'b0,col_q}),
 .ctrl0(c0_q),.ctrl1(c1_q),.row_addr(ra),.col_addr(ca),.tile_addr(ta),.px(px),.py(py),.enabled(enabled));
 deco32_tile_attributes attr(.plane(p_q),.tile(tile_q),.ctrl1(c1_q),.bank(bank_q),.gfx_mode(gfx_mode),.code(code),.flip_x(flip_x),.flip_y(flip_y),.palette_base(palette_base));
 deco32_tile_row dec(.mode(gfx_mode),.code(code),.y(py),.half(px[3]),.flip_x(flip_x),.flip_y(flip_y),
 .addr0(a0),.addr1(a1),.addr2(a2),.addr3(a3),.pair0(pairs[0]),.pair1(pairs[1]),.pair2(pairs[2]),.pair3(pairs[3]),.pens(pens));
 assign busy=state!=IDLE;assign row_render_addr=state==ROW_ADDR||state==ROW_GET?ra:ca;
 assign tile_render_addr=ta;
 assign rom_req=state==ROM;assign rom_region=gfx_mode;
 assign rom_addr=a0<<(gfx_mode==2?2:1);
 assign span_valid=state==EMIT;assign span_x=x_q[8:0];
 wire [3:0] group_remaining=enabled?4'd8-{1'b0,px[2:0]}:4'd8;
 // Only the last 8-pixel screen group can be clipped.
 wire [3:0] tail_remaining=4'd8-{1'b0,x_q[2:0]};
 assign span_count=(x_q[8:3]==6'd39 && tail_remaining<group_remaining)?tail_remaining:group_remaining;
 wire [8:0] next_x=x_q+span_count;
 assign span_pens=enabled?pens>>(8*px[2:0]):64'b0;assign span_palette=enabled?palette_base:11'b0;
 always @(posedge clk)begin
 done<=0;
 if(reset)begin state<=IDLE;p_q<=0;x_q<=0;y_q<=0;sx_q<=0;col_q<=0;tile_q<=0;c0_q<=0;c1_q<=0;bank_q<=0;for(integer i=0;i<4;i=i+1)pairs[i]<=0;end
 else case(state)
 IDLE:if(start)begin
  p_q<=plane;y_q<=line_y+scroll_y[9:0];x_q<=0;sx_q<=scroll_x[9:0];c0_q<=ctrl0;c1_q<=ctrl1;bank_q<=bank;
  col_q<=0;state<=!ctrl0[7]?EMIT:ctrl1[6]?ROW_ADDR:ctrl1[5]?COL_ADDR:TILE_ADDR;
 end
 ROW_ADDR:state<=ROW_GET;
 ROW_GET:begin sx_q<=sx_q+row_render_data[9:0];state<=c1_q[5]?COL_ADDR:TILE_ADDR;end
 COL_ADDR:state<=COL_GET;
 COL_GET:begin col_q<=c1_q[5]?row_render_data[8:0]:9'b0;state<=TILE_ADDR;end
 TILE_ADDR:state<=TILE_GET;
 TILE_GET:begin tile_q<=tile_render_data;state<=ROM;end
 ROM:if(rom_done)begin
  for(integer i=0;i<4;i=i+1)pairs[i]<=rom_data[i*16+:16];
  state<=EMIT;
 end
 EMIT:if(span_ready)begin
  if(next_x==9'd320)begin state<=IDLE;done<=1;end
  else begin x_q<=next_x;sx_q<=sx_q+{6'b0,span_count};state<=enabled?(c1_q[5]?COL_ADDR:TILE_ADDR):EMIT;end
 end
 default:state<=IDLE;
 endcase
 end
endmodule
