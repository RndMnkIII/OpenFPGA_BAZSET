// SPDX-License-Identifier: BSD-3-Clause
// Read-only aligned ROM transport; CPU ports cache tagged 32-bit words and
// assert WAIT_n on a miss. Tile deadlines retain priority over CPU/sprite demand.
// Backend accepts one word address, returns a word on a later cycle.
module licensed_upl_robokid_rom_mux(
 input wire clk,reset,
 input wire main_req,sound_req,
 input wire [18:0] main_addr,
 input wire [17:0] sound_addr,
 output wire main_wait_n,sound_wait_n,
 output wire [7:0] main_data,sound_data,
 input wire tile_req,sprite_req,
 input wire [1:0] tile_region,
 input wire [18:0] tile_addr,sprite_addr,
 output wire tile_ready,sprite_ready,
 output reg tile_valid,sprite_valid,
 output reg [31:0] tile_data,
 output reg [31:0] sprite_data,
 output wire mem_req,
 input wire mem_ready,
 output reg [21:0] mem_addr,
 input wire mem_valid,
 input wire [31:0] mem_data
);
 localparam IDLE=0,ISSUE=1,RESPONSE=2;
 reg [1:0] state,owner,rr;
 reg [1:0] sprite_byte;
 // Small distributed demand caches: no additional M10K blocks.
 // Main uses physical banked ROM word address; sound uses logical address.
 localparam MAIN_AB=7,SOUND_AB=6;
 reg [(1<<MAIN_AB)-1:0] main_cached;
 reg [(1<<SOUND_AB)-1:0] sound_cached;
 (* ramstyle="logic" *) reg [48-MAIN_AB:0] main_cache[0:(1<<MAIN_AB)-1];
 (* ramstyle="logic" *) reg [47-SOUND_AB:0] sound_cache[0:(1<<SOUND_AB)-1];
 reg [15:0] sound_pending_tag;
 wire [MAIN_AB-1:0] mi=main_addr[MAIN_AB+1:2];
  // Mix opcode/data and PCM region bits into sound cache index.
 // Upper logical tag is retained, so the combined index/tag remains injective.
 function [SOUND_AB-1:0] snd_index(input [15:0] wordaddr);
   snd_index=wordaddr[SOUND_AB-1:0] ^ {wordaddr[14],wordaddr[15],{(SOUND_AB-2){1'b0}}};
 endfunction
 wire [SOUND_AB-1:0] si=snd_index(sound_addr[17:2]);
 wire [48-MAIN_AB:0] main_word=main_cache[mi];
 wire [47-SOUND_AB:0] sound_word=sound_cache[si];
 wire mh=main_cached[mi]&&main_word[48-MAIN_AB:32]==main_addr[18:MAIN_AB+2];
 wire sh=sound_cached[si]&&sound_word[47-SOUND_AB:32]==sound_addr[17:SOUND_AB+2];
 assign main_wait_n=!main_req||mh;
 assign sound_wait_n=!sound_req||sh;
 assign main_data=main_word[8*main_addr[1:0]+:8];
 assign sound_data=sound_word[8*sound_addr[1:0]+:8];
 // Partition the tile cache by layer: foreground and each scrolling plane
 // have independent sets, so matching offsets cannot evict one another.
 // Synchronous RAM reads allow the cache data/tag store to infer M10K.
 localparam CACHE_AB=9;
 reg [(1<<CACHE_AB)-1:0] tile_cached;
 (* ramstyle="M10K, no_rw_check" *) reg [51:0] tile_cache[0:(1<<CACHE_AB)-1];
 reg [51:0] lookup_word;
 reg lookup_valid;
 reg [21:0] lookup_addr;
 reg [CACHE_AB-1:0] pending_index;
 reg sprite_cached;
 reg [19:0] sprite_tag;
 reg [31:0] sprite_word;
 wire [21:0] tile_phys=tile_base(tile_region)+{3'b0,tile_addr[18:2],2'b0};
 wire [21:0] sprite_phys=22'h1e8000+{3'b0,sprite_addr[18:2],2'b0};
 function [CACHE_AB-1:0] cache_index(input [1:0] region,input [18:0] a);
  reg [6:0] hash;
  begin
   if(region==3)hash=a[11:5]^{2'b0,a[16:12]}^{4'b0,a[4:2]};
   else hash={a[12:7],a[6]}^{a[18:13],1'b0}^{2'b0,a[5:2],1'b0};
   cache_index={region,hash};
  end
 endfunction
 wire [CACHE_AB-1:0] ti=cache_index(tile_region,tile_addr);
 wire lookup_match=lookup_valid&&lookup_addr==tile_phys;
 wire th=lookup_match&&tile_cached[ti]&&lookup_word[51:32]==tile_phys[21:2];
 wire sph=sprite_cached&&sprite_tag==sprite_phys[21:2];
 wire [3:0] request={sprite_req&&!sph,tile_req&&lookup_match&&!th,sound_req&&!sh,main_req&&!mh};
 // The address is already settled for the read clock. A pending miss owns
 // its captured index through the response, independent of live tile signals.
 always @(posedge clk)begin
   lookup_word<=tile_cache[ti];
   if(!reset&&state==RESPONSE&&mem_valid&&owner==2)tile_cache[pending_index]<={mem_addr[21:2],mem_data};
 end
 reg [1:0] select_client;
 reg found;
 integer j;
 reg [1:0] idx;
 always @*begin
  found=0;select_client=0;idx=0;
  for(j=0;j<4;j=j+1)begin
   idx=rr+j[1:0];
   if(request[idx]&&!found)begin found=1;select_client=idx;end
  end
  // Sprite DMA is only requested during vertical blank. Serve its word
  // demand before CPU misses, but preserve absolute tile deadline priority.
  if(request[3])begin found=1;select_client=3;end
  if(request[2])begin found=1;select_client=2;end
 end
 assign tile_ready=th||(state==IDLE&&found&&select_client==2);
 assign sprite_ready=sph||(state==IDLE&&found&&select_client==3);
 assign mem_req=state==ISSUE;
 function [21:0] tile_base(input [1:0] r);
 case(r)
  0:tile_base=22'h060000;1:tile_base=22'h0e0000;2:tile_base=22'h160000;default:tile_base=22'h1e0000;
 endcase
 endfunction
 always @(posedge clk)begin
  tile_valid<=0;sprite_valid<=0;
  if(reset)begin state<=IDLE;rr<=0;owner<=0;mem_addr<=0;main_cached<=0;sound_cached<=0;sound_pending_tag<=0;tile_data<=0;sprite_data<=0;sprite_byte<=0;tile_cached<=0;sprite_cached<=0;sprite_tag<=0;sprite_word<=0;lookup_valid<=0;lookup_addr<=0;pending_index<=0;end
  else begin
   lookup_valid<=1;
   lookup_addr<=tile_phys;
   if(state==RESPONSE&&mem_valid&&owner==2&&ti==pending_index)lookup_valid<=0;
   if(tile_req&&th)begin tile_data<=lookup_word[31:0];tile_valid<=1;end
   if(sprite_req&&sph)begin sprite_data<=sprite_word;sprite_valid<=1;end
   case(state)
   IDLE:if(found)begin
    owner<=select_client;rr<=select_client+2'd1;state<=ISSUE;
    case(select_client)
     0:mem_addr<={3'b0,main_addr[18:2],2'b0};
     1:begin mem_addr<=(sound_addr[17:16]==0?22'h050000:22'h0d0000)+{4'b0,sound_addr[17:2],2'b0};sound_pending_tag<=sound_addr[17:2];end
     2:begin mem_addr<=tile_phys;pending_index<=ti;end
     3:begin mem_addr<=22'h1e8000+{3'b0,sprite_addr[18:2],2'b0};sprite_byte<=sprite_addr[1:0];end
    endcase
   end
   ISSUE:if(mem_ready)state<=RESPONSE;
   RESPONSE:if(mem_valid)begin
    state<=IDLE;
    case(owner)
     0:begin main_cache[mem_addr[MAIN_AB+1:2]]<={mem_addr[18:MAIN_AB+2],mem_data};main_cached[mem_addr[MAIN_AB+1:2]]<=1;end
     1:begin sound_cache[snd_index(sound_pending_tag)]<={sound_pending_tag[15:SOUND_AB],mem_data};sound_cached[snd_index(sound_pending_tag)]<=1;end
     2:begin tile_data<=mem_data;tile_valid<=1;tile_cached[pending_index]<=1;end
     3:begin sprite_data<=mem_data;sprite_valid<=1;sprite_cached<=1;sprite_tag<=mem_addr[21:2];sprite_word<=mem_data;end
    endcase
   end
   default:state<=IDLE;
  endcase
  end
 end
endmodule







