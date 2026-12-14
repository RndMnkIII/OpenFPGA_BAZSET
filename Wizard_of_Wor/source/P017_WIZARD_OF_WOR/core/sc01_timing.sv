// SPDX-License-Identifier: BSD-3-Clause
// BAZSET independent generic speech-device timing prototype, 2026.
// Behavioral reference: MAME votrax.cpp, Copyright Olivier Galibert, BSD-3-Clause.
// No chip ROM contents. External duration lookup is supplied by the caller.
// Timing only; does not generate speech audio.
module sc01_timing(
 input wire clk, reset, master_ce, strobe,
 input wire [5:0] phone,
 input wire [1:0] inflection,
 input wire [6:0] duration,
 output reg [5:0] lookup_phone,
 output reg [1:0] pitch,
 output reg ready, commit, sample_ce, logic_ce
);
 reg [1:0] state;
 reg [18:0] remaining;
 reg [5:0] div36;
 reg prev;
 always @(posedge clk) begin
  if(reset) begin
   lookup_phone<=6'h3f; pitch<=0; ready<=1; commit<=0;
   sample_ce<=0; logic_ce<=0; state<=0; remaining<=0; div36<=0; prev<=0;
  end else begin
   prev<=strobe; commit<=0; sample_ce<=0; logic_ce<=0;
   if(master_ce) begin
    if(div36==35) begin div36<=0; sample_ce<=1; logic_ce<=1; end
    else begin div36<=div36+1'b1; if(div36==17) sample_ce<=1; end
    if(state!=0) begin
     if(remaining>1) remaining<=remaining-1'b1;
     else if(state==1) begin
      commit<=1; state<=2;
      remaining<=19'd578 + (19'd2304 * duration);
     end else begin state<=0; ready<=1; remaining<=0; end
    end
   end
   if(strobe && !prev) begin
    lookup_phone<=phone; pitch<=inflection; ready<=0;
    if(state!=1 || (master_ce && remaining<=1)) begin
     state<=1; remaining<=72; commit<=0;
    end
   end
  end
 end
endmodule
