// DR-B179: native Diamond Run background ROM, loaded from MRA index0.
// This is runtime RAM, not an embedded or distributed ROM image.
// MRA positions: 0x2C000-0x33FFF d11+d10, 0x34000-0x3BFFF d9+d8,
//                0x3C000-0x43FFF d7+d6. MAME bg planes in reverse order.
// Raw MiSTer ioctl bytes are captured before JTFRAME SWAB/SDRAM transforms.
// An incomplete/discontinuous BG download is fail-closed, never marked valid.
// Source-index0 download parity and actual hardware HPS timing need testing.
module diamrun_bg_download_bram_b179(
 input wire clk,
 input wire ioctl_rom,ioctl_wr,
 input wire [25:0] ioctl_addr,
 input wire [7:0] ioctl_dout,
 input wire [7:0] bg_code,bg_attr,
 input wire [3:0] bg_x,bg_y,
 output wire [2:0] pixel,
 output wire valid
);
 localparam [25:0] BG_FIRST=26'h2c000, BG_LAST=26'h43fff;
 // Physical 3x32KiB synchronous ROM shadow: 768Kbit of downloaded data.
 (* ramstyle = "M10K" *) reg [7:0] plane2 [0:32767];
 (* ramstyle = "M10K" *) reg [7:0] plane1 [0:32767];
 (* ramstyle = "M10K" *) reg [7:0] plane0 [0:32767];
 wire [9:0] tile_index={bg_attr[7:6],bg_code};
 wire [3:0] tile_x=bg_x ^ {4{bg_attr[4]}};
 wire [3:0] tile_y=bg_y ^ {4{bg_attr[5]}};
 wire [16:0] plane0_byte_addr,plane1_byte_addr,plane2_byte_addr;
 reg [7:0] r0,r1,r2;
 diamrun_bg_tile_pixel u_original_layout(
  .tile_index(tile_index),.x(tile_x),.y(tile_y),
  .plane0_addr(plane0_byte_addr),.plane1_addr(plane1_byte_addr),
  .plane2_addr(plane2_byte_addr),
  .plane0_byte(r0),.plane1_byte(r1),.plane2_byte(r2),
  .pixel_index(pixel)
 );
 wire writing=ioctl_rom && ioctl_wr &&
              (ioctl_addr>=BG_FIRST) && (ioctl_addr<=BG_LAST);
 wire [17:0] relative_addr=ioctl_addr[17:0]-BG_FIRST[17:0];
 wire [1:0] plane_sel=relative_addr[16:15];
 reg [18:0] expected=19'd0;
 reg in_progress=1'b0;
 reg bad=1'b0;
 reg complete=1'b0;
 // No module reset: global game reset may remain asserted WHILE loading.
 // The first BG byte starts a new sequence and invalidates any old image.
 always @(posedge clk) begin
   r0<=plane0[plane0_byte_addr[14:0]];
   r1<=plane1[plane1_byte_addr[14:0]];
   r2<=plane2[plane2_byte_addr[14:0]];
   if (writing) begin
     case(plane_sel)
       2'd0:plane2[relative_addr[14:0]]<=ioctl_dout;
       2'd1:plane1[relative_addr[14:0]]<=ioctl_dout;
       2'd2:plane0[relative_addr[14:0]]<=ioctl_dout;
       default: ;
     endcase
     if(ioctl_addr==BG_FIRST) begin
       in_progress<=1'b1;
       complete<=1'b0;
       bad<=1'b0;
       expected<={1'b0,BG_FIRST[17:0]}+19'd1;
     end else if(!in_progress || bad || ioctl_addr!={7'b0,expected}) begin
       bad<=1'b1;
       complete<=1'b0;
     end else if(ioctl_addr==BG_LAST) begin
       in_progress<=1'b0;
       complete<=1'b1;
     end else expected<=expected+19'd1;
   end
 end
 assign valid=complete && !bad && !ioctl_rom;
endmodule
