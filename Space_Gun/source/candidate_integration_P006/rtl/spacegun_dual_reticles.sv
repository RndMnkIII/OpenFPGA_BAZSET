// =============================================================================
// Space Gun — SGJOY15 source-video reticle compositor (NO CPU/ADC side effects).
// Separate colors, true physical 424x262 raster, visible X=0..319, Y=16..255.
// X is the same PORT_REVERSE axis used for the arcade ADC; 0..255 mapped to
// screen 0..319 with 5/4 rounded. Y maps 0..255 to 16..255 (15/16 floor).
// Capture coordinates once per vblank; neither player can move the other's gun.
// Keep the CRT geometry and video retimer after this source-domain compositor.
// =============================================================================
module spacegun_dual_reticles (
  input logic clk, reset, frame_pulse,
  input logic [8:0] pixel_x, pixel_y,
  input logic [7:0] gun_x1, gun_y1, gun_x2, gun_y2,
  input logic show_p1,show_p2,
  input logic [23:0] rgb_in,
  output logic [23:0] rgb_out
);
  reg [8:0] p1x=9'd160,p1y=9'd136,p2x=9'd160,p2y=9'd136;
  wire [7:0] screen_x1 = ~gun_x1, screen_x2 = ~gun_x2;
  // 320/256=5/4, with half-up rounding to make edge 255 -> pixel 319.
  wire [9:0] ax1 = {2'b0,screen_x1} + {4'b0,screen_x1[7:2]} + {9'b0,screen_x1[1]};
  wire [9:0] ax2 = {2'b0,screen_x2} + {4'b0,screen_x2[7:2]} + {9'b0,screen_x2[1]};
  // 240/256=15/16; 255 -> 239 (screen Y 255).
  wire [11:0] ay1 = ({4'b0,gun_y1} << 4) - {4'b0,gun_y1};
  wire [11:0] ay2 = ({4'b0,gun_y2} << 4) - {4'b0,gun_y2};
  always @(posedge clk) begin
    if(reset) begin
      p1x<=9'd160;p1y<=9'd136;p2x<=9'd160;p2y<=9'd136;
    end else if(frame_pulse) begin
      p1x<=ax1[8:0];p1y<=9'd16+{1'b0,ay1[11:4]};
      p2x<=ax2[8:0];p2y<=9'd16+{1'b0,ay2[11:4]};
    end
  end
  // Unsigned 9-bit modular delta. For visible coordinates the true
  // X difference is -319..319, and Y -239..239; thus mod-512
  // values 2..7 and 505..510 uniquely identify the same +/-2..7 arms.
  // Any wrapped offscreen aliases are rejected by the unchanged visible mask.
  function automatic logic on_arm(input logic [8:0] delta);
    on_arm = ((delta[8:3] == 6'b000000) && (|delta[2:1])) ||
             ((&delta[8:3]) && (|delta[2:0]) && !(&delta[2:0]));
  endfunction
  wire [8:0] dx1=pixel_x-p1x;
  wire [8:0] dy1=pixel_y-p1y;
  wire [8:0] dx2=pixel_x-p2x;
  wire [8:0] dy2=pixel_y-p2y;
  wire h1=(dy1==0)&&on_arm(dx1);
  wire v1=(dx1==0)&&on_arm(dy1);
  wire h2=(dy2==0)&&on_arm(dx2);
  wire v2=(dx2==0)&&on_arm(dy2);
  wire hit1=show_p1&&(h1||v1),hit2=show_p2&&(h2||v2);
  wire visible=(pixel_x<9'd320)&&(pixel_y>=9'd16 && pixel_y<9'd256);
  // When targets overlap exactly, horizontal arm stays cyan and vertical
  // arm magenta, so neither player's crosshair disappears.
  always @* begin
    rgb_out=rgb_in;
    if(visible) begin
      if(hit1 && hit2) rgb_out=h1 ? 24'h00ffff : 24'hff45f8;
      else if(hit1) rgb_out=24'h00ffff;
      else if(hit2) rgb_out=24'hff45f8;
    end
  end
endmodule

 // SGV3-350: OTH RC40 border geometry, native visible X=0..319,Y=16..255.
 // No changes to sync, DE, ADC coordinates, RGB when disabled, or game sprites.
 module spacegun_sinden_border (
   input logic enabled, active,
   input logic [8:0] hpos,vpos,
   input logic [23:0] rgb_in,
   output logic [23:0] rgb_out
 );
   wire visible = active && hpos < 9'd320 && vpos >= 9'd16 && vpos < 9'd256;
   wire border_pixel = (hpos < 9'd6) || (hpos >= 9'd314) ||
                       (vpos < 9'd22) || (vpos >= 9'd250);
   assign rgb_out = (enabled && visible && border_pixel) ? 24'hffffff : rgb_in;
 endmodule
 