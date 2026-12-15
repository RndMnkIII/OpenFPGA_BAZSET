// BAZSET Kaneko Family: detect original game from real CPU ROM during HPS index-0 loading.
// All six official supplied ROM sets have unique 68000 program words at byte $008A.
// This avoids relying on index-1 MRA auxiliary image delivery by firmware.
// No ROM patches and no modification to original MAME ZIP filenames.
`timescale 1ns/1ps
`default_nettype none
module kaneko_family_rom_detect(
 input wire clk,
 input wire rst,
 input wire ioctl_download,
 input wire ioctl_wr,
 input wire [15:0] ioctl_index,
 input wire [26:0] ioctl_addr,
 input wire [15:0] ioctl_dout,
 output reg [2:0] game_id=3'd0,
 output reg signature_seen=1'b0,
 output reg marker_seen=1'b0
);
 reg loading_d=1'b0;
 // Signature match accommodates either byte-lane ordering of a wide HPS download.
 function automatic [3:0] decode_rom_word(input [15:0] word);
  case(word)
   16'h0cbe,16'hbe0c:decode_rom_word={1'b1,3'd0}; // bloodwar.zip
   16'h4200,16'h0042:decode_rom_word={1'b1,3'd1}; // gtmr.zip
   16'h43a0,16'ha043:decode_rom_word={1'b1,3'd2}; // gtmre.zip
   16'h43c6,16'hc643:decode_rom_word={1'b1,3'd3}; // gtmrusa.zip
   16'h61ea,16'hea61:decode_rom_word={1'b1,3'd4}; // gtmr2.zip (gtmr2a)
   16'h0492,16'h9204:decode_rom_word={1'b1,3'd5}; // bonkadv.zip
   default:decode_rom_word=4'h0;
  endcase
 endfunction
 wire [3:0] found=decode_rom_word(ioctl_dout);
 always @(posedge clk) begin
  loading_d<=ioctl_download && ioctl_index==16'd0;
  if(rst)begin
   game_id<=3'd0; signature_seen<=0; marker_seen<=0;loading_d<=0;
  end else begin
   if(ioctl_download&&ioctl_index==16'd0&&!loading_d)begin
    game_id<=3'd0;signature_seen<=0;marker_seen<=0;
   end
   if(ioctl_download&&ioctl_wr&&ioctl_index==16'd0&&ioctl_addr==27'h8a && found[3])begin
    game_id<=found[2:0];signature_seen<=1;
   end
   // Optional legacy MRA mode marker; the actual ROM content takes priority.
   if(ioctl_download&&ioctl_wr&&ioctl_index==16'd1&&ioctl_addr==27'd0)begin
    marker_seen<=1;
    if(!signature_seen && ioctl_dout[2:0]<=3'd5)
      game_id<=ioctl_dout[2:0];
   end
  end
 end
endmodule
`default_nettype wire
