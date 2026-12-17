// Freeze clock-enable phase, not the physical clocks. Retain an already

// scheduled pulse until the first running edge after pause. No skipped ticks.

module deco32_sound_ce_pause(

 input wire clk,reset,pause,

 output wire ce_huc,ce_fm,ce_fm2

);

 reg [11:0] phase=0;

 reg [10:0] fmphase=0;

 wire huc_wrap=phase>=12'd1189;

 wire fm_wrap=fmphase>=11'd1221;

 wire [11:0] huc_step=huc_wrap?12'd2907:12'd1611;

 wire [10:0] fm_step=fm_wrap?11'd827:11'd179;

 reg huc_q=0,fm_q=0,fm2_q=0,fm_half=0;

 assign ce_huc=huc_q&&!pause;

 assign ce_fm=fm_q&&!pause;

 assign ce_fm2=fm2_q&&!pause;

 always @(posedge clk)begin

 if(reset)begin phase<=0;fmphase<=0;huc_q<=0;fm_q<=0;fm2_q<=0;fm_half<=0;end

 else if(!pause)begin

 huc_q<=huc_wrap;phase<=phase+huc_step;

 fm_q<=fm_wrap;fmphase<=fmphase+fm_step;

 fm2_q<=0;if(fm_wrap)begin fm_half<=!fm_half;fm2_q<=fm_half;end

 end end

endmodule



module deco32_oki_ce_pause #(parameter integer SYS_HZ=28000000,parameter integer DIV=4224)(

 input wire clk,reset,pause,output wire ce

);

 function automatic [63:0] gcd(input [63:0] a,b);

 reg [63:0] x,y,t;

 begin x=a;y=b;while(y!=0)begin t=x%y;x=y;y=t;end gcd=x;end

 endfunction

 localparam [63:0] FULL_DEN=64'(SYS_HZ)*DIV;

 localparam [63:0] G=gcd(32220000,FULL_DEN);

 localparam [63:0] DEN=FULL_DEN/G,NUM=32220000/G;

 localparam integer W=$clog2(DEN);

 reg [W-1:0] phase;

 reg ce_q;

 // A single modular adder. NUM<DEN for the actual board clocks.

 localparam [W-1:0] THRESHOLD=W'(DEN-NUM);

 localparam [W-1:0] STEP_UP=W'(NUM);

 localparam [W-1:0] STEP_WRAP=W'(NUM-DEN);

 wire wrap=phase>=THRESHOLD;

 wire [W-1:0] step=wrap?STEP_WRAP:STEP_UP;

 assign ce=ce_q&&!pause;

 always @(posedge clk)begin

 if(reset)begin phase<=0;ce_q<=0;end

 else if(!pause)begin

 phase<=phase+step;ce_q<=wrap;

 end end

endmodule


// DG550 shared OKI clock group: same 28 MHz nominal input and rational
// phase as the original DIV=2112/4224 accumulators. Reset/pause unchanged.
module deco32_oki_clock_group(
 input wire clk,reset,pause,
 output wire ce_slow,ce_fast
);
 reg [19:0] phase;
 reg half,slow_q,fast_q;
 wire wrap=phase>=20'd985063;
 wire [19:0] step=wrap?20'd63513:20'd537;
 assign ce_slow=slow_q&&!pause;
 assign ce_fast=fast_q&&!pause;
 always @(posedge clk)begin
  if(reset)begin phase<=0;half<=0;slow_q<=0;fast_q<=0;end
  else if(!pause)begin
   phase<=phase+step;
   fast_q<=wrap;
   slow_q<=wrap&&half;
   if(wrap)half<=!half;
  end
 end
endmodule
