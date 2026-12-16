/*  This file is part of JT51.

    JT51 is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JT51 is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JT51.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 27-10-2016
    */
// Modified for BoogieWings savestate (auto_ss instrumentation): Umberto Parisi (rmonc79)


module jt51_pg(
    input               rst,
    input               clk,
    input               cen,
    input               zero,
    // Channel frequency
    input       [6:0]   kc_I,
    input       [5:0]   kf_I,
    // Operator multiplying
    input       [3:0]   mul_VI,
    // Operator detuning
    input       [2:0]   dt1_II,
    input       [1:0]   dt2_I,
    // phase modulation from LFO
    input       [7:0]   pm,
    input       [2:0]   pms_I,
    // phase operation
    input               pg_rst_III,
    output  reg [ 4:0]  keycode_III,
    output      [ 9:0]  pg_phase_X,
    // Savestate (auto_ss, modello F2). u_phsh = fase per operatore = 20*29 = 580 bit.
    // u_pgrstsh (1x4) e' pipeline reset, NON salvato.
    input      [579:0]  auto_ss_in,
    output     [579:0]  auto_ss_out,
    input               auto_ss_wr
    `ifdef JT51_PG_SIM
    ,output [19:0] phase_step_VII_out
    ,output [12:0] keycode_I_out
    `endif
);

wire [19:0] ph_VII;

reg [19:0]  phase_base_VI, phase_step_VII;
(* preserve, altera_attribute = "-name AUTO_SHIFT_REGISTER_RECOGNITION OFF" *) reg [19:0] ph_VIII;
reg [17:0]  phase_base_IV, phase_base_V;
wire pg_rst_VII;

wire        [11:0]  phinc_III;

// Q013: preserve stage III timing by moving its address register into
// the synchronous phase increment lookup. The table is original JT51
// fixed logic (not game ROM). Extract the 10-bit low part unchanged;
// all values before address 633 have high bits 01, afterwards 10.
// This fits one Cyclone V M10K rather than a 1024-way combinational LUT.
reg [9:0] phinc_low_III;
reg phinc_hi_III;

reg [13:0]  keycode_II;
reg [5:0]   dt1_kf_III;
reg [ 2:0]  dt1_kf_IV;

reg [4:0]   pow2;
reg [4:0]   dt1_offset_V;
reg [2:0]   pow2ind_IV;

reg  [2:0]  dt1_III, dt1_IV, dt1_V;

`ifdef JT51_PG_SIM
assign phase_step_VII_out = phase_step_VII;
assign keycode_I_out = keycode_I;
`endif

(* ramstyle = "M10K", romstyle = "M10K" *) reg [9:0] phinc_rom_low [0:1023];
initial begin
    phinc_rom_low[0] = 10'h113;
    phinc_rom_low[1] = 10'h114;
    phinc_rom_low[2] = 10'h115;
    phinc_rom_low[3] = 10'h116;
    phinc_rom_low[4] = 10'h117;
    phinc_rom_low[5] = 10'h118;
    phinc_rom_low[6] = 10'h119;
    phinc_rom_low[7] = 10'h11a;
    phinc_rom_low[8] = 10'h11c;
    phinc_rom_low[9] = 10'h11d;
    phinc_rom_low[10] = 10'h11e;
    phinc_rom_low[11] = 10'h11f;
    phinc_rom_low[12] = 10'h121;
    phinc_rom_low[13] = 10'h122;
    phinc_rom_low[14] = 10'h123;
    phinc_rom_low[15] = 10'h124;
    phinc_rom_low[16] = 10'h126;
    phinc_rom_low[17] = 10'h127;
    phinc_rom_low[18] = 10'h128;
    phinc_rom_low[19] = 10'h129;
    phinc_rom_low[20] = 10'h12a;
    phinc_rom_low[21] = 10'h12b;
    phinc_rom_low[22] = 10'h12c;
    phinc_rom_low[23] = 10'h12d;
    phinc_rom_low[24] = 10'h12f;
    phinc_rom_low[25] = 10'h130;
    phinc_rom_low[26] = 10'h131;
    phinc_rom_low[27] = 10'h132;
    phinc_rom_low[28] = 10'h134;
    phinc_rom_low[29] = 10'h135;
    phinc_rom_low[30] = 10'h136;
    phinc_rom_low[31] = 10'h137;
    phinc_rom_low[32] = 10'h139;
    phinc_rom_low[33] = 10'h13a;
    phinc_rom_low[34] = 10'h13b;
    phinc_rom_low[35] = 10'h13c;
    phinc_rom_low[36] = 10'h13d;
    phinc_rom_low[37] = 10'h13e;
    phinc_rom_low[38] = 10'h13f;
    phinc_rom_low[39] = 10'h140;
    phinc_rom_low[40] = 10'h142;
    phinc_rom_low[41] = 10'h143;
    phinc_rom_low[42] = 10'h144;
    phinc_rom_low[43] = 10'h145;
    phinc_rom_low[44] = 10'h147;
    phinc_rom_low[45] = 10'h148;
    phinc_rom_low[46] = 10'h149;
    phinc_rom_low[47] = 10'h14a;
    phinc_rom_low[48] = 10'h14c;
    phinc_rom_low[49] = 10'h14d;
    phinc_rom_low[50] = 10'h14e;
    phinc_rom_low[51] = 10'h14f;
    phinc_rom_low[52] = 10'h151;
    phinc_rom_low[53] = 10'h152;
    phinc_rom_low[54] = 10'h153;
    phinc_rom_low[55] = 10'h154;
    phinc_rom_low[56] = 10'h156;
    phinc_rom_low[57] = 10'h157;
    phinc_rom_low[58] = 10'h158;
    phinc_rom_low[59] = 10'h159;
    phinc_rom_low[60] = 10'h15b;
    phinc_rom_low[61] = 10'h15c;
    phinc_rom_low[62] = 10'h15d;
    phinc_rom_low[63] = 10'h15e;
    phinc_rom_low[64] = 10'h160;
    phinc_rom_low[65] = 10'h161;
    phinc_rom_low[66] = 10'h162;
    phinc_rom_low[67] = 10'h163;
    phinc_rom_low[68] = 10'h165;
    phinc_rom_low[69] = 10'h166;
    phinc_rom_low[70] = 10'h167;
    phinc_rom_low[71] = 10'h168;
    phinc_rom_low[72] = 10'h16a;
    phinc_rom_low[73] = 10'h16b;
    phinc_rom_low[74] = 10'h16c;
    phinc_rom_low[75] = 10'h16d;
    phinc_rom_low[76] = 10'h16f;
    phinc_rom_low[77] = 10'h170;
    phinc_rom_low[78] = 10'h171;
    phinc_rom_low[79] = 10'h172;
    phinc_rom_low[80] = 10'h174;
    phinc_rom_low[81] = 10'h175;
    phinc_rom_low[82] = 10'h176;
    phinc_rom_low[83] = 10'h177;
    phinc_rom_low[84] = 10'h179;
    phinc_rom_low[85] = 10'h17a;
    phinc_rom_low[86] = 10'h17b;
    phinc_rom_low[87] = 10'h17c;
    phinc_rom_low[88] = 10'h17e;
    phinc_rom_low[89] = 10'h17f;
    phinc_rom_low[90] = 10'h180;
    phinc_rom_low[91] = 10'h181;
    phinc_rom_low[92] = 10'h183;
    phinc_rom_low[93] = 10'h184;
    phinc_rom_low[94] = 10'h185;
    phinc_rom_low[95] = 10'h186;
    phinc_rom_low[96] = 10'h188;
    phinc_rom_low[97] = 10'h189;
    phinc_rom_low[98] = 10'h18a;
    phinc_rom_low[99] = 10'h18b;
    phinc_rom_low[100] = 10'h18d;
    phinc_rom_low[101] = 10'h18e;
    phinc_rom_low[102] = 10'h18f;
    phinc_rom_low[103] = 10'h190;
    phinc_rom_low[104] = 10'h192;
    phinc_rom_low[105] = 10'h193;
    phinc_rom_low[106] = 10'h195;
    phinc_rom_low[107] = 10'h196;
    phinc_rom_low[108] = 10'h197;
    phinc_rom_low[109] = 10'h198;
    phinc_rom_low[110] = 10'h19a;
    phinc_rom_low[111] = 10'h19b;
    phinc_rom_low[112] = 10'h19d;
    phinc_rom_low[113] = 10'h19e;
    phinc_rom_low[114] = 10'h19f;
    phinc_rom_low[115] = 10'h1a0;
    phinc_rom_low[116] = 10'h1a2;
    phinc_rom_low[117] = 10'h1a3;
    phinc_rom_low[118] = 10'h1a4;
    phinc_rom_low[119] = 10'h1a5;
    phinc_rom_low[120] = 10'h1a7;
    phinc_rom_low[121] = 10'h1a8;
    phinc_rom_low[122] = 10'h1a9;
    phinc_rom_low[123] = 10'h1aa;
    phinc_rom_low[124] = 10'h1ac;
    phinc_rom_low[125] = 10'h1ad;
    phinc_rom_low[126] = 10'h1ae;
    phinc_rom_low[127] = 10'h1af;
    phinc_rom_low[128] = 10'h1b2;
    phinc_rom_low[129] = 10'h1b3;
    phinc_rom_low[130] = 10'h1b4;
    phinc_rom_low[131] = 10'h1b5;
    phinc_rom_low[132] = 10'h1b7;
    phinc_rom_low[133] = 10'h1b8;
    phinc_rom_low[134] = 10'h1b9;
    phinc_rom_low[135] = 10'h1ba;
    phinc_rom_low[136] = 10'h1bc;
    phinc_rom_low[137] = 10'h1bd;
    phinc_rom_low[138] = 10'h1bf;
    phinc_rom_low[139] = 10'h1c0;
    phinc_rom_low[140] = 10'h1c1;
    phinc_rom_low[141] = 10'h1c2;
    phinc_rom_low[142] = 10'h1c4;
    phinc_rom_low[143] = 10'h1c5;
    phinc_rom_low[144] = 10'h1c7;
    phinc_rom_low[145] = 10'h1c8;
    phinc_rom_low[146] = 10'h1c9;
    phinc_rom_low[147] = 10'h1ca;
    phinc_rom_low[148] = 10'h1cc;
    phinc_rom_low[149] = 10'h1cd;
    phinc_rom_low[150] = 10'h1ce;
    phinc_rom_low[151] = 10'h1cf;
    phinc_rom_low[152] = 10'h1d1;
    phinc_rom_low[153] = 10'h1d2;
    phinc_rom_low[154] = 10'h1d4;
    phinc_rom_low[155] = 10'h1d5;
    phinc_rom_low[156] = 10'h1d6;
    phinc_rom_low[157] = 10'h1d7;
    phinc_rom_low[158] = 10'h1d9;
    phinc_rom_low[159] = 10'h1da;
    phinc_rom_low[160] = 10'h1dd;
    phinc_rom_low[161] = 10'h1de;
    phinc_rom_low[162] = 10'h1df;
    phinc_rom_low[163] = 10'h1e0;
    phinc_rom_low[164] = 10'h1e2;
    phinc_rom_low[165] = 10'h1e3;
    phinc_rom_low[166] = 10'h1e5;
    phinc_rom_low[167] = 10'h1e6;
    phinc_rom_low[168] = 10'h1e8;
    phinc_rom_low[169] = 10'h1e9;
    phinc_rom_low[170] = 10'h1ea;
    phinc_rom_low[171] = 10'h1eb;
    phinc_rom_low[172] = 10'h1ed;
    phinc_rom_low[173] = 10'h1ee;
    phinc_rom_low[174] = 10'h1f0;
    phinc_rom_low[175] = 10'h1f1;
    phinc_rom_low[176] = 10'h1f3;
    phinc_rom_low[177] = 10'h1f4;
    phinc_rom_low[178] = 10'h1f5;
    phinc_rom_low[179] = 10'h1f6;
    phinc_rom_low[180] = 10'h1f8;
    phinc_rom_low[181] = 10'h1f9;
    phinc_rom_low[182] = 10'h1fb;
    phinc_rom_low[183] = 10'h1fc;
    phinc_rom_low[184] = 10'h1fe;
    phinc_rom_low[185] = 10'h1ff;
    phinc_rom_low[186] = 10'h200;
    phinc_rom_low[187] = 10'h201;
    phinc_rom_low[188] = 10'h203;
    phinc_rom_low[189] = 10'h204;
    phinc_rom_low[190] = 10'h206;
    phinc_rom_low[191] = 10'h207;
    phinc_rom_low[192] = 10'h1b2;
    phinc_rom_low[193] = 10'h1b3;
    phinc_rom_low[194] = 10'h1b4;
    phinc_rom_low[195] = 10'h1b5;
    phinc_rom_low[196] = 10'h1b7;
    phinc_rom_low[197] = 10'h1b8;
    phinc_rom_low[198] = 10'h1b9;
    phinc_rom_low[199] = 10'h1ba;
    phinc_rom_low[200] = 10'h1bc;
    phinc_rom_low[201] = 10'h1bd;
    phinc_rom_low[202] = 10'h1bf;
    phinc_rom_low[203] = 10'h1c0;
    phinc_rom_low[204] = 10'h1c1;
    phinc_rom_low[205] = 10'h1c2;
    phinc_rom_low[206] = 10'h1c4;
    phinc_rom_low[207] = 10'h1c5;
    phinc_rom_low[208] = 10'h1c7;
    phinc_rom_low[209] = 10'h1c8;
    phinc_rom_low[210] = 10'h1c9;
    phinc_rom_low[211] = 10'h1ca;
    phinc_rom_low[212] = 10'h1cc;
    phinc_rom_low[213] = 10'h1cd;
    phinc_rom_low[214] = 10'h1ce;
    phinc_rom_low[215] = 10'h1cf;
    phinc_rom_low[216] = 10'h1d1;
    phinc_rom_low[217] = 10'h1d2;
    phinc_rom_low[218] = 10'h1d4;
    phinc_rom_low[219] = 10'h1d5;
    phinc_rom_low[220] = 10'h1d6;
    phinc_rom_low[221] = 10'h1d7;
    phinc_rom_low[222] = 10'h1d9;
    phinc_rom_low[223] = 10'h1da;
    phinc_rom_low[224] = 10'h1dd;
    phinc_rom_low[225] = 10'h1de;
    phinc_rom_low[226] = 10'h1df;
    phinc_rom_low[227] = 10'h1e0;
    phinc_rom_low[228] = 10'h1e2;
    phinc_rom_low[229] = 10'h1e3;
    phinc_rom_low[230] = 10'h1e5;
    phinc_rom_low[231] = 10'h1e6;
    phinc_rom_low[232] = 10'h1e8;
    phinc_rom_low[233] = 10'h1e9;
    phinc_rom_low[234] = 10'h1ea;
    phinc_rom_low[235] = 10'h1eb;
    phinc_rom_low[236] = 10'h1ed;
    phinc_rom_low[237] = 10'h1ee;
    phinc_rom_low[238] = 10'h1f0;
    phinc_rom_low[239] = 10'h1f1;
    phinc_rom_low[240] = 10'h1f3;
    phinc_rom_low[241] = 10'h1f4;
    phinc_rom_low[242] = 10'h1f5;
    phinc_rom_low[243] = 10'h1f6;
    phinc_rom_low[244] = 10'h1f8;
    phinc_rom_low[245] = 10'h1f9;
    phinc_rom_low[246] = 10'h1fb;
    phinc_rom_low[247] = 10'h1fc;
    phinc_rom_low[248] = 10'h1fe;
    phinc_rom_low[249] = 10'h1ff;
    phinc_rom_low[250] = 10'h200;
    phinc_rom_low[251] = 10'h201;
    phinc_rom_low[252] = 10'h203;
    phinc_rom_low[253] = 10'h204;
    phinc_rom_low[254] = 10'h206;
    phinc_rom_low[255] = 10'h207;
    phinc_rom_low[256] = 10'h209;
    phinc_rom_low[257] = 10'h20a;
    phinc_rom_low[258] = 10'h20b;
    phinc_rom_low[259] = 10'h20c;
    phinc_rom_low[260] = 10'h20e;
    phinc_rom_low[261] = 10'h20f;
    phinc_rom_low[262] = 10'h211;
    phinc_rom_low[263] = 10'h212;
    phinc_rom_low[264] = 10'h214;
    phinc_rom_low[265] = 10'h215;
    phinc_rom_low[266] = 10'h216;
    phinc_rom_low[267] = 10'h217;
    phinc_rom_low[268] = 10'h219;
    phinc_rom_low[269] = 10'h21a;
    phinc_rom_low[270] = 10'h21c;
    phinc_rom_low[271] = 10'h21d;
    phinc_rom_low[272] = 10'h21f;
    phinc_rom_low[273] = 10'h220;
    phinc_rom_low[274] = 10'h221;
    phinc_rom_low[275] = 10'h222;
    phinc_rom_low[276] = 10'h224;
    phinc_rom_low[277] = 10'h225;
    phinc_rom_low[278] = 10'h227;
    phinc_rom_low[279] = 10'h228;
    phinc_rom_low[280] = 10'h22a;
    phinc_rom_low[281] = 10'h22b;
    phinc_rom_low[282] = 10'h22c;
    phinc_rom_low[283] = 10'h22d;
    phinc_rom_low[284] = 10'h22f;
    phinc_rom_low[285] = 10'h230;
    phinc_rom_low[286] = 10'h232;
    phinc_rom_low[287] = 10'h233;
    phinc_rom_low[288] = 10'h236;
    phinc_rom_low[289] = 10'h237;
    phinc_rom_low[290] = 10'h238;
    phinc_rom_low[291] = 10'h239;
    phinc_rom_low[292] = 10'h23b;
    phinc_rom_low[293] = 10'h23c;
    phinc_rom_low[294] = 10'h23e;
    phinc_rom_low[295] = 10'h23f;
    phinc_rom_low[296] = 10'h241;
    phinc_rom_low[297] = 10'h242;
    phinc_rom_low[298] = 10'h244;
    phinc_rom_low[299] = 10'h245;
    phinc_rom_low[300] = 10'h247;
    phinc_rom_low[301] = 10'h248;
    phinc_rom_low[302] = 10'h249;
    phinc_rom_low[303] = 10'h24a;
    phinc_rom_low[304] = 10'h24d;
    phinc_rom_low[305] = 10'h24e;
    phinc_rom_low[306] = 10'h24f;
    phinc_rom_low[307] = 10'h250;
    phinc_rom_low[308] = 10'h252;
    phinc_rom_low[309] = 10'h253;
    phinc_rom_low[310] = 10'h255;
    phinc_rom_low[311] = 10'h256;
    phinc_rom_low[312] = 10'h258;
    phinc_rom_low[313] = 10'h259;
    phinc_rom_low[314] = 10'h25b;
    phinc_rom_low[315] = 10'h25c;
    phinc_rom_low[316] = 10'h25e;
    phinc_rom_low[317] = 10'h25f;
    phinc_rom_low[318] = 10'h260;
    phinc_rom_low[319] = 10'h261;
    phinc_rom_low[320] = 10'h265;
    phinc_rom_low[321] = 10'h266;
    phinc_rom_low[322] = 10'h267;
    phinc_rom_low[323] = 10'h268;
    phinc_rom_low[324] = 10'h26a;
    phinc_rom_low[325] = 10'h26b;
    phinc_rom_low[326] = 10'h26d;
    phinc_rom_low[327] = 10'h26e;
    phinc_rom_low[328] = 10'h270;
    phinc_rom_low[329] = 10'h271;
    phinc_rom_low[330] = 10'h273;
    phinc_rom_low[331] = 10'h274;
    phinc_rom_low[332] = 10'h276;
    phinc_rom_low[333] = 10'h277;
    phinc_rom_low[334] = 10'h278;
    phinc_rom_low[335] = 10'h279;
    phinc_rom_low[336] = 10'h27c;
    phinc_rom_low[337] = 10'h27d;
    phinc_rom_low[338] = 10'h27f;
    phinc_rom_low[339] = 10'h280;
    phinc_rom_low[340] = 10'h282;
    phinc_rom_low[341] = 10'h283;
    phinc_rom_low[342] = 10'h285;
    phinc_rom_low[343] = 10'h286;
    phinc_rom_low[344] = 10'h288;
    phinc_rom_low[345] = 10'h289;
    phinc_rom_low[346] = 10'h28b;
    phinc_rom_low[347] = 10'h28c;
    phinc_rom_low[348] = 10'h28e;
    phinc_rom_low[349] = 10'h28f;
    phinc_rom_low[350] = 10'h291;
    phinc_rom_low[351] = 10'h292;
    phinc_rom_low[352] = 10'h295;
    phinc_rom_low[353] = 10'h296;
    phinc_rom_low[354] = 10'h298;
    phinc_rom_low[355] = 10'h299;
    phinc_rom_low[356] = 10'h29b;
    phinc_rom_low[357] = 10'h29c;
    phinc_rom_low[358] = 10'h29e;
    phinc_rom_low[359] = 10'h29f;
    phinc_rom_low[360] = 10'h2a1;
    phinc_rom_low[361] = 10'h2a2;
    phinc_rom_low[362] = 10'h2a4;
    phinc_rom_low[363] = 10'h2a5;
    phinc_rom_low[364] = 10'h2a7;
    phinc_rom_low[365] = 10'h2a8;
    phinc_rom_low[366] = 10'h2aa;
    phinc_rom_low[367] = 10'h2ab;
    phinc_rom_low[368] = 10'h2ad;
    phinc_rom_low[369] = 10'h2ae;
    phinc_rom_low[370] = 10'h2b0;
    phinc_rom_low[371] = 10'h2b1;
    phinc_rom_low[372] = 10'h2b3;
    phinc_rom_low[373] = 10'h2b4;
    phinc_rom_low[374] = 10'h2b6;
    phinc_rom_low[375] = 10'h2b7;
    phinc_rom_low[376] = 10'h2b9;
    phinc_rom_low[377] = 10'h2ba;
    phinc_rom_low[378] = 10'h2bc;
    phinc_rom_low[379] = 10'h2bd;
    phinc_rom_low[380] = 10'h2bf;
    phinc_rom_low[381] = 10'h2c0;
    phinc_rom_low[382] = 10'h2c2;
    phinc_rom_low[383] = 10'h2c3;
    phinc_rom_low[384] = 10'h2c6;
    phinc_rom_low[385] = 10'h2c7;
    phinc_rom_low[386] = 10'h2c9;
    phinc_rom_low[387] = 10'h2ca;
    phinc_rom_low[388] = 10'h2cc;
    phinc_rom_low[389] = 10'h2cd;
    phinc_rom_low[390] = 10'h2cf;
    phinc_rom_low[391] = 10'h2d0;
    phinc_rom_low[392] = 10'h2d2;
    phinc_rom_low[393] = 10'h2d4;
    phinc_rom_low[394] = 10'h2d5;
    phinc_rom_low[395] = 10'h2d7;
    phinc_rom_low[396] = 10'h2d8;
    phinc_rom_low[397] = 10'h2da;
    phinc_rom_low[398] = 10'h2db;
    phinc_rom_low[399] = 10'h2dd;
    phinc_rom_low[400] = 10'h2df;
    phinc_rom_low[401] = 10'h2e0;
    phinc_rom_low[402] = 10'h2e2;
    phinc_rom_low[403] = 10'h2e3;
    phinc_rom_low[404] = 10'h2e5;
    phinc_rom_low[405] = 10'h2e6;
    phinc_rom_low[406] = 10'h2e8;
    phinc_rom_low[407] = 10'h2e9;
    phinc_rom_low[408] = 10'h2eb;
    phinc_rom_low[409] = 10'h2ed;
    phinc_rom_low[410] = 10'h2ee;
    phinc_rom_low[411] = 10'h2f0;
    phinc_rom_low[412] = 10'h2f1;
    phinc_rom_low[413] = 10'h2f3;
    phinc_rom_low[414] = 10'h2f4;
    phinc_rom_low[415] = 10'h2f6;
    phinc_rom_low[416] = 10'h2f9;
    phinc_rom_low[417] = 10'h2fa;
    phinc_rom_low[418] = 10'h2fc;
    phinc_rom_low[419] = 10'h2fd;
    phinc_rom_low[420] = 10'h2ff;
    phinc_rom_low[421] = 10'h301;
    phinc_rom_low[422] = 10'h302;
    phinc_rom_low[423] = 10'h304;
    phinc_rom_low[424] = 10'h306;
    phinc_rom_low[425] = 10'h307;
    phinc_rom_low[426] = 10'h309;
    phinc_rom_low[427] = 10'h30a;
    phinc_rom_low[428] = 10'h30c;
    phinc_rom_low[429] = 10'h30e;
    phinc_rom_low[430] = 10'h30f;
    phinc_rom_low[431] = 10'h311;
    phinc_rom_low[432] = 10'h313;
    phinc_rom_low[433] = 10'h314;
    phinc_rom_low[434] = 10'h316;
    phinc_rom_low[435] = 10'h317;
    phinc_rom_low[436] = 10'h319;
    phinc_rom_low[437] = 10'h31b;
    phinc_rom_low[438] = 10'h31c;
    phinc_rom_low[439] = 10'h31e;
    phinc_rom_low[440] = 10'h320;
    phinc_rom_low[441] = 10'h321;
    phinc_rom_low[442] = 10'h323;
    phinc_rom_low[443] = 10'h324;
    phinc_rom_low[444] = 10'h326;
    phinc_rom_low[445] = 10'h328;
    phinc_rom_low[446] = 10'h329;
    phinc_rom_low[447] = 10'h32b;
    phinc_rom_low[448] = 10'h2c6;
    phinc_rom_low[449] = 10'h2c7;
    phinc_rom_low[450] = 10'h2c9;
    phinc_rom_low[451] = 10'h2ca;
    phinc_rom_low[452] = 10'h2cc;
    phinc_rom_low[453] = 10'h2cd;
    phinc_rom_low[454] = 10'h2cf;
    phinc_rom_low[455] = 10'h2d0;
    phinc_rom_low[456] = 10'h2d2;
    phinc_rom_low[457] = 10'h2d4;
    phinc_rom_low[458] = 10'h2d5;
    phinc_rom_low[459] = 10'h2d7;
    phinc_rom_low[460] = 10'h2d8;
    phinc_rom_low[461] = 10'h2da;
    phinc_rom_low[462] = 10'h2db;
    phinc_rom_low[463] = 10'h2dd;
    phinc_rom_low[464] = 10'h2df;
    phinc_rom_low[465] = 10'h2e0;
    phinc_rom_low[466] = 10'h2e2;
    phinc_rom_low[467] = 10'h2e3;
    phinc_rom_low[468] = 10'h2e5;
    phinc_rom_low[469] = 10'h2e6;
    phinc_rom_low[470] = 10'h2e8;
    phinc_rom_low[471] = 10'h2e9;
    phinc_rom_low[472] = 10'h2eb;
    phinc_rom_low[473] = 10'h2ed;
    phinc_rom_low[474] = 10'h2ee;
    phinc_rom_low[475] = 10'h2f0;
    phinc_rom_low[476] = 10'h2f1;
    phinc_rom_low[477] = 10'h2f3;
    phinc_rom_low[478] = 10'h2f4;
    phinc_rom_low[479] = 10'h2f6;
    phinc_rom_low[480] = 10'h2f9;
    phinc_rom_low[481] = 10'h2fa;
    phinc_rom_low[482] = 10'h2fc;
    phinc_rom_low[483] = 10'h2fd;
    phinc_rom_low[484] = 10'h2ff;
    phinc_rom_low[485] = 10'h301;
    phinc_rom_low[486] = 10'h302;
    phinc_rom_low[487] = 10'h304;
    phinc_rom_low[488] = 10'h306;
    phinc_rom_low[489] = 10'h307;
    phinc_rom_low[490] = 10'h309;
    phinc_rom_low[491] = 10'h30a;
    phinc_rom_low[492] = 10'h30c;
    phinc_rom_low[493] = 10'h30e;
    phinc_rom_low[494] = 10'h30f;
    phinc_rom_low[495] = 10'h311;
    phinc_rom_low[496] = 10'h313;
    phinc_rom_low[497] = 10'h314;
    phinc_rom_low[498] = 10'h316;
    phinc_rom_low[499] = 10'h317;
    phinc_rom_low[500] = 10'h319;
    phinc_rom_low[501] = 10'h31b;
    phinc_rom_low[502] = 10'h31c;
    phinc_rom_low[503] = 10'h31e;
    phinc_rom_low[504] = 10'h320;
    phinc_rom_low[505] = 10'h321;
    phinc_rom_low[506] = 10'h323;
    phinc_rom_low[507] = 10'h324;
    phinc_rom_low[508] = 10'h326;
    phinc_rom_low[509] = 10'h328;
    phinc_rom_low[510] = 10'h329;
    phinc_rom_low[511] = 10'h32b;
    phinc_rom_low[512] = 10'h32d;
    phinc_rom_low[513] = 10'h32e;
    phinc_rom_low[514] = 10'h330;
    phinc_rom_low[515] = 10'h331;
    phinc_rom_low[516] = 10'h333;
    phinc_rom_low[517] = 10'h335;
    phinc_rom_low[518] = 10'h336;
    phinc_rom_low[519] = 10'h338;
    phinc_rom_low[520] = 10'h33a;
    phinc_rom_low[521] = 10'h33b;
    phinc_rom_low[522] = 10'h33d;
    phinc_rom_low[523] = 10'h33e;
    phinc_rom_low[524] = 10'h340;
    phinc_rom_low[525] = 10'h342;
    phinc_rom_low[526] = 10'h343;
    phinc_rom_low[527] = 10'h345;
    phinc_rom_low[528] = 10'h348;
    phinc_rom_low[529] = 10'h349;
    phinc_rom_low[530] = 10'h34b;
    phinc_rom_low[531] = 10'h34c;
    phinc_rom_low[532] = 10'h34e;
    phinc_rom_low[533] = 10'h350;
    phinc_rom_low[534] = 10'h351;
    phinc_rom_low[535] = 10'h353;
    phinc_rom_low[536] = 10'h355;
    phinc_rom_low[537] = 10'h357;
    phinc_rom_low[538] = 10'h358;
    phinc_rom_low[539] = 10'h35a;
    phinc_rom_low[540] = 10'h35c;
    phinc_rom_low[541] = 10'h35d;
    phinc_rom_low[542] = 10'h35f;
    phinc_rom_low[543] = 10'h360;
    phinc_rom_low[544] = 10'h363;
    phinc_rom_low[545] = 10'h364;
    phinc_rom_low[546] = 10'h366;
    phinc_rom_low[547] = 10'h367;
    phinc_rom_low[548] = 10'h369;
    phinc_rom_low[549] = 10'h36b;
    phinc_rom_low[550] = 10'h36c;
    phinc_rom_low[551] = 10'h36e;
    phinc_rom_low[552] = 10'h370;
    phinc_rom_low[553] = 10'h372;
    phinc_rom_low[554] = 10'h373;
    phinc_rom_low[555] = 10'h375;
    phinc_rom_low[556] = 10'h377;
    phinc_rom_low[557] = 10'h378;
    phinc_rom_low[558] = 10'h37a;
    phinc_rom_low[559] = 10'h37b;
    phinc_rom_low[560] = 10'h37e;
    phinc_rom_low[561] = 10'h37f;
    phinc_rom_low[562] = 10'h381;
    phinc_rom_low[563] = 10'h383;
    phinc_rom_low[564] = 10'h385;
    phinc_rom_low[565] = 10'h386;
    phinc_rom_low[566] = 10'h388;
    phinc_rom_low[567] = 10'h38a;
    phinc_rom_low[568] = 10'h38c;
    phinc_rom_low[569] = 10'h38d;
    phinc_rom_low[570] = 10'h38f;
    phinc_rom_low[571] = 10'h391;
    phinc_rom_low[572] = 10'h393;
    phinc_rom_low[573] = 10'h394;
    phinc_rom_low[574] = 10'h396;
    phinc_rom_low[575] = 10'h398;
    phinc_rom_low[576] = 10'h39a;
    phinc_rom_low[577] = 10'h39b;
    phinc_rom_low[578] = 10'h39d;
    phinc_rom_low[579] = 10'h39f;
    phinc_rom_low[580] = 10'h3a1;
    phinc_rom_low[581] = 10'h3a2;
    phinc_rom_low[582] = 10'h3a4;
    phinc_rom_low[583] = 10'h3a6;
    phinc_rom_low[584] = 10'h3a8;
    phinc_rom_low[585] = 10'h3a9;
    phinc_rom_low[586] = 10'h3ab;
    phinc_rom_low[587] = 10'h3ad;
    phinc_rom_low[588] = 10'h3af;
    phinc_rom_low[589] = 10'h3b0;
    phinc_rom_low[590] = 10'h3b2;
    phinc_rom_low[591] = 10'h3b4;
    phinc_rom_low[592] = 10'h3b7;
    phinc_rom_low[593] = 10'h3b8;
    phinc_rom_low[594] = 10'h3ba;
    phinc_rom_low[595] = 10'h3bc;
    phinc_rom_low[596] = 10'h3be;
    phinc_rom_low[597] = 10'h3bf;
    phinc_rom_low[598] = 10'h3c1;
    phinc_rom_low[599] = 10'h3c3;
    phinc_rom_low[600] = 10'h3c5;
    phinc_rom_low[601] = 10'h3c6;
    phinc_rom_low[602] = 10'h3c8;
    phinc_rom_low[603] = 10'h3ca;
    phinc_rom_low[604] = 10'h3cc;
    phinc_rom_low[605] = 10'h3cd;
    phinc_rom_low[606] = 10'h3cf;
    phinc_rom_low[607] = 10'h3d1;
    phinc_rom_low[608] = 10'h3d3;
    phinc_rom_low[609] = 10'h3d4;
    phinc_rom_low[610] = 10'h3d6;
    phinc_rom_low[611] = 10'h3d8;
    phinc_rom_low[612] = 10'h3da;
    phinc_rom_low[613] = 10'h3db;
    phinc_rom_low[614] = 10'h3dd;
    phinc_rom_low[615] = 10'h3df;
    phinc_rom_low[616] = 10'h3e1;
    phinc_rom_low[617] = 10'h3e3;
    phinc_rom_low[618] = 10'h3e5;
    phinc_rom_low[619] = 10'h3e6;
    phinc_rom_low[620] = 10'h3e8;
    phinc_rom_low[621] = 10'h3ea;
    phinc_rom_low[622] = 10'h3ec;
    phinc_rom_low[623] = 10'h3ed;
    phinc_rom_low[624] = 10'h3f0;
    phinc_rom_low[625] = 10'h3f1;
    phinc_rom_low[626] = 10'h3f3;
    phinc_rom_low[627] = 10'h3f5;
    phinc_rom_low[628] = 10'h3f7;
    phinc_rom_low[629] = 10'h3f9;
    phinc_rom_low[630] = 10'h3fb;
    phinc_rom_low[631] = 10'h3fc;
    phinc_rom_low[632] = 10'h3ff;
    phinc_rom_low[633] = 10'h000;
    phinc_rom_low[634] = 10'h002;
    phinc_rom_low[635] = 10'h004;
    phinc_rom_low[636] = 10'h006;
    phinc_rom_low[637] = 10'h008;
    phinc_rom_low[638] = 10'h00a;
    phinc_rom_low[639] = 10'h00b;
    phinc_rom_low[640] = 10'h00e;
    phinc_rom_low[641] = 10'h00f;
    phinc_rom_low[642] = 10'h011;
    phinc_rom_low[643] = 10'h013;
    phinc_rom_low[644] = 10'h015;
    phinc_rom_low[645] = 10'h017;
    phinc_rom_low[646] = 10'h019;
    phinc_rom_low[647] = 10'h01a;
    phinc_rom_low[648] = 10'h01d;
    phinc_rom_low[649] = 10'h01e;
    phinc_rom_low[650] = 10'h020;
    phinc_rom_low[651] = 10'h022;
    phinc_rom_low[652] = 10'h024;
    phinc_rom_low[653] = 10'h026;
    phinc_rom_low[654] = 10'h028;
    phinc_rom_low[655] = 10'h029;
    phinc_rom_low[656] = 10'h02c;
    phinc_rom_low[657] = 10'h02d;
    phinc_rom_low[658] = 10'h02f;
    phinc_rom_low[659] = 10'h031;
    phinc_rom_low[660] = 10'h033;
    phinc_rom_low[661] = 10'h035;
    phinc_rom_low[662] = 10'h037;
    phinc_rom_low[663] = 10'h038;
    phinc_rom_low[664] = 10'h03b;
    phinc_rom_low[665] = 10'h03c;
    phinc_rom_low[666] = 10'h03e;
    phinc_rom_low[667] = 10'h040;
    phinc_rom_low[668] = 10'h042;
    phinc_rom_low[669] = 10'h044;
    phinc_rom_low[670] = 10'h046;
    phinc_rom_low[671] = 10'h047;
    phinc_rom_low[672] = 10'h04a;
    phinc_rom_low[673] = 10'h04b;
    phinc_rom_low[674] = 10'h04d;
    phinc_rom_low[675] = 10'h04f;
    phinc_rom_low[676] = 10'h051;
    phinc_rom_low[677] = 10'h053;
    phinc_rom_low[678] = 10'h055;
    phinc_rom_low[679] = 10'h056;
    phinc_rom_low[680] = 10'h059;
    phinc_rom_low[681] = 10'h05b;
    phinc_rom_low[682] = 10'h05d;
    phinc_rom_low[683] = 10'h05e;
    phinc_rom_low[684] = 10'h061;
    phinc_rom_low[685] = 10'h062;
    phinc_rom_low[686] = 10'h064;
    phinc_rom_low[687] = 10'h066;
    phinc_rom_low[688] = 10'h069;
    phinc_rom_low[689] = 10'h06a;
    phinc_rom_low[690] = 10'h06c;
    phinc_rom_low[691] = 10'h06e;
    phinc_rom_low[692] = 10'h070;
    phinc_rom_low[693] = 10'h072;
    phinc_rom_low[694] = 10'h074;
    phinc_rom_low[695] = 10'h075;
    phinc_rom_low[696] = 10'h078;
    phinc_rom_low[697] = 10'h07a;
    phinc_rom_low[698] = 10'h07c;
    phinc_rom_low[699] = 10'h07d;
    phinc_rom_low[700] = 10'h080;
    phinc_rom_low[701] = 10'h081;
    phinc_rom_low[702] = 10'h083;
    phinc_rom_low[703] = 10'h085;
    phinc_rom_low[704] = 10'h00e;
    phinc_rom_low[705] = 10'h00f;
    phinc_rom_low[706] = 10'h011;
    phinc_rom_low[707] = 10'h013;
    phinc_rom_low[708] = 10'h015;
    phinc_rom_low[709] = 10'h017;
    phinc_rom_low[710] = 10'h019;
    phinc_rom_low[711] = 10'h01a;
    phinc_rom_low[712] = 10'h01d;
    phinc_rom_low[713] = 10'h01e;
    phinc_rom_low[714] = 10'h020;
    phinc_rom_low[715] = 10'h022;
    phinc_rom_low[716] = 10'h024;
    phinc_rom_low[717] = 10'h026;
    phinc_rom_low[718] = 10'h028;
    phinc_rom_low[719] = 10'h029;
    phinc_rom_low[720] = 10'h02c;
    phinc_rom_low[721] = 10'h02d;
    phinc_rom_low[722] = 10'h02f;
    phinc_rom_low[723] = 10'h031;
    phinc_rom_low[724] = 10'h033;
    phinc_rom_low[725] = 10'h035;
    phinc_rom_low[726] = 10'h037;
    phinc_rom_low[727] = 10'h038;
    phinc_rom_low[728] = 10'h03b;
    phinc_rom_low[729] = 10'h03c;
    phinc_rom_low[730] = 10'h03e;
    phinc_rom_low[731] = 10'h040;
    phinc_rom_low[732] = 10'h042;
    phinc_rom_low[733] = 10'h044;
    phinc_rom_low[734] = 10'h046;
    phinc_rom_low[735] = 10'h047;
    phinc_rom_low[736] = 10'h04a;
    phinc_rom_low[737] = 10'h04b;
    phinc_rom_low[738] = 10'h04d;
    phinc_rom_low[739] = 10'h04f;
    phinc_rom_low[740] = 10'h051;
    phinc_rom_low[741] = 10'h053;
    phinc_rom_low[742] = 10'h055;
    phinc_rom_low[743] = 10'h056;
    phinc_rom_low[744] = 10'h059;
    phinc_rom_low[745] = 10'h05b;
    phinc_rom_low[746] = 10'h05d;
    phinc_rom_low[747] = 10'h05e;
    phinc_rom_low[748] = 10'h061;
    phinc_rom_low[749] = 10'h062;
    phinc_rom_low[750] = 10'h064;
    phinc_rom_low[751] = 10'h066;
    phinc_rom_low[752] = 10'h069;
    phinc_rom_low[753] = 10'h06a;
    phinc_rom_low[754] = 10'h06c;
    phinc_rom_low[755] = 10'h06e;
    phinc_rom_low[756] = 10'h070;
    phinc_rom_low[757] = 10'h072;
    phinc_rom_low[758] = 10'h074;
    phinc_rom_low[759] = 10'h075;
    phinc_rom_low[760] = 10'h078;
    phinc_rom_low[761] = 10'h07a;
    phinc_rom_low[762] = 10'h07c;
    phinc_rom_low[763] = 10'h07d;
    phinc_rom_low[764] = 10'h080;
    phinc_rom_low[765] = 10'h081;
    phinc_rom_low[766] = 10'h083;
    phinc_rom_low[767] = 10'h085;
    phinc_rom_low[768] = 10'h089;
    phinc_rom_low[769] = 10'h08a;
    phinc_rom_low[770] = 10'h08c;
    phinc_rom_low[771] = 10'h08e;
    phinc_rom_low[772] = 10'h090;
    phinc_rom_low[773] = 10'h092;
    phinc_rom_low[774] = 10'h094;
    phinc_rom_low[775] = 10'h095;
    phinc_rom_low[776] = 10'h098;
    phinc_rom_low[777] = 10'h09a;
    phinc_rom_low[778] = 10'h09c;
    phinc_rom_low[779] = 10'h09d;
    phinc_rom_low[780] = 10'h0a0;
    phinc_rom_low[781] = 10'h0a1;
    phinc_rom_low[782] = 10'h0a3;
    phinc_rom_low[783] = 10'h0a5;
    phinc_rom_low[784] = 10'h0a8;
    phinc_rom_low[785] = 10'h0aa;
    phinc_rom_low[786] = 10'h0ac;
    phinc_rom_low[787] = 10'h0ae;
    phinc_rom_low[788] = 10'h0af;
    phinc_rom_low[789] = 10'h0b2;
    phinc_rom_low[790] = 10'h0b3;
    phinc_rom_low[791] = 10'h0b6;
    phinc_rom_low[792] = 10'h0b8;
    phinc_rom_low[793] = 10'h0ba;
    phinc_rom_low[794] = 10'h0bc;
    phinc_rom_low[795] = 10'h0be;
    phinc_rom_low[796] = 10'h0bf;
    phinc_rom_low[797] = 10'h0c2;
    phinc_rom_low[798] = 10'h0c3;
    phinc_rom_low[799] = 10'h0c6;
    phinc_rom_low[800] = 10'h0c9;
    phinc_rom_low[801] = 10'h0cb;
    phinc_rom_low[802] = 10'h0cd;
    phinc_rom_low[803] = 10'h0cf;
    phinc_rom_low[804] = 10'h0d0;
    phinc_rom_low[805] = 10'h0d3;
    phinc_rom_low[806] = 10'h0d4;
    phinc_rom_low[807] = 10'h0d7;
    phinc_rom_low[808] = 10'h0d9;
    phinc_rom_low[809] = 10'h0db;
    phinc_rom_low[810] = 10'h0dd;
    phinc_rom_low[811] = 10'h0df;
    phinc_rom_low[812] = 10'h0e0;
    phinc_rom_low[813] = 10'h0e3;
    phinc_rom_low[814] = 10'h0e4;
    phinc_rom_low[815] = 10'h0e7;
    phinc_rom_low[816] = 10'h0e9;
    phinc_rom_low[817] = 10'h0eb;
    phinc_rom_low[818] = 10'h0ed;
    phinc_rom_low[819] = 10'h0ef;
    phinc_rom_low[820] = 10'h0f0;
    phinc_rom_low[821] = 10'h0f3;
    phinc_rom_low[822] = 10'h0f4;
    phinc_rom_low[823] = 10'h0f7;
    phinc_rom_low[824] = 10'h0f9;
    phinc_rom_low[825] = 10'h0fb;
    phinc_rom_low[826] = 10'h0fd;
    phinc_rom_low[827] = 10'h0ff;
    phinc_rom_low[828] = 10'h100;
    phinc_rom_low[829] = 10'h103;
    phinc_rom_low[830] = 10'h104;
    phinc_rom_low[831] = 10'h107;
    phinc_rom_low[832] = 10'h10b;
    phinc_rom_low[833] = 10'h10d;
    phinc_rom_low[834] = 10'h10f;
    phinc_rom_low[835] = 10'h111;
    phinc_rom_low[836] = 10'h112;
    phinc_rom_low[837] = 10'h115;
    phinc_rom_low[838] = 10'h116;
    phinc_rom_low[839] = 10'h119;
    phinc_rom_low[840] = 10'h11b;
    phinc_rom_low[841] = 10'h11d;
    phinc_rom_low[842] = 10'h11f;
    phinc_rom_low[843] = 10'h121;
    phinc_rom_low[844] = 10'h122;
    phinc_rom_low[845] = 10'h125;
    phinc_rom_low[846] = 10'h126;
    phinc_rom_low[847] = 10'h129;
    phinc_rom_low[848] = 10'h12c;
    phinc_rom_low[849] = 10'h12e;
    phinc_rom_low[850] = 10'h130;
    phinc_rom_low[851] = 10'h132;
    phinc_rom_low[852] = 10'h133;
    phinc_rom_low[853] = 10'h136;
    phinc_rom_low[854] = 10'h137;
    phinc_rom_low[855] = 10'h13a;
    phinc_rom_low[856] = 10'h13c;
    phinc_rom_low[857] = 10'h13e;
    phinc_rom_low[858] = 10'h140;
    phinc_rom_low[859] = 10'h142;
    phinc_rom_low[860] = 10'h143;
    phinc_rom_low[861] = 10'h146;
    phinc_rom_low[862] = 10'h147;
    phinc_rom_low[863] = 10'h14a;
    phinc_rom_low[864] = 10'h14e;
    phinc_rom_low[865] = 10'h150;
    phinc_rom_low[866] = 10'h152;
    phinc_rom_low[867] = 10'h154;
    phinc_rom_low[868] = 10'h155;
    phinc_rom_low[869] = 10'h158;
    phinc_rom_low[870] = 10'h159;
    phinc_rom_low[871] = 10'h15c;
    phinc_rom_low[872] = 10'h15e;
    phinc_rom_low[873] = 10'h160;
    phinc_rom_low[874] = 10'h162;
    phinc_rom_low[875] = 10'h164;
    phinc_rom_low[876] = 10'h167;
    phinc_rom_low[877] = 10'h16a;
    phinc_rom_low[878] = 10'h16b;
    phinc_rom_low[879] = 10'h16e;
    phinc_rom_low[880] = 10'h171;
    phinc_rom_low[881] = 10'h173;
    phinc_rom_low[882] = 10'h175;
    phinc_rom_low[883] = 10'h177;
    phinc_rom_low[884] = 10'h178;
    phinc_rom_low[885] = 10'h17b;
    phinc_rom_low[886] = 10'h17c;
    phinc_rom_low[887] = 10'h17f;
    phinc_rom_low[888] = 10'h181;
    phinc_rom_low[889] = 10'h183;
    phinc_rom_low[890] = 10'h185;
    phinc_rom_low[891] = 10'h187;
    phinc_rom_low[892] = 10'h18a;
    phinc_rom_low[893] = 10'h18d;
    phinc_rom_low[894] = 10'h18e;
    phinc_rom_low[895] = 10'h191;
    phinc_rom_low[896] = 10'h194;
    phinc_rom_low[897] = 10'h196;
    phinc_rom_low[898] = 10'h198;
    phinc_rom_low[899] = 10'h19a;
    phinc_rom_low[900] = 10'h19b;
    phinc_rom_low[901] = 10'h19e;
    phinc_rom_low[902] = 10'h19f;
    phinc_rom_low[903] = 10'h1a2;
    phinc_rom_low[904] = 10'h1a4;
    phinc_rom_low[905] = 10'h1a6;
    phinc_rom_low[906] = 10'h1a8;
    phinc_rom_low[907] = 10'h1aa;
    phinc_rom_low[908] = 10'h1ad;
    phinc_rom_low[909] = 10'h1b0;
    phinc_rom_low[910] = 10'h1b1;
    phinc_rom_low[911] = 10'h1b4;
    phinc_rom_low[912] = 10'h1b8;
    phinc_rom_low[913] = 10'h1ba;
    phinc_rom_low[914] = 10'h1bc;
    phinc_rom_low[915] = 10'h1be;
    phinc_rom_low[916] = 10'h1bf;
    phinc_rom_low[917] = 10'h1c2;
    phinc_rom_low[918] = 10'h1c3;
    phinc_rom_low[919] = 10'h1c6;
    phinc_rom_low[920] = 10'h1c8;
    phinc_rom_low[921] = 10'h1ca;
    phinc_rom_low[922] = 10'h1cc;
    phinc_rom_low[923] = 10'h1ce;
    phinc_rom_low[924] = 10'h1d1;
    phinc_rom_low[925] = 10'h1d4;
    phinc_rom_low[926] = 10'h1d5;
    phinc_rom_low[927] = 10'h1d8;
    phinc_rom_low[928] = 10'h1dc;
    phinc_rom_low[929] = 10'h1de;
    phinc_rom_low[930] = 10'h1e0;
    phinc_rom_low[931] = 10'h1e2;
    phinc_rom_low[932] = 10'h1e3;
    phinc_rom_low[933] = 10'h1e6;
    phinc_rom_low[934] = 10'h1e7;
    phinc_rom_low[935] = 10'h1ea;
    phinc_rom_low[936] = 10'h1ec;
    phinc_rom_low[937] = 10'h1ee;
    phinc_rom_low[938] = 10'h1f0;
    phinc_rom_low[939] = 10'h1f2;
    phinc_rom_low[940] = 10'h1f5;
    phinc_rom_low[941] = 10'h1f8;
    phinc_rom_low[942] = 10'h1f9;
    phinc_rom_low[943] = 10'h1fc;
    phinc_rom_low[944] = 10'h201;
    phinc_rom_low[945] = 10'h203;
    phinc_rom_low[946] = 10'h205;
    phinc_rom_low[947] = 10'h207;
    phinc_rom_low[948] = 10'h208;
    phinc_rom_low[949] = 10'h20b;
    phinc_rom_low[950] = 10'h20c;
    phinc_rom_low[951] = 10'h20f;
    phinc_rom_low[952] = 10'h211;
    phinc_rom_low[953] = 10'h213;
    phinc_rom_low[954] = 10'h215;
    phinc_rom_low[955] = 10'h217;
    phinc_rom_low[956] = 10'h21a;
    phinc_rom_low[957] = 10'h21d;
    phinc_rom_low[958] = 10'h21e;
    phinc_rom_low[959] = 10'h221;
    phinc_rom_low[960] = 10'h194;
    phinc_rom_low[961] = 10'h196;
    phinc_rom_low[962] = 10'h198;
    phinc_rom_low[963] = 10'h19a;
    phinc_rom_low[964] = 10'h19b;
    phinc_rom_low[965] = 10'h19e;
    phinc_rom_low[966] = 10'h19f;
    phinc_rom_low[967] = 10'h1a2;
    phinc_rom_low[968] = 10'h1a4;
    phinc_rom_low[969] = 10'h1a6;
    phinc_rom_low[970] = 10'h1a8;
    phinc_rom_low[971] = 10'h1aa;
    phinc_rom_low[972] = 10'h1ad;
    phinc_rom_low[973] = 10'h1b0;
    phinc_rom_low[974] = 10'h1b1;
    phinc_rom_low[975] = 10'h1b4;
    phinc_rom_low[976] = 10'h1b8;
    phinc_rom_low[977] = 10'h1ba;
    phinc_rom_low[978] = 10'h1bc;
    phinc_rom_low[979] = 10'h1be;
    phinc_rom_low[980] = 10'h1bf;
    phinc_rom_low[981] = 10'h1c2;
    phinc_rom_low[982] = 10'h1c3;
    phinc_rom_low[983] = 10'h1c6;
    phinc_rom_low[984] = 10'h1c8;
    phinc_rom_low[985] = 10'h1ca;
    phinc_rom_low[986] = 10'h1cc;
    phinc_rom_low[987] = 10'h1ce;
    phinc_rom_low[988] = 10'h1d1;
    phinc_rom_low[989] = 10'h1d4;
    phinc_rom_low[990] = 10'h1d5;
    phinc_rom_low[991] = 10'h1d8;
    phinc_rom_low[992] = 10'h1dc;
    phinc_rom_low[993] = 10'h1de;
    phinc_rom_low[994] = 10'h1e0;
    phinc_rom_low[995] = 10'h1e2;
    phinc_rom_low[996] = 10'h1e3;
    phinc_rom_low[997] = 10'h1e6;
    phinc_rom_low[998] = 10'h1e7;
    phinc_rom_low[999] = 10'h1ea;
    phinc_rom_low[1000] = 10'h1ec;
    phinc_rom_low[1001] = 10'h1ee;
    phinc_rom_low[1002] = 10'h1f0;
    phinc_rom_low[1003] = 10'h1f2;
    phinc_rom_low[1004] = 10'h1f5;
    phinc_rom_low[1005] = 10'h1f8;
    phinc_rom_low[1006] = 10'h1f9;
    phinc_rom_low[1007] = 10'h1fc;
    phinc_rom_low[1008] = 10'h201;
    phinc_rom_low[1009] = 10'h203;
    phinc_rom_low[1010] = 10'h205;
    phinc_rom_low[1011] = 10'h207;
    phinc_rom_low[1012] = 10'h208;
    phinc_rom_low[1013] = 10'h20b;
    phinc_rom_low[1014] = 10'h20c;
    phinc_rom_low[1015] = 10'h20f;
    phinc_rom_low[1016] = 10'h211;
    phinc_rom_low[1017] = 10'h213;
    phinc_rom_low[1018] = 10'h215;
    phinc_rom_low[1019] = 10'h217;
    phinc_rom_low[1020] = 10'h21a;
    phinc_rom_low[1021] = 10'h21d;
    phinc_rom_low[1022] = 10'h21e;
    phinc_rom_low[1023] = 10'h221;
end
always @(posedge clk) if(cen) begin
    phinc_low_III <= phinc_rom_low[keycode_II[9:0]];
    phinc_hi_III <= keycode_II[9:0]>=10'd633;
end
assign phinc_III = {phinc_hi_III,~phinc_hi_III,phinc_low_III};

always @(*) begin : calcpow2
    case( pow2ind_IV )
        3'd0: pow2 = 5'd16;
        3'd1: pow2 = 5'd17;
        3'd2: pow2 = 5'd19;
        3'd3: pow2 = 5'd20;
        3'd4: pow2 = 5'd22;
        3'd5: pow2 = 5'd24;
        3'd6: pow2 = 5'd26;
        3'd7: pow2 = 5'd29;
    endcase
end

reg [5:0] dt1_limit, dt1_unlimited;
reg [4:0] dt1_limited_IV;

always @(*) begin : dt1_limit_mux
    case( dt1_IV[1:0] )
        default: dt1_limit = 6'd8;
        2'd1: dt1_limit    = 6'd8;
        2'd2: dt1_limit    = 6'd16;
        2'd3: dt1_limit    = 6'd22;
    endcase
    case( dt1_kf_IV )
        3'd0:   dt1_unlimited = { 5'd0, pow2[4]   }; // <2
        3'd1:   dt1_unlimited = { 4'd0, pow2[4:3] }; // <4
        3'd2:   dt1_unlimited = { 3'd0, pow2[4:2] }; // <8
        3'd3:   dt1_unlimited = { 2'd0, pow2[4:1] };
        3'd4:   dt1_unlimited = { 1'd0, pow2[4:0] };
        3'd5:   dt1_unlimited = { pow2[4:0], 1'd0 };
        default:dt1_unlimited = 6'd0;
    endcase
    dt1_limited_IV = dt1_unlimited > dt1_limit ?
                            dt1_limit[4:0] : dt1_unlimited[4:0];
end

reg signed [8:0] mod_I;

always @(*) begin
    case( pms_I ) // comprobar en silicio
        3'd0: mod_I = 9'd0;
        3'd1: mod_I = { 7'd0, pm[6:5] };
        3'd2: mod_I = { 6'd0, pm[6:4] };
        3'd3: mod_I = { 5'd0, pm[6:3] };
        3'd4: mod_I = { 4'd0, pm[6:2] };
        3'd5: mod_I = { 3'd0, pm[6:1] };
        3'd6: mod_I = { 1'd0, pm[6:0], 1'b0 };
        3'd7: mod_I = {       pm[6:0], 2'b0 };
    endcase
end


reg [3:0]   octave_III;

wire [12:0] keycode_I;

jt51_pm u_pm(
    // Channel frequency
    .kc_I   ( kc_I      ),
    .kf_I   ( kf_I      ),
    .add    ( ~pm[7]    ),
    .mod_I  ( mod_I     ),
    .kcex   ( keycode_I )
);

// limit value at which we add +64 to the keycode
// I assume this is to avoid the note==3 violation somehow
parameter dt2_lim2 = 8'd11 + 8'd64;
parameter dt2_lim3 = 8'd31 + 8'd64;

    // I: select the small detune constant before the common wide adder.
reg [9:0] dt2_offset;
always @(*) begin
    case(dt2_I)
        2'd0: dt2_offset = keycode_I[7:6]==2'd3 ? 10'd64 : 10'd0;
        2'd1: dt2_offset = keycode_I[7:6]==2'd3 ? 10'd576 : 10'd512;
        2'd2: dt2_offset = keycode_I[7:0]>dt2_lim2 ? 10'd692 : 10'd628;
        2'd3: dt2_offset = keycode_I[7:0]>dt2_lim3 ? 10'd864 : 10'd800;
        default: dt2_offset = 10'd0;
    endcase
end
always @(posedge clk) if(cen)
    keycode_II <= {1'b0,keycode_I} + {4'b0,dt2_offset};

reg [3:0] dt1_kf_offset;
always @(*) begin
    case(dt1_II[1:0])
        2'd1: dt1_kf_offset = 4'hf;
        2'd2: dt1_kf_offset = 4'd1;
        2'd3: dt1_kf_offset = 4'd2;
        default: dt1_kf_offset = 4'd0;
    endcase
end
wire [3:0] dt1_kf_upper = keycode_II[13:10]+dt1_kf_offset;

    // II
always @(posedge clk) if(cen) begin
    octave_III  <= keycode_II[13:10];
    keycode_III <=  keycode_II[12:8];
        // Using bits 13:9 fixes Double Dragon issue #14
        // but notes get too long in Jackal
    // DT1 adjustments are multiples of four: low two bits pass through.
    dt1_kf_III <= {dt1_kf_upper, keycode_II[9:8]};
    dt1_III   <= dt1_II;
end

    // III
always @(posedge clk) if(cen) begin
    case( octave_III )
        4'd0:   phase_base_IV   <=  { 8'd0, phinc_III[11:2] };
        4'd1:   phase_base_IV   <=  { 7'd0, phinc_III[11:1] };
        4'd2:   phase_base_IV   <=  { 6'd0, phinc_III[11:0] };
        4'd3:   phase_base_IV   <=  { 5'd0, phinc_III[11:0], 1'b0 };
        4'd4:   phase_base_IV   <=  { 4'd0, phinc_III[11:0], 2'b0 };
        4'd5:   phase_base_IV   <=  { 3'd0, phinc_III[11:0], 3'b0 };
        4'd6:   phase_base_IV   <=  { 2'd0, phinc_III[11:0], 4'b0 };
        4'd7:   phase_base_IV   <=  { 1'd0, phinc_III[11:0], 5'b0 };
        4'd8:   phase_base_IV   <=  {       phinc_III[11:0], 6'b0 };
        default:phase_base_IV   <=  18'd0;
    endcase
    pow2ind_IV  <= dt1_kf_III[2:0];
    dt1_IV      <= dt1_III;
    dt1_kf_IV   <= dt1_kf_III[5:3];
end

    // IV LIMIT_BASE
always @(posedge clk) if(cen) begin
    if( phase_base_IV > 18'd82976 )
        phase_base_V <= 18'd82976;
    else
        phase_base_V <= phase_base_IV;
    dt1_offset_V <= dt1_limited_IV;
    dt1_V <= dt1_IV;
end

    // V APPLY_DT1: signed narrow correction and one shared wide adder.
wire [5:0] dt1_delta_V = dt1_V[1:0]==2'd0 ? 6'd0 :
    (dt1_V[2] ? -{1'b0,dt1_offset_V} : {1'b0,dt1_offset_V});
always @(posedge clk) if(cen)
    phase_base_VI <= {2'b0,phase_base_V} + {{14{dt1_delta_V[5]}},dt1_delta_V};

    // VI APPLY_MUL
always @(posedge clk) if(cen) begin
    if( mul_VI==4'd0 )
        phase_step_VII  <= { 1'b0, phase_base_VI[19:1] };
    else
        phase_step_VII  <= phase_base_VI * mul_VI;
end

// VII have same number of stages as jt51_envelope
always @(posedge clk, posedge rst) begin
    if( rst )
        ph_VIII <= 20'd0;
    else if(cen) begin
        ph_VIII <= pg_rst_VII ? 20'd0 : ph_VII + phase_step_VII;
        `ifdef DISPLAY_STEP
            $display( "%d", phase_step_VII );
        `endif
    end
end

// VIII
(* preserve, altera_attribute = "-name AUTO_SHIFT_REGISTER_RECOGNITION OFF" *) reg [19:0] ph_IX;
always @(posedge clk, posedge rst) begin
    if( rst )
        ph_IX <= 20'd0;
    else if(cen) begin
        ph_IX <= ph_VIII[19:0];
    end
end

// IX
(* preserve, altera_attribute = "-name AUTO_SHIFT_REGISTER_RECOGNITION OFF" *) reg [19:0] ph_X;
assign pg_phase_X = ph_X[19:10];
always @(posedge clk, posedge rst) begin
    if( rst ) begin
        ph_X  <= 20'd0;
    end else if(cen) begin
        ph_X  <= ph_IX;
    end
end

// Q204: hold-path isolation for the M10K phase shift input. The falling
// edge captures the same ph_X sampled by the next rising shift edge.
// Mirror the source asynchronous reset; do not gate the shadow by cen.
reg [19:0] ph_X_mem;
always @(negedge clk or posedge rst) begin
    if (rst) ph_X_mem <= 20'd0;
    else ph_X_mem <= ph_X;
end

jt51_sh #( .width(20), .stages(32-3) ) u_phsh(
    .rst    ( rst       ),
    .clk    ( clk       ),
    .cen    ( cen       ),
    .din    ( ph_X_mem  ),
    .drop   ( ph_VII    ),
    .auto_ss_in ( auto_ss_in  ),
    .auto_ss_out( auto_ss_out ),
    .auto_ss_wr ( auto_ss_wr  )
);

jt51_sh #( .width(1), .stages(4) ) u_pgrstsh(
    .rst    ( rst       ),
    .clk    ( clk       ),
    .cen    ( cen       ),
    .din    ( pg_rst_III),
    .drop   ( pg_rst_VII)
);

`ifdef JT51_DEBUG
`ifdef SIMULATION
/* verilator lint_off PINMISSING */

wire [4:0] cnt;

sep32_cnt u_sep32_cnt (.clk(clk), .cen(cen), .zero(zero), .cnt(cnt));

sep32 #(.width(10),.stg(10)) sep_ph(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( pg_phase_X    ),
    .cnt    ( cnt           )
);

sep32 #(.width(20),.stg(7)) sep_phstep(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( phase_step_VII),
    .cnt    ( cnt           )
);

sep32 #(.width(13),.stg(1)) sep_kc1(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( keycode_I     ),
    .cnt    ( cnt           )
);

sep32 #(.width(14),.stg(2)) sep_kc2(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( keycode_II    ),
    .cnt    ( cnt           )
);

sep32 #(.width(3),.stg(1)) sep_pms(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( pms_I         ),
    .cnt    ( cnt           )
);

sep32 #(.width(18),.stg(4)) sep_base4(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( phase_base_IV ),
    .cnt    ( cnt           )
);

sep32 #(.width(18),.stg(5)) sep_base5(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( phase_base_V  ),
    .cnt    ( cnt           )
);

/* verilator lint_on PINMISSING */
`endif
`endif

endmodule

