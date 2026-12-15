// M445 ABORT-SAFE SOURCE-ONLY based on M420 Kaneko GP2 PISCES HLE bitmap scan from REAL coverage.
// Source: mamedev/mame src/mame/kaneko/kaneko_pisces.cpp generate_girl_bitmap.
// NOT part of selected FPGA QSF/QIP; NOT authentic undumped MCU firmware.
// Correct 256x224 output, 0x10E000 big-endian dword writes and popcount.
// Requires REAL post-merge BG15 coverage and proven decoder/scroll completion
// externally. Never fabricate a protection-ready descriptor here.
`timescale 1ns/1ps
module gp2_m1389_field_bitmap_byte_scan(
 input wire clk,reset,start,cancel,
 input wire[23:0]framebuffer_dest,
 input wire[8:0]field_origin_x,scrollx,
 input wire[7:0]scrolly,
 output wire cov_req,
 output reg[12:0]cov_byte_addr=0,
 input wire cov_ack,
 input wire[7:0]cov_data,
 output wire wr_valid,
 output reg[23:0]wr_byte_addr=0,
 output reg[31:0]wr_big_endian_data=0,
 input wire wr_ack,
 output reg busy=0,done=0,invalid_dest=0,
 output reg[15:0]popcount=0,longwords_written=0
);
localparam[2:0]IDLE=0,SETUP=1,WAIT_COV=2,COV_GAP=3,
 PACK=4,SEND=5,SEND_GAP=6;
reg[2:0]state=IDLE;
reg[7:0]field_row=0,pixel_x=0;
reg[31:0]word_acc=0;
reg covered=0,cache_valid=0;
reg[12:0]cache_tag=0;
reg[7:0]cache_data=0;
reg[8:0]scan_col_base=0;
reg[7:0]scan_row_base=0;
wire[8:0]bg_col=scan_col_base+{1'b0,pixel_x};
wire[7:0]bg_row=scan_row_base+field_row;
wire[12:0]cov_index={bg_row,bg_col[7:3]};
wire[2:0]bit_index=~bg_col[2:0];
// Fast path only when both field and coverage are byte aligned. Cache is
// filled before PACK by existing ACK protocol; outside decoded half use zero.
wire byte_fast=(pixel_x[2:0]==0)&&(bg_col[2:0]==0);
wire[7:0] chunk=bg_col[8]?8'd0:cache_data;
wire[3:0] chunk_count={3'd0,chunk[0]}+{3'd0,chunk[1]}+
 {3'd0,chunk[2]}+{3'd0,chunk[3]}+{3'd0,chunk[4]}+
 {3'd0,chunk[5]}+{3'd0,chunk[6]}+{3'd0,chunk[7]};
wire[7:0] end_x=byte_fast?{pixel_x[7:3],3'b111}:pixel_x;
// Pixels arrive in strictly ascending order within each output word.
// Append the next bit or byte; only a complete word is published.
wire[31:0] next_acc=byte_fast ? {word_acc[23:0],chunk} : {word_acc[30:0],covered};
wire[3:0] increment=byte_fast?chunk_count:{3'd0,covered};
wire dest_valid=framebuffer_dest>=24'h400000 && framebuffer_dest<24'h500000;
// M445: gate requests combinationally so cancel suppresses any new
// accepted external RAM/coverage handshake even before the next clock.
reg cov_req_q=0,wr_valid_q=0;
assign cov_req=cov_req_q&&!cancel;
assign wr_valid=wr_valid_q&&!cancel;
always @(posedge clk)begin
 done<=0;
 if(reset)begin
  state<=IDLE;cov_req_q<=0;cov_byte_addr<=0;
  wr_valid_q<=0;wr_byte_addr<=0;wr_big_endian_data<=0;
  busy<=0;invalid_dest<=0;popcount<=0;longwords_written<=0;
  field_row<=0;pixel_x<=0;word_acc<=0;covered<=0;
  cache_valid<=0;cache_tag<=0;cache_data<=0;
 end else if(cancel)begin
  state<=IDLE;cov_req_q<=0;wr_valid_q<=0;
  cov_byte_addr<=0;wr_byte_addr<=0;wr_big_endian_data<=0;
  busy<=0;done<=0;invalid_dest<=0;
  popcount<=0;longwords_written<=0;
  field_row<=0;pixel_x<=0;word_acc<=0;covered<=0;
  cache_valid<=0;cache_tag<=0;cache_data<=0;
 end else case(state)
 IDLE:if(start)begin
  scan_col_base<=field_origin_x+scrollx-framebuffer_dest[9:1];
  scan_row_base<=8'd8+scrolly-framebuffer_dest[17:10];
  field_row<=0;pixel_x<=0;word_acc<=0;covered<=0;
  cache_valid<=0;popcount<=0;longwords_written<=0;
  invalid_dest<=!dest_valid;
  busy<=dest_valid;
  if(dest_valid)state<=SETUP;
  else done<=1;
 end
 SETUP:begin
  if(bg_col[8])begin covered<=0;state<=PACK;end
  else if(cache_valid&&cache_tag==cov_index)begin
   covered<=cache_data[bit_index];
   state<=PACK;
  end else begin
   cov_byte_addr<=cov_index;
   cov_req_q<=1;
   state<=WAIT_COV;
  end
 end
 WAIT_COV:if(cov_ack)begin
  cov_req_q<=0;
  cache_valid<=1;cache_tag<=cov_byte_addr;cache_data<=cov_data;
  covered<=cov_data[bit_index];
  state<=COV_GAP;
 end
 COV_GAP:if(!cov_ack)state<=PACK;
 PACK:begin
  word_acc<=next_acc;
  popcount<=popcount+{12'd0,increment};
  if(end_x[4:0]==5'd31)begin
   pixel_x<=end_x;
   wr_valid_q<=1;
   wr_byte_addr<={11'h087,field_row,pixel_x[7:5],2'b00};
   wr_big_endian_data<=next_acc;
   state<=SEND;
  end else begin
   pixel_x<=end_x+1'b1;state<=SETUP;
  end
 end
 SEND:if(wr_ack)begin
  wr_valid_q<=0;
  longwords_written<=longwords_written+1'b1;
  state<=SEND_GAP;
 end
 SEND_GAP:if(!wr_ack)begin
  word_acc<=0;
  if(pixel_x==8'd255)begin
   pixel_x<=0;
   if(field_row==8'd223)begin
    busy<=0;done<=1;state<=IDLE;
   end else begin field_row<=field_row+1'b1;state<=SETUP;end
  end else begin pixel_x<=pixel_x+1'b1;state<=SETUP;end
 end
 default:state<=IDLE;
 endcase
end
endmodule
