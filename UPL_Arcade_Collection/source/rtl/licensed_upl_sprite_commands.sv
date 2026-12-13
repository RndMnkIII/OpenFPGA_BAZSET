// SPDX-License-Identifier: BSD-3-Clause
// Independent hardware sprite command sequencer; references in reference/NOTICE.md.
// Descriptor source returns five bytes for each 16-byte record, starting at byte 11.
module licensed_upl_sprite_commands(
 input wire clk,reset,start,robokid_order,flip_screen,
 output reg busy,done,
 output wire [10:0] descriptor_address,
 output wire descriptor_ready,
 input wire descriptor_valid,
 input wire [7:0] sy,sx,attr,code_lo,color,
 output wire tile_valid,
 input wire tile_ready,
 output reg signed [10:0] tile_x,tile_y,
 output reg [10:0] tile_code,
 output reg [3:0] tile_palette,
 output reg tile_flip_x,tile_flip_y,
 output reg [6:0] slots_used
);
 localparam IDLE=0, FETCH=1, TILE=2;
 reg [1:0] state;
 reg [6:0] record;
 reg [1:0] quadrant;
 reg wide_sprite, order,flip_latched;
 reg [7:0] y0,x0,a0,c0,p0;
 reg signed [10:0] px,py;
 reg [10:0] base_code;
 assign descriptor_address=11+({4'b0,record}<<4);
 assign descriptor_ready=state==FETCH;
 assign tile_valid=state==TILE;
 always @* begin
  px=$signed({3'b000,x0})-(a0[0]?11'sd256:11'sd0);
  py=$signed({3'b000,y0});
  tile_flip_x=a0[4]^flip_latched;
  tile_flip_y=a0[5]^flip_latched;
  if(flip_latched) begin
   px=(wide_sprite?11'sd224:11'sd240)-px;
   py=(wide_sprite?11'sd224:11'sd240)-py;
  end
  tile_x=px+(quadrant[0]?11'sd16:11'sd0);
  tile_y=py+(quadrant[1]?11'sd16:11'sd0);
  tile_palette=p0[3:0];
  base_code={a0[3],a0[7:6],c0};
  if(wide_sprite) begin
   base_code[1:0]=order?
    {tile_flip_x^quadrant[0],tile_flip_y^quadrant[1]}:
    {tile_flip_y^quadrant[1],tile_flip_x^quadrant[0]};
  end
  tile_code=base_code;
 end
 always @(posedge clk) begin
  done<=0;
  if(reset)begin state<=IDLE;busy<=0;record<=0;quadrant<=0;slots_used<=0;wide_sprite<=0;order<=0;flip_latched<=0;y0<=0;x0<=0;a0<=0;c0<=0;p0<=0;end
  else case(state)
   IDLE: if(start)begin state<=FETCH;busy<=1;record<=0;slots_used<=0;order<=robokid_order;flip_latched<=flip_screen;end
   FETCH:if(descriptor_valid)begin
    if(!attr[1])begin
     slots_used<=slots_used+1;
     if(slots_used==95)begin state<=IDLE;busy<=0;done<=1;end
     else record<=record+1;
    end else begin
     y0<=sy;x0<=sx;a0<=attr;c0<=code_lo;p0<=color;
     wide_sprite<=attr[2];quadrant<=0;state<=TILE;
    end
   end
   TILE:if(tile_ready)begin
    slots_used<=slots_used+1;
    if(slots_used==95)begin state<=IDLE;busy<=0;done<=1;end
    else if(!wide_sprite || quadrant==3)begin state<=FETCH;record<=record+1;end
    else quadrant<=quadrant+1;
   end
   default:begin state<=IDLE;busy<=0;end
  endcase
 end
endmodule


