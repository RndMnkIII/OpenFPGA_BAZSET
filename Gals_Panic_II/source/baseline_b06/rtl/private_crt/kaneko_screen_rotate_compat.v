//============================================================================
//
//  Copyright (C) 2017-2020 Sorgelig
//
//  This program is free software; you can redistribute it and/or modify it
//  under the terms of the GNU General Public License as published by the Free
//  Software Foundation; either version 2 of the License, or (at your option)
//  any later version.
//
//  This program is distributed in the hope that it will be useful, but WITHOUT
//  ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
//  FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
//  more details.
//
//  You should have received a copy of the GNU General Public License along
//  with this program; if not, write to the Free Software Foundation, Inc.,
//  51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
//
//============================================================================

//////////////////////////////////////////////////////////
// DW:
//  6 : 2R 2G 2B
//  8 : 3R 3G 2B
//  9 : 3R 3G 3B
// 12 : 4R 4G 4B
// 24 : 8R 8G 8B

module kaneko_screen_rotate_compat
(
	input         CLK_VIDEO,
	input         CE_PIXEL,

	input   [7:0] VGA_R,
	input   [7:0] VGA_G,
	input   [7:0] VGA_B,
	input         VGA_HS,
	input         VGA_VS,
	input         VGA_DE,

	input         rotate_ccw,
	input         no_rotate,
	input         flip,
	// Output-only framebuffer mode. Captures the native, unrotated frame so
	// MiSTer's scaler can present a compatibility refresh without changing
	// the source game's raster/gameplay cadence.
	input         force_fb,
	output        video_rotated,

	output            FB_EN,
	output      [4:0] FB_FORMAT,
	output reg [11:0] FB_WIDTH,
	output reg [11:0] FB_HEIGHT,
	output     [31:0] FB_BASE,
	output     [13:0] FB_STRIDE,
	input             FB_VBL,
	input             FB_LL,

	output        DDRAM_CLK,
	input         DDRAM_BUSY,
	output  [7:0] DDRAM_BURSTCNT,
	output [28:0] DDRAM_ADDR,
	output [63:0] DDRAM_DIN,
	output  [7:0] DDRAM_BE,
	output        DDRAM_WE,
	output        DDRAM_RD
);

parameter MEM_BASE    = 7'b0010010; // buffer at 0x24000000, 3x8MB

wire [2:0] requested_mode = no_rotate ? (flip ? 3'd4 : force_fb ? 3'd1 : 3'd0) : (rotate_ccw ? 3'd3 : 3'd2);
reg [2:0] capture_mode=0;
reg [13:0] capture_stride=0,ready_stride=0,display_stride=0;
reg [11:0] capture_width=0,capture_height=0,ready_width=0,ready_height=0;
// Use the completed native frame dimensions. vcnt is updated at VS.
wire [11:0] source_height=vcnt;
wire [11:0] aligned_width=(requested_mode==1||requested_mode==4)?(hsz+12'd3):(source_height+12'd3);
wire [13:0] next_stride={aligned_width[11:2],4'd0};
wire [22:0] next_size=((requested_mode==1||requested_mode==4)?source_height:hsz)*next_stride;

assign DDRAM_CLK      = CLK_VIDEO;
assign DDRAM_BURSTCNT = 1;
wire [28:0] offered_addr = {MEM_BASE, i_fb, ram_addr[22:3]};
wire [7:0] offered_be = ram_addr[2] ? 8'hF0 : 8'h0F;
assign DDRAM_DIN = {8'd0,head[23:0],8'd0,head[23:0]};
// M1494 bounded write queue. Hold address/byte enables/data/WE
// stable until Avalon accepts. Store full frame-bank address per pixel.
// This is not yet a production frame-ownership/overflow solution.
(* ramstyle = "MLAB" *) reg [46:0] queue [0:31];
reg [4:0] wp=0,rp=0;
reg [5:0] count=0;
reg [46:0] head=0;
reg head_valid=0,queue_overflow=0;
wire fetch=(count!=0)&&(!head_valid||!DDRAM_BUSY);
wire push=ram_wr&&(count<32);
always @(posedge CLK_VIDEO) begin
 if(ram_wr&&!push)queue_overflow<=1;
 if(push)begin queue[wp]<={i_fb,ram_addr[22:2],ram_data[23:0]};wp<=wp+1'b1;end
 if(fetch)begin head<=queue[rp];rp<=rp+1'b1;head_valid<=1;end
 else if(head_valid&&!DDRAM_BUSY)head_valid<=0;
 case({push,fetch})
  2'b10:count<=count+1'b1;
  2'b01:count<=count-1'b1;
  default:count<=count;
 endcase
end
assign DDRAM_ADDR={MEM_BASE,head[46:25]};
assign DDRAM_BE=head[24] ? 8'hf0 : 8'h0f;
assign DDRAM_WE=head_valid;
assign DDRAM_RD       = 0;

assign FB_EN = display_valid;
assign FB_FORMAT = 5'b00110;
assign FB_BASE   = {MEM_BASE,o_fb,23'd0};
assign FB_STRIDE = display_stride;

function [1:0] buf_next;
	input [1:0] a,b;
	begin
		buf_next = 1;
		if ((a==0 && b==1) || (a==1 && b==0)) buf_next = 2;
		if ((a==1 && b==2) || (a==2 && b==1)) buf_next = 0;
	end
endfunction

assign video_rotated = ~no_rotate;
// M1498: experimental three-bank ownership. Do not publish a partial
// frame, and never permit a producer write to the scaler's visible bank.
// Stable mode/dimensions only; no low-latency/board acceptance yet.
reg [1:0] i_fb=0,o_fb=0,ready_bank=0;
reg ready_valid=0,display_valid=0,capture_active=0,capture_bad=0;
reg vbl_meta=0,vbl_sync=0,vbl_d=0,vs_d=0;
wire end_frame=VGA_VS&&!vs_d&&CE_PIXEL;
wire publish=vbl_sync&&!vbl_d&&ready_valid;
wire drained=count==0&&!head_valid&&!ram_wr;
wire complete=end_frame&&capture_active&&!capture_bad&&drained;
wire [1:0] protected_display=publish?ready_bank:o_fb;
wire display_protected=display_valid||publish;
wire [1:0] protected_ready=complete?i_fb:ready_bank;
wire ready_protected=complete||(ready_valid&&!publish);
function [1:0] free_bank;
 input dvalid,rvalid;
 input [1:0] d,r;
 begin
  if((!dvalid||d!=0)&&(!rvalid||r!=0))free_bank=0;
  else if((!dvalid||d!=1)&&(!rvalid||r!=1))free_bank=1;
  else free_bank=2;
 end
endfunction
always @(posedge CLK_VIDEO)begin
 vbl_meta<=FB_VBL;vbl_sync<=vbl_meta;vbl_d<=vbl_sync;
 if(CE_PIXEL)vs_d<=VGA_VS;
 if(end_frame&&requested_mode==0)begin
  ready_valid<=0;display_valid<=0;capture_active<=0;capture_bad<=0;
 end else begin
  if(publish)begin o_fb<=ready_bank;display_valid<=1;ready_valid<=0;FB_WIDTH<=ready_width;FB_HEIGHT<=ready_height;display_stride<=ready_stride;end
  if(ram_wr&&!push)capture_bad<=1;
  if(end_frame)begin
   if(complete)begin ready_bank<=i_fb;ready_valid<=1;ready_width<=capture_width;ready_height<=capture_height;ready_stride<=capture_stride;end
   capture_active<=drained&&requested_mode!=0&&source_height!=0&&hsz!=0;
   if(drained)begin
    i_fb<=free_bank(display_protected,ready_protected,protected_display,protected_ready);
    capture_bad<=0;
    capture_mode<=requested_mode;capture_stride<=next_stride;
    capture_width<=(requested_mode==1||requested_mode==4)?hsz:source_height;
    capture_height<=(requested_mode==1||requested_mode==4)?source_height:hsz;
   end
  end
 end
end


reg [11:0] hsz=0,vsz=0,hcnt=0,vcnt=0;
reg old_de=0;
always @(posedge CLK_VIDEO)if(CE_PIXEL)begin
 old_de<=VGA_DE;
 if(VGA_DE)begin
  if(!old_de)begin hcnt<=1;vcnt<=vcnt+1'b1;end
  else hcnt<=hcnt+1'b1;
 end
 if(old_de&&!VGA_DE)hsz<=hcnt;
 if(end_frame)begin vsz<=vcnt;vcnt<=0;end
end
reg [22:0] ram_addr=0,next_addr=0,row_base=0;
reg [31:0] ram_data=0;
reg ram_wr=0;
always @(posedge CLK_VIDEO)begin
 ram_wr<=0;
 if(CE_PIXEL)begin
  if(end_frame&&drained)begin
   case(requested_mode)
    1:begin next_addr<=0;row_base<=0;end
    2:begin next_addr<={source_height-12'd1,2'b00};row_base<={source_height-12'd1,2'b00};end
    3:begin next_addr<=next_size-next_stride;row_base<=next_size-next_stride;end
    4:begin next_addr<=next_size-23'd4;row_base<=next_size-23'd4;end
    default:begin next_addr<=0;row_base<=0;end
   endcase
  end else if(VGA_DE&&capture_active&&!capture_bad)begin
   ram_wr<=1;ram_data<={8'd0,VGA_B,VGA_G,VGA_R};ram_addr<=next_addr;
   case(capture_mode)
    1:next_addr<=next_addr+23'd4;
    2:next_addr<=next_addr+capture_stride;
    3:next_addr<=next_addr-capture_stride;
    4:next_addr<=next_addr-23'd4;
   endcase
  end else if(old_de&&!VGA_DE&&capture_active&&!capture_bad)begin
   case(capture_mode)
    1:begin row_base<=row_base+capture_stride;next_addr<=row_base+capture_stride;end
    2:begin row_base<=row_base-23'd4;next_addr<=row_base-23'd4;end
    3:begin row_base<=row_base+23'd4;next_addr<=row_base+23'd4;end
    4:begin row_base<=row_base-capture_stride;next_addr<=row_base-capture_stride;end
   endcase
  end
 end
end

endmodule
