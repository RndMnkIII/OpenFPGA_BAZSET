// U727 test-only scanline burst-address planner, not yet a running video DMA.
// BG15 display mirror starts at 52MiB; BG8 CPU RAM stays at 50/50.25MiB.
// 64-bit physical original 48/96 adapter read requests aligned to four words.
module gp2_raster_3layer_burst_addr #(parameter BAD_NO_BG8_X_WRAP=0)(
 input wire[7:0]line_y,
 input wire[15:0]scrollx0,scrolly0,scrollx1,scrolly1,
 input wire[1:0]layer,
 input wire[6:0]burst_ix,
 output reg valid,
 output reg[24:0]sdram_word_base,
 output reg[1:0]first_pixel_lane
);
wire[8:0]sx0=scrollx0[8:0]+9'h043;
wire[8:0]sx1=scrollx1[8:0]+9'h042;
wire[7:0]sy0=line_y+scrolly0[7:0]+8'h0b;
wire[7:0]sy1=line_y+scrolly1[7:0]+8'h0b;
wire[10:0]xfull0={2'd0,(sx0&9'h1fc)}+{2'd0,burst_ix,2'b00};
wire[10:0]xfull1={2'd0,(sx1&9'h1fc)}+{2'd0,burst_ix,2'b00};
always @* begin
 valid=0;sdram_word_base=0;first_pixel_lane=0;
 if(line_y<240)begin
 case(layer)
  0:begin
   valid=burst_ix<7'd80;
   sdram_word_base=25'h1a00000+({17'd0,line_y}*25'd320)+{16'd0,burst_ix,2'b00};
   first_pixel_lane=0;
  end
  1:begin
   valid=(sx0[1:0]==0)?(burst_ix<7'd80):(burst_ix<7'd81);
   sdram_word_base=25'h1900000+{8'd0,sy0,9'd0}+
      (BAD_NO_BG8_X_WRAP ? {14'd0,xfull0}:{16'd0,xfull0[8:0]});
   first_pixel_lane=sx0[1:0];
  end
  2:begin
   valid=(sx1[1:0]==0)?(burst_ix<7'd80):(burst_ix<7'd81);
   sdram_word_base=25'h1920000+{8'd0,sy1,9'd0}+
      (BAD_NO_BG8_X_WRAP ? {14'd0,xfull1}:{16'd0,xfull1[8:0]});
   first_pixel_lane=sx1[1:0];
  end
  default:begin end
 endcase
 end
end
endmodule
