// C355 table walk. One table request outstanding, external synchronous memory.
// Tables: 0 index, 1 buffered sprite, 2/3 format, 4/5 lookup, 6 clip.
// Render list in order. The same axis unit generates both sets of spans.
// Frame-buffer/scanline scheduling and SDRAM deadlines are external concerns.
module deco32_sprite_command_walk #(parameter bit CACHE_CLIP=0,parameter bit CACHE_FORMAT=0)(
 input wire clk,reset,start,frame_odd,
 input wire [15:0] sprite_ctrl,
 output reg busy,done,
 output reg table_req,
 output reg [2:0] table_sel,
 output reg [12:0] table_addr,
 input wire table_valid,
 input wire [15:0] table_data,
 output wire command_valid,input wire command_ready,
 output wire [146:0] command_data,output wire [3:0] command_clip_id
);
 localparam IDLE=0,IDX=1,SPR=2,CHECK=3,FMT=4,CLIP=5,XSTART=6,XGET=7,YSTART=8,YGET=9,LOOK=10,PSTART=11,PWAIT=12,NEXT=13;
 reg [3:0] state;
 reg [7:0] list_index;
 reg [7:0] sprite_index;
 reg end_list,odd;
 reg [15:0] control;
 reg [2:0] field;
 reg [15:0] spr[0:6];
 reg [15:0] fmt[0:3];
 reg [9:0] clips[0:3];
 reg clip_cache_valid;reg [3:0] clip_cache_id;
 reg format_cache_valid;reg [9:0] format_cache_id;
 wire format_hit=CACHE_FORMAT&&format_cache_valid&&format_cache_id=={spr[0][10],spr[0][8:0]};
 wire clip_hit=CACHE_CLIP&&clip_cache_valid&&clip_cache_id==spr[6][11:8];

 reg [3:0] row,col;
 reg [13:0] lookup;
 reg [15:0] tile;
 wire [3:0] last_col=fmt[1][7:4]-1'b1,last_row=fmt[1][3:0]-1'b1;
 wire vertical=state==YSTART||state==YGET;
 wire axis_valid,axis_done;
 wire signed [15:0] axis_pos;
 wire [9:0] axis_span;
 wire [3:0] axis_index;
 dg_pocket_sprite_axis_p006 axis(.clk(clk),.reset(reset),.start(state==XSTART||state==YSTART),
 .size(vertical?spr[5][9:0]:spr[4][9:0]),.count_field(vertical?fmt[1][3:0]:fmt[1][7:4]),
 .origin(vertical?spr[3][10:0]:spr[2][10:0]),.anchor(vertical?fmt[3][8:0]:fmt[2][8:0]),.flip(vertical?spr[5][15]:spr[4][15]),
 .busy(),.valid(axis_valid),.done(axis_done),.ready(state==XGET||state==YGET),.pos(axis_pos),.span(axis_span),.index(axis_index));
 // Packed command in list order. Reuse original geometry and ROM tile metadata.
 assign command_valid=state==PSTART;
 assign command_clip_id=spr[6][11:8];
 wire [25:0] xread,yread;
 dg_q015_geometry_mlab gx(.clk(clk),.we(!reset&&state==XGET&&axis_valid),.wa(axis_index),.wd({axis_pos,axis_span}),.ra(col),.q(xread));
 dg_q015_geometry_mlab gy(.clk(clk),.we(!reset&&state==YGET&&axis_valid),.wa(axis_index),.wd({axis_pos,axis_span}),.ra(row),.q(yread));
 assign command_data={xread[25:10],yread[25:10],xread[9:0],yread[9:0],spr[4][15],spr[5][15],tile,spr[1],control,spr[6][4:0],clips[0],clips[1],clips[2],clips[3]};
 always @*begin
  table_req=1;table_sel=0;table_addr=0;
  case(state)
   IDX:begin table_sel=0;table_addr={5'b0,list_index};end
   SPR:begin table_sel=1;table_addr={2'b0,sprite_index,field};end
   FMT:begin table_sel=spr[0][10]?3:2;table_addr={2'b0,spr[0][8:0],field[1:0]};end
   CLIP:begin table_sel=6;table_addr={7'b0,spr[6][11:8],field[1:0]};end
   LOOK:begin table_sel=lookup[13]?5:4;table_addr=lookup[12:0];end
   default:table_req=0;
  endcase
 end
 always @(posedge clk)begin
  done<=0;
  if(reset)begin state<=IDLE;busy<=0;done<=0;list_index<=0;sprite_index<=0;end_list<=0;odd<=0;control<=0;field<=0;row<=0;col<=0;lookup<=0;tile<=0;clip_cache_valid<=0;clip_cache_id<=0;format_cache_valid<=0;format_cache_id<=0;end
  else case(state)
   IDLE:if(start)begin clip_cache_valid<=0;format_cache_valid<=0;busy<=1;list_index<=0;odd<=frame_odd;control<=sprite_ctrl;state<=IDX;end
   IDX:if(table_valid)begin sprite_index<=table_data[7:0];end_list<=table_data[8];field<=0;state<=SPR;end
   SPR:if(table_valid)begin spr[field]<=table_data;if(field==6)state<=CHECK;else field<=field+1'b1;end
   CHECK:if(spr[4][9:0]==0||spr[5][9:0]==0||(spr[6][7]&&odd))state<=NEXT;
         else begin field<=0;state<=format_hit?(clip_hit?XSTART:CLIP):FMT;end
   FMT:if(table_valid)begin fmt[field[1:0]]<=table_data;if(field==3)begin field<=0;format_cache_valid<=1;format_cache_id<={spr[0][10],spr[0][8:0]};state<=clip_hit?XSTART:CLIP;end else field<=field+1'b1;end
   CLIP:if(table_valid)begin clips[field[1:0]]<=table_data>1023?10'd1023:table_data[9:0];if(field==3)begin state<=XSTART;clip_cache_valid<=1;clip_cache_id<=spr[6][11:8];end else field<=field+1'b1;end
   XSTART:state<=XGET;
   XGET:begin

    if(axis_done)state<=YSTART;
   end
   YSTART:state<=YGET;
   YGET:begin

    if(axis_done)begin lookup<=fmt[0][13:0];row<=0;col<=0;state<=LOOK;end
   end
   LOOK:if(table_valid)begin tile<=table_data;lookup<=lookup+1'b1;state<=PSTART;end
   PSTART:if(command_ready)begin
    if(col==last_col)begin col<=0;if(row==last_row)state<=NEXT;else begin row<=row+1'b1;state<=LOOK;end end
    else begin col<=col+1'b1;state<=LOOK;end
   end
   NEXT:if(end_list||list_index==255)begin busy<=0;done<=1;state<=IDLE;end
        else begin list_index<=list_index+1'b1;state<=IDX;end
   default:state<=IDLE;
  endcase
 end
endmodule



// Writes occur only in XGET/YGET; command_valid only in PSTART.
// Read/write collisions in unused payload cycles are deliberately unspecified.
// No change to axis computation or command latency.
module dg_q015_geometry_mlab(input wire clk,we,input wire [3:0] wa,ra,input wire [25:0] wd,output wire [25:0] q);
`ifdef SIMULATION
 reg [25:0] mem[0:15];
 always @(posedge clk)if(we)mem[wa]<=wd;
 assign q=mem[ra];
`else
 altdpram #(.width(26),.widthad(5),.numwords(32),
 .intended_device_family("Cyclone V"),.ram_block_type("MLAB"),
 .lpm_type("altdpram"),.use_eab("ON"),.indata_reg("INCLOCK"),
 .wraddress_reg("INCLOCK"),.wrcontrol_reg("INCLOCK"),
 .rdaddress_reg("UNREGISTERED"),.rdcontrol_reg("UNREGISTERED"),
 .outdata_reg("UNREGISTERED"),.read_during_write_mode_mixed_ports("DONT_CARE"),.width_byteena(1))
 ram(.wren(we),.data(wd),.wraddress({1'b0,wa}),.inclock(clk),.inclocken(1'b1),
 .rden(1'b1),.rdaddress({1'b0,ra}),.wraddressstall(1'b0),.rdaddressstall(1'b0),
 .byteena(1'b1),.outclock(clk),.outclocken(1'b1),.aclr(1'b0),.sclr(1'b0),.q(q));
`endif
endmodule
