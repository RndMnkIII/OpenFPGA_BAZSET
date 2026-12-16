// Q009 isolated candidate: fused span alignment; original files unchanged.
// Four parallel line fetch engines, two bank ownership, shared ROM backend.
// Caller starts next line only when ready and commits only on completed line.
// A missed deadline is sticky and never exposes a partially written bank.
module deco32_tile_quad_short #(parameter bit LOCAL_BLANK_BYPASS=0,parameter bit NATIVE_BOUNDS=0,parameter bit CANCEL_UNADMITTED=0)(
 input wire clk,reset,start,commit,discard,hide_shot_flash,input wire [9:0] line_y,
 input wire [63:0] scroll_x,scroll_y,input wire [31:0] ctrl0,ctrl1,bank,
 output wire ready,output wire prepared,output reg front_valid,output reg missed,
 output reg [9:0] front_y,output wire [9:0] prepared_y,
 output wire [43:0] row_addr,tile_addr,input wire [63:0] row_data,tile_data,
 output wire mem_req,output wire [1:0] mem_region,output wire [21:0] mem_addr,
 input wire mem_done,input wire [63:0] mem_data,
 input wire [8:0] read_x,input wire sprite_valid,input wire [8:0] sprite_pen,
 output wire [10:0] palette_index,output wire pixel_valid
);
 reg front_bank,active,read_bank_q,read_valid_q,aborting;
 reg prepared_stored;
 reg [9:0] back_y;
 reg [3:0] finished;
 wire [3:0] plane_done,rom_req,rom_done,rom_admitted;
 wire [7:0] rom_region;
 wire [87:0] rom_addr;
 wire [63:0] rom_data;
 wire [47:0] pixels;
 wire [3:0] opaque;
 wire accept=start&&ready;
 // The final plane_done pulse is registered after its last span write.
 // A completed back bank can safely commit at this edge even before
 // the aggregate prepared_stored register has been set.
 wire complete_now=active&&!aborting&&(&(finished|plane_done));
 assign prepared=prepared_stored||complete_now;
 wire abort_line=aborting||(commit&&!prepared&&active);
 assign ready=!active&&!prepared;
 assign prepared_y=back_y;
 assign pixel_valid=front_valid&&read_valid_q&&read_bank_q==front_bank;
 always @(posedge clk)begin if(reset)begin read_bank_q<=0;read_valid_q<=0;end else begin read_bank_q<=front_bank;read_valid_q<=front_valid;end end
 genvar i;
 generate
 for(i=0;i<4;i=i+1)begin:planes
  localparam [1:0] P=i;
  wire sv;wire [8:0] sx;wire [3:0] sc;wire [63:0] pens;wire [10:0] pal;wire [2:0] rotation;
  dg_pocket_tile_line_fused_q009 #(.PLANE(P),.LOCAL_BLANK_BYPASS(LOCAL_BLANK_BYPASS),.CANCEL_UNADMITTED(CANCEL_UNADMITTED)) fetch(.clk(clk),.reset(reset),.start(accept),.abort_line(abort_line),.line_y(line_y),
   .scroll_x(scroll_x[i*16+:16]),.scroll_y(scroll_y[i*16+:16]),.ctrl0(ctrl0[i*8+:8]),.ctrl1(ctrl1[i*8+:8]),.bank(bank[i*8+:8]),
   .busy(),.done(plane_done[i]),.row_render_addr(row_addr[i*11+:11]),.tile_render_addr(tile_addr[i*11+:11]),
   .row_render_data(row_data[i*16+:16]),.tile_render_data(tile_data[i*16+:16]),
   .rom_req(rom_req[i]),.rom_region(rom_region[i*2+:2]),.rom_addr(rom_addr[i*22+:22]),.rom_done(rom_done[i]),.rom_data(rom_data),.cancel_pending(aborting),.rom_admitted(rom_admitted[i]),
   .span_valid(sv),.span_ready(1'b1),.span_x(sx),.span_count(sc),.span_pens(pens),.span_palette(pal),.span_rotation(rotation));
  // Chip 0 is 4bpp with fixed pen palette prefix. Pocket packs 8-bit
  // colour/pen storage; chip 1 may be 8bpp and retains the donor path.
  if(i==1)begin:compact_span_m10k
   dg_pocket_tile_span4_m10k_q160 #(.PLANE(i),.NATIVE_BOUNDS(NATIVE_BOUNDS)) bufmem(.clk(clk),.wr(sv),.wr_bank(!front_bank),.wr_x(sx),.wr_count(sc),.wr_pens(pens),.wr_palette(pal),.wr_rotation(rotation),
    .rd_bank(front_bank),.rd_x(read_x),.rd_pixel(pixels[i*12+:12]));
  end else if(i<2)begin:compact_span
   dg_pocket_tile_span4_fused_q009 #(.PLANE(i),.NATIVE_BOUNDS(NATIVE_BOUNDS)) bufmem(.clk(clk),.wr(sv),.wr_bank(!front_bank),.wr_x(sx),.wr_count(sc),.wr_pens(pens),.wr_palette(pal),.wr_rotation(rotation),
    .rd_bank(front_bank),.rd_x(read_x),.rd_pixel(pixels[i*12+:12]));
  end else begin:donor_span
   dg_pocket_tile_span10_fused_q009 #(.DISJOINT_BANK(1'b1),.NATIVE_BOUNDS(NATIVE_BOUNDS)) bufmem(.clk(clk),.wr(sv),.wr_bank(!front_bank),.wr_x(sx),.wr_count(sc),.wr_pens(pens),.wr_palette(pal),.wr_rotation(rotation),
    .rd_bank(front_bank),.rd_x(read_x),.rd_pixel(pixels[i*12+:12]));
  end
  assign opaque[i]=pixels[i*12+11];
 end
 endgenerate
 deco32_tile_rom_arb_burst arb(.clk(clk),.reset(reset),.req(rom_req),.region(rom_region),.addr(rom_addr),.done(rom_done),.data(rom_data),
 .mem_req(mem_req),.mem_region(mem_region),.mem_addr(mem_addr),.mem_done(mem_done),.mem_data(mem_data),.admitted(rom_admitted));
 // Suppress exclusively PF1 optical pen 0x20f during capture in flash-off mode.
 wire [3:0] visible_opaque;
 lnl_flash_visibility flash_filter(.hide_shot_flash(hide_shot_flash),.opaque(opaque),.tile0(pixels[0+:11]),.visible_opaque(visible_opaque));
 dg_pocket_layer_mix_p006 mix(.tile_valid(visible_opaque),.tile0(pixels[0+:11]),.tile1(pixels[12+:11]),.tile2(pixels[24+:11]),.tile3(pixels[36+:11]),
 .sprite_valid(sprite_valid),.sprite_pen(sprite_pen),.palette_index(palette_index));
 always @(posedge clk)begin
  if(reset)begin aborting<=0;active<=0;prepared_stored<=0;front_bank<=0;front_valid<=0;front_y<=0;back_y<=0;finished<=0;missed<=0;end
  else begin
   if(commit&&!prepared&&active)aborting<=1;
   if(accept)begin aborting<=0;active<=1;finished<=0;back_y<=line_y;end
   if(active)begin finished<=finished|plane_done;if(&(finished|plane_done))begin active<=0;prepared_stored<=!abort_line;aborting<=0;end end
   if(discard&&prepared)prepared_stored<=0;
   if(commit)begin
    if(prepared&&!discard)begin front_bank<=!front_bank;front_y<=back_y;front_valid<=1;prepared_stored<=0;end
    else begin missed<=1;front_valid<=0;end
   end
  end
 end
endmodule

module lnl_flash_visibility(input wire hide_shot_flash,input wire [3:0] opaque,input wire [10:0] tile0,output wire [3:0] visible_opaque);
 assign visible_opaque={opaque[3:1], opaque[0]&&!(hide_shot_flash&&tile0==11'h20f)};
endmodule
