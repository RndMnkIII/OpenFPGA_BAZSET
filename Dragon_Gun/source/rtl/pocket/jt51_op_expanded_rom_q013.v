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


//  Pipeline operator

module jt51_op(
    `ifdef TEST_SUPPORT
    input               test_eg,
    input               test_op0,
    `endif
    input               rst,
    input               clk,
    input               cen,            // P1
    input       [9:0]   pg_phase_X,
    input       [2:0]   con_I,
    input       [2:0]   fb_II,
    // volume
    input       [9:0]   eg_atten_XI,
    // modulation
    input               use_prevprev1,
    input               use_internal_x,
    input               use_internal_y,    
    input               use_prev2,
    input               use_prev1,
    input               test_214,
    
    input               m1_enters,
    input               c1_enters,
    `ifdef SIMULATION
    input               zero,
    `endif
    // output data
    output signed   [13:0]  op_XVII
);

/*  enters  exits
    m1      c1
    m2      S4
    c1      m1
    S4      m2
*/

wire signed [13:0] prev1, prevprev1, prev2;

jt51_sh #( .width(14), .stages(8)) prev1_buffer(
    .rst    ( rst   ),
    .clk    ( clk   ),
    .cen    ( cen   ),
    .din    ( c1_enters ? op_XVII : prev1 ),
    .drop   ( prev1 )
);

jt51_sh #( .width(14), .stages(8)) prevprev1_buffer(
    .rst    ( rst   ),
    .clk    ( clk   ),
    .cen    ( cen   ),
    .din    ( c1_enters ? prev1 : prevprev1 ),
    .drop   ( prevprev1 )
);

jt51_sh #( .width(14), .stages(8)) prev2_buffer(
    .rst    ( rst   ),
    .clk    ( clk   ),
    .cen    ( cen   ),
    .din    ( m1_enters ? op_XVII : prev2 ),
    .drop   ( prev2 )
);

// REGISTER/CYCLE 1
// Creation of phase modulation (FM) feedback signal, before shifting
reg [13:0]  x,  y;
reg [14:0]  xs, ys, pm_preshift_II;
reg         m1_II;

always @(*) begin
    x  = ( {14{use_prevprev1}}  & prevprev1 ) |
          ( {14{use_internal_x}} & op_XVII ) |
          ( {14{use_prev2}}      & prev2 );
    y  = ( {14{use_prev1}}      & prev1 ) |
          ( {14{use_internal_y}} & op_XVII );
    xs = { x[13], x }; // sign-extend
    ys = { y[13], y }; // sign-extend
end

always @(posedge clk) if(cen) begin
    pm_preshift_II <= xs + ys; // carry is discarded
    m1_II <= m1_enters;
end

/* REGISTER/CYCLE 2-7 (also YM2612 extra cycles 1-6)
   Shifting of FM feedback signal, adding phase from PG to FM phase
   In YM2203, phasemod_II is not registered at all, it is latched on the first edge 
   in add_pg_phase and the second edge is the output of add_pg_phase. In the YM2612, there
   are 6 cycles worth of registers between the generated (non-registered) phasemod_II signal
   and the input to add_pg_phase.     */

reg  [9:0]  phasemod_II;
wire [9:0]  phasemod_X;

always @(*) begin
    // Shift FM feedback signal
    if (!m1_II ) // Not m1
        phasemod_II = pm_preshift_II[10:1]; // Bit 0 of pm_preshift_II is never used
    else // m1
        case( fb_II )
            3'd0: phasemod_II = 10'd0;      
            3'd1: phasemod_II = { {4{pm_preshift_II[14]}}, pm_preshift_II[14:9] };
            3'd2: phasemod_II = { {3{pm_preshift_II[14]}}, pm_preshift_II[14:8] };
            3'd3: phasemod_II = { {2{pm_preshift_II[14]}}, pm_preshift_II[14:7] };
            3'd4: phasemod_II = {    pm_preshift_II[14],   pm_preshift_II[14:6] };
            3'd5: phasemod_II = pm_preshift_II[14:5];
            3'd6: phasemod_II = pm_preshift_II[13:4];
            3'd7: phasemod_II = pm_preshift_II[12:3];
            default: phasemod_II = 10'dx;
        endcase
end

// REGISTER/CYCLE 2-9
jt51_sh #( .width(10), .stages(8)) phasemod_sh(
    .rst    ( rst           ),
    .clk    ( clk           ),
    .cen    ( cen           ),
    .din    ( phasemod_II   ),
    .drop   ( phasemod_X    )
);


// REGISTER/CYCLE 10
reg [ 9:0]  phase;
// Sets the maximum number of fanouts for a register or combinational
// cell.  The Quartus II software will replicate the cell and split
// the fanouts among the duplicates until the fanout of each cell
// is below the maximum.

reg [ 7:0]  aux_X;
reg signbit_X;

always @(*) begin
    phase   = phasemod_X + pg_phase_X;
    aux_X   = phase[7:0] ^ {8{~phase[8]}};
    signbit_X = phase[9];
end

// Q013 expanded exact synchronous table from original JT51 compressed ROM.
// Q119: shared 512 x 12 true-dual-port ROM, low half logsin and high half exponent.
wire [11:0] logsin;
wire [9:0] mantissa_XII;


reg [10:0] subtresult;
reg [11:0] atten_internal_XI;
always @(*) begin
    // Invert-subtract logsin value from EG attenuation value, with inverted carry
    // In the actual chip, the output of the above logsin sum is already inverted.
    // The two LSBs go through inverters (so they're non-inverted); the eg_atten_XI signal goes through inverters.
    // The adder is normal except the carry-in is 1. It's a 10-bit adder.
    // The outputs are inverted outputs, including the carry bit.
    //subtresult = not (('0' & not eg_atten_XI) - ('1' & logsin([11:2])));
    // After a little pencil-and-paper, turns out this is equivalent to a regular adder!
    subtresult = eg_atten_XI + logsin[11:2];
    // Place all but carry bit into result; also two LSBs of logsin
    // If addition overflowed, make it the largest value (saturate)
    atten_internal_XI = { subtresult[9:0], logsin[1:0] } | {12{subtresult[10]}};
end


// Register cycle 12
// Exponential table
// Q013 expanded exact synchronous table from original JT51 compressed ROM.
dg_jt51_dual_tables_q119 packed_tables(
 .clk(clk),.cen(cen),.phase_addr(aux_X),.exp_addr(atten_internal_XI[7:0]),
 .logsin(logsin),.mantissa(mantissa_XII));


reg [11:0] totalatten_XII;
always @(posedge clk) if(cen) totalatten_XII <= atten_internal_XI;

reg [9:0]   mantissa_XIII;
reg [3:0]   exponent_XIII;

always @(posedge clk) if(cen) begin
    //RESULT
    mantissa_XIII <= mantissa_XII; //carry-out discarded
    exponent_XIII <= totalatten_XII[11:8];
end

// REGISTER/CYCLE 13
// Introduce test bit as MSB, 2's complement & Carry-out discarded
reg [12:0]  shifter, shifter_2, shifter_3;

always @(*) begin    
    // Floating-point to integer, and incorporating sign bit
    // Two-stage shifting of mantissa_XIII by exponent_XIII
    shifter = { 3'b001, mantissa_XIII };
    case( ~exponent_XIII[1:0] )
        2'b00: shifter_2 = { 1'b0, shifter[12:1] }; // LSB discarded
        2'b01: shifter_2 = shifter;
        2'b10: shifter_2 = { shifter[11:0], 1'b0 };
        2'b11: shifter_2 = { shifter[10:0], 2'b0 };
    endcase
    case( ~exponent_XIII[3:2] )
        2'b00: shifter_3 = {12'b0, shifter_2[12]   };
        2'b01: shifter_3 = { 8'b0, shifter_2[12:8] };
        2'b10: shifter_3 = { 4'b0, shifter_2[12:4] };
        2'b11: shifter_3 = shifter_2;
    endcase
end

reg signed [13:0] op_XIII;
wire signbit_XIII;

always @(*) begin
    op_XIII = ({ test_214, shifter_3 } ^ {14{signbit_XIII}}) + {13'd0, signbit_XIII};               
end

jt51_sh_logic_q106 #( .width(14), .stages(4)) out_padding(
    .rst    ( rst       ),
    .clk    ( clk       ),
    .cen    ( cen       ),
    .din    ( op_XIII   ), // note op_XIII was not latched, is a comb output
    .drop   ( op_XVII   )
);

jt51_sh #( .width(1), .stages(3)) shsignbit(
    .rst    ( rst       ),
    .clk    ( clk       ),
    .cen    ( cen       ),
    .din    ( signbit_X ),
    .drop   ( signbit_XIII  )
);

/////////////////// Debug
`ifdef JT51_DEBUG
`ifdef SIMULATION
/* verilator lint_off PINMISSING */
wire [4:0] cnt;

sep32_cnt u_sep32_cnt (.clk(clk), .cen(cen), .zero(zero), .cnt(cnt));

sep32 #(.width(14),.stg(17)) sep_op(
    .clk    ( clk           ),
    .cen    ( cen           ),
    .mixed  ( op_XVII       ),
    .cnt    ( cnt           )
    );
/* verilator lint_on PINMISSING */
`endif
`endif

endmodule

// Q119: explicit one M10K geometry; separate read addresses keep both
// lookups available in the original cycle with common clock enable.
module dg_jt51_dual_tables_q119(input clk,cen,input [7:0] phase_addr,exp_addr,
 output [11:0] logsin, output [9:0] mantissa);
`ifdef SIMULATION
 `ifndef Q119_VENDOR_ROM
  `define DG_Q119_BEHAVIORAL
 `endif
`endif
`ifdef DG_Q119_BEHAVIORAL
 reg [11:0] tables [0:511];
 initial begin
    tables[0] = 12'd0;
    tables[1] = 12'd0;
    tables[2] = 12'd0;
    tables[3] = 12'd0;
    tables[4] = 12'd0;
    tables[5] = 12'd0;
    tables[6] = 12'd0;
    tables[7] = 12'd0;
    tables[8] = 12'd1;
    tables[9] = 12'd1;
    tables[10] = 12'd1;
    tables[11] = 12'd1;
    tables[12] = 12'd1;
    tables[13] = 12'd1;
    tables[14] = 12'd1;
    tables[15] = 12'd2;
    tables[16] = 12'd2;
    tables[17] = 12'd2;
    tables[18] = 12'd2;
    tables[19] = 12'd3;
    tables[20] = 12'd3;
    tables[21] = 12'd3;
    tables[22] = 12'd4;
    tables[23] = 12'd4;
    tables[24] = 12'd4;
    tables[25] = 12'd5;
    tables[26] = 12'd5;
    tables[27] = 12'd5;
    tables[28] = 12'd6;
    tables[29] = 12'd6;
    tables[30] = 12'd7;
    tables[31] = 12'd7;
    tables[32] = 12'd7;
    tables[33] = 12'd8;
    tables[34] = 12'd8;
    tables[35] = 12'd9;
    tables[36] = 12'd9;
    tables[37] = 12'd10;
    tables[38] = 12'd10;
    tables[39] = 12'd11;
    tables[40] = 12'd12;
    tables[41] = 12'd12;
    tables[42] = 12'd13;
    tables[43] = 12'd13;
    tables[44] = 12'd14;
    tables[45] = 12'd15;
    tables[46] = 12'd15;
    tables[47] = 12'd16;
    tables[48] = 12'd17;
    tables[49] = 12'd17;
    tables[50] = 12'd18;
    tables[51] = 12'd19;
    tables[52] = 12'd20;
    tables[53] = 12'd20;
    tables[54] = 12'd21;
    tables[55] = 12'd22;
    tables[56] = 12'd23;
    tables[57] = 12'd23;
    tables[58] = 12'd24;
    tables[59] = 12'd25;
    tables[60] = 12'd26;
    tables[61] = 12'd27;
    tables[62] = 12'd28;
    tables[63] = 12'd29;
    tables[64] = 12'd30;
    tables[65] = 12'd31;
    tables[66] = 12'd32;
    tables[67] = 12'd33;
    tables[68] = 12'd34;
    tables[69] = 12'd35;
    tables[70] = 12'd36;
    tables[71] = 12'd37;
    tables[72] = 12'd38;
    tables[73] = 12'd39;
    tables[74] = 12'd40;
    tables[75] = 12'd41;
    tables[76] = 12'd42;
    tables[77] = 12'd43;
    tables[78] = 12'd45;
    tables[79] = 12'd46;
    tables[80] = 12'd47;
    tables[81] = 12'd48;
    tables[82] = 12'd49;
    tables[83] = 12'd51;
    tables[84] = 12'd52;
    tables[85] = 12'd53;
    tables[86] = 12'd55;
    tables[87] = 12'd56;
    tables[88] = 12'd57;
    tables[89] = 12'd59;
    tables[90] = 12'd60;
    tables[91] = 12'd62;
    tables[92] = 12'd63;
    tables[93] = 12'd64;
    tables[94] = 12'd66;
    tables[95] = 12'd67;
    tables[96] = 12'd69;
    tables[97] = 12'd70;
    tables[98] = 12'd72;
    tables[99] = 12'd74;
    tables[100] = 12'd75;
    tables[101] = 12'd77;
    tables[102] = 12'd78;
    tables[103] = 12'd80;
    tables[104] = 12'd82;
    tables[105] = 12'd83;
    tables[106] = 12'd85;
    tables[107] = 12'd87;
    tables[108] = 12'd89;
    tables[109] = 12'd91;
    tables[110] = 12'd92;
    tables[111] = 12'd94;
    tables[112] = 12'd96;
    tables[113] = 12'd98;
    tables[114] = 12'd100;
    tables[115] = 12'd102;
    tables[116] = 12'd104;
    tables[117] = 12'd106;
    tables[118] = 12'd108;
    tables[119] = 12'd110;
    tables[120] = 12'd112;
    tables[121] = 12'd114;
    tables[122] = 12'd116;
    tables[123] = 12'd118;
    tables[124] = 12'd120;
    tables[125] = 12'd122;
    tables[126] = 12'd125;
    tables[127] = 12'd127;
    tables[128] = 12'd129;
    tables[129] = 12'd131;
    tables[130] = 12'd134;
    tables[131] = 12'd136;
    tables[132] = 12'd138;
    tables[133] = 12'd141;
    tables[134] = 12'd143;
    tables[135] = 12'd146;
    tables[136] = 12'd148;
    tables[137] = 12'd151;
    tables[138] = 12'd153;
    tables[139] = 12'd156;
    tables[140] = 12'd159;
    tables[141] = 12'd161;
    tables[142] = 12'd164;
    tables[143] = 12'd167;
    tables[144] = 12'd169;
    tables[145] = 12'd172;
    tables[146] = 12'd175;
    tables[147] = 12'd178;
    tables[148] = 12'd181;
    tables[149] = 12'd184;
    tables[150] = 12'd187;
    tables[151] = 12'd190;
    tables[152] = 12'd193;
    tables[153] = 12'd196;
    tables[154] = 12'd199;
    tables[155] = 12'd202;
    tables[156] = 12'd205;
    tables[157] = 12'd209;
    tables[158] = 12'd212;
    tables[159] = 12'd215;
    tables[160] = 12'd219;
    tables[161] = 12'd222;
    tables[162] = 12'd226;
    tables[163] = 12'd229;
    tables[164] = 12'd233;
    tables[165] = 12'd236;
    tables[166] = 12'd240;
    tables[167] = 12'd244;
    tables[168] = 12'd248;
    tables[169] = 12'd251;
    tables[170] = 12'd255;
    tables[171] = 12'd259;
    tables[172] = 12'd263;
    tables[173] = 12'd267;
    tables[174] = 12'd271;
    tables[175] = 12'd276;
    tables[176] = 12'd280;
    tables[177] = 12'd284;
    tables[178] = 12'd289;
    tables[179] = 12'd293;
    tables[180] = 12'd297;
    tables[181] = 12'd302;
    tables[182] = 12'd307;
    tables[183] = 12'd311;
    tables[184] = 12'd316;
    tables[185] = 12'd321;
    tables[186] = 12'd326;
    tables[187] = 12'd331;
    tables[188] = 12'd336;
    tables[189] = 12'd341;
    tables[190] = 12'd347;
    tables[191] = 12'd352;
    tables[192] = 12'd358;
    tables[193] = 12'd363;
    tables[194] = 12'd369;
    tables[195] = 12'd375;
    tables[196] = 12'd380;
    tables[197] = 12'd386;
    tables[198] = 12'd392;
    tables[199] = 12'd399;
    tables[200] = 12'd405;
    tables[201] = 12'd411;
    tables[202] = 12'd418;
    tables[203] = 12'd425;
    tables[204] = 12'd432;
    tables[205] = 12'd439;
    tables[206] = 12'd446;
    tables[207] = 12'd453;
    tables[208] = 12'd461;
    tables[209] = 12'd468;
    tables[210] = 12'd476;
    tables[211] = 12'd484;
    tables[212] = 12'd492;
    tables[213] = 12'd501;
    tables[214] = 12'd509;
    tables[215] = 12'd518;
    tables[216] = 12'd527;
    tables[217] = 12'd536;
    tables[218] = 12'd546;
    tables[219] = 12'd556;
    tables[220] = 12'd566;
    tables[221] = 12'd576;
    tables[222] = 12'd587;
    tables[223] = 12'd598;
    tables[224] = 12'd609;
    tables[225] = 12'd621;
    tables[226] = 12'd633;
    tables[227] = 12'd646;
    tables[228] = 12'd659;
    tables[229] = 12'd672;
    tables[230] = 12'd687;
    tables[231] = 12'd701;
    tables[232] = 12'd717;
    tables[233] = 12'd732;
    tables[234] = 12'd749;
    tables[235] = 12'd767;
    tables[236] = 12'd785;
    tables[237] = 12'd804;
    tables[238] = 12'd825;
    tables[239] = 12'd846;
    tables[240] = 12'd869;
    tables[241] = 12'd894;
    tables[242] = 12'd920;
    tables[243] = 12'd949;
    tables[244] = 12'd979;
    tables[245] = 12'd1013;
    tables[246] = 12'd1050;
    tables[247] = 12'd1091;
    tables[248] = 12'd1137;
    tables[249] = 12'd1190;
    tables[250] = 12'd1252;
    tables[251] = 12'd1326;
    tables[252] = 12'd1419;
    tables[253] = 12'd1543;
    tables[254] = 12'd1731;
    tables[255] = 12'd2137;
    tables[256] = 12'd1018;
    tables[257] = 12'd1013;
    tables[258] = 12'd1007;
    tables[259] = 12'd1002;
    tables[260] = 12'd996;
    tables[261] = 12'd991;
    tables[262] = 12'd986;
    tables[263] = 12'd980;
    tables[264] = 12'd975;
    tables[265] = 12'd969;
    tables[266] = 12'd964;
    tables[267] = 12'd959;
    tables[268] = 12'd953;
    tables[269] = 12'd948;
    tables[270] = 12'd942;
    tables[271] = 12'd937;
    tables[272] = 12'd932;
    tables[273] = 12'd927;
    tables[274] = 12'd921;
    tables[275] = 12'd916;
    tables[276] = 12'd911;
    tables[277] = 12'd906;
    tables[278] = 12'd900;
    tables[279] = 12'd895;
    tables[280] = 12'd890;
    tables[281] = 12'd885;
    tables[282] = 12'd880;
    tables[283] = 12'd874;
    tables[284] = 12'd869;
    tables[285] = 12'd864;
    tables[286] = 12'd859;
    tables[287] = 12'd854;
    tables[288] = 12'd849;
    tables[289] = 12'd844;
    tables[290] = 12'd839;
    tables[291] = 12'd834;
    tables[292] = 12'd829;
    tables[293] = 12'd824;
    tables[294] = 12'd819;
    tables[295] = 12'd814;
    tables[296] = 12'd809;
    tables[297] = 12'd804;
    tables[298] = 12'd799;
    tables[299] = 12'd794;
    tables[300] = 12'd789;
    tables[301] = 12'd784;
    tables[302] = 12'd779;
    tables[303] = 12'd774;
    tables[304] = 12'd770;
    tables[305] = 12'd765;
    tables[306] = 12'd760;
    tables[307] = 12'd755;
    tables[308] = 12'd750;
    tables[309] = 12'd745;
    tables[310] = 12'd741;
    tables[311] = 12'd736;
    tables[312] = 12'd731;
    tables[313] = 12'd726;
    tables[314] = 12'd722;
    tables[315] = 12'd717;
    tables[316] = 12'd712;
    tables[317] = 12'd708;
    tables[318] = 12'd703;
    tables[319] = 12'd698;
    tables[320] = 12'd693;
    tables[321] = 12'd689;
    tables[322] = 12'd684;
    tables[323] = 12'd680;
    tables[324] = 12'd675;
    tables[325] = 12'd670;
    tables[326] = 12'd666;
    tables[327] = 12'd661;
    tables[328] = 12'd657;
    tables[329] = 12'd652;
    tables[330] = 12'd648;
    tables[331] = 12'd643;
    tables[332] = 12'd639;
    tables[333] = 12'd634;
    tables[334] = 12'd630;
    tables[335] = 12'd625;
    tables[336] = 12'd621;
    tables[337] = 12'd616;
    tables[338] = 12'd612;
    tables[339] = 12'd607;
    tables[340] = 12'd603;
    tables[341] = 12'd599;
    tables[342] = 12'd594;
    tables[343] = 12'd590;
    tables[344] = 12'd585;
    tables[345] = 12'd581;
    tables[346] = 12'd577;
    tables[347] = 12'd572;
    tables[348] = 12'd568;
    tables[349] = 12'd564;
    tables[350] = 12'd560;
    tables[351] = 12'd555;
    tables[352] = 12'd551;
    tables[353] = 12'd547;
    tables[354] = 12'd542;
    tables[355] = 12'd538;
    tables[356] = 12'd534;
    tables[357] = 12'd530;
    tables[358] = 12'd526;
    tables[359] = 12'd521;
    tables[360] = 12'd517;
    tables[361] = 12'd513;
    tables[362] = 12'd509;
    tables[363] = 12'd505;
    tables[364] = 12'd501;
    tables[365] = 12'd496;
    tables[366] = 12'd492;
    tables[367] = 12'd488;
    tables[368] = 12'd484;
    tables[369] = 12'd480;
    tables[370] = 12'd476;
    tables[371] = 12'd472;
    tables[372] = 12'd468;
    tables[373] = 12'd464;
    tables[374] = 12'd460;
    tables[375] = 12'd456;
    tables[376] = 12'd452;
    tables[377] = 12'd448;
    tables[378] = 12'd444;
    tables[379] = 12'd440;
    tables[380] = 12'd436;
    tables[381] = 12'd432;
    tables[382] = 12'd428;
    tables[383] = 12'd424;
    tables[384] = 12'd420;
    tables[385] = 12'd416;
    tables[386] = 12'd412;
    tables[387] = 12'd409;
    tables[388] = 12'd405;
    tables[389] = 12'd401;
    tables[390] = 12'd397;
    tables[391] = 12'd393;
    tables[392] = 12'd389;
    tables[393] = 12'd385;
    tables[394] = 12'd382;
    tables[395] = 12'd378;
    tables[396] = 12'd374;
    tables[397] = 12'd370;
    tables[398] = 12'd367;
    tables[399] = 12'd363;
    tables[400] = 12'd359;
    tables[401] = 12'd355;
    tables[402] = 12'd352;
    tables[403] = 12'd348;
    tables[404] = 12'd344;
    tables[405] = 12'd340;
    tables[406] = 12'd337;
    tables[407] = 12'd333;
    tables[408] = 12'd329;
    tables[409] = 12'd326;
    tables[410] = 12'd322;
    tables[411] = 12'd318;
    tables[412] = 12'd315;
    tables[413] = 12'd311;
    tables[414] = 12'd308;
    tables[415] = 12'd304;
    tables[416] = 12'd300;
    tables[417] = 12'd297;
    tables[418] = 12'd293;
    tables[419] = 12'd290;
    tables[420] = 12'd286;
    tables[421] = 12'd283;
    tables[422] = 12'd279;
    tables[423] = 12'd276;
    tables[424] = 12'd272;
    tables[425] = 12'd268;
    tables[426] = 12'd265;
    tables[427] = 12'd262;
    tables[428] = 12'd258;
    tables[429] = 12'd255;
    tables[430] = 12'd251;
    tables[431] = 12'd248;
    tables[432] = 12'd244;
    tables[433] = 12'd241;
    tables[434] = 12'd237;
    tables[435] = 12'd234;
    tables[436] = 12'd231;
    tables[437] = 12'd227;
    tables[438] = 12'd224;
    tables[439] = 12'd220;
    tables[440] = 12'd217;
    tables[441] = 12'd214;
    tables[442] = 12'd210;
    tables[443] = 12'd207;
    tables[444] = 12'd204;
    tables[445] = 12'd200;
    tables[446] = 12'd197;
    tables[447] = 12'd194;
    tables[448] = 12'd190;
    tables[449] = 12'd187;
    tables[450] = 12'd184;
    tables[451] = 12'd181;
    tables[452] = 12'd177;
    tables[453] = 12'd174;
    tables[454] = 12'd171;
    tables[455] = 12'd168;
    tables[456] = 12'd164;
    tables[457] = 12'd161;
    tables[458] = 12'd158;
    tables[459] = 12'd155;
    tables[460] = 12'd152;
    tables[461] = 12'd148;
    tables[462] = 12'd145;
    tables[463] = 12'd142;
    tables[464] = 12'd139;
    tables[465] = 12'd136;
    tables[466] = 12'd133;
    tables[467] = 12'd130;
    tables[468] = 12'd126;
    tables[469] = 12'd123;
    tables[470] = 12'd120;
    tables[471] = 12'd117;
    tables[472] = 12'd114;
    tables[473] = 12'd111;
    tables[474] = 12'd108;
    tables[475] = 12'd105;
    tables[476] = 12'd102;
    tables[477] = 12'd99;
    tables[478] = 12'd96;
    tables[479] = 12'd93;
    tables[480] = 12'd90;
    tables[481] = 12'd87;
    tables[482] = 12'd84;
    tables[483] = 12'd81;
    tables[484] = 12'd78;
    tables[485] = 12'd75;
    tables[486] = 12'd72;
    tables[487] = 12'd69;
    tables[488] = 12'd66;
    tables[489] = 12'd63;
    tables[490] = 12'd60;
    tables[491] = 12'd57;
    tables[492] = 12'd54;
    tables[493] = 12'd51;
    tables[494] = 12'd48;
    tables[495] = 12'd45;
    tables[496] = 12'd42;
    tables[497] = 12'd40;
    tables[498] = 12'd37;
    tables[499] = 12'd34;
    tables[500] = 12'd31;
    tables[501] = 12'd28;
    tables[502] = 12'd25;
    tables[503] = 12'd22;
    tables[504] = 12'd20;
    tables[505] = 12'd17;
    tables[506] = 12'd14;
    tables[507] = 12'd11;
    tables[508] = 12'd8;
    tables[509] = 12'd6;
    tables[510] = 12'd3;
    tables[511] = 12'd0;

 end
 reg [11:0] logsin_q;
 reg [9:0] mantissa_q;
 always @(posedge clk) if(cen) begin
  logsin_q <= tables[{1'b0,phase_addr}];
  mantissa_q <= tables[{1'b1,exp_addr}];
 end
 assign logsin=logsin_q;
 assign mantissa=mantissa_q;
 `undef DG_Q119_BEHAVIORAL
`else
 wire [11:0] exp_full;
 assign mantissa=exp_full[9:0];
 altsyncram #(
 .operation_mode("BIDIR_DUAL_PORT"),
 .width_a(12),.widthad_a(9),.numwords_a(512),
 .width_b(12),.widthad_b(9),.numwords_b(512),.width_byteena_a(1),.width_byteena_b(1),
 .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),
 .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
 .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),
 .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),
 .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),
 .read_during_write_mode_mixed_ports("DONT_CARE"),
 .intended_device_family("Cyclone V"),.ram_block_type("M10K"),
 .init_file("rtl/pocket/jt51_dual_tables_q119.mif"),.init_file_layout("PORT_A"),.power_up_uninitialized("FALSE")
 ) packed_rom(.clock0(clk),.clock1(clk),.clocken0(cen),.clocken1(cen),.clocken2(1'b1),.clocken3(1'b1),
 .address_a({1'b0,phase_addr}),.data_a(12'b0),.wren_a(1'b0),.rden_a(1'b1),.q_a(logsin),
 .address_b({1'b1,exp_addr}),.data_b(12'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(exp_full),
 .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());
`endif
endmodule
