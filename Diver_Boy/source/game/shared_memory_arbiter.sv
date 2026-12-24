// CPU word and sound byte arbitration. Optional one-word immutable sound ROM reuse.
module shared_memory_arbiter #(parameter bit SOUND_ROM_CACHE=0)(
 input wire clk,reset,
 input wire a_valid,input wire [21:0] a_addr,input wire a_write,input wire [15:0] a_data,input wire [1:0] a_be,
 output wire a_ready,output reg a_reply,output reg [15:0] a_rdata,
 input wire b_valid,input wire [21:0] b_addr,input wire b_write,input wire [7:0] b_data,
 output wire b_ready,output reg b_reply,output reg [7:0] b_rdata,
 output reg mem_valid,output reg [20:0] mem_word_addr,output reg mem_write,
 output reg [15:0] mem_data,output reg [1:0] mem_be,
 input wire mem_ready,mem_reply,input wire [15:0] mem_rdata
);
 // Registered mem_valid already identifies ISSUE; one bit identifies WAIT_REPLY.
 reg waiting,last;
 reg cache_valid;reg [13:0] cache_tag;reg [15:0] cache_word;
 // The ROM window is naturally aligned: 0x040000..0x047fff.
 wire b_rom=b_addr[21:15]==7'h08;
 wire fill_sound_rom=SOUND_ROM_CACHE&&!mem_write&&mem_word_addr[20:14]==7'h08;
 wire cache_hit=SOUND_ROM_CACHE&&b_rom&&!b_write&&cache_valid&&cache_tag==b_addr[14:1];
 wire pick_b=b_valid&&(!a_valid||!last);
 wire idle=!mem_valid&&!waiting;
 assign a_ready=idle&&a_valid&&!pick_b;
 assign b_ready=idle&&pick_b;
 task return_reply;
 begin
  // While active, last identifies the accepted owner; mem_be holds its byte lane.
  if(last)begin
   b_reply<=1;b_rdata<=mem_be[0]?mem_rdata[7:0]:mem_rdata[15:8];
   if(fill_sound_rom)begin cache_valid<=1;cache_tag<=mem_word_addr[13:0];cache_word<=mem_rdata;end
  end else begin a_reply<=1;a_rdata<=mem_rdata;end
  waiting<=0;
 end
 endtask
 always @(posedge clk)begin
  if(reset)begin waiting<=0;last<=1;cache_valid<=0;cache_tag<=0;cache_word<=0;mem_valid<=0;mem_word_addr<=0;mem_write<=0;mem_data<=0;mem_be<=0;a_reply<=0;b_reply<=0;a_rdata<=0;b_rdata<=0;end
  else begin
   a_reply<=0;b_reply<=0;
   if(mem_valid)begin
    if(mem_ready)begin mem_valid<=0;if(mem_reply)return_reply();else waiting<=1;end
   end else if(waiting)begin
    if(mem_reply)return_reply();
   end else if(a_ready||b_ready)begin
     last<=pick_b;
     if(SOUND_ROM_CACHE&&((pick_b&&b_write&&b_rom)||(!pick_b&&a_write&&a_addr[21:15]==7'h08)))cache_valid<=0;
     if(pick_b&&cache_hit)begin b_reply<=1;b_rdata<=b_addr[0]?cache_word[7:0]:cache_word[15:8];end
     else begin
      mem_valid<=1;
      if(pick_b)begin mem_word_addr<=b_addr[21:1];mem_write<=b_write;mem_data<={b_data,b_data};mem_be<=b_addr[0]?2'b01:2'b10;end
      else begin mem_word_addr<=a_addr[21:1];mem_write<=a_write;mem_data<=a_data;mem_be<=a_be;end
     end
    end
  end
 end
endmodule
