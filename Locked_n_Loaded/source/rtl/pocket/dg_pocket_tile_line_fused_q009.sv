// Q009 isolated candidate: fused span alignment; original files unchanged.
// One DECO16 plane, 320-pixel line fetch as up to 8-pixel spans.
// Synchronous tile/rowscroll BRAM read; external one-outstanding ROM port.
// Span consumers must accept before advance. Control regs latched per line.
// This is a functional fetch candidate, not a complete beam scheduler.
module dg_pocket_tile_line_fused_q009 #(parameter [1:0] PLANE=0, parameter bit LOCAL_BLANK_BYPASS=0,parameter bit CANCEL_UNADMITTED=0)(
 input wire clk,reset,start,abort_line,input wire [9:0] line_y,
 input wire [15:0] scroll_x,scroll_y,input wire [7:0] ctrl0,ctrl1,bank,
 output wire busy,output reg done,
 output wire [10:0] row_render_addr,tile_render_addr,
 input wire [15:0] row_render_data,tile_render_data,
 output wire rom_req,output wire [1:0] rom_region,output wire [21:0] rom_addr,
 input wire rom_done,input wire [63:0] rom_data,
 output wire span_valid,input wire span_ready,
 output wire [8:0] span_x,output wire [3:0] span_count,
 output wire [63:0] span_pens,output wire [10:0] span_palette,output wire [2:0] span_rotation,
 input wire cancel_pending,rom_admitted
);
 localparam IDLE=0,ROW_ADDR=1,ROW_GET=2,COL_ADDR=3,COL_GET=4,TILE_ADDR=5,TILE_GET=6,ROM=7,EMIT=8;
 reg [3:0] state;
 reg [8:0] x_q;
 // rotate = (screen_x - source_x) mod8; both advance equally.
 // Latch at line start, add rowscroll correction only at ROW_GET.
 reg [2:0] rot_q;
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
 deco32_tile_coordinates #(.HALF_WIDTH(PLANE[1])) coords(.x(10'b0),.y(y_q),.scroll_x({6'b0,sx_q}),.scroll_y(16'b0),.row_data(16'b0),.col_data({7'b0,col_q}),
 .ctrl0(c0_q),.ctrl1(c1_q),.row_addr(ra),.col_addr(ca),.tile_addr(ta),.px(px),.py(py),.enabled(enabled));
 deco32_tile_attributes #(.LOCKLOAD_US(1)) attr(.plane(PLANE),.tile(tile_q),.ctrl1(c1_q),.bank(bank_q),.gfx_mode(gfx_mode),.code(code),.flip_x(flip_x),.flip_y(flip_y),.palette_base(palette_base));
 deco32_tile_row dec(.mode(gfx_mode),.code(code),.y(py),.half(px[3]),.flip_x(flip_x),.flip_y(flip_y),
 .addr0(a0),.addr1(a1),.addr2(a2),.addr3(a3),.pair0(pairs[0]),.pair1(pairs[1]),.pair2(pairs[2]),.pair3(pairs[3]),.pens(pens));
 assign busy=state!=IDLE;
 // During EMIT the rowscroll port has no consumer. An enabled nonterminal
 // span advances to the next 8-pixel group whatever its initial offset.
 // Present that next column address on the accepted EMIT edge; the
 // synchronous row RAM then has matching data in COL_GET. Terminal and
 // stalled EMIT reads are harmless, and no ROM transaction is speculated.
 // Both column and tile lookahead advance to the next source 8-pixel
 // group on the existing accepted nonterminal EMIT edge. The terminal
 // comparison below ensures clipped tails cannot qualify tile prefetch.
 wire [6:0] next_span_group=sx_q[9:3]+7'd1;
 wire [5:0] next_col_group=(PLANE[1]&&c1_q[7])?{1'b0,next_span_group[4:0]}:next_span_group[5:0];
 wire [5:0] next_col_offset=next_col_group>>c0_q[2:0];
 wire [10:0] next_col_addr={5'b01000,next_col_offset};
 assign row_render_addr=state==ROW_ADDR||state==ROW_GET?ra:
                        state==EMIT&&c1_q[5]?next_col_addr:ca;
 // For an accepted span with column-scroll disabled, the next tile
 // row is unchanged. Present the next column before EMIT clocks, so
 // synchronous tile RAM supplies it directly in TILE_GET.
 wire [2:0] effective_px=enabled?px[2:0]:3'b000;
 wire terminal_span=(x_q[8:3]==6'd39)&&x_q[2:0]>=effective_px;
 wire prefetch_tile=!reset&&!abort_line&&state==EMIT&&span_ready&&enabled&&!c1_q[5]&&!terminal_span;
 // Source group advances by one regardless of the initial sub-group offset.
 // Keep the normal sx_next adder for sequential state/rowscroll, but take
 // prefetch address directly from the short group increment.
 wire [10:0] prefetched_tile_addr=PLANE[1]?(c1_q[7]?{1'b0,ta[9:5],next_span_group[4:0]}:{1'b0,ta[9:5],next_span_group[5:1]}):(c1_q[7]?{ta[10:6],next_span_group[5:0]}:{next_span_group[6],ta[9:5],next_span_group[5:1]});
 assign tile_render_addr=prefetch_tile?prefetched_tile_addr:ta;
 // Region 3 is the upper 4 MiB page of the 8bpp tile ROM.
 // The 22-bit packed byte address intentionally drops code[14] here;
 // region bits maintain separate cache tags and backing storage.
 assign rom_region=(gfx_mode==2&&code[14])?2'd3:gfx_mode;
 assign rom_addr=a0<<(gfx_mode==2?2:1);
 // Production opt-in uses exactly the authenticated packed-ROM zero ranges
 // from deco32_tile_burst_cache_split. Immutable data needs no shared port.
 // The authenticated zero range is invariant with packed row, half
 // and flip bits. Decode the same predicate directly on the held raw tile
 // and bank, before the modulo-9 code mapper and shifted row address.
 // The 4bpp 16x16 code is 4096 exactly when raw_group %9 == 4
 // and its low 10 bits are zero. Groups 4,13,22,31,40,49,58 map there.
 wire [5:0] raw_group={bank_q[7:4],tile_q[11:10]};
 wire blank_group4=raw_group==6'd4||raw_group==6'd13||raw_group==6'd22||
                  raw_group==6'd31||raw_group==6'd40||raw_group==6'd49||raw_group==6'd58;
 wire small_blank=tile_q[11:2]==0||tile_q[11:0]==12'd32;
 wire large_blank=PLANE[1]?((tile_q[11:0]==0)&&(PLANE[0]||!bank_q[5])):
                            ((tile_q[9:0]==0)&&blank_group4);
 wire local_blank=LOCAL_BLANK_BYPASS&&(c1_q[7]?small_blank:large_blank);
 // Blank decision is held on the original ROM completion edge; isolate
 // the EMIT pixel-data path from address/decode logic.
 reg local_blank_emit;
 wire cancel_unowned=CANCEL_UNADMITTED&&cancel_pending&&!rom_admitted;
 assign rom_req=state==ROM&&!local_blank&&!cancel_unowned;
 assign span_valid=state==EMIT;assign span_x=x_q[8:0];
 // Compare offsets first, then one 8-offset subtract instead of two.
 // Equality chooses the same span length. Reuse the small comparison as
 // the terminal guard; no need to wait for the full next_x addition.
 wire [2:0] span_offset=terminal_span?x_q[2:0]:effective_px;
 assign span_count=4'd8-{1'b0,span_offset};
 // ROW_GET and EMIT never coincide; a single 10-bit modular adder.
 wire [9:0] sx_increment=(state==ROW_GET)?row_render_data[9:0]:{6'b0,span_count};
 wire [9:0] sx_next=sx_q+sx_increment;
 wire [8:0] next_x=x_q+span_count;
 assign span_pens=enabled&&!local_blank_emit?pens:64'b0;assign span_palette=enabled?palette_base:11'b0;
 assign span_rotation=rot_q;
 `ifdef SIMULATION
 always @(posedge clk) if(!reset&&span_valid&&enabled)begin
  if(rot_q!==(x_q[2:0]-px[2:0]))$fatal(1,"Q009 rotation invariant");
  if(span_count>4'd8-{1'b0,px[2:0]})$fatal(1,"Q009 source span wraps");
 end
 `endif
 always @(posedge clk)begin
 done<=0;
 if(reset)begin state<=IDLE;x_q<=0;rot_q<=0;y_q<=0;sx_q<=0;col_q<=0;tile_q<=0;local_blank_emit<=0;c0_q<=0;c1_q<=0;bank_q<=0;for(integer i=0;i<4;i=i+1)pairs[i]<=0;end
 else if(abort_line&&state!=IDLE&&(state!=ROM||rom_done||local_blank||cancel_unowned))begin state<=IDLE;done<=1;end
 else case(state)
 IDLE:if(start)begin
  y_q<=line_y+scroll_y[9:0];x_q<=0;rot_q<=3'd0-scroll_x[2:0];sx_q<=scroll_x[9:0];c0_q<=ctrl0;c1_q<=ctrl1;bank_q<=bank;
  col_q<=0;state<=!ctrl0[7]?EMIT:ctrl1[6]?ROW_ADDR:ctrl1[5]?COL_ADDR:TILE_ADDR;
 end
 ROW_ADDR:state<=ROW_GET;
 ROW_GET:begin sx_q<=sx_next;rot_q<=rot_q-row_render_data[2:0];state<=c1_q[5]?COL_ADDR:TILE_ADDR;end
 COL_ADDR:state<=COL_GET;
 COL_GET:begin
  // Tile BRAM samples ta on every edge, including COL_GET.
  // If the fresh column-scroll word leaves col_q unchanged, that
  // already-sampled tile address is exactly the required one. Otherwise
  // retain TILE_ADDR and its normal synchronous address phase.
  col_q<=c1_q[5]?row_render_data[8:0]:9'b0;
  state<=(c1_q[5]&&row_render_data[8:0]==col_q)?TILE_GET:TILE_ADDR;
 end
 TILE_ADDR:state<=TILE_GET;
 TILE_GET:begin tile_q<=tile_render_data;state<=ROM;end
 ROM:if(local_blank||rom_done)begin
  local_blank_emit<=local_blank;
  // Keep the ordinary ROM->EMIT timing; stale pairs are masked at output.
  if(!local_blank)for(integer i=0;i<4;i=i+1)pairs[i]<=rom_data[i*16+:16];
  state<=EMIT;
 end
 EMIT:if(span_ready)begin
  if(terminal_span)begin state<=IDLE;done<=1;end
  else begin x_q<=next_x;sx_q<=sx_next;state<=enabled?(c1_q[5]?COL_GET:TILE_GET):EMIT;end
 end
 default:state<=IDLE;
 endcase
 end
endmodule
