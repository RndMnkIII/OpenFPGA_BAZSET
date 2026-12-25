// Compute 16 active-range bits at MASK_CHECK from synchronous range RAM.
// 125-bit compact descriptor: all retained sprites intersect the viewport.
// Preserve original drawing order, source steps, clipping and pen wiring.
module deco32_sprite_line_engine_mask4 #(parameter integer AW=13,parameter integer CAPACITY=5120)(
 input wire clk,reset,load_start,load_end,load_valid,
 input wire [204:0] load_data,output wire load_ready,
 output reg loaded,overflow,output reg [AW:0] count,
 input wire start,input wire [7:0] line_y,output reg busy,done,
 output wire rom_req,output wire [22:0] rom_addr,input wire rom_valid,input wire [63:0] rom_data,
 output wire pixel_valid,pixel_valid2,input wire pixel_ready,
 output wire [8:0] pixel_x,pixel_pen,pixel_pen2,output wire [7:0] pixel_y
);
 localparam IDLE=0,BUILD_READ=1,BUILD_WRITE=2,MASK_READ=3,MASK_CHECK=4,PIX_START=5,PIX_WAIT=6,STEP_READ=7;
 reg [2:0] state;
 reg loading;
 reg [AW-5:0] group_index;
 reg [7:0] y_q;
 wire [82:0] current;
 wire signed [15:0] load_x,load_y;wire [9:0] load_w,load_h;
 wire load_fx,load_fy;wire [15:0] load_tile,load_off,load_ctrl;
 wire [4:0] load_color;wire [9:0] load_cl,load_cr,load_ct,load_cb;
 wire [20:0] load_dx,load_dy;wire [7:0] load_top,load_bottom;
 assign {load_x,load_y,load_w,load_h,load_fx,load_fy,load_tile,load_off,load_ctrl,load_color,load_cl,load_cr,load_ct,load_cb,load_dx,load_dy,load_top,load_bottom}=load_data;
 wire [3:0] load_bank=load_ctrl[{load_tile[13:12],2'b00}+:4];
 wire [3:0] load_mapped=(load_bank[3:2]==2'b00||load_bank[3:2]==2'b11)?load_bank^4'hc:load_bank;
 wire [15:0] load_code={load_mapped,load_tile[11:0]}+load_off;
 wire [8:0] load_left=load_cl>319?9'd319:load_cl[8:0];
 wire [8:0] load_right=load_cr>319?9'd319:load_cr[8:0];
 wire [82:0] packed_desc={load_x[10:0],load_y[10:0],load_w,load_h,load_fx,load_fy,load_code,load_color,load_left,load_right};
 `ifdef SIMULATION
 always @(posedge clk)if(!reset&&load_valid&&load_ready)begin
  if($signed(load_x)!=$signed(load_x[10:0])||$signed(load_y)!=$signed(load_y[10:0])||load_cl>319||load_top<8||load_bottom>247||load_top>load_bottom||load_tile[15])$fatal(1,"invalid compact descriptor");
 end
 `endif

 reg [15:0] consumed;
 wire [15:0] mask_q=live_mask&~consumed;
 wire [15:0] range_q[0:15];
 wire [AW-5:0] last_group=(count-1'b1)>>4;
 wire first_group=state==IDLE&&start&&loaded&&!loading&&count!=0&&line_y>=8&&line_y<=247;
 wire advance_group=state==MASK_CHECK&&!found&&group_index!=0&&!(&occupied);
 wire [AW-5:0] range_read_group=first_group?last_group:
                        advance_group?(group_index-1'b1):group_index;



 // One group comparison shared by all 16 lanes; only the tail group
 // needs a four-bit lane comparison. Count includes the overflow bit.
 wire group_full={1'b0,group_index}<count[AW:4];
 wire group_partial={1'b0,group_index}==count[AW:4];
 reg [15:0] live_mask;
 reg [3:0] lane;
 reg found;
 genvar g;
 generate
 for(g=0;g<16;g=g+1)begin:ranges
  // Explicit Cyclone V M10K, same-clock registered read address.
  // Every lane is filled during descriptor loading, then read in parallel.
  // No read is consumed until MASK_CHECK after MASK_READ.
  dg297_line_ram #(.AW(AW-4),.DW(16),.DEPTH(1<<(AW-4))) range_ram(
   .clk(clk),.we(load_valid&&load_ready&&count<CAPACITY&&count[3:0]==g),
   .wa(count[AW-1:4]),.ra(range_read_group),.wd(load_data[15:0]),.q(range_q[g]));
 end
 endgenerate
 always @*begin
  for(integer i=0;i<16;i=i+1)
   live_mask[i]=(group_full||(group_partial&&(4'(i)<count[3:0])))&&y_q>=range_q[i][15:8]&&y_q<=range_q[i][7:0];
  lane=0;found=0;
  for(integer i=15;i>=0;i=i-1)if(!found&&mask_q[i])begin lane=i;found=1;end
 end
 reg [20:0] dx,dy;
 (* ramstyle="M10K" *) reg [17:0] steps[0:1023];
 reg [17:0] dx_low,dy_low;
 reg [2:0] dx_high,dy_high;
 function automatic [2:0] step_high(input [9:0] size);
 case(size)
 1:step_high=4;
 2:step_high=2;
 3,4:step_high=1;
 default:step_high=0;
 endcase
 endfunction
 initial $readmemh("rtl/quartus_compat/resume_dg362_conservative/deco32_sprite_step18.hex",steps);
 always @(posedge clk)if(state==STEP_READ)begin
 dx_low<=steps[w];dy_low<=steps[h];dx_high<=step_high(w);dy_high<=step_high(h);
 end
 always @*begin dx={dx_high,dx_low};dy={dy_high,dy_low};end
 wire [10:0] x11,y11;wire [9:0] w,h;wire fx,fy;wire [15:0] code;
 wire [4:0] color;wire [8:0] cl9,cr9;
 assign {x11,y11,w,h,fx,fy,code,color,cl9,cr9}=current;
 wire signed [15:0] x={{5{x11[10]}},x11},y={{5{y11[10]}},y11};
 // Existing pen decoder maps bank C to zero; offset is the exact
 // predecoded 16-bit code (including nibble select and wrap).
 wire [15:0] tile=0,off=code,ctrl=16'hcccc;
 wire [9:0] cl={1'b0,cl9},cr={1'b0,cr9},ct=10'd8,cb=10'd247;
 assign load_ready=loading&&!busy&&state==IDLE;
 reg [319:0] occupied;
 wire raw_valid,raw_valid2;
 wire [8:0] second_x=pixel_x+9'd1;
 // Adjacent pixels are always of opposite parity, including 511->0 wrap.
 // One 160-entry read selector per parity rather than two 320-entry selectors.
 wire [159:0] occ_even,occ_odd;
 genvar op;
 generate for(op=0;op<160;op=op+1)begin:occ_parity
  assign occ_even[op]=occupied[2*op];
  assign occ_odd[op]=occupied[2*op+1];
 end endgenerate
 wire [7:0] even_addr=pixel_x[0]?second_x[8:1]:pixel_x[8:1];
 wire even_bit=occ_even[even_addr],odd_bit=occ_odd[pixel_x[8:1]];
 wire covered_current=pixel_x<320&&(pixel_x[0]?odd_bit:even_bit);
 wire covered_next=second_x<320&&(pixel_x[0]?even_bit:odd_bit);
 assign pixel_valid=raw_valid&&pixel_x<320&&!covered_current;
 assign pixel_valid2=raw_valid2&&second_x<320&&!covered_next;
 // Decode low three bits once, then update only the matching eight-pixel group.
 wire [7:0] occ_mask0=8'b1<<pixel_x[2:0];
 wire [7:0] occ_mask1=8'b1<<second_x[2:0];
 genvar og;
 generate for(og=0;og<40;og=og+1)begin:occ_group
  wire [7:0] set_mask=({8{pixel_valid&&pixel_x[8:3]==og}}&occ_mask0)|
                       ({8{pixel_valid2&&second_x[8:3]==og}}&occ_mask1);
  always @(posedge clk)begin
   if(reset||(start&&state==IDLE))occupied[og*8+:8]<=0;
   else if(pixel_ready)occupied[og*8+:8]<=occupied[og*8+:8]|set_mask;
  end
 end endgenerate
 wire signed [16:0] lo=$signed(x)>$signed({7'b0,cl})?$signed(x):$signed({7'b0,cl});
 wire signed [16:0] xe=$signed(x)+$signed({7'b0,w})-17'sd1;
 wire signed [16:0] hi=xe<$signed({7'b0,cr})?xe:$signed({7'b0,cr});
 wire [8:0] left_bound=lo<0?9'd0:lo[8:0];
 wire [8:0] right_bound=hi>319?9'd319:hi[8:0];
 // Conservative group-based skip: every eight-pixel group touched by
 // this tile must be fully opaque. Partial groups never cause false skips.
 wire [7:0] low_mask=8'hff<<left_bound[2:0];
 wire [7:0] high_mask=8'hff>>(7-right_bound[2:0]);
 // Only the two edge groups require partial-byte comparisons.
 // Interior groups are either fully covered or not, independent of edge masks.
 wire [5:0] left_group=left_bound[8:3],right_group=right_bound[8:3];
 wire [7:0] left_occ=left_group<40?occupied[{left_group,3'b000}+:8]:8'hff;
 wire [7:0] right_occ=right_group<40?occupied[{right_group,3'b000}+:8]:8'hff;
 wire [7:0] edge_mask=low_mask&(left_group==right_group?high_mask:8'hff);
 wire left_ok=left_group>right_group||left_group>=40||((left_occ&edge_mask)==edge_mask);
 wire right_ok=left_group>=right_group||right_group>=40||((right_occ&high_mask)==high_mask);
 wire [39:0] interior_ok;
 genvar ig;
 generate for(ig=0;ig<40;ig=ig+1)begin:covered_interior
  assign interior_ok[ig]=ig<=left_group||ig>=right_group||(&occupied[ig*8+:8]);
 end endgenerate
 wire fully_covered=left_ok&&right_ok&&(&interior_ok);
 wire pix_done;
 deco32_sprite_line_pixels_pair pix(.clk(clk),.reset(reset),.start(state==PIX_START),
 .tile_x(x),.tile_y(y),.width(w),.height(h),.flip_x(fx),.flip_y(fy),.line_y(y_q),.dx_pre(dx),.dy_pre(dy),
 .tile(tile),.tile_offset(off),.sprite_ctrl(ctrl),.color(color),.clip_l(cl),.clip_r(cr),.clip_t(ct),.clip_b(cb),
 .busy(),.done(pix_done),.rom_req(rom_req),.rom_addr(rom_addr),.rom_valid(rom_valid),.rom_data(rom_data),
 .pixel_valid(raw_valid),.pixel_valid2(raw_valid2),.pixel_ready(pixel_ready),.covered_current(covered_current),.covered_next(covered_next),.pixel_x(pixel_x),.pixel_y(pixel_y),.pixel_pen(pixel_pen),.pixel_pen2(pixel_pen2));
 // Bank the descriptor store at 1024 words. Each bank has a synchronous
 // read, and only the selected read bank updates. No extra cycle.
 dg494_descriptor_store #(.AW(AW),.CAPACITY(CAPACITY),.DW(83)) descriptor_ram(
  .clk(clk),.we(!reset&&load_valid&&load_ready&&count<CAPACITY),
  .wa(count[AW-1:0]),.wd(packed_desc),
  .re(!reset&&state==MASK_CHECK&&found),.ra({group_index,lane}),.q(current));
 always @(posedge clk)begin
  done<=0;
  if(reset)begin state<=IDLE;loading<=0;loaded<=0;overflow<=0;count<=0;busy<=0;group_index<=0;y_q<=0;consumed<=16'hffff;end
  else begin
   if(load_start&&!busy&&state==IDLE)begin loading<=1;loaded<=0;overflow<=0;count<=0;end
   if(load_valid&&load_ready)begin
    if(count==CAPACITY)overflow<=1;
    else begin count<=count+1'b1;end
   end
   case(state)
    IDLE:if(load_end&&loading)begin
     loading<=0;
     if(!overflow)begin
      loaded<=1;
     end
    end else if(start&&loaded&&!loading)begin
     if(count==0||line_y<8||line_y>247)done<=1;
     else begin y_q<=line_y;group_index<=last_group;consumed<=0;busy<=1;state<=MASK_CHECK;end
    end
    MASK_READ:begin consumed<=0;state<=MASK_CHECK;end
    MASK_CHECK:if(&occupied)begin done<=1;busy<=0;state<=IDLE;end else if(found)begin
     consumed[lane]<=1;state<=STEP_READ;
    end else if(group_index==0)begin done<=1;busy<=0;state<=IDLE;end
    else begin group_index<=group_index-1'b1;consumed<=0;state<=MASK_CHECK;end
    STEP_READ:if(fully_covered)state<=MASK_CHECK;else state<=PIX_START;
    PIX_START:state<=PIX_WAIT;
    PIX_WAIT:if(pix_done)state<=MASK_CHECK;
    default:state<=IDLE;
   endcase
  end
 end
endmodule

module dg494_descriptor_store #(parameter integer AW=13,CAPACITY=5120,DW=83)(
 input wire clk,we,re,input wire [AW-1:0] wa,ra,input wire [DW-1:0] wd,output wire [DW-1:0] q);
 generate if(AW==13 && CAPACITY==5120 && DW==83)begin:packed83
  dg589_desc_slice #(.AW(13),.CAPACITY(5120),.DW(80),.BA(10)) main_bits(.clk(clk),.we(we),.re(re),.wa(wa),.ra(ra),.wd(wd[79:0]),.q(q[79:0]));
  dg589_desc_slice #(.AW(13),.CAPACITY(5120),.DW(3),.BA(11)) tail_bits(.clk(clk),.we(we),.re(re),.wa(wa),.ra(ra),.wd(wd[82:80]),.q(q[82:80]));
 end else begin:original
 localparam integer BA=AW<10?AW:10, DEPTH=1<<BA, BANKS=(CAPACITY+DEPTH-1)/DEPTH;
 localparam integer BW=BANKS<=1?1:$clog2(BANKS);
 wire [DW-1:0] bank_q[0:BANKS-1];
 reg [BW-1:0] read_bank;
 wire [AW-1:0] wb=wa>>BA,rb=ra>>BA;
 always @(posedge clk) if(re)read_bank<=rb[BW-1:0];
 genvar b;
 for(b=0;b<BANKS;b=b+1)begin:bank
  localparam integer WORDS=(CAPACITY-b*DEPTH)<DEPTH?(CAPACITY-b*DEPTH):DEPTH;
  (* ramstyle="M10K" *) reg [DW-1:0] mem[0:WORDS-1];
  reg [DW-1:0] data_q;
  always @(posedge clk)begin
   if(we&&wb==b)mem[wa[BA-1:0]]<=wd;
   if(re&&rb==b)data_q<=mem[ra[BA-1:0]];
  end
  assign bank_q[b]=data_q;
 end
 assign q=bank_q[read_bank];
end endgenerate
endmodule

module dg589_desc_slice #(parameter AW=13,CAPACITY=5120,DW=80,BA=10)(
 input wire clk,we,re,input wire [AW-1:0] wa,ra,input wire [DW-1:0] wd,output wire [DW-1:0] q);
 localparam DEPTH=1<<BA, NB=(CAPACITY+DEPTH-1)/DEPTH, BW=$clog2(NB);
 wire [AW-1:0] wb=wa>>BA,rb=ra>>BA;
 reg [BW-1:0] bank_q;
 wire [DW-1:0] words_q[0:NB-1];
 always @(posedge clk)if(re)bank_q<=rb[BW-1:0];
 genvar b;
 generate for(b=0;b<NB;b=b+1)begin:bank
  localparam N=(CAPACITY-b*DEPTH)<DEPTH?CAPACITY-b*DEPTH:DEPTH;
  localparam SA=$clog2(N);
  (* ramstyle="M10K" *) reg [DW-1:0] words[0:(1<<SA)-1];
  reg [DW-1:0] d;
  always @(posedge clk)begin
   if(we&&wb==b)words[wa[SA-1:0]]<=wd;
   if(re&&rb==b)d<=words[ra[SA-1:0]];
  end
  assign words_q[b]=d;
 end endgenerate
 assign q=words_q[bank_q];
endmodule
