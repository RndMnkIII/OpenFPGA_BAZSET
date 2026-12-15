// GP2V2 M1215 isolated candidate: acknowledge the first real native
// BG8.1 field cell in a picture and keep P3 photo enabled for subsequent
// *zero-valued captured cells*. Resets on genuine next-picture CPU pulse.
// Avoids early title leakage before any actual field materialises.
// Not yet MiSTer hardware qualified. Asia original-ROM only.
module gp2_m1215_photo_scene_latch(
 input wire clk, reset, active, new_picture,
 input wire valid80, valid81,
 input wire [15:0] bg81_word,
 output reg ready=0
);
 wire [7:0] pen=bg81_word[7:0];
 wire real_field_cell=valid80 && valid81 &&
    (pen==8'he0 || pen==8'he4 || pen==8'hf9 || pen==8'hfd) &&
    !bg81_word[11];
 always @(posedge clk) begin
  if(reset || !active || new_picture) ready<=0;
  else if(real_field_cell) ready<=1;
 end
endmodule
