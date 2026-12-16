// Source-derived linear mixer for Dragon Gun.
// Route coefficients 42/100 FM, 100/100 OKI1, 35/100 OKI2, 100/100 OKI3;
// LC7535 linear gain numerator/98. Input PCM normalization is a separate gate.
// Sequential shared constant divider, avoids three wide parallel divisions.
// Samples are held by caller until start, then latched. Start only if !busy.
module deco32_audio_mix(
 input wire clk,reset,start,
 input wire signed [15:0] fm_l,fm_r,oki1,oki2,oki3,
 input wire [6:0] gain_l,gain_r,gain_gun,
 input wire oki3_to_main,
 output wire busy,output reg done,
 output reg signed [15:0] left,right,gun
);
 localparam IDLE=0,PREP=1,DIVIDE=2,STORE=3;
 reg [1:0] state,channel;
 reg signed [24:0] sums[0:2];
 reg [6:0] gains[0:2];
 reg [28:0] numerator;
 reg [10:0] remainder;
 reg [4:0] bit_count;
 reg neg;
 wire signed [24:0] base=$signed(oki1)*25'sd100+$signed(oki2)*25'sd35+(oki3_to_main?$signed(oki3)*25'sd100:25'sd0);
 wire signed [31:0] product=$signed(sums[channel])*$signed({1'b0,gains[channel]});
 // floor(abs(product)/9800) = floor((abs(product)>>3)/1225).
 wire [31:0] magnitude=product[31]?-product:product;
 wire [11:0] trial={remainder,numerator[28]};
 wire take=trial>=12'd1225;
 wire [10:0] rem_next=take?trial-12'd1225:trial;
 wire [15:0] quotient=numerator[15:0];
 wire quotient_overflow=|numerator[28:16];
 wire [15:0] clipped=neg?((quotient_overflow||quotient[15])?16'h8000:-quotient):((quotient_overflow||quotient[15])?16'h7fff:quotient);
 assign busy=state!=IDLE;
 always @(posedge clk)begin
 done<=0;
 if(reset)begin state<=IDLE;channel<=0;left<=0;right<=0;gun<=0;numerator<=0;remainder<=0;bit_count<=0;neg<=0;end
 else case(state)
 IDLE:if(start)begin
  sums[0]<=base+$signed(fm_l)*25'sd42;
  sums[1]<=base+$signed(fm_r)*25'sd42;
  sums[2]<=oki3_to_main?25'sd0:$signed(oki3)*25'sd100;
  gains[0]<=gain_l;gains[1]<=gain_r;gains[2]<=gain_gun;channel<=0;state<=PREP;
 end
 PREP:begin
  neg<=product[31];numerator<=magnitude[31:3];remainder<=0;bit_count<=0;state<=DIVIDE;
 end
 DIVIDE:begin
  // Hold the completed quotient for the final three cycles so STORE,
  // busy, done and channel output timing are unchanged.
  if(bit_count<5'd29)begin
   numerator<={numerator[27:0],take};remainder<=rem_next;
  end
  if(bit_count==31)state<=STORE;else bit_count<=bit_count+1'b1;
 end
 STORE:begin
  case(channel)0:left<=clipped;1:right<=clipped;2:gun<=clipped;default:;endcase
  if(channel==2)begin done<=1;state<=IDLE;end else begin channel<=channel+1'b1;state<=PREP;end
 end
 default:state<=IDLE;
 endcase
 end
endmodule
