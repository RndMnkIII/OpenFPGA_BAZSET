// DR-B186 raw original KH Diamond Run 6809 program ROM index0 shadow.
// MRA first 0x20000 bytes are the pinned original MAME 128KiB main CPU
// image for every *CPU-visible* ROM address 0x4000..0x1ffff.
// 0x0000..0x3fff filler differs from MAME's FF but is NEVER read as ROM.
// No copyrighted game ROM content embedded: HPS downloads runtime bytes.
// Replace JTFRAME main CPU SDRAM cache handshaking (B184 hard black screen).
module diamrun_mainrom_download_bram_b186 (
 input wire clk,
 input wire ioctl_rom,ioctl_wr,
 input wire [25:0] ioctl_addr,
 input wire [7:0] ioctl_dout,
 input wire [16:0] cpu_rom_byte_addr,
 output reg [7:0] cpu_rom_byte,
 output wire rom_valid,
 output reg [17:0] downloaded_bytes,
 output reg bad_download
);
 localparam [25:0] ROM_LAST=26'h01ffff;
 (* ramstyle="M10K" *) reg [7:0] original_main [0:131071];
 reg [25:0] expected=0;
 reg started=0,complete=0;
 wire writing=ioctl_rom && ioctl_wr && ioctl_addr<=ROM_LAST;
 always @(posedge clk) begin
   cpu_rom_byte<=original_main[cpu_rom_byte_addr];
   if(writing)begin
     original_main[ioctl_addr[16:0]]<=ioctl_dout;
     if(ioctl_addr==26'd0)begin
       started<=1'b1;
       complete<=1'b0;
       bad_download<=1'b0;
       expected<=26'd1;
       downloaded_bytes<=18'd1;
     end else if(!started || bad_download || ioctl_addr!=expected)begin
       bad_download<=1'b1;
       complete<=1'b0;
     end else if(ioctl_addr==ROM_LAST)begin
       started<=1'b0;
       complete<=1'b1;
       downloaded_bytes<=18'd131072;
     end else begin
       expected<=expected+26'd1;
       downloaded_bytes<=downloaded_bytes+18'd1;
     end
   end
 end
 assign rom_valid=complete && !bad_download && !ioctl_rom;
endmodule
