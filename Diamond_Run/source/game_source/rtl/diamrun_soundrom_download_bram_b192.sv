// BAZSET Diamond Run B192: original MAME d2 32KiB Z80 sound program ROM.
// HPS MiSTer MRA index0 contiguous bytes 0x24000..0x2bfff, NO EMBEDDED ROM.
// Mirrors already proven B186 main-CPU and B185 character ROM downloader:
// avoid donor JTFRAME SDRAM audio cache/WAIT deadlocks on physical MiSTer.
// Synchronous one-clock M10K read settles during each 3MHz Z80 bus cycle.
module diamrun_soundrom_download_bram_b192(
 input  wire        clk,
 input  wire        ioctl_rom,ioctl_wr,
 input  wire [25:0] ioctl_addr,
 input  wire [7:0]  ioctl_dout,
 input  wire [14:0] z80_rom_addr,
 output reg  [7:0]  z80_rom_byte,
 output wire        valid,
 output reg  [15:0] accepted_bytes=16'd0,
 output reg         bad_download=1'b0
);
 localparam [25:0] ROM_START=26'h024000;
 localparam [25:0] ROM_END  =26'h02bfff;
 (* ramstyle="M10K" *) reg [7:0] original_d2 [0:32767];
 reg [25:0] expected=ROM_START;
 reg started=1'b0, complete=1'b0;
 wire writing=ioctl_rom && ioctl_wr &&
              ioctl_addr>=ROM_START && ioctl_addr<=ROM_END;
 always @(posedge clk) begin
   z80_rom_byte<=original_d2[z80_rom_addr];
   if(writing) begin
     // HPS d2 START=0x24000 has bit14 HIGH, not a 32KiB boundary!
     // Its local 0..32767 ROM index equals download low15 XOR 0x4000.
     // Without the bit14 inversion the first boot opcode reads d2[16384].
     original_d2[{~ioctl_addr[14],ioctl_addr[13:0]}]<=ioctl_dout;
     if(ioctl_addr==ROM_START) begin
       started<=1'b1;
       complete<=1'b0;
       bad_download<=1'b0;
       expected<=ROM_START+26'd1;
       accepted_bytes<=16'd1;
     end else if(!started || bad_download || ioctl_addr!=expected) begin
       bad_download<=1'b1;
       complete<=1'b0;
     end else if(ioctl_addr==ROM_END) begin
       complete<=1'b1;
       started<=1'b0;
       accepted_bytes<=16'd32768;
     end else begin
       expected<=expected+26'd1;
       accepted_bytes<=accepted_bytes+16'd1;
     end
   end
 end
 // Never run Z80 until all original d2 bytes arrived intact, or during
 // another HPS ROM transfer (which could contain an updated d2 program).
 assign valid=complete && !bad_download && !ioctl_rom;
endmodule
