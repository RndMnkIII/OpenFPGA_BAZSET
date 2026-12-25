// Convert the original three-speaker mix to the MiSTer two-channel interface.
// Main-only mode preserves original stereo channels exactly. Default fold-in
// preserves gun effects that otherwise have no physical output on MiSTer.
// Native three-channel reference mixer is unchanged.
module deco32_mister_stereo(
 input wire clk,reset,mute,sample_valid,main_only,mono,
 input wire signed [15:0] native_l,native_r,native_gun,
 output wire signed [15:0] audio_l,audio_r
);
 reg signed [15:0] held_l,held_r;
 wire signed [16:0] gun=main_only?17'sd0:{{1{native_gun[15]}},native_gun};
 wire signed [16:0] l=$signed({native_l[15],native_l})+gun;
 wire signed [16:0] r=$signed({native_r[15],native_r})+gun;
 // Average BEFORE clipping, preserving gun effects and both main channels.
 wire signed [17:0] sum=$signed({l[16],l})+$signed({r[16],r});
 wire signed [16:0] mon=sum>>>1;
 function automatic signed [15:0] sat(input signed [16:0] x);
 begin sat=x>17'sd32767 ? 16'sh7fff:x< -17'sd32768 ? 16'sh8000:x[15:0];end endfunction
 always @(posedge clk)begin
 if(reset)begin held_l<=0;held_r<=0;end
 else if(sample_valid)begin held_l<=sat(mono?mon:l);held_r<=sat(mono?mon:r);end
 end
 assign audio_l=(reset||mute)?16'sd0:held_l;
 assign audio_r=(reset||mute)?16'sd0:held_r;
endmodule

