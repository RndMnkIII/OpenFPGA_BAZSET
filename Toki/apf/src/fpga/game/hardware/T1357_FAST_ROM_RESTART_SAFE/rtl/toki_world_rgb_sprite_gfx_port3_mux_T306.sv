// Copyright (c) 2026 BAZSET. Independent original TAD World 1989.
// T306 physical-sdram port3 graphics arbitration: native BG/FG
// line renderer vs authentic sprite ROM prefetch. Both clients use
// T200/T194 shared SDRAM port3, respecting original HPS toki.zip.
// One outstanding owner-tagged request; no fake memory shadow.
// 60MHz clk_sys, no other clocks. Never release ownership until
// the actual physical 16bit original World ROM response arrives.
// Sprites are background priority only when RGB is NOT requesting.
// Confirm full per-line bandwidth and MAME real frame separately.
module toki_world_rgb_sprite_gfx_port3_mux_T306(
 input wire clk_sys,reset,
 input wire rgb_request_valid,
 output wire rgb_request_ready,
 input wire [2:0] rgb_request_owner,
 input wire [19:0] rgb_request_byte_addr,
 output wire rgb_response_valid,
 output wire [15:0] rgb_response_word,
 input wire sprite_request_valid,
 output wire sprite_request_ready,
 input wire [19:0] sprite_request_byte_addr,
 output wire sprite_response_valid,
 output wire [15:0] sprite_response_word,
 output wire physical_request_valid,
 input wire physical_request_ready,
 output wire [2:0] physical_request_owner,
 output wire [19:0] physical_request_byte_addr,
 input wire physical_response_valid,
 input wire [15:0] physical_response_word,
 output reg protocol_error,
 output reg [31:0] rgb_accepted,
 output reg [31:0] sprite_accepted,
 output reg [31:0] total_responses
);
 reg outstanding=0;
 reg last_owner_sprite=0;
 // V3-26 genuine fairness fix. Every contended issue alternates BG/FG
 // and sprite, so a continuously active renderer cannot lock sprite ROM out.
 // One outstanding transaction and physical reply owner stay unchanged.
 reg prefer_sprite=1'b1;
 wire can_accept=!outstanding || physical_response_valid;
 wire select_sprite=sprite_request_valid &&
       (!rgb_request_valid || prefer_sprite);
 // V3-65: accept a fresh request in the SAME FPGA clock that the
 // prior registered source-word reply is being retired. The physical
 // ROM fetcher owns an output register, so its address decoder can
 // already validate the next request without corrupting the old reply.
 wire retiring_old=outstanding && physical_response_valid;
 wire grant_slot=!outstanding || retiring_old;
 assign physical_request_valid=!reset && grant_slot &&
       (rgb_request_valid || sprite_request_valid);
 assign physical_request_owner=select_sprite?3'd3:rgb_request_owner;
 assign physical_request_byte_addr=select_sprite?
          sprite_request_byte_addr:rgb_request_byte_addr;
 assign rgb_request_ready=!reset && grant_slot &&
          rgb_request_valid && !select_sprite && physical_request_ready;
 assign sprite_request_ready=!reset && grant_slot &&
          select_sprite &&
          physical_request_ready;
 // V3-166: The physical fetcher already registers the returned word.
 // Decode its stable owner directly; avoid a redundant return register.
 assign rgb_response_valid=!reset && outstanding && physical_response_valid && !last_owner_sprite;
 assign sprite_response_valid=!reset && outstanding && physical_response_valid && last_owner_sprite;
 assign rgb_response_word=physical_response_word;
 assign sprite_response_word=physical_response_word;
 always @(posedge clk_sys) begin
   if(reset)begin
     outstanding<=0;last_owner_sprite<=0;prefer_sprite<=1'b1;
     rgb_accepted<=0;sprite_accepted<=0;total_responses<=0;
     protocol_error<=0;
   end else begin
     if(physical_response_valid && !outstanding)
       protocol_error<=1;
     if(physical_request_valid && physical_request_ready)begin
       if(outstanding && !retiring_old) protocol_error<=1;
       if(select_sprite)begin
         prefer_sprite<=1'b0;
         sprite_accepted<=sprite_accepted+1'b1;
         last_owner_sprite<=1;
       end else begin
         prefer_sprite<=1'b1;
         if(rgb_request_owner!=3'd1 && rgb_request_owner!=3'd2)
           protocol_error<=1;
         rgb_accepted<=rgb_accepted+1'b1;
         last_owner_sprite<=0;
       end
       outstanding<=1;
     end
     if(physical_response_valid && outstanding)begin
       total_responses<=total_responses+1'b1;
       outstanding<=(physical_request_valid && physical_request_ready);
     end
   end
 end
endmodule
