// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02 Pocket fixed-size asset parser, behind the ordered APF CDC FIFO.
// Input words are normalized to file order (first byte in [31:24]).
// Container header: EXP2, B96 board metadata/version/reserved, body length,
// reserved zero. Payload is the exact B96 MRA index-0 byte stream.
// This logic does not itself acknowledge APF slot requests or release CPU.
module expro02_pocket_asset_parser #(
 parameter integer BODY_BYTES=32'h00b00000
)(
 input logic clk,reset,start,
 input logic word_valid,input logic [31:0] word_addr,word_data,
 output logic word_ready,input logic end_session,
 input logic ioctl_wait,
 output logic ioctl_download,ioctl_wr,
 output logic [26:0] ioctl_addr,output logic [15:0] ioctl_dout,
 output logic [7:0] board_metadata,
 output logic stream_done,fault
);
 localparam [31:0] TOTAL=BODY_BYTES+16;
 logic active,header_done,pending,half,ended;
 logic [31:0] accepted,retired;
 logic [31:0] buffer_q;
 wire offer=word_valid&&word_ready;
 wire [31:0] accepted_next=accepted+(offer?32'd4:32'd0);
 assign word_ready=active&&!fault&&!pending&&!ended;
 assign ioctl_download=active&&header_done&&!fault;
 assign ioctl_wr=ioctl_download&&pending&&!ioctl_wait;
 assign ioctl_addr=retired[26:0];
 // B96 downloader expects the MiSTer little-endian ioctl halfword, then
 // performs the original swap itself before passing to 68k memory.
 assign ioctl_dout=half?{buffer_q[7:0],buffer_q[15:8]}:{buffer_q[23:16],buffer_q[31:24]};
 always_ff @(posedge clk)begin
  if(reset)begin
   active<=0;header_done<=0;pending<=0;half<=0;ended<=0;accepted<=0;retired<=0;
   buffer_q<=0;board_metadata<=0;stream_done<=0;fault<=0;
  end else if(start)begin
   if(active)begin fault<=1;stream_done<=0;end
   else begin active<=1;header_done<=0;pending<=0;half<=0;ended<=0;accepted<=0;retired<=0;buffer_q<=0;board_metadata<=0;stream_done<=0;fault<=0;end
  end else if(active&&!fault)begin
   if(offer)begin
    if(word_addr!=accepted||accepted>=TOTAL)fault<=1;
    else begin
     accepted<=accepted+4;
     case(accepted)
      0:if(word_data!=32'h45585032)fault<=1;
      4:begin
       if(word_data[27:24]>4'd8||word_data[23:0]!=24'h010000||word_data[29:28]!=0)fault<=1;
       else board_metadata<=word_data[31:24];
      end
      8:if(word_data!=BODY_BYTES)fault<=1;
      12:if(word_data!=0)fault<=1;else header_done<=1;
      default:begin pending<=1;half<=0;buffer_q<=word_data;end
     endcase
    end
   end
   if(ioctl_wr)begin
    retired<=retired+2;
    if(half)begin pending<=0;half<=0;end
    else half<=1;
   end
   // End may share the last accepted host word; do not lose that word.
   if(end_session)begin
    if(ended||accepted_next!=TOTAL)fault<=1;
    else ended<=1;
   end
   if(ended&&!pending&&retired==BODY_BYTES)begin active<=0;stream_done<=1;end
  end
 end
endmodule
