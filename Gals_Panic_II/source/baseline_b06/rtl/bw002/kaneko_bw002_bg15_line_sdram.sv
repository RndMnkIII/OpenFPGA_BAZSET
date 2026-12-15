`timescale 1ns/1ps
`default_nettype none
// U650 BW002 bitmap row prefetch, 256 x 2-byte pixels per scanline.
// Exactly 64 aligned 64-bit SDRAM bursts fill one of two M10K row buffers.
// Driver: MAME kaneko16_v.cpp bg15 images, 32 x 256 x 256 words, raw
// ROM bank byte 0x1e0000 (word 0x0f0000) in unified BW002 0x620000 MRA.
// One source clock48=video48; SDRAM controller96 through EXISTING x2 adapter.
// Unavailable/late row FAILS BLACK; never displays another image's stale row.
// This source is isolated and not yet an RBF/video composition signoff.
module kaneko_bw002_bg15_line_sdram #(
 parameter integer AW=25,
 parameter [AW:1] ROM_BASE_WORD=25'h0f0000
)(
 input wire clk,reset,active,rom_loaded,
 input wire line_start,input wire ce_pix,
 input wire [8:0] raster_y,
 input wire [7:0] pix_x,
 input wire [15:0] bg_scroll,
 input wire [7:0] bg_select,bg_bright,
 output reg sdr_req,
 output reg [AW:1] sdr_addr,
 input wire sdr_ack,input wire [63:0] sdr_data,
 output wire [23:0] pixel_rgb,
 output wire pixel_valid,
 output reg [15:0] late_rows,
 output reg [15:0] completed_rows
);
 wire enabled=active && rom_loaded && !reset;
 wire [8:0] next_line_y=raster_y+9'd1;
 wire [20:0] current_word_addr,next_word_addr;
 wire [14:0] grb555;
 wire [7:0] applied_bright;
 reg [15:0] pixel_word_raw=0;
 kaneko_bw002_bg15 u_current_bitmap(
  .bg_select(bg_select),.bg_bright(bg_bright),
  .bg_scroll(bg_scroll),.x(pix_x),.y(raster_y[7:0]),
  .rom_word(pixel_word_raw),.rom_word_addr(current_word_addr),
  .grb555(grb555),.brightness(applied_bright));
 kaneko_bw002_bg15 u_next_bitmap_line(
  .bg_select(bg_select),.bg_bright(bg_bright),
  .bg_scroll(bg_scroll),.x(8'd0),.y(next_line_y[7:0]),
  .rom_word(16'd0),.rom_word_addr(next_word_addr),
  .grb555(),.brightness());
 kaneko_bw002_bg15_contrast_candidate u_contrast(
  .grb555(grb555),.bg_bright(applied_bright),.rgb888(pixel_rgb));
 // Each M10K contains 256 original 16-bit pixels packed as 64 x 64bit.
 (* ramstyle="M10K" *) reg [63:0] row_a[0:63];
 (* ramstyle="M10K" *) reg [63:0] row_b[0:63];
 reg [63:0] read_a,read_b;
 reg readbank=0,fillbank=1,readbank_d=0;
 reg [1:0] lane_d=0;
 reg [5:0] burst_ix=0;
 reg [AW:1] fetch_base=0;
 reg [12:0] fetch_tag=0;
 reg [12:0] ready_tag=0;
 reg ready=0,read_valid=0,read_valid_d=0;
 reg [1:0] state=0;
 localparam [1:0] IDLE=0,REQ=1,DROP=2;
 // Tag is selected image[4:0] + original physical row[7:0].
 wire [12:0] pixel_tag=current_word_addr[20:8];
 wire [12:0] upcoming_tag=next_word_addr[20:8];
 assign pixel_valid=read_valid_d;
 wire [63:0] selected_beat=readbank_d ? read_b : read_a;
 wire [15:0] raw_little_word=selected_beat[{lane_d,4'd0}+:16];
 // SDRAM loader stores 68000/bitmap words little-endian inside each burst.
 wire [15:0] raw_big_word={raw_little_word[7:0],raw_little_word[15:8]};
 always @*pixel_word_raw=read_valid_d?raw_big_word:16'd0;
 always @(posedge clk)begin
  // True synchronous M10K video reads; no ROM framebuffer or giant LUT.
  read_a<=row_a[current_word_addr[7:2]];
  read_b<=row_b[current_word_addr[7:2]];
  lane_d<=current_word_addr[1:0];
  readbank_d<=readbank;
  read_valid_d<=enabled&&read_valid&&pixel_tag==ready_tag;
  if(!enabled)begin
   state<=IDLE;sdr_req<=0;sdr_addr<=0;
   fetch_base<=0;fetch_tag<=0;ready_tag<=0;
   readbank<=0;fillbank<=1;burst_ix<=0;
   ready<=0;read_valid<=0;
   late_rows<=0;completed_rows<=0;
  end else begin
   if(line_start&&ce_pix)begin
    if(ready&&fetch_tag==pixel_tag)begin
     readbank<=fillbank;ready_tag<=fetch_tag;read_valid<=1;
     ready<=0;
    end else begin
     read_valid<=0;
     if(raster_y>=9'd16&&raster_y<9'd240&&late_rows!=16'hffff)
      late_rows<=late_rows+1'b1;
    end
    if(state==IDLE)begin
     fetch_tag<=upcoming_tag;
     fetch_base<=ROM_BASE_WORD+{{(AW-21){1'b0}},upcoming_tag,8'd0};
     burst_ix<=0;
     fillbank<=ready?~fillbank:~readbank;
     // U652: clear the previous row's READY even if it was late and
     // could not be consumed. Otherwise the next line may advertise an
     // INCOMPLETE SDRAM row as valid and display unwritten RAM cells.
     ready<=0;
     state<=REQ;
     sdr_req<=1;
     sdr_addr<=ROM_BASE_WORD+{{(AW-21){1'b0}},upcoming_tag,8'd0};
    end
   end
   case(state)
    REQ:if(sdr_ack&&sdr_req)begin
     if(fillbank==0)row_a[burst_ix]<=sdr_data;
     else row_b[burst_ix]<=sdr_data;
     sdr_req<=0;
     state<=DROP;
    end
    DROP:begin
     if(burst_ix==6'd63)begin
      state<=IDLE;ready<=1;
      if(completed_rows!=16'hffff)completed_rows<=completed_rows+1'b1;
     end else begin
      burst_ix<=burst_ix+1'b1;
      sdr_addr<=fetch_base+{{(AW-9){1'b0}},burst_ix+6'd1,2'b00};
      sdr_req<=1;
      state<=REQ;
     end
    end
    default:begin end
   endcase
  end
 end
endmodule
`default_nettype wire
