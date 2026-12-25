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

// Core-local version of the B41 already-qualified queued triple-buffer rotator.
module baz_expro02_screen_rotate
(
	input         CLK_VIDEO,
	input         power_reset,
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
	input         arb_rot_pending,
	output  [7:0] DDRAM_BURSTCNT,
	output [28:0] DDRAM_ADDR,
	output [63:0] DDRAM_DIN,
	output  [7:0] DDRAM_BE,
	output        DDRAM_WE,
	output        DDRAM_RD
);

parameter MEM_BASE    = 7'b0010010; // buffer at 0x24000000, 3x8MB

reg  do_flip;
// Direction belongs to the captured frame. New direction commits at input VS.
reg rotate_ccw_frame=1'b0;
reg flip_frame=0;

assign DDRAM_CLK      = CLK_VIDEO;
assign DDRAM_BURSTCNT = 1;
// Queue each immutable pixel write. DDRAM_BUSY is Avalon waitrequest.
localparam integer ROT_FIFO_DEPTH = 128;
// One empty slot prevents a full-queue same-address read/write collision.
// Registered RAM read + held output infer synchronous dual-port block RAM.
reg [56:0] rot_fifo [0:ROT_FIFO_DEPTH-1];
reg [6:0] rot_wp = 0, rot_rp = 0;
reg [7:0] rot_count = 0;
reg [1:0] ram_bank;
reg rot_overflow = 0;
reg [56:0] rot_head;
reg rot_out_valid = 0;
wire rot_accept = !power_reset && rot_out_valid && !DDRAM_BUSY;
wire rot_load = !power_reset && (rot_count != 0) && (!rot_out_valid || rot_accept);
wire rot_push = !power_reset && ram_wr && ((rot_count < ROT_FIFO_DEPTH-1) || rot_load);
assign DDRAM_ADDR     = {MEM_BASE, rot_head[56:55], rot_head[54:35]};
assign DDRAM_BE       = rot_head[34] ? 8'hF0 : 8'h0F;
assign DDRAM_DIN      = {rot_head[31:0],rot_head[31:0]};
assign DDRAM_WE       = !power_reset && rot_out_valid;
always @(posedge CLK_VIDEO) begin
    if(power_reset) begin
      rot_wp<=0;rot_rp<=0;rot_count<=0;rot_out_valid<=0;rot_overflow<=0;
    end else begin
    if (rot_push) begin
        rot_fifo[rot_wp] <= {ram_bank,ram_addr,ram_data};
        rot_wp <= rot_wp + 1'b1;
    end
    if (rot_load) begin
        rot_head <= rot_fifo[rot_rp];
        rot_rp <= rot_rp + 1'b1;
        rot_out_valid <= 1'b1;
    end else if (rot_accept) rot_out_valid <= 1'b0;
    case ({rot_push,rot_load})
        2'b10: rot_count <= rot_count + 1'b1;
        2'b01: rot_count <= rot_count - 1'b1;
        default: ;
    endcase
    if (ram_wr && !rot_push) rot_overflow <= 1'b1;
    end
end
// synthesis translate_off
always @(posedge CLK_VIDEO) if (!power_reset && ram_wr && !rot_push)
    $fatal(1,"screen_rotate: write queue overflow");
// synthesis translate_on
assign DDRAM_RD       = 0;

// The three VS warm-up remains, but mode changes stop capture immediately.
wire capture_requested = !no_rotate || flip;
wire capture_enable = fb_en[2] && capture_requested;
wire [1:0] requested_mode = {rotate_ccw, no_rotate && flip};
wire [1:0] capturing_mode = {rotate_ccw_frame, flip_frame};
wire mode_matches_capture = requested_mode==capturing_mode;
// A presented source changes only at output display blank, never at
// the delayed input capture-enable boundary.
assign FB_EN     = frame_presented;
assign FB_FORMAT = 5'b00110;
assign FB_BASE   = {MEM_BASE,o_fb,23'd0};
assign FB_STRIDE = stride;

assign video_rotated = ~no_rotate;

always @(posedge CLK_VIDEO) begin
	do_flip <= no_rotate && flip;
	if( do_flip ) begin
		FB_WIDTH  <= hsz;
		FB_HEIGHT <= vsz;
	end else begin
		FB_WIDTH  <= vsz;
		FB_HEIGHT <= hsz;
	end
end

// Three immutable ownership roles: displayed, completed/pending, writing.
// A display boundary may consume only a fully committed frame. In both
// low-latency and normal mode a writer can never select the display bank.
reg [1:0] i_fb=2'd1,o_fb=2'd0;
reg [1:0] completed_bank=2'd2;
reg completed_valid=0,frame_presented=0;
reg [1:0] completed_mode=0,presented_mode=0;
wire pending_mode_valid = completed_valid && completed_mode==requested_mode;
reg bank_old_vs=0,bank_old_vbl=0;
reg capture_active=0,frame_bad=0;
wire bank_frame_end = !bank_old_vs && VGA_VS;
// EXPRO02 always emits 256x224 active source pixels. A full queue drain
 // alone cannot distinguish a complete frame from interrupted video.
 reg [8:0] geom_run_pixels = 0, geom_rows = 0;
 reg [15:0] geom_pixels = 0;
 reg geom_old_de = 0, geom_bad = 0;
 wire geometry_complete = geom_rows==9'd224 && geom_pixels==16'd57344 &&
                          !geom_bad && !geom_old_de;
 always @(posedge CLK_VIDEO) begin
   if(bank_frame_end || !capture_enable || !capture_active) begin
     geom_run_pixels<=0;geom_rows<=0;geom_pixels<=0;geom_old_de<=0;geom_bad<=0;
   end else if(CE_PIXEL) begin
     geom_old_de<=VGA_DE;
     if(VGA_DE) begin
       if(geom_run_pixels>=9'd256 || geom_pixels>=16'd57344)geom_bad<=1'b1;
       else begin geom_run_pixels<=geom_run_pixels+1'b1;geom_pixels<=geom_pixels+1'b1;end
     end else if(geom_old_de) begin
       if(geom_run_pixels!=9'd256 || geom_rows>=9'd224)geom_bad<=1'b1;
       else geom_rows<=geom_rows+1'b1;
       geom_run_pixels<=0;
     end
   end
 end
 wire bank_complete = !power_reset && bank_frame_end && capture_active && capture_enable && geometry_complete &&
                     !frame_bad && mode_matches_capture && !ram_wr && rot_count==0 && !rot_out_valid && !arb_rot_pending;
wire bank_present = !power_reset && !bank_old_vbl && FB_VBL && (pending_mode_valid || bank_complete) && capture_enable;
wire [1:0] pending_after = bank_complete ? i_fb : completed_bank;
// A simultaneous completed input frame wins over an older pending frame;
// every DDR write has already been accepted before this bank is exposed.
wire [1:0] read_after = bank_present ? pending_after : o_fb;
wire pending_after_valid = (bank_complete || pending_mode_valid) && !bank_present;
function [1:0] free_bank;
 input [1:0] read_bank,pending_bank;
 input pending_valid;
 begin
  if(read_bank!=0 && (!pending_valid||pending_bank!=0)) free_bank=0;
  else if(read_bank!=1 && (!pending_valid||pending_bank!=1)) free_bank=1;
  else free_bank=2;
 end
endfunction
always @(posedge CLK_VIDEO) begin
 bank_old_vs <= VGA_VS;
 bank_old_vbl <= FB_VBL;
 if(power_reset || !capture_enable) begin
  completed_valid <= 0;
  if (!bank_old_vbl && FB_VBL) frame_presented <= 0;
  capture_active <= 0;
 end else begin
  // Only complete frames in the requested mode may publish at output VBL.
  if(bank_present) begin
   o_fb<=read_after;frame_presented<=1;
   presented_mode<=bank_complete ? capturing_mode : completed_mode;
  end else if(!bank_old_vbl && FB_VBL && presented_mode!=requested_mode)
   frame_presented<=0;
  completed_valid<=pending_after_valid;
  if(bank_complete) begin completed_bank<=i_fb;completed_mode<=capturing_mode;end
  if(bank_frame_end) begin
   capture_active<=1;
   if(bank_complete || i_fb==read_after || (pending_after_valid && i_fb==pending_after))
    i_fb<=free_bank(read_after,pending_after,pending_after_valid);
  end else if(CE_PIXEL && VGA_DE && !mode_matches_capture) capture_active<=0;
 end
 if(power_reset) frame_bad<=1;
 else if(bank_frame_end) frame_bad<=0;
 else if((ram_wr && !rot_push) ||
         (CE_PIXEL && VGA_DE && capture_active && capture_enable && next_addr>=bufsize))
    frame_bad<=1;
end
// synthesis translate_off
always @(posedge CLK_VIDEO) begin
 if(capture_enable && i_fb==o_fb) $fatal(1,"rotation bank ownership collision");
 if(frame_presented && rot_out_valid && rot_head[56:55]==o_fb)
  $fatal(1,"rotation wrote displayed bank");
end
// synthesis translate_on

initial begin
	fb_en = 0;
end

reg  [2:0] fb_en = 0;
// Fixed board geometry. Invalid source frames must never mutate the
 // currently presented bank's dimensions/stride or poison next frame address.
 wire [11:0] hsz = 12'd256, vsz = 12'd224;
 wire [11:0] bwidth = do_flip ? hsz : vsz;
 wire [22:0] bufsize = 23'd229376;
 always @(posedge CLK_VIDEO) begin
   reg old_vs=0;
   if(!capture_requested) begin fb_en<=0;old_vs<=0;end
   else if(CE_PIXEL) begin
     old_vs <= VGA_VS;
     if(~old_vs & VGA_VS) fb_en <= {fb_en[1:0], capture_requested};
   end
 end

wire [13:0] stride = {bwidth[11:2], 4'd0};

reg [22:0] ram_addr, next_addr;
reg [31:0] ram_data;
reg        ram_wr=0;
always @(posedge CLK_VIDEO) begin
	reg [13:0] hcnt = 0;
	reg old_vs=0, old_de=0;

	ram_wr <= 0;
	if(CE_PIXEL) begin
		old_vs <= VGA_VS;
		old_de <= VGA_DE;

		if(~old_vs & VGA_VS) begin
			rotate_ccw_frame <= rotate_ccw;
			flip_frame <= no_rotate && flip;
			next_addr <=
				do_flip    ? bufsize-3'd4 :
				rotate_ccw ? (bufsize - stride) : {vsz-1'd1, 2'b00};
			hcnt <= rotate_ccw ? 3'd4 : {vsz-2'd2, 2'b00};
		end
		if(!power_reset && VGA_DE && capture_active && capture_enable && mode_matches_capture) begin
			ram_wr <= !geom_bad && (next_addr < bufsize);
			ram_data <= {8'd0,VGA_B,VGA_G,VGA_R};
			ram_addr <= next_addr;
			ram_bank <= i_fb;
			next_addr <=
				do_flip    ? next_addr-3'd4 :
				rotate_ccw_frame ? (next_addr - stride) : (next_addr + stride);
		end
		if(old_de & ~VGA_DE & ~do_flip && capture_active && capture_enable) begin
			next_addr <= rotate_ccw_frame ? (bufsize - stride + hcnt) : hcnt;
			hcnt <= rotate_ccw_frame ? (hcnt + 3'd4) : (hcnt - 3'd4);
		end
	end
end

endmodule
