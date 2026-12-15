// Generic APF video event formatter: related clock phase is a separate PLL contract.
// Native active-low sync edges become one native pixel-long active-high APF pulses.
// Register the whole bundle on CE; generated pixel clock is NOT made in fabric.
module baz_pocket_video_event(
 input logic clk,rst,ce,native_de,native_hs_n,native_vs_n,
 input logic [23:0] native_rgb,
 output logic de,hs,vs,skip,
 output logic [23:0] rgb
);
 logic old_hs,old_vs;
 always_ff @(posedge clk)begin
  if(rst)begin old_hs<=1;old_vs<=1;de<=0;hs<=0;vs<=0;skip<=0;rgb<=0;end
  else if(ce)begin
   old_hs<=native_hs_n;old_vs<=native_vs_n;
   hs<=old_hs&&!native_hs_n;vs<=old_vs&&!native_vs_n;
   de<=native_de;skip<=0;rgb<=native_de?native_rgb:24'd0;
  end
 end
endmodule

