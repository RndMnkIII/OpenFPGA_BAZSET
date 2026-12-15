// Diamond Run Pocket candidate: compact 80KiB native main ROM storage.
// Retains B186 interface, byte-stream guard, and one-clock synchronous read.
// Reachability proven against diamrun_main_map.sv with exhaustive synthetic tests.
// This is source only, not integrated or fitted. No game ROM data included.
module diamrun_mainrom_download_bram_compact (
 input wire clk,
 input wire ioctl_rom,ioctl_wr,
 input wire [25:0] ioctl_addr,
 input wire [7:0] ioctl_dout,
 input wire [16:0] cpu_rom_byte_addr,
 output wire [7:0] cpu_rom_byte,
 output wire rom_valid,
 output reg [17:0] downloaded_bytes,
 output reg bad_download
);
 localparam [25:0] ROM_LAST=26'h01ffff;
 // Original CPU-visible 0x4000..0x17fff = 80KiB.
 // Split into 16KiB low and 64KiB upper to avoid a rounded 128KiB depth.
 // Upper low 16 address bits wrap exactly once over this 64KiB interval,
 // so no subtractor is required and no valid addresses alias.
 (* ramstyle="M10K" *) reg [7:0] low_bank [0:16383];
 (* ramstyle="M10K" *) reg [7:0] high_bank [0:65535];
 reg [7:0] low_read,high_read;
 reg low_select,high_select;
 wire [16:0] read_addr=cpu_rom_byte_addr;
 reg [25:0] expected=0;
 reg started=0,complete=0;
 wire writing=ioctl_rom && ioctl_wr && ioctl_addr<=ROM_LAST;
 // Unreachable CPU addresses return 0xff: they are never consumed as ROM.
 assign cpu_rom_byte=low_select ? low_read : high_select ? high_read : 8'hff;
 always @(posedge clk) begin
   low_read<=low_bank[read_addr[13:0]];
   high_read<=high_bank[read_addr[15:0]];
   low_select<=read_addr>=17'h04000 && read_addr<17'h08000;
   high_select<=read_addr>=17'h08000 && read_addr<17'h18000;
   if(writing)begin
     if(ioctl_addr>=26'h04000 && ioctl_addr<26'h08000)
       low_bank[ioctl_addr[13:0]]<=ioctl_dout;
     if(ioctl_addr>=26'h08000 && ioctl_addr<26'h18000)
       high_bank[ioctl_addr[15:0]]<=ioctl_dout;
     // Preserve full original raw image sequence validation including filler
     // and data outside the actual selected CPU map.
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
