// T794 SOURCE-ONLY 3ROM owner-keyed BG FG sprite pair cache candidate.
// Copyright (c) 2026 BAZSET. Independent TAD World 1989
// original MAME sprite graphics shared SDRAM read-ahead.
// For World sprite row four words [0,2,64,66] actual original
// 15chip HPS byte addresses, fetch {0,2} or {64,66} in ONE
// physical SDRAM port3 2x16bit burst, retain next word raw.
// Next T306 owner3 logical byte address+2 returns from cache.
// BG/FG owners1/2 remain exact original T200 single-word reads.
// Does NOT claim complete PCB/DE10 timing; purely RTL source.
// No copyrighted ROM images or JT/Jotego dependent source.
module toki_world_gfx_port3_fetch_T343(
 input wire clk_sys,reset,rom_ready,
 input wire request_valid,
 output wire request_ready,
 input wire [2:0] request_owner,
 input wire [19:0] request_byte_address,
 output wire [24:1] phy_addr3,
 output wire [3:0] phy_len3,
 output reg phy_req3,
 input wire phy_ack3,
 input wire [15:0] phy_burst_dout,
 input wire phy_burst_valid,
 input wire phy_burst_owner,
 output wire response_valid,
 output wire [15:0] response_word,
 output wire [7:0] response_byte,
 output reg invalid_request,
 output reg protocol_error,
 output reg [31:0] accepted_requests,
 output reg [31:0] completed_requests,
 output reg [31:0] ignored_other_owner_beats,
 output reg [31:0] sprite_pair_cache_hits,
 output reg [31:0] sprite_pair_bursts
);
 localparam [1:0] IDLE=0,WAIT_ACK=1,EMIT=2,ADDR_SETUP=3;
 reg [1:0] state=IDLE;
 reg [2:0] owner_hold=0;
 reg [19:0] address_hold=0;
 reg [24:1] address_phys_hold=0;
 reg [15:0] captured_word=0;
 reg [1:0] captured_beat=0;
 reg pair_hold=0;
 reg cache_emit=0;
 reg [19:0] sprite_cache_addr=0;
 reg [15:0] sprite_cache_second_raw=0;
 reg sprite_cache_valid=0;
 // T794 isolated physical ROM word caches, one per immutable ROM owner.
 // Original BG and FG ROMs alternate: NEVER overwrite sprite's paired word.
 reg bg_cache_valid=0,fg_cache_valid=0;
 reg [19:0] bg_cache_addr=0,fg_cache_addr=0;
 reg [15:0] bg_cache_second_raw=0,fg_cache_second_raw=0;
 reg [31:0] bg_pair_hits=0,fg_pair_hits=0;
 reg [31:0] bg_pair_bursts=0,fg_pair_bursts=0;
 wire [2:0] decoder_owner =
    (state==IDLE)?request_owner:owner_hold;
 wire [19:0] decoder_address =
    (state==IDLE)?request_byte_address:address_hold;
 wire [15:0] native_word;
 wire [7:0] native_byte;
 wire [24:1] mapped_address;
 wire request_region_valid;
 wire next_request_region_valid;
 toki_world_rom_phys_decode_T194 converter(
  .owner(decoder_owner),.source_byte_address(decoder_address),
  .physical_sdram_word(captured_word),
  .physical_word_address(),
  .valid(request_region_valid),
  .native_word(native_word),.native_byte(native_byte),
  .gfx_word_byte_swap()
 );
 // T864 source-level STA topology: the physical SDRAM address register
 // reads ONLY the source-synchronous captured graphics owner/address.
 // The original T194 instance above is still used for current request
 // validation and for native word/byte swapping after ROM response.
 // A second T194 instance is pure combinational and optimized by Quartus
 // to the fields that drive address_phys_hold in ADDR_SETUP only.
 // No T312 busy -> current live request_owner -> address_phys_hold cone.
 // Isolated incoming owner validator: the old response decoder must
 // remain on owner_hold during EMIT, even as next client becomes ready.
 toki_world_rom_phys_decode_T194 next_rom_validity(
 .owner(request_owner),.source_byte_address(request_byte_address),
 .physical_sdram_word(16'd0),.physical_word_address(),
 .valid(next_request_region_valid),.native_word(),.native_byte(),.gfx_word_byte_swap()
 );
 toki_world_rom_phys_decode_T194 physical_address_registered_only(
  .owner(owner_hold),.source_byte_address(address_hold),
  .physical_sdram_word(16'h0000),
  .physical_word_address(mapped_address),
  .valid(),.native_word(),.native_byte(),.gfx_word_byte_swap()
 );
 assign phy_addr3=address_phys_hold;
 assign phy_len3=pair_hold?4'd2:4'd1;
 wire emit_valid=cache_emit || (captured_beat==(pair_hold?2'd2:2'd1));
 wire single_beat_reply=(state==WAIT_ACK && physical_ack &&
     !pair_hold && physical_beat && completed_beats==3'd1 && !protocol_error);
 wire tagged_reply=(state==ADDR_SETUP && tagged_hit && !reset && !protocol_error);
 assign response_valid=tagged_reply || ((state==EMIT) && !reset && !protocol_error && emit_valid)
                  || single_beat_reply;
 // T306 can retire old and accept next in same clk.
 // T883 real physical *one-beat* SDRAM replies are bypassed directly
 // to the current owner; T306 can retire that old word while issuing
 // the NEXT owner/address on the SAME 60MHz edge. Previously this
 // one-beat case forced another IDLE request bubble despite T306
 // already supporting simultaneous retire/accept.
 assign request_ready=(state==IDLE || (state==EMIT && response_valid) ||
                      single_beat_reply || tagged_reply) &&
                    rom_ready && !reset && !cache_initializing && !invalid_request && !protocol_error;
 wire [15:0] single_beat_native_word;
 wire [7:0] single_beat_native_byte;
 // Source and current SDRAM word are both stable on a full ACK cycle.
 toki_world_rom_phys_decode_T194 single_beat_bypass(
 .owner(owner_hold),.source_byte_address(address_hold),
 .physical_sdram_word(phy_burst_dout),.physical_word_address(),
 .valid(),.native_word(single_beat_native_word),
 .native_byte(single_beat_native_byte),.gfx_word_byte_swap()
 );
 wire [15:0] tagged_native_word;
 wire [7:0] tagged_native_byte;
 toki_world_rom_phys_decode_T194 tagged_decode(.owner(owner_hold),.source_byte_address(address_hold),.physical_sdram_word(lookup_entry[15:0]),.physical_word_address(),.valid(),.native_word(tagged_native_word),.native_byte(tagged_native_byte),.gfx_word_byte_swap());
 assign response_word=tagged_reply?tagged_native_word:single_beat_reply?single_beat_native_word:native_word;
 assign response_byte=tagged_reply?tagged_native_byte:single_beat_reply?single_beat_native_byte:native_byte;
 wire accept=request_valid && request_ready && next_request_region_valid;
 // V3-175: BG/FG address has 15 unchanged low WORD bits;
 // upper nine bits are fixed region base plus three address bits.
 // Register address and request together at accept, retaining the
 // existing ADDR_SETUP stage for sprite timing.
 wire fast_rgb=(request_owner==3'd1 || request_owner==3'd2);
 wire [8:0] fast_rgb_base = (request_owner == 3'd1) ? 9'd9 : 9'd17;
 wire [8:0] fast_rgb_hi = fast_rgb_base + {6'b0, request_byte_address[18:16]};
 wire [23:0] fast_rgb_address={fast_rgb_hi,request_byte_address[15:1]};

 wire sprite_hit=(request_owner==3'd3) && sprite_cache_valid &&
          sprite_cache_addr==request_byte_address;
 wire bg_hit=(request_owner==3'd1) && bg_cache_valid &&
          bg_cache_addr==request_byte_address;
 wire fg_hit=(request_owner==3'd2) && fg_cache_valid &&
          fg_cache_addr==request_byte_address;
 wire hit=sprite_hit|bg_hit|fg_hit;
 // Exactly two consecutive *native* ROM words; do not cross BG/FG
 // 512KiB or sprite 1MiB boundaries. ROM is immutable while game runs.
 // Experimental unused-word avoidance; real BG/FG sequential hit
 // distribution still unknown, only the four-scene stress is simulated.
 // V3-715: owner hardware duplicates the second word in adjacent READs.
 // Use independently addressed single-word transactions for sprite ROM only.
 wire pair_start=!request_byte_address[1] &&
          request_owner==3'd3 && request_byte_address<=20'hffffc;
 wire physical_beat=phy_burst_valid && phy_burst_owner && state==WAIT_ACK;
 wire physical_ack=(state==WAIT_ACK) && (phy_ack3==phy_req3);
 wire [2:0] completed_beats=
    {1'b0,captured_beat} + {2'd0,physical_beat};
 // Immutable ROM cache. One registered read at request acceptance, one
 // registered write after a complete owned physical response. No bursts.
 // Full address/owner tags prevent aliases. Explicit bypass for a
 // same-address read/write avoids device-specific RAM collision behavior.
 // Two-way 512-set paired cache: same 2048 data words, both halves
 // of a completed pair retained. Independent validity for single reads.
 localparam integer INDEX_W=9;
 localparam integer CACHE_SETS=1<<INDEX_W;
 (* ramstyle="M10K" *) reg [45:0] cache0[0:CACHE_SETS-1];
 (* ramstyle="M10K" *) reg [45:0] cache1[0:CACHE_SETS-1];
 (* ramstyle="MLAB" *) reg victim[0:CACHE_SETS-1];
 reg cache_initializing=1;
 reg [INDEX_W-1:0] init_index=0;
 reg [45:0] q0,q1,forward_q;
 reg victim_q,forward_victim;
 reg forward0=0,forward1=0,forward_lru=0,fill_way=0;
 reg [45:0] fill_previous=0;
 wire [20:0] key_in={request_owner,request_byte_address[19:2]};
 wire [20:0] key_hold={owner_hold,address_hold[19:2]};
 wire [8:0] index_in=key_in[8:0]^key_in[17:9]^{6'b0,key_in[20:18]};
 wire [8:0] index_hold=key_hold[8:0]^key_hold[17:9]^{6'b0,key_hold[20:18]};
 wire [45:0] entry0=forward0?forward_q:q0;
 wire [45:0] entry1=forward1?forward_q:q1;
 wire lru=forward_lru?forward_victim:victim_q;
 wire match0=(|entry0[45:44])&&entry0[43:32]==key_hold[20:9];
 wire match1=(|entry1[45:44])&&entry1[43:32]==key_hold[20:9];
 wire hit0=match0&&(address_hold[1]?entry0[45]:entry0[44]);
 wire hit1=match1&&(address_hold[1]?entry1[45]:entry1[44]);
 wire tagged_hit=hit0||hit1;
 wire [45:0] selected_entry=hit0?entry0:entry1;
 wire [15:0] lookup_entry=address_hold[1]?selected_entry[31:16]:selected_entry[15:0];
 wire [15:0] single_data=physical_beat?phy_burst_dout:captured_word;
 wire fill_owned=physical_ack && completed_beats==(pair_hold?3'd2:3'd1) && !protocol_error && !reset;
 wire [45:0] fill_entry=pair_hold?{2'b11,key_hold[20:9],phy_burst_dout,captured_word}:
 address_hold[1]?{1'b1,fill_previous[44],key_hold[20:9],single_data,fill_previous[15:0]}:
 {fill_previous[45],1'b1,key_hold[20:9],fill_previous[31:16],single_data};
 wire new_victim=fill_owned?!fill_way:hit0;
 wire touch=fill_owned||(state==ADDR_SETUP&&tagged_hit&&!reset&&!protocol_error);
 // Empty-set hint: only bypass synchronous lookup when no valid line
 // has ever been installed in this set in the current ROM epoch.
 // No speculative requests. Same-cycle fill into this set disables hint.
 reg [CACHE_SETS-1:0] occupied;
 // P018: always decode physical address from registered logical request.
 // Retain tagged cache and burst behavior; a cold BG/FG miss costs one clock.
 wire fast_empty_rgb=1'b0;
 always @(posedge clk_sys)begin
   if(cache_initializing&&!reset)occupied[init_index]<=0;
   else if(fill_owned)occupied[index_hold]<=1;
 end

 reg [31:0] tagged_hits=0,tagged_misses=0;
 always @(posedge clk_sys)begin
   if(accept)begin q0<=cache0[index_in];q1<=cache1[index_in];victim_q<=victim[index_in];end
   if(cache_initializing && !reset)begin cache0[init_index]<=0;cache1[init_index]<=0;victim[init_index]<=0;end
   else begin
     if(fill_owned)begin
       if(fill_way)cache1[index_hold]<=fill_entry;
       else cache0[index_hold]<=fill_entry;
     end
     if(touch)victim[index_hold]<=new_victim;
   end
 end
 always @(posedge clk_sys)begin
   if(reset)begin cache_initializing<=1;init_index<=0;forward0<=0;forward1<=0;forward_lru<=0;fill_way<=0;fill_previous<=0;end
   else begin
     if(cache_initializing)begin
       if(init_index==CACHE_SETS-1)cache_initializing<=0;
       else init_index<=init_index+1'b1;
     end
     if(state==ADDR_SETUP && !tagged_hit)begin
       fill_way<=match0?1'b0:match1?1'b1:!(|entry0[45:44])?1'b0:!(|entry1[45:44])?1'b1:lru;
       fill_previous<=match0?entry0:match1?entry1:46'd0;
     end
     if(accept&&fast_empty_rgb)begin fill_way<=0;fill_previous<=0;end
     if(accept)begin
       forward0<=fill_owned&&index_in==index_hold&&!fill_way;
       forward1<=fill_owned&&index_in==index_hold&&fill_way;
       forward_q<=fill_entry;
       forward_lru<=touch&&index_in==index_hold;
       forward_victim<=new_victim;
     end
   end
 end
 always @(posedge clk_sys)begin
  if(reset)begin
   state<=IDLE;owner_hold<=0;address_hold<=0;tagged_hits<=0;tagged_misses<=0;
   address_phys_hold<=0;phy_req3<=0;captured_word<=0;
   captured_beat<=0;pair_hold<=0;
   sprite_cache_addr<=0;sprite_cache_second_raw<=0;
   sprite_cache_valid<=0;cache_emit<=0;
   bg_cache_valid<=0;fg_cache_valid<=0;
   bg_cache_addr<=0;fg_cache_addr<=0;
   bg_cache_second_raw<=0;fg_cache_second_raw<=0;
   bg_pair_hits<=0;fg_pair_hits<=0;
   bg_pair_bursts<=0;fg_pair_bursts<=0;
   invalid_request<=0;protocol_error<=0;
   accepted_requests<=0;completed_requests<=0;
   ignored_other_owner_beats<=0;
   sprite_pair_cache_hits<=0;sprite_pair_bursts<=0;
  end else begin
   case(state)
    IDLE:begin
     if(request_valid && rom_ready && !next_request_region_valid)
       invalid_request<=1;
     if(accept)begin
      owner_hold<=request_owner;
      address_hold<=request_byte_address;
      accepted_requests<=accepted_requests+1'b1;
      if(hit)begin
       captured_word<=sprite_hit ? sprite_cache_second_raw :
                      bg_hit ? bg_cache_second_raw : fg_cache_second_raw;
       if(sprite_hit)begin
        sprite_cache_valid<=0;
        sprite_pair_cache_hits<=sprite_pair_cache_hits+1'b1;
       end
       if(bg_hit)begin bg_cache_valid<=0;bg_pair_hits<=bg_pair_hits+1'b1;end
       if(fg_hit)begin fg_cache_valid<=0;fg_pair_hits<=fg_pair_hits+1'b1;end
       cache_emit<=1;
       state<=EMIT;
      end else begin
       // T863: latch the selected owner's logical request first.
       // Holding off phys grant for ONE 60 MHz edge removes the true
       // T862 T312 busy -> T343 physical address 25-bit critical path.
       // In ADDR_SETUP, ROM decoder reads stable registered owner_hold
       // and address_hold; output phy_req3/address_phys_hold become
       // registered together before hardware reads either value.
       cache_emit<=0;
       pair_hold<=pair_start;
       captured_beat<=0;
       if(pair_start && request_owner==3'd3)
         sprite_pair_bursts<=sprite_pair_bursts+1'b1;
       if(pair_start && request_owner==3'd1)
         bg_pair_bursts<=bg_pair_bursts+1'b1;
       if(pair_start && request_owner==3'd2)
         fg_pair_bursts<=fg_pair_bursts+1'b1;
       if(fast_empty_rgb)begin
           address_phys_hold<=fast_rgb_address;
           phy_req3<=~phy_req3;
           state<=WAIT_ACK;
           tagged_misses<=tagged_misses+1'b1;
         end else state<=ADDR_SETUP;
      end
     end
    end
    ADDR_SETUP:begin
      // No accept while state != IDLE; native source stable for a cycle.
      if(tagged_hit)begin
       tagged_hits<=tagged_hits+1'b1;
       completed_requests<=completed_requests+1'b1;
       if(accept)begin
         owner_hold<=request_owner;address_hold<=request_byte_address;
         accepted_requests<=accepted_requests+1'b1;
         // Honor pending paired word and next pair eligibility even on a
         // same-edge tagged-cache retire/accept. No extra bus latency.
         if(hit)begin
           captured_word<=sprite_hit?sprite_cache_second_raw:bg_hit?bg_cache_second_raw:fg_cache_second_raw;
           if(sprite_hit)begin sprite_cache_valid<=0;sprite_pair_cache_hits<=sprite_pair_cache_hits+1'b1;end
           if(bg_hit)begin bg_cache_valid<=0;bg_pair_hits<=bg_pair_hits+1'b1;end
           if(fg_hit)begin fg_cache_valid<=0;fg_pair_hits<=fg_pair_hits+1'b1;end
           cache_emit<=1;state<=EMIT;
         end else begin
           cache_emit<=0;pair_hold<=pair_start;captured_beat<=0;if(fast_empty_rgb)begin
           address_phys_hold<=fast_rgb_address;
           phy_req3<=~phy_req3;
           state<=WAIT_ACK;
           tagged_misses<=tagged_misses+1'b1;
         end else state<=ADDR_SETUP;
           if(pair_start&&request_owner==3'd3)sprite_pair_bursts<=sprite_pair_bursts+1'b1;
         end
       end else state<=IDLE;
      end else begin
       address_phys_hold<=mapped_address;
       phy_req3<=~phy_req3;
       state<=WAIT_ACK;tagged_misses<=tagged_misses+1'b1;
      end
    end
    WAIT_ACK:begin
     if(phy_burst_valid && !phy_burst_owner)
       ignored_other_owner_beats<=ignored_other_owner_beats+1'b1;
     if(physical_beat)begin
      if(captured_beat==0)captured_word<=phy_burst_dout;
      else if(pair_hold && captured_beat==1)begin
       if(owner_hold==3'd3)begin
        sprite_cache_second_raw<=phy_burst_dout;
        sprite_cache_addr<=address_hold+20'd2;
        sprite_cache_valid<=1;
       end else if(owner_hold==3'd1)begin
        bg_cache_second_raw<=phy_burst_dout;
        bg_cache_addr<=address_hold+20'd2;
        bg_cache_valid<=1;
       end else if(owner_hold==3'd2)begin
        fg_cache_second_raw<=phy_burst_dout;
        fg_cache_addr<=address_hold+20'd2;
        fg_cache_valid<=1;
       end else protocol_error<=1;
      end else protocol_error<=1;
      captured_beat<=captured_beat+1'b1;
     end
     if(physical_ack)begin
      if(completed_beats!=(pair_hold?3'd2:3'd1))
       protocol_error<=1;
      if(phy_addr3!==address_phys_hold)
       protocol_error<=1;
      if(single_beat_reply)begin
       // Old word has been presented combinationally from the current
       // physical beat and current owner_hold; hand off the next
       // request to newly registered owner_hold/address_hold NOW.
       completed_requests<=completed_requests+1'b1;
       if(accept)begin
        owner_hold<=request_owner;
        address_hold<=request_byte_address;
        accepted_requests<=accepted_requests+1'b1;
        if(hit)begin
         captured_word<=sprite_hit ? sprite_cache_second_raw :
                        bg_hit ? bg_cache_second_raw : fg_cache_second_raw;
         if(sprite_hit)begin
          sprite_cache_valid<=0;
          sprite_pair_cache_hits<=sprite_pair_cache_hits+1'b1;
         end
         if(bg_hit)begin
          bg_cache_valid<=0;bg_pair_hits<=bg_pair_hits+1'b1;
         end
         if(fg_hit)begin
          fg_cache_valid<=0;fg_pair_hits<=fg_pair_hits+1'b1;
         end
         cache_emit<=1;
         state<=EMIT;
        end else begin
         cache_emit<=0;
         pair_hold<=pair_start;
         captured_beat<=0;
         if(pair_start && request_owner==3'd3)
          sprite_pair_bursts<=sprite_pair_bursts+1'b1;
         if(fast_empty_rgb)begin
           address_phys_hold<=fast_rgb_address;
           phy_req3<=~phy_req3;
           state<=WAIT_ACK;
           tagged_misses<=tagged_misses+1'b1;
         end else state<=ADDR_SETUP;
        end
       end else state<=IDLE;
      end else state<=EMIT;
     end
    end
    EMIT:begin
     if(!emit_valid)protocol_error<=1;
     if(emit_valid)completed_requests<=completed_requests+1'b1;
     cache_emit<=0;
     if(accept && emit_valid)begin
      owner_hold<=request_owner;
      address_hold<=request_byte_address;
      accepted_requests<=accepted_requests+1'b1;
      if(hit)begin
       captured_word<=sprite_hit ? sprite_cache_second_raw :
                      bg_hit ? bg_cache_second_raw : fg_cache_second_raw;
       if(sprite_hit)begin
        sprite_cache_valid<=0;
        sprite_pair_cache_hits<=sprite_pair_cache_hits+1'b1;
       end
       if(bg_hit)begin bg_cache_valid<=0;bg_pair_hits<=bg_pair_hits+1'b1;end
       if(fg_hit)begin fg_cache_valid<=0;fg_pair_hits<=fg_pair_hits+1'b1;end
       cache_emit<=1;
       state<=EMIT;
      end else begin
       pair_hold<=pair_start;
       captured_beat<=0;
       if(pair_start && request_owner==3'd3)
         sprite_pair_bursts<=sprite_pair_bursts+1'b1;
       if(pair_start && request_owner==3'd1)
         bg_pair_bursts<=bg_pair_bursts+1'b1;
       if(pair_start && request_owner==3'd2)
         fg_pair_bursts<=fg_pair_bursts+1'b1;
       if(fast_empty_rgb)begin
           address_phys_hold<=fast_rgb_address;
           phy_req3<=~phy_req3;
           state<=WAIT_ACK;
           tagged_misses<=tagged_misses+1'b1;
         end else state<=ADDR_SETUP;
      end
     end else state<=IDLE;
    end
    default:begin state<=IDLE;protocol_error<=1;end
   endcase
  end
 end
endmodule
