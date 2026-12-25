// Unified tile/sprite graphics ROM burst interface.
// Address map (byte): tile0 0, tile1 0x020000, tile2 0x140000,
// packed sprite 0x540000. Same total ROM storage as independent regions.
// Backend returns consecutive bytes in little-endian order; tile pair
// decoder requires big-endian words, so swap within each 16-bit beat.
// Round robin by burst, optional tile urgency (may defer sprite).
module deco32_gfx_backend_wide #(parameter integer PREDECODE=0, parameter integer HELD_REPLY_ONLY=0, parameter bit TILE_NARROW_QUAD=0)(
 input wire clk,reset,tile_urgent,
 input wire tile_req,input wire [1:0] tile_region,input wire [21:0] tile_addr,
 output wire tile_done,output wire [63:0] tile_data,
 input wire sprite_req,input wire [22:0] sprite_addr,
 output wire sprite_done,output wire [63:0] sprite_data,
 output wire mem_req,output wire [23:0] mem_addr,output wire [2:0] mem_words,output wire mem_extra_tile,
 input wire mem_done,input wire [63:0] mem_data,
 input wire [6:0] tile_addr_hi,sprite_addr_hi
);
 reg active,owner,last;
 wire choose_sprite=sprite_req&&(!tile_req||(!tile_urgent&&!last));
 wire selected=active?owner:choose_sprite;
 wire [23:0] tile_base=tile_region==0?24'h000000:tile_region==1?24'h020000:tile_region==2?24'h140000:24'h000000;
 assign mem_req=active||tile_req||sprite_req;
 // Q152 DGR2: ROM-builder page permutation. No address table or added RAM.
 wire [22:0] sprite_pp_addr={sprite_addr[22:20],sprite_addr[19:18]^sprite_addr[12:11],sprite_addr[17:0]};
 // Q159 only native board opts in. Held source address and translated high
 // bits are registered together in caches; low 17 bits are unmodified.
 assign mem_addr=PREDECODE?(selected?{sprite_addr_hi,sprite_addr[16:0]}:{tile_addr_hi,tile_addr[16:0]}):
                   (selected?24'h540000+{1'b0,sprite_pp_addr}:tile_base+{2'b0,tile_addr});
 assign mem_words=selected||tile_region[1]||TILE_NARROW_QUAD?3'd4:3'd2;
 // The arbiter holds selected owner and cache holds region/address until reply.
 assign mem_extra_tile=!selected&&tile_region==2'd3;
 // Q161: native split port can reply only after its registered request
 // or error flags are set. On the same edge, the arbiter sets active and
 // captures owner. gfx_reset implies fabric reset, so busy=>active remains
 // invariant through load/drain/reset. No native same-cycle unowned reply.
 // The generic interface retains its original zero-cycle response behavior.
 // Keep live selected for request address and arbitration, but remove it
 // from the qualified native return cones (raster urgency no longer feeds
 // combinational sprite_done -> pixel occupancy).
 assign tile_done=HELD_REPLY_ONLY?(active&&mem_done&&!owner):(mem_req&&mem_done&&!selected);
 assign sprite_done=HELD_REPLY_ONLY?(active&&mem_done&&owner):(mem_req&&mem_done&&selected);
 assign sprite_data=mem_data;
 genvar i;
 generate
 for(i=0;i<4;i=i+1)begin:swap
  assign tile_data[i*16+:16]={mem_data[i*16+:8],mem_data[i*16+8+:8]};
 end
 endgenerate
 always @(posedge clk)begin
 if(reset)begin active<=0;owner<=0;last<=1;end
 else if(active)begin if(mem_done)begin active<=0;last<=owner;end end
 else if(mem_req)begin owner<=selected;if(mem_done)last<=selected;else active<=1;end
 end
endmodule
