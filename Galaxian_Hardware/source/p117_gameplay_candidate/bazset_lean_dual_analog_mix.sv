module bazset_lean_dual_analog_mix(
 input wire clk,reset,sample_ce,
 input wire signed [15:0] pitch_pcm,bg_voltage,hit_pcm,fire_pcm,
 input wire [14:0] bg_gain_q15,input wire [1:0] vol,
 output reg signed [15:0] gal_pcm,moon_pcm, output reg valid
);
 reg [11:0] v;
 reg signed [31:0] fire_q8,g_bg_i,m_bg_i,pitch_i,hit_i;
 reg signed [15:0] gain;
 reg signed [14:0] wt,wf,wtr,wfr;
 reg signed [13:0] wp,wpr;
 reg signed [11:0] wb,wbr;
 reg signed [15:0] wh,whr;
 always_comb begin
   case(vol)
    0:begin wt=6576;wp=1833;wb=1613;wh=18326;wf=10996;end
    1:begin wt=8376;wp=3959;wb=1502;wh=17066;wf=10240;end
    2:begin wt=7804;wp=3284;wb=1537;wh=17466;wf=10480;end
    default:begin wt=9445;wp=5222;wb=1436;wh=16318;wf=9791;end
   endcase
 end
 reg signed [31:0] g_fire_dc,g_mix_dc,m_fire_dc,m_mix_dc,g_bg_term;
 // Only one board path is accumulated at a time (Galaxian slots 2..5,
 // Moon Cresta slots 6..11). At most 2^26*(9445+1613+18326+10996)+5222*8192
 // < 2^42, so signed 43 bits cover every possible signed 27-bit input.
 reg signed [42:0] weighted_acc;
 reg signed [15:0] gal_pending;
 wire signed [31:0] g_pre=32'sd8192+pitch_i+(g_bg_term>>>15);
 wire signed [31:0] g_fire_diff=fire_q8-g_fire_dc,m_fire_diff=fire_q8-m_fire_dc;
 wire signed [31:0] g_hp=g_fire_diff>>>8,m_hp=m_fire_diff>>>8;
 wire signed [63:0] g_weighted=weighted_acc,m_weighted=weighted_acc;
 wire signed [42:0] moon_offset=$signed(wpr)*43'sd8192;
 wire signed [31:0] g_mix_q8=32'(g_weighted>>>12)*32'sd256;
 wire signed [31:0] m_mix_q8=32'(m_weighted>>>12)*32'sd256;
 wire signed [31:0] g_mix_diff=g_mix_q8-g_mix_dc,m_mix_diff=m_mix_q8-m_mix_dc;
 reg signed [27:0] mul_x;reg signed [24:0] mul_y;
 always_comb begin
   mul_x=0;mul_y=0;
   case(1'b1)
     v[0]:begin mul_x=28'(g_bg_i);mul_y=25'(gain);end
     v[1]:begin mul_x=28'(g_fire_diff);mul_y=25'sd11493029;end
     v[2]:begin mul_x=28'(g_pre);mul_y=25'sd4260;end
     v[3]:begin mul_x=28'(hit_i);mul_y=25'sd16460;end
     v[4]:begin mul_x=28'(g_hp);mul_y=25'sd9876;end
     v[5]:begin mul_x=28'(g_mix_diff);mul_y=25'sd34916;end
     v[6]:begin mul_x=28'(pitch_i);mul_y=25'(wtr);end
     v[7]:begin mul_x=28'(m_bg_i);mul_y=25'(wbr);end
     v[8]:begin mul_x=28'(hit_i);mul_y=25'(whr);end
     v[9]:begin mul_x=28'(m_fire_diff);mul_y=25'sd10269087;end
     v[10]:begin mul_x=28'(m_hp);mul_y=25'(wfr);end
     v[11]:begin mul_x=28'(m_mix_diff);mul_y=25'sd34916;end
     default:begin end
   endcase
 end
 // All x except mix_diff fit signed 27. For a 28-bit x, sign-extending
 // low27 changes its value by (x[26]-x[27])*2^27. Mix alpha is fixed,
 // so the exact high-bit correction is a constant rather than a multiplier.
 localparam signed [52:0] HI_TERM=53'sd34916<<<27;
 wire signed [26:0] mul_lo=mul_x[26:0];
 wire signed [51:0] base_product=mul_lo*mul_y;
 wire signed [52:0] correction=(v[5]||v[11])?
   ((mul_x[26]&&!mul_x[27])?HI_TERM:((!mul_x[26]&&mul_x[27])?-HI_TERM:53'sd0)):53'sd0;
 wire signed [52:0] product=$signed(base_product)+correction;
 wire signed [31:0] delta=32'(product>>>24);
 wire signed [31:0] g_new_dc=g_mix_dc+delta,m_new_dc=m_mix_dc+delta;
 wire signed [31:0] g_ac=(g_mix_q8-g_new_dc)>>>8,m_ac=(m_mix_q8-m_new_dc)>>>8;
 function automatic signed [15:0] sat(input signed [31:0] a);
   sat=a>32767?16'sh7fff:a< -32768?16'sh8000:a[15:0];
 endfunction
 always @(posedge clk)begin
   if(reset)begin
     v<=0;valid<=0;gal_pcm<=0;moon_pcm<=0;gal_pending<=0;
     fire_q8<=0;g_bg_i<=0;m_bg_i<=0;pitch_i<=0;hit_i<=0;gain<=0;
     wtr<=0;wpr<=0;wbr<=0;whr<=0;wfr<=0;
     g_fire_dc<=0;g_mix_dc<=0;m_fire_dc<=0;m_mix_dc<=0;g_bg_term<=0;
     weighted_acc<=0;
   end else begin
     v<={v[10:0],sample_ce};valid<=v[11];
     if(sample_ce)begin
       fire_q8<=$signed(fire_pcm)*32'sd256;
       g_bg_i<=$signed(bg_voltage)-32'sd8192;m_bg_i<=$signed(bg_voltage);
       pitch_i<=$signed(pitch_pcm)>>>2;hit_i<=$signed(hit_pcm)+32'sd8192;
       gain<=$signed({1'b0,bg_gain_q15});
       wtr<=wt;wpr<=wp;wbr<=wb;whr<=wh;wfr<=wf;
     end
     if(v[0])g_bg_term<=32'(product);
     if(v[1])g_fire_dc<=g_fire_dc+delta;
     if(v[2])weighted_acc<=43'(product);
     if(v[3]||v[4]||v[7]||v[8]||v[10])weighted_acc<=weighted_acc+43'(product);
     if(v[5])begin g_mix_dc<=g_new_dc;gal_pending<=sat(g_ac);end
     if(v[6])weighted_acc<=43'(product)+moon_offset;
     if(v[9])m_fire_dc<=m_fire_dc+delta;
     if(v[11])begin m_mix_dc<=m_new_dc;moon_pcm<=sat(m_ac);gal_pcm<=gal_pending;end
   end
 end
endmodule
