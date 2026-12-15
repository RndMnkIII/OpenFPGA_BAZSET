// SPDX-License-Identifier: GPL-3.0-only
// Standalone Berlin Wall BW-002 VIEW2 single-layer CPU-VRAM to tile pixel.
// Uses same 8192-word CPU-writeable VIEW2 RAM as original 68000 execution.
// MAME 0.289: tile layer1 RAM bank0, layer0 bank1;
// scroll layer1 bank2, layer0 bank3; one ROM byte per pair of pixels.
// Six-phase request: scroll, tile attribute, tile code, ROM request,
// ROM response. One shared *combinational* VRAM read port, one synchronous
// ROM-byte response after req edge. This is a functional component, not yet
// a deadline-safe simultaneous two-layer line renderer or SDRAM cache.
module berlinwall_view2_vram_pixel_fetch(
  input wire clk_sys,reset,
  input wire request,
  input wire layer, // 0=VIEW2 BG/layer0, 1=VIEW2 FG/layer1
  input wire [8:0] screen_x, screen_y,
  input wire [15:0] scroll_x,scroll_y,
  input wire linescroll_en,
  output wire busy,
  output wire request_accepted,
  output wire [12:0] video_word_addr,
  input wire [15:0] video_word_data,
  output wire tile_rom_req,
  output wire [24:0] tile_rom0_addr,
  input wire [7:0] tile_rom_data,
  output reg pixel_valid,
  output reg [8:0] pixel_x,pixel_y,
  output reg pixel_layer,
  output reg [3:0] pixel_pen,
  output reg [10:0] pixel_palette,
  output reg [2:0] pixel_priority,
  output reg pixel_opaque
);
  localparam [2:0] IDLE=0, SCROLL=1, ATTR=2, CODE=3,
                   ROM_REQ=4, ROM_RESULT=5;
  reg [2:0] phase=IDLE;
  assign busy=phase!=IDLE;
  assign request_accepted=(phase==IDLE)&&request&&!reset;
  reg layer_q;
  reg [8:0] x_q,y_q;
  reg [15:0] scrx_q,scry_q;
  reg line_en_q;
  reg [8:0] map_y_q,map_x_q;
  reg [15:0] attr_q,code_q;
  wire [8:0] map_y_live;
  wire [8:0] map_x_from_line;
  wire signed [10:0] signed_dx = layer_q ? 11'sd93 : 11'sd91;
  kaneko_tmap_vscroll u_y(
    .screen_y(screen_y),.dy(-11'sd8),
    .scroll_y(scroll_y),.map_y(map_y_live));
  kaneko_tmap_hscroll u_x(
    .screen_x(x_q),.dx(signed_dx),
    .scroll_x(scrx_q),.linescroll(video_word_data),
    .linescroll_en(line_en_q),.map_x(map_x_from_line));
  wire [10:0] attr_offset={map_y_q[8:4],map_x_q[8:4],1'b0};
  wire [10:0] code_offset=attr_offset+11'd1;
  // Scroll bank 2 for foreground layer1, bank 3 for background layer0.
  // VRAM bank 0 for layer1, bank 1 for layer0.
  assign video_word_addr=(phase==SCROLL)
       ? {1'b1,!layer_q,2'b00,map_y_q[8:0]} // 0x1000 / 0x1800 + 512-row index
       : (phase==ATTR)
       ? {1'b0,!layer_q,attr_offset}
       : (phase==CODE)
       ? {1'b0,!layer_q,code_offset}
       : 13'd0;
  wire [23:0] tile_source_addr;
  wire nibble_hi;
  wire [5:0] colour;
  wire [2:0] tile_prio;
  wire flip_x,flip_y;
  kaneko_tmap_attr u_attr(.attr(attr_q),.colour(colour),.prio(tile_prio),
      .flip_x(flip_x),.flip_y(flip_y));
  kaneko_tmap_pixaddr u_pixel_rom(
      .code(code_q),.fine_x(map_x_q[3:0]),.fine_y(map_y_q[3:0]),
      .flip_x(flip_x),.flip_y(flip_y),
      .rom_addr(tile_source_addr),.nibble_hi(nibble_hi));
  assign tile_rom0_addr=25'h0160000+{6'd0,tile_source_addr[18:0]};
  assign tile_rom_req=(phase==ROM_REQ);
  wire [3:0] out_pen=nibble_hi?tile_rom_data[7:4]:tile_rom_data[3:0];
  always @(posedge clk_sys) begin
    if(reset)begin
      phase<=IDLE;pixel_valid<=0;
      layer_q<=0;x_q<=0;y_q<=0;map_x_q<=0;map_y_q<=0;
      scrx_q<=0;scry_q<=0;line_en_q<=0;
      attr_q<=0;code_q<=0;pixel_x<=0;pixel_y<=0;
      pixel_layer<=0;pixel_pen<=0;pixel_palette<=0;
      pixel_priority<=0;pixel_opaque<=0;
    end else begin
      pixel_valid<=0;
      case(phase)
       IDLE:if(request)begin
         layer_q<=layer;
         x_q<=screen_x; y_q<=screen_y;
         map_y_q<=map_y_live;
         scrx_q<=scroll_x;scry_q<=scroll_y;
         line_en_q<=linescroll_en;
         phase<=SCROLL;
       end
       SCROLL:begin
         map_x_q<=map_x_from_line;
         phase<=ATTR;
       end
       ATTR:begin
         attr_q<=video_word_data;
         phase<=CODE;
       end
       CODE:begin
         code_q<=video_word_data;
         phase<=ROM_REQ;
       end
       ROM_REQ: phase<=ROM_RESULT;
       ROM_RESULT:begin
         pixel_valid<=1;
         pixel_x<=x_q;pixel_y<=y_q;pixel_layer<=layer_q;
         pixel_pen<=out_pen;
         pixel_priority<=tile_prio;
         pixel_palette<=11'h400+{1'b0,colour,out_pen};
         pixel_opaque<=out_pen!=0;
         phase<=IDLE;
       end
       default:phase<=IDLE;
      endcase
    end
  end
endmodule
