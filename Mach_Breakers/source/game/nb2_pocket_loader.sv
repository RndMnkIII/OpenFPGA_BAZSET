// Pocket ROM file -> NB-2 memory map. The file is a plain concatenation of the MAME chip files (no interleave),
// so its CRC32 follows from the published chip CRCs; the word interleave and byte swap are done here.
// One 32-bit file word per handshake (byte 0 in hw_data[31:24]); one or two memory writes each.
module nb2_pocket_loader #(parameter int GAME=0)(   // 0 The Outfoxies, 1 Mach Breakers
 input wire clk,reset,
 input wire hw_valid,input wire [25:0] hw_addr,input wire [31:0] hw_data,output reg hw_done,
 output reg mreq_valid,input wire mreq_ready,output reg [3:0] mreq_region,output reg [25:0] mreq_offset,
 output reg [31:0] mreq_wdata,output reg [3:0] mreq_be,input wire mrsp_valid,mrsp_err,
 output reg irom_we,output reg [12:0] irom_waddr,output reg [15:0] irom_wdata,
 input wire finish,output reg rom_loaded,output reg error
);
 import nb2_mem_pkg::*;
 localparam bit MB=GAME==1;
 // decode, registered once per file word
 reg [26:0] dst;reg pair,lane,swap,bios,bad;
 always @(posedge clk)begin
  pair<=0;lane<=0;swap<=0;bios<=0;bad<=0;dst<=27'h2000000;
  if(hw_addr<26'h1400000)begin                       // five L/U pairs of 2 MiB: L = bytes 0-1, U = bytes 2-3
   pair<=1;lane<=hw_addr[21];dst<=27'h2000000+{2'b0,hw_addr[24:22],hw_addr[20:2],3'b000};
  end else if(!MB)begin
   if(hw_addr<26'h1A00000)dst<={1'b0,hw_addr}-27'h1400000;          // rot0-2
   else if(hw_addr<26'h1C00000)dst<={1'b0,hw_addr}-27'h1A00000+27'h0800000;   // scr0
   else if(hw_addr<26'h1E00000)dst<={1'b0,hw_addr}-27'h1C00000+27'h1000000;   // voi0
   else if(hw_addr<26'h2000000)dst<={1'b0,hw_addr}-27'h1E00000+27'h1800000;   // shas
   else if(hw_addr<26'h2200000)dst<={1'b0,hw_addr}-27'h2000000+27'h1A00000;   // shar
   else if(hw_addr<26'h2300000)begin pair<=1;lane<=hw_addr[19];dst<=27'h1C00000+{7'b0,hw_addr[18:2],3'b000};end // mpru,mprl
   else if(hw_addr<26'h2400000)begin swap<=1;dst<={1'b0,hw_addr}-27'h2300000+27'h1D00000;end    // dat0-1
   else if(hw_addr<26'h2480000)dst<={1'b0,hw_addr}-27'h2400000+27'h1E00000;   // spr0
   else if(hw_addr<26'h2484000)begin bios<=1;dst<={1'b0,hw_addr}-27'h2480000+27'h1E80000;end
   else bad<=1;
  end else begin
   if(hw_addr<26'h1800000)dst<={1'b0,hw_addr}-27'h1400000;          // rot0-1
   else if(hw_addr<26'h1E00000)dst<={1'b0,hw_addr}-27'h1800000+27'h0800000;   // scr0-2
   else if(hw_addr<26'h2000000)dst<={1'b0,hw_addr}-27'h1E00000+27'h1000000;   // voi0
   else if(hw_addr<26'h2200000)dst<={1'b0,hw_addr}-27'h2000000+27'h1400000;   // voi1
   else if(hw_addr<26'h2300000)dst<={1'b0,hw_addr}-27'h2200000+27'h1800000;   // shas
   else if(hw_addr<26'h2380000)dst<={1'b0,hw_addr}-27'h2300000+27'h1A00000;   // shar
   else if(hw_addr<26'h2400000)dst<={1'b0,hw_addr}-27'h2380000+27'h1E00000;   // spr0
   else if(hw_addr<26'h2500000)begin pair<=1;lane<=hw_addr[19];dst<=27'h1C00000+{7'b0,hw_addr[18:2],3'b000};end
   else if(hw_addr<26'h2580000)begin swap<=1;dst<={1'b0,hw_addr}-27'h2500000+27'h1D00000;end    // dat0
   else if(hw_addr<26'h2584000)begin bios<=1;dst<={1'b0,hw_addr}-27'h2580000+27'h1E80000;end
   else bad<=1;
  end
 end
 // pair words: dst addresses the first of two longwords
 reg [2:0] st;reg half;loc_t loc;
 wire [26:0] cur=dst+(half?27'd4:27'd0);
 localparam S0=0,S1=1,S2=2,S3=3,S4=4,S5=5;
 wire [15:0] h=half?hw_data[15:0]:hw_data[31:16];
 always @(posedge clk)begin
  hw_done<=0;irom_we<=0;loc<=stream_to_region(cur);
  if(reset)begin st<=S0;half<=0;mreq_valid<=0;rom_loaded<=0;error<=0;end
  else begin
   if(finish&&!error)rom_loaded<=1;
   case(st)
    S0:if(hw_valid&&!hw_done)begin half<=0;st<=S1;end      // decode registers settle
    S1:st<=S2;
    S2:st<=S3;                                              // region lookup
    S3:begin
     if(bad||!loc.hit)begin error<=1;hw_done<=1;st<=S0;end
     else begin
      mreq_valid<=1;mreq_region<=loc.region;mreq_offset<={loc.offset[25:2],2'b00};
      if(pair)begin mreq_wdata<={h,h};mreq_be<=lane?4'b0011:4'b1100;end
      else begin mreq_wdata<=swap?{hw_data[23:16],hw_data[31:24],hw_data[7:0],hw_data[15:8]}:hw_data;mreq_be<=4'hf;end
      if(bios)begin irom_we<=1;irom_waddr<={hw_addr[13:2],1'b0};irom_wdata<={hw_data[23:16],hw_data[31:24]};end
      st<=S4;
     end
    end
    S4:begin
     if(mreq_valid&&mreq_ready)mreq_valid<=0;
     // second half with the (registered) answer, not with the grant: the grant is a long path
     if(bios&&mrsp_valid)begin irom_we<=1;irom_waddr<={hw_addr[13:2],1'b1};irom_wdata<={hw_data[7:0],hw_data[15:8]};end
     if(mrsp_valid)begin
      if(mrsp_err)error<=1;
      if(pair&&!half)begin half<=1;st<=S1;end else begin hw_done<=1;st<=S0;end
     end
    end
    default:st<=S0;
   endcase
  end
 end
endmodule
