// Generic stereo I2S serializer. Inputs share mclk (cross domains externally).
// 256 MCLK per stereo frame; BCLK=MCLK/4, 32 bits/channel, LRCK low for left.
// One I2S bit-cell delay follows each LRCK transition; 16-bit two's-complement
// samples are emitted MSB-first and remaining slot bits are zero padding.
// A coherent pair is consumed only at frame start; no valid sample => silence.
// No Pocket pin/PLL/physical timing certification is implied.
module pocket_stereo_i2s (
 input wire mclk, reset,
 input wire sample_valid,
 input wire signed [15:0] sample_left, sample_right,
 output wire sample_ready,
 output reg bclk, lrck, sdata
);
 reg [7:0] phase;
 reg [15:0] left_hold, right_hold;
 wire [4:0] slot_bit=phase[6:2];
 assign sample_ready=!reset && phase==0;
 always @(posedge mclk or posedge reset) begin
   if(reset) begin
     phase<=0;
     left_hold<=0; right_hold<=0;
     bclk<=0; lrck<=1; sdata<=0;
   end else begin
     phase<=phase+1'b1;
     bclk<=phase[1];
     if(sample_ready) begin
       left_hold<=sample_valid ? sample_left : 16'd0;
       right_hold<=sample_valid ? sample_right : 16'd0;
     end
     // Update only at BCLK's falling edge (or the first low bit after reset).
     if(phase[1:0]==0) begin
       lrck<=phase[7];
       if(slot_bit>=1 && slot_bit<=16) begin
         if(phase[7])sdata<=right_hold[16-slot_bit];
         else sdata<=left_hold[16-slot_bit];
       end else sdata<=0;
     end
   end
 end
endmodule
