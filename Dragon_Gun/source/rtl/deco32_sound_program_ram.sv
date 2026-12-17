// Accepted host ROM words are mirrored into a dedicated synchronous HUC program RAM.
// 64KiB local storage avoids stretching HUC fetch timing on shared SDRAM.
// Byte lane order matches MRA little-endian words; no initialized production ROM.
module deco32_sound_program_ram(
 input wire host_clk,host_write,input wire [14:0] host_addr,input wire [15:0] host_word,
 input wire cpu_clk,cold_reset,game_reset,input wire [15:0] cpu_rom_addr,
 input wire [12:0] cpu_ram_addr,input wire cpu_ram_write,input wire [7:0] cpu_wdata,
 output wire [7:0] rom_data,output wire [7:0] ram_data,output wire local_reset
);
 // Preserve all 64 KiB with widths that map to native M10K geometries.
 
 
 
 
 reg game_reset_q,ram_ready;
 reg [12:0] clear_addr;
 
 wire [9:0] q10;wire [4:0] q5;wire q1;
 dg519_sound_bank #(.DW(10),.BA(10)) bank10(.host_clk(host_clk),.host_write(host_write),.host_addr(host_addr),.host_data(host_word[9:0]),.cpu_clk(cpu_clk),.cpu_addr(cpu_rom_addr[15:1]),.q(q10));
 dg519_sound_bank #(.DW(5),.BA(11)) bank5(.host_clk(host_clk),.host_write(host_write),.host_addr(host_addr),.host_data(host_word[14:10]),.cpu_clk(cpu_clk),.cpu_addr(cpu_rom_addr[15:1]),.q(q5));
 dg519_sound_bank #(.DW(1),.BA(13)) bank1(.host_clk(host_clk),.host_write(host_write),.host_addr(host_addr),.host_data(host_word[15]),.cpu_clk(cpu_clk),.cpu_addr(cpu_rom_addr[15:1]),.q(q1));
 wire [15:0] rom_q={q1,q5,q10};
 reg rom_lane;
 // The work RAM has one writer and a continuously clocked read port.
 // Keep the exact old-data read/write behavior; no added read cycle.
 wire work_we=!cold_reset&&!(game_reset&&!game_reset_q)&&
              (!ram_ready||(cpu_ram_write&&!game_reset));
 wire [12:0] work_wa=ram_ready?cpu_ram_addr:clear_addr;
 wire [7:0] work_wd=ram_ready?cpu_wdata:8'b0;
 dg541_work_bank #(.DW(5),.BA(11)) work5(.clk(cpu_clk),.we(work_we),.wa(work_wa),.wd(work_wd[4:0]),.ra(cpu_ram_addr),.q(ram_data[4:0]));
 dg541_work_bank #(.DW(2),.BA(12)) work2(.clk(cpu_clk),.we(work_we),.wa(work_wa),.wd(work_wd[6:5]),.ra(cpu_ram_addr),.q(ram_data[6:5]));
 dg541_work_bank #(.DW(1),.BA(13)) work1(.clk(cpu_clk),.we(work_we),.wa(work_wa),.wd(work_wd[7]),.ra(cpu_ram_addr),.q(ram_data[7]));

 
 always @(posedge cpu_clk)begin
 rom_lane<=cpu_rom_addr[0];
 
 if(cold_reset)begin clear_addr<=0;ram_ready<=0;game_reset_q<=0;end
 else begin
 game_reset_q<=game_reset;
 if(game_reset&&!game_reset_q)begin clear_addr<=0;ram_ready<=0;end
 else if(!ram_ready)begin
 
 if(&clear_addr)ram_ready<=1;else clear_addr<=clear_addr+1'b1;
 end
 end end
 assign rom_data=rom_lane?rom_q[15:8]:rom_q[7:0];
 assign local_reset=cold_reset||game_reset||!ram_ready;
endmodule

module dg519_sound_bank #(parameter integer DW=10,BA=10)(
 input wire host_clk,host_write,input wire [14:0] host_addr,input wire [DW-1:0] host_data,
 input wire cpu_clk,input wire [14:0] cpu_addr,output wire [DW-1:0] q);
 localparam NB=1<<(15-BA);
 reg [14-BA:0] selected;
 wire [DW-1:0] bank_q[0:NB-1];
 always @(posedge cpu_clk)selected<=cpu_addr[14:BA];
 genvar b;
 generate for(b=0;b<NB;b=b+1)begin:ram_bank
  (* ramstyle="M10K" *) reg [DW-1:0] words[0:(1<<BA)-1];
  reg [DW-1:0] data_q;
  always @(posedge host_clk)if(host_write&&host_addr[14:BA]==b)words[host_addr[BA-1:0]]<=host_data;
  always @(posedge cpu_clk)if(cpu_addr[14:BA]==b)data_q<=words[cpu_addr[BA-1:0]];
  assign bank_q[b]=data_q;
 end endgenerate
 assign q=bank_q[selected];
endmodule

module dg541_work_bank #(parameter DW=5,BA=11)(
 input wire clk,we,input wire [12:0] wa,ra,input wire [DW-1:0] wd,output wire [DW-1:0] q);
 localparam NB=1<<(13-BA),BW=NB==1?1:$clog2(NB);
 wire [BW-1:0] wb=wa>>BA,rb=ra>>BA;
 reg [BW-1:0] rb_q;
 wire [DW-1:0] bank_q[0:NB-1];
 always @(posedge clk)rb_q<=rb;
 genvar b;
 generate for(b=0;b<NB;b=b+1)begin:bank
  (* ramstyle="M10K" *) reg [DW-1:0] words[0:(1<<BA)-1];
  reg [DW-1:0] data_q;
  always @(posedge clk)begin
   if(we&&wb==b)words[wa[BA-1:0]]<=wd;
   if(rb==b)data_q<=words[ra[BA-1:0]];
  end
  assign bank_q[b]=data_q;
 end endgenerate
 assign q=bank_q[rb_q];
endmodule
