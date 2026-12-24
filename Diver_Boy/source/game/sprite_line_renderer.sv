// C194: elastic eight-line FIFO. Lines are built up to MAX_LEAD ahead inside one
// frame, so spare time from light lines pays for heavy ones. The first line still
// starts one raster line early, as before. A late line repeats the previous good
// line instead of blanking, and never writes persistent history.
// Candidate scan-ahead sprite compositor. Renders into the non-display line bank,
// retaining descriptor order, and never exposes an incompletely rendered line.
// One synchronous scan request per cycle for misses; four words maximum per
// intersecting tile row. No game image content or full-frame bitmap is embedded.
// Generic indexed history preload and valid-completed-line commit. Candidate D009.
module sprite_line_renderer #(
 parameter [8:0] FRAME_LAST_Y=9'd255,
 parameter [8:0] ACTIVE_Y_FIRST=9'd16,
 parameter [8:0] ACTIVE_Y_LAST=9'd255,
 parameter [8:0] CLIP_LEFT=9'd4,
 parameter [8:0] CLIP_RIGHT=9'd321,
 parameter [8:0] MAX_LEAD=9'd7
)(
 input wire clk,reset,
 input wire line_start,
 input wire [8:0] display_x,display_y,
 input wire frame_odd,
 output reg pixel_valid,
 output wire [9:0] pixel_palette_addr,
 output reg underflow,
 output reg underflow_pulse,
 output wire render_busy,
 output reg display_line_valid,
 output wire scan_valid,
 input wire scan_ready,
 output wire [9:0] scan_desc,
 input wire scan_reply,
 input wire [15:0] scan_x,scan_attr,scan_tile,scan_y,
 output wire mem_valid,
 output wire [20:0] mem_word_addr,
 input wire mem_ready,mem_reply,
 input wire [63:0] mem_rdata,
 input wire history_reset,
 output wire history_initialized,output wire diag_visible_sprite
);
 localparam IDLE=3'd0,CLEAR=3'd1,SCAN=3'd2,ROW_CMD=3'd3,ROW_WAIT=3'd4;
 reg [2:0] state;
 reg [8:0] build_y,history_read_x;
 // Last issued X is also the one-cycle history return X. When idle or
 // starting a line initialize to CLIP_LEFT-1 (9-bit wrap is intentional).
 localparam [8:0] HISTORY_BEFORE_LEFT=CLIP_LEFT-9'd1;
 wire [8:0] history_next_x=history_read_x+9'd1;
 reg load_issued_all;
 localparam integer HIST_W=int'(CLIP_RIGHT)-int'(CLIP_LEFT)+1;
 localparam integer HIST_H=int'(ACTIVE_Y_LAST)-int'(ACTIVE_Y_FIRST)+1;
 localparam integer HIST_AW=$clog2(HIST_W*HIST_H);
 wire history_read_req=!reset&&history_initialized&&state==CLEAR&&!abort_line&&!load_issued_all;
 wire history_read_valid;
 wire [9:0] history_read_index;
 // Avoid DSP inference for constant 318-wide line stride. Generic constant
 // widths use unrolled shift-add; arithmetic truncated to exact address width.
 function automatic [HIST_AW-1:0] history_addr(input [8:0] x,y,input advance);
  reg [HIST_AW-1:0] yy,xx,acc;
  begin
   yy=HIST_AW'(y);xx=HIST_AW'(x);
   if(HIST_W==318)acc=(yy<<8)+(yy<<6)-(yy<<1);
   else begin
    acc=0;
    for(integer k=0;k<10;k=k+1)if(((HIST_W>>k)&1)!=0)acc=acc+(yy<<k);
   end
   // For nonzero CLIP_LEFT, the next requested X cannot wrap. Fold
   // the +1 advance into the constant bias rather than cascade a second adder.
   if(advance)history_addr=acc+xx-HIST_AW'(int'(ACTIVE_Y_FIRST)*HIST_W+int'(CLIP_LEFT)-1);
   else history_addr=acc+xx-HIST_AW'(int'(ACTIVE_Y_FIRST)*HIST_W+int'(CLIP_LEFT));
  end
 endfunction
 wire [HIST_AW-1:0] history_read_addr;
 generate
  if(CLIP_LEFT==0)begin: wrapped_origin
   // For the first request 511+1 wraps to zero in 9 bits.
   assign history_read_addr=history_addr(history_next_x,build_y,1'b0);
  end else begin: biased_origin
   assign history_read_addr=history_addr(history_read_x,build_y,1'b1);
  end
 endgenerate
 reg [HIST_AW-1:0] history_write_addr;
 d009_indexed_history #(.WIDTH(HIST_W),.HEIGHT(HIST_H)) persistent_history(
  .clk(clk),.reset(history_reset),.initialized(history_initialized),
  .read_req(history_read_req),.read_addr(history_read_addr),.read_valid(history_read_valid),.read_index(history_read_index),
  .write_req(pixel_valid&&!repeat_line&&!reset),.write_addr(history_write_addr),.write_index(pixel_palette_addr));

 reg build_odd,primed,have_good,repeat_line;
 reg [2:0] display_bank;
 wire [2:0] build_bank=build_y[2:0];
 // Completed-line tags; bank number supplies the low three line bits.
 reg [7:0] bank_ok;
 reg [5:0] bank_tag[0:7];
 reg stale;
 reg [10:0] issued;
 wire [20:0] cmd_base;
 wire [3:0] cmd_first,cmd_last;
 wire [8:0] cmd_x;
 wire [5:0] cmd_group;
 wire cmd_opaque,cmd_zero;
 wire [8:0] next_y=(display_y==FRAME_LAST_Y)?9'd0:display_y+1'b1;
 wire display_active=(display_y>=ACTIVE_Y_FIRST)&&(display_y<=ACTIVE_Y_LAST);
 wire match=bank_ok[display_y[2:0]]&&bank_tag[display_y[2:0]]==display_y[8:3];
 // Builder missed the line now starting (or is out of step after reset).
 wire abort_line=line_start&&display_active&&!match;
 wire [8:0] lead=build_y-display_y;
 wire can_start=history_initialized&&!line_start&&(build_y>display_y)&&(lead<=MAX_LEAD)&&
                (build_y!=ACTIVE_Y_FIRST||lead==9'd1)&&!(display_line_valid&&build_bank==display_bank);
 wire hit,opaque,row_zero;
 wire [3:0] first_col,last_col;
 wire [8:0] first_x;
 wire [5:0] palette_group;
 wire [20:0] row_addr;
 wire cmd_ready,row_done,row_pixel_valid;
 wire [8:0] row_pixel_x;
 wire [9:0] row_pixel_palette;
 // Two 512x10 line banks. A synchronous read's palette index is valid one
 // system-clock after sampling display coordinates; display side must align RGB.
 wire line_read_en=!reset&&display_line_valid&&display_active&&(display_x>=CLIP_LEFT)&&(display_x<=CLIP_RIGHT);
 wire line_load=(state==CLEAR)&&history_read_valid;
 wire line_overlay=(state==ROW_WAIT)&&row_pixel_valid&&!stale;
 wire line_write_en=!reset&&!abort_line&&(line_load||line_overlay);
 wire [8:0] source_x=CLIP_LEFT+CLIP_RIGHT-display_x;
 wire [11:0] line_read_addr={display_bank,source_x};
 wire [11:0] line_write_addr={build_bank,(line_load?history_read_x:row_pixel_x)};
 wire [9:0] line_write_data=line_load?history_read_index:row_pixel_palette;
 wire [9:0] line_read_data;
 sprite_line_ram_sync line_mem(.clk(clk),.read_en(line_read_en),.write_en(line_write_en),
  .read_addr(line_read_addr),.write_addr(line_write_addr),.write_data(line_write_data),.read_data(line_read_data));
 assign pixel_palette_addr=pixel_valid?line_read_data:10'd0;
 assign render_busy=state!=IDLE;
 assign scan_desc=issued[9:0];
 // Two decoded-command entries preserve descriptor order while scan misses
 // overlap the active row. Reserve one free entry for the next synchronous
 // descriptor response. No assumptions about graphics-memory reply latency.
 // A synchronous descriptor producer returns accepted requests exactly one
 // cycle later, with at most one outstanding. The row-fetch accepts ROW_CMD
 // immediately because SCAN is only entered after it is idle. Logically pop
 // in SCAN as before; physically retain the head for the one ROW_CMD cycle.
 reg [45:0] q0,q1;
 assign {cmd_base,cmd_first,cmd_last,cmd_x,cmd_group,cmd_opaque,cmd_zero}=q0;
 reg [1:0] q_count;
 wire scan_phase=(state==SCAN||state==ROW_CMD||state==ROW_WAIT)&&!stale&&!abort_line;
 wire q_push=scan_phase&&scan_reply&&hit;
 assign diag_visible_sprite=q_push&&!reset&&!abort_line;
 wire q_pop=scan_phase&&state==SCAN&&q_count!=0;
 wire [2:0] q_after={1'b0,q_count}+{2'b0,q_push}-{2'b0,q_pop};
 wire [45:0] q_in={row_addr,first_col,last_col,first_x,palette_group,opaque,row_zero};
 assign scan_valid=scan_phase&&(issued<11'd1024)&&(q_after<3'd2);
 always @(posedge clk) begin
  if(reset||abort_line)begin q_count<=0;q0<=0;q1<=0;end
  else begin
   q_count<=q_after[1:0];
   if(state==ROW_CMD)begin
    // q_count is the logical count excluding the held head; at most one.
    if(q_count!=0)begin
     q0<=q1;
     if(q_push)q1<=q_in;
    end else if(q_push)q0<=q_in;
   end else if(q_pop)begin
    // A simultaneous response with q_count==2 is impossible: the previous
    // cycle's two occupied/reserved slots inhibited scan_valid.
    if(q_push)q1<=q_in;
   end else if(q_push)begin
    if(q_count==0)q0<=q_in;else q1<=q_in;
   end
  end
 end

 sprite_descriptor_decode decode(.desc_x(scan_x),.desc_attr(scan_attr),.desc_tile(scan_tile),.desc_y(scan_y),
  .frame_odd(build_odd),.scan_y(build_y),.clip_left(CLIP_LEFT),.clip_right(CLIP_RIGHT),
  .hit(hit),.row_index(),.first_col(first_col),.last_col(last_col),.first_x(first_x),
  .palette_group(palette_group),.opaque(opaque),.row_zero(row_zero),.row_word_addr(row_addr));
 sprite_tile_row_fetch_cached row_fetch(.clk(clk),.reset(reset),
  .cmd_valid((state==ROW_CMD)&&!abort_line),.cmd_ready(cmd_ready),
  .cmd_row_word_addr(cmd_base),.cmd_first_col(cmd_first),.cmd_last_col(cmd_last),
  .cmd_first_x(cmd_x),.cmd_palette_group(cmd_group),.cmd_opaque(cmd_opaque),.cmd_zero(cmd_zero),
  .mem_valid(mem_valid),.mem_word_addr(mem_word_addr),.mem_ready(mem_ready),
  .mem_reply(mem_reply),.mem_rdata(mem_rdata),.pixel_valid(row_pixel_valid),
  .pixel_ready(1'b1),.pixel_x(row_pixel_x),.pixel_palette_addr(row_pixel_palette),.done(row_done));
 always @(posedge clk)begin
  if(reset)begin pixel_valid<=0;history_write_addr<=0;end
  else begin
   pixel_valid<=line_read_en;
   if(line_read_en)history_write_addr<=history_addr(source_x,display_y,1'b0);
  end
 end
 always @(posedge clk)begin
  if(reset)begin
   history_read_x<=HISTORY_BEFORE_LEFT;load_issued_all<=0;state<=IDLE;build_y<=ACTIVE_Y_FIRST;build_odd<=0;display_bank<=0;
   bank_ok<=0;have_good<=0;repeat_line<=0;stale<=0;issued<=0;
   display_line_valid<=0;underflow<=0;underflow_pulse<=0;primed<=0;
  end else begin
   underflow_pulse<=0;
   if(line_start)begin
    primed<=1;
    display_line_valid<=display_active&&(match||have_good);
    repeat_line<=!match;
    if(display_active&&match)begin display_bank<=display_y[2:0];have_good<=1;end
    // Raster remains live during boot while renderer is held reset.
    // First post-reset line has no preceding render opportunity.
    if(primed&&display_active&&!match)begin underflow<=1;underflow_pulse<=1;end
   end
   if(abort_line)begin
    // Never cancel an accepted external request: drain at most the active row,
    // then resume for the next upcoming line. Old line writes are suppressed.
    build_y<=(next_y>=ACTIVE_Y_FIRST&&next_y<=ACTIVE_Y_LAST)?next_y:ACTIVE_Y_FIRST;
    if(state==ROW_WAIT&&!row_done)stale<=1;
    else begin stale<=0;state<=IDLE;end
   end else begin
    if(scan_valid&&scan_ready)issued<=issued+1'b1;
    case(state)
     IDLE:if(can_start)begin
      build_odd<=frame_odd;bank_ok[build_bank]<=0;
      history_read_x<=HISTORY_BEFORE_LEFT;load_issued_all<=0;issued<=0;state<=CLEAR;
     end
     CLEAR:begin
      if(history_read_req)begin
       history_read_x<=history_next_x;
       if(history_read_x==(CLIP_RIGHT-9'd1))load_issued_all<=1;
      end
      if(history_read_valid&&history_read_x==CLIP_RIGHT)state<=SCAN;
     end
     SCAN:begin
      if(q_pop)begin
       state<=ROW_CMD;
      end else if(issued==11'd1024&&q_count==0&&!scan_reply)begin
       bank_ok[build_bank]<=1;bank_tag[build_bank]<=build_y[8:3];
       build_y<=(build_y==ACTIVE_Y_LAST)?ACTIVE_Y_FIRST:build_y+1'b1;state<=IDLE;
      end
     end
     ROW_CMD:if(cmd_ready)state<=ROW_WAIT;
     ROW_WAIT:if(row_done)begin
      if(stale)begin
       stale<=0;state<=IDLE;
      end else state<=SCAN;
     end
     default:state<=IDLE;
    endcase
   end
  end
 end
endmodule
