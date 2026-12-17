module HUC6280_pause
  (input  CLK,
   input  CE_IN,
   input  RST_N,
   input  WAIT_N,
   output SX,
   output [20:0] A,
   input  [7:0] DI,
   output [7:0] DO,
   output WR_N,
   output RD_N,
   input  RDY,
   input  NMI_N,
   input  IRQ1_N,
   input  IRQ2_N,
   output CE,
   output CEK_N,
   output CE7_N,
   output CER_N,
   output PRE_RD,
   output PRE_WR,
   output HSM,
   output [7:0] O,
   input  [7:0] K,
   input  VDCNUM,
   output [23:0] AUD_LDATA,
   output [23:0] AUD_RDATA,
   output [297:0] SS_DO,
   input  [297:0] SS_DI,
   input  SS_WR, output pause_pipeline_busy);
  wire cpu_ce;
  wire cpu_cer;
  wire io_ce;
  assign pause_pipeline_busy=cpu_ce|cpu_cer|io_ce;
  wire en;
  wire [7:0] cpu_di;
  wire [7:0] cpu_do;
  wire [20:0] cpu_a;
  wire cpu_we_n;
  wire cpu_cs;
  wire cpu_mcycle;
  wire cpu_irq1_n;
  wire cpu_irq2_n;
  wire cpu_irqt_n;
  wire cpu_rdy;
  wire [4:0] cpu_clk_cnt;
  wire [2:0] io_clk_cnt;
  wire vdc_sel_old;
  wire [7:0] io_buf;
  wire ram_sel;
  wire vdc_sel;
  wire vce_sel;
  wire iop_sel;
  wire psg_sel;
  wire tmr_sel;
  wire int_sel;
  wire io_sel;
  wire [2:0] int_mask;
  wire [9:0] tmr_pre_cnt;
  wire [6:0] tmr_value;
  wire [6:0] tmr_latch;
  wire tmr_en;
  wire tmr_reload;
  wire tmr_irq;
  wire tmr_irq_ack;
  wire [251:0] cpu_ss_do;
  wire ss_wr_d;
  wire n18;
  wire n21;
  wire n22;
  wire n24;
  wire n25;
  wire n26;
  wire n27;
  wire n30;
  wire n32;
  wire n33;
  wire n35;
  wire n36;
  wire n37;
  wire n38;
  wire n41;
  wire [4:0] n43;
  wire [4:0] n45;
  wire n47;
  wire [4:0] n48;
  wire n50;
  wire n53;
  wire [2:0] n56;
  wire n58;
  wire n61;
  wire [2:0] n64;
  wire n66;
  wire n69;
  wire n72;
  wire n75;
  wire [4:0] n77;
  wire [2:0] n78;
  wire [4:0] n79;
  wire [2:0] n80;
  wire [4:0] n81;
  wire [2:0] n82;
  wire n102;
  wire n103;
  wire [251:0] n110;
  wire n111;
  wire n112;
  wire n113;
  wire n114;
  wire [5:0] n117;
  wire n119;
  wire n120;
  wire [7:0] n123;
  wire n125;
  wire [2:0] n126;
  wire n128;
  wire n129;
  wire n130;
  wire [7:0] n133;
  wire n135;
  wire [2:0] n136;
  wire n138;
  wire n139;
  wire n140;
  wire n144;
  wire n147;
  wire n148;
  wire n149;
  wire n151;
  wire n153;
  wire n154;
  wire n155;
  wire n156;
  wire n157;
  wire n158;
  wire n159;
  wire n160;
  wire n162;
  wire n164;
  wire n166;
  wire n167;
  wire n168;
  wire n169;
  wire n170;
  wire n171;
  wire n172;
  wire n173;
  wire n174;
  wire n175;
  wire n176;
  wire n177;
  wire n194;
  wire n195;
  wire n196;
  wire n197;
  wire n198;
  wire n199;
  wire n200;
  wire n201;
  wire [7:0] n203;
  wire n205;
  wire [2:0] n206;
  wire n208;
  wire n209;
  wire n210;
  wire n214;
  wire n216;
  wire n217;
  wire n219;
  wire [7:0] n225;
  wire n227;
  wire [2:0] n228;
  wire n230;
  wire n231;
  wire n232;
  wire n236;
  wire [2:0] n238;
  wire n239;
  wire n240;
  wire [1:0] n241;
  wire [2:0] n242;
  wire n244;
  wire n246;
  wire [1:0] n247;
  reg [2:0] n248;
  reg n251;
  wire [1:0] n252;
  wire n254;
  reg n257;
  wire [2:0] n258;
  wire n259;
  wire n260;
  wire n262;
  wire [2:0] n263;
  wire n265;
  wire [7:0] n275;
  wire n277;
  wire [2:0] n278;
  wire n280;
  wire n281;
  wire n282;
  wire n286;
  wire [6:0] n288;
  wire [6:0] n289;
  wire [9:0] n290;
  wire n291;
  wire n292;
  wire n293;
  wire n294;
  wire n295;
  wire n296;
  wire n297;
  wire n298;
  wire [6:0] n299;
  wire n300;
  wire n301;
  wire n302;
  wire n303;
  wire [9:0] n305;
  wire [6:0] n306;
  wire [9:0] n307;
  wire [6:0] n308;
  wire [6:0] n309;
  wire n310;
  wire [9:0] n311;
  wire [6:0] n312;
  wire n313;
  wire n314;
  wire [9:0] n315;
  wire [6:0] n316;
  wire [6:0] n317;
  wire n318;
  wire n319;
  wire n320;
  wire n321;
  wire n323;
  wire [9:0] n325;
  wire n327;
  wire [6:0] n329;
  wire n331;
  wire n334;
  wire n336;
  wire [6:0] n337;
  wire n339;
  wire n340;
  wire [9:0] n341;
  wire n342;
  wire n344;
  wire n346;
  wire [6:0] n347;
  wire n348;
  wire [6:0] n349;
  wire n350;
  wire n351;
  wire n352;
  wire n353;
  wire n354;
  wire n355;
  wire [7:0] n376;
  wire n378;
  wire [2:0] n379;
  wire n381;
  wire n382;
  wire n383;
  wire n385;
  wire n386;
  wire n387;
  wire n390;
  wire [7:0] n392;
  wire n393;
  wire [7:0] n394;
  wire [7:0] n395;
  wire n396;
  wire [7:0] n397;
  wire n405;
  wire [1:0] n406;
  wire [4:0] n407;
  wire [7:0] n408;
  wire n410;
  wire [4:0] n411;
  wire [5:0] n412;
  wire n413;
  wire [6:0] n414;
  wire n415;
  wire [7:0] n416;
  wire n418;
  wire [1:0] n419;
  reg [7:0] n420;
  wire n421;
  wire [7:0] n422;
  wire [7:0] n423;
  wire [7:0] n424;
  wire [7:0] n425;
  wire [7:0] n427;
  wire [7:0] n428;
  wire [7:0] n431;
  wire [259:0] n432;
  wire [262:0] n433;
  wire [269:0] n434;
  wire [276:0] n435;
  wire [286:0] n436;
  wire [287:0] n437;
  wire [288:0] n438;
  wire [289:0] n439;
  wire [297:0] n440;
  localparam [23:0] n441 = 24'bZ;
  localparam [23:0] n442 = 24'bZ;
  reg n443;
  reg n444;
  reg n445;
  wire [7:0] n446;
  reg [7:0] n447;
  reg n448;
  reg n449;
  reg n450;
  reg [7:0] n451;
  reg n452;
  reg [4:0] n453;
  reg [2:0] n454;
  reg n455;
  reg [7:0] n456;
  reg [2:0] n457;
  reg [9:0] n458;
  reg [6:0] n459;
  reg [6:0] n460;
  reg n461;
  reg n462;
  reg n463;
  reg n464;
  reg n465;
  wire [7:0] n2037;
  assign SX = n443; //(module output)
  assign A = cpu_a; //(module output)
  assign DO = cpu_do; //(module output)
  assign WR_N = n444; //(module output)
  assign RD_N = n445; //(module output)
  assign CE = n102; //(module output)
  assign CEK_N = n201; //(module output)
  assign CE7_N = n200; //(module output)
  assign CER_N = n199; //(module output)
  assign PRE_RD = n195; //(module output)
  assign PRE_WR = n198; //(module output)
  assign HSM = cpu_cs; //(module output)
  assign O = n447; //(module output)
  assign AUD_LDATA = n441; //(module output)
  assign AUD_RDATA = n442; //(module output)
  assign SS_DO = n440; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:59:16 */
  assign cpu_ce = n448; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:60:16 */
  assign cpu_cer = n449; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:61:16 */
  assign io_ce = n450; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:62:16 */
  assign en = n103; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:64:16 */
  assign cpu_di = n451; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:65:16 */
  assign cpu_do = n2037; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:70:16 */
  assign cpu_irq1_n = n112; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:71:16 */
  assign cpu_irq2_n = n114; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:72:16 */
  assign cpu_irqt_n = 1'b1; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:73:16 */
  assign cpu_rdy = n452; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:75:16 */
  assign cpu_clk_cnt = n453; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:76:16 */
  assign io_clk_cnt = n454; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:77:16 */
  assign vdc_sel_old = n455; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:80:16 */
  assign io_buf = n456; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:81:16 */
  assign ram_sel = n120; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:82:16 */
  assign vdc_sel = n130; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:83:16 */
  assign vce_sel = n140; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:84:16 */
  assign iop_sel = n210; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:85:16 */
  assign psg_sel = n383; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:86:16 */
  assign tmr_sel = n282; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:87:16 */
  assign int_sel = n232; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:88:16 */
  assign io_sel = n387; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:90:16 */
  assign int_mask = n457; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:91:16 */
  assign tmr_pre_cnt = n458; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:92:16 */
  assign tmr_value = n459; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:93:16 */
  assign tmr_latch = n460; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:94:16 */
  assign tmr_en = n461; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:95:16 */
  assign tmr_reload = n462; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:96:16 */
  assign tmr_irq = n463; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:97:16 */
  assign tmr_irq_ack = n464; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:101:16 */
  assign ss_wr_d = n465; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:113:26 */
  assign n18 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:49 */
  assign n21 = cpu_clk_cnt == 5'b00010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:53 */
  assign n22 = cpu_cs & n21;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:87 */
  assign n24 = cpu_clk_cnt == 5'b01011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:103 */
  assign n25 = ~cpu_cs;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:92 */
  assign n26 = n25 & n24;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:71 */
  assign n27 = n22 | n26;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:33 */
  assign n30 = n27 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:49 */
  assign n32 = cpu_clk_cnt == 5'b00101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:53 */
  assign n33 = cpu_cs & n32;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:87 */
  assign n35 = cpu_clk_cnt == 5'b10111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:103 */
  assign n36 = ~cpu_cs;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:92 */
  assign n37 = n36 & n35;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:71 */
  assign n38 = n33 | n37;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:137:41 */
  assign n41 = WAIT_N ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:137:41 */
  assign n43 = WAIT_N ? 5'b00000 : cpu_clk_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:142:68 */
  assign n45 = cpu_clk_cnt + 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:33 */
  assign n47 = n38 ? n41 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:33 */
  assign n48 = n38 ? n43 : n45;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:146:48 */
  assign n50 = cpu_clk_cnt == 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:146:33 */
  assign n53 = n50 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:151:58 */
  assign n56 = io_clk_cnt + 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:152:47 */
  assign n58 = io_clk_cnt == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:152:33 */
  assign n61 = n58 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:152:33 */
  assign n64 = n58 ? 3'b000 : n56;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n66 = CE_IN ? n30 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n69 = CE_IN ? n47 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n72 = CE_IN ? n53 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n75 = CE_IN ? n61 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n77 = CE_IN ? n48 : cpu_clk_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n78 = CE_IN ? n64 : io_clk_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:162:62 */
  assign n79 = SS_DI[297:293]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:163:62 */
  assign n80 = SS_DI[292:290]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:161:25 */
  assign n81 = SS_WR ? n79 : n77;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:161:25 */
  assign n82 = SS_WR ? n80 : n78;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:168:22 */
  assign n102 = cpu_ce & cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:170:22 */
  assign n103 = cpu_ce & cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:173:9 */
  huc6280_cpu_Brtl core (
    .clk(CLK),
    .rst_n(RST_N),
    .ce(cpu_ce),
    .di(cpu_di),
    .rdy(cpu_rdy),
    .nmi_n(NMI_N),
    .irq1_n(cpu_irq1_n),
    .irq2_n(cpu_irq2_n),
    .irqt_n(cpu_irqt_n),
    .vdcnum(VDCNUM),
    .ss_di(n110),
    .ss_wr(SS_WR),
    .a_out(cpu_a),
    .ghdl_id_646f (n2037),
    .we_n(cpu_we_n),
    .mcycle(cpu_mcycle),
    .cs(cpu_cs),
    .ss_do(cpu_ss_do));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:192:41 */
  assign n110 = SS_DI[289:38]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:196:41 */
  assign n111 = int_mask[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:196:30 */
  assign n112 = IRQ1_N | n111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:197:41 */
  assign n113 = int_mask[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:197:30 */
  assign n114 = IRQ2_N | n113;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:207:34 */
  assign n117 = cpu_a[20:15]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:207:49 */
  assign n119 = n117 == 6'b111110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:207:24 */
  assign n120 = n119 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:34 */
  assign n123 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:49 */
  assign n125 = n123 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:66 */
  assign n126 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:81 */
  assign n128 = n126 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:57 */
  assign n129 = n128 & n125;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:24 */
  assign n130 = n129 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:34 */
  assign n133 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:49 */
  assign n135 = n133 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:66 */
  assign n136 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:81 */
  assign n138 = n136 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:57 */
  assign n139 = n138 & n135;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:24 */
  assign n140 = n139 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:213:26 */
  assign n144 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:48 */
  assign n147 = $unsigned(cpu_clk_cnt) >= $unsigned(5'b00010);
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:53 */
  assign n148 = cpu_mcycle & n147;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:230:49 */
  assign n149 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:33 */
  assign n151 = n148 ? cpu_we_n : 1'b1;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:33 */
  assign n153 = n148 ? n149 : 1'b1;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:238:49 */
  assign n154 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:236:33 */
  assign n155 = cpu_mcycle ? cpu_we_n : n444;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:236:33 */
  assign n156 = cpu_mcycle ? n154 : n445;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:241:56 */
  assign n157 = vdc_sel | vce_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:51 */
  assign n158 = vdc_sel | vce_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:85 */
  assign n159 = ~vdc_sel_old;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:69 */
  assign n160 = n159 & n158;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:33 */
  assign n162 = n160 ? 1'b0 : cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n164 = n167 ? 1'b1 : n444;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n166 = n168 ? 1'b1 : n445;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n167 = cpu_rdy & cpu_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n168 = cpu_rdy & cpu_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n169 = cpu_ce ? RDY : cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n170 = cpu_cer ? n155 : n164;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n171 = cpu_cer ? n156 : n166;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n172 = cpu_cer ? n162 : n169;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n173 = cpu_cer ? n157 : vdc_sel_old;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n174 = ss_wr_d ? n151 : n170;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n175 = ss_wr_d ? n153 : n171;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n176 = ss_wr_d ? cpu_rdy : n172;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n177 = ss_wr_d ? vdc_sel_old : n173;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:255:28 */
  assign n194 = cpu_we_n & cpu_mcycle;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:255:43 */
  assign n195 = n194 & RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:256:19 */
  assign n196 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:256:32 */
  assign n197 = n196 & cpu_mcycle;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:256:47 */
  assign n198 = n197 & RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:260:18 */
  assign n199 = ~ram_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:261:18 */
  assign n200 = ~vdc_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:262:18 */
  assign n201 = ~vce_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:34 */
  assign n203 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:49 */
  assign n205 = n203 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:66 */
  assign n206 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:81 */
  assign n208 = n206 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:57 */
  assign n209 = n208 & n205;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:24 */
  assign n210 = n209 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:271:26 */
  assign n214 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:275:63 */
  assign n216 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:275:50 */
  assign n217 = n216 & iop_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:274:25 */
  assign n219 = n217 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:34 */
  assign n225 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:49 */
  assign n227 = n225 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:66 */
  assign n228 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:81 */
  assign n230 = n228 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:57 */
  assign n231 = n230 & n227;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:24 */
  assign n232 = n231 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:286:26 */
  assign n236 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:292:50 */
  assign n238 = SS_DI[37:35]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:45 */
  assign n239 = cpu_cer & int_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:294:45 */
  assign n240 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:51 */
  assign n241 = cpu_a[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:297:75 */
  assign n242 = cpu_do[2:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:296:49 */
  assign n244 = n241 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:298:49 */
  assign n246 = n241 == 2'b11;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:41 */
  assign n247 = {n246, n244};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:41 */
  always @*
    case (n247)
      2'b10: n248 = int_mask;
      2'b01: n248 = n242;
      default: n248 = int_mask;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:41 */
  always @*
    case (n247)
      2'b10: n251 = 1'b1;
      2'b01: n251 = 1'b0;
      default: n251 = 1'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:303:51 */
  assign n252 = cpu_a[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:304:49 */
  assign n254 = n252 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:303:41 */
  always @*
    case (n254)
      1'b1: n257 = 1'b1;
      default: n257 = 1'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:25 */
  assign n258 = n260 ? n248 : int_mask;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:294:33 */
  assign n259 = n240 ? n251 : n257;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:25 */
  assign n260 = n240 & n239;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:25 */
  assign n262 = n239 ? n259 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:291:25 */
  assign n263 = SS_WR ? n238 : n258;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:291:25 */
  assign n265 = SS_WR ? 1'b0 : n262;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:34 */
  assign n275 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:49 */
  assign n277 = n275 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:66 */
  assign n278 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:81 */
  assign n280 = n278 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:57 */
  assign n281 = n280 & n277;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:24 */
  assign n282 = n281 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:318:26 */
  assign n286 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:328:53 */
  assign n288 = SS_DI[34:28]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:329:53 */
  assign n289 = SS_DI[27:21]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:330:62 */
  assign n290 = SS_DI[20:11]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:331:53 */
  assign n291 = SS_DI[10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:332:53 */
  assign n292 = SS_DI[9]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:333:53 */
  assign n293 = SS_DI[8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:58 */
  assign n294 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:45 */
  assign n295 = n294 & tmr_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:64 */
  assign n296 = cpu_cer & n295;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:41 */
  assign n297 = cpu_a[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:45 */
  assign n298 = ~n297;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:337:60 */
  assign n299 = cpu_do[6:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:340:57 */
  assign n300 = cpu_do[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:51 */
  assign n301 = ~tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:67 */
  assign n302 = cpu_do[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:57 */
  assign n303 = n302 & n301;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:41 */
  assign n305 = n303 ? 10'b1111111111 : tmr_pre_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:41 */
  assign n306 = n303 ? tmr_latch : tmr_value;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:33 */
  assign n307 = n298 ? tmr_pre_cnt : n305;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:33 */
  assign n308 = n298 ? tmr_value : n306;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n309 = n313 ? n299 : tmr_latch;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:33 */
  assign n310 = n298 ? tmr_en : n300;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n311 = n296 ? n307 : tmr_pre_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n312 = n296 ? n308 : tmr_value;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n313 = n298 & n296;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n314 = n296 ? n310 : tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n315 = SS_WR ? n290 : n311;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n316 = SS_WR ? n288 : n312;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n317 = SS_WR ? n289 : n309;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n318 = SS_WR ? n291 : n314;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n319 = SS_WR ? n292 : tmr_reload;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n320 = SS_WR ? n293 : tmr_irq;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:34 */
  assign n321 = ~SS_WR;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:350:33 */
  assign n323 = tmr_irq_ack ? 1'b0 : n320;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:357:76 */
  assign n325 = tmr_pre_cnt - 10'b0000000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:358:64 */
  assign n327 = tmr_pre_cnt == 10'b0000000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:359:108 */
  assign n329 = tmr_value - 7'b0000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:360:70 */
  assign n331 = tmr_value == 7'b0000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:360:57 */
  assign n334 = n331 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:354:33 */
  assign n336 = n351 ? 1'b1 : n323;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n337 = n342 ? n329 : n316;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:358:49 */
  assign n339 = n327 ? n334 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:358:49 */
  assign n340 = n331 & n327;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n341 = n352 ? n325 : n315;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n342 = n327 & tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n344 = tmr_en ? n339 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n346 = n340 & tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:367:41 */
  assign n347 = tmr_reload ? tmr_latch : n337;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:354:33 */
  assign n348 = tmr_en & io_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n349 = n353 ? n347 : n316;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n350 = n354 ? n344 : n319;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:354:33 */
  assign n351 = n346 & io_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n352 = n348 & n321;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n353 = io_ce & n321;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n354 = io_ce & n321;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n355 = n321 ? n336 : n320;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:34 */
  assign n376 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:49 */
  assign n378 = n376 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:66 */
  assign n379 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:81 */
  assign n381 = n379 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:57 */
  assign n382 = n381 & n378;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:24 */
  assign n383 = n382 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:393:27 */
  assign n385 = iop_sel | int_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:393:38 */
  assign n386 = n385 | tmr_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:393:49 */
  assign n387 = n386 | psg_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:396:26 */
  assign n390 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:400:48 */
  assign n392 = SS_DI[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:403:53 */
  assign n393 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:403:41 */
  assign n394 = n393 ? cpu_do : cpu_di;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:401:25 */
  assign n395 = n396 ? n394 : io_buf;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:401:25 */
  assign n396 = io_sel & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:399:25 */
  assign n397 = SS_WR ? n392 : n395;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:416:35 */
  assign n405 = ~io_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:423:43 */
  assign n406 = cpu_a[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:425:65 */
  assign n407 = io_buf[7:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:425:78 */
  assign n408 = {n407, int_mask};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:424:41 */
  assign n410 = n406 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:65 */
  assign n411 = io_buf[7:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:78 */
  assign n412 = {n411, tmr_irq};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:90 */
  assign n413 = ~IRQ1_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:88 */
  assign n414 = {n412, n413};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:103 */
  assign n415 = ~IRQ2_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:101 */
  assign n416 = {n414, n415};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:426:41 */
  assign n418 = n406 == 2'b11;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:423:33 */
  assign n419 = {n418, n410};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:423:33 */
  always @*
    case (n419)
      2'b10: n420 = n416;
      2'b01: n420 = n408;
      default: n420 = io_buf;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:432:49 */
  assign n421 = io_buf[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:432:53 */
  assign n422 = {n421, tmr_value};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:431:25 */
  assign n423 = tmr_sel ? n422 : io_buf;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:422:25 */
  assign n424 = int_sel ? n420 : n423;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:420:25 */
  assign n425 = iop_sel ? K : n424;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:418:25 */
  assign n427 = psg_sel ? 8'b00000000 : n425;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:416:25 */
  assign n428 = n405 ? DI : n427;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:441:48 */
  assign n431 = {cpu_clk_cnt, io_clk_cnt};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:442:16 */
  assign n432 = {n431, cpu_ss_do};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:16 */
  assign n433 = {n432, int_mask};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:27 */
  assign n434 = {n433, tmr_value};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:39 */
  assign n435 = {n434, tmr_latch};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:51 */
  assign n436 = {n435, tmr_pre_cnt};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:16 */
  assign n437 = {n436, tmr_en};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:25 */
  assign n438 = {n437, tmr_reload};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:38 */
  assign n439 = {n438, tmr_irq};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:48 */
  assign n440 = {n439, io_buf};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n443 <= 1'b0;
    else
      n443 <= n66;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n444 <= 1'b1;
    else
      n444 <= n174;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n445 <= 1'b1;
    else
      n445 <= n175;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:273:17 */
  assign n446 = n219 ? cpu_do : n447;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:273:17 */
  always @(posedge CLK or posedge n214)
    if (n214)
      n447 <= 8'b00000000;
    else
      n447 <= n446;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n448 <= 1'b0;
    else
      n448 <= n69;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n449 <= 1'b0;
    else
      n449 <= n72;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n450 <= 1'b0;
    else
      n450 <= n75;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:415:17 */
  always @(posedge CLK)
    n451 <= n428;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n452 <= 1'b1;
    else
      n452 <= n176;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n453 <= 5'b00000;
    else
      n453 <= n81;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n454 <= 3'b000;
    else
      n454 <= n82;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n455 <= 1'b0;
    else
      n455 <= n177;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:398:17 */
  always @(posedge CLK or posedge n390)
    if (n390)
      n456 <= 8'b11111111;
    else
      n456 <= n397;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:289:17 */
  always @(posedge CLK or posedge n236)
    if (n236)
      n457 <= 3'b000;
    else
      n457 <= n263;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n458 <= 10'b1111111111;
    else
      n458 <= n341;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n459 <= 7'b0000000;
    else
      n459 <= n349;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n460 <= 7'b0000000;
    else
      n460 <= n317;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n461 <= 1'b0;
    else
      n461 <= n318;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n462 <= 1'b0;
    else
      n462 <= n350;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n463 <= 1'b0;
    else
      n463 <= n355;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:289:17 */
  always @(posedge CLK or posedge n236)
    if (n236)
      n464 <= 1'b0;
    else
      n464 <= n265;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n465 <= 1'b0;
    else
      n465 <= SS_WR;
endmodule

