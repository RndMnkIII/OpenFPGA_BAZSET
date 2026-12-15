// SPDX-License-Identifier: BSD-3-Clause
// Two synchronous ports per physical framebuffer bank: display and scan/draw.
// The original one-cycle read latency and one-pixel-per-cycle erase are preserved.
module licensed_upl_sprite_ram_byte #(parameter integer DEPTH=49152)(
 input wire clk,input wire [15:0] display_index,access_index,
 input wire access_write,input wire [7:0] access_data,
 output reg [7:0] display_q,access_q
);
 (* ramstyle="M10K" *) reg [7:0] mem [0:DEPTH-1];
 always @(posedge clk)display_q<=mem[display_index];
 always @(posedge clk)begin
  if(access_write)mem[access_index]<=access_data;
  access_q<=mem[access_index];
 end
endmodule

// Two independent byte-wide M10K arrays use the previously fitted full-byte
// write template; packed interface and old-data read latency are unchanged.
module licensed_upl_sprite_ram #(parameter integer DEPTH=24576)(
 input wire clk,input wire [15:0] display_index,access_index,
 input wire [1:0] access_write,input wire [15:0] access_data,
 output wire [15:0] display_q,access_q
);
 licensed_upl_sprite_ram_byte #(.DEPTH(DEPTH)) low_lane(clk,display_index,access_index,access_write[0],access_data[7:0],display_q[7:0],access_q[7:0]);
 licensed_upl_sprite_ram_byte #(.DEPTH(DEPTH)) high_lane(clk,display_index,access_index,access_write[1],access_data[15:8],display_q[15:8],access_q[15:8]);
endmodule

module licensed_upl_sprite_buffer_swap #(parameter VISIBLE_ONLY=0)(
 input wire clk,reset,erase_start,overdraw,
 input wire [1:0] profile,
 input wire finish,publish,
 output wire erase_busy,pixel_ready,
 output reg erase_done,initialized,pending,
 input wire pixel_valid,
 input wire signed [10:0] pixel_x,pixel_y,
 input wire [7:0] pixel_color,
 input wire [15:0] display_address,
 output wire [7:0] display_color
);
 localparam IDLE=0,SCAN=1,COMMIT=2;
 reg [1:0] state,frame_profile;
 reg front,front_valid,keep_overdraw;
 reg [15:0] scan_address;
 localparam integer DEPTH=VISIBLE_ONLY?49152:65536;
 wire inside_screen=!pixel_x[10]&&!pixel_y[10]&&pixel_x<256&&pixel_y<256&&(!VISIBLE_ONLY||(pixel_y>=32&&pixel_y<224));
 wire [15:0] draw_address={pixel_y[7:0],pixel_x[7:0]}-(VISIBLE_ONLY?16'h2000:16'h0000);
 wire display_inside=!VISIBLE_ONLY||(display_address>=16'h2000&&display_address<16'he000);
 wire [15:0] display_index=display_inside?(display_address-(VISIBLE_ONLY?16'h2000:16'h0000)):16'd0;
 localparam integer PAIRS=DEPTH/2;
 wire [15:0] display0,display1,access0,access1;
 wire [15:0] scan_color=front?access1:access0;
 function [7:0] erase_pen(input [7:0] color);
  begin erase_pen=(!keep_overdraw||frame_profile==3||
     (frame_profile==2?color[7:4]<14:color[7:4]==15))?8'h0f:color;end
 endfunction
 wire [15:0] cleared={erase_pen(scan_color[15:8]),erase_pen(scan_color[7:0])};
 assign erase_busy=state!=IDLE;
 assign pixel_ready=state==IDLE&&initialized&&!pending&&!erase_start;
 wire draw=state==IDLE&&pixel_valid&&pixel_ready&&inside_screen&&pixel_color[3:0]!=15;
 wire commit=state==COMMIT;
 wire [15:0] scan_read=(commit&&scan_address!=PAIRS-1)?scan_address+16'd1:scan_address;
 wire [15:0] back_index=commit?scan_address:(draw?(draw_address>>1):16'd0);
 wire [15:0] back_data=commit?cleared:{pixel_color,pixel_color};
 wire [1:0] wb=reset?2'b00:commit?2'b11:draw?(draw_address[0]?2'b10:2'b01):2'b00;
 licensed_upl_sprite_ram #(.DEPTH(PAIRS)) fb0(clk,display_index>>1,front?back_index:scan_read,front?wb:2'b00,back_data,display0,access0);
 licensed_upl_sprite_ram #(.DEPTH(PAIRS)) fb1(clk,display_index>>1,front?scan_read:back_index,front?2'b00:wb,back_data,display1,access1);
 reg display_front,display_valid,display_lane;
 always @(posedge clk)begin
  display_front<=front;display_valid<=front_valid&&display_inside;display_lane<=display_index[0];
 end
 wire [15:0] display_word=display_front?display1:display0;
 assign display_color=display_valid?(display_lane?display_word[15:8]:display_word[7:0]):8'h0f;
 always @(posedge clk)begin
  erase_done<=0;
  if(reset)begin state<=IDLE;initialized<=0;pending<=0;front<=0;front_valid<=0;scan_address<=0;frame_profile<=0;keep_overdraw<=0;end
  else begin
   if(publish&&pending)begin front<=!front;front_valid<=1;pending<=0;initialized<=0;end
   if(finish&&initialized&&!pending)pending<=1;
   case(state)
    IDLE:if(erase_start&&!pending)begin state<=SCAN;scan_address<=0;frame_profile<=profile;keep_overdraw<=overdraw&&front_valid;initialized<=0;end
    SCAN:state<=COMMIT;
    COMMIT:begin
     if(scan_address==PAIRS-1)begin state<=IDLE;erase_done<=1;initialized<=1;end
     else scan_address<=scan_address+1;
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
