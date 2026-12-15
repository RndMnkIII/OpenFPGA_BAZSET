// Rally2 B01 stock MiSTer arcade index254 DIP bridge (isolated source candidate).
// MAME0.289 gtmr2 DSW1: bits[15:8] are 8 physical SW1 switches;
// original default FF00, read by TOYBOX command 0x04.
// WIDE=1 HPS sends four 16-bit words at addresses 0,2,4,6.
// Stage full 64-bit stock host payload and publish ONLY on clean transfer end.
// ROM0 starts fresh game selection; ROM1 game marker and 249 metadata ignored.
// No inferred clocks, CPU stalls, reset-time RAM sweeps or Quartus exceptions.
`timescale 1ns/1ps
`default_nettype none
module kaneko_rally2_dip254_atomic(
 input wire clk,input wire rst,
 input wire ioctl_download,input wire ioctl_wr,
 input wire [15:0] ioctl_index,input wire [26:0] ioctl_addr,
 input wire [15:0] ioctl_dout,
 output logic [15:0] dsw=16'hff00,
 output logic seen=1'b0,
 output logic invalid=1'b0
);
 wire dip_stream=ioctl_download&&(ioctl_index==16'd254);
 wire rom0_stream=ioctl_download&&(ioctl_index==16'd0);
 logic dip_d=1'b0,rom0_d=1'b0;
 logic [63:0] staging=64'hffffffffffffffff;
 logic [2:0] words=0;
 logic bad_pending=1'b0;
 always_ff @(posedge clk) begin
  if(rst)begin
   dsw<=16'hff00;seen<=0;invalid<=0;
   dip_d<=0;rom0_d<=0;staging<='1;words<=0;bad_pending<=0;
  end else begin
   dip_d<=dip_stream;
   rom0_d<=rom0_stream;
   if(rom0_stream&&!rom0_d)begin
    // Revert to original physical DIP default on ROM set change.
    // Stock saved MRA DIP packet, when provided, takes precedence.
    dsw<=16'hff00;seen<=0;invalid<=0;
    staging<='1;words<=0;bad_pending<=0;
   end else if(dip_stream)begin
    if(!dip_d)begin
     staging<='1;words<=0;bad_pending<=0;invalid<=0;
    end
    if(ioctl_wr)begin
     if(!dip_d)begin
      if(ioctl_addr==27'd0)begin
       staging[15:0]<=ioctl_dout;words<=3'd1;
      end else bad_pending<=1;
     end else if(!bad_pending&&words<3'd4&&ioctl_addr=={23'd0,words,1'b0})begin
      case(words)
       3'd0:staging[15:0]<=ioctl_dout;
       3'd1:staging[31:16]<=ioctl_dout;
       3'd2:staging[47:32]<=ioctl_dout;
       3'd3:staging[63:48]<=ioctl_dout;
       default:bad_pending<=1;
      endcase
      words<=words+3'd1;
     end else bad_pending<=1;
    end
   end else if(dip_d)begin
    if(!bad_pending&&words==3'd4)begin
     // Byte0 is bits[7:0] of the host's first word; it represents
     // original physical DSW1 high byte (0x0100..0x8000).
     // Low byte of this original input port is not a DIP.
     dsw<={staging[7:0],8'h00};
     seen<=1;invalid<=0;
    end else begin
     // A truncated or unordered transfer may NOT expose partial DIPs.
     invalid<=1;
    end
   end
  end
 end
endmodule
`default_nettype wire
