// DR-B185 original Diamond Run char d1 16 KiB from ROM0 0x20000..0x23fff.
// Avoid donor SDRAM char_ok cache timing gating every pixel. Exact raw
// MiSTer ioctl index0 stream, no embedded ROM/image at any synthesis stage.
// As per MAME pinned 2bpp layout, original diamrun_char_pixel owns bit order.
module diamrun_char_download_bram_b185 (
 input wire clk,
 input wire ioctl_rom,ioctl_wr,
 input wire [25:0] ioctl_addr,
 input wire [7:0] ioctl_dout,
 input wire [13:0] char_byte_addr,
 output reg [7:0] char_byte,
 output wire valid,
 output reg [15:0] accepted_bytes,
 output reg bad_download
);
 localparam [25:0] START=26'h20000, END_ADDR=26'h23fff;
 (* ramstyle="M10K" *) reg [7:0] chars [0:16383];
 reg [25:0] expected=START;
 reg started=1'b0,complete=1'b0;
 wire writing=ioctl_rom && ioctl_wr &&
              ioctl_addr>=START && ioctl_addr<=END_ADDR;
 always @(posedge clk) begin
   // Unconditionally read a single byte each cycle from block RAM.
   // Next 6MHz pixel is eight 48MHz cycles away, so the byte settles.
   char_byte<=chars[char_byte_addr];
   if(writing) begin
     chars[ioctl_addr[13:0]]<=ioctl_dout;
     if(ioctl_addr==START) begin
       started<=1'b1;
       complete<=1'b0;
       bad_download<=1'b0;
       accepted_bytes<=16'd1;
       expected<=START+26'd1;
     end else if(!started || bad_download || ioctl_addr!=expected) begin
       bad_download<=1'b1;
       complete<=1'b0;
     end else if(ioctl_addr==END_ADDR) begin
       complete<=1'b1;
       started<=1'b0;
       accepted_bytes<=16'd16384;
     end else begin
       expected<=expected+26'd1;
       accepted_bytes<=accepted_bytes+16'd1;
     end
   end
 end
 assign valid=complete && !bad_download && !ioctl_rom;
endmodule
