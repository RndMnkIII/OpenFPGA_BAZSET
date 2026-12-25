// C355 axis partition and anchor. Shares DG011 21-bit divider.
// Q = floor(size*4096/count) via twice floor(size*2048/count)
// plus the residual bit; exact without widening the divider.
// Output spans are held until accepted. Position is signed board coordinate.
module dg_pocket_sprite_axis_p006(
 input wire clk,reset,start,
 input wire [9:0] size,
 input wire [3:0] count_field,
 input wire [10:0] origin,
 input wire [8:0] anchor,
 input wire flip,
 output reg busy,valid,done,
 input wire ready,
 output reg signed [15:0] pos,
 output reg [9:0] span,
 output reg [3:0] index
);
 reg [9:0] remain;
 reg [4:0] left;
 reg [8:0] anchor_q;
 reg flip_q;
 reg signed [15:0] cursor;
 reg first;
 reg [2:0] state;
 localparam IDLE=0,LAUNCH=1,WAIT_DIV=2,OUTPUT=3;
 wire [20:0] q;
 wire [9:0] rem;
 wire div_done;
 wire [21:0] zoom={q,1'b0}+(({1'b0,rem}<<1)>={6'b0,left});
 wire [9:0] width_now=zoom[21:12];
 wire [29:0] anchor_product=anchor_q[7:0]*zoom+30'd32768;
 wire signed [15:0] magnitude=$signed({2'b0,anchor_product[29:16]});
 // Fold anchor polarity and flip into one signed increment.
 wire signed [15:0] anchor_step=(anchor_q[8]^flip_q)?magnitude:-magnitude;
 wire signed [15:0] anchored=cursor+(first?anchor_step:16'sd0);
 wire signed [15:0] width_signed=$signed({6'b0,width_now});
 wire signed [15:0] next_cursor=anchored+(flip_q?-width_signed:width_signed);
 dg_pocket_sprite_divider16_p006 div(.clk(clk),.reset(reset),.start(state==LAUNCH),
 .numerator({remain,11'b0}),.denominator(left),.busy(),.done(div_done),.invalid(),.quotient(q),.remainder(rem));
 always @(posedge clk)begin
  done<=0;
  if(reset)begin state<=IDLE;busy<=0;valid<=0;done<=0;pos<=0;span<=0;index<=0;remain<=0;left<=0;anchor_q<=0;flip_q<=0;cursor<=0;first<=0;end
  else case(state)
   IDLE:if(start)begin
    if(size==0)done<=1;
    else begin busy<=1;remain<=size;left<=count_field==0?5'd16:{1'b0,count_field};anchor_q<=anchor;flip_q<=flip;cursor<={{5{origin[10]}},origin};index<=0;first<=1;state<=LAUNCH;end
   end
   LAUNCH:state<=WAIT_DIV;
   WAIT_DIV:if(div_done)begin
    span<=width_now;pos<=flip_q?next_cursor:anchored;
    cursor<=next_cursor;
    first<=0;valid<=1;state<=OUTPUT;
   end
   OUTPUT:if(ready)begin
    valid<=0;
    if(left==1)begin busy<=0;done<=1;state<=IDLE;end
    else begin remain<=remain-span;left<=left-1'b1;index<=index+1'b1;state<=LAUNCH;end
   end
   default:state<=IDLE;
  endcase
 end
endmodule

