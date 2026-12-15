module t80_reg_Brtl
  (input  clk,
   input  cen,
   input  weh,
   input  wel,
   input  [2:0] addra,
   input  [2:0] addrb,
   input  [2:0] addrc,
   input  [7:0] dih,
   input  [7:0] dil,
   output [7:0] doah,
   output [7:0] doal,
   output [7:0] dobh,
   output [7:0] dobl,
   output [7:0] doch,
   output [7:0] docl,
   output [127:0] dor,
   input  dirset,
   input  [127:0] dir);
  wire [63:0] regsh;
  wire [63:0] regsl;
  wire [7:0] n7493;
  wire [7:0] n7494;
  wire [7:0] n7495;
  wire [7:0] n7496;
  wire [7:0] n7497;
  wire [7:0] n7498;
  wire [7:0] n7499;
  wire [7:0] n7500;
  wire [7:0] n7501;
  wire [7:0] n7502;
  wire [7:0] n7503;
  wire [7:0] n7504;
  wire [7:0] n7505;
  wire [7:0] n7506;
  wire [7:0] n7507;
  wire [7:0] n7508;
  wire [2:0] n7511;
  wire [63:0] n7514;
  wire [2:0] n7517;
  wire [63:0] n7520;
  wire n7521;
  wire n7522;
  wire [63:0] n7523;
  wire [63:0] n7524;
  wire [63:0] n7525;
  wire [63:0] n7526;
  wire [2:0] n7532;
  wire [2:0] n7537;
  wire [2:0] n7542;
  wire [2:0] n7547;
  wire [2:0] n7552;
  wire [2:0] n7557;
  wire [7:0] n7560;
  wire [7:0] n7561;
  wire [15:0] n7562;
  wire [7:0] n7563;
  wire [23:0] n7564;
  wire [7:0] n7565;
  wire [31:0] n7566;
  wire [7:0] n7567;
  wire [39:0] n7568;
  wire [7:0] n7569;
  wire [47:0] n7570;
  wire [7:0] n7571;
  wire [55:0] n7572;
  wire [7:0] n7573;
  wire [63:0] n7574;
  wire [7:0] n7575;
  wire [71:0] n7576;
  wire [7:0] n7577;
  wire [79:0] n7578;
  wire [7:0] n7579;
  wire [87:0] n7580;
  wire [7:0] n7581;
  wire [95:0] n7582;
  wire [7:0] n7583;
  wire [103:0] n7584;
  wire [7:0] n7585;
  wire [111:0] n7586;
  wire [7:0] n7587;
  wire [119:0] n7588;
  wire [7:0] n7589;
  wire [127:0] n7590;
  reg [63:0] n7591;
  reg [63:0] n7592;
  wire n7593;
  wire n7594;
  wire n7595;
  wire n7596;
  wire n7597;
  wire n7598;
  wire n7599;
  wire n7600;
  wire n7601;
  wire n7602;
  wire n7603;
  wire n7604;
  wire n7605;
  wire n7606;
  wire n7607;
  wire n7608;
  wire n7609;
  wire n7610;
  wire [7:0] n7611;
  wire [7:0] n7612;
  wire [7:0] n7613;
  wire [7:0] n7614;
  wire [7:0] n7615;
  wire [7:0] n7616;
  wire [7:0] n7617;
  wire [7:0] n7618;
  wire [7:0] n7619;
  wire [7:0] n7620;
  wire [7:0] n7621;
  wire [7:0] n7622;
  wire [7:0] n7623;
  wire [7:0] n7624;
  wire [7:0] n7625;
  wire [7:0] n7626;
  wire [63:0] n7627;
  wire n7628;
  wire n7629;
  wire n7630;
  wire n7631;
  wire n7632;
  wire n7633;
  wire n7634;
  wire n7635;
  wire n7636;
  wire n7637;
  wire n7638;
  wire n7639;
  wire n7640;
  wire n7641;
  wire n7642;
  wire n7643;
  wire n7644;
  wire n7645;
  wire [7:0] n7646;
  wire [7:0] n7647;
  wire [7:0] n7648;
  wire [7:0] n7649;
  wire [7:0] n7650;
  wire [7:0] n7651;
  wire [7:0] n7652;
  wire [7:0] n7653;
  wire [7:0] n7654;
  wire [7:0] n7655;
  wire [7:0] n7656;
  wire [7:0] n7657;
  wire [7:0] n7658;
  wire [7:0] n7659;
  wire [7:0] n7660;
  wire [7:0] n7661;
  wire [63:0] n7662;
  wire [7:0] n7663;
  wire [7:0] n7664;
  wire [7:0] n7665;
  wire [7:0] n7666;
  wire [7:0] n7667;
  wire [7:0] n7668;
  assign doah = n7663; //(module output)
  assign doal = n7664; //(module output)
  assign dobh = n7665; //(module output)
  assign dobl = n7666; //(module output)
  assign doch = n7667; //(module output)
  assign docl = n7668; //(module output)
  assign dor = n7590; //(module output)
  /*# T80_Reg.vhd:101:16 */
  assign regsh = n7591; // (signal)
  /*# T80_Reg.vhd:102:16 */
  assign regsl = n7592; // (signal)
  /*# T80_Reg.vhd:110:48 */
  assign n7493 = dir[7:0]; // extract
  /*# T80_Reg.vhd:111:48 */
  assign n7494 = dir[15:8]; // extract
  /*# T80_Reg.vhd:113:48 */
  assign n7495 = dir[23:16]; // extract
  /*# T80_Reg.vhd:114:48 */
  assign n7496 = dir[31:24]; // extract
  /*# T80_Reg.vhd:116:48 */
  assign n7497 = dir[39:32]; // extract
  /*# T80_Reg.vhd:117:48 */
  assign n7498 = dir[47:40]; // extract
  /*# T80_Reg.vhd:119:48 */
  assign n7499 = dir[55:48]; // extract
  /*# T80_Reg.vhd:120:48 */
  assign n7500 = dir[63:56]; // extract
  /*# T80_Reg.vhd:122:48 */
  assign n7501 = dir[71:64]; // extract
  /*# T80_Reg.vhd:123:48 */
  assign n7502 = dir[79:72]; // extract
  /*# T80_Reg.vhd:125:48 */
  assign n7503 = dir[87:80]; // extract
  /*# T80_Reg.vhd:126:48 */
  assign n7504 = dir[95:88]; // extract
  /*# T80_Reg.vhd:128:48 */
  assign n7505 = dir[103:96]; // extract
  /*# T80_Reg.vhd:129:48 */
  assign n7506 = dir[111:104]; // extract
  /*# T80_Reg.vhd:131:48 */
  assign n7507 = dir[119:112]; // extract
  /*# T80_Reg.vhd:132:48 */
  assign n7508 = dir[127:120]; // extract
  /*# T80_Reg.vhd:135:47 */
  assign n7511 = 3'b111 - addra;
  /*# T80_Reg.vhd:133:25 */
  assign n7514 = n7521 ? n7627 : regsh;
  /*# T80_Reg.vhd:138:47 */
  assign n7517 = 3'b111 - addra;
  /*# T80_Reg.vhd:133:25 */
  assign n7520 = n7522 ? n7662 : regsl;
  /*# T80_Reg.vhd:133:25 */
  assign n7521 = weh & cen;
  /*# T80_Reg.vhd:133:25 */
  assign n7522 = wel & cen;
  /*# T80_Reg.vhd:109:25 */
  assign n7523 = {n7494, n7496, n7498, n7500, n7502, n7504, n7506, n7508};
  /*# T80_Reg.vhd:109:25 */
  assign n7524 = dirset ? n7523 : n7514;
  /*# T80_Reg.vhd:109:25 */
  assign n7525 = {n7493, n7495, n7497, n7499, n7501, n7503, n7505, n7507};
  /*# T80_Reg.vhd:109:25 */
  assign n7526 = dirset ? n7525 : n7520;
  /*# T80_Reg.vhd:144:23 */
  assign n7532 = 3'b111 - addra;
  /*# T80_Reg.vhd:145:23 */
  assign n7537 = 3'b111 - addra;
  /*# T80_Reg.vhd:146:23 */
  assign n7542 = 3'b111 - addrb;
  /*# T80_Reg.vhd:147:23 */
  assign n7547 = 3'b111 - addrb;
  /*# T80_Reg.vhd:148:23 */
  assign n7552 = 3'b111 - addrc;
  /*# T80_Reg.vhd:149:23 */
  assign n7557 = 3'b111 - addrc;
  /*# T80_Reg.vhd:150:22 */
  assign n7560 = regsh[7:0]; // extract
  /*# T80_Reg.vhd:150:33 */
  assign n7561 = regsl[7:0]; // extract
  /*# T80_Reg.vhd:150:26 */
  assign n7562 = {n7560, n7561};
  /*# T80_Reg.vhd:150:44 */
  assign n7563 = regsh[15:8]; // extract
  /*# T80_Reg.vhd:150:37 */
  assign n7564 = {n7562, n7563};
  /*# T80_Reg.vhd:150:55 */
  assign n7565 = regsl[15:8]; // extract
  /*# T80_Reg.vhd:150:48 */
  assign n7566 = {n7564, n7565};
  /*# T80_Reg.vhd:150:66 */
  assign n7567 = regsh[23:16]; // extract
  /*# T80_Reg.vhd:150:59 */
  assign n7568 = {n7566, n7567};
  /*# T80_Reg.vhd:150:77 */
  assign n7569 = regsl[23:16]; // extract
  /*# T80_Reg.vhd:150:70 */
  assign n7570 = {n7568, n7569};
  /*# T80_Reg.vhd:150:88 */
  assign n7571 = regsh[31:24]; // extract
  /*# T80_Reg.vhd:150:81 */
  assign n7572 = {n7570, n7571};
  /*# T80_Reg.vhd:150:99 */
  assign n7573 = regsl[31:24]; // extract
  /*# T80_Reg.vhd:150:92 */
  assign n7574 = {n7572, n7573};
  /*# T80_Reg.vhd:150:110 */
  assign n7575 = regsh[39:32]; // extract
  /*# T80_Reg.vhd:150:103 */
  assign n7576 = {n7574, n7575};
  /*# T80_Reg.vhd:150:121 */
  assign n7577 = regsl[39:32]; // extract
  /*# T80_Reg.vhd:150:114 */
  assign n7578 = {n7576, n7577};
  /*# T80_Reg.vhd:150:132 */
  assign n7579 = regsh[47:40]; // extract
  /*# T80_Reg.vhd:150:125 */
  assign n7580 = {n7578, n7579};
  /*# T80_Reg.vhd:150:143 */
  assign n7581 = regsl[47:40]; // extract
  /*# T80_Reg.vhd:150:136 */
  assign n7582 = {n7580, n7581};
  /*# T80_Reg.vhd:150:154 */
  assign n7583 = regsh[55:48]; // extract
  /*# T80_Reg.vhd:150:147 */
  assign n7584 = {n7582, n7583};
  /*# T80_Reg.vhd:150:165 */
  assign n7585 = regsl[55:48]; // extract
  /*# T80_Reg.vhd:150:158 */
  assign n7586 = {n7584, n7585};
  /*# T80_Reg.vhd:150:176 */
  assign n7587 = regsh[63:56]; // extract
  /*# T80_Reg.vhd:150:169 */
  assign n7588 = {n7586, n7587};
  /*# T80_Reg.vhd:150:187 */
  assign n7589 = regsl[63:56]; // extract
  /*# T80_Reg.vhd:150:180 */
  assign n7590 = {n7588, n7589};
  /*# T80_Reg.vhd:108:17 */
  always @(posedge clk)
    n7591 <= n7524;
  /*# T80_Reg.vhd:108:17 */
  always @(posedge clk)
    n7592 <= n7526;
  /*# T80_Reg.vhd:135:41 */
  assign n7593 = n7511[2]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7594 = ~n7593;
  /*# T80_Reg.vhd:135:41 */
  assign n7595 = n7511[1]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7596 = ~n7595;
  /*# T80_Reg.vhd:135:41 */
  assign n7597 = n7594 & n7596;
  /*# T80_Reg.vhd:135:41 */
  assign n7598 = n7594 & n7595;
  /*# T80_Reg.vhd:135:41 */
  assign n7599 = n7593 & n7596;
  /*# T80_Reg.vhd:135:41 */
  assign n7600 = n7593 & n7595;
  /*# T80_Reg.vhd:135:41 */
  assign n7601 = n7511[0]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7602 = ~n7601;
  /*# T80_Reg.vhd:135:41 */
  assign n7603 = n7597 & n7602;
  /*# T80_Reg.vhd:135:41 */
  assign n7604 = n7597 & n7601;
  /*# T80_Reg.vhd:135:41 */
  assign n7605 = n7598 & n7602;
  /*# T80_Reg.vhd:135:41 */
  assign n7606 = n7598 & n7601;
  /*# T80_Reg.vhd:135:41 */
  assign n7607 = n7599 & n7602;
  /*# T80_Reg.vhd:135:41 */
  assign n7608 = n7599 & n7601;
  /*# T80_Reg.vhd:135:41 */
  assign n7609 = n7600 & n7602;
  /*# T80_Reg.vhd:135:41 */
  assign n7610 = n7600 & n7601;
  /*# T80_Reg.vhd:135:41 */
  assign n7611 = regsh[7:0]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7612 = n7603 ? dih : n7611;
  /*# T80_Reg.vhd:135:41 */
  assign n7613 = regsh[15:8]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7614 = n7604 ? dih : n7613;
  /*# T80_Reg.vhd:135:41 */
  assign n7615 = regsh[23:16]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7616 = n7605 ? dih : n7615;
  /*# T80_Reg.vhd:135:41 */
  assign n7617 = regsh[31:24]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7618 = n7606 ? dih : n7617;
  /*# T80_Reg.vhd:135:41 */
  assign n7619 = regsh[39:32]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7620 = n7607 ? dih : n7619;
  /*# T80_Reg.vhd:135:41 */
  assign n7621 = regsh[47:40]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7622 = n7608 ? dih : n7621;
  /*# T80_Reg.vhd:135:41 */
  assign n7623 = regsh[55:48]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7624 = n7609 ? dih : n7623;
  /*# T80_Reg.vhd:135:41 */
  assign n7625 = regsh[63:56]; // extract
  /*# T80_Reg.vhd:135:41 */
  assign n7626 = n7610 ? dih : n7625;
  /*# T80_Reg.vhd:135:41 */
  assign n7627 = {n7626, n7624, n7622, n7620, n7618, n7616, n7614, n7612};
  /*# T80_Reg.vhd:138:41 */
  assign n7628 = n7517[2]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7629 = ~n7628;
  /*# T80_Reg.vhd:138:41 */
  assign n7630 = n7517[1]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7631 = ~n7630;
  /*# T80_Reg.vhd:138:41 */
  assign n7632 = n7629 & n7631;
  /*# T80_Reg.vhd:138:41 */
  assign n7633 = n7629 & n7630;
  /*# T80_Reg.vhd:138:41 */
  assign n7634 = n7628 & n7631;
  /*# T80_Reg.vhd:138:41 */
  assign n7635 = n7628 & n7630;
  /*# T80_Reg.vhd:138:41 */
  assign n7636 = n7517[0]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7637 = ~n7636;
  /*# T80_Reg.vhd:138:41 */
  assign n7638 = n7632 & n7637;
  /*# T80_Reg.vhd:138:41 */
  assign n7639 = n7632 & n7636;
  /*# T80_Reg.vhd:138:41 */
  assign n7640 = n7633 & n7637;
  /*# T80_Reg.vhd:138:41 */
  assign n7641 = n7633 & n7636;
  /*# T80_Reg.vhd:138:41 */
  assign n7642 = n7634 & n7637;
  /*# T80_Reg.vhd:138:41 */
  assign n7643 = n7634 & n7636;
  /*# T80_Reg.vhd:138:41 */
  assign n7644 = n7635 & n7637;
  /*# T80_Reg.vhd:138:41 */
  assign n7645 = n7635 & n7636;
  /*# T80_Reg.vhd:138:41 */
  assign n7646 = regsl[7:0]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7647 = n7638 ? dil : n7646;
  /*# T80_Reg.vhd:138:41 */
  assign n7648 = regsl[15:8]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7649 = n7639 ? dil : n7648;
  /*# T80_Reg.vhd:138:41 */
  assign n7650 = regsl[23:16]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7651 = n7640 ? dil : n7650;
  /*# T80_Reg.vhd:138:41 */
  assign n7652 = regsl[31:24]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7653 = n7641 ? dil : n7652;
  /*# T80_Reg.vhd:138:41 */
  assign n7654 = regsl[39:32]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7655 = n7642 ? dil : n7654;
  /*# T80_Reg.vhd:138:41 */
  assign n7656 = regsl[47:40]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7657 = n7643 ? dil : n7656;
  /*# T80_Reg.vhd:138:41 */
  assign n7658 = regsl[55:48]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7659 = n7644 ? dil : n7658;
  /*# T80_Reg.vhd:138:41 */
  assign n7660 = regsl[63:56]; // extract
  /*# T80_Reg.vhd:138:41 */
  assign n7661 = n7645 ? dil : n7660;
  /*# T80_Reg.vhd:138:41 */
  assign n7662 = {n7661, n7659, n7657, n7655, n7653, n7651, n7649, n7647};
  /*# T80_Reg.vhd:144:23 */
  assign n7663 = regsh[n7532 * 8 +: 8]; //(Bmux)
  /*# T80_Reg.vhd:145:23 */
  assign n7664 = regsl[n7537 * 8 +: 8]; //(Bmux)
  /*# T80_Reg.vhd:146:23 */
  assign n7665 = regsh[n7542 * 8 +: 8]; //(Bmux)
  /*# T80_Reg.vhd:147:23 */
  assign n7666 = regsl[n7547 * 8 +: 8]; //(Bmux)
  /*# T80_Reg.vhd:148:23 */
  assign n7667 = regsh[n7552 * 8 +: 8]; //(Bmux)
  /*# T80_Reg.vhd:149:23 */
  assign n7668 = regsl[n7557 * 8 +: 8]; //(Bmux)
endmodule

module t80_alu_Brtl_0_0_1_2_3_4_5_6_7
  (input  arith16,
   input  z16,
   input  [15:0] wz,
   input  [1:0] xy_state,
   input  [3:0] alu_op,
   input  [5:0] ir,
   input  [1:0] iset,
   input  [7:0] busa,
   input  [7:0] busb,
   input  [7:0] f_in,
   output [7:0] q,
   output [7:0] f_out);
  wire usecarry;
  wire carry7_v;
  wire overflow_v;
  wire halfcarry_v;
  wire carry_v;
  wire [7:0] q_v;
  wire [7:0] bitmask;
  wire [2:0] n6905;
  wire n6908;
  wire n6911;
  wire n6914;
  wire n6917;
  wire n6920;
  wire n6923;
  wire n6926;
  wire [6:0] n6928;
  reg [7:0] n6929;
  wire n6930;
  wire n6931;
  wire n6932;
  wire n6933;
  wire [3:0] n6935;
  wire [3:0] n6936;
  wire n6937;
  wire n6938;
  wire n6939;
  wire n6940;
  wire n6941;
  wire [3:0] n6946;
  wire [3:0] n6947;
  wire [4:0] n6950;
  wire [5:0] n6951;
  wire [4:0] n6953;
  wire [5:0] n6955;
  wire [5:0] n6956;
  wire n6958;
  wire [3:0] n6959;
  wire [2:0] n6961;
  wire [2:0] n6962;
  wire n6963;
  wire [2:0] n6968;
  wire [2:0] n6969;
  wire [3:0] n6972;
  wire [4:0] n6973;
  wire [3:0] n6975;
  wire [4:0] n6977;
  wire [4:0] n6978;
  wire n6980;
  wire [2:0] n6981;
  wire n6983;
  wire n6984;
  wire n6985;
  wire n6990;
  wire n6991;
  wire [1:0] n6994;
  wire [2:0] n6995;
  wire [1:0] n6997;
  wire [2:0] n6999;
  wire [2:0] n7000;
  wire n7002;
  wire n7003;
  wire n7006;
  wire [2:0] n7014;
  wire n7016;
  wire n7018;
  wire n7019;
  wire n7021;
  wire n7022;
  wire n7024;
  wire n7026;
  wire n7027;
  wire n7029;
  wire n7030;
  wire [7:0] n7031;
  wire n7034;
  wire [7:0] n7035;
  wire n7038;
  wire [7:0] n7039;
  wire [3:0] n7041;
  reg n7042;
  reg n7043;
  wire n7044;
  reg n7045;
  reg n7046;
  reg [7:0] n7047;
  wire [2:0] n7048;
  wire n7050;
  wire n7051;
  wire n7052;
  wire n7053;
  wire n7054;
  wire n7055;
  wire n7056;
  wire n7058;
  wire n7060;
  wire n7061;
  wire n7063;
  wire n7064;
  wire [2:0] n7065;
  wire n7067;
  wire n7069;
  wire n7070;
  wire n7072;
  wire n7073;
  wire n7075;
  wire n7076;
  wire n7078;
  wire n7079;
  wire n7080;
  wire n7081;
  wire n7082;
  wire n7083;
  wire n7084;
  wire n7085;
  wire n7086;
  wire n7087;
  wire n7088;
  wire n7089;
  wire n7090;
  wire n7091;
  wire n7092;
  wire n7093;
  wire n7094;
  wire n7095;
  reg n7096;
  wire n7097;
  wire n7098;
  wire n7099;
  wire [1:0] n7100;
  wire n7101;
  wire [1:0] n7102;
  wire [1:0] n7103;
  wire n7105;
  wire n7107;
  wire n7108;
  wire n7110;
  wire n7111;
  wire n7113;
  wire n7114;
  wire n7116;
  wire n7117;
  wire n7119;
  wire n7120;
  wire n7122;
  wire n7123;
  wire n7125;
  wire n7126;
  wire n7127;
  wire n7130;
  wire n7131;
  wire [8:0] n7132;
  wire [3:0] n7133;
  wire n7135;
  wire n7136;
  wire n7137;
  wire [8:0] n7138;
  wire [3:0] n7139;
  wire n7141;
  wire n7144;
  wire [8:0] n7145;
  wire [8:0] n7147;
  wire n7148;
  wire [8:0] n7149;
  wire [8:0] n7150;
  wire [4:0] n7151;
  wire n7153;
  wire n7154;
  wire n7155;
  wire [8:0] n7157;
  wire [8:0] n7158;
  wire [8:0] n7159;
  wire [3:0] n7160;
  wire n7162;
  wire n7163;
  wire n7164;
  wire [8:0] n7165;
  wire [3:0] n7166;
  wire n7168;
  wire n7170;
  wire [8:0] n7171;
  wire [7:0] n7172;
  wire [7:0] n7174;
  wire n7175;
  wire [7:0] n7176;
  wire n7178;
  wire n7179;
  wire n7180;
  wire [8:0] n7181;
  wire [8:0] n7183;
  wire [8:0] n7184;
  wire [8:0] n7185;
  wire n7186;
  wire [8:0] n7187;
  wire n7188;
  wire n7189;
  wire n7190;
  wire n7191;
  wire n7192;
  wire [7:0] n7193;
  wire [7:0] n7194;
  wire n7196;
  wire n7199;
  wire n7200;
  wire n7201;
  wire n7202;
  wire n7203;
  wire n7204;
  wire n7205;
  wire n7206;
  wire n7207;
  wire n7208;
  wire n7209;
  wire n7210;
  wire n7211;
  wire n7212;
  wire n7213;
  wire n7214;
  wire n7215;
  wire n7216;
  wire n7218;
  wire [3:0] n7219;
  wire n7220;
  wire [3:0] n7221;
  wire [3:0] n7222;
  wire [3:0] n7223;
  wire [7:0] n7226;
  wire n7227;
  wire [7:0] n7228;
  wire n7229;
  wire [7:0] n7231;
  wire n7232;
  wire n7235;
  wire [7:0] n7236;
  wire n7237;
  wire [7:0] n7238;
  wire n7239;
  wire [7:0] n7240;
  wire n7241;
  wire n7242;
  wire [7:0] n7243;
  wire n7244;
  wire n7245;
  wire [7:0] n7246;
  wire n7247;
  wire n7248;
  wire [7:0] n7249;
  wire n7250;
  wire n7251;
  wire [7:0] n7252;
  wire n7253;
  wire n7254;
  wire [7:0] n7255;
  wire n7256;
  wire n7257;
  wire [7:0] n7258;
  wire n7259;
  wire n7260;
  wire n7261;
  wire n7263;
  wire n7265;
  wire n7266;
  wire [7:0] n7267;
  wire n7268;
  wire n7270;
  wire n7275;
  wire n7276;
  wire [2:0] n7279;
  wire n7281;
  wire n7283;
  wire n7284;
  wire n7285;
  wire n7286;
  wire n7287;
  wire n7288;
  wire n7289;
  wire n7290;
  wire n7292;
  wire [7:0] n7293;
  wire n7295;
  wire [7:0] n7296;
  wire [7:0] n7297;
  wire n7299;
  wire [2:0] n7300;
  wire [6:0] n7301;
  wire n7302;
  wire n7303;
  wire n7305;
  wire [6:0] n7306;
  wire n7307;
  wire n7308;
  wire n7310;
  wire [6:0] n7311;
  wire n7312;
  wire n7313;
  wire n7315;
  wire [6:0] n7316;
  wire n7317;
  wire n7318;
  wire n7320;
  wire [6:0] n7321;
  wire n7323;
  wire n7325;
  wire [6:0] n7326;
  wire n7328;
  wire n7330;
  wire [6:0] n7331;
  wire n7332;
  wire n7333;
  wire n7335;
  wire [6:0] n7336;
  wire n7338;
  wire [6:0] n7339;
  reg n7340;
  wire n7341;
  wire n7342;
  wire n7343;
  wire n7344;
  reg n7345;
  wire [5:0] n7346;
  wire [5:0] n7347;
  wire [5:0] n7348;
  wire [5:0] n7349;
  wire [5:0] n7350;
  wire [5:0] n7351;
  wire [5:0] n7352;
  wire [5:0] n7353;
  reg [5:0] n7354;
  wire n7355;
  wire n7356;
  wire n7357;
  wire n7358;
  reg n7359;
  wire [7:0] n7362;
  wire n7363;
  wire [7:0] n7364;
  wire n7365;
  wire [7:0] n7366;
  wire n7367;
  wire [7:0] n7369;
  wire n7370;
  wire n7373;
  wire [7:0] n7374;
  wire n7375;
  wire [7:0] n7376;
  wire n7377;
  wire n7378;
  wire [7:0] n7379;
  wire n7380;
  wire n7381;
  wire [7:0] n7382;
  wire n7383;
  wire n7384;
  wire [7:0] n7385;
  wire n7386;
  wire n7387;
  wire [7:0] n7388;
  wire n7389;
  wire n7390;
  wire [7:0] n7391;
  wire n7392;
  wire n7393;
  wire [7:0] n7394;
  wire n7395;
  wire n7396;
  wire n7397;
  wire n7399;
  wire n7400;
  wire n7401;
  wire n7402;
  wire [1:0] n7403;
  wire n7404;
  wire [1:0] n7405;
  wire [1:0] n7406;
  wire n7408;
  wire [6:0] n7409;
  wire n7410;
  reg n7411;
  wire n7412;
  reg n7413;
  wire n7414;
  reg n7415;
  wire n7416;
  reg n7417;
  wire n7418;
  reg n7419;
  wire n7420;
  reg n7421;
  wire n7422;
  wire n7423;
  wire n7424;
  reg n7425;
  wire n7426;
  wire n7427;
  wire n7428;
  reg n7429;
  wire n7437;
  wire n7438;
  wire n7439;
  wire n7440;
  wire n7441;
  wire n7442;
  reg n7444;
  wire [2:0] n7445;
  wire [2:0] n7446;
  wire [2:0] n7447;
  wire [2:0] n7448;
  wire [2:0] n7449;
  wire [2:0] n7450;
  wire [2:0] n7451;
  reg [2:0] n7453;
  wire [2:0] n7454;
  wire [2:0] n7455;
  wire [2:0] n7456;
  wire [2:0] n7457;
  wire [2:0] n7458;
  wire [2:0] n7459;
  wire [2:0] n7460;
  reg [2:0] n7462;
  wire n7463;
  wire n7464;
  wire n7465;
  wire n7466;
  wire n7467;
  wire n7468;
  reg n7470;
  wire [7:0] n7478;
  wire [7:0] n7481;
  wire [7:0] n7482;
  assign q = n7478; //(module output)
  assign f_out = n7482; //(module output)
  /*# T80_ALU.vhd:126:16 */
  assign usecarry = n6933; // (signal)
  /*# T80_ALU.vhd:127:16 */
  assign carry7_v = n6980; // (signal)
  /*# T80_ALU.vhd:128:16 */
  assign overflow_v = n7006; // (signal)
  /*# T80_ALU.vhd:129:16 */
  assign halfcarry_v = n6958; // (signal)
  /*# T80_ALU.vhd:130:16 */
  assign carry_v = n7002; // (signal)
  /*# T80_ALU.vhd:131:16 */
  assign q_v = n7481; // (signal)
  /*# T80_ALU.vhd:133:16 */
  assign bitmask = n6929; // (signal)
  /*# T80_ALU.vhd:137:16 */
  assign n6905 = ir[5:3]; // extract
  /*# T80_ALU.vhd:137:58 */
  assign n6908 = n6905 == 3'b000;
  /*# T80_ALU.vhd:138:94 */
  assign n6911 = n6905 == 3'b001;
  /*# T80_ALU.vhd:139:94 */
  assign n6914 = n6905 == 3'b010;
  /*# T80_ALU.vhd:140:94 */
  assign n6917 = n6905 == 3'b011;
  /*# T80_ALU.vhd:141:94 */
  assign n6920 = n6905 == 3'b100;
  /*# T80_ALU.vhd:142:94 */
  assign n6923 = n6905 == 3'b101;
  /*# T80_ALU.vhd:143:94 */
  assign n6926 = n6905 == 3'b110;
  /*# T80_ALU.vhd:137:9 */
  assign n6928 = {n6926, n6923, n6920, n6917, n6914, n6911, n6908};
  /*# T80_ALU.vhd:137:9 */
  always @*
    case (n6928)
      7'b1000000: n6929 = 8'b01000000;
      7'b0100000: n6929 = 8'b00100000;
      7'b0010000: n6929 = 8'b00010000;
      7'b0001000: n6929 = 8'b00001000;
      7'b0000100: n6929 = 8'b00000100;
      7'b0000010: n6929 = 8'b00000010;
      7'b0000001: n6929 = 8'b00000001;
      default: n6929 = 8'b10000000;
    endcase
  /*# T80_ALU.vhd:146:31 */
  assign n6930 = alu_op[2]; // extract
  /*# T80_ALU.vhd:146:21 */
  assign n6931 = ~n6930;
  /*# T80_ALU.vhd:146:45 */
  assign n6932 = alu_op[0]; // extract
  /*# T80_ALU.vhd:146:35 */
  assign n6933 = n6931 & n6932;
  /*# T80_ALU.vhd:147:20 */
  assign n6935 = busa[3:0]; // extract
  /*# T80_ALU.vhd:147:38 */
  assign n6936 = busb[3:0]; // extract
  /*# T80_ALU.vhd:147:58 */
  assign n6937 = alu_op[1]; // extract
  /*# T80_ALU.vhd:147:69 */
  assign n6938 = alu_op[1]; // extract
  /*# T80_ALU.vhd:147:95 */
  assign n6939 = f_in[0]; // extract
  /*# T80_ALU.vhd:147:87 */
  assign n6940 = usecarry & n6939;
  /*# T80_ALU.vhd:147:73 */
  assign n6941 = n6938 ^ n6940;
  /*# T80_ALU.vhd:115:32 */
  assign n6946 = ~n6936;
  /*# T80_ALU.vhd:114:17 */
  assign n6947 = n6937 ? n6946 : n6936;
  /*# T80_ALU.vhd:120:39 */
  assign n6950 = {1'b0, n6935};
  /*# T80_ALU.vhd:120:43 */
  assign n6951 = {n6950, n6941};
  /*# T80_ALU.vhd:120:70 */
  assign n6953 = {1'b0, n6947};
  /*# T80_ALU.vhd:120:76 */
  assign n6955 = {n6953, 1'b1};
  /*# T80_ALU.vhd:120:55 */
  assign n6956 = n6951 + n6955;
  /*# T80_ALU.vhd:121:31 */
  assign n6958 = n6956[5]; // extract
  /*# T80_ALU.vhd:122:46 */
  assign n6959 = n6956[4:1]; // extract
  /*# T80_ALU.vhd:148:20 */
  assign n6961 = busa[6:4]; // extract
  /*# T80_ALU.vhd:148:38 */
  assign n6962 = busb[6:4]; // extract
  /*# T80_ALU.vhd:148:58 */
  assign n6963 = alu_op[1]; // extract
  /*# T80_ALU.vhd:115:32 */
  assign n6968 = ~n6962;
  /*# T80_ALU.vhd:114:17 */
  assign n6969 = n6963 ? n6968 : n6962;
  /*# T80_ALU.vhd:120:39 */
  assign n6972 = {1'b0, n6961};
  /*# T80_ALU.vhd:120:43 */
  assign n6973 = {n6972, halfcarry_v};
  /*# T80_ALU.vhd:120:70 */
  assign n6975 = {1'b0, n6969};
  /*# T80_ALU.vhd:120:76 */
  assign n6977 = {n6975, 1'b1};
  /*# T80_ALU.vhd:120:55 */
  assign n6978 = n6973 + n6977;
  /*# T80_ALU.vhd:121:31 */
  assign n6980 = n6978[4]; // extract
  /*# T80_ALU.vhd:122:46 */
  assign n6981 = n6978[3:1]; // extract
  /*# T80_ALU.vhd:149:20 */
  assign n6983 = busa[7]; // extract
  /*# T80_ALU.vhd:149:38 */
  assign n6984 = busb[7]; // extract
  /*# T80_ALU.vhd:149:58 */
  assign n6985 = alu_op[1]; // extract
  /*# T80_ALU.vhd:115:32 */
  assign n6990 = ~n6984;
  /*# T80_ALU.vhd:114:17 */
  assign n6991 = n6985 ? n6990 : n6984;
  /*# T80_ALU.vhd:120:39 */
  assign n6994 = {1'b0, n6983};
  /*# T80_ALU.vhd:120:43 */
  assign n6995 = {n6994, carry7_v};
  /*# T80_ALU.vhd:120:70 */
  assign n6997 = {1'b0, n6991};
  /*# T80_ALU.vhd:120:76 */
  assign n6999 = {n6997, 1'b1};
  /*# T80_ALU.vhd:120:55 */
  assign n7000 = n6995 + n6999;
  /*# T80_ALU.vhd:121:31 */
  assign n7002 = n7000[2]; // extract
  /*# T80_ALU.vhd:122:46 */
  assign n7003 = n7000[1]; // extract
  /*# T80_ALU.vhd:157:47 */
  assign n7006 = carry_v ^ carry7_v;
  /*# T80_ALU.vhd:172:36 */
  assign n7014 = alu_op[2:0]; // extract
  /*# T80_ALU.vhd:173:25 */
  assign n7016 = n7014 == 3'b000;
  /*# T80_ALU.vhd:173:36 */
  assign n7018 = n7014 == 3'b001;
  /*# T80_ALU.vhd:173:36 */
  assign n7019 = n7016 | n7018;
  /*# T80_ALU.vhd:181:50 */
  assign n7021 = ~carry_v;
  /*# T80_ALU.vhd:182:50 */
  assign n7022 = ~halfcarry_v;
  /*# T80_ALU.vhd:178:25 */
  assign n7024 = n7014 == 3'b010;
  /*# T80_ALU.vhd:178:36 */
  assign n7026 = n7014 == 3'b011;
  /*# T80_ALU.vhd:178:36 */
  assign n7027 = n7024 | n7026;
  /*# T80_ALU.vhd:178:44 */
  assign n7029 = n7014 == 3'b111;
  /*# T80_ALU.vhd:178:44 */
  assign n7030 = n7027 | n7029;
  /*# T80_ALU.vhd:185:57 */
  assign n7031 = busa & busb;
  /*# T80_ALU.vhd:184:25 */
  assign n7034 = n7014 == 3'b100;
  /*# T80_ALU.vhd:188:57 */
  assign n7035 = busa ^ busb;
  /*# T80_ALU.vhd:187:25 */
  assign n7038 = n7014 == 3'b101;
  /*# T80_ALU.vhd:191:57 */
  assign n7039 = busa | busb;
  /*# T80_ALU.vhd:172:25 */
  assign n7041 = {n7038, n7034, n7030, n7019};
  /*# T80_ALU.vhd:172:25 */
  always @*
    case (n7041)
      4'b1000: n7042 = 1'b0;
      4'b0100: n7042 = 1'b0;
      4'b0010: n7042 = n7021;
      4'b0001: n7042 = carry_v;
      default: n7042 = 1'b0;
    endcase
  /*# T80_ALU.vhd:172:25 */
  always @*
    case (n7041)
      4'b1000: n7043 = 1'b0;
      4'b0100: n7043 = 1'b0;
      4'b0010: n7043 = 1'b1;
      4'b0001: n7043 = 1'b0;
      default: n7043 = 1'b0;
    endcase
  /*# T80_ALU.vhd:98:17 */
  assign n7044 = f_in[2]; // extract
  /*# T80_ALU.vhd:172:25 */
  always @*
    case (n7041)
      4'b1000: n7045 = n7044;
      4'b0100: n7045 = n7044;
      4'b0010: n7045 = overflow_v;
      4'b0001: n7045 = overflow_v;
      default: n7045 = n7044;
    endcase
  /*# T80_ALU.vhd:172:25 */
  always @*
    case (n7041)
      4'b1000: n7046 = 1'b0;
      4'b0100: n7046 = 1'b1;
      4'b0010: n7046 = n7022;
      4'b0001: n7046 = halfcarry_v;
      default: n7046 = 1'b0;
    endcase
  /*# T80_ALU.vhd:172:25 */
  always @*
    case (n7041)
      4'b1000: n7047 = n7035;
      4'b0100: n7047 = n7031;
      4'b0010: n7047 = q_v;
      4'b0001: n7047 = q_v;
      default: n7047 = n7039;
    endcase
  /*# T80_ALU.vhd:194:34 */
  assign n7048 = alu_op[2:0]; // extract
  /*# T80_ALU.vhd:194:47 */
  assign n7050 = n7048 == 3'b111;
  /*# T80_ALU.vhd:195:54 */
  assign n7051 = busb[3]; // extract
  /*# T80_ALU.vhd:196:54 */
  assign n7052 = busb[5]; // extract
  /*# T80_ALU.vhd:198:53 */
  assign n7053 = n7047[3]; // extract
  /*# T80_ALU.vhd:199:53 */
  assign n7054 = n7047[5]; // extract
  /*# T80_ALU.vhd:194:25 */
  assign n7055 = n7050 ? n7051 : n7053;
  /*# T80_ALU.vhd:194:25 */
  assign n7056 = n7050 ? n7052 : n7054;
  /*# T80_ALU.vhd:201:44 */
  assign n7058 = n7047 == 8'b00000000;
  /*# T80_ALU.vhd:204:62 */
  assign n7060 = f_in[6]; // extract
  /*# T80_ALU.vhd:203:33 */
  assign n7061 = z16 ? n7060 : 1'b1;
  /*# T80_ALU.vhd:201:25 */
  assign n7063 = n7058 ? n7061 : 1'b0;
  /*# T80_ALU.vhd:209:45 */
  assign n7064 = n7047[7]; // extract
  /*# T80_ALU.vhd:210:36 */
  assign n7065 = alu_op[2:0]; // extract
  /*# T80_ALU.vhd:211:25 */
  assign n7067 = n7065 == 3'b000;
  /*# T80_ALU.vhd:211:36 */
  assign n7069 = n7065 == 3'b001;
  /*# T80_ALU.vhd:211:36 */
  assign n7070 = n7067 | n7069;
  /*# T80_ALU.vhd:211:44 */
  assign n7072 = n7065 == 3'b010;
  /*# T80_ALU.vhd:211:44 */
  assign n7073 = n7070 | n7072;
  /*# T80_ALU.vhd:211:52 */
  assign n7075 = n7065 == 3'b011;
  /*# T80_ALU.vhd:211:52 */
  assign n7076 = n7073 | n7075;
  /*# T80_ALU.vhd:211:60 */
  assign n7078 = n7065 == 3'b111;
  /*# T80_ALU.vhd:211:60 */
  assign n7079 = n7076 | n7078;
  /*# T80_ALU.vhd:213:58 */
  assign n7080 = n7047[0]; // extract
  /*# T80_ALU.vhd:213:69 */
  assign n7081 = n7047[1]; // extract
  /*# T80_ALU.vhd:213:62 */
  assign n7082 = n7080 ^ n7081;
  /*# T80_ALU.vhd:213:80 */
  assign n7083 = n7047[2]; // extract
  /*# T80_ALU.vhd:213:73 */
  assign n7084 = n7082 ^ n7083;
  /*# T80_ALU.vhd:213:91 */
  assign n7085 = n7047[3]; // extract
  /*# T80_ALU.vhd:213:84 */
  assign n7086 = n7084 ^ n7085;
  /*# T80_ALU.vhd:214:44 */
  assign n7087 = n7047[4]; // extract
  /*# T80_ALU.vhd:213:95 */
  assign n7088 = n7086 ^ n7087;
  /*# T80_ALU.vhd:214:55 */
  assign n7089 = n7047[5]; // extract
  /*# T80_ALU.vhd:214:48 */
  assign n7090 = n7088 ^ n7089;
  /*# T80_ALU.vhd:214:66 */
  assign n7091 = n7047[6]; // extract
  /*# T80_ALU.vhd:214:59 */
  assign n7092 = n7090 ^ n7091;
  /*# T80_ALU.vhd:214:77 */
  assign n7093 = n7047[7]; // extract
  /*# T80_ALU.vhd:214:70 */
  assign n7094 = n7092 ^ n7093;
  /*# T80_ALU.vhd:213:50 */
  assign n7095 = ~n7094;
  /*# T80_ALU.vhd:210:25 */
  always @*
    case (n7079)
      1'b1: n7096 = n7045;
      default: n7096 = n7095;
    endcase
  /*# T80_ALU.vhd:217:54 */
  assign n7097 = f_in[7]; // extract
  /*# T80_ALU.vhd:218:54 */
  assign n7098 = f_in[6]; // extract
  /*# T80_ALU.vhd:219:54 */
  assign n7099 = f_in[2]; // extract
  /*# T80_ALU.vhd:216:25 */
  assign n7100 = {n7097, n7098};
  /*# T80_ALU.vhd:216:25 */
  assign n7101 = arith16 ? n7099 : n7096;
  /*# T80_ALU.vhd:98:17 */
  assign n7102 = {n7064, n7063};
  /*# T80_ALU.vhd:216:25 */
  assign n7103 = arith16 ? n7100 : n7102;
  /*# T80_ALU.vhd:169:17 */
  assign n7105 = alu_op == 4'b0000;
  /*# T80_ALU.vhd:169:29 */
  assign n7107 = alu_op == 4'b0001;
  /*# T80_ALU.vhd:169:29 */
  assign n7108 = n7105 | n7107;
  /*# T80_ALU.vhd:169:38 */
  assign n7110 = alu_op == 4'b0010;
  /*# T80_ALU.vhd:169:38 */
  assign n7111 = n7108 | n7110;
  /*# T80_ALU.vhd:169:48 */
  assign n7113 = alu_op == 4'b0011;
  /*# T80_ALU.vhd:169:48 */
  assign n7114 = n7111 | n7113;
  /*# T80_ALU.vhd:169:57 */
  assign n7116 = alu_op == 4'b0100;
  /*# T80_ALU.vhd:169:57 */
  assign n7117 = n7114 | n7116;
  /*# T80_ALU.vhd:169:66 */
  assign n7119 = alu_op == 4'b0101;
  /*# T80_ALU.vhd:169:66 */
  assign n7120 = n7117 | n7119;
  /*# T80_ALU.vhd:169:75 */
  assign n7122 = alu_op == 4'b0110;
  /*# T80_ALU.vhd:169:75 */
  assign n7123 = n7120 | n7122;
  /*# T80_ALU.vhd:169:84 */
  assign n7125 = alu_op == 4'b0111;
  /*# T80_ALU.vhd:169:84 */
  assign n7126 = n7123 | n7125;
  /*# T80_ALU.vhd:223:46 */
  assign n7127 = f_in[4]; // extract
  /*# T80_ALU.vhd:227:32 */
  assign n7130 = f_in[1]; // extract
  /*# T80_ALU.vhd:227:41 */
  assign n7131 = ~n7130;
  /*# T80_ALU.vhd:163:26 */
  assign n7132 = {1'b0, busa};
  /*# T80_ALU.vhd:230:41 */
  assign n7133 = n7132[3:0]; // extract
  /*# T80_ALU.vhd:230:54 */
  assign n7135 = $unsigned(n7133) > $unsigned(4'b1001);
  /*# T80_ALU.vhd:230:65 */
  assign n7136 = f_in[4]; // extract
  /*# T80_ALU.vhd:230:58 */
  assign n7137 = n7135 | n7136;
  /*# T80_ALU.vhd:163:26 */
  assign n7138 = {1'b0, busa};
  /*# T80_ALU.vhd:231:50 */
  assign n7139 = n7138[3:0]; // extract
  /*# T80_ALU.vhd:231:63 */
  assign n7141 = $unsigned(n7139) > $unsigned(4'b1001);
  /*# T80_ALU.vhd:231:41 */
  assign n7144 = n7141 ? 1'b1 : 1'b0;
  /*# T80_ALU.vhd:163:26 */
  assign n7145 = {1'b0, busa};
  /*# T80_ALU.vhd:236:56 */
  assign n7147 = n7145 + 9'b000000110;
  /*# T80_ALU.vhd:230:33 */
  assign n7148 = n7137 ? n7144 : n7127;
  /*# T80_ALU.vhd:163:26 */
  assign n7149 = {1'b0, busa};
  /*# T80_ALU.vhd:230:33 */
  assign n7150 = n7137 ? n7147 : n7149;
  /*# T80_ALU.vhd:239:41 */
  assign n7151 = n7150[8:4]; // extract
  /*# T80_ALU.vhd:239:54 */
  assign n7153 = $unsigned(n7151) > $unsigned(5'b01001);
  /*# T80_ALU.vhd:239:65 */
  assign n7154 = f_in[0]; // extract
  /*# T80_ALU.vhd:239:58 */
  assign n7155 = n7153 | n7154;
  /*# T80_ALU.vhd:240:56 */
  assign n7157 = n7150 + 9'b001100000;
  /*# T80_ALU.vhd:239:33 */
  assign n7158 = n7155 ? n7157 : n7150;
  /*# T80_ALU.vhd:163:26 */
  assign n7159 = {1'b0, busa};
  /*# T80_ALU.vhd:244:41 */
  assign n7160 = n7159[3:0]; // extract
  /*# T80_ALU.vhd:244:54 */
  assign n7162 = $unsigned(n7160) > $unsigned(4'b1001);
  /*# T80_ALU.vhd:244:65 */
  assign n7163 = f_in[4]; // extract
  /*# T80_ALU.vhd:244:58 */
  assign n7164 = n7162 | n7163;
  /*# T80_ALU.vhd:163:26 */
  assign n7165 = {1'b0, busa};
  /*# T80_ALU.vhd:245:49 */
  assign n7166 = n7165[3:0]; // extract
  /*# T80_ALU.vhd:245:62 */
  assign n7168 = $unsigned(n7166) > $unsigned(4'b0101);
  /*# T80_ALU.vhd:244:33 */
  assign n7170 = n7175 ? 1'b0 : n7127;
  /*# T80_ALU.vhd:163:26 */
  assign n7171 = {1'b0, busa};
  /*# T80_ALU.vhd:248:67 */
  assign n7172 = n7171[7:0]; // extract
  /*# T80_ALU.vhd:248:80 */
  assign n7174 = n7172 - 8'b00000110;
  /*# T80_ALU.vhd:244:33 */
  assign n7175 = n7168 & n7164;
  /*# T80_ALU.vhd:244:33 */
  assign n7176 = n7164 ? n7174 : busa;
  /*# T80_ALU.vhd:250:51 */
  assign n7178 = $unsigned(busa) > $unsigned(8'b10011001);
  /*# T80_ALU.vhd:250:64 */
  assign n7179 = f_in[0]; // extract
  /*# T80_ALU.vhd:250:57 */
  assign n7180 = n7178 | n7179;
  /*# T80_ALU.vhd:163:26 */
  assign n7181 = {1'b0, n7176};
  /*# T80_ALU.vhd:251:56 */
  assign n7183 = n7181 - 9'b101100000;
  /*# T80_ALU.vhd:163:26 */
  assign n7184 = {1'b0, n7176};
  /*# T80_ALU.vhd:250:33 */
  assign n7185 = n7180 ? n7183 : n7184;
  /*# T80_ALU.vhd:227:25 */
  assign n7186 = n7131 ? n7148 : n7170;
  /*# T80_ALU.vhd:227:25 */
  assign n7187 = n7131 ? n7158 : n7185;
  /*# T80_ALU.vhd:254:47 */
  assign n7188 = n7187[3]; // extract
  /*# T80_ALU.vhd:255:47 */
  assign n7189 = n7187[5]; // extract
  /*# T80_ALU.vhd:256:46 */
  assign n7190 = f_in[0]; // extract
  /*# T80_ALU.vhd:256:63 */
  assign n7191 = n7187[8]; // extract
  /*# T80_ALU.vhd:256:55 */
  assign n7192 = n7190 | n7191;
  /*# T80_ALU.vhd:257:54 */
  assign n7193 = n7187[7:0]; // extract
  /*# T80_ALU.vhd:258:33 */
  assign n7194 = n7187[7:0]; // extract
  /*# T80_ALU.vhd:258:46 */
  assign n7196 = n7194 == 8'b00000000;
  /*# T80_ALU.vhd:258:25 */
  assign n7199 = n7196 ? 1'b1 : 1'b0;
  /*# T80_ALU.vhd:263:47 */
  assign n7200 = n7187[7]; // extract
  /*# T80_ALU.vhd:264:52 */
  assign n7201 = n7187[0]; // extract
  /*# T80_ALU.vhd:264:65 */
  assign n7202 = n7187[1]; // extract
  /*# T80_ALU.vhd:264:56 */
  assign n7203 = n7201 ^ n7202;
  /*# T80_ALU.vhd:264:78 */
  assign n7204 = n7187[2]; // extract
  /*# T80_ALU.vhd:264:69 */
  assign n7205 = n7203 ^ n7204;
  /*# T80_ALU.vhd:264:91 */
  assign n7206 = n7187[3]; // extract
  /*# T80_ALU.vhd:264:82 */
  assign n7207 = n7205 ^ n7206;
  /*# T80_ALU.vhd:265:38 */
  assign n7208 = n7187[4]; // extract
  /*# T80_ALU.vhd:264:95 */
  assign n7209 = n7207 ^ n7208;
  /*# T80_ALU.vhd:265:51 */
  assign n7210 = n7187[5]; // extract
  /*# T80_ALU.vhd:265:42 */
  assign n7211 = n7209 ^ n7210;
  /*# T80_ALU.vhd:265:64 */
  assign n7212 = n7187[6]; // extract
  /*# T80_ALU.vhd:265:55 */
  assign n7213 = n7211 ^ n7212;
  /*# T80_ALU.vhd:265:77 */
  assign n7214 = n7187[7]; // extract
  /*# T80_ALU.vhd:265:68 */
  assign n7215 = n7213 ^ n7214;
  /*# T80_ALU.vhd:264:42 */
  assign n7216 = ~n7215;
  /*# T80_ALU.vhd:221:17 */
  assign n7218 = alu_op == 4'b1100;
  /*# T80_ALU.vhd:268:48 */
  assign n7219 = busa[7:4]; // extract
  /*# T80_ALU.vhd:269:34 */
  assign n7220 = alu_op[0]; // extract
  /*# T80_ALU.vhd:270:56 */
  assign n7221 = busb[7:4]; // extract
  /*# T80_ALU.vhd:272:56 */
  assign n7222 = busb[3:0]; // extract
  /*# T80_ALU.vhd:269:25 */
  assign n7223 = n7220 ? n7221 : n7222;
  /*# T80_ALU.vhd:162:26 */
  assign n7226 = {n7219, n7223};
  /*# T80_ALU.vhd:276:45 */
  assign n7227 = n7226[3]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7228 = {n7219, n7223};
  /*# T80_ALU.vhd:277:45 */
  assign n7229 = n7228[5]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7231 = {n7219, n7223};
  /*# T80_ALU.vhd:278:44 */
  assign n7232 = n7231 == 8'b00000000;
  /*# T80_ALU.vhd:278:25 */
  assign n7235 = n7232 ? 1'b1 : 1'b0;
  /*# T80_ALU.vhd:162:26 */
  assign n7236 = {n7219, n7223};
  /*# T80_ALU.vhd:283:45 */
  assign n7237 = n7236[7]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7238 = {n7219, n7223};
  /*# T80_ALU.vhd:284:50 */
  assign n7239 = n7238[0]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7240 = {n7219, n7223};
  /*# T80_ALU.vhd:284:61 */
  assign n7241 = n7240[1]; // extract
  /*# T80_ALU.vhd:284:54 */
  assign n7242 = n7239 ^ n7241;
  /*# T80_ALU.vhd:162:26 */
  assign n7243 = {n7219, n7223};
  /*# T80_ALU.vhd:284:72 */
  assign n7244 = n7243[2]; // extract
  /*# T80_ALU.vhd:284:65 */
  assign n7245 = n7242 ^ n7244;
  /*# T80_ALU.vhd:162:26 */
  assign n7246 = {n7219, n7223};
  /*# T80_ALU.vhd:284:83 */
  assign n7247 = n7246[3]; // extract
  /*# T80_ALU.vhd:284:76 */
  assign n7248 = n7245 ^ n7247;
  /*# T80_ALU.vhd:162:26 */
  assign n7249 = {n7219, n7223};
  /*# T80_ALU.vhd:285:36 */
  assign n7250 = n7249[4]; // extract
  /*# T80_ALU.vhd:284:87 */
  assign n7251 = n7248 ^ n7250;
  /*# T80_ALU.vhd:162:26 */
  assign n7252 = {n7219, n7223};
  /*# T80_ALU.vhd:285:47 */
  assign n7253 = n7252[5]; // extract
  /*# T80_ALU.vhd:285:40 */
  assign n7254 = n7251 ^ n7253;
  /*# T80_ALU.vhd:162:26 */
  assign n7255 = {n7219, n7223};
  /*# T80_ALU.vhd:285:58 */
  assign n7256 = n7255[6]; // extract
  /*# T80_ALU.vhd:285:51 */
  assign n7257 = n7254 ^ n7256;
  /*# T80_ALU.vhd:162:26 */
  assign n7258 = {n7219, n7223};
  /*# T80_ALU.vhd:285:69 */
  assign n7259 = n7258[7]; // extract
  /*# T80_ALU.vhd:285:62 */
  assign n7260 = n7257 ^ n7259;
  /*# T80_ALU.vhd:284:42 */
  assign n7261 = ~n7260;
  /*# T80_ALU.vhd:266:17 */
  assign n7263 = alu_op == 4'b1101;
  /*# T80_ALU.vhd:266:29 */
  assign n7265 = alu_op == 4'b1110;
  /*# T80_ALU.vhd:266:29 */
  assign n7266 = n7263 | n7265;
  /*# T80_ALU.vhd:288:49 */
  assign n7267 = busb & bitmask;
  /*# T80_ALU.vhd:289:45 */
  assign n7268 = n7267[7]; // extract
  /*# T80_ALU.vhd:290:44 */
  assign n7270 = n7267 == 8'b00000000;
  /*# T80_ALU.vhd:290:25 */
  assign n7275 = n7270 ? 1'b1 : 1'b0;
  /*# T80_ALU.vhd:290:25 */
  assign n7276 = n7270 ? 1'b1 : 1'b0;
  /*# T80_ALU.vhd:299:30 */
  assign n7279 = ir[2:0]; // extract
  /*# T80_ALU.vhd:299:43 */
  assign n7281 = n7279 == 3'b110;
  /*# T80_ALU.vhd:299:63 */
  assign n7283 = xy_state != 2'b00;
  /*# T80_ALU.vhd:299:51 */
  assign n7284 = n7281 | n7283;
  /*# T80_ALU.vhd:300:52 */
  assign n7285 = wz[11]; // extract
  /*# T80_ALU.vhd:301:52 */
  assign n7286 = wz[13]; // extract
  /*# T80_ALU.vhd:303:54 */
  assign n7287 = busb[3]; // extract
  /*# T80_ALU.vhd:304:54 */
  assign n7288 = busb[5]; // extract
  /*# T80_ALU.vhd:299:25 */
  assign n7289 = n7284 ? n7285 : n7287;
  /*# T80_ALU.vhd:299:25 */
  assign n7290 = n7284 ? n7286 : n7288;
  /*# T80_ALU.vhd:286:17 */
  assign n7292 = alu_op == 4'b1001;
  /*# T80_ALU.vhd:308:49 */
  assign n7293 = busb | bitmask;
  /*# T80_ALU.vhd:306:17 */
  assign n7295 = alu_op == 4'b1010;
  /*# T80_ALU.vhd:311:53 */
  assign n7296 = ~bitmask;
  /*# T80_ALU.vhd:311:49 */
  assign n7297 = busb & n7296;
  /*# T80_ALU.vhd:309:17 */
  assign n7299 = alu_op == 4'b1011;
  /*# T80_ALU.vhd:314:32 */
  assign n7300 = ir[5:3]; // extract
  /*# T80_ALU.vhd:316:56 */
  assign n7301 = busa[6:0]; // extract
  /*# T80_ALU.vhd:317:47 */
  assign n7302 = busa[7]; // extract
  /*# T80_ALU.vhd:318:54 */
  assign n7303 = busa[7]; // extract
  /*# T80_ALU.vhd:315:25 */
  assign n7305 = n7300 == 3'b000;
  /*# T80_ALU.vhd:320:56 */
  assign n7306 = busa[6:0]; // extract
  /*# T80_ALU.vhd:321:47 */
  assign n7307 = f_in[0]; // extract
  /*# T80_ALU.vhd:322:54 */
  assign n7308 = busa[7]; // extract
  /*# T80_ALU.vhd:319:25 */
  assign n7310 = n7300 == 3'b010;
  /*# T80_ALU.vhd:324:56 */
  assign n7311 = busa[7:1]; // extract
  /*# T80_ALU.vhd:325:47 */
  assign n7312 = busa[0]; // extract
  /*# T80_ALU.vhd:326:54 */
  assign n7313 = busa[0]; // extract
  /*# T80_ALU.vhd:323:25 */
  assign n7315 = n7300 == 3'b001;
  /*# T80_ALU.vhd:328:56 */
  assign n7316 = busa[7:1]; // extract
  /*# T80_ALU.vhd:329:47 */
  assign n7317 = f_in[0]; // extract
  /*# T80_ALU.vhd:330:54 */
  assign n7318 = busa[0]; // extract
  /*# T80_ALU.vhd:327:25 */
  assign n7320 = n7300 == 3'b011;
  /*# T80_ALU.vhd:332:56 */
  assign n7321 = busa[6:0]; // extract
  /*# T80_ALU.vhd:334:54 */
  assign n7323 = busa[7]; // extract
  /*# T80_ALU.vhd:331:25 */
  assign n7325 = n7300 == 3'b100;
  /*# T80_ALU.vhd:341:64 */
  assign n7326 = busa[6:0]; // extract
  /*# T80_ALU.vhd:343:62 */
  assign n7328 = busa[7]; // extract
  /*# T80_ALU.vhd:335:25 */
  assign n7330 = n7300 == 3'b110;
  /*# T80_ALU.vhd:346:56 */
  assign n7331 = busa[7:1]; // extract
  /*# T80_ALU.vhd:347:47 */
  assign n7332 = busa[7]; // extract
  /*# T80_ALU.vhd:348:54 */
  assign n7333 = busa[0]; // extract
  /*# T80_ALU.vhd:345:25 */
  assign n7335 = n7300 == 3'b101;
  /*# T80_ALU.vhd:350:56 */
  assign n7336 = busa[7:1]; // extract
  /*# T80_ALU.vhd:352:54 */
  assign n7338 = busa[0]; // extract
  /*# T80_ALU.vhd:314:25 */
  assign n7339 = {n7335, n7330, n7325, n7320, n7315, n7310, n7305};
  /*# T80_ALU.vhd:314:25 */
  always @*
    case (n7339)
      7'b1000000: n7340 = n7333;
      7'b0100000: n7340 = n7328;
      7'b0010000: n7340 = n7323;
      7'b0001000: n7340 = n7318;
      7'b0000100: n7340 = n7313;
      7'b0000010: n7340 = n7308;
      7'b0000001: n7340 = n7303;
      default: n7340 = n7338;
    endcase
  /*# T80_ALU.vhd:324:56 */
  assign n7341 = n7311[0]; // extract
  /*# T80_ALU.vhd:328:56 */
  assign n7342 = n7316[0]; // extract
  /*# T80_ALU.vhd:346:56 */
  assign n7343 = n7331[0]; // extract
  /*# T80_ALU.vhd:350:56 */
  assign n7344 = n7336[0]; // extract
  /*# T80_ALU.vhd:314:25 */
  always @*
    case (n7339)
      7'b1000000: n7345 = n7343;
      7'b0100000: n7345 = 1'b1;
      7'b0010000: n7345 = 1'b0;
      7'b0001000: n7345 = n7342;
      7'b0000100: n7345 = n7341;
      7'b0000010: n7345 = n7307;
      7'b0000001: n7345 = n7302;
      default: n7345 = n7344;
    endcase
  /*# T80_ALU.vhd:316:56 */
  assign n7346 = n7301[5:0]; // extract
  /*# T80_ALU.vhd:320:56 */
  assign n7347 = n7306[5:0]; // extract
  /*# T80_ALU.vhd:324:56 */
  assign n7348 = n7311[6:1]; // extract
  /*# T80_ALU.vhd:328:56 */
  assign n7349 = n7316[6:1]; // extract
  /*# T80_ALU.vhd:332:56 */
  assign n7350 = n7321[5:0]; // extract
  /*# T80_ALU.vhd:341:64 */
  assign n7351 = n7326[5:0]; // extract
  /*# T80_ALU.vhd:346:56 */
  assign n7352 = n7331[6:1]; // extract
  /*# T80_ALU.vhd:350:56 */
  assign n7353 = n7336[6:1]; // extract
  /*# T80_ALU.vhd:314:25 */
  always @*
    case (n7339)
      7'b1000000: n7354 = n7352;
      7'b0100000: n7354 = n7351;
      7'b0010000: n7354 = n7350;
      7'b0001000: n7354 = n7349;
      7'b0000100: n7354 = n7348;
      7'b0000010: n7354 = n7347;
      7'b0000001: n7354 = n7346;
      default: n7354 = n7353;
    endcase
  /*# T80_ALU.vhd:316:56 */
  assign n7355 = n7301[6]; // extract
  /*# T80_ALU.vhd:320:56 */
  assign n7356 = n7306[6]; // extract
  /*# T80_ALU.vhd:332:56 */
  assign n7357 = n7321[6]; // extract
  /*# T80_ALU.vhd:341:64 */
  assign n7358 = n7326[6]; // extract
  /*# T80_ALU.vhd:314:25 */
  always @*
    case (n7339)
      7'b1000000: n7359 = n7332;
      7'b0100000: n7359 = n7358;
      7'b0010000: n7359 = n7357;
      7'b0001000: n7359 = n7317;
      7'b0000100: n7359 = n7312;
      7'b0000010: n7359 = n7356;
      7'b0000001: n7359 = n7355;
      default: n7359 = 1'b0;
    endcase
  /*# T80_ALU.vhd:162:26 */
  assign n7362 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:356:45 */
  assign n7363 = n7362[3]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7364 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:357:45 */
  assign n7365 = n7364[5]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7366 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:358:45 */
  assign n7367 = n7366[7]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7369 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:359:44 */
  assign n7370 = n7369 == 8'b00000000;
  /*# T80_ALU.vhd:359:25 */
  assign n7373 = n7370 ? 1'b1 : 1'b0;
  /*# T80_ALU.vhd:162:26 */
  assign n7374 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:364:50 */
  assign n7375 = n7374[0]; // extract
  /*# T80_ALU.vhd:162:26 */
  assign n7376 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:364:61 */
  assign n7377 = n7376[1]; // extract
  /*# T80_ALU.vhd:364:54 */
  assign n7378 = n7375 ^ n7377;
  /*# T80_ALU.vhd:162:26 */
  assign n7379 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:364:72 */
  assign n7380 = n7379[2]; // extract
  /*# T80_ALU.vhd:364:65 */
  assign n7381 = n7378 ^ n7380;
  /*# T80_ALU.vhd:162:26 */
  assign n7382 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:364:83 */
  assign n7383 = n7382[3]; // extract
  /*# T80_ALU.vhd:364:76 */
  assign n7384 = n7381 ^ n7383;
  /*# T80_ALU.vhd:162:26 */
  assign n7385 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:365:36 */
  assign n7386 = n7385[4]; // extract
  /*# T80_ALU.vhd:364:87 */
  assign n7387 = n7384 ^ n7386;
  /*# T80_ALU.vhd:162:26 */
  assign n7388 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:365:47 */
  assign n7389 = n7388[5]; // extract
  /*# T80_ALU.vhd:365:40 */
  assign n7390 = n7387 ^ n7389;
  /*# T80_ALU.vhd:162:26 */
  assign n7391 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:365:58 */
  assign n7392 = n7391[6]; // extract
  /*# T80_ALU.vhd:365:51 */
  assign n7393 = n7390 ^ n7392;
  /*# T80_ALU.vhd:162:26 */
  assign n7394 = {n7359, n7354, n7345};
  /*# T80_ALU.vhd:365:69 */
  assign n7395 = n7394[7]; // extract
  /*# T80_ALU.vhd:365:62 */
  assign n7396 = n7393 ^ n7395;
  /*# T80_ALU.vhd:364:42 */
  assign n7397 = ~n7396;
  /*# T80_ALU.vhd:366:33 */
  assign n7399 = iset == 2'b00;
  /*# T80_ALU.vhd:367:54 */
  assign n7400 = f_in[2]; // extract
  /*# T80_ALU.vhd:368:54 */
  assign n7401 = f_in[7]; // extract
  /*# T80_ALU.vhd:369:54 */
  assign n7402 = f_in[6]; // extract
  /*# T80_ALU.vhd:366:25 */
  assign n7403 = {n7401, n7402};
  /*# T80_ALU.vhd:366:25 */
  assign n7404 = n7399 ? n7400 : n7397;
  /*# T80_ALU.vhd:98:17 */
  assign n7405 = {n7367, n7373};
  /*# T80_ALU.vhd:366:25 */
  assign n7406 = n7399 ? n7403 : n7405;
  /*# T80_ALU.vhd:312:17 */
  assign n7408 = alu_op == 4'b1000;
  /*# T80_ALU.vhd:168:17 */
  assign n7409 = {n7408, n7299, n7295, n7292, n7266, n7218, n7126};
  /*# T80_ALU.vhd:98:17 */
  assign n7410 = f_in[0]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7411 = n7340;
      7'b0100000: n7411 = n7410;
      7'b0010000: n7411 = n7410;
      7'b0001000: n7411 = n7410;
      7'b0000100: n7411 = n7410;
      7'b0000010: n7411 = n7192;
      7'b0000001: n7411 = n7042;
      default: n7411 = n7410;
    endcase
  /*# T80_ALU.vhd:98:17 */
  assign n7412 = f_in[1]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7413 = 1'b0;
      7'b0100000: n7413 = n7412;
      7'b0010000: n7413 = n7412;
      7'b0001000: n7413 = 1'b0;
      7'b0000100: n7413 = 1'b0;
      7'b0000010: n7413 = n7412;
      7'b0000001: n7413 = n7043;
      default: n7413 = n7412;
    endcase
  /*# T80_ALU.vhd:98:17 */
  assign n7414 = f_in[2]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7415 = n7404;
      7'b0100000: n7415 = n7414;
      7'b0010000: n7415 = n7414;
      7'b0001000: n7415 = n7275;
      7'b0000100: n7415 = n7261;
      7'b0000010: n7415 = n7216;
      7'b0000001: n7415 = n7101;
      default: n7415 = n7414;
    endcase
  /*# T80_ALU.vhd:98:17 */
  assign n7416 = f_in[3]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7417 = n7363;
      7'b0100000: n7417 = n7416;
      7'b0010000: n7417 = n7416;
      7'b0001000: n7417 = n7289;
      7'b0000100: n7417 = n7227;
      7'b0000010: n7417 = n7188;
      7'b0000001: n7417 = n7055;
      default: n7417 = n7416;
    endcase
  /*# T80_ALU.vhd:98:17 */
  assign n7418 = f_in[4]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7419 = 1'b0;
      7'b0100000: n7419 = n7418;
      7'b0010000: n7419 = n7418;
      7'b0001000: n7419 = 1'b1;
      7'b0000100: n7419 = 1'b0;
      7'b0000010: n7419 = n7186;
      7'b0000001: n7419 = n7046;
      default: n7419 = n7418;
    endcase
  /*# T80_ALU.vhd:98:17 */
  assign n7420 = f_in[5]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7421 = n7365;
      7'b0100000: n7421 = n7420;
      7'b0010000: n7421 = n7420;
      7'b0001000: n7421 = n7290;
      7'b0000100: n7421 = n7229;
      7'b0000010: n7421 = n7189;
      7'b0000001: n7421 = n7056;
      default: n7421 = n7420;
    endcase
  /*# T80_ALU.vhd:216:25 */
  assign n7422 = n7103[0]; // extract
  /*# T80_ALU.vhd:366:25 */
  assign n7423 = n7406[0]; // extract
  /*# T80_ALU.vhd:98:17 */
  assign n7424 = f_in[6]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7425 = n7423;
      7'b0100000: n7425 = n7424;
      7'b0010000: n7425 = n7424;
      7'b0001000: n7425 = n7276;
      7'b0000100: n7425 = n7235;
      7'b0000010: n7425 = n7199;
      7'b0000001: n7425 = n7422;
      default: n7425 = n7424;
    endcase
  /*# T80_ALU.vhd:216:25 */
  assign n7426 = n7103[1]; // extract
  /*# T80_ALU.vhd:366:25 */
  assign n7427 = n7406[1]; // extract
  /*# T80_ALU.vhd:98:17 */
  assign n7428 = f_in[7]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7429 = n7427;
      7'b0100000: n7429 = n7428;
      7'b0010000: n7429 = n7428;
      7'b0001000: n7429 = n7268;
      7'b0000100: n7429 = n7237;
      7'b0000010: n7429 = n7200;
      7'b0000001: n7429 = n7426;
      default: n7429 = n7428;
    endcase
  /*# T80_ALU.vhd:172:25 */
  assign n7437 = n7047[0]; // extract
  /*# T80_ALU.vhd:257:54 */
  assign n7438 = n7193[0]; // extract
  /*# T80_ALU.vhd:269:25 */
  assign n7439 = n7223[0]; // extract
  /*# T80_ALU.vhd:288:49 */
  assign n7440 = n7267[0]; // extract
  /*# T80_ALU.vhd:308:49 */
  assign n7441 = n7293[0]; // extract
  /*# T80_ALU.vhd:311:49 */
  assign n7442 = n7297[0]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7444 = n7345;
      7'b0100000: n7444 = n7442;
      7'b0010000: n7444 = n7441;
      7'b0001000: n7444 = n7440;
      7'b0000100: n7444 = n7439;
      7'b0000010: n7444 = n7438;
      7'b0000001: n7444 = n7437;
      default: n7444 = 1'bX;
    endcase
  /*# T80_ALU.vhd:172:25 */
  assign n7445 = n7047[3:1]; // extract
  /*# T80_ALU.vhd:257:54 */
  assign n7446 = n7193[3:1]; // extract
  /*# T80_ALU.vhd:269:25 */
  assign n7447 = n7223[3:1]; // extract
  /*# T80_ALU.vhd:288:49 */
  assign n7448 = n7267[3:1]; // extract
  /*# T80_ALU.vhd:308:49 */
  assign n7449 = n7293[3:1]; // extract
  /*# T80_ALU.vhd:311:49 */
  assign n7450 = n7297[3:1]; // extract
  /*# T80_ALU.vhd:314:25 */
  assign n7451 = n7354[2:0]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7453 = n7451;
      7'b0100000: n7453 = n7450;
      7'b0010000: n7453 = n7449;
      7'b0001000: n7453 = n7448;
      7'b0000100: n7453 = n7447;
      7'b0000010: n7453 = n7446;
      7'b0000001: n7453 = n7445;
      default: n7453 = 3'bX;
    endcase
  /*# T80_ALU.vhd:172:25 */
  assign n7454 = n7047[6:4]; // extract
  /*# T80_ALU.vhd:257:54 */
  assign n7455 = n7193[6:4]; // extract
  /*# T80_ALU.vhd:268:48 */
  assign n7456 = n7219[2:0]; // extract
  /*# T80_ALU.vhd:288:49 */
  assign n7457 = n7267[6:4]; // extract
  /*# T80_ALU.vhd:308:49 */
  assign n7458 = n7293[6:4]; // extract
  /*# T80_ALU.vhd:311:49 */
  assign n7459 = n7297[6:4]; // extract
  /*# T80_ALU.vhd:314:25 */
  assign n7460 = n7354[5:3]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7462 = n7460;
      7'b0100000: n7462 = n7459;
      7'b0010000: n7462 = n7458;
      7'b0001000: n7462 = n7457;
      7'b0000100: n7462 = n7456;
      7'b0000010: n7462 = n7455;
      7'b0000001: n7462 = n7454;
      default: n7462 = 3'bX;
    endcase
  /*# T80_ALU.vhd:172:25 */
  assign n7463 = n7047[7]; // extract
  /*# T80_ALU.vhd:257:54 */
  assign n7464 = n7193[7]; // extract
  /*# T80_ALU.vhd:268:48 */
  assign n7465 = n7219[3]; // extract
  /*# T80_ALU.vhd:288:49 */
  assign n7466 = n7267[7]; // extract
  /*# T80_ALU.vhd:308:49 */
  assign n7467 = n7293[7]; // extract
  /*# T80_ALU.vhd:311:49 */
  assign n7468 = n7297[7]; // extract
  /*# T80_ALU.vhd:168:17 */
  always @*
    case (n7409)
      7'b1000000: n7470 = n7359;
      7'b0100000: n7470 = n7468;
      7'b0010000: n7470 = n7467;
      7'b0001000: n7470 = n7466;
      7'b0000100: n7470 = n7465;
      7'b0000010: n7470 = n7464;
      7'b0000001: n7470 = n7463;
      default: n7470 = 1'bX;
    endcase
  /*# T80_ALU.vhd:162:26 */
  assign n7478 = {n7470, n7462, n7453, n7444};
  /*# T80_ALU.vhd:131:16 */
  assign n7481 = {n7003, n6981, n6959};
  /*# T80_ALU.vhd:98:17 */
  assign n7482 = {n7429, n7425, n7421, n7419, n7417, n7415, n7413, n7411};
endmodule

module t80_mcode_Brtl_0_0_1_2_3_4_5_6_7
  (input  [7:0] ir,
   input  [1:0] iset,
   input  [2:0] mcycle,
   input  [7:0] f,
   input  nmicycle,
   input  intcycle,
   input  [1:0] xy_state,
   output [2:0] mcycles,
   output [2:0] tstates,
   output [1:0] prefix,
   output inc_pc,
   output inc_wz,
   output [3:0] incdec_16,
   output read_to_reg,
   output read_to_acc,
   output [3:0] set_busa_to,
   output [3:0] set_busb_to,
   output [3:0] alu_op,
   output save_alu,
   output preservec,
   output arith16,
   output [2:0] set_addr_to,
   output iorq,
   output jump,
   output jumpe,
   output jumpxy,
   output call,
   output rstp,
   output ldz,
   output ldw,
   output ldsphl,
   output [2:0] special_ld,
   output exchangedh,
   output exchangerp,
   output exchangeaf,
   output exchangers,
   output i_djnz,
   output i_cpl,
   output i_ccf,
   output i_scf,
   output i_retn,
   output i_bt,
   output i_bc,
   output i_btr,
   output i_rld,
   output i_rrd,
   output i_inrc,
   output [1:0] setwz,
   output setdi,
   output setei,
   output [1:0] imode,
   output halt,
   output noread,
   output write,
   output xybit_undoc);
  wire [2:0] n1882;
  wire [2:0] n1883;
  wire [1:0] n1884;
  wire n1886;
  wire [2:0] n1889;
  wire [2:0] n1890;
  wire [3:0] n1892;
  wire n1894;
  wire n1896;
  wire n1897;
  wire n1899;
  wire n1900;
  wire n1902;
  wire n1903;
  wire n1905;
  wire n1906;
  wire n1908;
  wire n1909;
  wire n1911;
  wire n1912;
  wire n1914;
  wire n1915;
  wire n1917;
  wire n1918;
  wire n1920;
  wire n1921;
  wire n1923;
  wire n1924;
  wire n1926;
  wire n1927;
  wire n1929;
  wire n1930;
  wire n1932;
  wire n1933;
  wire n1935;
  wire n1936;
  wire n1938;
  wire n1939;
  wire n1941;
  wire n1942;
  wire n1944;
  wire n1945;
  wire n1947;
  wire n1948;
  wire n1950;
  wire n1951;
  wire n1953;
  wire n1954;
  wire n1956;
  wire n1957;
  wire n1959;
  wire n1960;
  wire n1962;
  wire n1963;
  wire n1965;
  wire n1966;
  wire n1968;
  wire n1969;
  wire n1971;
  wire n1972;
  wire n1974;
  wire n1975;
  wire n1977;
  wire n1978;
  wire n1980;
  wire n1981;
  wire n1983;
  wire n1984;
  wire n1986;
  wire n1987;
  wire n1989;
  wire n1990;
  wire n1992;
  wire n1993;
  wire n1995;
  wire n1996;
  wire n1998;
  wire n1999;
  wire n2001;
  wire n2002;
  wire n2004;
  wire n2005;
  wire n2007;
  wire n2008;
  wire n2010;
  wire n2011;
  wire n2013;
  wire n2014;
  wire n2016;
  wire n2017;
  wire n2019;
  wire n2020;
  wire n2022;
  wire n2023;
  wire n2025;
  wire n2026;
  wire n2028;
  wire n2029;
  wire n2031;
  wire n2032;
  wire n2034;
  wire n2035;
  wire n2037;
  wire n2038;
  wire [30:0] n2039;
  wire n2041;
  reg n2044;
  reg n2047;
  reg [2:0] n2049;
  wire n2051;
  wire n2053;
  wire n2054;
  wire n2056;
  wire n2057;
  wire n2059;
  wire n2060;
  wire n2062;
  wire n2063;
  wire n2065;
  wire n2066;
  wire n2068;
  wire n2069;
  wire [30:0] n2070;
  wire n2072;
  wire n2074;
  wire [1:0] n2075;
  reg n2078;
  reg [2:0] n2080;
  reg [2:0] n2083;
  wire n2085;
  wire n2087;
  wire n2088;
  wire n2090;
  wire n2091;
  wire n2093;
  wire n2094;
  wire n2096;
  wire n2097;
  wire n2099;
  wire n2100;
  wire n2102;
  wire n2103;
  wire [30:0] n2104;
  wire n2107;
  wire n2109;
  wire [1:0] n2110;
  reg [2:0] n2112;
  reg n2114;
  reg [2:0] n2117;
  reg n2120;
  wire n2122;
  wire n2124;
  wire n2125;
  wire n2127;
  wire n2128;
  wire n2130;
  wire n2131;
  wire n2133;
  wire n2134;
  wire n2136;
  wire n2137;
  wire n2139;
  wire n2140;
  wire [30:0] n2141;
  wire n2144;
  wire n2146;
  wire [1:0] n2147;
  reg n2150;
  reg [2:0] n2152;
  reg n2154;
  reg [2:0] n2157;
  reg n2160;
  wire n2162;
  wire [30:0] n2163;
  wire n2165;
  wire n2167;
  wire [1:0] n2168;
  reg n2171;
  reg [2:0] n2174;
  wire n2176;
  wire [30:0] n2177;
  wire n2179;
  wire n2181;
  wire [1:0] n2182;
  reg n2185;
  reg [2:0] n2188;
  wire n2190;
  wire [30:0] n2191;
  wire n2193;
  wire n2195;
  wire n2197;
  wire [2:0] n2198;
  reg n2202;
  reg n2205;
  reg [2:0] n2208;
  reg n2211;
  wire n2213;
  wire [30:0] n2214;
  wire n2216;
  wire n2218;
  wire [1:0] n2219;
  reg [3:0] n2222;
  reg [2:0] n2225;
  reg [1:0] n2228;
  reg n2231;
  wire n2233;
  wire [30:0] n2234;
  wire n2236;
  wire n2238;
  wire [1:0] n2239;
  reg [3:0] n2242;
  reg [2:0] n2245;
  reg [1:0] n2248;
  reg n2251;
  wire n2253;
  wire [30:0] n2254;
  wire n2256;
  wire n2258;
  wire n2260;
  wire [2:0] n2261;
  reg n2265;
  reg [3:0] n2268;
  reg [2:0] n2271;
  reg n2274;
  reg [1:0] n2277;
  reg n2280;
  wire n2282;
  wire [30:0] n2283;
  wire n2285;
  wire [2:0] n2287;
  wire [2:0] n2289;
  wire n2292;
  wire n2294;
  wire n2296;
  wire [2:0] n2298;
  wire [2:0] n2300;
  wire n2303;
  wire n2305;
  wire [1:0] n2306;
  reg n2310;
  reg n2314;
  reg [2:0] n2316;
  reg n2318;
  wire n2320;
  wire n2322;
  wire n2323;
  wire n2325;
  wire n2326;
  wire n2328;
  wire n2329;
  wire [30:0] n2330;
  wire n2332;
  wire n2334;
  wire n2337;
  wire n2340;
  wire [3:0] n2341;
  reg n2345;
  reg n2348;
  reg n2352;
  reg [2:0] n2354;
  reg [2:0] n2358;
  reg n2361;
  reg n2364;
  wire n2366;
  wire [30:0] n2367;
  wire n2369;
  wire n2371;
  wire n2373;
  wire n2375;
  wire [3:0] n2376;
  reg n2380;
  reg n2383;
  reg [3:0] n2387;
  reg [2:0] n2391;
  reg n2394;
  reg n2397;
  reg n2401;
  wire n2403;
  wire n2405;
  wire [30:0] n2406;
  wire n2408;
  wire [3:0] n2411;
  wire [3:0] n2413;
  wire n2415;
  wire n2417;
  wire [3:0] n2420;
  wire [3:0] n2422;
  wire n2424;
  wire n2426;
  wire [2:0] n2427;
  reg [2:0] n2429;
  reg [3:0] n2433;
  reg [3:0] n2435;
  reg [2:0] n2439;
  reg n2443;
  wire n2445;
  wire n2447;
  wire n2448;
  wire n2450;
  wire n2451;
  wire n2453;
  wire n2454;
  wire [30:0] n2455;
  wire n2457;
  wire n2459;
  wire [2:0] n2461;
  wire [2:0] n2463;
  wire n2466;
  wire n2468;
  wire n2470;
  wire [2:0] n2472;
  wire [2:0] n2474;
  wire n2477;
  wire n2479;
  wire [2:0] n2480;
  reg [3:0] n2484;
  reg n2488;
  reg [2:0] n2490;
  reg n2492;
  reg [2:0] n2496;
  wire n2498;
  wire n2500;
  wire n2501;
  wire n2503;
  wire n2504;
  wire n2506;
  wire n2507;
  wire n2509;
  wire n2511;
  wire n2513;
  wire [30:0] n2514;
  wire n2516;
  wire n2518;
  wire n2520;
  wire n2522;
  wire n2524;
  wire [4:0] n2525;
  reg [2:0] n2528;
  reg [3:0] n2532;
  reg n2536;
  reg [3:0] n2540;
  reg [3:0] n2544;
  reg [2:0] n2550;
  reg n2553;
  reg n2556;
  reg n2560;
  wire n2562;
  wire n2565;
  wire n2567;
  wire n2568;
  wire n2570;
  wire n2571;
  wire n2573;
  wire n2574;
  wire n2576;
  wire n2577;
  wire n2579;
  wire n2580;
  wire n2582;
  wire n2583;
  wire n2585;
  wire n2586;
  wire n2588;
  wire n2589;
  wire n2591;
  wire n2592;
  wire n2594;
  wire n2595;
  wire n2597;
  wire n2598;
  wire n2600;
  wire n2601;
  wire n2603;
  wire n2604;
  wire n2606;
  wire n2607;
  wire n2609;
  wire n2610;
  wire n2612;
  wire n2613;
  wire n2615;
  wire n2616;
  wire n2618;
  wire n2619;
  wire n2621;
  wire n2622;
  wire n2624;
  wire n2625;
  wire n2627;
  wire n2628;
  wire n2630;
  wire n2631;
  wire n2633;
  wire n2634;
  wire n2636;
  wire n2637;
  wire n2639;
  wire n2640;
  wire n2642;
  wire n2643;
  wire n2645;
  wire n2646;
  wire n2648;
  wire n2649;
  wire n2651;
  wire n2652;
  wire n2654;
  wire n2655;
  wire n2657;
  wire n2658;
  wire n2660;
  wire n2661;
  wire n2663;
  wire n2664;
  wire n2666;
  wire n2667;
  wire n2669;
  wire n2670;
  wire n2672;
  wire n2673;
  wire n2675;
  wire n2676;
  wire n2678;
  wire n2679;
  wire n2681;
  wire n2682;
  wire n2684;
  wire n2685;
  wire n2687;
  wire n2688;
  wire n2690;
  wire n2691;
  wire n2693;
  wire n2694;
  wire n2696;
  wire n2697;
  wire n2699;
  wire n2700;
  wire n2702;
  wire n2703;
  wire n2705;
  wire n2706;
  wire n2708;
  wire n2709;
  wire n2711;
  wire n2712;
  wire n2714;
  wire n2715;
  wire n2717;
  wire n2718;
  wire n2720;
  wire n2721;
  wire n2723;
  wire n2724;
  wire n2726;
  wire n2727;
  wire n2729;
  wire n2730;
  wire [30:0] n2731;
  wire n2733;
  wire n2736;
  wire [1:0] n2737;
  reg n2740;
  reg [2:0] n2742;
  reg [2:0] n2744;
  reg n2747;
  reg [2:0] n2750;
  wire n2752;
  wire n2754;
  wire n2755;
  wire n2757;
  wire n2758;
  wire n2760;
  wire n2761;
  wire n2763;
  wire n2764;
  wire n2766;
  wire n2767;
  wire n2769;
  wire n2770;
  wire n2772;
  wire n2773;
  wire n2775;
  wire n2779;
  wire n2782;
  wire [2:0] n2784;
  wire [2:0] n2786;
  wire n2789;
  wire n2791;
  wire n2793;
  wire n2794;
  wire n2796;
  wire n2797;
  wire n2799;
  wire n2800;
  wire n2802;
  wire n2803;
  wire n2805;
  wire n2806;
  wire n2808;
  wire n2809;
  wire n2811;
  wire n2812;
  wire n2814;
  wire n2816;
  wire n2817;
  wire n2819;
  wire n2820;
  wire n2822;
  wire n2823;
  wire n2825;
  wire n2826;
  wire n2828;
  wire n2829;
  wire n2831;
  wire n2832;
  wire [30:0] n2833;
  wire n2835;
  wire n2837;
  wire n2839;
  wire [2:0] n2840;
  reg [2:0] n2842;
  reg n2845;
  reg [2:0] n2847;
  reg [3:0] n2850;
  reg [3:0] n2852;
  reg n2855;
  reg n2858;
  reg [2:0] n2862;
  reg n2865;
  wire n2867;
  wire n2869;
  wire n2871;
  wire n2872;
  wire n2874;
  wire n2875;
  wire n2877;
  wire n2878;
  wire n2880;
  wire n2881;
  wire n2883;
  wire n2884;
  wire n2886;
  wire n2887;
  wire [30:0] n2888;
  wire n2890;
  wire n2892;
  wire n2894;
  wire [2:0] n2895;
  reg [2:0] n2897;
  reg n2900;
  reg [2:0] n2902;
  reg [3:0] n2905;
  reg [3:0] n2907;
  reg n2910;
  reg n2913;
  reg [2:0] n2917;
  reg n2920;
  wire n2922;
  wire n2925;
  wire n2927;
  wire n2929;
  wire n2931;
  wire [30:0] n2932;
  wire n2934;
  wire n2936;
  wire n2938;
  wire [2:0] n2939;
  reg [2:0] n2941;
  reg [3:0] n2945;
  reg [3:0] n2949;
  reg [2:0] n2953;
  reg n2957;
  wire [30:0] n2958;
  wire n2960;
  wire n2962;
  wire n2964;
  wire n2966;
  wire n2968;
  wire [4:0] n2969;
  reg [2:0] n2971;
  reg n2974;
  reg [3:0] n2978;
  reg [3:0] n2982;
  reg [2:0] n2986;
  reg n2989;
  reg n2993;
  reg n2997;
  wire [2:0] n3000;
  wire [2:0] n3001;
  wire n3003;
  wire [3:0] n3005;
  wire [3:0] n3007;
  wire [2:0] n3009;
  wire n3011;
  wire n3013;
  wire n3015;
  wire [2:0] n3017;
  wire [2:0] n3018;
  wire n3020;
  wire [3:0] n3021;
  wire [3:0] n3022;
  wire [2:0] n3023;
  wire n3025;
  wire n3027;
  wire n3028;
  wire n3030;
  wire n3032;
  wire n3034;
  wire n3036;
  wire [30:0] n3037;
  wire [1:0] n3039;
  wire [30:0] n3040;
  wire [1:0] n3041;
  wire n3044;
  wire n3046;
  wire n3047;
  wire n3049;
  wire n3050;
  reg n3052;
  reg [1:0] n3054;
  reg n3057;
  wire n3059;
  wire [1:0] n3061;
  wire [30:0] n3062;
  wire [1:0] n3063;
  wire n3065;
  wire n3067;
  wire n3068;
  wire n3070;
  wire n3071;
  reg n3074;
  reg [1:0] n3076;
  reg n3079;
  wire n3081;
  wire [1:0] n3082;
  reg [2:0] n3084;
  reg n3088;
  reg [2:0] n3090;
  reg n3092;
  reg [1:0] n3094;
  reg n3096;
  reg [3:0] n3099;
  reg n3103;
  reg n3107;
  reg [1:0] n3110;
  reg n3114;
  wire n3116;
  wire n3118;
  wire n3119;
  wire n3121;
  wire n3122;
  wire n3124;
  wire n3125;
  wire n3128;
  wire n3130;
  wire n3131;
  wire n3133;
  wire n3134;
  wire n3136;
  wire n3137;
  wire n3140;
  wire n3142;
  wire n3143;
  wire n3145;
  wire n3146;
  wire n3148;
  wire n3149;
  wire n3152;
  wire n3154;
  wire n3155;
  wire n3157;
  wire n3158;
  wire n3160;
  wire n3161;
  wire [30:0] n3162;
  wire n3164;
  wire n3166;
  wire [1:0] n3167;
  reg n3171;
  reg n3174;
  reg n3177;
  reg n3180;
  wire n3182;
  wire [30:0] n3184;
  wire n3186;
  wire [2:0] n3188;
  wire n3193;
  wire n3194;
  wire n3196;
  wire n3197;
  wire n3199;
  wire n3200;
  wire n3201;
  wire n3203;
  wire n3204;
  wire n3206;
  wire n3207;
  wire n3208;
  wire n3210;
  wire n3211;
  wire n3213;
  wire n3214;
  wire n3215;
  wire n3217;
  wire n3218;
  wire n3220;
  wire [7:0] n3221;
  reg n3223;
  wire n3226;
  wire n3228;
  wire [1:0] n3229;
  reg n3233;
  reg n3235;
  reg n3238;
  reg n3241;
  wire n3243;
  wire n3245;
  wire n3246;
  wire n3248;
  wire n3249;
  wire n3251;
  wire n3252;
  wire n3254;
  wire n3255;
  wire n3257;
  wire n3258;
  wire n3260;
  wire n3261;
  wire n3263;
  wire n3264;
  wire [30:0] n3265;
  wire n3267;
  wire n3269;
  wire [1:0] n3270;
  reg [2:0] n3272;
  reg n3275;
  reg n3278;
  reg n3281;
  wire n3283;
  wire [30:0] n3284;
  wire n3285;
  wire n3286;
  wire [2:0] n3289;
  wire n3291;
  wire n3293;
  wire [1:0] n3294;
  reg [2:0] n3296;
  reg [2:0] n3299;
  reg n3302;
  reg n3305;
  reg n3308;
  wire n3310;
  wire [30:0] n3311;
  wire n3312;
  wire [2:0] n3315;
  wire n3317;
  wire n3319;
  wire [1:0] n3320;
  reg [2:0] n3322;
  reg [2:0] n3325;
  reg n3328;
  reg n3331;
  reg n3334;
  wire n3336;
  wire [30:0] n3337;
  wire n3338;
  wire n3339;
  wire [2:0] n3342;
  wire n3344;
  wire n3346;
  wire [1:0] n3347;
  reg [2:0] n3349;
  reg [2:0] n3352;
  reg n3355;
  reg n3358;
  reg n3361;
  wire n3363;
  wire [30:0] n3364;
  wire n3365;
  wire [2:0] n3368;
  wire n3370;
  wire n3372;
  wire [1:0] n3373;
  reg [2:0] n3375;
  reg [2:0] n3378;
  reg n3381;
  reg n3384;
  reg n3387;
  wire n3389;
  wire n3391;
  wire [30:0] n3392;
  wire n3395;
  wire n3397;
  wire n3399;
  wire [2:0] n3400;
  reg [2:0] n3403;
  reg n3406;
  reg n3409;
  reg [2:0] n3411;
  reg [3:0] n3414;
  reg [3:0] n3416;
  reg n3419;
  reg n3422;
  reg n3426;
  reg n3429;
  wire n3431;
  wire [30:0] n3432;
  wire n3434;
  wire n3436;
  wire n3438;
  wire n3440;
  wire [3:0] n3441;
  reg [2:0] n3443;
  reg n3447;
  reg [3:0] n3451;
  reg [3:0] n3455;
  reg [2:0] n3459;
  reg n3462;
  reg n3465;
  reg n3468;
  reg n3472;
  wire n3474;
  wire [30:0] n3477;
  wire n3479;
  wire [2:0] n3481;
  wire n3486;
  wire n3487;
  wire n3489;
  wire n3490;
  wire n3492;
  wire n3493;
  wire n3494;
  wire n3496;
  wire n3497;
  wire n3499;
  wire n3500;
  wire n3501;
  wire n3503;
  wire n3504;
  wire n3506;
  wire n3507;
  wire n3508;
  wire n3510;
  wire n3511;
  wire n3513;
  wire [7:0] n3514;
  reg n3516;
  wire [2:0] n3519;
  wire [2:0] n3521;
  wire [3:0] n3524;
  wire [3:0] n3527;
  wire [2:0] n3530;
  wire n3532;
  wire n3534;
  wire n3536;
  wire [3:0] n3537;
  reg [2:0] n3539;
  reg [2:0] n3541;
  reg n3545;
  reg [3:0] n3548;
  reg [3:0] n3551;
  reg [2:0] n3554;
  reg n3557;
  reg n3560;
  reg n3563;
  reg n3567;
  wire n3569;
  wire n3571;
  wire n3572;
  wire n3574;
  wire n3575;
  wire n3577;
  wire n3578;
  wire n3580;
  wire n3581;
  wire n3583;
  wire n3584;
  wire n3586;
  wire n3587;
  wire n3589;
  wire n3590;
  wire [30:0] n3591;
  wire n3593;
  wire n3595;
  wire n3597;
  wire [2:0] n3598;
  reg [3:0] n3602;
  reg [2:0] n3606;
  reg n3609;
  reg n3612;
  wire n3614;
  wire [30:0] n3616;
  wire [2:0] n3618;
  wire n3623;
  wire n3624;
  wire n3626;
  wire n3627;
  wire n3629;
  wire n3630;
  wire n3631;
  wire n3633;
  wire n3634;
  wire n3636;
  wire n3637;
  wire n3638;
  wire n3640;
  wire n3641;
  wire n3643;
  wire n3644;
  wire n3645;
  wire n3647;
  wire n3648;
  wire n3650;
  wire [7:0] n3651;
  reg n3653;
  wire [2:0] n3656;
  wire [2:0] n3659;
  wire n3661;
  wire n3663;
  wire n3665;
  wire [2:0] n3666;
  reg [2:0] n3668;
  reg [2:0] n3671;
  reg [3:0] n3675;
  reg [2:0] n3678;
  reg n3681;
  reg n3684;
  wire n3686;
  wire n3688;
  wire n3689;
  wire n3691;
  wire n3692;
  wire n3694;
  wire n3695;
  wire n3697;
  wire n3698;
  wire n3700;
  wire n3701;
  wire n3703;
  wire n3704;
  wire n3706;
  wire n3707;
  wire [30:0] n3708;
  wire n3710;
  wire n3712;
  wire n3714;
  wire [2:0] n3715;
  reg [2:0] n3717;
  reg [3:0] n3721;
  reg [3:0] n3725;
  reg [2:0] n3729;
  reg n3732;
  reg n3736;
  wire n3738;
  wire n3740;
  wire n3741;
  wire n3743;
  wire n3744;
  wire n3746;
  wire n3747;
  wire n3749;
  wire n3750;
  wire n3752;
  wire n3753;
  wire n3755;
  wire n3756;
  wire n3758;
  wire n3759;
  wire [30:0] n3760;
  wire n3762;
  wire n3764;
  wire [1:0] n3765;
  reg n3768;
  reg n3771;
  reg [2:0] n3774;
  reg n3777;
  wire n3779;
  wire [30:0] n3780;
  wire n3782;
  wire n3784;
  wire [1:0] n3785;
  reg n3788;
  reg [3:0] n3791;
  reg [2:0] n3794;
  reg n3797;
  reg n3800;
  wire n3802;
  wire n3804;
  wire n3806;
  wire n3808;
  wire n3810;
  wire n3811;
  wire [58:0] n3812;
  reg [2:0] n3845;
  reg [2:0] n3850;
  reg [1:0] n3856;
  reg n3859;
  reg n3862;
  wire [1:0] n3863;
  wire [1:0] n3864;
  wire [1:0] n3865;
  wire [1:0] n3866;
  wire [1:0] n3867;
  wire [1:0] n3868;
  wire [1:0] n3869;
  wire [1:0] n3870;
  wire [1:0] n3871;
  reg [1:0] n3874;
  wire [1:0] n3875;
  wire [1:0] n3876;
  wire [1:0] n3877;
  wire [1:0] n3878;
  wire [1:0] n3879;
  wire [1:0] n3880;
  wire [1:0] n3881;
  wire [1:0] n3882;
  wire [1:0] n3883;
  reg [1:0] n3886;
  reg n3895;
  reg n3898;
  wire [2:0] n3899;
  reg [2:0] n3902;
  wire n3903;
  reg n3906;
  wire n3907;
  wire n3908;
  wire n3909;
  wire n3910;
  wire n3911;
  wire n3912;
  wire n3913;
  wire n3914;
  wire n3915;
  wire n3916;
  wire n3917;
  wire n3918;
  wire n3920;
  wire n3922;
  wire n3923;
  wire n3924;
  wire n3925;
  wire n3926;
  wire n3927;
  wire n3928;
  reg n3931;
  wire [1:0] n3932;
  wire [1:0] n3933;
  wire [1:0] n3934;
  wire [1:0] n3935;
  wire [1:0] n3936;
  wire [1:0] n3937;
  wire [1:0] n3938;
  wire [1:0] n3939;
  wire [1:0] n3940;
  wire [1:0] n3941;
  wire [1:0] n3942;
  wire [1:0] n3943;
  wire [1:0] n3945;
  wire [1:0] n3947;
  wire [1:0] n3948;
  wire [1:0] n3949;
  wire [1:0] n3950;
  wire [1:0] n3951;
  wire [1:0] n3952;
  wire [1:0] n3953;
  reg [1:0] n3956;
  wire n3957;
  wire n3958;
  wire n3959;
  wire n3960;
  wire n3961;
  wire n3962;
  wire n3964;
  wire n3966;
  wire n3967;
  wire n3968;
  wire n3969;
  wire n3970;
  wire n3971;
  wire n3972;
  reg n3975;
  reg [3:0] n3981;
  reg n3989;
  reg n3994;
  reg n3997;
  reg [2:0] n4000;
  reg n4003;
  reg n4006;
  reg n4009;
  reg n4013;
  reg n4016;
  reg n4019;
  reg n4022;
  reg n4025;
  reg n4029;
  reg n4033;
  reg n4037;
  reg n4041;
  reg n4045;
  reg n4048;
  reg n4052;
  reg n4056;
  reg n4060;
  reg [1:0] n4063;
  reg n4067;
  reg n4071;
  reg n4075;
  reg n4078;
  reg n4081;
  wire n4083;
  wire [2:0] n4084;
  wire [2:0] n4085;
  wire n4087;
  wire n4089;
  wire n4092;
  wire [3:0] n4094;
  wire n4097;
  wire [30:0] n4098;
  wire n4100;
  wire n4102;
  wire n4103;
  wire n4105;
  wire n4107;
  wire [2:0] n4108;
  reg [2:0] n4110;
  reg n4113;
  reg [3:0] n4115;
  reg n4118;
  reg [2:0] n4122;
  reg n4125;
  wire [2:0] n4128;
  wire [2:0] n4129;
  wire n4130;
  wire [3:0] n4131;
  wire n4132;
  wire [2:0] n4134;
  wire n4136;
  wire n4139;
  wire n4141;
  wire n4143;
  wire n4144;
  wire n4146;
  wire n4147;
  wire n4149;
  wire n4150;
  wire n4152;
  wire n4153;
  wire n4155;
  wire n4156;
  wire n4158;
  wire n4159;
  wire n4161;
  wire n4162;
  wire n4164;
  wire n4165;
  wire n4167;
  wire n4168;
  wire n4170;
  wire n4171;
  wire n4173;
  wire n4174;
  wire n4176;
  wire n4177;
  wire n4179;
  wire n4180;
  wire n4182;
  wire n4183;
  wire n4185;
  wire n4186;
  wire n4188;
  wire n4189;
  wire n4191;
  wire n4192;
  wire n4194;
  wire n4195;
  wire n4197;
  wire n4198;
  wire n4200;
  wire n4201;
  wire n4203;
  wire n4204;
  wire n4206;
  wire n4207;
  wire n4209;
  wire n4210;
  wire n4212;
  wire n4213;
  wire n4215;
  wire n4216;
  wire n4218;
  wire n4219;
  wire n4221;
  wire n4222;
  wire n4224;
  wire n4225;
  wire n4227;
  wire n4228;
  wire n4230;
  wire n4231;
  wire n4233;
  wire n4234;
  wire n4236;
  wire n4237;
  wire n4239;
  wire n4240;
  wire n4242;
  wire n4243;
  wire n4245;
  wire n4246;
  wire n4248;
  wire n4249;
  wire n4251;
  wire n4252;
  wire n4254;
  wire n4255;
  wire n4257;
  wire n4258;
  wire n4260;
  wire n4261;
  wire n4263;
  wire n4264;
  wire n4266;
  wire n4267;
  wire n4269;
  wire n4270;
  wire n4272;
  wire n4273;
  wire n4275;
  wire n4276;
  wire n4278;
  wire n4279;
  wire n4281;
  wire n4282;
  wire n4284;
  wire n4285;
  wire n4287;
  wire n4288;
  wire n4290;
  wire n4291;
  wire n4293;
  wire n4294;
  wire n4296;
  wire n4297;
  wire n4299;
  wire n4300;
  wire n4302;
  wire n4303;
  wire n4305;
  wire n4306;
  wire [30:0] n4307;
  wire n4309;
  wire n4311;
  wire n4312;
  wire n4314;
  wire n4316;
  wire [2:0] n4317;
  reg [2:0] n4319;
  reg n4322;
  reg [3:0] n4324;
  reg n4327;
  reg [2:0] n4331;
  reg n4334;
  wire n4336;
  wire n4338;
  wire n4339;
  wire n4341;
  wire n4342;
  wire n4344;
  wire n4345;
  wire n4347;
  wire n4348;
  wire n4350;
  wire n4351;
  wire n4353;
  wire n4354;
  wire n4356;
  wire n4357;
  wire n4359;
  wire n4361;
  wire [2:0] n4362;
  wire [2:0] n4363;
  wire [3:0] n4365;
  wire [30:0] n4366;
  wire n4368;
  wire n4370;
  wire n4371;
  wire n4373;
  wire [1:0] n4374;
  reg [2:0] n4376;
  reg [3:0] n4378;
  reg [2:0] n4381;
  wire [2:0] n4384;
  wire [2:0] n4385;
  wire n4386;
  wire [3:0] n4387;
  wire [2:0] n4389;
  wire n4392;
  wire n4394;
  wire n4396;
  wire n4397;
  wire n4399;
  wire n4400;
  wire n4402;
  wire n4403;
  wire n4405;
  wire n4406;
  wire n4408;
  wire n4409;
  wire n4411;
  wire n4412;
  wire n4414;
  wire n4415;
  wire n4417;
  wire n4418;
  wire n4420;
  wire n4421;
  wire n4423;
  wire n4424;
  wire n4426;
  wire n4427;
  wire n4429;
  wire n4430;
  wire n4432;
  wire n4433;
  wire n4435;
  wire n4436;
  wire n4438;
  wire n4439;
  wire n4441;
  wire n4442;
  wire n4444;
  wire n4445;
  wire n4447;
  wire n4448;
  wire n4450;
  wire n4451;
  wire n4453;
  wire n4454;
  wire n4456;
  wire n4457;
  wire n4459;
  wire n4460;
  wire n4462;
  wire n4463;
  wire n4465;
  wire n4466;
  wire n4468;
  wire n4469;
  wire n4471;
  wire n4472;
  wire n4474;
  wire n4475;
  wire n4477;
  wire n4478;
  wire n4480;
  wire n4481;
  wire n4483;
  wire n4484;
  wire n4486;
  wire n4487;
  wire n4489;
  wire n4490;
  wire n4492;
  wire n4493;
  wire n4495;
  wire n4496;
  wire n4498;
  wire n4499;
  wire n4501;
  wire n4502;
  wire n4504;
  wire n4505;
  wire n4507;
  wire n4508;
  wire n4510;
  wire n4511;
  wire n4513;
  wire n4514;
  wire n4516;
  wire n4517;
  wire n4519;
  wire n4520;
  wire n4522;
  wire n4523;
  wire n4525;
  wire n4526;
  wire n4528;
  wire n4529;
  wire n4531;
  wire n4532;
  wire n4534;
  wire n4535;
  wire n4537;
  wire n4538;
  wire n4540;
  wire n4541;
  wire n4543;
  wire n4544;
  wire n4546;
  wire n4547;
  wire n4549;
  wire n4550;
  wire n4552;
  wire n4553;
  wire n4555;
  wire n4556;
  wire n4558;
  wire n4559;
  wire [30:0] n4560;
  wire n4562;
  wire n4564;
  wire n4565;
  wire n4567;
  wire [1:0] n4568;
  reg [2:0] n4570;
  reg [3:0] n4572;
  reg [2:0] n4575;
  wire n4577;
  wire n4579;
  wire n4580;
  wire n4582;
  wire n4583;
  wire n4585;
  wire n4586;
  wire n4588;
  wire n4589;
  wire n4591;
  wire n4592;
  wire n4594;
  wire n4595;
  wire n4597;
  wire n4598;
  wire n4600;
  wire n4602;
  wire n4605;
  wire [3:0] n4607;
  wire n4610;
  wire [30:0] n4611;
  wire n4613;
  wire n4615;
  wire n4616;
  wire n4618;
  wire n4620;
  wire [2:0] n4621;
  reg [2:0] n4623;
  reg n4626;
  reg [3:0] n4628;
  reg n4631;
  reg [2:0] n4635;
  reg n4638;
  wire [2:0] n4641;
  wire [2:0] n4642;
  wire n4643;
  wire [3:0] n4644;
  wire n4645;
  wire [2:0] n4647;
  wire n4649;
  wire n4652;
  wire n4654;
  wire n4656;
  wire n4657;
  wire n4659;
  wire n4660;
  wire n4662;
  wire n4663;
  wire n4665;
  wire n4666;
  wire n4668;
  wire n4669;
  wire n4671;
  wire n4672;
  wire n4674;
  wire n4675;
  wire n4677;
  wire n4678;
  wire n4680;
  wire n4681;
  wire n4683;
  wire n4684;
  wire n4686;
  wire n4687;
  wire n4689;
  wire n4690;
  wire n4692;
  wire n4693;
  wire n4695;
  wire n4696;
  wire n4698;
  wire n4699;
  wire n4701;
  wire n4702;
  wire n4704;
  wire n4705;
  wire n4707;
  wire n4708;
  wire n4710;
  wire n4711;
  wire n4713;
  wire n4714;
  wire n4716;
  wire n4717;
  wire n4719;
  wire n4720;
  wire n4722;
  wire n4723;
  wire n4725;
  wire n4726;
  wire n4728;
  wire n4729;
  wire n4731;
  wire n4732;
  wire n4734;
  wire n4735;
  wire n4737;
  wire n4738;
  wire n4740;
  wire n4741;
  wire n4743;
  wire n4744;
  wire n4746;
  wire n4747;
  wire n4749;
  wire n4750;
  wire n4752;
  wire n4753;
  wire n4755;
  wire n4756;
  wire n4758;
  wire n4759;
  wire n4761;
  wire n4762;
  wire n4764;
  wire n4765;
  wire n4767;
  wire n4768;
  wire n4770;
  wire n4771;
  wire n4773;
  wire n4774;
  wire n4776;
  wire n4777;
  wire n4779;
  wire n4780;
  wire n4782;
  wire n4783;
  wire n4785;
  wire n4786;
  wire n4788;
  wire n4789;
  wire n4791;
  wire n4792;
  wire n4794;
  wire n4795;
  wire n4797;
  wire n4798;
  wire n4800;
  wire n4801;
  wire n4803;
  wire n4804;
  wire n4806;
  wire n4807;
  wire n4809;
  wire n4810;
  wire n4812;
  wire n4813;
  wire n4815;
  wire n4816;
  wire n4818;
  wire n4819;
  wire [30:0] n4820;
  wire n4822;
  wire n4824;
  wire n4825;
  wire n4827;
  wire n4829;
  wire [2:0] n4830;
  reg [2:0] n4832;
  reg n4835;
  reg [3:0] n4837;
  reg n4840;
  reg [2:0] n4844;
  reg n4847;
  wire n4849;
  wire n4851;
  wire n4852;
  wire n4854;
  wire n4855;
  wire n4857;
  wire n4858;
  wire n4860;
  wire n4861;
  wire n4863;
  wire n4864;
  wire n4866;
  wire n4867;
  wire n4869;
  wire n4870;
  wire n4872;
  wire n4874;
  wire n4877;
  wire [3:0] n4879;
  wire n4882;
  wire [30:0] n4883;
  wire n4885;
  wire n4887;
  wire n4888;
  wire n4890;
  wire n4892;
  wire [2:0] n4893;
  reg [2:0] n4895;
  reg n4898;
  reg [3:0] n4900;
  reg n4903;
  reg [2:0] n4907;
  reg n4910;
  wire [2:0] n4913;
  wire [2:0] n4914;
  wire n4915;
  wire [3:0] n4916;
  wire n4917;
  wire [2:0] n4919;
  wire n4921;
  wire n4924;
  wire n4926;
  wire n4928;
  wire n4929;
  wire n4931;
  wire n4932;
  wire n4934;
  wire n4935;
  wire n4937;
  wire n4938;
  wire n4940;
  wire n4941;
  wire n4943;
  wire n4944;
  wire n4946;
  wire n4947;
  wire n4949;
  wire n4950;
  wire n4952;
  wire n4953;
  wire n4955;
  wire n4956;
  wire n4958;
  wire n4959;
  wire n4961;
  wire n4962;
  wire n4964;
  wire n4965;
  wire n4967;
  wire n4968;
  wire n4970;
  wire n4971;
  wire n4973;
  wire n4974;
  wire n4976;
  wire n4977;
  wire n4979;
  wire n4980;
  wire n4982;
  wire n4983;
  wire n4985;
  wire n4986;
  wire n4988;
  wire n4989;
  wire n4991;
  wire n4992;
  wire n4994;
  wire n4995;
  wire n4997;
  wire n4998;
  wire n5000;
  wire n5001;
  wire n5003;
  wire n5004;
  wire n5006;
  wire n5007;
  wire n5009;
  wire n5010;
  wire n5012;
  wire n5013;
  wire n5015;
  wire n5016;
  wire n5018;
  wire n5019;
  wire n5021;
  wire n5022;
  wire n5024;
  wire n5025;
  wire n5027;
  wire n5028;
  wire n5030;
  wire n5031;
  wire n5033;
  wire n5034;
  wire n5036;
  wire n5037;
  wire n5039;
  wire n5040;
  wire n5042;
  wire n5043;
  wire n5045;
  wire n5046;
  wire n5048;
  wire n5049;
  wire n5051;
  wire n5052;
  wire n5054;
  wire n5055;
  wire n5057;
  wire n5058;
  wire n5060;
  wire n5061;
  wire n5063;
  wire n5064;
  wire n5066;
  wire n5067;
  wire n5069;
  wire n5070;
  wire n5072;
  wire n5073;
  wire n5075;
  wire n5076;
  wire n5078;
  wire n5079;
  wire n5081;
  wire n5082;
  wire n5084;
  wire n5085;
  wire n5087;
  wire n5088;
  wire n5090;
  wire n5091;
  wire [30:0] n5092;
  wire n5094;
  wire n5096;
  wire n5097;
  wire n5099;
  wire n5101;
  wire [2:0] n5102;
  reg [2:0] n5104;
  reg n5107;
  reg [3:0] n5109;
  reg n5112;
  reg [2:0] n5116;
  reg n5119;
  wire n5121;
  wire n5123;
  wire n5124;
  wire n5126;
  wire n5127;
  wire n5129;
  wire n5130;
  wire n5132;
  wire n5133;
  wire n5135;
  wire n5136;
  wire n5138;
  wire n5139;
  wire n5141;
  wire n5142;
  wire [7:0] n5143;
  reg [2:0] n5149;
  reg [2:0] n5151;
  reg n5154;
  reg [2:0] n5156;
  reg [3:0] n5158;
  reg n5161;
  reg [2:0] n5163;
  reg n5166;
  reg n5169;
  wire n5171;
  wire n5173;
  wire n5175;
  wire n5176;
  wire n5178;
  wire n5179;
  wire n5181;
  wire n5182;
  wire n5184;
  wire n5185;
  wire n5187;
  wire n5188;
  wire n5190;
  wire n5191;
  wire n5193;
  wire n5194;
  wire n5196;
  wire n5197;
  wire n5199;
  wire n5200;
  wire n5202;
  wire n5203;
  wire n5205;
  wire n5206;
  wire n5208;
  wire n5209;
  wire n5211;
  wire n5212;
  wire n5214;
  wire n5215;
  wire n5217;
  wire n5218;
  wire n5220;
  wire n5221;
  wire n5223;
  wire n5224;
  wire n5226;
  wire n5227;
  wire n5229;
  wire n5230;
  wire n5232;
  wire n5233;
  wire n5235;
  wire n5236;
  wire n5238;
  wire n5239;
  wire n5241;
  wire n5242;
  wire n5244;
  wire n5245;
  wire n5247;
  wire n5248;
  wire n5250;
  wire n5251;
  wire n5253;
  wire n5254;
  wire n5256;
  wire n5257;
  wire n5259;
  wire n5260;
  wire n5262;
  wire n5263;
  wire n5265;
  wire n5266;
  wire n5268;
  wire n5269;
  wire n5271;
  wire n5272;
  wire n5274;
  wire n5275;
  wire n5277;
  wire n5278;
  wire n5280;
  wire n5281;
  wire n5283;
  wire n5284;
  wire n5286;
  wire n5287;
  wire n5289;
  wire n5290;
  wire n5292;
  wire n5293;
  wire n5295;
  wire n5296;
  wire n5298;
  wire n5299;
  wire n5301;
  wire n5302;
  wire n5304;
  wire n5305;
  wire n5307;
  wire n5308;
  wire n5310;
  wire n5311;
  wire n5313;
  wire n5314;
  wire n5316;
  wire n5317;
  wire n5319;
  wire n5320;
  wire n5322;
  wire n5323;
  wire n5325;
  wire n5326;
  wire n5328;
  wire n5329;
  wire n5331;
  wire n5332;
  wire n5334;
  wire n5335;
  wire n5337;
  wire n5338;
  wire n5340;
  wire n5341;
  wire n5343;
  wire n5344;
  wire n5346;
  wire n5347;
  wire n5349;
  wire n5350;
  wire n5352;
  wire n5353;
  wire n5355;
  wire n5356;
  wire n5358;
  wire n5359;
  wire n5361;
  wire n5362;
  wire n5364;
  wire n5365;
  wire n5367;
  wire n5368;
  wire n5370;
  wire n5371;
  wire n5373;
  wire n5374;
  wire n5376;
  wire n5377;
  wire n5379;
  wire n5380;
  wire n5382;
  wire n5383;
  wire n5385;
  wire n5386;
  wire n5388;
  wire n5389;
  wire n5391;
  wire n5392;
  wire n5394;
  wire n5395;
  wire n5397;
  wire n5398;
  wire n5400;
  wire n5401;
  wire n5403;
  wire n5404;
  wire n5406;
  wire n5407;
  wire n5409;
  wire n5410;
  wire n5412;
  wire n5413;
  wire n5415;
  wire n5416;
  wire n5418;
  wire n5419;
  wire n5421;
  wire n5422;
  wire n5424;
  wire n5425;
  wire n5427;
  wire n5428;
  wire n5430;
  wire n5431;
  wire n5433;
  wire n5434;
  wire n5436;
  wire n5437;
  wire n5439;
  wire n5440;
  wire n5442;
  wire n5443;
  wire n5445;
  wire n5446;
  wire n5448;
  wire n5449;
  wire n5451;
  wire n5452;
  wire n5454;
  wire n5455;
  wire n5457;
  wire n5458;
  wire n5460;
  wire n5461;
  wire n5463;
  wire n5464;
  wire n5466;
  wire n5467;
  wire n5469;
  wire n5470;
  wire n5472;
  wire n5473;
  wire n5475;
  wire n5476;
  wire n5478;
  wire n5479;
  wire n5481;
  wire n5482;
  wire n5484;
  wire n5485;
  wire n5487;
  wire n5488;
  wire n5490;
  wire n5491;
  wire n5493;
  wire n5494;
  wire n5496;
  wire n5497;
  wire n5499;
  wire n5500;
  wire n5502;
  wire n5503;
  wire n5505;
  wire n5506;
  wire n5508;
  wire n5509;
  wire n5511;
  wire n5512;
  wire n5514;
  wire n5515;
  wire n5517;
  wire n5518;
  wire n5520;
  wire n5521;
  wire n5523;
  wire n5524;
  wire n5526;
  wire n5527;
  wire n5529;
  wire n5530;
  wire n5532;
  wire n5533;
  wire n5535;
  wire n5536;
  wire n5538;
  wire n5539;
  wire n5541;
  wire n5542;
  wire n5544;
  wire n5545;
  wire n5547;
  wire n5548;
  wire n5550;
  wire n5551;
  wire n5553;
  wire n5554;
  wire n5556;
  wire n5557;
  wire n5559;
  wire n5560;
  wire n5562;
  wire n5563;
  wire n5565;
  wire n5566;
  wire n5568;
  wire n5569;
  wire n5571;
  wire n5572;
  wire n5574;
  wire n5575;
  wire n5577;
  wire n5578;
  wire n5580;
  wire n5581;
  wire n5583;
  wire n5584;
  wire n5586;
  wire n5587;
  wire n5589;
  wire n5590;
  wire n5592;
  wire n5593;
  wire n5595;
  wire n5596;
  wire n5598;
  wire n5599;
  wire n5601;
  wire n5602;
  wire n5604;
  wire n5605;
  wire n5607;
  wire n5608;
  wire n5610;
  wire n5611;
  wire n5613;
  wire n5614;
  wire n5616;
  wire n5617;
  wire n5619;
  wire n5620;
  wire n5622;
  wire n5623;
  wire n5625;
  wire n5626;
  wire n5628;
  wire n5629;
  wire n5631;
  wire n5632;
  wire n5634;
  wire n5635;
  wire n5637;
  wire n5638;
  wire n5640;
  wire n5641;
  wire n5643;
  wire n5644;
  wire n5646;
  wire n5647;
  wire n5649;
  wire n5650;
  wire n5652;
  wire n5653;
  wire n5655;
  wire n5656;
  wire n5658;
  wire n5659;
  wire n5661;
  wire n5662;
  wire n5664;
  wire n5665;
  wire n5667;
  wire n5668;
  wire n5670;
  wire n5671;
  wire n5673;
  wire n5674;
  wire n5676;
  wire n5677;
  wire n5679;
  wire n5680;
  wire n5682;
  wire n5683;
  wire n5685;
  wire n5686;
  wire n5688;
  wire n5689;
  wire n5691;
  wire n5692;
  wire n5694;
  wire n5695;
  wire n5697;
  wire n5698;
  wire n5700;
  wire n5702;
  wire n5703;
  wire n5705;
  wire n5707;
  wire n5709;
  wire n5711;
  wire [30:0] n5712;
  wire n5714;
  wire n5716;
  wire [1:0] n5717;
  wire n5719;
  wire [1:0] n5720;
  wire [2:0] n5722;
  wire [2:0] n5724;
  wire n5727;
  wire n5729;
  wire [1:0] n5730;
  wire n5732;
  wire [1:0] n5733;
  wire [2:0] n5735;
  wire [2:0] n5737;
  wire n5740;
  wire n5742;
  wire [3:0] n5743;
  reg n5747;
  reg n5750;
  reg n5754;
  reg [2:0] n5756;
  reg n5758;
  reg [2:0] n5762;
  reg n5765;
  reg n5768;
  wire n5770;
  wire n5772;
  wire n5773;
  wire n5775;
  wire n5776;
  wire n5778;
  wire n5779;
  wire [30:0] n5780;
  wire n5782;
  wire [1:0] n5783;
  wire n5785;
  wire [1:0] n5786;
  wire [3:0] n5789;
  wire [3:0] n5791;
  wire n5793;
  wire [1:0] n5794;
  wire n5796;
  wire [1:0] n5797;
  wire [3:0] n5800;
  wire [3:0] n5802;
  wire n5804;
  wire n5806;
  wire [3:0] n5807;
  reg n5811;
  reg n5814;
  reg [3:0] n5816;
  reg [2:0] n5820;
  reg n5823;
  reg n5826;
  reg n5830;
  wire n5832;
  wire n5834;
  wire n5835;
  wire n5837;
  wire n5838;
  wire n5840;
  wire n5841;
  wire [30:0] n5842;
  wire n5844;
  wire n5846;
  wire n5847;
  wire [3:0] n5850;
  wire n5852;
  wire n5853;
  wire n5854;
  wire [3:0] n5857;
  wire n5859;
  wire n5861;
  wire [3:0] n5862;
  reg [2:0] n5865;
  reg [3:0] n5868;
  reg [2:0] n5870;
  reg [3:0] n5873;
  reg [3:0] n5875;
  reg [2:0] n5879;
  reg n5882;
  reg n5885;
  reg n5888;
  wire n5890;
  wire n5892;
  wire n5893;
  wire n5895;
  wire n5896;
  wire n5898;
  wire n5899;
  wire [30:0] n5900;
  wire n5902;
  wire n5904;
  wire n5905;
  wire [3:0] n5908;
  wire n5910;
  wire n5912;
  wire n5914;
  wire [3:0] n5915;
  reg [2:0] n5918;
  reg [3:0] n5921;
  reg [2:0] n5923;
  reg [3:0] n5926;
  reg [3:0] n5928;
  reg n5931;
  reg n5934;
  reg [2:0] n5937;
  reg n5940;
  reg n5944;
  wire n5946;
  wire n5948;
  wire n5949;
  wire n5951;
  wire n5952;
  wire n5954;
  wire n5955;
  wire n5957;
  wire n5959;
  wire n5960;
  wire n5962;
  wire n5963;
  wire n5965;
  wire n5966;
  wire n5968;
  wire n5969;
  wire n5971;
  wire n5972;
  wire n5974;
  wire n5975;
  wire n5977;
  wire n5978;
  wire n5980;
  wire n5982;
  wire n5983;
  wire n5985;
  wire n5986;
  wire n5988;
  wire n5989;
  wire n5991;
  wire n5993;
  wire n5994;
  wire n5996;
  wire n5998;
  wire n5999;
  wire [30:0] n6000;
  wire [1:0] n6002;
  wire [30:0] n6003;
  wire [1:0] n6004;
  wire n6007;
  wire n6009;
  wire n6010;
  wire n6012;
  wire n6013;
  reg n6015;
  reg [1:0] n6017;
  reg n6020;
  wire n6022;
  wire [1:0] n6024;
  wire [30:0] n6025;
  wire [1:0] n6026;
  wire n6029;
  wire n6031;
  wire n6032;
  wire n6034;
  wire n6035;
  reg n6037;
  reg [1:0] n6039;
  reg n6042;
  wire n6044;
  wire [1:0] n6045;
  reg [2:0] n6047;
  reg n6051;
  reg [2:0] n6053;
  reg n6055;
  reg [1:0] n6057;
  reg n6059;
  reg [3:0] n6062;
  reg n6066;
  reg [1:0] n6069;
  reg n6073;
  wire n6075;
  wire n6077;
  wire n6078;
  wire n6080;
  wire n6081;
  wire n6083;
  wire n6084;
  wire [30:0] n6085;
  wire [1:0] n6087;
  wire [30:0] n6088;
  wire [1:0] n6089;
  wire n6092;
  wire n6094;
  wire n6095;
  wire n6097;
  wire n6098;
  reg n6100;
  reg [1:0] n6102;
  reg n6105;
  wire n6107;
  wire [1:0] n6109;
  wire [30:0] n6110;
  wire [1:0] n6111;
  wire n6113;
  wire n6115;
  wire n6116;
  wire n6118;
  wire n6119;
  reg n6122;
  reg [1:0] n6124;
  reg n6127;
  wire n6129;
  wire [1:0] n6130;
  reg [2:0] n6132;
  reg n6136;
  reg [2:0] n6138;
  reg n6140;
  reg [1:0] n6142;
  reg n6144;
  reg [3:0] n6147;
  reg n6151;
  reg [1:0] n6154;
  reg n6158;
  wire n6160;
  wire n6162;
  wire n6163;
  wire n6165;
  wire n6166;
  wire n6168;
  wire n6169;
  wire [30:0] n6170;
  wire n6172;
  wire n6176;
  wire n6178;
  wire n6180;
  wire [3:0] n6181;
  reg [2:0] n6183;
  reg n6186;
  reg [2:0] n6188;
  reg [2:0] n6190;
  reg [3:0] n6192;
  reg n6195;
  reg [2:0] n6199;
  reg n6202;
  reg n6205;
  reg n6208;
  wire n6210;
  wire [30:0] n6211;
  wire n6213;
  wire n6217;
  wire n6219;
  wire n6221;
  wire [3:0] n6222;
  reg [2:0] n6224;
  reg n6227;
  reg [2:0] n6229;
  reg [2:0] n6231;
  reg [3:0] n6233;
  reg n6236;
  reg [2:0] n6240;
  reg n6243;
  reg n6246;
  reg n6249;
  wire n6251;
  wire [30:0] n6252;
  wire n6254;
  wire n6256;
  wire n6258;
  wire [2:0] n6259;
  reg [3:0] n6263;
  reg [2:0] n6267;
  reg n6270;
  reg n6273;
  reg n6276;
  reg n6279;
  wire n6281;
  wire n6283;
  wire n6284;
  wire n6286;
  wire n6287;
  wire n6289;
  wire n6290;
  wire n6292;
  wire n6293;
  wire n6295;
  wire n6296;
  wire n6298;
  wire n6299;
  wire n6301;
  wire n6302;
  wire [30:0] n6303;
  wire n6305;
  wire [2:0] n6306;
  wire n6308;
  wire [2:0] n6309;
  wire n6312;
  wire [2:0] n6314;
  wire n6316;
  wire [1:0] n6317;
  reg n6319;
  reg [2:0] n6321;
  reg [2:0] n6324;
  reg n6327;
  reg n6330;
  reg [1:0] n6333;
  wire n6335;
  wire n6337;
  wire n6338;
  wire n6340;
  wire n6341;
  wire n6343;
  wire n6344;
  wire n6346;
  wire n6347;
  wire n6349;
  wire n6350;
  wire n6352;
  wire n6353;
  wire n6355;
  wire n6356;
  wire [30:0] n6357;
  wire [2:0] n6358;
  wire [2:0] n6359;
  wire n6361;
  wire n6364;
  wire n6366;
  wire n6368;
  wire [1:0] n6369;
  reg [2:0] n6371;
  reg n6373;
  reg [2:0] n6376;
  reg n6379;
  reg [1:0] n6382;
  reg n6385;
  wire n6387;
  wire n6389;
  wire n6390;
  wire n6392;
  wire n6393;
  wire n6395;
  wire n6396;
  wire n6398;
  wire n6399;
  wire n6401;
  wire n6402;
  wire n6404;
  wire n6405;
  wire n6407;
  wire n6408;
  wire [30:0] n6409;
  wire n6410;
  wire n6412;
  wire n6414;
  wire n6415;
  wire n6416;
  wire [3:0] n6419;
  wire n6421;
  wire n6423;
  wire [3:0] n6424;
  reg [2:0] n6427;
  wire [2:0] n6428;
  reg [2:0] n6430;
  wire n6431;
  reg n6433;
  reg n6436;
  reg [3:0] n6439;
  reg [3:0] n6443;
  reg [3:0] n6445;
  reg n6448;
  reg [2:0] n6452;
  reg n6455;
  reg n6458;
  reg [1:0] n6461;
  reg n6464;
  reg n6467;
  wire n6469;
  wire n6471;
  wire n6472;
  wire n6474;
  wire n6475;
  wire n6477;
  wire n6478;
  wire [30:0] n6479;
  wire n6481;
  wire n6482;
  wire n6484;
  wire n6485;
  wire n6486;
  wire [3:0] n6489;
  wire n6491;
  wire n6493;
  wire [3:0] n6494;
  reg [2:0] n6497;
  wire [2:0] n6498;
  reg [2:0] n6500;
  wire n6501;
  reg n6503;
  reg n6506;
  reg [3:0] n6509;
  reg [3:0] n6513;
  reg [3:0] n6515;
  reg n6518;
  reg [2:0] n6522;
  reg n6525;
  reg n6528;
  reg [1:0] n6531;
  reg n6534;
  reg n6537;
  wire n6539;
  wire n6541;
  wire n6542;
  wire n6544;
  wire n6545;
  wire n6547;
  wire n6548;
  wire [22:0] n6549;
  reg [2:0] n6565;
  reg [2:0] n6571;
  reg n6574;
  reg n6577;
  wire [2:0] n6578;
  wire [2:0] n6579;
  wire [2:0] n6580;
  reg [2:0] n6583;
  wire n6584;
  wire n6585;
  wire n6586;
  reg n6589;
  reg n6592;
  reg n6596;
  wire [2:0] n6598;
  wire [2:0] n6599;
  reg [2:0] n6602;
  wire n6604;
  wire n6605;
  reg n6608;
  wire n6609;
  wire n6610;
  wire n6611;
  wire n6613;
  wire n6614;
  wire n6615;
  wire n6616;
  wire n6617;
  reg n6620;
  wire [1:0] n6621;
  wire [1:0] n6622;
  wire [1:0] n6623;
  wire [1:0] n6625;
  wire [1:0] n6626;
  wire [1:0] n6627;
  wire [1:0] n6628;
  wire [1:0] n6629;
  reg [1:0] n6632;
  wire n6633;
  wire n6634;
  wire n6635;
  wire n6637;
  wire n6638;
  reg n6641;
  reg [3:0] n6644;
  reg n6648;
  reg n6651;
  reg [2:0] n6654;
  reg n6657;
  reg n6660;
  reg n6663;
  reg n6666;
  reg [2:0] n6673;
  reg n6676;
  reg n6679;
  reg n6682;
  reg n6685;
  reg n6688;
  reg n6691;
  reg n6694;
  reg [1:0] n6697;
  reg [1:0] n6703;
  reg n6706;
  reg n6709;
  wire [1:0] n6710;
  reg [2:0] n6711;
  reg [2:0] n6713;
  reg [1:0] n6715;
  reg n6718;
  reg n6721;
  wire [1:0] n6723;
  reg [1:0] n6725;
  wire n6726;
  wire n6727;
  reg n6729;
  wire n6730;
  reg n6732;
  reg n6736;
  reg n6739;
  reg [2:0] n6741;
  reg n6743;
  wire n6746;
  reg n6747;
  wire [1:0] n6748;
  reg [1:0] n6749;
  reg n6751;
  reg [3:0] n6755;
  reg n6756;
  reg n6759;
  reg n6762;
  reg [2:0] n6764;
  reg n6767;
  reg n6770;
  reg n6773;
  reg n6776;
  reg n6779;
  reg n6782;
  reg n6785;
  reg n6788;
  reg n6791;
  reg [2:0] n6794;
  reg n6797;
  reg n6800;
  reg n6803;
  reg n6806;
  reg n6809;
  reg n6812;
  reg n6815;
  reg n6818;
  reg n6821;
  reg n6824;
  reg n6827;
  reg n6830;
  reg n6833;
  reg n6836;
  reg n6839;
  reg [1:0] n6842;
  reg n6845;
  reg n6848;
  reg [1:0] n6851;
  reg n6854;
  reg n6857;
  reg n6859;
  reg n6862;
  wire n6865;
  wire n6867;
  wire n6869;
  wire n6870;
  wire [2:0] n6872;
  wire n6874;
  wire n6875;
  wire n6877;
  wire n6879;
  wire [2:0] n6881;
  wire n6884;
  wire n6886;
  wire n6887;
  wire n6889;
  wire n6891;
  wire [2:0] n6893;
  wire n6894;
  wire [3:0] n6895;
  wire [3:0] n6896;
  wire [3:0] n6897;
  wire n6898;
  wire n6899;
  wire [3:0] n6901;
  wire [3:0] n6902;
  assign mcycles = n6711; //(module output)
  assign tstates = n6893; //(module output)
  assign prefix = n6715; //(module output)
  assign inc_pc = n6889; //(module output)
  assign inc_wz = n6721; //(module output)
  assign incdec_16 = n6901; //(module output)
  assign read_to_reg = n6736; //(module output)
  assign read_to_acc = n6739; //(module output)
  assign set_busa_to = n6902; //(module output)
  assign set_busb_to = n6897; //(module output)
  assign alu_op = n6755; //(module output)
  assign save_alu = n6756; //(module output)
  assign preservec = n6759; //(module output)
  assign arith16 = n6762; //(module output)
  assign set_addr_to = n6881; //(module output)
  assign iorq = n6767; //(module output)
  assign jump = n6770; //(module output)
  assign jumpe = n6773; //(module output)
  assign jumpxy = n6776; //(module output)
  assign call = n6779; //(module output)
  assign rstp = n6782; //(module output)
  assign ldz = n6785; //(module output)
  assign ldw = n6788; //(module output)
  assign ldsphl = n6791; //(module output)
  assign special_ld = n6794; //(module output)
  assign exchangedh = n6797; //(module output)
  assign exchangerp = n6800; //(module output)
  assign exchangeaf = n6803; //(module output)
  assign exchangers = n6806; //(module output)
  assign i_djnz = n6809; //(module output)
  assign i_cpl = n6812; //(module output)
  assign i_ccf = n6815; //(module output)
  assign i_scf = n6818; //(module output)
  assign i_retn = n6821; //(module output)
  assign i_bt = n6824; //(module output)
  assign i_bc = n6827; //(module output)
  assign i_btr = n6830; //(module output)
  assign i_rld = n6833; //(module output)
  assign i_rrd = n6836; //(module output)
  assign i_inrc = n6839; //(module output)
  assign setwz = n6842; //(module output)
  assign setdi = n6845; //(module output)
  assign setei = n6848; //(module output)
  assign imode = n6851; //(module output)
  assign halt = n6854; //(module output)
  assign noread = n6899; //(module output)
  assign write = n6859; //(module output)
  assign xybit_undoc = n6862; //(module output)
  /*# T80_MCode.vhd:198:26 */
  assign n1882 = ir[5:3]; // extract
  /*# T80_MCode.vhd:199:26 */
  assign n1883 = ir[2:0]; // extract
  /*# T80_MCode.vhd:200:28 */
  assign n1884 = ir[5:4]; // extract
  /*# T80_MCode.vhd:204:27 */
  assign n1886 = mcycle == 3'b001;
  /*# T80_MCode.vhd:204:17 */
  assign n1889 = n1886 ? 3'b100 : 3'b011;
  /*# T80_MCode.vhd:217:35 */
  assign n1890 = ir[5:3]; // extract
  /*# T80_MCode.vhd:217:31 */
  assign n1892 = {1'b0, n1890};
  /*# T80_MCode.vhd:267:17 */
  assign n1894 = ir == 8'b01000000;
  /*# T80_MCode.vhd:267:32 */
  assign n1896 = ir == 8'b01000001;
  /*# T80_MCode.vhd:267:32 */
  assign n1897 = n1894 | n1896;
  /*# T80_MCode.vhd:267:43 */
  assign n1899 = ir == 8'b01000010;
  /*# T80_MCode.vhd:267:43 */
  assign n1900 = n1897 | n1899;
  /*# T80_MCode.vhd:267:54 */
  assign n1902 = ir == 8'b01000011;
  /*# T80_MCode.vhd:267:54 */
  assign n1903 = n1900 | n1902;
  /*# T80_MCode.vhd:267:65 */
  assign n1905 = ir == 8'b01000100;
  /*# T80_MCode.vhd:267:65 */
  assign n1906 = n1903 | n1905;
  /*# T80_MCode.vhd:267:76 */
  assign n1908 = ir == 8'b01000101;
  /*# T80_MCode.vhd:267:76 */
  assign n1909 = n1906 | n1908;
  /*# T80_MCode.vhd:267:87 */
  assign n1911 = ir == 8'b01000111;
  /*# T80_MCode.vhd:267:87 */
  assign n1912 = n1909 | n1911;
  /*# T80_MCode.vhd:268:25 */
  assign n1914 = ir == 8'b01001000;
  /*# T80_MCode.vhd:268:25 */
  assign n1915 = n1912 | n1914;
  /*# T80_MCode.vhd:268:36 */
  assign n1917 = ir == 8'b01001001;
  /*# T80_MCode.vhd:268:36 */
  assign n1918 = n1915 | n1917;
  /*# T80_MCode.vhd:268:47 */
  assign n1920 = ir == 8'b01001010;
  /*# T80_MCode.vhd:268:47 */
  assign n1921 = n1918 | n1920;
  /*# T80_MCode.vhd:268:58 */
  assign n1923 = ir == 8'b01001011;
  /*# T80_MCode.vhd:268:58 */
  assign n1924 = n1921 | n1923;
  /*# T80_MCode.vhd:268:69 */
  assign n1926 = ir == 8'b01001100;
  /*# T80_MCode.vhd:268:69 */
  assign n1927 = n1924 | n1926;
  /*# T80_MCode.vhd:268:80 */
  assign n1929 = ir == 8'b01001101;
  /*# T80_MCode.vhd:268:80 */
  assign n1930 = n1927 | n1929;
  /*# T80_MCode.vhd:268:91 */
  assign n1932 = ir == 8'b01001111;
  /*# T80_MCode.vhd:268:91 */
  assign n1933 = n1930 | n1932;
  /*# T80_MCode.vhd:269:25 */
  assign n1935 = ir == 8'b01010000;
  /*# T80_MCode.vhd:269:25 */
  assign n1936 = n1933 | n1935;
  /*# T80_MCode.vhd:269:36 */
  assign n1938 = ir == 8'b01010001;
  /*# T80_MCode.vhd:269:36 */
  assign n1939 = n1936 | n1938;
  /*# T80_MCode.vhd:269:47 */
  assign n1941 = ir == 8'b01010010;
  /*# T80_MCode.vhd:269:47 */
  assign n1942 = n1939 | n1941;
  /*# T80_MCode.vhd:269:58 */
  assign n1944 = ir == 8'b01010011;
  /*# T80_MCode.vhd:269:58 */
  assign n1945 = n1942 | n1944;
  /*# T80_MCode.vhd:269:69 */
  assign n1947 = ir == 8'b01010100;
  /*# T80_MCode.vhd:269:69 */
  assign n1948 = n1945 | n1947;
  /*# T80_MCode.vhd:269:80 */
  assign n1950 = ir == 8'b01010101;
  /*# T80_MCode.vhd:269:80 */
  assign n1951 = n1948 | n1950;
  /*# T80_MCode.vhd:269:91 */
  assign n1953 = ir == 8'b01010111;
  /*# T80_MCode.vhd:269:91 */
  assign n1954 = n1951 | n1953;
  /*# T80_MCode.vhd:270:25 */
  assign n1956 = ir == 8'b01011000;
  /*# T80_MCode.vhd:270:25 */
  assign n1957 = n1954 | n1956;
  /*# T80_MCode.vhd:270:36 */
  assign n1959 = ir == 8'b01011001;
  /*# T80_MCode.vhd:270:36 */
  assign n1960 = n1957 | n1959;
  /*# T80_MCode.vhd:270:47 */
  assign n1962 = ir == 8'b01011010;
  /*# T80_MCode.vhd:270:47 */
  assign n1963 = n1960 | n1962;
  /*# T80_MCode.vhd:270:58 */
  assign n1965 = ir == 8'b01011011;
  /*# T80_MCode.vhd:270:58 */
  assign n1966 = n1963 | n1965;
  /*# T80_MCode.vhd:270:69 */
  assign n1968 = ir == 8'b01011100;
  /*# T80_MCode.vhd:270:69 */
  assign n1969 = n1966 | n1968;
  /*# T80_MCode.vhd:270:80 */
  assign n1971 = ir == 8'b01011101;
  /*# T80_MCode.vhd:270:80 */
  assign n1972 = n1969 | n1971;
  /*# T80_MCode.vhd:270:91 */
  assign n1974 = ir == 8'b01011111;
  /*# T80_MCode.vhd:270:91 */
  assign n1975 = n1972 | n1974;
  /*# T80_MCode.vhd:271:25 */
  assign n1977 = ir == 8'b01100000;
  /*# T80_MCode.vhd:271:25 */
  assign n1978 = n1975 | n1977;
  /*# T80_MCode.vhd:271:36 */
  assign n1980 = ir == 8'b01100001;
  /*# T80_MCode.vhd:271:36 */
  assign n1981 = n1978 | n1980;
  /*# T80_MCode.vhd:271:47 */
  assign n1983 = ir == 8'b01100010;
  /*# T80_MCode.vhd:271:47 */
  assign n1984 = n1981 | n1983;
  /*# T80_MCode.vhd:271:58 */
  assign n1986 = ir == 8'b01100011;
  /*# T80_MCode.vhd:271:58 */
  assign n1987 = n1984 | n1986;
  /*# T80_MCode.vhd:271:69 */
  assign n1989 = ir == 8'b01100100;
  /*# T80_MCode.vhd:271:69 */
  assign n1990 = n1987 | n1989;
  /*# T80_MCode.vhd:271:80 */
  assign n1992 = ir == 8'b01100101;
  /*# T80_MCode.vhd:271:80 */
  assign n1993 = n1990 | n1992;
  /*# T80_MCode.vhd:271:91 */
  assign n1995 = ir == 8'b01100111;
  /*# T80_MCode.vhd:271:91 */
  assign n1996 = n1993 | n1995;
  /*# T80_MCode.vhd:272:25 */
  assign n1998 = ir == 8'b01101000;
  /*# T80_MCode.vhd:272:25 */
  assign n1999 = n1996 | n1998;
  /*# T80_MCode.vhd:272:36 */
  assign n2001 = ir == 8'b01101001;
  /*# T80_MCode.vhd:272:36 */
  assign n2002 = n1999 | n2001;
  /*# T80_MCode.vhd:272:47 */
  assign n2004 = ir == 8'b01101010;
  /*# T80_MCode.vhd:272:47 */
  assign n2005 = n2002 | n2004;
  /*# T80_MCode.vhd:272:58 */
  assign n2007 = ir == 8'b01101011;
  /*# T80_MCode.vhd:272:58 */
  assign n2008 = n2005 | n2007;
  /*# T80_MCode.vhd:272:69 */
  assign n2010 = ir == 8'b01101100;
  /*# T80_MCode.vhd:272:69 */
  assign n2011 = n2008 | n2010;
  /*# T80_MCode.vhd:272:80 */
  assign n2013 = ir == 8'b01101101;
  /*# T80_MCode.vhd:272:80 */
  assign n2014 = n2011 | n2013;
  /*# T80_MCode.vhd:272:91 */
  assign n2016 = ir == 8'b01101111;
  /*# T80_MCode.vhd:272:91 */
  assign n2017 = n2014 | n2016;
  /*# T80_MCode.vhd:273:25 */
  assign n2019 = ir == 8'b01111000;
  /*# T80_MCode.vhd:273:25 */
  assign n2020 = n2017 | n2019;
  /*# T80_MCode.vhd:273:36 */
  assign n2022 = ir == 8'b01111001;
  /*# T80_MCode.vhd:273:36 */
  assign n2023 = n2020 | n2022;
  /*# T80_MCode.vhd:273:47 */
  assign n2025 = ir == 8'b01111010;
  /*# T80_MCode.vhd:273:47 */
  assign n2026 = n2023 | n2025;
  /*# T80_MCode.vhd:273:58 */
  assign n2028 = ir == 8'b01111011;
  /*# T80_MCode.vhd:273:58 */
  assign n2029 = n2026 | n2028;
  /*# T80_MCode.vhd:273:69 */
  assign n2031 = ir == 8'b01111100;
  /*# T80_MCode.vhd:273:69 */
  assign n2032 = n2029 | n2031;
  /*# T80_MCode.vhd:273:80 */
  assign n2034 = ir == 8'b01111101;
  /*# T80_MCode.vhd:273:80 */
  assign n2035 = n2032 | n2034;
  /*# T80_MCode.vhd:273:91 */
  assign n2037 = ir == 8'b01111111;
  /*# T80_MCode.vhd:273:91 */
  assign n2038 = n2035 | n2037;
  /*# T80_MCode.vhd:282:30 */
  assign n2039 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:283:25 */
  assign n2041 = n2039 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:282:25 */
  always @*
    case (n2041)
      1'b1: n2044 = 1'b1;
      default: n2044 = 1'b0;
    endcase
  /*# T80_MCode.vhd:282:25 */
  always @*
    case (n2041)
      1'b1: n2047 = 1'b1;
      default: n2047 = 1'b0;
    endcase
  /*# T80_MCode.vhd:282:25 */
  always @*
    case (n2041)
      1'b1: n2049 = n1882;
      default: n2049 = 3'b000;
    endcase
  /*# T80_MCode.vhd:279:17 */
  assign n2051 = ir == 8'b00000110;
  /*# T80_MCode.vhd:279:32 */
  assign n2053 = ir == 8'b00001110;
  /*# T80_MCode.vhd:279:32 */
  assign n2054 = n2051 | n2053;
  /*# T80_MCode.vhd:279:43 */
  assign n2056 = ir == 8'b00010110;
  /*# T80_MCode.vhd:279:43 */
  assign n2057 = n2054 | n2056;
  /*# T80_MCode.vhd:279:54 */
  assign n2059 = ir == 8'b00011110;
  /*# T80_MCode.vhd:279:54 */
  assign n2060 = n2057 | n2059;
  /*# T80_MCode.vhd:279:65 */
  assign n2062 = ir == 8'b00100110;
  /*# T80_MCode.vhd:279:65 */
  assign n2063 = n2060 | n2062;
  /*# T80_MCode.vhd:279:76 */
  assign n2065 = ir == 8'b00101110;
  /*# T80_MCode.vhd:279:76 */
  assign n2066 = n2063 | n2065;
  /*# T80_MCode.vhd:279:87 */
  assign n2068 = ir == 8'b00111110;
  /*# T80_MCode.vhd:279:87 */
  assign n2069 = n2066 | n2068;
  /*# T80_MCode.vhd:292:30 */
  assign n2070 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:293:25 */
  assign n2072 = n2070 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:295:25 */
  assign n2074 = n2070 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:292:25 */
  assign n2075 = {n2074, n2072};
  /*# T80_MCode.vhd:292:25 */
  always @*
    case (n2075)
      2'b10: n2078 = 1'b1;
      2'b01: n2078 = 1'b0;
      default: n2078 = 1'b0;
    endcase
  /*# T80_MCode.vhd:292:25 */
  always @*
    case (n2075)
      2'b10: n2080 = n1882;
      2'b01: n2080 = 3'b000;
      default: n2080 = 3'b000;
    endcase
  /*# T80_MCode.vhd:292:25 */
  always @*
    case (n2075)
      2'b10: n2083 = 3'b111;
      2'b01: n2083 = 3'b010;
      default: n2083 = 3'b111;
    endcase
  /*# T80_MCode.vhd:289:17 */
  assign n2085 = ir == 8'b01000110;
  /*# T80_MCode.vhd:289:32 */
  assign n2087 = ir == 8'b01001110;
  /*# T80_MCode.vhd:289:32 */
  assign n2088 = n2085 | n2087;
  /*# T80_MCode.vhd:289:43 */
  assign n2090 = ir == 8'b01010110;
  /*# T80_MCode.vhd:289:43 */
  assign n2091 = n2088 | n2090;
  /*# T80_MCode.vhd:289:54 */
  assign n2093 = ir == 8'b01011110;
  /*# T80_MCode.vhd:289:54 */
  assign n2094 = n2091 | n2093;
  /*# T80_MCode.vhd:289:65 */
  assign n2096 = ir == 8'b01100110;
  /*# T80_MCode.vhd:289:65 */
  assign n2097 = n2094 | n2096;
  /*# T80_MCode.vhd:289:76 */
  assign n2099 = ir == 8'b01101110;
  /*# T80_MCode.vhd:289:76 */
  assign n2100 = n2097 | n2099;
  /*# T80_MCode.vhd:289:87 */
  assign n2102 = ir == 8'b01111110;
  /*# T80_MCode.vhd:289:87 */
  assign n2103 = n2100 | n2102;
  /*# T80_MCode.vhd:303:30 */
  assign n2104 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:304:25 */
  assign n2107 = n2104 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:308:25 */
  assign n2109 = n2104 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:303:25 */
  assign n2110 = {n2109, n2107};
  /*# T80_MCode.vhd:303:25 */
  always @*
    case (n2110)
      2'b10: n2112 = 3'b000;
      2'b01: n2112 = n1883;
      default: n2112 = 3'b000;
    endcase
  /*# T80_MCode.vhd:303:25 */
  always @*
    case (n2110)
      2'b10: n2114 = 1'b0;
      2'b01: n2114 = 1'b0;
      default: n2114 = 1'b0;
    endcase
  /*# T80_MCode.vhd:303:25 */
  always @*
    case (n2110)
      2'b10: n2117 = 3'b111;
      2'b01: n2117 = 3'b010;
      default: n2117 = 3'b111;
    endcase
  /*# T80_MCode.vhd:303:25 */
  always @*
    case (n2110)
      2'b10: n2120 = 1'b1;
      2'b01: n2120 = 1'b0;
      default: n2120 = 1'b0;
    endcase
  /*# T80_MCode.vhd:300:17 */
  assign n2122 = ir == 8'b01110000;
  /*# T80_MCode.vhd:300:32 */
  assign n2124 = ir == 8'b01110001;
  /*# T80_MCode.vhd:300:32 */
  assign n2125 = n2122 | n2124;
  /*# T80_MCode.vhd:300:43 */
  assign n2127 = ir == 8'b01110010;
  /*# T80_MCode.vhd:300:43 */
  assign n2128 = n2125 | n2127;
  /*# T80_MCode.vhd:300:54 */
  assign n2130 = ir == 8'b01110011;
  /*# T80_MCode.vhd:300:54 */
  assign n2131 = n2128 | n2130;
  /*# T80_MCode.vhd:300:65 */
  assign n2133 = ir == 8'b01110100;
  /*# T80_MCode.vhd:300:65 */
  assign n2134 = n2131 | n2133;
  /*# T80_MCode.vhd:300:76 */
  assign n2136 = ir == 8'b01110101;
  /*# T80_MCode.vhd:300:76 */
  assign n2137 = n2134 | n2136;
  /*# T80_MCode.vhd:300:87 */
  assign n2139 = ir == 8'b01110111;
  /*# T80_MCode.vhd:300:87 */
  assign n2140 = n2137 | n2139;
  /*# T80_MCode.vhd:315:30 */
  assign n2141 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:316:25 */
  assign n2144 = n2141 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:321:25 */
  assign n2146 = n2141 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:315:25 */
  assign n2147 = {n2146, n2144};
  /*# T80_MCode.vhd:315:25 */
  always @*
    case (n2147)
      2'b10: n2150 = 1'b0;
      2'b01: n2150 = 1'b1;
      default: n2150 = 1'b0;
    endcase
  /*# T80_MCode.vhd:315:25 */
  always @*
    case (n2147)
      2'b10: n2152 = 3'b000;
      2'b01: n2152 = n1883;
      default: n2152 = 3'b000;
    endcase
  /*# T80_MCode.vhd:315:25 */
  always @*
    case (n2147)
      2'b10: n2154 = 1'b0;
      2'b01: n2154 = 1'b0;
      default: n2154 = 1'b0;
    endcase
  /*# T80_MCode.vhd:315:25 */
  always @*
    case (n2147)
      2'b10: n2157 = 3'b111;
      2'b01: n2157 = 3'b010;
      default: n2157 = 3'b111;
    endcase
  /*# T80_MCode.vhd:315:25 */
  always @*
    case (n2147)
      2'b10: n2160 = 1'b1;
      2'b01: n2160 = 1'b0;
      default: n2160 = 1'b0;
    endcase
  /*# T80_MCode.vhd:312:17 */
  assign n2162 = ir == 8'b00110110;
  /*# T80_MCode.vhd:328:30 */
  assign n2163 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:329:25 */
  assign n2165 = n2163 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:331:25 */
  assign n2167 = n2163 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:328:25 */
  assign n2168 = {n2167, n2165};
  /*# T80_MCode.vhd:328:25 */
  always @*
    case (n2168)
      2'b10: n2171 = 1'b1;
      2'b01: n2171 = 1'b0;
      default: n2171 = 1'b0;
    endcase
  /*# T80_MCode.vhd:328:25 */
  always @*
    case (n2168)
      2'b10: n2174 = 3'b111;
      2'b01: n2174 = 3'b000;
      default: n2174 = 3'b111;
    endcase
  /*# T80_MCode.vhd:325:17 */
  assign n2176 = ir == 8'b00001010;
  /*# T80_MCode.vhd:338:30 */
  assign n2177 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:339:25 */
  assign n2179 = n2177 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:341:25 */
  assign n2181 = n2177 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:338:25 */
  assign n2182 = {n2181, n2179};
  /*# T80_MCode.vhd:338:25 */
  always @*
    case (n2182)
      2'b10: n2185 = 1'b1;
      2'b01: n2185 = 1'b0;
      default: n2185 = 1'b0;
    endcase
  /*# T80_MCode.vhd:338:25 */
  always @*
    case (n2182)
      2'b10: n2188 = 3'b111;
      2'b01: n2188 = 3'b001;
      default: n2188 = 3'b111;
    endcase
  /*# T80_MCode.vhd:335:17 */
  assign n2190 = ir == 8'b00011010;
  /*# T80_MCode.vhd:360:38 */
  assign n2191 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:361:33 */
  assign n2193 = n2191 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:364:33 */
  assign n2195 = n2191 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:367:33 */
  assign n2197 = n2191 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:360:33 */
  assign n2198 = {n2197, n2195, n2193};
  /*# T80_MCode.vhd:360:33 */
  always @*
    case (n2198)
      3'b100: n2202 = 1'b0;
      3'b010: n2202 = 1'b1;
      3'b001: n2202 = 1'b1;
      default: n2202 = 1'b0;
    endcase
  /*# T80_MCode.vhd:360:33 */
  always @*
    case (n2198)
      3'b100: n2205 = 1'b1;
      3'b010: n2205 = 1'b0;
      3'b001: n2205 = 1'b0;
      default: n2205 = 1'b0;
    endcase
  /*# T80_MCode.vhd:360:33 */
  always @*
    case (n2198)
      3'b100: n2208 = 3'b111;
      3'b010: n2208 = 3'b110;
      3'b001: n2208 = 3'b111;
      default: n2208 = 3'b111;
    endcase
  /*# T80_MCode.vhd:360:33 */
  always @*
    case (n2198)
      3'b100: n2211 = 1'b0;
      3'b010: n2211 = 1'b0;
      3'b001: n2211 = 1'b1;
      default: n2211 = 1'b0;
    endcase
  /*# T80_MCode.vhd:345:17 */
  assign n2213 = ir == 8'b00111010;
  /*# T80_MCode.vhd:375:30 */
  assign n2214 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:376:25 */
  assign n2216 = n2214 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:380:25 */
  assign n2218 = n2214 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:375:25 */
  assign n2219 = {n2218, n2216};
  /*# T80_MCode.vhd:375:25 */
  always @*
    case (n2219)
      2'b10: n2222 = 4'b0000;
      2'b01: n2222 = 4'b0111;
      default: n2222 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:375:25 */
  always @*
    case (n2219)
      2'b10: n2225 = 3'b111;
      2'b01: n2225 = 3'b000;
      default: n2225 = 3'b111;
    endcase
  /*# T80_MCode.vhd:375:25 */
  always @*
    case (n2219)
      2'b10: n2228 = 2'b00;
      2'b01: n2228 = 2'b10;
      default: n2228 = 2'b00;
    endcase
  /*# T80_MCode.vhd:375:25 */
  always @*
    case (n2219)
      2'b10: n2231 = 1'b1;
      2'b01: n2231 = 1'b0;
      default: n2231 = 1'b0;
    endcase
  /*# T80_MCode.vhd:372:17 */
  assign n2233 = ir == 8'b00000010;
  /*# T80_MCode.vhd:387:30 */
  assign n2234 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:388:25 */
  assign n2236 = n2234 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:392:25 */
  assign n2238 = n2234 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:387:25 */
  assign n2239 = {n2238, n2236};
  /*# T80_MCode.vhd:387:25 */
  always @*
    case (n2239)
      2'b10: n2242 = 4'b0000;
      2'b01: n2242 = 4'b0111;
      default: n2242 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:387:25 */
  always @*
    case (n2239)
      2'b10: n2245 = 3'b111;
      2'b01: n2245 = 3'b001;
      default: n2245 = 3'b111;
    endcase
  /*# T80_MCode.vhd:387:25 */
  always @*
    case (n2239)
      2'b10: n2248 = 2'b00;
      2'b01: n2248 = 2'b10;
      default: n2248 = 2'b00;
    endcase
  /*# T80_MCode.vhd:387:25 */
  always @*
    case (n2239)
      2'b10: n2251 = 1'b1;
      2'b01: n2251 = 1'b0;
      default: n2251 = 1'b0;
    endcase
  /*# T80_MCode.vhd:384:17 */
  assign n2253 = ir == 8'b00010010;
  /*# T80_MCode.vhd:412:38 */
  assign n2254 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:413:33 */
  assign n2256 = n2254 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:416:33 */
  assign n2258 = n2254 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:421:33 */
  assign n2260 = n2254 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:412:33 */
  assign n2261 = {n2260, n2258, n2256};
  /*# T80_MCode.vhd:412:33 */
  always @*
    case (n2261)
      3'b100: n2265 = 1'b0;
      3'b010: n2265 = 1'b1;
      3'b001: n2265 = 1'b1;
      default: n2265 = 1'b0;
    endcase
  /*# T80_MCode.vhd:412:33 */
  always @*
    case (n2261)
      3'b100: n2268 = 4'b0000;
      3'b010: n2268 = 4'b0111;
      3'b001: n2268 = 4'b0000;
      default: n2268 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:412:33 */
  always @*
    case (n2261)
      3'b100: n2271 = 3'b111;
      3'b010: n2271 = 3'b110;
      3'b001: n2271 = 3'b111;
      default: n2271 = 3'b111;
    endcase
  /*# T80_MCode.vhd:412:33 */
  always @*
    case (n2261)
      3'b100: n2274 = 1'b0;
      3'b010: n2274 = 1'b0;
      3'b001: n2274 = 1'b1;
      default: n2274 = 1'b0;
    endcase
  /*# T80_MCode.vhd:412:33 */
  always @*
    case (n2261)
      3'b100: n2277 = 2'b00;
      3'b010: n2277 = 2'b10;
      3'b001: n2277 = 2'b00;
      default: n2277 = 2'b00;
    endcase
  /*# T80_MCode.vhd:412:33 */
  always @*
    case (n2261)
      3'b100: n2280 = 1'b1;
      3'b010: n2280 = 1'b0;
      3'b001: n2280 = 1'b0;
      default: n2280 = 1'b0;
    endcase
  /*# T80_MCode.vhd:396:17 */
  assign n2282 = ir == 8'b00110010;
  /*# T80_MCode.vhd:431:30 */
  assign n2283 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:435:42 */
  assign n2285 = n1884 == 2'b11;
  /*# T80_MCode.vhd:435:33 */
  assign n2287 = {n1884, 1'b1};
  /*# T80_MCode.vhd:435:33 */
  assign n2289 = n2285 ? 3'b000 : n2287;
  /*# T80_MCode.vhd:435:33 */
  assign n2292 = n2285 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:432:25 */
  assign n2294 = n2283 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:444:42 */
  assign n2296 = n1884 == 2'b11;
  /*# T80_MCode.vhd:444:33 */
  assign n2298 = {n1884, 1'b0};
  /*# T80_MCode.vhd:444:33 */
  assign n2300 = n2296 ? 3'b001 : n2298;
  /*# T80_MCode.vhd:444:33 */
  assign n2303 = n2296 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:441:25 */
  assign n2305 = n2283 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:431:25 */
  assign n2306 = {n2305, n2294};
  /*# T80_MCode.vhd:431:25 */
  always @*
    case (n2306)
      2'b10: n2310 = 1'b1;
      2'b01: n2310 = 1'b1;
      default: n2310 = 1'b0;
    endcase
  /*# T80_MCode.vhd:431:25 */
  always @*
    case (n2306)
      2'b10: n2314 = 1'b1;
      2'b01: n2314 = 1'b1;
      default: n2314 = 1'b0;
    endcase
  /*# T80_MCode.vhd:431:25 */
  always @*
    case (n2306)
      2'b10: n2316 = n2300;
      2'b01: n2316 = n2289;
      default: n2316 = 3'b000;
    endcase
  /*# T80_MCode.vhd:431:25 */
  always @*
    case (n2306)
      2'b10: n2318 = n2303;
      2'b01: n2318 = n2292;
      default: n2318 = 1'b0;
    endcase
  /*# T80_MCode.vhd:428:17 */
  assign n2320 = ir == 8'b00000001;
  /*# T80_MCode.vhd:428:32 */
  assign n2322 = ir == 8'b00010001;
  /*# T80_MCode.vhd:428:32 */
  assign n2323 = n2320 | n2322;
  /*# T80_MCode.vhd:428:43 */
  assign n2325 = ir == 8'b00100001;
  /*# T80_MCode.vhd:428:43 */
  assign n2326 = n2323 | n2325;
  /*# T80_MCode.vhd:428:54 */
  assign n2328 = ir == 8'b00110001;
  /*# T80_MCode.vhd:428:54 */
  assign n2329 = n2326 | n2328;
  /*# T80_MCode.vhd:467:38 */
  assign n2330 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:468:33 */
  assign n2332 = n2330 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:471:33 */
  assign n2334 = n2330 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:475:33 */
  assign n2337 = n2330 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:480:33 */
  assign n2340 = n2330 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:467:33 */
  assign n2341 = {n2340, n2337, n2334, n2332};
  /*# T80_MCode.vhd:467:33 */
  always @*
    case (n2341)
      4'b1000: n2345 = 1'b0;
      4'b0100: n2345 = 1'b0;
      4'b0010: n2345 = 1'b1;
      4'b0001: n2345 = 1'b1;
      default: n2345 = 1'b0;
    endcase
  /*# T80_MCode.vhd:467:33 */
  always @*
    case (n2341)
      4'b1000: n2348 = 1'b0;
      4'b0100: n2348 = 1'b1;
      4'b0010: n2348 = 1'b0;
      4'b0001: n2348 = 1'b0;
      default: n2348 = 1'b0;
    endcase
  /*# T80_MCode.vhd:467:33 */
  always @*
    case (n2341)
      4'b1000: n2352 = 1'b1;
      4'b0100: n2352 = 1'b1;
      4'b0010: n2352 = 1'b0;
      4'b0001: n2352 = 1'b0;
      default: n2352 = 1'b0;
    endcase
  /*# T80_MCode.vhd:467:33 */
  always @*
    case (n2341)
      4'b1000: n2354 = 3'b100;
      4'b0100: n2354 = 3'b101;
      4'b0010: n2354 = 3'b000;
      4'b0001: n2354 = 3'b000;
      default: n2354 = 3'b000;
    endcase
  /*# T80_MCode.vhd:467:33 */
  always @*
    case (n2341)
      4'b1000: n2358 = 3'b111;
      4'b0100: n2358 = 3'b110;
      4'b0010: n2358 = 3'b110;
      4'b0001: n2358 = 3'b111;
      default: n2358 = 3'b111;
    endcase
  /*# T80_MCode.vhd:467:33 */
  always @*
    case (n2341)
      4'b1000: n2361 = 1'b0;
      4'b0100: n2361 = 1'b0;
      4'b0010: n2361 = 1'b0;
      4'b0001: n2361 = 1'b1;
      default: n2361 = 1'b0;
    endcase
  /*# T80_MCode.vhd:467:33 */
  always @*
    case (n2341)
      4'b1000: n2364 = 1'b0;
      4'b0100: n2364 = 1'b0;
      4'b0010: n2364 = 1'b1;
      4'b0001: n2364 = 1'b0;
      default: n2364 = 1'b0;
    endcase
  /*# T80_MCode.vhd:452:17 */
  assign n2366 = ir == 8'b00101010;
  /*# T80_MCode.vhd:502:38 */
  assign n2367 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:503:33 */
  assign n2369 = n2367 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:506:33 */
  assign n2371 = n2367 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:511:33 */
  assign n2373 = n2367 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:516:33 */
  assign n2375 = n2367 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:502:33 */
  assign n2376 = {n2375, n2373, n2371, n2369};
  /*# T80_MCode.vhd:502:33 */
  always @*
    case (n2376)
      4'b1000: n2380 = 1'b0;
      4'b0100: n2380 = 1'b0;
      4'b0010: n2380 = 1'b1;
      4'b0001: n2380 = 1'b1;
      default: n2380 = 1'b0;
    endcase
  /*# T80_MCode.vhd:502:33 */
  always @*
    case (n2376)
      4'b1000: n2383 = 1'b0;
      4'b0100: n2383 = 1'b1;
      4'b0010: n2383 = 1'b0;
      4'b0001: n2383 = 1'b0;
      default: n2383 = 1'b0;
    endcase
  /*# T80_MCode.vhd:502:33 */
  always @*
    case (n2376)
      4'b1000: n2387 = 4'b0000;
      4'b0100: n2387 = 4'b0100;
      4'b0010: n2387 = 4'b0101;
      4'b0001: n2387 = 4'b0000;
      default: n2387 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:502:33 */
  always @*
    case (n2376)
      4'b1000: n2391 = 3'b111;
      4'b0100: n2391 = 3'b110;
      4'b0010: n2391 = 3'b110;
      4'b0001: n2391 = 3'b111;
      default: n2391 = 3'b111;
    endcase
  /*# T80_MCode.vhd:502:33 */
  always @*
    case (n2376)
      4'b1000: n2394 = 1'b0;
      4'b0100: n2394 = 1'b0;
      4'b0010: n2394 = 1'b0;
      4'b0001: n2394 = 1'b1;
      default: n2394 = 1'b0;
    endcase
  /*# T80_MCode.vhd:502:33 */
  always @*
    case (n2376)
      4'b1000: n2397 = 1'b0;
      4'b0100: n2397 = 1'b0;
      4'b0010: n2397 = 1'b1;
      4'b0001: n2397 = 1'b0;
      default: n2397 = 1'b0;
    endcase
  /*# T80_MCode.vhd:502:33 */
  always @*
    case (n2376)
      4'b1000: n2401 = 1'b1;
      4'b0100: n2401 = 1'b1;
      4'b0010: n2401 = 1'b0;
      4'b0001: n2401 = 1'b0;
      default: n2401 = 1'b0;
    endcase
  /*# T80_MCode.vhd:486:17 */
  assign n2403 = ir == 8'b00100010;
  /*# T80_MCode.vhd:521:17 */
  assign n2405 = ir == 8'b11111001;
  /*# T80_MCode.vhd:528:30 */
  assign n2406 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:533:42 */
  assign n2408 = n1884 == 2'b11;
  /*# T80_MCode.vhd:533:33 */
  assign n2411 = {1'b0, n1884, 1'b0};
  /*# T80_MCode.vhd:533:33 */
  assign n2413 = n2408 ? 4'b0111 : n2411;
  /*# T80_MCode.vhd:529:25 */
  assign n2415 = n2406 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:543:42 */
  assign n2417 = n1884 == 2'b11;
  /*# T80_MCode.vhd:543:33 */
  assign n2420 = {1'b0, n1884, 1'b1};
  /*# T80_MCode.vhd:543:33 */
  assign n2422 = n2417 ? 4'b1011 : n2420;
  /*# T80_MCode.vhd:540:25 */
  assign n2424 = n2406 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:551:25 */
  assign n2426 = n2406 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:528:25 */
  assign n2427 = {n2426, n2424, n2415};
  /*# T80_MCode.vhd:528:25 */
  always @*
    case (n2427)
      3'b100: n2429 = n1889;
      3'b010: n2429 = n1889;
      3'b001: n2429 = 3'b101;
      default: n2429 = n1889;
    endcase
  /*# T80_MCode.vhd:528:25 */
  always @*
    case (n2427)
      3'b100: n2433 = 4'b0000;
      3'b010: n2433 = 4'b1111;
      3'b001: n2433 = 4'b1111;
      default: n2433 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:528:25 */
  always @*
    case (n2427)
      3'b100: n2435 = 4'b0000;
      3'b010: n2435 = n2422;
      3'b001: n2435 = n2413;
      default: n2435 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:528:25 */
  always @*
    case (n2427)
      3'b100: n2439 = 3'b111;
      3'b010: n2439 = 3'b101;
      3'b001: n2439 = 3'b101;
      default: n2439 = 3'b111;
    endcase
  /*# T80_MCode.vhd:528:25 */
  always @*
    case (n2427)
      3'b100: n2443 = 1'b1;
      3'b010: n2443 = 1'b1;
      3'b001: n2443 = 1'b0;
      default: n2443 = 1'b0;
    endcase
  /*# T80_MCode.vhd:525:17 */
  assign n2445 = ir == 8'b11000101;
  /*# T80_MCode.vhd:525:32 */
  assign n2447 = ir == 8'b11010101;
  /*# T80_MCode.vhd:525:32 */
  assign n2448 = n2445 | n2447;
  /*# T80_MCode.vhd:525:43 */
  assign n2450 = ir == 8'b11100101;
  /*# T80_MCode.vhd:525:43 */
  assign n2451 = n2448 | n2450;
  /*# T80_MCode.vhd:525:54 */
  assign n2453 = ir == 8'b11110101;
  /*# T80_MCode.vhd:525:54 */
  assign n2454 = n2451 | n2453;
  /*# T80_MCode.vhd:558:30 */
  assign n2455 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:559:25 */
  assign n2457 = n2455 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:565:42 */
  assign n2459 = n1884 == 2'b11;
  /*# T80_MCode.vhd:565:33 */
  assign n2461 = {n1884, 1'b1};
  /*# T80_MCode.vhd:565:33 */
  assign n2463 = n2459 ? 3'b011 : n2461;
  /*# T80_MCode.vhd:565:33 */
  assign n2466 = n2459 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:561:25 */
  assign n2468 = n2455 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:574:42 */
  assign n2470 = n1884 == 2'b11;
  /*# T80_MCode.vhd:574:33 */
  assign n2472 = {n1884, 1'b0};
  /*# T80_MCode.vhd:574:33 */
  assign n2474 = n2470 ? 3'b111 : n2472;
  /*# T80_MCode.vhd:574:33 */
  assign n2477 = n2470 ? 1'b0 : 1'b0;
  /*# T80_MCode.vhd:571:25 */
  assign n2479 = n2455 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:558:25 */
  assign n2480 = {n2479, n2468, n2457};
  /*# T80_MCode.vhd:558:25 */
  always @*
    case (n2480)
      3'b100: n2484 = 4'b0111;
      3'b010: n2484 = 4'b0111;
      3'b001: n2484 = 4'b0000;
      default: n2484 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:558:25 */
  always @*
    case (n2480)
      3'b100: n2488 = 1'b1;
      3'b010: n2488 = 1'b1;
      3'b001: n2488 = 1'b0;
      default: n2488 = 1'b0;
    endcase
  /*# T80_MCode.vhd:558:25 */
  always @*
    case (n2480)
      3'b100: n2490 = n2474;
      3'b010: n2490 = n2463;
      3'b001: n2490 = 3'b000;
      default: n2490 = 3'b000;
    endcase
  /*# T80_MCode.vhd:558:25 */
  always @*
    case (n2480)
      3'b100: n2492 = n2477;
      3'b010: n2492 = n2466;
      3'b001: n2492 = 1'b0;
      default: n2492 = 1'b0;
    endcase
  /*# T80_MCode.vhd:558:25 */
  always @*
    case (n2480)
      3'b100: n2496 = 3'b111;
      3'b010: n2496 = 3'b101;
      3'b001: n2496 = 3'b101;
      default: n2496 = 3'b111;
    endcase
  /*# T80_MCode.vhd:555:17 */
  assign n2498 = ir == 8'b11000001;
  /*# T80_MCode.vhd:555:32 */
  assign n2500 = ir == 8'b11010001;
  /*# T80_MCode.vhd:555:32 */
  assign n2501 = n2498 | n2500;
  /*# T80_MCode.vhd:555:43 */
  assign n2503 = ir == 8'b11100001;
  /*# T80_MCode.vhd:555:43 */
  assign n2504 = n2501 | n2503;
  /*# T80_MCode.vhd:555:54 */
  assign n2506 = ir == 8'b11110001;
  /*# T80_MCode.vhd:555:54 */
  assign n2507 = n2504 | n2506;
  /*# T80_MCode.vhd:584:17 */
  assign n2509 = ir == 8'b11101011;
  /*# T80_MCode.vhd:589:17 */
  assign n2511 = ir == 8'b00001000;
  /*# T80_MCode.vhd:615:17 */
  assign n2513 = ir == 8'b11011001;
  /*# T80_MCode.vhd:641:38 */
  assign n2514 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:642:33 */
  assign n2516 = n2514 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:644:33 */
  assign n2518 = n2514 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:650:33 */
  assign n2520 = n2514 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:655:33 */
  assign n2522 = n2514 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:661:33 */
  assign n2524 = n2514 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:641:33 */
  assign n2525 = {n2524, n2522, n2520, n2518, n2516};
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2528 = 3'b101;
      5'b01000: n2528 = n1889;
      5'b00100: n2528 = 3'b100;
      5'b00010: n2528 = n1889;
      5'b00001: n2528 = n1889;
      default: n2528 = n1889;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2532 = 4'b1111;
      5'b01000: n2532 = 4'b0000;
      5'b00100: n2532 = 4'b0111;
      5'b00010: n2532 = 4'b0000;
      5'b00001: n2532 = 4'b0000;
      default: n2532 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2536 = 1'b0;
      5'b01000: n2536 = 1'b1;
      5'b00100: n2536 = 1'b0;
      5'b00010: n2536 = 1'b1;
      5'b00001: n2536 = 1'b0;
      default: n2536 = 1'b0;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2540 = 4'b0000;
      5'b01000: n2540 = 4'b0100;
      5'b00100: n2540 = 4'b0000;
      5'b00010: n2540 = 4'b0101;
      5'b00001: n2540 = 4'b0000;
      default: n2540 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2544 = 4'b0000;
      5'b01000: n2544 = 4'b0100;
      5'b00100: n2544 = 4'b0000;
      5'b00010: n2544 = 4'b0101;
      5'b00001: n2544 = 4'b0000;
      default: n2544 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2550 = 3'b111;
      5'b01000: n2550 = 3'b101;
      5'b00100: n2550 = 3'b101;
      5'b00010: n2550 = 3'b101;
      5'b00001: n2550 = 3'b101;
      default: n2550 = 3'b111;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2553 = 1'b0;
      5'b01000: n2553 = 1'b0;
      5'b00100: n2553 = 1'b0;
      5'b00010: n2553 = 1'b1;
      5'b00001: n2553 = 1'b0;
      default: n2553 = 1'b0;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2556 = 1'b0;
      5'b01000: n2556 = 1'b1;
      5'b00100: n2556 = 1'b0;
      5'b00010: n2556 = 1'b0;
      5'b00001: n2556 = 1'b0;
      default: n2556 = 1'b0;
    endcase
  /*# T80_MCode.vhd:641:33 */
  always @*
    case (n2525)
      5'b10000: n2560 = 1'b1;
      5'b01000: n2560 = 1'b0;
      5'b00100: n2560 = 1'b1;
      5'b00010: n2560 = 1'b0;
      5'b00001: n2560 = 1'b0;
      default: n2560 = 1'b0;
    endcase
  /*# T80_MCode.vhd:637:17 */
  assign n2562 = ir == 8'b11100011;
  /*# T80_MCode.vhd:670:17 */
  assign n2565 = ir == 8'b10000000;
  /*# T80_MCode.vhd:670:32 */
  assign n2567 = ir == 8'b10000001;
  /*# T80_MCode.vhd:670:32 */
  assign n2568 = n2565 | n2567;
  /*# T80_MCode.vhd:670:43 */
  assign n2570 = ir == 8'b10000010;
  /*# T80_MCode.vhd:670:43 */
  assign n2571 = n2568 | n2570;
  /*# T80_MCode.vhd:670:54 */
  assign n2573 = ir == 8'b10000011;
  /*# T80_MCode.vhd:670:54 */
  assign n2574 = n2571 | n2573;
  /*# T80_MCode.vhd:670:65 */
  assign n2576 = ir == 8'b10000100;
  /*# T80_MCode.vhd:670:65 */
  assign n2577 = n2574 | n2576;
  /*# T80_MCode.vhd:670:76 */
  assign n2579 = ir == 8'b10000101;
  /*# T80_MCode.vhd:670:76 */
  assign n2580 = n2577 | n2579;
  /*# T80_MCode.vhd:670:87 */
  assign n2582 = ir == 8'b10000111;
  /*# T80_MCode.vhd:670:87 */
  assign n2583 = n2580 | n2582;
  /*# T80_MCode.vhd:671:25 */
  assign n2585 = ir == 8'b10001000;
  /*# T80_MCode.vhd:671:25 */
  assign n2586 = n2583 | n2585;
  /*# T80_MCode.vhd:671:36 */
  assign n2588 = ir == 8'b10001001;
  /*# T80_MCode.vhd:671:36 */
  assign n2589 = n2586 | n2588;
  /*# T80_MCode.vhd:671:47 */
  assign n2591 = ir == 8'b10001010;
  /*# T80_MCode.vhd:671:47 */
  assign n2592 = n2589 | n2591;
  /*# T80_MCode.vhd:671:58 */
  assign n2594 = ir == 8'b10001011;
  /*# T80_MCode.vhd:671:58 */
  assign n2595 = n2592 | n2594;
  /*# T80_MCode.vhd:671:69 */
  assign n2597 = ir == 8'b10001100;
  /*# T80_MCode.vhd:671:69 */
  assign n2598 = n2595 | n2597;
  /*# T80_MCode.vhd:671:80 */
  assign n2600 = ir == 8'b10001101;
  /*# T80_MCode.vhd:671:80 */
  assign n2601 = n2598 | n2600;
  /*# T80_MCode.vhd:671:91 */
  assign n2603 = ir == 8'b10001111;
  /*# T80_MCode.vhd:671:91 */
  assign n2604 = n2601 | n2603;
  /*# T80_MCode.vhd:672:25 */
  assign n2606 = ir == 8'b10010000;
  /*# T80_MCode.vhd:672:25 */
  assign n2607 = n2604 | n2606;
  /*# T80_MCode.vhd:672:36 */
  assign n2609 = ir == 8'b10010001;
  /*# T80_MCode.vhd:672:36 */
  assign n2610 = n2607 | n2609;
  /*# T80_MCode.vhd:672:47 */
  assign n2612 = ir == 8'b10010010;
  /*# T80_MCode.vhd:672:47 */
  assign n2613 = n2610 | n2612;
  /*# T80_MCode.vhd:672:58 */
  assign n2615 = ir == 8'b10010011;
  /*# T80_MCode.vhd:672:58 */
  assign n2616 = n2613 | n2615;
  /*# T80_MCode.vhd:672:69 */
  assign n2618 = ir == 8'b10010100;
  /*# T80_MCode.vhd:672:69 */
  assign n2619 = n2616 | n2618;
  /*# T80_MCode.vhd:672:80 */
  assign n2621 = ir == 8'b10010101;
  /*# T80_MCode.vhd:672:80 */
  assign n2622 = n2619 | n2621;
  /*# T80_MCode.vhd:672:91 */
  assign n2624 = ir == 8'b10010111;
  /*# T80_MCode.vhd:672:91 */
  assign n2625 = n2622 | n2624;
  /*# T80_MCode.vhd:673:25 */
  assign n2627 = ir == 8'b10011000;
  /*# T80_MCode.vhd:673:25 */
  assign n2628 = n2625 | n2627;
  /*# T80_MCode.vhd:673:36 */
  assign n2630 = ir == 8'b10011001;
  /*# T80_MCode.vhd:673:36 */
  assign n2631 = n2628 | n2630;
  /*# T80_MCode.vhd:673:47 */
  assign n2633 = ir == 8'b10011010;
  /*# T80_MCode.vhd:673:47 */
  assign n2634 = n2631 | n2633;
  /*# T80_MCode.vhd:673:58 */
  assign n2636 = ir == 8'b10011011;
  /*# T80_MCode.vhd:673:58 */
  assign n2637 = n2634 | n2636;
  /*# T80_MCode.vhd:673:69 */
  assign n2639 = ir == 8'b10011100;
  /*# T80_MCode.vhd:673:69 */
  assign n2640 = n2637 | n2639;
  /*# T80_MCode.vhd:673:80 */
  assign n2642 = ir == 8'b10011101;
  /*# T80_MCode.vhd:673:80 */
  assign n2643 = n2640 | n2642;
  /*# T80_MCode.vhd:673:91 */
  assign n2645 = ir == 8'b10011111;
  /*# T80_MCode.vhd:673:91 */
  assign n2646 = n2643 | n2645;
  /*# T80_MCode.vhd:674:25 */
  assign n2648 = ir == 8'b10100000;
  /*# T80_MCode.vhd:674:25 */
  assign n2649 = n2646 | n2648;
  /*# T80_MCode.vhd:674:36 */
  assign n2651 = ir == 8'b10100001;
  /*# T80_MCode.vhd:674:36 */
  assign n2652 = n2649 | n2651;
  /*# T80_MCode.vhd:674:47 */
  assign n2654 = ir == 8'b10100010;
  /*# T80_MCode.vhd:674:47 */
  assign n2655 = n2652 | n2654;
  /*# T80_MCode.vhd:674:58 */
  assign n2657 = ir == 8'b10100011;
  /*# T80_MCode.vhd:674:58 */
  assign n2658 = n2655 | n2657;
  /*# T80_MCode.vhd:674:69 */
  assign n2660 = ir == 8'b10100100;
  /*# T80_MCode.vhd:674:69 */
  assign n2661 = n2658 | n2660;
  /*# T80_MCode.vhd:674:80 */
  assign n2663 = ir == 8'b10100101;
  /*# T80_MCode.vhd:674:80 */
  assign n2664 = n2661 | n2663;
  /*# T80_MCode.vhd:674:91 */
  assign n2666 = ir == 8'b10100111;
  /*# T80_MCode.vhd:674:91 */
  assign n2667 = n2664 | n2666;
  /*# T80_MCode.vhd:675:25 */
  assign n2669 = ir == 8'b10101000;
  /*# T80_MCode.vhd:675:25 */
  assign n2670 = n2667 | n2669;
  /*# T80_MCode.vhd:675:36 */
  assign n2672 = ir == 8'b10101001;
  /*# T80_MCode.vhd:675:36 */
  assign n2673 = n2670 | n2672;
  /*# T80_MCode.vhd:675:47 */
  assign n2675 = ir == 8'b10101010;
  /*# T80_MCode.vhd:675:47 */
  assign n2676 = n2673 | n2675;
  /*# T80_MCode.vhd:675:58 */
  assign n2678 = ir == 8'b10101011;
  /*# T80_MCode.vhd:675:58 */
  assign n2679 = n2676 | n2678;
  /*# T80_MCode.vhd:675:69 */
  assign n2681 = ir == 8'b10101100;
  /*# T80_MCode.vhd:675:69 */
  assign n2682 = n2679 | n2681;
  /*# T80_MCode.vhd:675:80 */
  assign n2684 = ir == 8'b10101101;
  /*# T80_MCode.vhd:675:80 */
  assign n2685 = n2682 | n2684;
  /*# T80_MCode.vhd:675:91 */
  assign n2687 = ir == 8'b10101111;
  /*# T80_MCode.vhd:675:91 */
  assign n2688 = n2685 | n2687;
  /*# T80_MCode.vhd:676:25 */
  assign n2690 = ir == 8'b10110000;
  /*# T80_MCode.vhd:676:25 */
  assign n2691 = n2688 | n2690;
  /*# T80_MCode.vhd:676:36 */
  assign n2693 = ir == 8'b10110001;
  /*# T80_MCode.vhd:676:36 */
  assign n2694 = n2691 | n2693;
  /*# T80_MCode.vhd:676:47 */
  assign n2696 = ir == 8'b10110010;
  /*# T80_MCode.vhd:676:47 */
  assign n2697 = n2694 | n2696;
  /*# T80_MCode.vhd:676:58 */
  assign n2699 = ir == 8'b10110011;
  /*# T80_MCode.vhd:676:58 */
  assign n2700 = n2697 | n2699;
  /*# T80_MCode.vhd:676:69 */
  assign n2702 = ir == 8'b10110100;
  /*# T80_MCode.vhd:676:69 */
  assign n2703 = n2700 | n2702;
  /*# T80_MCode.vhd:676:80 */
  assign n2705 = ir == 8'b10110101;
  /*# T80_MCode.vhd:676:80 */
  assign n2706 = n2703 | n2705;
  /*# T80_MCode.vhd:676:91 */
  assign n2708 = ir == 8'b10110111;
  /*# T80_MCode.vhd:676:91 */
  assign n2709 = n2706 | n2708;
  /*# T80_MCode.vhd:677:25 */
  assign n2711 = ir == 8'b10111000;
  /*# T80_MCode.vhd:677:25 */
  assign n2712 = n2709 | n2711;
  /*# T80_MCode.vhd:677:36 */
  assign n2714 = ir == 8'b10111001;
  /*# T80_MCode.vhd:677:36 */
  assign n2715 = n2712 | n2714;
  /*# T80_MCode.vhd:677:47 */
  assign n2717 = ir == 8'b10111010;
  /*# T80_MCode.vhd:677:47 */
  assign n2718 = n2715 | n2717;
  /*# T80_MCode.vhd:677:58 */
  assign n2720 = ir == 8'b10111011;
  /*# T80_MCode.vhd:677:58 */
  assign n2721 = n2718 | n2720;
  /*# T80_MCode.vhd:677:69 */
  assign n2723 = ir == 8'b10111100;
  /*# T80_MCode.vhd:677:69 */
  assign n2724 = n2721 | n2723;
  /*# T80_MCode.vhd:677:80 */
  assign n2726 = ir == 8'b10111101;
  /*# T80_MCode.vhd:677:80 */
  assign n2727 = n2724 | n2726;
  /*# T80_MCode.vhd:677:91 */
  assign n2729 = ir == 8'b10111111;
  /*# T80_MCode.vhd:677:91 */
  assign n2730 = n2727 | n2729;
  /*# T80_MCode.vhd:700:30 */
  assign n2731 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:701:25 */
  assign n2733 = n2731 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:703:25 */
  assign n2736 = n2731 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:700:25 */
  assign n2737 = {n2736, n2733};
  /*# T80_MCode.vhd:700:25 */
  always @*
    case (n2737)
      2'b10: n2740 = 1'b1;
      2'b01: n2740 = 1'b0;
      default: n2740 = 1'b0;
    endcase
  /*# T80_MCode.vhd:700:25 */
  always @*
    case (n2737)
      2'b10: n2742 = 3'b111;
      2'b01: n2742 = 3'b000;
      default: n2742 = 3'b000;
    endcase
  /*# T80_MCode.vhd:700:25 */
  always @*
    case (n2737)
      2'b10: n2744 = n1883;
      2'b01: n2744 = 3'b000;
      default: n2744 = 3'b000;
    endcase
  /*# T80_MCode.vhd:700:25 */
  always @*
    case (n2737)
      2'b10: n2747 = 1'b1;
      2'b01: n2747 = 1'b0;
      default: n2747 = 1'b0;
    endcase
  /*# T80_MCode.vhd:700:25 */
  always @*
    case (n2737)
      2'b10: n2750 = 3'b111;
      2'b01: n2750 = 3'b010;
      default: n2750 = 3'b111;
    endcase
  /*# T80_MCode.vhd:690:17 */
  assign n2752 = ir == 8'b10000110;
  /*# T80_MCode.vhd:690:32 */
  assign n2754 = ir == 8'b10001110;
  /*# T80_MCode.vhd:690:32 */
  assign n2755 = n2752 | n2754;
  /*# T80_MCode.vhd:690:43 */
  assign n2757 = ir == 8'b10010110;
  /*# T80_MCode.vhd:690:43 */
  assign n2758 = n2755 | n2757;
  /*# T80_MCode.vhd:690:54 */
  assign n2760 = ir == 8'b10011110;
  /*# T80_MCode.vhd:690:54 */
  assign n2761 = n2758 | n2760;
  /*# T80_MCode.vhd:690:65 */
  assign n2763 = ir == 8'b10100110;
  /*# T80_MCode.vhd:690:65 */
  assign n2764 = n2761 | n2763;
  /*# T80_MCode.vhd:690:76 */
  assign n2766 = ir == 8'b10101110;
  /*# T80_MCode.vhd:690:76 */
  assign n2767 = n2764 | n2766;
  /*# T80_MCode.vhd:690:87 */
  assign n2769 = ir == 8'b10110110;
  /*# T80_MCode.vhd:690:87 */
  assign n2770 = n2767 | n2769;
  /*# T80_MCode.vhd:690:98 */
  assign n2772 = ir == 8'b10111110;
  /*# T80_MCode.vhd:690:98 */
  assign n2773 = n2770 | n2772;
  /*# T80_MCode.vhd:720:35 */
  assign n2775 = mcycle == 3'b010;
  /*# T80_MCode.vhd:720:25 */
  assign n2779 = n2775 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:720:25 */
  assign n2782 = n2775 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:720:25 */
  assign n2784 = n2775 ? 3'b111 : 3'b000;
  /*# T80_MCode.vhd:720:25 */
  assign n2786 = n2775 ? n1883 : 3'b000;
  /*# T80_MCode.vhd:720:25 */
  assign n2789 = n2775 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:710:17 */
  assign n2791 = ir == 8'b11000110;
  /*# T80_MCode.vhd:710:32 */
  assign n2793 = ir == 8'b11001110;
  /*# T80_MCode.vhd:710:32 */
  assign n2794 = n2791 | n2793;
  /*# T80_MCode.vhd:710:43 */
  assign n2796 = ir == 8'b11010110;
  /*# T80_MCode.vhd:710:43 */
  assign n2797 = n2794 | n2796;
  /*# T80_MCode.vhd:710:54 */
  assign n2799 = ir == 8'b11011110;
  /*# T80_MCode.vhd:710:54 */
  assign n2800 = n2797 | n2799;
  /*# T80_MCode.vhd:710:65 */
  assign n2802 = ir == 8'b11100110;
  /*# T80_MCode.vhd:710:65 */
  assign n2803 = n2800 | n2802;
  /*# T80_MCode.vhd:710:76 */
  assign n2805 = ir == 8'b11101110;
  /*# T80_MCode.vhd:710:76 */
  assign n2806 = n2803 | n2805;
  /*# T80_MCode.vhd:710:87 */
  assign n2808 = ir == 8'b11110110;
  /*# T80_MCode.vhd:710:87 */
  assign n2809 = n2806 | n2808;
  /*# T80_MCode.vhd:710:98 */
  assign n2811 = ir == 8'b11111110;
  /*# T80_MCode.vhd:710:98 */
  assign n2812 = n2809 | n2811;
  /*# T80_MCode.vhd:727:17 */
  assign n2814 = ir == 8'b00000100;
  /*# T80_MCode.vhd:727:32 */
  assign n2816 = ir == 8'b00001100;
  /*# T80_MCode.vhd:727:32 */
  assign n2817 = n2814 | n2816;
  /*# T80_MCode.vhd:727:43 */
  assign n2819 = ir == 8'b00010100;
  /*# T80_MCode.vhd:727:43 */
  assign n2820 = n2817 | n2819;
  /*# T80_MCode.vhd:727:54 */
  assign n2822 = ir == 8'b00011100;
  /*# T80_MCode.vhd:727:54 */
  assign n2823 = n2820 | n2822;
  /*# T80_MCode.vhd:727:65 */
  assign n2825 = ir == 8'b00100100;
  /*# T80_MCode.vhd:727:65 */
  assign n2826 = n2823 | n2825;
  /*# T80_MCode.vhd:727:76 */
  assign n2828 = ir == 8'b00101100;
  /*# T80_MCode.vhd:727:76 */
  assign n2829 = n2826 | n2828;
  /*# T80_MCode.vhd:727:87 */
  assign n2831 = ir == 8'b00111100;
  /*# T80_MCode.vhd:727:87 */
  assign n2832 = n2829 | n2831;
  /*# T80_MCode.vhd:738:30 */
  assign n2833 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:739:25 */
  assign n2835 = n2833 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:741:25 */
  assign n2837 = n2833 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:750:25 */
  assign n2839 = n2833 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:738:25 */
  assign n2840 = {n2839, n2837, n2835};
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2842 = n1889;
      3'b010: n2842 = 3'b100;
      3'b001: n2842 = n1889;
      default: n2842 = n1889;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2845 = 1'b0;
      3'b010: n2845 = 1'b1;
      3'b001: n2845 = 1'b0;
      default: n2845 = 1'b0;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2847 = 3'b000;
      3'b010: n2847 = n1882;
      3'b001: n2847 = 3'b000;
      default: n2847 = 3'b000;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2850 = 4'b0000;
      3'b010: n2850 = 4'b1010;
      3'b001: n2850 = 4'b0000;
      default: n2850 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2852 = n1892;
      3'b010: n2852 = 4'b0000;
      3'b001: n2852 = n1892;
      default: n2852 = n1892;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2855 = 1'b0;
      3'b010: n2855 = 1'b1;
      3'b001: n2855 = 1'b0;
      default: n2855 = 1'b0;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2858 = 1'b0;
      3'b010: n2858 = 1'b1;
      3'b001: n2858 = 1'b0;
      default: n2858 = 1'b0;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2862 = 3'b111;
      3'b010: n2862 = 3'b010;
      3'b001: n2862 = 3'b010;
      default: n2862 = 3'b111;
    endcase
  /*# T80_MCode.vhd:738:25 */
  always @*
    case (n2840)
      3'b100: n2865 = 1'b1;
      3'b010: n2865 = 1'b0;
      3'b001: n2865 = 1'b0;
      default: n2865 = 1'b0;
    endcase
  /*# T80_MCode.vhd:735:17 */
  assign n2867 = ir == 8'b00110100;
  /*# T80_MCode.vhd:754:17 */
  assign n2869 = ir == 8'b00000101;
  /*# T80_MCode.vhd:754:32 */
  assign n2871 = ir == 8'b00001101;
  /*# T80_MCode.vhd:754:32 */
  assign n2872 = n2869 | n2871;
  /*# T80_MCode.vhd:754:43 */
  assign n2874 = ir == 8'b00010101;
  /*# T80_MCode.vhd:754:43 */
  assign n2875 = n2872 | n2874;
  /*# T80_MCode.vhd:754:54 */
  assign n2877 = ir == 8'b00011101;
  /*# T80_MCode.vhd:754:54 */
  assign n2878 = n2875 | n2877;
  /*# T80_MCode.vhd:754:65 */
  assign n2880 = ir == 8'b00100101;
  /*# T80_MCode.vhd:754:65 */
  assign n2881 = n2878 | n2880;
  /*# T80_MCode.vhd:754:76 */
  assign n2883 = ir == 8'b00101101;
  /*# T80_MCode.vhd:754:76 */
  assign n2884 = n2881 | n2883;
  /*# T80_MCode.vhd:754:87 */
  assign n2886 = ir == 8'b00111101;
  /*# T80_MCode.vhd:754:87 */
  assign n2887 = n2884 | n2886;
  /*# T80_MCode.vhd:765:30 */
  assign n2888 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:766:25 */
  assign n2890 = n2888 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:768:25 */
  assign n2892 = n2888 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:777:25 */
  assign n2894 = n2888 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:765:25 */
  assign n2895 = {n2894, n2892, n2890};
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2897 = n1889;
      3'b010: n2897 = 3'b100;
      3'b001: n2897 = n1889;
      default: n2897 = n1889;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2900 = 1'b0;
      3'b010: n2900 = 1'b1;
      3'b001: n2900 = 1'b0;
      default: n2900 = 1'b0;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2902 = 3'b000;
      3'b010: n2902 = n1882;
      3'b001: n2902 = 3'b000;
      default: n2902 = 3'b000;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2905 = 4'b0000;
      3'b010: n2905 = 4'b1010;
      3'b001: n2905 = 4'b0000;
      default: n2905 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2907 = n1892;
      3'b010: n2907 = 4'b0010;
      3'b001: n2907 = n1892;
      default: n2907 = n1892;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2910 = 1'b0;
      3'b010: n2910 = 1'b1;
      3'b001: n2910 = 1'b0;
      default: n2910 = 1'b0;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2913 = 1'b0;
      3'b010: n2913 = 1'b1;
      3'b001: n2913 = 1'b0;
      default: n2913 = 1'b0;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2917 = 3'b111;
      3'b010: n2917 = 3'b010;
      3'b001: n2917 = 3'b010;
      default: n2917 = 3'b111;
    endcase
  /*# T80_MCode.vhd:765:25 */
  always @*
    case (n2895)
      3'b100: n2920 = 1'b1;
      3'b010: n2920 = 1'b0;
      3'b001: n2920 = 1'b0;
      default: n2920 = 1'b0;
    endcase
  /*# T80_MCode.vhd:762:17 */
  assign n2922 = ir == 8'b00110101;
  /*# T80_MCode.vhd:783:17 */
  assign n2925 = ir == 8'b00100111;
  /*# T80_MCode.vhd:789:17 */
  assign n2927 = ir == 8'b00101111;
  /*# T80_MCode.vhd:792:17 */
  assign n2929 = ir == 8'b00111111;
  /*# T80_MCode.vhd:795:17 */
  assign n2931 = ir == 8'b00110111;
  /*# T80_MCode.vhd:802:38 */
  assign n2932 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:803:33 */
  assign n2934 = n2932 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:808:33 */
  assign n2936 = n2932 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:813:33 */
  assign n2938 = n2932 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:802:33 */
  assign n2939 = {n2938, n2936, n2934};
  /*# T80_MCode.vhd:802:33 */
  always @*
    case (n2939)
      3'b100: n2941 = n1889;
      3'b010: n2941 = n1889;
      3'b001: n2941 = 3'b101;
      default: n2941 = n1889;
    endcase
  /*# T80_MCode.vhd:802:33 */
  always @*
    case (n2939)
      3'b100: n2945 = 4'b0000;
      3'b010: n2945 = 4'b1111;
      3'b001: n2945 = 4'b1111;
      default: n2945 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:802:33 */
  always @*
    case (n2939)
      3'b100: n2949 = 4'b0000;
      3'b010: n2949 = 4'b1100;
      3'b001: n2949 = 4'b1101;
      default: n2949 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:802:33 */
  always @*
    case (n2939)
      3'b100: n2953 = 3'b111;
      3'b010: n2953 = 3'b101;
      3'b001: n2953 = 3'b101;
      default: n2953 = 3'b111;
    endcase
  /*# T80_MCode.vhd:802:33 */
  always @*
    case (n2939)
      3'b100: n2957 = 1'b1;
      3'b010: n2957 = 1'b1;
      3'b001: n2957 = 1'b0;
      default: n2957 = 1'b0;
    endcase
  /*# T80_MCode.vhd:820:38 */
  assign n2958 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:821:33 */
  assign n2960 = n2958 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:827:33 */
  assign n2962 = n2958 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:833:33 */
  assign n2964 = n2958 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:836:33 */
  assign n2966 = n2958 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:839:33 */
  assign n2968 = n2958 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:820:33 */
  assign n2969 = {n2968, n2966, n2964, n2962, n2960};
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2971 = n1889;
      5'b01000: n2971 = n1889;
      5'b00100: n2971 = n1889;
      5'b00010: n2971 = n1889;
      5'b00001: n2971 = 3'b101;
      default: n2971 = n1889;
    endcase
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2974 = 1'b0;
      5'b01000: n2974 = 1'b1;
      5'b00100: n2974 = 1'b0;
      5'b00010: n2974 = 1'b0;
      5'b00001: n2974 = 1'b0;
      default: n2974 = 1'b0;
    endcase
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2978 = 4'b0000;
      5'b01000: n2978 = 4'b0000;
      5'b00100: n2978 = 4'b0000;
      5'b00010: n2978 = 4'b1111;
      5'b00001: n2978 = 4'b1111;
      default: n2978 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2982 = 4'b0000;
      5'b01000: n2982 = 4'b0000;
      5'b00100: n2982 = 4'b0000;
      5'b00010: n2982 = 4'b1100;
      5'b00001: n2982 = 4'b1101;
      default: n2982 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2986 = 3'b111;
      5'b01000: n2986 = 3'b111;
      5'b00100: n2986 = 3'b111;
      5'b00010: n2986 = 3'b101;
      5'b00001: n2986 = 3'b101;
      default: n2986 = 3'b111;
    endcase
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2989 = 1'b1;
      5'b01000: n2989 = 1'b0;
      5'b00100: n2989 = 1'b0;
      5'b00010: n2989 = 1'b0;
      5'b00001: n2989 = 1'b0;
      default: n2989 = 1'b0;
    endcase
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2993 = 1'b0;
      5'b01000: n2993 = 1'b1;
      5'b00100: n2993 = 1'b0;
      5'b00010: n2993 = 1'b0;
      5'b00001: n2993 = 1'b1;
      default: n2993 = 1'b0;
    endcase
  /*# T80_MCode.vhd:820:33 */
  always @*
    case (n2969)
      5'b10000: n2997 = 1'b0;
      5'b01000: n2997 = 1'b0;
      5'b00100: n2997 = 1'b1;
      5'b00010: n2997 = 1'b1;
      5'b00001: n2997 = 1'b0;
      default: n2997 = 1'b0;
    endcase
  /*# T80_MCode.vhd:817:25 */
  assign n3000 = intcycle ? 3'b101 : 3'b001;
  /*# T80_MCode.vhd:817:25 */
  assign n3001 = intcycle ? n2971 : n1889;
  /*# T80_MCode.vhd:817:25 */
  assign n3003 = intcycle ? n2974 : 1'b0;
  /*# T80_MCode.vhd:817:25 */
  assign n3005 = intcycle ? n2978 : 4'b0000;
  /*# T80_MCode.vhd:817:25 */
  assign n3007 = intcycle ? n2982 : 4'b0000;
  /*# T80_MCode.vhd:817:25 */
  assign n3009 = intcycle ? n2986 : 3'b111;
  /*# T80_MCode.vhd:817:25 */
  assign n3011 = intcycle ? n2989 : 1'b0;
  /*# T80_MCode.vhd:817:25 */
  assign n3013 = intcycle ? n2993 : 1'b0;
  /*# T80_MCode.vhd:817:25 */
  assign n3015 = intcycle ? n2997 : 1'b0;
  /*# T80_MCode.vhd:799:25 */
  assign n3017 = nmicycle ? 3'b011 : n3000;
  /*# T80_MCode.vhd:799:25 */
  assign n3018 = nmicycle ? n2941 : n3001;
  /*# T80_MCode.vhd:799:25 */
  assign n3020 = nmicycle ? 1'b0 : n3003;
  /*# T80_MCode.vhd:799:25 */
  assign n3021 = nmicycle ? n2945 : n3005;
  /*# T80_MCode.vhd:799:25 */
  assign n3022 = nmicycle ? n2949 : n3007;
  /*# T80_MCode.vhd:799:25 */
  assign n3023 = nmicycle ? n2953 : n3009;
  /*# T80_MCode.vhd:799:25 */
  assign n3025 = nmicycle ? 1'b0 : n3011;
  /*# T80_MCode.vhd:799:25 */
  assign n3027 = nmicycle ? 1'b0 : n3013;
  /*# T80_MCode.vhd:799:25 */
  assign n3028 = nmicycle ? n2957 : n3015;
  /*# T80_MCode.vhd:798:17 */
  assign n3030 = ir == 8'b00000000;
  /*# T80_MCode.vhd:846:17 */
  assign n3032 = ir == 8'b01110110;
  /*# T80_MCode.vhd:849:17 */
  assign n3034 = ir == 8'b11110011;
  /*# T80_MCode.vhd:852:17 */
  assign n3036 = ir == 8'b11111011;
  /*# T80_MCode.vhd:860:30 */
  assign n3037 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:867:60 */
  assign n3039 = ir[5:4]; // extract
  /*# T80_MCode.vhd:867:38 */
  assign n3040 = {29'b0, n3039};  // uext
  /*# T80_MCode.vhd:869:70 */
  assign n3041 = ir[5:4]; // extract
  /*# T80_MCode.vhd:868:33 */
  assign n3044 = n3040 == 31'b0000000000000000000000000000000;
  /*# T80_MCode.vhd:868:39 */
  assign n3046 = n3040 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:868:39 */
  assign n3047 = n3044 | n3046;
  /*# T80_MCode.vhd:868:41 */
  assign n3049 = n3040 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:868:41 */
  assign n3050 = n3047 | n3049;
  /*# T80_MCode.vhd:867:33 */
  always @*
    case (n3050)
      1'b1: n3052 = 1'b1;
      default: n3052 = 1'b0;
    endcase
  /*# T80_MCode.vhd:867:33 */
  always @*
    case (n3050)
      1'b1: n3054 = n3041;
      default: n3054 = 2'b00;
    endcase
  /*# T80_MCode.vhd:867:33 */
  always @*
    case (n3050)
      1'b1: n3057 = 1'b0;
      default: n3057 = 1'b1;
    endcase
  /*# T80_MCode.vhd:861:25 */
  assign n3059 = n3037 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:883:60 */
  assign n3061 = ir[5:4]; // extract
  /*# T80_MCode.vhd:883:38 */
  assign n3062 = {29'b0, n3061};  // uext
  /*# T80_MCode.vhd:885:70 */
  assign n3063 = ir[5:4]; // extract
  /*# T80_MCode.vhd:884:33 */
  assign n3065 = n3062 == 31'b0000000000000000000000000000000;
  /*# T80_MCode.vhd:884:39 */
  assign n3067 = n3062 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:884:39 */
  assign n3068 = n3065 | n3067;
  /*# T80_MCode.vhd:884:41 */
  assign n3070 = n3062 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:884:41 */
  assign n3071 = n3068 | n3070;
  /*# T80_MCode.vhd:883:33 */
  always @*
    case (n3071)
      1'b1: n3074 = 1'b0;
      default: n3074 = 1'b1;
    endcase
  /*# T80_MCode.vhd:883:33 */
  always @*
    case (n3071)
      1'b1: n3076 = n3063;
      default: n3076 = 2'b00;
    endcase
  /*# T80_MCode.vhd:883:33 */
  always @*
    case (n3071)
      1'b1: n3079 = 1'b0;
      default: n3079 = 1'b1;
    endcase
  /*# T80_MCode.vhd:877:25 */
  assign n3081 = n3037 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:860:25 */
  assign n3082 = {n3081, n3059};
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3084 = n1889;
      2'b01: n3084 = 3'b100;
      default: n3084 = n1889;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3088 = 1'b1;
      2'b01: n3088 = 1'b1;
      default: n3088 = 1'b0;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3090 = 3'b100;
      2'b01: n3090 = 3'b101;
      default: n3090 = 3'b000;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3092 = n3074;
      2'b01: n3092 = n3052;
      default: n3092 = 1'b0;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3094 = n3076;
      2'b01: n3094 = n3054;
      default: n3094 = 2'b00;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3096 = n3079;
      2'b01: n3096 = n3057;
      default: n3096 = 1'b0;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3099 = 4'b0001;
      2'b01: n3099 = 4'b0000;
      default: n3099 = n1892;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3103 = 1'b1;
      2'b01: n3103 = 1'b1;
      default: n3103 = 1'b0;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3107 = 1'b1;
      2'b01: n3107 = 1'b1;
      default: n3107 = 1'b0;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3110 = 2'b00;
      2'b01: n3110 = 2'b11;
      default: n3110 = 2'b00;
    endcase
  /*# T80_MCode.vhd:860:25 */
  always @*
    case (n3082)
      2'b10: n3114 = 1'b1;
      2'b01: n3114 = 1'b1;
      default: n3114 = 1'b0;
    endcase
  /*# T80_MCode.vhd:857:17 */
  assign n3116 = ir == 8'b00001001;
  /*# T80_MCode.vhd:857:32 */
  assign n3118 = ir == 8'b00011001;
  /*# T80_MCode.vhd:857:32 */
  assign n3119 = n3116 | n3118;
  /*# T80_MCode.vhd:857:43 */
  assign n3121 = ir == 8'b00101001;
  /*# T80_MCode.vhd:857:43 */
  assign n3122 = n3119 | n3121;
  /*# T80_MCode.vhd:857:54 */
  assign n3124 = ir == 8'b00111001;
  /*# T80_MCode.vhd:857:54 */
  assign n3125 = n3122 | n3124;
  /*# T80_MCode.vhd:892:17 */
  assign n3128 = ir == 8'b00000011;
  /*# T80_MCode.vhd:892:32 */
  assign n3130 = ir == 8'b00010011;
  /*# T80_MCode.vhd:892:32 */
  assign n3131 = n3128 | n3130;
  /*# T80_MCode.vhd:892:43 */
  assign n3133 = ir == 8'b00100011;
  /*# T80_MCode.vhd:892:43 */
  assign n3134 = n3131 | n3133;
  /*# T80_MCode.vhd:892:54 */
  assign n3136 = ir == 8'b00110011;
  /*# T80_MCode.vhd:892:54 */
  assign n3137 = n3134 | n3136;
  /*# T80_MCode.vhd:897:17 */
  assign n3140 = ir == 8'b00001011;
  /*# T80_MCode.vhd:897:32 */
  assign n3142 = ir == 8'b00011011;
  /*# T80_MCode.vhd:897:32 */
  assign n3143 = n3140 | n3142;
  /*# T80_MCode.vhd:897:43 */
  assign n3145 = ir == 8'b00101011;
  /*# T80_MCode.vhd:897:43 */
  assign n3146 = n3143 | n3145;
  /*# T80_MCode.vhd:897:54 */
  assign n3148 = ir == 8'b00111011;
  /*# T80_MCode.vhd:897:54 */
  assign n3149 = n3146 | n3148;
  /*# T80_MCode.vhd:904:17 */
  assign n3152 = ir == 8'b00000111;
  /*# T80_MCode.vhd:906:25 */
  assign n3154 = ir == 8'b00010111;
  /*# T80_MCode.vhd:906:25 */
  assign n3155 = n3152 | n3154;
  /*# T80_MCode.vhd:908:25 */
  assign n3157 = ir == 8'b00001111;
  /*# T80_MCode.vhd:908:25 */
  assign n3158 = n3155 | n3157;
  /*# T80_MCode.vhd:910:25 */
  assign n3160 = ir == 8'b00011111;
  /*# T80_MCode.vhd:910:25 */
  assign n3161 = n3158 | n3160;
  /*# T80_MCode.vhd:921:30 */
  assign n3162 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:922:25 */
  assign n3164 = n3162 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:925:25 */
  assign n3166 = n3162 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:921:25 */
  assign n3167 = {n3166, n3164};
  /*# T80_MCode.vhd:921:25 */
  always @*
    case (n3167)
      2'b10: n3171 = 1'b1;
      2'b01: n3171 = 1'b1;
      default: n3171 = 1'b0;
    endcase
  /*# T80_MCode.vhd:921:25 */
  always @*
    case (n3167)
      2'b10: n3174 = 1'b1;
      2'b01: n3174 = 1'b0;
      default: n3174 = 1'b0;
    endcase
  /*# T80_MCode.vhd:921:25 */
  always @*
    case (n3167)
      2'b10: n3177 = 1'b0;
      2'b01: n3177 = 1'b1;
      default: n3177 = 1'b0;
    endcase
  /*# T80_MCode.vhd:921:25 */
  always @*
    case (n3167)
      2'b10: n3180 = 1'b1;
      2'b01: n3180 = 1'b0;
      default: n3180 = 1'b0;
    endcase
  /*# T80_MCode.vhd:918:17 */
  assign n3182 = ir == 8'b11000011;
  /*# T80_MCode.vhd:990:38 */
  assign n3184 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:991:33 */
  assign n3186 = n3184 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:997:73 */
  assign n3188 = ir[5:3]; // extract
  /*# T80_MCode.vhd:178:47 */
  assign n3193 = f[6]; // extract
  /*# T80_MCode.vhd:178:56 */
  assign n3194 = ~n3193;
  /*# T80_MCode.vhd:178:25 */
  assign n3196 = n3188 == 3'b000;
  /*# T80_MCode.vhd:179:47 */
  assign n3197 = f[6]; // extract
  /*# T80_MCode.vhd:179:25 */
  assign n3199 = n3188 == 3'b001;
  /*# T80_MCode.vhd:180:47 */
  assign n3200 = f[0]; // extract
  /*# T80_MCode.vhd:180:56 */
  assign n3201 = ~n3200;
  /*# T80_MCode.vhd:180:25 */
  assign n3203 = n3188 == 3'b010;
  /*# T80_MCode.vhd:181:47 */
  assign n3204 = f[0]; // extract
  /*# T80_MCode.vhd:181:25 */
  assign n3206 = n3188 == 3'b011;
  /*# T80_MCode.vhd:182:47 */
  assign n3207 = f[2]; // extract
  /*# T80_MCode.vhd:182:56 */
  assign n3208 = ~n3207;
  /*# T80_MCode.vhd:182:25 */
  assign n3210 = n3188 == 3'b100;
  /*# T80_MCode.vhd:183:47 */
  assign n3211 = f[2]; // extract
  /*# T80_MCode.vhd:183:25 */
  assign n3213 = n3188 == 3'b101;
  /*# T80_MCode.vhd:184:47 */
  assign n3214 = f[7]; // extract
  /*# T80_MCode.vhd:184:56 */
  assign n3215 = ~n3214;
  /*# T80_MCode.vhd:184:25 */
  assign n3217 = n3188 == 3'b110;
  /*# T80_MCode.vhd:185:47 */
  assign n3218 = f[7]; // extract
  /*# T80_MCode.vhd:185:25 */
  assign n3220 = n3188 == 3'b111;
  /*# T80_MCode.vhd:177:25 */
  assign n3221 = {n3220, n3217, n3213, n3210, n3206, n3203, n3199, n3196};
  /*# T80_MCode.vhd:177:25 */
  always @*
    case (n3221)
      8'b10000000: n3223 = n3218;
      8'b01000000: n3223 = n3215;
      8'b00100000: n3223 = n3211;
      8'b00010000: n3223 = n3208;
      8'b00001000: n3223 = n3204;
      8'b00000100: n3223 = n3201;
      8'b00000010: n3223 = n3197;
      8'b00000001: n3223 = n3194;
      default: n3223 = 1'bX;
    endcase
  /*# T80_MCode.vhd:997:41 */
  assign n3226 = n3223 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:994:33 */
  assign n3228 = n3184 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:990:33 */
  assign n3229 = {n3228, n3186};
  /*# T80_MCode.vhd:990:33 */
  always @*
    case (n3229)
      2'b10: n3233 = 1'b1;
      2'b01: n3233 = 1'b1;
      default: n3233 = 1'b0;
    endcase
  /*# T80_MCode.vhd:990:33 */
  always @*
    case (n3229)
      2'b10: n3235 = n3226;
      2'b01: n3235 = 1'b0;
      default: n3235 = 1'b0;
    endcase
  /*# T80_MCode.vhd:990:33 */
  always @*
    case (n3229)
      2'b10: n3238 = 1'b0;
      2'b01: n3238 = 1'b1;
      default: n3238 = 1'b0;
    endcase
  /*# T80_MCode.vhd:990:33 */
  always @*
    case (n3229)
      2'b10: n3241 = 1'b1;
      2'b01: n3241 = 1'b0;
      default: n3241 = 1'b0;
    endcase
  /*# T80_MCode.vhd:931:17 */
  assign n3243 = ir == 8'b11000010;
  /*# T80_MCode.vhd:931:32 */
  assign n3245 = ir == 8'b11001010;
  /*# T80_MCode.vhd:931:32 */
  assign n3246 = n3243 | n3245;
  /*# T80_MCode.vhd:931:43 */
  assign n3248 = ir == 8'b11010010;
  /*# T80_MCode.vhd:931:43 */
  assign n3249 = n3246 | n3248;
  /*# T80_MCode.vhd:931:54 */
  assign n3251 = ir == 8'b11011010;
  /*# T80_MCode.vhd:931:54 */
  assign n3252 = n3249 | n3251;
  /*# T80_MCode.vhd:931:65 */
  assign n3254 = ir == 8'b11100010;
  /*# T80_MCode.vhd:931:65 */
  assign n3255 = n3252 | n3254;
  /*# T80_MCode.vhd:931:76 */
  assign n3257 = ir == 8'b11101010;
  /*# T80_MCode.vhd:931:76 */
  assign n3258 = n3255 | n3257;
  /*# T80_MCode.vhd:931:87 */
  assign n3260 = ir == 8'b11110010;
  /*# T80_MCode.vhd:931:87 */
  assign n3261 = n3258 | n3260;
  /*# T80_MCode.vhd:931:98 */
  assign n3263 = ir == 8'b11111010;
  /*# T80_MCode.vhd:931:98 */
  assign n3264 = n3261 | n3263;
  /*# T80_MCode.vhd:1007:38 */
  assign n3265 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1008:33 */
  assign n3267 = n3265 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1010:33 */
  assign n3269 = n3265 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1007:33 */
  assign n3270 = {n3269, n3267};
  /*# T80_MCode.vhd:1007:33 */
  always @*
    case (n3270)
      2'b10: n3272 = 3'b101;
      2'b01: n3272 = n1889;
      default: n3272 = n1889;
    endcase
  /*# T80_MCode.vhd:1007:33 */
  always @*
    case (n3270)
      2'b10: n3275 = 1'b0;
      2'b01: n3275 = 1'b1;
      default: n3275 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1007:33 */
  always @*
    case (n3270)
      2'b10: n3278 = 1'b1;
      2'b01: n3278 = 1'b0;
      default: n3278 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1007:33 */
  always @*
    case (n3270)
      2'b10: n3281 = 1'b1;
      2'b01: n3281 = 1'b0;
      default: n3281 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1003:17 */
  assign n3283 = ir == 8'b00011000;
  /*# T80_MCode.vhd:1021:38 */
  assign n3284 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1024:45 */
  assign n3285 = f[0]; // extract
  /*# T80_MCode.vhd:1024:54 */
  assign n3286 = ~n3285;
  /*# T80_MCode.vhd:1024:41 */
  assign n3289 = n3286 ? 3'b010 : 3'b011;
  /*# T80_MCode.vhd:1022:33 */
  assign n3291 = n3284 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1027:33 */
  assign n3293 = n3284 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1021:33 */
  assign n3294 = {n3293, n3291};
  /*# T80_MCode.vhd:1021:33 */
  always @*
    case (n3294)
      2'b10: n3296 = 3'b011;
      2'b01: n3296 = n3289;
      default: n3296 = 3'b011;
    endcase
  /*# T80_MCode.vhd:1021:33 */
  always @*
    case (n3294)
      2'b10: n3299 = 3'b101;
      2'b01: n3299 = n1889;
      default: n3299 = n1889;
    endcase
  /*# T80_MCode.vhd:1021:33 */
  always @*
    case (n3294)
      2'b10: n3302 = 1'b0;
      2'b01: n3302 = 1'b1;
      default: n3302 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1021:33 */
  always @*
    case (n3294)
      2'b10: n3305 = 1'b1;
      2'b01: n3305 = 1'b0;
      default: n3305 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1021:33 */
  always @*
    case (n3294)
      2'b10: n3308 = 1'b1;
      2'b01: n3308 = 1'b0;
      default: n3308 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1017:17 */
  assign n3310 = ir == 8'b00111000;
  /*# T80_MCode.vhd:1038:38 */
  assign n3311 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1041:45 */
  assign n3312 = f[0]; // extract
  /*# T80_MCode.vhd:1041:41 */
  assign n3315 = n3312 ? 3'b010 : 3'b011;
  /*# T80_MCode.vhd:1039:33 */
  assign n3317 = n3311 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1044:33 */
  assign n3319 = n3311 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1038:33 */
  assign n3320 = {n3319, n3317};
  /*# T80_MCode.vhd:1038:33 */
  always @*
    case (n3320)
      2'b10: n3322 = 3'b011;
      2'b01: n3322 = n3315;
      default: n3322 = 3'b011;
    endcase
  /*# T80_MCode.vhd:1038:33 */
  always @*
    case (n3320)
      2'b10: n3325 = 3'b101;
      2'b01: n3325 = n1889;
      default: n3325 = n1889;
    endcase
  /*# T80_MCode.vhd:1038:33 */
  always @*
    case (n3320)
      2'b10: n3328 = 1'b0;
      2'b01: n3328 = 1'b1;
      default: n3328 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1038:33 */
  always @*
    case (n3320)
      2'b10: n3331 = 1'b1;
      2'b01: n3331 = 1'b0;
      default: n3331 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1038:33 */
  always @*
    case (n3320)
      2'b10: n3334 = 1'b1;
      2'b01: n3334 = 1'b0;
      default: n3334 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1034:17 */
  assign n3336 = ir == 8'b00110000;
  /*# T80_MCode.vhd:1055:38 */
  assign n3337 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1058:45 */
  assign n3338 = f[6]; // extract
  /*# T80_MCode.vhd:1058:54 */
  assign n3339 = ~n3338;
  /*# T80_MCode.vhd:1058:41 */
  assign n3342 = n3339 ? 3'b010 : 3'b011;
  /*# T80_MCode.vhd:1056:33 */
  assign n3344 = n3337 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1061:33 */
  assign n3346 = n3337 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1055:33 */
  assign n3347 = {n3346, n3344};
  /*# T80_MCode.vhd:1055:33 */
  always @*
    case (n3347)
      2'b10: n3349 = 3'b011;
      2'b01: n3349 = n3342;
      default: n3349 = 3'b011;
    endcase
  /*# T80_MCode.vhd:1055:33 */
  always @*
    case (n3347)
      2'b10: n3352 = 3'b101;
      2'b01: n3352 = n1889;
      default: n3352 = n1889;
    endcase
  /*# T80_MCode.vhd:1055:33 */
  always @*
    case (n3347)
      2'b10: n3355 = 1'b0;
      2'b01: n3355 = 1'b1;
      default: n3355 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1055:33 */
  always @*
    case (n3347)
      2'b10: n3358 = 1'b1;
      2'b01: n3358 = 1'b0;
      default: n3358 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1055:33 */
  always @*
    case (n3347)
      2'b10: n3361 = 1'b1;
      2'b01: n3361 = 1'b0;
      default: n3361 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1051:17 */
  assign n3363 = ir == 8'b00101000;
  /*# T80_MCode.vhd:1072:38 */
  assign n3364 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1075:45 */
  assign n3365 = f[6]; // extract
  /*# T80_MCode.vhd:1075:41 */
  assign n3368 = n3365 ? 3'b010 : 3'b011;
  /*# T80_MCode.vhd:1073:33 */
  assign n3370 = n3364 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1078:33 */
  assign n3372 = n3364 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1072:33 */
  assign n3373 = {n3372, n3370};
  /*# T80_MCode.vhd:1072:33 */
  always @*
    case (n3373)
      2'b10: n3375 = 3'b011;
      2'b01: n3375 = n3368;
      default: n3375 = 3'b011;
    endcase
  /*# T80_MCode.vhd:1072:33 */
  always @*
    case (n3373)
      2'b10: n3378 = 3'b101;
      2'b01: n3378 = n1889;
      default: n3378 = n1889;
    endcase
  /*# T80_MCode.vhd:1072:33 */
  always @*
    case (n3373)
      2'b10: n3381 = 1'b0;
      2'b01: n3381 = 1'b1;
      default: n3381 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1072:33 */
  always @*
    case (n3373)
      2'b10: n3384 = 1'b1;
      2'b01: n3384 = 1'b0;
      default: n3384 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1072:33 */
  always @*
    case (n3373)
      2'b10: n3387 = 1'b1;
      2'b01: n3387 = 1'b0;
      default: n3387 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1068:17 */
  assign n3389 = ir == 8'b00100000;
  /*# T80_MCode.vhd:1085:17 */
  assign n3391 = ir == 8'b11101001;
  /*# T80_MCode.vhd:1094:38 */
  assign n3392 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1095:33 */
  assign n3395 = n3392 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1103:33 */
  assign n3397 = n3392 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1106:33 */
  assign n3399 = n3392 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1094:33 */
  assign n3400 = {n3399, n3397, n3395};
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3403 = 3'b101;
      3'b010: n3403 = n1889;
      3'b001: n3403 = 3'b101;
      default: n3403 = n1889;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3406 = 1'b0;
      3'b010: n3406 = 1'b1;
      3'b001: n3406 = 1'b0;
      default: n3406 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3409 = 1'b0;
      3'b010: n3409 = 1'b0;
      3'b001: n3409 = 1'b1;
      default: n3409 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3411 = 3'b000;
      3'b010: n3411 = 3'b000;
      3'b001: n3411 = 3'b000;
      default: n3411 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3414 = 4'b0000;
      3'b010: n3414 = 4'b0000;
      3'b001: n3414 = 4'b1010;
      default: n3414 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3416 = n1892;
      3'b010: n3416 = n1892;
      3'b001: n3416 = 4'b0010;
      default: n3416 = n1892;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3419 = 1'b0;
      3'b010: n3419 = 1'b0;
      3'b001: n3419 = 1'b1;
      default: n3419 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3422 = 1'b1;
      3'b010: n3422 = 1'b0;
      3'b001: n3422 = 1'b0;
      default: n3422 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3426 = 1'b0;
      3'b010: n3426 = 1'b1;
      3'b001: n3426 = 1'b1;
      default: n3426 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1094:33 */
  always @*
    case (n3400)
      3'b100: n3429 = 1'b1;
      3'b010: n3429 = 1'b0;
      3'b001: n3429 = 1'b0;
      default: n3429 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1088:17 */
  assign n3431 = ir == 8'b00010000;
  /*# T80_MCode.vhd:1118:30 */
  assign n3432 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1119:25 */
  assign n3434 = n3432 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1122:25 */
  assign n3436 = n3432 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1129:25 */
  assign n3438 = n3432 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1134:25 */
  assign n3440 = n3432 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:1118:25 */
  assign n3441 = {n3440, n3438, n3436, n3434};
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3443 = n1889;
      4'b0100: n3443 = n1889;
      4'b0010: n3443 = 3'b100;
      4'b0001: n3443 = n1889;
      default: n3443 = n1889;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3447 = 1'b0;
      4'b0100: n3447 = 1'b0;
      4'b0010: n3447 = 1'b1;
      4'b0001: n3447 = 1'b1;
      default: n3447 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3451 = 4'b0000;
      4'b0100: n3451 = 4'b1111;
      4'b0010: n3451 = 4'b1111;
      4'b0001: n3451 = 4'b0000;
      default: n3451 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3455 = 4'b0000;
      4'b0100: n3455 = 4'b1100;
      4'b0010: n3455 = 4'b1101;
      4'b0001: n3455 = 4'b0000;
      default: n3455 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3459 = 3'b111;
      4'b0100: n3459 = 3'b101;
      4'b0010: n3459 = 3'b101;
      4'b0001: n3459 = 3'b111;
      default: n3459 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3462 = 1'b1;
      4'b0100: n3462 = 1'b0;
      4'b0010: n3462 = 1'b0;
      4'b0001: n3462 = 1'b0;
      default: n3462 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3465 = 1'b0;
      4'b0100: n3465 = 1'b0;
      4'b0010: n3465 = 1'b0;
      4'b0001: n3465 = 1'b1;
      default: n3465 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3468 = 1'b0;
      4'b0100: n3468 = 1'b0;
      4'b0010: n3468 = 1'b1;
      4'b0001: n3468 = 1'b0;
      default: n3468 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1118:25 */
  always @*
    case (n3441)
      4'b1000: n3472 = 1'b1;
      4'b0100: n3472 = 1'b1;
      4'b0010: n3472 = 1'b0;
      4'b0001: n3472 = 1'b0;
      default: n3472 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1115:17 */
  assign n3474 = ir == 8'b11001101;
  /*# T80_MCode.vhd:1143:38 */
  assign n3477 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1144:33 */
  assign n3479 = n3477 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1150:73 */
  assign n3481 = ir[5:3]; // extract
  /*# T80_MCode.vhd:178:47 */
  assign n3486 = f[6]; // extract
  /*# T80_MCode.vhd:178:56 */
  assign n3487 = ~n3486;
  /*# T80_MCode.vhd:178:25 */
  assign n3489 = n3481 == 3'b000;
  /*# T80_MCode.vhd:179:47 */
  assign n3490 = f[6]; // extract
  /*# T80_MCode.vhd:179:25 */
  assign n3492 = n3481 == 3'b001;
  /*# T80_MCode.vhd:180:47 */
  assign n3493 = f[0]; // extract
  /*# T80_MCode.vhd:180:56 */
  assign n3494 = ~n3493;
  /*# T80_MCode.vhd:180:25 */
  assign n3496 = n3481 == 3'b010;
  /*# T80_MCode.vhd:181:47 */
  assign n3497 = f[0]; // extract
  /*# T80_MCode.vhd:181:25 */
  assign n3499 = n3481 == 3'b011;
  /*# T80_MCode.vhd:182:47 */
  assign n3500 = f[2]; // extract
  /*# T80_MCode.vhd:182:56 */
  assign n3501 = ~n3500;
  /*# T80_MCode.vhd:182:25 */
  assign n3503 = n3481 == 3'b100;
  /*# T80_MCode.vhd:183:47 */
  assign n3504 = f[2]; // extract
  /*# T80_MCode.vhd:183:25 */
  assign n3506 = n3481 == 3'b101;
  /*# T80_MCode.vhd:184:47 */
  assign n3507 = f[7]; // extract
  /*# T80_MCode.vhd:184:56 */
  assign n3508 = ~n3507;
  /*# T80_MCode.vhd:184:25 */
  assign n3510 = n3481 == 3'b110;
  /*# T80_MCode.vhd:185:47 */
  assign n3511 = f[7]; // extract
  /*# T80_MCode.vhd:185:25 */
  assign n3513 = n3481 == 3'b111;
  /*# T80_MCode.vhd:177:25 */
  assign n3514 = {n3513, n3510, n3506, n3503, n3499, n3496, n3492, n3489};
  /*# T80_MCode.vhd:177:25 */
  always @*
    case (n3514)
      8'b10000000: n3516 = n3511;
      8'b01000000: n3516 = n3508;
      8'b00100000: n3516 = n3504;
      8'b00010000: n3516 = n3501;
      8'b00001000: n3516 = n3497;
      8'b00000100: n3516 = n3494;
      8'b00000010: n3516 = n3490;
      8'b00000001: n3516 = n3487;
      default: n3516 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1150:41 */
  assign n3519 = n3516 ? 3'b101 : 3'b011;
  /*# T80_MCode.vhd:1150:41 */
  assign n3521 = n3516 ? 3'b100 : n1889;
  /*# T80_MCode.vhd:1150:41 */
  assign n3524 = n3516 ? 4'b1111 : 4'b0000;
  /*# T80_MCode.vhd:1150:41 */
  assign n3527 = n3516 ? 4'b1101 : 4'b0000;
  /*# T80_MCode.vhd:1150:41 */
  assign n3530 = n3516 ? 3'b101 : 3'b111;
  /*# T80_MCode.vhd:1147:33 */
  assign n3532 = n3477 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1158:33 */
  assign n3534 = n3477 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1163:33 */
  assign n3536 = n3477 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:1143:33 */
  assign n3537 = {n3536, n3534, n3532, n3479};
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3539 = 3'b101;
      4'b0100: n3539 = 3'b101;
      4'b0010: n3539 = n3519;
      4'b0001: n3539 = 3'b101;
      default: n3539 = 3'b101;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3541 = n1889;
      4'b0100: n3541 = n1889;
      4'b0010: n3541 = n3521;
      4'b0001: n3541 = n1889;
      default: n3541 = n1889;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3545 = 1'b0;
      4'b0100: n3545 = 1'b0;
      4'b0010: n3545 = 1'b1;
      4'b0001: n3545 = 1'b1;
      default: n3545 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3548 = 4'b0000;
      4'b0100: n3548 = 4'b1111;
      4'b0010: n3548 = n3524;
      4'b0001: n3548 = 4'b0000;
      default: n3548 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3551 = 4'b0000;
      4'b0100: n3551 = 4'b1100;
      4'b0010: n3551 = n3527;
      4'b0001: n3551 = 4'b0000;
      default: n3551 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3554 = 3'b111;
      4'b0100: n3554 = 3'b101;
      4'b0010: n3554 = n3530;
      4'b0001: n3554 = 3'b111;
      default: n3554 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3557 = 1'b1;
      4'b0100: n3557 = 1'b0;
      4'b0010: n3557 = 1'b0;
      4'b0001: n3557 = 1'b0;
      default: n3557 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3560 = 1'b0;
      4'b0100: n3560 = 1'b0;
      4'b0010: n3560 = 1'b0;
      4'b0001: n3560 = 1'b1;
      default: n3560 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3563 = 1'b0;
      4'b0100: n3563 = 1'b0;
      4'b0010: n3563 = 1'b1;
      4'b0001: n3563 = 1'b0;
      default: n3563 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1143:33 */
  always @*
    case (n3537)
      4'b1000: n3567 = 1'b1;
      4'b0100: n3567 = 1'b1;
      4'b0010: n3567 = 1'b0;
      4'b0001: n3567 = 1'b0;
      default: n3567 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1139:17 */
  assign n3569 = ir == 8'b11000100;
  /*# T80_MCode.vhd:1139:32 */
  assign n3571 = ir == 8'b11001100;
  /*# T80_MCode.vhd:1139:32 */
  assign n3572 = n3569 | n3571;
  /*# T80_MCode.vhd:1139:43 */
  assign n3574 = ir == 8'b11010100;
  /*# T80_MCode.vhd:1139:43 */
  assign n3575 = n3572 | n3574;
  /*# T80_MCode.vhd:1139:54 */
  assign n3577 = ir == 8'b11011100;
  /*# T80_MCode.vhd:1139:54 */
  assign n3578 = n3575 | n3577;
  /*# T80_MCode.vhd:1139:65 */
  assign n3580 = ir == 8'b11100100;
  /*# T80_MCode.vhd:1139:65 */
  assign n3581 = n3578 | n3580;
  /*# T80_MCode.vhd:1139:76 */
  assign n3583 = ir == 8'b11101100;
  /*# T80_MCode.vhd:1139:76 */
  assign n3584 = n3581 | n3583;
  /*# T80_MCode.vhd:1139:87 */
  assign n3586 = ir == 8'b11110100;
  /*# T80_MCode.vhd:1139:87 */
  assign n3587 = n3584 | n3586;
  /*# T80_MCode.vhd:1139:98 */
  assign n3589 = ir == 8'b11111100;
  /*# T80_MCode.vhd:1139:98 */
  assign n3590 = n3587 | n3589;
  /*# T80_MCode.vhd:1172:30 */
  assign n3591 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1173:25 */
  assign n3593 = n3591 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1176:25 */
  assign n3595 = n3591 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1180:25 */
  assign n3597 = n3591 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1172:25 */
  assign n3598 = {n3597, n3595, n3593};
  /*# T80_MCode.vhd:1172:25 */
  always @*
    case (n3598)
      3'b100: n3602 = 4'b0111;
      3'b010: n3602 = 4'b0111;
      3'b001: n3602 = 4'b0000;
      default: n3602 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1172:25 */
  always @*
    case (n3598)
      3'b100: n3606 = 3'b111;
      3'b010: n3606 = 3'b101;
      3'b001: n3606 = 3'b101;
      default: n3606 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1172:25 */
  always @*
    case (n3598)
      3'b100: n3609 = 1'b1;
      3'b010: n3609 = 1'b0;
      3'b001: n3609 = 1'b0;
      default: n3609 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1172:25 */
  always @*
    case (n3598)
      3'b100: n3612 = 1'b0;
      3'b010: n3612 = 1'b1;
      3'b001: n3612 = 1'b0;
      default: n3612 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1169:17 */
  assign n3614 = ir == 8'b11001001;
  /*# T80_MCode.vhd:1256:38 */
  assign n3616 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1258:73 */
  assign n3618 = ir[5:3]; // extract
  /*# T80_MCode.vhd:178:47 */
  assign n3623 = f[6]; // extract
  /*# T80_MCode.vhd:178:56 */
  assign n3624 = ~n3623;
  /*# T80_MCode.vhd:178:25 */
  assign n3626 = n3618 == 3'b000;
  /*# T80_MCode.vhd:179:47 */
  assign n3627 = f[6]; // extract
  /*# T80_MCode.vhd:179:25 */
  assign n3629 = n3618 == 3'b001;
  /*# T80_MCode.vhd:180:47 */
  assign n3630 = f[0]; // extract
  /*# T80_MCode.vhd:180:56 */
  assign n3631 = ~n3630;
  /*# T80_MCode.vhd:180:25 */
  assign n3633 = n3618 == 3'b010;
  /*# T80_MCode.vhd:181:47 */
  assign n3634 = f[0]; // extract
  /*# T80_MCode.vhd:181:25 */
  assign n3636 = n3618 == 3'b011;
  /*# T80_MCode.vhd:182:47 */
  assign n3637 = f[2]; // extract
  /*# T80_MCode.vhd:182:56 */
  assign n3638 = ~n3637;
  /*# T80_MCode.vhd:182:25 */
  assign n3640 = n3618 == 3'b100;
  /*# T80_MCode.vhd:183:47 */
  assign n3641 = f[2]; // extract
  /*# T80_MCode.vhd:183:25 */
  assign n3643 = n3618 == 3'b101;
  /*# T80_MCode.vhd:184:47 */
  assign n3644 = f[7]; // extract
  /*# T80_MCode.vhd:184:56 */
  assign n3645 = ~n3644;
  /*# T80_MCode.vhd:184:25 */
  assign n3647 = n3618 == 3'b110;
  /*# T80_MCode.vhd:185:47 */
  assign n3648 = f[7]; // extract
  /*# T80_MCode.vhd:185:25 */
  assign n3650 = n3618 == 3'b111;
  /*# T80_MCode.vhd:177:25 */
  assign n3651 = {n3650, n3647, n3643, n3640, n3636, n3633, n3629, n3626};
  /*# T80_MCode.vhd:177:25 */
  always @*
    case (n3651)
      8'b10000000: n3653 = n3648;
      8'b01000000: n3653 = n3645;
      8'b00100000: n3653 = n3641;
      8'b00010000: n3653 = n3638;
      8'b00001000: n3653 = n3634;
      8'b00000100: n3653 = n3631;
      8'b00000010: n3653 = n3627;
      8'b00000001: n3653 = n3624;
      default: n3653 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1258:41 */
  assign n3656 = n3653 ? 3'b011 : 3'b001;
  /*# T80_MCode.vhd:1258:41 */
  assign n3659 = n3653 ? 3'b101 : 3'b111;
  /*# T80_MCode.vhd:1257:33 */
  assign n3661 = n3616 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1264:33 */
  assign n3663 = n3616 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1268:33 */
  assign n3665 = n3616 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1256:33 */
  assign n3666 = {n3665, n3663, n3661};
  /*# T80_MCode.vhd:1256:33 */
  always @*
    case (n3666)
      3'b100: n3668 = 3'b011;
      3'b010: n3668 = 3'b011;
      3'b001: n3668 = n3656;
      default: n3668 = 3'b011;
    endcase
  /*# T80_MCode.vhd:1256:33 */
  always @*
    case (n3666)
      3'b100: n3671 = n1889;
      3'b010: n3671 = n1889;
      3'b001: n3671 = 3'b101;
      default: n3671 = n1889;
    endcase
  /*# T80_MCode.vhd:1256:33 */
  always @*
    case (n3666)
      3'b100: n3675 = 4'b0111;
      3'b010: n3675 = 4'b0111;
      3'b001: n3675 = 4'b0000;
      default: n3675 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1256:33 */
  always @*
    case (n3666)
      3'b100: n3678 = 3'b111;
      3'b010: n3678 = 3'b101;
      3'b001: n3678 = n3659;
      default: n3678 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1256:33 */
  always @*
    case (n3666)
      3'b100: n3681 = 1'b1;
      3'b010: n3681 = 1'b0;
      3'b001: n3681 = 1'b0;
      default: n3681 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1256:33 */
  always @*
    case (n3666)
      3'b100: n3684 = 1'b0;
      3'b010: n3684 = 1'b1;
      3'b001: n3684 = 1'b0;
      default: n3684 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1185:17 */
  assign n3686 = ir == 8'b11000000;
  /*# T80_MCode.vhd:1185:32 */
  assign n3688 = ir == 8'b11001000;
  /*# T80_MCode.vhd:1185:32 */
  assign n3689 = n3686 | n3688;
  /*# T80_MCode.vhd:1185:43 */
  assign n3691 = ir == 8'b11010000;
  /*# T80_MCode.vhd:1185:43 */
  assign n3692 = n3689 | n3691;
  /*# T80_MCode.vhd:1185:54 */
  assign n3694 = ir == 8'b11011000;
  /*# T80_MCode.vhd:1185:54 */
  assign n3695 = n3692 | n3694;
  /*# T80_MCode.vhd:1185:65 */
  assign n3697 = ir == 8'b11100000;
  /*# T80_MCode.vhd:1185:65 */
  assign n3698 = n3695 | n3697;
  /*# T80_MCode.vhd:1185:76 */
  assign n3700 = ir == 8'b11101000;
  /*# T80_MCode.vhd:1185:76 */
  assign n3701 = n3698 | n3700;
  /*# T80_MCode.vhd:1185:87 */
  assign n3703 = ir == 8'b11110000;
  /*# T80_MCode.vhd:1185:87 */
  assign n3704 = n3701 | n3703;
  /*# T80_MCode.vhd:1185:98 */
  assign n3706 = ir == 8'b11111000;
  /*# T80_MCode.vhd:1185:98 */
  assign n3707 = n3704 | n3706;
  /*# T80_MCode.vhd:1277:30 */
  assign n3708 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1278:25 */
  assign n3710 = n3708 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1283:25 */
  assign n3712 = n3708 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1288:25 */
  assign n3714 = n3708 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1277:25 */
  assign n3715 = {n3714, n3712, n3710};
  /*# T80_MCode.vhd:1277:25 */
  always @*
    case (n3715)
      3'b100: n3717 = n1889;
      3'b010: n3717 = n1889;
      3'b001: n3717 = 3'b101;
      default: n3717 = n1889;
    endcase
  /*# T80_MCode.vhd:1277:25 */
  always @*
    case (n3715)
      3'b100: n3721 = 4'b0000;
      3'b010: n3721 = 4'b1111;
      3'b001: n3721 = 4'b1111;
      default: n3721 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1277:25 */
  always @*
    case (n3715)
      3'b100: n3725 = 4'b0000;
      3'b010: n3725 = 4'b1100;
      3'b001: n3725 = 4'b1101;
      default: n3725 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1277:25 */
  always @*
    case (n3715)
      3'b100: n3729 = 3'b111;
      3'b010: n3729 = 3'b101;
      3'b001: n3729 = 3'b101;
      default: n3729 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1277:25 */
  always @*
    case (n3715)
      3'b100: n3732 = 1'b1;
      3'b010: n3732 = 1'b0;
      3'b001: n3732 = 1'b0;
      default: n3732 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1277:25 */
  always @*
    case (n3715)
      3'b100: n3736 = 1'b1;
      3'b010: n3736 = 1'b1;
      3'b001: n3736 = 1'b0;
      default: n3736 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1274:17 */
  assign n3738 = ir == 8'b11000111;
  /*# T80_MCode.vhd:1274:32 */
  assign n3740 = ir == 8'b11001111;
  /*# T80_MCode.vhd:1274:32 */
  assign n3741 = n3738 | n3740;
  /*# T80_MCode.vhd:1274:43 */
  assign n3743 = ir == 8'b11010111;
  /*# T80_MCode.vhd:1274:43 */
  assign n3744 = n3741 | n3743;
  /*# T80_MCode.vhd:1274:54 */
  assign n3746 = ir == 8'b11011111;
  /*# T80_MCode.vhd:1274:54 */
  assign n3747 = n3744 | n3746;
  /*# T80_MCode.vhd:1274:65 */
  assign n3749 = ir == 8'b11100111;
  /*# T80_MCode.vhd:1274:65 */
  assign n3750 = n3747 | n3749;
  /*# T80_MCode.vhd:1274:76 */
  assign n3752 = ir == 8'b11101111;
  /*# T80_MCode.vhd:1274:76 */
  assign n3753 = n3750 | n3752;
  /*# T80_MCode.vhd:1274:87 */
  assign n3755 = ir == 8'b11110111;
  /*# T80_MCode.vhd:1274:87 */
  assign n3756 = n3753 | n3755;
  /*# T80_MCode.vhd:1274:98 */
  assign n3758 = ir == 8'b11111111;
  /*# T80_MCode.vhd:1274:98 */
  assign n3759 = n3756 | n3758;
  /*# T80_MCode.vhd:1299:38 */
  assign n3760 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1300:33 */
  assign n3762 = n3760 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1303:33 */
  assign n3764 = n3760 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1299:33 */
  assign n3765 = {n3764, n3762};
  /*# T80_MCode.vhd:1299:33 */
  always @*
    case (n3765)
      2'b10: n3768 = 1'b0;
      2'b01: n3768 = 1'b1;
      default: n3768 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1299:33 */
  always @*
    case (n3765)
      2'b10: n3771 = 1'b1;
      2'b01: n3771 = 1'b0;
      default: n3771 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1299:33 */
  always @*
    case (n3765)
      2'b10: n3774 = 3'b111;
      2'b01: n3774 = 3'b100;
      default: n3774 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1299:33 */
  always @*
    case (n3765)
      2'b10: n3777 = 1'b1;
      2'b01: n3777 = 1'b0;
      default: n3777 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1295:17 */
  assign n3779 = ir == 8'b11011011;
  /*# T80_MCode.vhd:1313:38 */
  assign n3780 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1314:33 */
  assign n3782 = n3780 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1318:33 */
  assign n3784 = n3780 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1313:33 */
  assign n3785 = {n3784, n3782};
  /*# T80_MCode.vhd:1313:33 */
  always @*
    case (n3785)
      2'b10: n3788 = 1'b0;
      2'b01: n3788 = 1'b1;
      default: n3788 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1313:33 */
  always @*
    case (n3785)
      2'b10: n3791 = 4'b0000;
      2'b01: n3791 = 4'b0111;
      default: n3791 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1313:33 */
  always @*
    case (n3785)
      2'b10: n3794 = 3'b111;
      2'b01: n3794 = 3'b100;
      default: n3794 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1313:33 */
  always @*
    case (n3785)
      2'b10: n3797 = 1'b1;
      2'b01: n3797 = 1'b0;
      default: n3797 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1313:33 */
  always @*
    case (n3785)
      2'b10: n3800 = 1'b1;
      2'b01: n3800 = 1'b0;
      default: n3800 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1309:17 */
  assign n3802 = ir == 8'b11010011;
  /*# T80_MCode.vhd:1331:17 */
  assign n3804 = ir == 8'b11001011;
  /*# T80_MCode.vhd:1336:17 */
  assign n3806 = ir == 8'b11101101;
  /*# T80_MCode.vhd:1341:17 */
  assign n3808 = ir == 8'b11011101;
  /*# T80_MCode.vhd:1341:32 */
  assign n3810 = ir == 8'b11111101;
  /*# T80_MCode.vhd:1341:32 */
  assign n3811 = n3808 | n3810;
  /*# T80_MCode.vhd:265:17 */
  assign n3812 = {n3811, n3806, n3804, n3802, n3779, n3759, n3707, n3614, n3590, n3474, n3431, n3391, n3389, n3363, n3336, n3310, n3283, n3264, n3182, n3161, n3149, n3137, n3125, n3036, n3034, n3032, n3030, n2931, n2929, n2927, n2925, n2922, n2887, n2867, n2832, n2812, n2773, n2730, n2562, n2513, n2511, n2509, n2507, n2454, n2405, n2403, n2366, n2329, n2282, n2253, n2233, n2213, n2190, n2176, n2162, n2140, n2103, n2069, n2038};
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3845 = 3'b001;
      59'b01000000000000000000000000000000000000000000000000000000000: n3845 = 3'b001;
      59'b00100000000000000000000000000000000000000000000000000000000: n3845 = 3'b001;
      59'b00010000000000000000000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00001000000000000000000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000100000000000000000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000010000000000000000000000000000000000000000000000000000: n3845 = n3668;
      59'b00000001000000000000000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000000100000000000000000000000000000000000000000000000000: n3845 = n3539;
      59'b00000000010000000000000000000000000000000000000000000000000: n3845 = 3'b101;
      59'b00000000001000000000000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000000000100000000000000000000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000010000000000000000000000000000000000000000000000: n3845 = n3375;
      59'b00000000000001000000000000000000000000000000000000000000000: n3845 = n3349;
      59'b00000000000000100000000000000000000000000000000000000000000: n3845 = n3322;
      59'b00000000000000010000000000000000000000000000000000000000000: n3845 = n3296;
      59'b00000000000000001000000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000000000000000100000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000000000000000010000000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000000000000000001000000000000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000100000000000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000010000000000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000001000000000000000000000000000000000000: n3845 = 3'b011;
      59'b00000000000000000000000100000000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000010000000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000001000000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000100000000000000000000000000000000: n3845 = n3017;
      59'b00000000000000000000000000010000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000001000000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000100000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000010000000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000001000000000000000000000000000: n3845 = 3'b011;
      59'b00000000000000000000000000000000100000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000000010000000000000000000000000: n3845 = 3'b011;
      59'b00000000000000000000000000000000001000000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000000000100000000000000000000000: n3845 = 3'b010;
      59'b00000000000000000000000000000000000010000000000000000000000: n3845 = 3'b010;
      59'b00000000000000000000000000000000000001000000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000000000000100000000000000000000: n3845 = 3'b101;
      59'b00000000000000000000000000000000000000010000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000000000000001000000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000000000000000100000000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000000000000000010000000000000000: n3845 = 3'b011;
      59'b00000000000000000000000000000000000000000001000000000000000: n3845 = 3'b011;
      59'b00000000000000000000000000000000000000000000100000000000000: n3845 = 3'b001;
      59'b00000000000000000000000000000000000000000000010000000000000: n3845 = 3'b101;
      59'b00000000000000000000000000000000000000000000001000000000000: n3845 = 3'b101;
      59'b00000000000000000000000000000000000000000000000100000000000: n3845 = 3'b011;
      59'b00000000000000000000000000000000000000000000000010000000000: n3845 = 3'b100;
      59'b00000000000000000000000000000000000000000000000001000000000: n3845 = 3'b010;
      59'b00000000000000000000000000000000000000000000000000100000000: n3845 = 3'b010;
      59'b00000000000000000000000000000000000000000000000000010000000: n3845 = 3'b100;
      59'b00000000000000000000000000000000000000000000000000001000000: n3845 = 3'b010;
      59'b00000000000000000000000000000000000000000000000000000100000: n3845 = 3'b010;
      59'b00000000000000000000000000000000000000000000000000000010000: n3845 = 3'b011;
      59'b00000000000000000000000000000000000000000000000000000001000: n3845 = 3'b010;
      59'b00000000000000000000000000000000000000000000000000000000100: n3845 = 3'b010;
      59'b00000000000000000000000000000000000000000000000000000000010: n3845 = 3'b010;
      59'b00000000000000000000000000000000000000000000000000000000001: n3845 = 3'b001;
      default: n3845 = 3'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3850 = n1889;
      59'b01000000000000000000000000000000000000000000000000000000000: n3850 = n1889;
      59'b00100000000000000000000000000000000000000000000000000000000: n3850 = n1889;
      59'b00010000000000000000000000000000000000000000000000000000000: n3850 = n1889;
      59'b00001000000000000000000000000000000000000000000000000000000: n3850 = n1889;
      59'b00000100000000000000000000000000000000000000000000000000000: n3850 = n3717;
      59'b00000010000000000000000000000000000000000000000000000000000: n3850 = n3671;
      59'b00000001000000000000000000000000000000000000000000000000000: n3850 = n1889;
      59'b00000000100000000000000000000000000000000000000000000000000: n3850 = n3541;
      59'b00000000010000000000000000000000000000000000000000000000000: n3850 = n3443;
      59'b00000000001000000000000000000000000000000000000000000000000: n3850 = n3403;
      59'b00000000000100000000000000000000000000000000000000000000000: n3850 = n1889;
      59'b00000000000010000000000000000000000000000000000000000000000: n3850 = n3378;
      59'b00000000000001000000000000000000000000000000000000000000000: n3850 = n3352;
      59'b00000000000000100000000000000000000000000000000000000000000: n3850 = n3325;
      59'b00000000000000010000000000000000000000000000000000000000000: n3850 = n3299;
      59'b00000000000000001000000000000000000000000000000000000000000: n3850 = n3272;
      59'b00000000000000000100000000000000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000010000000000000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000001000000000000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000100000000000000000000000000000000000000: n3850 = 3'b110;
      59'b00000000000000000000010000000000000000000000000000000000000: n3850 = 3'b110;
      59'b00000000000000000000001000000000000000000000000000000000000: n3850 = n3084;
      59'b00000000000000000000000100000000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000010000000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000001000000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000100000000000000000000000000000000: n3850 = n3018;
      59'b00000000000000000000000000010000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000001000000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000100000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000010000000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000001000000000000000000000000000: n3850 = n2897;
      59'b00000000000000000000000000000000100000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000010000000000000000000000000: n3850 = n2842;
      59'b00000000000000000000000000000000001000000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000100000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000010000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000001000000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000100000000000000000000: n3850 = n2528;
      59'b00000000000000000000000000000000000000010000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000001000000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000100000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000010000000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000001000000000000000: n3850 = n2429;
      59'b00000000000000000000000000000000000000000000100000000000000: n3850 = 3'b110;
      59'b00000000000000000000000000000000000000000000010000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000001000000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000100000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000010000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000001000000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000100000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000010000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000001000000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000000100000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000000010000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000000001000: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000000000100: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000000000010: n3850 = n1889;
      59'b00000000000000000000000000000000000000000000000000000000001: n3850 = n1889;
      default: n3850 = 3'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3856 = 2'b11;
      59'b01000000000000000000000000000000000000000000000000000000000: n3856 = 2'b10;
      59'b00100000000000000000000000000000000000000000000000000000000: n3856 = 2'b01;
      59'b00010000000000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00001000000000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000100000000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000010000000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000001000000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000100000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000010000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000001000000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000100000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000010000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000001000000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000100000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000010000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000001000000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000100000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000010000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000001000000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000100000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000010000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000001000000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000100000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000010000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000001000000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000100000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000010000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000001000000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000100000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000010000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000001000000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000100000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000010000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000001000000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000100000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000010000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000001000000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000100000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000010000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000001000000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000100000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000010000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000001000000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000100000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000010000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000001000000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000100000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000010000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000001000000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000100000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000010000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000001000000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000100000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000010000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000001000: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000100: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000010: n3856 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000001: n3856 = 2'b00;
      default: n3856 = 2'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3859 = n3788;
      59'b00001000000000000000000000000000000000000000000000000000000: n3859 = n3768;
      59'b00000100000000000000000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3859 = n3545;
      59'b00000000010000000000000000000000000000000000000000000000000: n3859 = n3447;
      59'b00000000001000000000000000000000000000000000000000000000000: n3859 = n3406;
      59'b00000000000100000000000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3859 = n3381;
      59'b00000000000001000000000000000000000000000000000000000000000: n3859 = n3355;
      59'b00000000000000100000000000000000000000000000000000000000000: n3859 = n3328;
      59'b00000000000000010000000000000000000000000000000000000000000: n3859 = n3302;
      59'b00000000000000001000000000000000000000000000000000000000000: n3859 = n3275;
      59'b00000000000000000100000000000000000000000000000000000000000: n3859 = n3233;
      59'b00000000000000000010000000000000000000000000000000000000000: n3859 = n3171;
      59'b00000000000000000001000000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3859 = n3020;
      59'b00000000000000000000000000010000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n3859 = n2779;
      59'b00000000000000000000000000000000000010000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3859 = n2380;
      59'b00000000000000000000000000000000000000000000001000000000000: n3859 = n2345;
      59'b00000000000000000000000000000000000000000000000100000000000: n3859 = n2310;
      59'b00000000000000000000000000000000000000000000000010000000000: n3859 = n2265;
      59'b00000000000000000000000000000000000000000000000001000000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3859 = n2202;
      59'b00000000000000000000000000000000000000000000000000001000000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3859 = n2150;
      59'b00000000000000000000000000000000000000000000000000000001000: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3859 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3859 = n2044;
      59'b00000000000000000000000000000000000000000000000000000000001: n3859 = 1'b0;
      default: n3859 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3862 = n2383;
      59'b00000000000000000000000000000000000000000000001000000000000: n3862 = n2348;
      59'b00000000000000000000000000000000000000000000000100000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3862 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3862 = 1'b0;
      default: n3862 = 1'bX;
    endcase
  /*# T80_MCode.vhd:528:25 */
  assign n3863 = n2433[1:0]; // extract
  /*# T80_MCode.vhd:558:25 */
  assign n3864 = n2484[1:0]; // extract
  /*# T80_MCode.vhd:641:33 */
  assign n3865 = n2532[1:0]; // extract
  /*# T80_MCode.vhd:799:25 */
  assign n3866 = n3021[1:0]; // extract
  /*# T80_MCode.vhd:1118:25 */
  assign n3867 = n3451[1:0]; // extract
  /*# T80_MCode.vhd:1143:33 */
  assign n3868 = n3548[1:0]; // extract
  /*# T80_MCode.vhd:1172:25 */
  assign n3869 = n3602[1:0]; // extract
  /*# T80_MCode.vhd:1256:33 */
  assign n3870 = n3675[1:0]; // extract
  /*# T80_MCode.vhd:1277:25 */
  assign n3871 = n3721[1:0]; // extract
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b01000000000000000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00100000000000000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00010000000000000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00001000000000000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000100000000000000000000000000000000000000000000000000000: n3874 = n3871;
      59'b00000010000000000000000000000000000000000000000000000000000: n3874 = n3870;
      59'b00000001000000000000000000000000000000000000000000000000000: n3874 = n3869;
      59'b00000000100000000000000000000000000000000000000000000000000: n3874 = n3868;
      59'b00000000010000000000000000000000000000000000000000000000000: n3874 = n3867;
      59'b00000000001000000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000100000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000010000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000001000000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000100000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000010000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000001000000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000100000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000010000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000001000000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000100000000000000000000000000000000000000: n3874 = n1884;
      59'b00000000000000000000010000000000000000000000000000000000000: n3874 = n1884;
      59'b00000000000000000000001000000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000100000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000010000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000001000000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000100000000000000000000000000000000: n3874 = n3866;
      59'b00000000000000000000000000010000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000001000000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000100000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000010000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000001000000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000100000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000010000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000001000000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000100000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000010000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000001000000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000100000000000000000000: n3874 = n3865;
      59'b00000000000000000000000000000000000000010000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000001000000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000100000000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000010000000000000000: n3874 = n3864;
      59'b00000000000000000000000000000000000000000001000000000000000: n3874 = n3863;
      59'b00000000000000000000000000000000000000000000100000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000010000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000001000000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000100000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000010000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000001000000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000100000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000010000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000001000000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000100000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000010000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000001000: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000100: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000010: n3874 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000001: n3874 = 2'b00;
      default: n3874 = 2'bX;
    endcase
  /*# T80_MCode.vhd:528:25 */
  assign n3875 = n2433[3:2]; // extract
  /*# T80_MCode.vhd:558:25 */
  assign n3876 = n2484[3:2]; // extract
  /*# T80_MCode.vhd:641:33 */
  assign n3877 = n2532[3:2]; // extract
  /*# T80_MCode.vhd:799:25 */
  assign n3878 = n3021[3:2]; // extract
  /*# T80_MCode.vhd:1118:25 */
  assign n3879 = n3451[3:2]; // extract
  /*# T80_MCode.vhd:1143:33 */
  assign n3880 = n3548[3:2]; // extract
  /*# T80_MCode.vhd:1172:25 */
  assign n3881 = n3602[3:2]; // extract
  /*# T80_MCode.vhd:1256:33 */
  assign n3882 = n3675[3:2]; // extract
  /*# T80_MCode.vhd:1277:25 */
  assign n3883 = n3721[3:2]; // extract
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b01000000000000000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00100000000000000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00010000000000000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00001000000000000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000100000000000000000000000000000000000000000000000000000: n3886 = n3883;
      59'b00000010000000000000000000000000000000000000000000000000000: n3886 = n3882;
      59'b00000001000000000000000000000000000000000000000000000000000: n3886 = n3881;
      59'b00000000100000000000000000000000000000000000000000000000000: n3886 = n3880;
      59'b00000000010000000000000000000000000000000000000000000000000: n3886 = n3879;
      59'b00000000001000000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000100000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000010000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000001000000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000100000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000010000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000001000000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000100000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000010000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000001000000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000100000000000000000000000000000000000000: n3886 = 2'b11;
      59'b00000000000000000000010000000000000000000000000000000000000: n3886 = 2'b01;
      59'b00000000000000000000001000000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000100000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000010000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000001000000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000100000000000000000000000000000000: n3886 = n3878;
      59'b00000000000000000000000000010000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000001000000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000100000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000010000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000001000000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000100000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000010000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000001000000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000100000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000010000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000001000000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000100000000000000000000: n3886 = n3877;
      59'b00000000000000000000000000000000000000010000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000001000000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000100000000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000010000000000000000: n3886 = n3876;
      59'b00000000000000000000000000000000000000000001000000000000000: n3886 = n3875;
      59'b00000000000000000000000000000000000000000000100000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000010000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000001000000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000100000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000010000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000001000000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000100000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000010000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000001000000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000100000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000010000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000001000: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000100: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000010: n3886 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000001: n3886 = 2'b00;
      default: n3886 = 2'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n3895 = n3409;
      59'b00000000000100000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3895 = 1'b1;
      59'b00000000000000000000100000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3895 = n3088;
      59'b00000000000000000000000100000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3895 = 1'b1;
      59'b00000000000000000000000000000001000000000000000000000000000: n3895 = n2900;
      59'b00000000000000000000000000000000100000000000000000000000000: n3895 = 1'b1;
      59'b00000000000000000000000000000000010000000000000000000000000: n3895 = n2845;
      59'b00000000000000000000000000000000001000000000000000000000000: n3895 = 1'b1;
      59'b00000000000000000000000000000000000100000000000000000000000: n3895 = n2782;
      59'b00000000000000000000000000000000000010000000000000000000000: n3895 = n2740;
      59'b00000000000000000000000000000000000001000000000000000000000: n3895 = 1'b1;
      59'b00000000000000000000000000000000000000100000000000000000000: n3895 = n2536;
      59'b00000000000000000000000000000000000000010000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3895 = n2488;
      59'b00000000000000000000000000000000000000000001000000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n3895 = n2352;
      59'b00000000000000000000000000000000000000000000000100000000000: n3895 = n2314;
      59'b00000000000000000000000000000000000000000000000010000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n3895 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3895 = n2078;
      59'b00000000000000000000000000000000000000000000000000000000010: n3895 = n2047;
      59'b00000000000000000000000000000000000000000000000000000000001: n3895 = 1'b1;
      default: n3895 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n3898 = n3771;
      59'b00000100000000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3898 = n2205;
      59'b00000000000000000000000000000000000000000000000000001000000: n3898 = n2185;
      59'b00000000000000000000000000000000000000000000000000000100000: n3898 = n2171;
      59'b00000000000000000000000000000000000000000000000000000010000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3898 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3898 = 1'b0;
      default: n3898 = 1'bX;
    endcase
  /*# T80_MCode.vhd:641:33 */
  assign n3899 = n2540[2:0]; // extract
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b01000000000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00100000000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00010000000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00001000000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000100000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000010000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000001000000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000100000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000010000000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000001000000000000000000000000000000000000000000000000: n3902 = n3411;
      59'b00000000000100000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000010000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000001000000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000100000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000010000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000001000000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000100000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000010000000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000001000000000000000000000000000000000000000: n3902 = 3'b111;
      59'b00000000000000000000100000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000010000000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000001000000000000000000000000000000000000: n3902 = n3090;
      59'b00000000000000000000000100000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000010000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000001000000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000100000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000010000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000001000000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000100000000000000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000010000000000000000000000000000: n3902 = 3'b111;
      59'b00000000000000000000000000000001000000000000000000000000000: n3902 = n2902;
      59'b00000000000000000000000000000000100000000000000000000000000: n3902 = n1882;
      59'b00000000000000000000000000000000010000000000000000000000000: n3902 = n2847;
      59'b00000000000000000000000000000000001000000000000000000000000: n3902 = n1882;
      59'b00000000000000000000000000000000000100000000000000000000000: n3902 = n2784;
      59'b00000000000000000000000000000000000010000000000000000000000: n3902 = n2742;
      59'b00000000000000000000000000000000000001000000000000000000000: n3902 = 3'b111;
      59'b00000000000000000000000000000000000000100000000000000000000: n3902 = n3899;
      59'b00000000000000000000000000000000000000010000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000001000000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000100000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000010000000000000000: n3902 = n2490;
      59'b00000000000000000000000000000000000000000001000000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000100000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000010000000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000001000000000000: n3902 = n2354;
      59'b00000000000000000000000000000000000000000000000100000000000: n3902 = n2316;
      59'b00000000000000000000000000000000000000000000000010000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000001000000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000000100000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000000010000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000000001000000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000000000100000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000000000010000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000000000001000: n3902 = 3'b000;
      59'b00000000000000000000000000000000000000000000000000000000100: n3902 = n2080;
      59'b00000000000000000000000000000000000000000000000000000000010: n3902 = n2049;
      59'b00000000000000000000000000000000000000000000000000000000001: n3902 = n1882;
      default: n3902 = 3'bX;
    endcase
  /*# T80_MCode.vhd:641:33 */
  assign n3903 = n2540[3]; // extract
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n3906 = n3903;
      59'b00000000000000000000000000000000000000010000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3906 = n2492;
      59'b00000000000000000000000000000000000000000001000000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n3906 = n2318;
      59'b00000000000000000000000000000000000000000000000010000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3906 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3906 = 1'b0;
      default: n3906 = 1'bX;
    endcase
  /*# T80_MCode.vhd:199:26 */
  assign n3907 = n1883[0]; // extract
  /*# T80_MCode.vhd:303:25 */
  assign n3908 = n2112[0]; // extract
  /*# T80_MCode.vhd:315:25 */
  assign n3909 = n2152[0]; // extract
  /*# T80_MCode.vhd:375:25 */
  assign n3910 = n2222[0]; // extract
  /*# T80_MCode.vhd:387:25 */
  assign n3911 = n2242[0]; // extract
  /*# T80_MCode.vhd:412:33 */
  assign n3912 = n2268[0]; // extract
  /*# T80_MCode.vhd:502:33 */
  assign n3913 = n2387[0]; // extract
  /*# T80_MCode.vhd:528:25 */
  assign n3914 = n2435[0]; // extract
  /*# T80_MCode.vhd:641:33 */
  assign n3915 = n2544[0]; // extract
  /*# T80_MCode.vhd:199:26 */
  assign n3916 = n1883[0]; // extract
  /*# T80_MCode.vhd:700:25 */
  assign n3917 = n2744[0]; // extract
  /*# T80_MCode.vhd:720:25 */
  assign n3918 = n2786[0]; // extract
  /*# T80_MCode.vhd:738:25 */
  assign n3920 = n2850[0]; // extract
  /*# T80_MCode.vhd:765:25 */
  assign n3922 = n2905[0]; // extract
  /*# T80_MCode.vhd:799:25 */
  assign n3923 = n3022[0]; // extract
  /*# T80_MCode.vhd:1094:33 */
  assign n3924 = n3414[0]; // extract
  /*# T80_MCode.vhd:1118:25 */
  assign n3925 = n3455[0]; // extract
  /*# T80_MCode.vhd:1143:33 */
  assign n3926 = n3551[0]; // extract
  /*# T80_MCode.vhd:1277:25 */
  assign n3927 = n3725[0]; // extract
  /*# T80_MCode.vhd:1313:33 */
  assign n3928 = n3791[0]; // extract
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3931 = n3928;
      59'b00001000000000000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3931 = n3927;
      59'b00000010000000000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3931 = n3926;
      59'b00000000010000000000000000000000000000000000000000000000000: n3931 = n3925;
      59'b00000000001000000000000000000000000000000000000000000000000: n3931 = n3924;
      59'b00000000000100000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3931 = n3092;
      59'b00000000000000000000000100000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3931 = n3923;
      59'b00000000000000000000000000010000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3931 = n3922;
      59'b00000000000000000000000000000000100000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n3931 = n3920;
      59'b00000000000000000000000000000000001000000000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n3931 = n3918;
      59'b00000000000000000000000000000000000010000000000000000000000: n3931 = n3917;
      59'b00000000000000000000000000000000000001000000000000000000000: n3931 = n3916;
      59'b00000000000000000000000000000000000000100000000000000000000: n3931 = n3915;
      59'b00000000000000000000000000000000000000010000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3931 = n3914;
      59'b00000000000000000000000000000000000000000000100000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3931 = n3913;
      59'b00000000000000000000000000000000000000000000001000000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n3931 = n3912;
      59'b00000000000000000000000000000000000000000000000001000000000: n3931 = n3911;
      59'b00000000000000000000000000000000000000000000000000100000000: n3931 = n3910;
      59'b00000000000000000000000000000000000000000000000000010000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3931 = n3909;
      59'b00000000000000000000000000000000000000000000000000000001000: n3931 = n3908;
      59'b00000000000000000000000000000000000000000000000000000000100: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3931 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3931 = n3907;
      default: n3931 = 1'bX;
    endcase
  /*# T80_MCode.vhd:199:26 */
  assign n3932 = n1883[2:1]; // extract
  /*# T80_MCode.vhd:303:25 */
  assign n3933 = n2112[2:1]; // extract
  /*# T80_MCode.vhd:315:25 */
  assign n3934 = n2152[2:1]; // extract
  /*# T80_MCode.vhd:375:25 */
  assign n3935 = n2222[2:1]; // extract
  /*# T80_MCode.vhd:387:25 */
  assign n3936 = n2242[2:1]; // extract
  /*# T80_MCode.vhd:412:33 */
  assign n3937 = n2268[2:1]; // extract
  /*# T80_MCode.vhd:502:33 */
  assign n3938 = n2387[2:1]; // extract
  /*# T80_MCode.vhd:528:25 */
  assign n3939 = n2435[2:1]; // extract
  /*# T80_MCode.vhd:641:33 */
  assign n3940 = n2544[2:1]; // extract
  /*# T80_MCode.vhd:199:26 */
  assign n3941 = n1883[2:1]; // extract
  /*# T80_MCode.vhd:700:25 */
  assign n3942 = n2744[2:1]; // extract
  /*# T80_MCode.vhd:720:25 */
  assign n3943 = n2786[2:1]; // extract
  /*# T80_MCode.vhd:738:25 */
  assign n3945 = n2850[2:1]; // extract
  /*# T80_MCode.vhd:765:25 */
  assign n3947 = n2905[2:1]; // extract
  /*# T80_MCode.vhd:799:25 */
  assign n3948 = n3022[2:1]; // extract
  /*# T80_MCode.vhd:1094:33 */
  assign n3949 = n3414[2:1]; // extract
  /*# T80_MCode.vhd:1118:25 */
  assign n3950 = n3455[2:1]; // extract
  /*# T80_MCode.vhd:1143:33 */
  assign n3951 = n3551[2:1]; // extract
  /*# T80_MCode.vhd:1277:25 */
  assign n3952 = n3725[2:1]; // extract
  /*# T80_MCode.vhd:1313:33 */
  assign n3953 = n3791[2:1]; // extract
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b01000000000000000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00100000000000000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00010000000000000000000000000000000000000000000000000000000: n3956 = n3953;
      59'b00001000000000000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000100000000000000000000000000000000000000000000000000000: n3956 = n3952;
      59'b00000010000000000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000001000000000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000100000000000000000000000000000000000000000000000000: n3956 = n3951;
      59'b00000000010000000000000000000000000000000000000000000000000: n3956 = n3950;
      59'b00000000001000000000000000000000000000000000000000000000000: n3956 = n3949;
      59'b00000000000100000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000010000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000001000000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000100000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000010000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000001000000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000100000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000010000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000001000000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000100000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000010000000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000001000000000000000000000000000000000000: n3956 = n3094;
      59'b00000000000000000000000100000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000010000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000001000000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000100000000000000000000000000000000: n3956 = n3948;
      59'b00000000000000000000000000010000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000001000000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000100000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000010000000000000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000001000000000000000000000000000: n3956 = n3947;
      59'b00000000000000000000000000000000100000000000000000000000000: n3956 = 2'b01;
      59'b00000000000000000000000000000000010000000000000000000000000: n3956 = n3945;
      59'b00000000000000000000000000000000001000000000000000000000000: n3956 = 2'b01;
      59'b00000000000000000000000000000000000100000000000000000000000: n3956 = n3943;
      59'b00000000000000000000000000000000000010000000000000000000000: n3956 = n3942;
      59'b00000000000000000000000000000000000001000000000000000000000: n3956 = n3941;
      59'b00000000000000000000000000000000000000100000000000000000000: n3956 = n3940;
      59'b00000000000000000000000000000000000000010000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000001000000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000100000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000010000000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000001000000000000000: n3956 = n3939;
      59'b00000000000000000000000000000000000000000000100000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000010000000000000: n3956 = n3938;
      59'b00000000000000000000000000000000000000000000001000000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000000100000000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000000010000000000: n3956 = n3937;
      59'b00000000000000000000000000000000000000000000000001000000000: n3956 = n3936;
      59'b00000000000000000000000000000000000000000000000000100000000: n3956 = n3935;
      59'b00000000000000000000000000000000000000000000000000010000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000001000000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000100000: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000010000: n3956 = n3934;
      59'b00000000000000000000000000000000000000000000000000000001000: n3956 = n3933;
      59'b00000000000000000000000000000000000000000000000000000000100: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000010: n3956 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000001: n3956 = n3932;
      default: n3956 = 2'bX;
    endcase
  /*# T80_MCode.vhd:375:25 */
  assign n3957 = n2222[3]; // extract
  /*# T80_MCode.vhd:387:25 */
  assign n3958 = n2242[3]; // extract
  /*# T80_MCode.vhd:412:33 */
  assign n3959 = n2268[3]; // extract
  /*# T80_MCode.vhd:502:33 */
  assign n3960 = n2387[3]; // extract
  /*# T80_MCode.vhd:528:25 */
  assign n3961 = n2435[3]; // extract
  /*# T80_MCode.vhd:641:33 */
  assign n3962 = n2544[3]; // extract
  /*# T80_MCode.vhd:738:25 */
  assign n3964 = n2850[3]; // extract
  /*# T80_MCode.vhd:765:25 */
  assign n3966 = n2905[3]; // extract
  /*# T80_MCode.vhd:799:25 */
  assign n3967 = n3022[3]; // extract
  /*# T80_MCode.vhd:1094:33 */
  assign n3968 = n3414[3]; // extract
  /*# T80_MCode.vhd:1118:25 */
  assign n3969 = n3455[3]; // extract
  /*# T80_MCode.vhd:1143:33 */
  assign n3970 = n3551[3]; // extract
  /*# T80_MCode.vhd:1277:25 */
  assign n3971 = n3725[3]; // extract
  /*# T80_MCode.vhd:1313:33 */
  assign n3972 = n3791[3]; // extract
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3975 = n3972;
      59'b00001000000000000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3975 = n3971;
      59'b00000010000000000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3975 = n3970;
      59'b00000000010000000000000000000000000000000000000000000000000: n3975 = n3969;
      59'b00000000001000000000000000000000000000000000000000000000000: n3975 = n3968;
      59'b00000000000100000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3975 = n3096;
      59'b00000000000000000000000100000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3975 = n3967;
      59'b00000000000000000000000000010000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3975 = n3966;
      59'b00000000000000000000000000000000100000000000000000000000000: n3975 = 1'b1;
      59'b00000000000000000000000000000000010000000000000000000000000: n3975 = n3964;
      59'b00000000000000000000000000000000001000000000000000000000000: n3975 = 1'b1;
      59'b00000000000000000000000000000000000100000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n3975 = n3962;
      59'b00000000000000000000000000000000000000010000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3975 = n3961;
      59'b00000000000000000000000000000000000000000000100000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3975 = n3960;
      59'b00000000000000000000000000000000000000000000001000000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n3975 = n3959;
      59'b00000000000000000000000000000000000000000000000001000000000: n3975 = n3958;
      59'b00000000000000000000000000000000000000000000000000100000000: n3975 = n3957;
      59'b00000000000000000000000000000000000000000000000000010000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3975 = n2154;
      59'b00000000000000000000000000000000000000000000000000000001000: n3975 = n2114;
      59'b00000000000000000000000000000000000000000000000000000000100: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3975 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3975 = 1'b0;
      default: n3975 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b01000000000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00100000000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00010000000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00001000000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000100000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000010000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000001000000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000100000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000010000000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000001000000000000000000000000000000000000000000000000: n3981 = n3416;
      59'b00000000000100000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000010000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000001000000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000100000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000010000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000001000000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000100000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000010000000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000001000000000000000000000000000000000000000: n3981 = 4'b1000;
      59'b00000000000000000000100000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000010000000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000001000000000000000000000000000000000000: n3981 = n3099;
      59'b00000000000000000000000100000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000010000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000001000000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000100000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000010000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000001000000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000100000000000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000010000000000000000000000000000: n3981 = 4'b1100;
      59'b00000000000000000000000000000001000000000000000000000000000: n3981 = n2907;
      59'b00000000000000000000000000000000100000000000000000000000000: n3981 = 4'b0010;
      59'b00000000000000000000000000000000010000000000000000000000000: n3981 = n2852;
      59'b00000000000000000000000000000000001000000000000000000000000: n3981 = 4'b0000;
      59'b00000000000000000000000000000000000100000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000010000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000001000000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000100000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000010000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000001000000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000100000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000010000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000001000000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000100000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000010000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000001000000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000100000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000010000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000001000000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000100000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000010000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000001000000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000000100000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000000010000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000000001000: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000000000100: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000000000010: n3981 = n1892;
      59'b00000000000000000000000000000000000000000000000000000000001: n3981 = n1892;
      default: n3981 = 4'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n3989 = n3419;
      59'b00000000000100000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3989 = 1'b1;
      59'b00000000000000000000100000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3989 = n3103;
      59'b00000000000000000000000100000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3989 = 1'b1;
      59'b00000000000000000000000000000001000000000000000000000000000: n3989 = n2910;
      59'b00000000000000000000000000000000100000000000000000000000000: n3989 = 1'b1;
      59'b00000000000000000000000000000000010000000000000000000000000: n3989 = n2855;
      59'b00000000000000000000000000000000001000000000000000000000000: n3989 = 1'b1;
      59'b00000000000000000000000000000000000100000000000000000000000: n3989 = n2789;
      59'b00000000000000000000000000000000000010000000000000000000000: n3989 = n2747;
      59'b00000000000000000000000000000000000001000000000000000000000: n3989 = 1'b1;
      59'b00000000000000000000000000000000000000100000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3989 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3989 = 1'b0;
      default: n3989 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3994 = n2913;
      59'b00000000000000000000000000000000100000000000000000000000000: n3994 = 1'b1;
      59'b00000000000000000000000000000000010000000000000000000000000: n3994 = n2858;
      59'b00000000000000000000000000000000001000000000000000000000000: n3994 = 1'b1;
      59'b00000000000000000000000000000000000100000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3994 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3994 = 1'b0;
      default: n3994 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n3997 = n3107;
      59'b00000000000000000000000100000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n3997 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n3997 = 1'b0;
      default: n3997 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b01000000000000000000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00100000000000000000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00010000000000000000000000000000000000000000000000000000000: n4000 = n3794;
      59'b00001000000000000000000000000000000000000000000000000000000: n4000 = n3774;
      59'b00000100000000000000000000000000000000000000000000000000000: n4000 = n3729;
      59'b00000010000000000000000000000000000000000000000000000000000: n4000 = n3678;
      59'b00000001000000000000000000000000000000000000000000000000000: n4000 = n3606;
      59'b00000000100000000000000000000000000000000000000000000000000: n4000 = n3554;
      59'b00000000010000000000000000000000000000000000000000000000000: n4000 = n3459;
      59'b00000000001000000000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000100000000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000010000000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000001000000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000100000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000010000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000001000000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000100000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000010000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000001000000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000100000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000010000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000001000000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000100000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000010000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000001000000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000100000000000000000000000000000000: n4000 = n3023;
      59'b00000000000000000000000000010000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000001000000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000100000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000010000000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000001000000000000000000000000000: n4000 = n2917;
      59'b00000000000000000000000000000000100000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000010000000000000000000000000: n4000 = n2862;
      59'b00000000000000000000000000000000001000000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000100000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000010000000000000000000000: n4000 = n2750;
      59'b00000000000000000000000000000000000001000000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000000100000000000000000000: n4000 = n2550;
      59'b00000000000000000000000000000000000000010000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000000001000000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000000000100000000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000000000010000000000000000: n4000 = n2496;
      59'b00000000000000000000000000000000000000000001000000000000000: n4000 = n2439;
      59'b00000000000000000000000000000000000000000000100000000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000000000000010000000000000: n4000 = n2391;
      59'b00000000000000000000000000000000000000000000001000000000000: n4000 = n2358;
      59'b00000000000000000000000000000000000000000000000100000000000: n4000 = 3'b111;
      59'b00000000000000000000000000000000000000000000000010000000000: n4000 = n2271;
      59'b00000000000000000000000000000000000000000000000001000000000: n4000 = n2245;
      59'b00000000000000000000000000000000000000000000000000100000000: n4000 = n2225;
      59'b00000000000000000000000000000000000000000000000000010000000: n4000 = n2208;
      59'b00000000000000000000000000000000000000000000000000001000000: n4000 = n2188;
      59'b00000000000000000000000000000000000000000000000000000100000: n4000 = n2174;
      59'b00000000000000000000000000000000000000000000000000000010000: n4000 = n2157;
      59'b00000000000000000000000000000000000000000000000000000001000: n4000 = n2117;
      59'b00000000000000000000000000000000000000000000000000000000100: n4000 = n2083;
      59'b00000000000000000000000000000000000000000000000000000000010: n4000 = 3'b111;
      59'b00000000000000000000000000000000000000000000000000000000001: n4000 = 3'b111;
      default: n4000 = 3'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4003 = n3797;
      59'b00001000000000000000000000000000000000000000000000000000000: n4003 = n3777;
      59'b00000100000000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4003 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4003 = 1'b0;
      default: n4003 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4006 = n3681;
      59'b00000001000000000000000000000000000000000000000000000000000: n4006 = n3609;
      59'b00000000100000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4006 = n3235;
      59'b00000000000000000010000000000000000000000000000000000000000: n4006 = n3174;
      59'b00000000000000000001000000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4006 = n3025;
      59'b00000000000000000000000000010000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4006 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4006 = 1'b0;
      default: n4006 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4009 = n3422;
      59'b00000000000100000000000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4009 = n3384;
      59'b00000000000001000000000000000000000000000000000000000000000: n4009 = n3358;
      59'b00000000000000100000000000000000000000000000000000000000000: n4009 = n3331;
      59'b00000000000000010000000000000000000000000000000000000000000: n4009 = n3305;
      59'b00000000000000001000000000000000000000000000000000000000000: n4009 = n3278;
      59'b00000000000000000100000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4009 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4009 = 1'b0;
      default: n4009 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4013 = 1'b1;
      59'b00000000000010000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4013 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4013 = 1'b0;
      default: n4013 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4016 = n3557;
      59'b00000000010000000000000000000000000000000000000000000000000: n4016 = n3462;
      59'b00000000001000000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4016 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4016 = 1'b0;
      default: n4016 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4019 = n3732;
      59'b00000010000000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4019 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4019 = 1'b0;
      default: n4019 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4022 = n3684;
      59'b00000001000000000000000000000000000000000000000000000000000: n4022 = n3612;
      59'b00000000100000000000000000000000000000000000000000000000000: n4022 = n3560;
      59'b00000000010000000000000000000000000000000000000000000000000: n4022 = n3465;
      59'b00000000001000000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4022 = n3238;
      59'b00000000000000000010000000000000000000000000000000000000000: n4022 = n3177;
      59'b00000000000000000001000000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4022 = n3027;
      59'b00000000000000000000000000010000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4022 = n2553;
      59'b00000000000000000000000000000000000000010000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4022 = n2394;
      59'b00000000000000000000000000000000000000000000001000000000000: n4022 = n2361;
      59'b00000000000000000000000000000000000000000000000100000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4022 = n2274;
      59'b00000000000000000000000000000000000000000000000001000000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4022 = n2211;
      59'b00000000000000000000000000000000000000000000000000001000000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4022 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4022 = 1'b0;
      default: n4022 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4025 = n3563;
      59'b00000000010000000000000000000000000000000000000000000000000: n4025 = n3468;
      59'b00000000001000000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4025 = n3241;
      59'b00000000000000000010000000000000000000000000000000000000000: n4025 = n3180;
      59'b00000000000000000001000000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4025 = n2556;
      59'b00000000000000000000000000000000000000010000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4025 = n2397;
      59'b00000000000000000000000000000000000000000000001000000000000: n4025 = n2364;
      59'b00000000000000000000000000000000000000000000000100000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4025 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4025 = 1'b0;
      default: n4025 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4029 = 1'b1;
      59'b00000000000000000000000000000000000000000000010000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4029 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4029 = 1'b0;
      default: n4029 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4033 = 1'b1;
      59'b00000000000000000000000000000000000000000010000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4033 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4033 = 1'b0;
      default: n4033 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4037 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4037 = 1'b1;
      default: n4037 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4041 = 1'b1;
      59'b00000000000000000000000000000000000000000100000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4041 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4041 = 1'b0;
      default: n4041 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4045 = 1'b1;
      59'b00000000000000000000000000000000000000001000000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4045 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4045 = 1'b0;
      default: n4045 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4048 = n3426;
      59'b00000000000100000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4048 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4048 = 1'b0;
      default: n4048 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4052 = 1'b1;
      59'b00000000000000000000000000000010000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4052 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4052 = 1'b0;
      default: n4052 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4056 = 1'b1;
      59'b00000000000000000000000000000100000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4056 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4056 = 1'b0;
      default: n4056 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4060 = 1'b1;
      59'b00000000000000000000000000001000000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4060 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4060 = 1'b0;
      default: n4060 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b01000000000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00100000000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00010000000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00001000000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000100000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000010000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000001000000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000100000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000010000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000001000000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000100000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000010000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000001000000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000100000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000010000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000001000000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000100000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000010000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000001000000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000100000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000010000000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000001000000000000000000000000000000000000: n4063 = n3110;
      59'b00000000000000000000000100000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000010000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000001000000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000100000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000010000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000001000000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000100000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000010000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000001000000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000100000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000010000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000001000000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000100000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000010000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000001000000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000100000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000010000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000001000000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000100000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000010000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000001000000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000100000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000010000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000001000000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000100000000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000010000000000: n4063 = n2277;
      59'b00000000000000000000000000000000000000000000000001000000000: n4063 = n2248;
      59'b00000000000000000000000000000000000000000000000000100000000: n4063 = n2228;
      59'b00000000000000000000000000000000000000000000000000010000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000001000000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000100000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000010000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000001000: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000100: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000010: n4063 = 2'b00;
      59'b00000000000000000000000000000000000000000000000000000000001: n4063 = 2'b00;
      default: n4063 = 2'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4067 = 1'b1;
      59'b00000000000000000000000001000000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4067 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4067 = 1'b0;
      default: n4067 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4071 = 1'b1;
      59'b00000000000000000000000010000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4071 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4071 = 1'b0;
      default: n4071 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4075 = 1'b1;
      59'b00000000000000000000000000100000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4075 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4075 = 1'b0;
      default: n4075 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00001000000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000010000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000010000000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000001000000000000000000000000000000000000000000000000: n4078 = n3429;
      59'b00000000000100000000000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4078 = n3387;
      59'b00000000000001000000000000000000000000000000000000000000000: n4078 = n3361;
      59'b00000000000000100000000000000000000000000000000000000000000: n4078 = n3334;
      59'b00000000000000010000000000000000000000000000000000000000000: n4078 = n3308;
      59'b00000000000000001000000000000000000000000000000000000000000: n4078 = n3281;
      59'b00000000000000000100000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4078 = n3114;
      59'b00000000000000000000000100000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000010000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000100000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000001000000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000010000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000100000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000001000000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000001000000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000100000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000010000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000001000: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000100: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4078 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4078 = 1'b0;
      default: n4078 = 1'bX;
    endcase
  /*# T80_MCode.vhd:265:17 */
  always @*
    case (n3812)
      59'b10000000000000000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b01000000000000000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00100000000000000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00010000000000000000000000000000000000000000000000000000000: n4081 = n3800;
      59'b00001000000000000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000100000000000000000000000000000000000000000000000000000: n4081 = n3736;
      59'b00000010000000000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000001000000000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000100000000000000000000000000000000000000000000000000: n4081 = n3567;
      59'b00000000010000000000000000000000000000000000000000000000000: n4081 = n3472;
      59'b00000000001000000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000100000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000010000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000001000000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000100000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000010000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000001000000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000100000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000010000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000001000000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000100000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000010000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000001000000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000100000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000010000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000001000000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000100000000000000000000000000000000: n4081 = n3028;
      59'b00000000000000000000000000010000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000001000000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000100000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000010000000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000001000000000000000000000000000: n4081 = n2920;
      59'b00000000000000000000000000000000100000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000010000000000000000000000000: n4081 = n2865;
      59'b00000000000000000000000000000000001000000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000100000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000010000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000001000000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000100000000000000000000: n4081 = n2560;
      59'b00000000000000000000000000000000000000010000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000001000000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000100000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000010000000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000001000000000000000: n4081 = n2443;
      59'b00000000000000000000000000000000000000000000100000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000010000000000000: n4081 = n2401;
      59'b00000000000000000000000000000000000000000000001000000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000000100000000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000000010000000000: n4081 = n2280;
      59'b00000000000000000000000000000000000000000000000001000000000: n4081 = n2251;
      59'b00000000000000000000000000000000000000000000000000100000000: n4081 = n2231;
      59'b00000000000000000000000000000000000000000000000000010000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000001000000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000100000: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000010000: n4081 = n2160;
      59'b00000000000000000000000000000000000000000000000000000001000: n4081 = n2120;
      59'b00000000000000000000000000000000000000000000000000000000100: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000010: n4081 = 1'b0;
      59'b00000000000000000000000000000000000000000000000000000000001: n4081 = 1'b0;
      default: n4081 = 1'bX;
    endcase
  /*# T80_MCode.vhd:257:17 */
  assign n4083 = iset == 2'b00;
  /*# T80_MCode.vhd:1356:54 */
  assign n4084 = ir[2:0]; // extract
  /*# T80_MCode.vhd:1357:54 */
  assign n4085 = ir[2:0]; // extract
  /*# T80_MCode.vhd:1376:44 */
  assign n4087 = xy_state == 2'b00;
  /*# T80_MCode.vhd:1377:51 */
  assign n4089 = mcycle == 3'b001;
  /*# T80_MCode.vhd:1377:41 */
  assign n4092 = n4089 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1377:41 */
  assign n4094 = n4089 ? 4'b1000 : n1892;
  /*# T80_MCode.vhd:1377:41 */
  assign n4097 = n4089 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1386:46 */
  assign n4098 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1387:41 */
  assign n4100 = n4098 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1387:48 */
  assign n4102 = n4098 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1387:48 */
  assign n4103 = n4100 | n4102;
  /*# T80_MCode.vhd:1389:41 */
  assign n4105 = n4098 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1395:41 */
  assign n4107 = n4098 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1386:41 */
  assign n4108 = {n4107, n4105, n4103};
  /*# T80_MCode.vhd:1386:41 */
  always @*
    case (n4108)
      3'b100: n4110 = n1889;
      3'b010: n4110 = 3'b100;
      3'b001: n4110 = n1889;
      default: n4110 = n1889;
    endcase
  /*# T80_MCode.vhd:1386:41 */
  always @*
    case (n4108)
      3'b100: n4113 = 1'b0;
      3'b010: n4113 = 1'b1;
      3'b001: n4113 = 1'b0;
      default: n4113 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1386:41 */
  always @*
    case (n4108)
      3'b100: n4115 = n1892;
      3'b010: n4115 = 4'b1000;
      3'b001: n4115 = n1892;
      default: n4115 = n1892;
    endcase
  /*# T80_MCode.vhd:1386:41 */
  always @*
    case (n4108)
      3'b100: n4118 = 1'b0;
      3'b010: n4118 = 1'b1;
      3'b001: n4118 = 1'b0;
      default: n4118 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1386:41 */
  always @*
    case (n4108)
      3'b100: n4122 = 3'b111;
      3'b010: n4122 = 3'b010;
      3'b001: n4122 = 3'b010;
      default: n4122 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1386:41 */
  always @*
    case (n4108)
      3'b100: n4125 = 1'b1;
      3'b010: n4125 = 1'b0;
      3'b001: n4125 = 1'b0;
      default: n4125 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1376:33 */
  assign n4128 = n4087 ? 3'b001 : 3'b011;
  /*# T80_MCode.vhd:1376:33 */
  assign n4129 = n4087 ? n1889 : n4110;
  /*# T80_MCode.vhd:1376:33 */
  assign n4130 = n4087 ? n4092 : n4113;
  /*# T80_MCode.vhd:1376:33 */
  assign n4131 = n4087 ? n4094 : n4115;
  /*# T80_MCode.vhd:1376:33 */
  assign n4132 = n4087 ? n4097 : n4118;
  /*# T80_MCode.vhd:1376:33 */
  assign n4134 = n4087 ? 3'b111 : n4122;
  /*# T80_MCode.vhd:1376:33 */
  assign n4136 = n4087 ? 1'b0 : n4125;
  /*# T80_MCode.vhd:1376:33 */
  assign n4139 = n4087 ? 1'b0 : 1'b1;
  /*# T80_MCode.vhd:1360:25 */
  assign n4141 = ir == 8'b00000000;
  /*# T80_MCode.vhd:1360:40 */
  assign n4143 = ir == 8'b00000001;
  /*# T80_MCode.vhd:1360:40 */
  assign n4144 = n4141 | n4143;
  /*# T80_MCode.vhd:1360:51 */
  assign n4146 = ir == 8'b00000010;
  /*# T80_MCode.vhd:1360:51 */
  assign n4147 = n4144 | n4146;
  /*# T80_MCode.vhd:1360:62 */
  assign n4149 = ir == 8'b00000011;
  /*# T80_MCode.vhd:1360:62 */
  assign n4150 = n4147 | n4149;
  /*# T80_MCode.vhd:1360:73 */
  assign n4152 = ir == 8'b00000100;
  /*# T80_MCode.vhd:1360:73 */
  assign n4153 = n4150 | n4152;
  /*# T80_MCode.vhd:1360:84 */
  assign n4155 = ir == 8'b00000101;
  /*# T80_MCode.vhd:1360:84 */
  assign n4156 = n4153 | n4155;
  /*# T80_MCode.vhd:1360:95 */
  assign n4158 = ir == 8'b00000111;
  /*# T80_MCode.vhd:1360:95 */
  assign n4159 = n4156 | n4158;
  /*# T80_MCode.vhd:1361:33 */
  assign n4161 = ir == 8'b00010000;
  /*# T80_MCode.vhd:1361:33 */
  assign n4162 = n4159 | n4161;
  /*# T80_MCode.vhd:1361:44 */
  assign n4164 = ir == 8'b00010001;
  /*# T80_MCode.vhd:1361:44 */
  assign n4165 = n4162 | n4164;
  /*# T80_MCode.vhd:1361:55 */
  assign n4167 = ir == 8'b00010010;
  /*# T80_MCode.vhd:1361:55 */
  assign n4168 = n4165 | n4167;
  /*# T80_MCode.vhd:1361:66 */
  assign n4170 = ir == 8'b00010011;
  /*# T80_MCode.vhd:1361:66 */
  assign n4171 = n4168 | n4170;
  /*# T80_MCode.vhd:1361:77 */
  assign n4173 = ir == 8'b00010100;
  /*# T80_MCode.vhd:1361:77 */
  assign n4174 = n4171 | n4173;
  /*# T80_MCode.vhd:1361:88 */
  assign n4176 = ir == 8'b00010101;
  /*# T80_MCode.vhd:1361:88 */
  assign n4177 = n4174 | n4176;
  /*# T80_MCode.vhd:1361:99 */
  assign n4179 = ir == 8'b00010111;
  /*# T80_MCode.vhd:1361:99 */
  assign n4180 = n4177 | n4179;
  /*# T80_MCode.vhd:1362:33 */
  assign n4182 = ir == 8'b00001000;
  /*# T80_MCode.vhd:1362:33 */
  assign n4183 = n4180 | n4182;
  /*# T80_MCode.vhd:1362:44 */
  assign n4185 = ir == 8'b00001001;
  /*# T80_MCode.vhd:1362:44 */
  assign n4186 = n4183 | n4185;
  /*# T80_MCode.vhd:1362:55 */
  assign n4188 = ir == 8'b00001010;
  /*# T80_MCode.vhd:1362:55 */
  assign n4189 = n4186 | n4188;
  /*# T80_MCode.vhd:1362:66 */
  assign n4191 = ir == 8'b00001011;
  /*# T80_MCode.vhd:1362:66 */
  assign n4192 = n4189 | n4191;
  /*# T80_MCode.vhd:1362:77 */
  assign n4194 = ir == 8'b00001100;
  /*# T80_MCode.vhd:1362:77 */
  assign n4195 = n4192 | n4194;
  /*# T80_MCode.vhd:1362:88 */
  assign n4197 = ir == 8'b00001101;
  /*# T80_MCode.vhd:1362:88 */
  assign n4198 = n4195 | n4197;
  /*# T80_MCode.vhd:1362:99 */
  assign n4200 = ir == 8'b00001111;
  /*# T80_MCode.vhd:1362:99 */
  assign n4201 = n4198 | n4200;
  /*# T80_MCode.vhd:1363:33 */
  assign n4203 = ir == 8'b00011000;
  /*# T80_MCode.vhd:1363:33 */
  assign n4204 = n4201 | n4203;
  /*# T80_MCode.vhd:1363:44 */
  assign n4206 = ir == 8'b00011001;
  /*# T80_MCode.vhd:1363:44 */
  assign n4207 = n4204 | n4206;
  /*# T80_MCode.vhd:1363:55 */
  assign n4209 = ir == 8'b00011010;
  /*# T80_MCode.vhd:1363:55 */
  assign n4210 = n4207 | n4209;
  /*# T80_MCode.vhd:1363:66 */
  assign n4212 = ir == 8'b00011011;
  /*# T80_MCode.vhd:1363:66 */
  assign n4213 = n4210 | n4212;
  /*# T80_MCode.vhd:1363:77 */
  assign n4215 = ir == 8'b00011100;
  /*# T80_MCode.vhd:1363:77 */
  assign n4216 = n4213 | n4215;
  /*# T80_MCode.vhd:1363:88 */
  assign n4218 = ir == 8'b00011101;
  /*# T80_MCode.vhd:1363:88 */
  assign n4219 = n4216 | n4218;
  /*# T80_MCode.vhd:1363:99 */
  assign n4221 = ir == 8'b00011111;
  /*# T80_MCode.vhd:1363:99 */
  assign n4222 = n4219 | n4221;
  /*# T80_MCode.vhd:1364:33 */
  assign n4224 = ir == 8'b00100000;
  /*# T80_MCode.vhd:1364:33 */
  assign n4225 = n4222 | n4224;
  /*# T80_MCode.vhd:1364:44 */
  assign n4227 = ir == 8'b00100001;
  /*# T80_MCode.vhd:1364:44 */
  assign n4228 = n4225 | n4227;
  /*# T80_MCode.vhd:1364:55 */
  assign n4230 = ir == 8'b00100010;
  /*# T80_MCode.vhd:1364:55 */
  assign n4231 = n4228 | n4230;
  /*# T80_MCode.vhd:1364:66 */
  assign n4233 = ir == 8'b00100011;
  /*# T80_MCode.vhd:1364:66 */
  assign n4234 = n4231 | n4233;
  /*# T80_MCode.vhd:1364:77 */
  assign n4236 = ir == 8'b00100100;
  /*# T80_MCode.vhd:1364:77 */
  assign n4237 = n4234 | n4236;
  /*# T80_MCode.vhd:1364:88 */
  assign n4239 = ir == 8'b00100101;
  /*# T80_MCode.vhd:1364:88 */
  assign n4240 = n4237 | n4239;
  /*# T80_MCode.vhd:1364:99 */
  assign n4242 = ir == 8'b00100111;
  /*# T80_MCode.vhd:1364:99 */
  assign n4243 = n4240 | n4242;
  /*# T80_MCode.vhd:1365:33 */
  assign n4245 = ir == 8'b00101000;
  /*# T80_MCode.vhd:1365:33 */
  assign n4246 = n4243 | n4245;
  /*# T80_MCode.vhd:1365:44 */
  assign n4248 = ir == 8'b00101001;
  /*# T80_MCode.vhd:1365:44 */
  assign n4249 = n4246 | n4248;
  /*# T80_MCode.vhd:1365:55 */
  assign n4251 = ir == 8'b00101010;
  /*# T80_MCode.vhd:1365:55 */
  assign n4252 = n4249 | n4251;
  /*# T80_MCode.vhd:1365:66 */
  assign n4254 = ir == 8'b00101011;
  /*# T80_MCode.vhd:1365:66 */
  assign n4255 = n4252 | n4254;
  /*# T80_MCode.vhd:1365:77 */
  assign n4257 = ir == 8'b00101100;
  /*# T80_MCode.vhd:1365:77 */
  assign n4258 = n4255 | n4257;
  /*# T80_MCode.vhd:1365:88 */
  assign n4260 = ir == 8'b00101101;
  /*# T80_MCode.vhd:1365:88 */
  assign n4261 = n4258 | n4260;
  /*# T80_MCode.vhd:1365:99 */
  assign n4263 = ir == 8'b00101111;
  /*# T80_MCode.vhd:1365:99 */
  assign n4264 = n4261 | n4263;
  /*# T80_MCode.vhd:1366:33 */
  assign n4266 = ir == 8'b00110000;
  /*# T80_MCode.vhd:1366:33 */
  assign n4267 = n4264 | n4266;
  /*# T80_MCode.vhd:1366:44 */
  assign n4269 = ir == 8'b00110001;
  /*# T80_MCode.vhd:1366:44 */
  assign n4270 = n4267 | n4269;
  /*# T80_MCode.vhd:1366:55 */
  assign n4272 = ir == 8'b00110010;
  /*# T80_MCode.vhd:1366:55 */
  assign n4273 = n4270 | n4272;
  /*# T80_MCode.vhd:1366:66 */
  assign n4275 = ir == 8'b00110011;
  /*# T80_MCode.vhd:1366:66 */
  assign n4276 = n4273 | n4275;
  /*# T80_MCode.vhd:1366:77 */
  assign n4278 = ir == 8'b00110100;
  /*# T80_MCode.vhd:1366:77 */
  assign n4279 = n4276 | n4278;
  /*# T80_MCode.vhd:1366:88 */
  assign n4281 = ir == 8'b00110101;
  /*# T80_MCode.vhd:1366:88 */
  assign n4282 = n4279 | n4281;
  /*# T80_MCode.vhd:1366:99 */
  assign n4284 = ir == 8'b00110111;
  /*# T80_MCode.vhd:1366:99 */
  assign n4285 = n4282 | n4284;
  /*# T80_MCode.vhd:1367:33 */
  assign n4287 = ir == 8'b00111000;
  /*# T80_MCode.vhd:1367:33 */
  assign n4288 = n4285 | n4287;
  /*# T80_MCode.vhd:1367:44 */
  assign n4290 = ir == 8'b00111001;
  /*# T80_MCode.vhd:1367:44 */
  assign n4291 = n4288 | n4290;
  /*# T80_MCode.vhd:1367:55 */
  assign n4293 = ir == 8'b00111010;
  /*# T80_MCode.vhd:1367:55 */
  assign n4294 = n4291 | n4293;
  /*# T80_MCode.vhd:1367:66 */
  assign n4296 = ir == 8'b00111011;
  /*# T80_MCode.vhd:1367:66 */
  assign n4297 = n4294 | n4296;
  /*# T80_MCode.vhd:1367:77 */
  assign n4299 = ir == 8'b00111100;
  /*# T80_MCode.vhd:1367:77 */
  assign n4300 = n4297 | n4299;
  /*# T80_MCode.vhd:1367:88 */
  assign n4302 = ir == 8'b00111101;
  /*# T80_MCode.vhd:1367:88 */
  assign n4303 = n4300 | n4302;
  /*# T80_MCode.vhd:1367:99 */
  assign n4305 = ir == 8'b00111111;
  /*# T80_MCode.vhd:1367:99 */
  assign n4306 = n4303 | n4305;
  /*# T80_MCode.vhd:1411:38 */
  assign n4307 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1412:33 */
  assign n4309 = n4307 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1412:40 */
  assign n4311 = n4307 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1412:40 */
  assign n4312 = n4309 | n4311;
  /*# T80_MCode.vhd:1414:33 */
  assign n4314 = n4307 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1420:33 */
  assign n4316 = n4307 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1411:33 */
  assign n4317 = {n4316, n4314, n4312};
  /*# T80_MCode.vhd:1411:33 */
  always @*
    case (n4317)
      3'b100: n4319 = n1889;
      3'b010: n4319 = 3'b100;
      3'b001: n4319 = n1889;
      default: n4319 = n1889;
    endcase
  /*# T80_MCode.vhd:1411:33 */
  always @*
    case (n4317)
      3'b100: n4322 = 1'b0;
      3'b010: n4322 = 1'b1;
      3'b001: n4322 = 1'b0;
      default: n4322 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1411:33 */
  always @*
    case (n4317)
      3'b100: n4324 = n1892;
      3'b010: n4324 = 4'b1000;
      3'b001: n4324 = n1892;
      default: n4324 = n1892;
    endcase
  /*# T80_MCode.vhd:1411:33 */
  always @*
    case (n4317)
      3'b100: n4327 = 1'b0;
      3'b010: n4327 = 1'b1;
      3'b001: n4327 = 1'b0;
      default: n4327 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1411:33 */
  always @*
    case (n4317)
      3'b100: n4331 = 3'b111;
      3'b010: n4331 = 3'b010;
      3'b001: n4331 = 3'b010;
      default: n4331 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1411:33 */
  always @*
    case (n4317)
      3'b100: n4334 = 1'b1;
      3'b010: n4334 = 1'b0;
      3'b001: n4334 = 1'b0;
      default: n4334 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1401:25 */
  assign n4336 = ir == 8'b00000110;
  /*# T80_MCode.vhd:1401:40 */
  assign n4338 = ir == 8'b00010110;
  /*# T80_MCode.vhd:1401:40 */
  assign n4339 = n4336 | n4338;
  /*# T80_MCode.vhd:1401:51 */
  assign n4341 = ir == 8'b00001110;
  /*# T80_MCode.vhd:1401:51 */
  assign n4342 = n4339 | n4341;
  /*# T80_MCode.vhd:1401:62 */
  assign n4344 = ir == 8'b00011110;
  /*# T80_MCode.vhd:1401:62 */
  assign n4345 = n4342 | n4344;
  /*# T80_MCode.vhd:1401:73 */
  assign n4347 = ir == 8'b00101110;
  /*# T80_MCode.vhd:1401:73 */
  assign n4348 = n4345 | n4347;
  /*# T80_MCode.vhd:1401:84 */
  assign n4350 = ir == 8'b00111110;
  /*# T80_MCode.vhd:1401:84 */
  assign n4351 = n4348 | n4350;
  /*# T80_MCode.vhd:1401:95 */
  assign n4353 = ir == 8'b00100110;
  /*# T80_MCode.vhd:1401:95 */
  assign n4354 = n4351 | n4353;
  /*# T80_MCode.vhd:1401:106 */
  assign n4356 = ir == 8'b00110110;
  /*# T80_MCode.vhd:1401:106 */
  assign n4357 = n4354 | n4356;
  /*# T80_MCode.vhd:1433:44 */
  assign n4359 = xy_state == 2'b00;
  /*# T80_MCode.vhd:1434:51 */
  assign n4361 = mcycle == 3'b001;
  /*# T80_MCode.vhd:1435:72 */
  assign n4362 = ir[2:0]; // extract
  /*# T80_MCode.vhd:1433:33 */
  assign n4363 = n4386 ? n4362 : n4085;
  /*# T80_MCode.vhd:1434:41 */
  assign n4365 = n4361 ? 4'b1001 : n1892;
  /*# T80_MCode.vhd:1442:46 */
  assign n4366 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1443:41 */
  assign n4368 = n4366 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1443:48 */
  assign n4370 = n4366 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1443:48 */
  assign n4371 = n4368 | n4370;
  /*# T80_MCode.vhd:1445:41 */
  assign n4373 = n4366 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1442:41 */
  assign n4374 = {n4373, n4371};
  /*# T80_MCode.vhd:1442:41 */
  always @*
    case (n4374)
      2'b10: n4376 = 3'b100;
      2'b01: n4376 = n1889;
      default: n4376 = n1889;
    endcase
  /*# T80_MCode.vhd:1442:41 */
  always @*
    case (n4374)
      2'b10: n4378 = 4'b1001;
      2'b01: n4378 = n1892;
      default: n4378 = n1892;
    endcase
  /*# T80_MCode.vhd:1442:41 */
  always @*
    case (n4374)
      2'b10: n4381 = 3'b111;
      2'b01: n4381 = 3'b010;
      default: n4381 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1433:33 */
  assign n4384 = n4359 ? 3'b001 : 3'b010;
  /*# T80_MCode.vhd:1433:33 */
  assign n4385 = n4359 ? n1889 : n4376;
  /*# T80_MCode.vhd:1433:33 */
  assign n4386 = n4361 & n4359;
  /*# T80_MCode.vhd:1433:33 */
  assign n4387 = n4359 ? n4365 : n4378;
  /*# T80_MCode.vhd:1433:33 */
  assign n4389 = n4359 ? 3'b111 : n4381;
  /*# T80_MCode.vhd:1433:33 */
  assign n4392 = n4359 ? 1'b0 : 1'b1;
  /*# T80_MCode.vhd:1424:25 */
  assign n4394 = ir == 8'b01000000;
  /*# T80_MCode.vhd:1424:40 */
  assign n4396 = ir == 8'b01000001;
  /*# T80_MCode.vhd:1424:40 */
  assign n4397 = n4394 | n4396;
  /*# T80_MCode.vhd:1424:51 */
  assign n4399 = ir == 8'b01000010;
  /*# T80_MCode.vhd:1424:51 */
  assign n4400 = n4397 | n4399;
  /*# T80_MCode.vhd:1424:62 */
  assign n4402 = ir == 8'b01000011;
  /*# T80_MCode.vhd:1424:62 */
  assign n4403 = n4400 | n4402;
  /*# T80_MCode.vhd:1424:73 */
  assign n4405 = ir == 8'b01000100;
  /*# T80_MCode.vhd:1424:73 */
  assign n4406 = n4403 | n4405;
  /*# T80_MCode.vhd:1424:84 */
  assign n4408 = ir == 8'b01000101;
  /*# T80_MCode.vhd:1424:84 */
  assign n4409 = n4406 | n4408;
  /*# T80_MCode.vhd:1424:95 */
  assign n4411 = ir == 8'b01000111;
  /*# T80_MCode.vhd:1424:95 */
  assign n4412 = n4409 | n4411;
  /*# T80_MCode.vhd:1425:33 */
  assign n4414 = ir == 8'b01001000;
  /*# T80_MCode.vhd:1425:33 */
  assign n4415 = n4412 | n4414;
  /*# T80_MCode.vhd:1425:44 */
  assign n4417 = ir == 8'b01001001;
  /*# T80_MCode.vhd:1425:44 */
  assign n4418 = n4415 | n4417;
  /*# T80_MCode.vhd:1425:55 */
  assign n4420 = ir == 8'b01001010;
  /*# T80_MCode.vhd:1425:55 */
  assign n4421 = n4418 | n4420;
  /*# T80_MCode.vhd:1425:66 */
  assign n4423 = ir == 8'b01001011;
  /*# T80_MCode.vhd:1425:66 */
  assign n4424 = n4421 | n4423;
  /*# T80_MCode.vhd:1425:77 */
  assign n4426 = ir == 8'b01001100;
  /*# T80_MCode.vhd:1425:77 */
  assign n4427 = n4424 | n4426;
  /*# T80_MCode.vhd:1425:88 */
  assign n4429 = ir == 8'b01001101;
  /*# T80_MCode.vhd:1425:88 */
  assign n4430 = n4427 | n4429;
  /*# T80_MCode.vhd:1425:99 */
  assign n4432 = ir == 8'b01001111;
  /*# T80_MCode.vhd:1425:99 */
  assign n4433 = n4430 | n4432;
  /*# T80_MCode.vhd:1426:33 */
  assign n4435 = ir == 8'b01010000;
  /*# T80_MCode.vhd:1426:33 */
  assign n4436 = n4433 | n4435;
  /*# T80_MCode.vhd:1426:44 */
  assign n4438 = ir == 8'b01010001;
  /*# T80_MCode.vhd:1426:44 */
  assign n4439 = n4436 | n4438;
  /*# T80_MCode.vhd:1426:55 */
  assign n4441 = ir == 8'b01010010;
  /*# T80_MCode.vhd:1426:55 */
  assign n4442 = n4439 | n4441;
  /*# T80_MCode.vhd:1426:66 */
  assign n4444 = ir == 8'b01010011;
  /*# T80_MCode.vhd:1426:66 */
  assign n4445 = n4442 | n4444;
  /*# T80_MCode.vhd:1426:77 */
  assign n4447 = ir == 8'b01010100;
  /*# T80_MCode.vhd:1426:77 */
  assign n4448 = n4445 | n4447;
  /*# T80_MCode.vhd:1426:88 */
  assign n4450 = ir == 8'b01010101;
  /*# T80_MCode.vhd:1426:88 */
  assign n4451 = n4448 | n4450;
  /*# T80_MCode.vhd:1426:99 */
  assign n4453 = ir == 8'b01010111;
  /*# T80_MCode.vhd:1426:99 */
  assign n4454 = n4451 | n4453;
  /*# T80_MCode.vhd:1427:33 */
  assign n4456 = ir == 8'b01011000;
  /*# T80_MCode.vhd:1427:33 */
  assign n4457 = n4454 | n4456;
  /*# T80_MCode.vhd:1427:44 */
  assign n4459 = ir == 8'b01011001;
  /*# T80_MCode.vhd:1427:44 */
  assign n4460 = n4457 | n4459;
  /*# T80_MCode.vhd:1427:55 */
  assign n4462 = ir == 8'b01011010;
  /*# T80_MCode.vhd:1427:55 */
  assign n4463 = n4460 | n4462;
  /*# T80_MCode.vhd:1427:66 */
  assign n4465 = ir == 8'b01011011;
  /*# T80_MCode.vhd:1427:66 */
  assign n4466 = n4463 | n4465;
  /*# T80_MCode.vhd:1427:77 */
  assign n4468 = ir == 8'b01011100;
  /*# T80_MCode.vhd:1427:77 */
  assign n4469 = n4466 | n4468;
  /*# T80_MCode.vhd:1427:88 */
  assign n4471 = ir == 8'b01011101;
  /*# T80_MCode.vhd:1427:88 */
  assign n4472 = n4469 | n4471;
  /*# T80_MCode.vhd:1427:99 */
  assign n4474 = ir == 8'b01011111;
  /*# T80_MCode.vhd:1427:99 */
  assign n4475 = n4472 | n4474;
  /*# T80_MCode.vhd:1428:33 */
  assign n4477 = ir == 8'b01100000;
  /*# T80_MCode.vhd:1428:33 */
  assign n4478 = n4475 | n4477;
  /*# T80_MCode.vhd:1428:44 */
  assign n4480 = ir == 8'b01100001;
  /*# T80_MCode.vhd:1428:44 */
  assign n4481 = n4478 | n4480;
  /*# T80_MCode.vhd:1428:55 */
  assign n4483 = ir == 8'b01100010;
  /*# T80_MCode.vhd:1428:55 */
  assign n4484 = n4481 | n4483;
  /*# T80_MCode.vhd:1428:66 */
  assign n4486 = ir == 8'b01100011;
  /*# T80_MCode.vhd:1428:66 */
  assign n4487 = n4484 | n4486;
  /*# T80_MCode.vhd:1428:77 */
  assign n4489 = ir == 8'b01100100;
  /*# T80_MCode.vhd:1428:77 */
  assign n4490 = n4487 | n4489;
  /*# T80_MCode.vhd:1428:88 */
  assign n4492 = ir == 8'b01100101;
  /*# T80_MCode.vhd:1428:88 */
  assign n4493 = n4490 | n4492;
  /*# T80_MCode.vhd:1428:99 */
  assign n4495 = ir == 8'b01100111;
  /*# T80_MCode.vhd:1428:99 */
  assign n4496 = n4493 | n4495;
  /*# T80_MCode.vhd:1429:33 */
  assign n4498 = ir == 8'b01101000;
  /*# T80_MCode.vhd:1429:33 */
  assign n4499 = n4496 | n4498;
  /*# T80_MCode.vhd:1429:44 */
  assign n4501 = ir == 8'b01101001;
  /*# T80_MCode.vhd:1429:44 */
  assign n4502 = n4499 | n4501;
  /*# T80_MCode.vhd:1429:55 */
  assign n4504 = ir == 8'b01101010;
  /*# T80_MCode.vhd:1429:55 */
  assign n4505 = n4502 | n4504;
  /*# T80_MCode.vhd:1429:66 */
  assign n4507 = ir == 8'b01101011;
  /*# T80_MCode.vhd:1429:66 */
  assign n4508 = n4505 | n4507;
  /*# T80_MCode.vhd:1429:77 */
  assign n4510 = ir == 8'b01101100;
  /*# T80_MCode.vhd:1429:77 */
  assign n4511 = n4508 | n4510;
  /*# T80_MCode.vhd:1429:88 */
  assign n4513 = ir == 8'b01101101;
  /*# T80_MCode.vhd:1429:88 */
  assign n4514 = n4511 | n4513;
  /*# T80_MCode.vhd:1429:99 */
  assign n4516 = ir == 8'b01101111;
  /*# T80_MCode.vhd:1429:99 */
  assign n4517 = n4514 | n4516;
  /*# T80_MCode.vhd:1430:33 */
  assign n4519 = ir == 8'b01110000;
  /*# T80_MCode.vhd:1430:33 */
  assign n4520 = n4517 | n4519;
  /*# T80_MCode.vhd:1430:44 */
  assign n4522 = ir == 8'b01110001;
  /*# T80_MCode.vhd:1430:44 */
  assign n4523 = n4520 | n4522;
  /*# T80_MCode.vhd:1430:55 */
  assign n4525 = ir == 8'b01110010;
  /*# T80_MCode.vhd:1430:55 */
  assign n4526 = n4523 | n4525;
  /*# T80_MCode.vhd:1430:66 */
  assign n4528 = ir == 8'b01110011;
  /*# T80_MCode.vhd:1430:66 */
  assign n4529 = n4526 | n4528;
  /*# T80_MCode.vhd:1430:77 */
  assign n4531 = ir == 8'b01110100;
  /*# T80_MCode.vhd:1430:77 */
  assign n4532 = n4529 | n4531;
  /*# T80_MCode.vhd:1430:88 */
  assign n4534 = ir == 8'b01110101;
  /*# T80_MCode.vhd:1430:88 */
  assign n4535 = n4532 | n4534;
  /*# T80_MCode.vhd:1430:99 */
  assign n4537 = ir == 8'b01110111;
  /*# T80_MCode.vhd:1430:99 */
  assign n4538 = n4535 | n4537;
  /*# T80_MCode.vhd:1431:33 */
  assign n4540 = ir == 8'b01111000;
  /*# T80_MCode.vhd:1431:33 */
  assign n4541 = n4538 | n4540;
  /*# T80_MCode.vhd:1431:44 */
  assign n4543 = ir == 8'b01111001;
  /*# T80_MCode.vhd:1431:44 */
  assign n4544 = n4541 | n4543;
  /*# T80_MCode.vhd:1431:55 */
  assign n4546 = ir == 8'b01111010;
  /*# T80_MCode.vhd:1431:55 */
  assign n4547 = n4544 | n4546;
  /*# T80_MCode.vhd:1431:66 */
  assign n4549 = ir == 8'b01111011;
  /*# T80_MCode.vhd:1431:66 */
  assign n4550 = n4547 | n4549;
  /*# T80_MCode.vhd:1431:77 */
  assign n4552 = ir == 8'b01111100;
  /*# T80_MCode.vhd:1431:77 */
  assign n4553 = n4550 | n4552;
  /*# T80_MCode.vhd:1431:88 */
  assign n4555 = ir == 8'b01111101;
  /*# T80_MCode.vhd:1431:88 */
  assign n4556 = n4553 | n4555;
  /*# T80_MCode.vhd:1431:99 */
  assign n4558 = ir == 8'b01111111;
  /*# T80_MCode.vhd:1431:99 */
  assign n4559 = n4556 | n4558;
  /*# T80_MCode.vhd:1455:38 */
  assign n4560 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1456:33 */
  assign n4562 = n4560 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1456:40 */
  assign n4564 = n4560 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1456:40 */
  assign n4565 = n4562 | n4564;
  /*# T80_MCode.vhd:1458:33 */
  assign n4567 = n4560 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1455:33 */
  assign n4568 = {n4567, n4565};
  /*# T80_MCode.vhd:1455:33 */
  always @*
    case (n4568)
      2'b10: n4570 = 3'b100;
      2'b01: n4570 = n1889;
      default: n4570 = n1889;
    endcase
  /*# T80_MCode.vhd:1455:33 */
  always @*
    case (n4568)
      2'b10: n4572 = 4'b1001;
      2'b01: n4572 = n1892;
      default: n4572 = n1892;
    endcase
  /*# T80_MCode.vhd:1455:33 */
  always @*
    case (n4568)
      2'b10: n4575 = 3'b111;
      2'b01: n4575 = 3'b010;
      default: n4575 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1452:25 */
  assign n4577 = ir == 8'b01000110;
  /*# T80_MCode.vhd:1452:40 */
  assign n4579 = ir == 8'b01001110;
  /*# T80_MCode.vhd:1452:40 */
  assign n4580 = n4577 | n4579;
  /*# T80_MCode.vhd:1452:51 */
  assign n4582 = ir == 8'b01010110;
  /*# T80_MCode.vhd:1452:51 */
  assign n4583 = n4580 | n4582;
  /*# T80_MCode.vhd:1452:62 */
  assign n4585 = ir == 8'b01011110;
  /*# T80_MCode.vhd:1452:62 */
  assign n4586 = n4583 | n4585;
  /*# T80_MCode.vhd:1452:73 */
  assign n4588 = ir == 8'b01100110;
  /*# T80_MCode.vhd:1452:73 */
  assign n4589 = n4586 | n4588;
  /*# T80_MCode.vhd:1452:84 */
  assign n4591 = ir == 8'b01101110;
  /*# T80_MCode.vhd:1452:84 */
  assign n4592 = n4589 | n4591;
  /*# T80_MCode.vhd:1452:95 */
  assign n4594 = ir == 8'b01110110;
  /*# T80_MCode.vhd:1452:95 */
  assign n4595 = n4592 | n4594;
  /*# T80_MCode.vhd:1452:106 */
  assign n4597 = ir == 8'b01111110;
  /*# T80_MCode.vhd:1452:106 */
  assign n4598 = n4595 | n4597;
  /*# T80_MCode.vhd:1472:44 */
  assign n4600 = xy_state == 2'b00;
  /*# T80_MCode.vhd:1473:51 */
  assign n4602 = mcycle == 3'b001;
  /*# T80_MCode.vhd:1473:41 */
  assign n4605 = n4602 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1473:41 */
  assign n4607 = n4602 ? 4'b1010 : n1892;
  /*# T80_MCode.vhd:1473:41 */
  assign n4610 = n4602 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1482:46 */
  assign n4611 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1483:41 */
  assign n4613 = n4611 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1483:48 */
  assign n4615 = n4611 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1483:48 */
  assign n4616 = n4613 | n4615;
  /*# T80_MCode.vhd:1485:41 */
  assign n4618 = n4611 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1491:41 */
  assign n4620 = n4611 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1482:41 */
  assign n4621 = {n4620, n4618, n4616};
  /*# T80_MCode.vhd:1482:41 */
  always @*
    case (n4621)
      3'b100: n4623 = n1889;
      3'b010: n4623 = 3'b100;
      3'b001: n4623 = n1889;
      default: n4623 = n1889;
    endcase
  /*# T80_MCode.vhd:1482:41 */
  always @*
    case (n4621)
      3'b100: n4626 = 1'b0;
      3'b010: n4626 = 1'b1;
      3'b001: n4626 = 1'b0;
      default: n4626 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1482:41 */
  always @*
    case (n4621)
      3'b100: n4628 = n1892;
      3'b010: n4628 = 4'b1010;
      3'b001: n4628 = n1892;
      default: n4628 = n1892;
    endcase
  /*# T80_MCode.vhd:1482:41 */
  always @*
    case (n4621)
      3'b100: n4631 = 1'b0;
      3'b010: n4631 = 1'b1;
      3'b001: n4631 = 1'b0;
      default: n4631 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1482:41 */
  always @*
    case (n4621)
      3'b100: n4635 = 3'b111;
      3'b010: n4635 = 3'b010;
      3'b001: n4635 = 3'b010;
      default: n4635 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1482:41 */
  always @*
    case (n4621)
      3'b100: n4638 = 1'b1;
      3'b010: n4638 = 1'b0;
      3'b001: n4638 = 1'b0;
      default: n4638 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1472:33 */
  assign n4641 = n4600 ? 3'b001 : 3'b011;
  /*# T80_MCode.vhd:1472:33 */
  assign n4642 = n4600 ? n1889 : n4623;
  /*# T80_MCode.vhd:1472:33 */
  assign n4643 = n4600 ? n4605 : n4626;
  /*# T80_MCode.vhd:1472:33 */
  assign n4644 = n4600 ? n4607 : n4628;
  /*# T80_MCode.vhd:1472:33 */
  assign n4645 = n4600 ? n4610 : n4631;
  /*# T80_MCode.vhd:1472:33 */
  assign n4647 = n4600 ? 3'b111 : n4635;
  /*# T80_MCode.vhd:1472:33 */
  assign n4649 = n4600 ? 1'b0 : n4638;
  /*# T80_MCode.vhd:1472:33 */
  assign n4652 = n4600 ? 1'b0 : 1'b1;
  /*# T80_MCode.vhd:1463:25 */
  assign n4654 = ir == 8'b11000000;
  /*# T80_MCode.vhd:1463:40 */
  assign n4656 = ir == 8'b11000001;
  /*# T80_MCode.vhd:1463:40 */
  assign n4657 = n4654 | n4656;
  /*# T80_MCode.vhd:1463:51 */
  assign n4659 = ir == 8'b11000010;
  /*# T80_MCode.vhd:1463:51 */
  assign n4660 = n4657 | n4659;
  /*# T80_MCode.vhd:1463:62 */
  assign n4662 = ir == 8'b11000011;
  /*# T80_MCode.vhd:1463:62 */
  assign n4663 = n4660 | n4662;
  /*# T80_MCode.vhd:1463:73 */
  assign n4665 = ir == 8'b11000100;
  /*# T80_MCode.vhd:1463:73 */
  assign n4666 = n4663 | n4665;
  /*# T80_MCode.vhd:1463:84 */
  assign n4668 = ir == 8'b11000101;
  /*# T80_MCode.vhd:1463:84 */
  assign n4669 = n4666 | n4668;
  /*# T80_MCode.vhd:1463:95 */
  assign n4671 = ir == 8'b11000111;
  /*# T80_MCode.vhd:1463:95 */
  assign n4672 = n4669 | n4671;
  /*# T80_MCode.vhd:1464:33 */
  assign n4674 = ir == 8'b11001000;
  /*# T80_MCode.vhd:1464:33 */
  assign n4675 = n4672 | n4674;
  /*# T80_MCode.vhd:1464:44 */
  assign n4677 = ir == 8'b11001001;
  /*# T80_MCode.vhd:1464:44 */
  assign n4678 = n4675 | n4677;
  /*# T80_MCode.vhd:1464:55 */
  assign n4680 = ir == 8'b11001010;
  /*# T80_MCode.vhd:1464:55 */
  assign n4681 = n4678 | n4680;
  /*# T80_MCode.vhd:1464:66 */
  assign n4683 = ir == 8'b11001011;
  /*# T80_MCode.vhd:1464:66 */
  assign n4684 = n4681 | n4683;
  /*# T80_MCode.vhd:1464:77 */
  assign n4686 = ir == 8'b11001100;
  /*# T80_MCode.vhd:1464:77 */
  assign n4687 = n4684 | n4686;
  /*# T80_MCode.vhd:1464:88 */
  assign n4689 = ir == 8'b11001101;
  /*# T80_MCode.vhd:1464:88 */
  assign n4690 = n4687 | n4689;
  /*# T80_MCode.vhd:1464:99 */
  assign n4692 = ir == 8'b11001111;
  /*# T80_MCode.vhd:1464:99 */
  assign n4693 = n4690 | n4692;
  /*# T80_MCode.vhd:1465:33 */
  assign n4695 = ir == 8'b11010000;
  /*# T80_MCode.vhd:1465:33 */
  assign n4696 = n4693 | n4695;
  /*# T80_MCode.vhd:1465:44 */
  assign n4698 = ir == 8'b11010001;
  /*# T80_MCode.vhd:1465:44 */
  assign n4699 = n4696 | n4698;
  /*# T80_MCode.vhd:1465:55 */
  assign n4701 = ir == 8'b11010010;
  /*# T80_MCode.vhd:1465:55 */
  assign n4702 = n4699 | n4701;
  /*# T80_MCode.vhd:1465:66 */
  assign n4704 = ir == 8'b11010011;
  /*# T80_MCode.vhd:1465:66 */
  assign n4705 = n4702 | n4704;
  /*# T80_MCode.vhd:1465:77 */
  assign n4707 = ir == 8'b11010100;
  /*# T80_MCode.vhd:1465:77 */
  assign n4708 = n4705 | n4707;
  /*# T80_MCode.vhd:1465:88 */
  assign n4710 = ir == 8'b11010101;
  /*# T80_MCode.vhd:1465:88 */
  assign n4711 = n4708 | n4710;
  /*# T80_MCode.vhd:1465:99 */
  assign n4713 = ir == 8'b11010111;
  /*# T80_MCode.vhd:1465:99 */
  assign n4714 = n4711 | n4713;
  /*# T80_MCode.vhd:1466:33 */
  assign n4716 = ir == 8'b11011000;
  /*# T80_MCode.vhd:1466:33 */
  assign n4717 = n4714 | n4716;
  /*# T80_MCode.vhd:1466:44 */
  assign n4719 = ir == 8'b11011001;
  /*# T80_MCode.vhd:1466:44 */
  assign n4720 = n4717 | n4719;
  /*# T80_MCode.vhd:1466:55 */
  assign n4722 = ir == 8'b11011010;
  /*# T80_MCode.vhd:1466:55 */
  assign n4723 = n4720 | n4722;
  /*# T80_MCode.vhd:1466:66 */
  assign n4725 = ir == 8'b11011011;
  /*# T80_MCode.vhd:1466:66 */
  assign n4726 = n4723 | n4725;
  /*# T80_MCode.vhd:1466:77 */
  assign n4728 = ir == 8'b11011100;
  /*# T80_MCode.vhd:1466:77 */
  assign n4729 = n4726 | n4728;
  /*# T80_MCode.vhd:1466:88 */
  assign n4731 = ir == 8'b11011101;
  /*# T80_MCode.vhd:1466:88 */
  assign n4732 = n4729 | n4731;
  /*# T80_MCode.vhd:1466:99 */
  assign n4734 = ir == 8'b11011111;
  /*# T80_MCode.vhd:1466:99 */
  assign n4735 = n4732 | n4734;
  /*# T80_MCode.vhd:1467:33 */
  assign n4737 = ir == 8'b11100000;
  /*# T80_MCode.vhd:1467:33 */
  assign n4738 = n4735 | n4737;
  /*# T80_MCode.vhd:1467:44 */
  assign n4740 = ir == 8'b11100001;
  /*# T80_MCode.vhd:1467:44 */
  assign n4741 = n4738 | n4740;
  /*# T80_MCode.vhd:1467:55 */
  assign n4743 = ir == 8'b11100010;
  /*# T80_MCode.vhd:1467:55 */
  assign n4744 = n4741 | n4743;
  /*# T80_MCode.vhd:1467:66 */
  assign n4746 = ir == 8'b11100011;
  /*# T80_MCode.vhd:1467:66 */
  assign n4747 = n4744 | n4746;
  /*# T80_MCode.vhd:1467:77 */
  assign n4749 = ir == 8'b11100100;
  /*# T80_MCode.vhd:1467:77 */
  assign n4750 = n4747 | n4749;
  /*# T80_MCode.vhd:1467:88 */
  assign n4752 = ir == 8'b11100101;
  /*# T80_MCode.vhd:1467:88 */
  assign n4753 = n4750 | n4752;
  /*# T80_MCode.vhd:1467:99 */
  assign n4755 = ir == 8'b11100111;
  /*# T80_MCode.vhd:1467:99 */
  assign n4756 = n4753 | n4755;
  /*# T80_MCode.vhd:1468:33 */
  assign n4758 = ir == 8'b11101000;
  /*# T80_MCode.vhd:1468:33 */
  assign n4759 = n4756 | n4758;
  /*# T80_MCode.vhd:1468:44 */
  assign n4761 = ir == 8'b11101001;
  /*# T80_MCode.vhd:1468:44 */
  assign n4762 = n4759 | n4761;
  /*# T80_MCode.vhd:1468:55 */
  assign n4764 = ir == 8'b11101010;
  /*# T80_MCode.vhd:1468:55 */
  assign n4765 = n4762 | n4764;
  /*# T80_MCode.vhd:1468:66 */
  assign n4767 = ir == 8'b11101011;
  /*# T80_MCode.vhd:1468:66 */
  assign n4768 = n4765 | n4767;
  /*# T80_MCode.vhd:1468:77 */
  assign n4770 = ir == 8'b11101100;
  /*# T80_MCode.vhd:1468:77 */
  assign n4771 = n4768 | n4770;
  /*# T80_MCode.vhd:1468:88 */
  assign n4773 = ir == 8'b11101101;
  /*# T80_MCode.vhd:1468:88 */
  assign n4774 = n4771 | n4773;
  /*# T80_MCode.vhd:1468:99 */
  assign n4776 = ir == 8'b11101111;
  /*# T80_MCode.vhd:1468:99 */
  assign n4777 = n4774 | n4776;
  /*# T80_MCode.vhd:1469:33 */
  assign n4779 = ir == 8'b11110000;
  /*# T80_MCode.vhd:1469:33 */
  assign n4780 = n4777 | n4779;
  /*# T80_MCode.vhd:1469:44 */
  assign n4782 = ir == 8'b11110001;
  /*# T80_MCode.vhd:1469:44 */
  assign n4783 = n4780 | n4782;
  /*# T80_MCode.vhd:1469:55 */
  assign n4785 = ir == 8'b11110010;
  /*# T80_MCode.vhd:1469:55 */
  assign n4786 = n4783 | n4785;
  /*# T80_MCode.vhd:1469:66 */
  assign n4788 = ir == 8'b11110011;
  /*# T80_MCode.vhd:1469:66 */
  assign n4789 = n4786 | n4788;
  /*# T80_MCode.vhd:1469:77 */
  assign n4791 = ir == 8'b11110100;
  /*# T80_MCode.vhd:1469:77 */
  assign n4792 = n4789 | n4791;
  /*# T80_MCode.vhd:1469:88 */
  assign n4794 = ir == 8'b11110101;
  /*# T80_MCode.vhd:1469:88 */
  assign n4795 = n4792 | n4794;
  /*# T80_MCode.vhd:1469:99 */
  assign n4797 = ir == 8'b11110111;
  /*# T80_MCode.vhd:1469:99 */
  assign n4798 = n4795 | n4797;
  /*# T80_MCode.vhd:1470:33 */
  assign n4800 = ir == 8'b11111000;
  /*# T80_MCode.vhd:1470:33 */
  assign n4801 = n4798 | n4800;
  /*# T80_MCode.vhd:1470:44 */
  assign n4803 = ir == 8'b11111001;
  /*# T80_MCode.vhd:1470:44 */
  assign n4804 = n4801 | n4803;
  /*# T80_MCode.vhd:1470:55 */
  assign n4806 = ir == 8'b11111010;
  /*# T80_MCode.vhd:1470:55 */
  assign n4807 = n4804 | n4806;
  /*# T80_MCode.vhd:1470:66 */
  assign n4809 = ir == 8'b11111011;
  /*# T80_MCode.vhd:1470:66 */
  assign n4810 = n4807 | n4809;
  /*# T80_MCode.vhd:1470:77 */
  assign n4812 = ir == 8'b11111100;
  /*# T80_MCode.vhd:1470:77 */
  assign n4813 = n4810 | n4812;
  /*# T80_MCode.vhd:1470:88 */
  assign n4815 = ir == 8'b11111101;
  /*# T80_MCode.vhd:1470:88 */
  assign n4816 = n4813 | n4815;
  /*# T80_MCode.vhd:1470:99 */
  assign n4818 = ir == 8'b11111111;
  /*# T80_MCode.vhd:1470:99 */
  assign n4819 = n4816 | n4818;
  /*# T80_MCode.vhd:1500:38 */
  assign n4820 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1501:33 */
  assign n4822 = n4820 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1501:40 */
  assign n4824 = n4820 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1501:40 */
  assign n4825 = n4822 | n4824;
  /*# T80_MCode.vhd:1503:33 */
  assign n4827 = n4820 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1509:33 */
  assign n4829 = n4820 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1500:33 */
  assign n4830 = {n4829, n4827, n4825};
  /*# T80_MCode.vhd:1500:33 */
  always @*
    case (n4830)
      3'b100: n4832 = n1889;
      3'b010: n4832 = 3'b100;
      3'b001: n4832 = n1889;
      default: n4832 = n1889;
    endcase
  /*# T80_MCode.vhd:1500:33 */
  always @*
    case (n4830)
      3'b100: n4835 = 1'b0;
      3'b010: n4835 = 1'b1;
      3'b001: n4835 = 1'b0;
      default: n4835 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1500:33 */
  always @*
    case (n4830)
      3'b100: n4837 = n1892;
      3'b010: n4837 = 4'b1010;
      3'b001: n4837 = n1892;
      default: n4837 = n1892;
    endcase
  /*# T80_MCode.vhd:1500:33 */
  always @*
    case (n4830)
      3'b100: n4840 = 1'b0;
      3'b010: n4840 = 1'b1;
      3'b001: n4840 = 1'b0;
      default: n4840 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1500:33 */
  always @*
    case (n4830)
      3'b100: n4844 = 3'b111;
      3'b010: n4844 = 3'b010;
      3'b001: n4844 = 3'b010;
      default: n4844 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1500:33 */
  always @*
    case (n4830)
      3'b100: n4847 = 1'b1;
      3'b010: n4847 = 1'b0;
      3'b001: n4847 = 1'b0;
      default: n4847 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1497:25 */
  assign n4849 = ir == 8'b11000110;
  /*# T80_MCode.vhd:1497:40 */
  assign n4851 = ir == 8'b11001110;
  /*# T80_MCode.vhd:1497:40 */
  assign n4852 = n4849 | n4851;
  /*# T80_MCode.vhd:1497:51 */
  assign n4854 = ir == 8'b11010110;
  /*# T80_MCode.vhd:1497:51 */
  assign n4855 = n4852 | n4854;
  /*# T80_MCode.vhd:1497:62 */
  assign n4857 = ir == 8'b11011110;
  /*# T80_MCode.vhd:1497:62 */
  assign n4858 = n4855 | n4857;
  /*# T80_MCode.vhd:1497:73 */
  assign n4860 = ir == 8'b11100110;
  /*# T80_MCode.vhd:1497:73 */
  assign n4861 = n4858 | n4860;
  /*# T80_MCode.vhd:1497:84 */
  assign n4863 = ir == 8'b11101110;
  /*# T80_MCode.vhd:1497:84 */
  assign n4864 = n4861 | n4863;
  /*# T80_MCode.vhd:1497:95 */
  assign n4866 = ir == 8'b11110110;
  /*# T80_MCode.vhd:1497:95 */
  assign n4867 = n4864 | n4866;
  /*# T80_MCode.vhd:1497:106 */
  assign n4869 = ir == 8'b11111110;
  /*# T80_MCode.vhd:1497:106 */
  assign n4870 = n4867 | n4869;
  /*# T80_MCode.vhd:1522:44 */
  assign n4872 = xy_state == 2'b00;
  /*# T80_MCode.vhd:1523:51 */
  assign n4874 = mcycle == 3'b001;
  /*# T80_MCode.vhd:1523:41 */
  assign n4877 = n4874 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1523:41 */
  assign n4879 = n4874 ? 4'b1011 : n1892;
  /*# T80_MCode.vhd:1523:41 */
  assign n4882 = n4874 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1532:46 */
  assign n4883 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1533:41 */
  assign n4885 = n4883 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1533:48 */
  assign n4887 = n4883 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1533:48 */
  assign n4888 = n4885 | n4887;
  /*# T80_MCode.vhd:1535:41 */
  assign n4890 = n4883 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1541:41 */
  assign n4892 = n4883 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1532:41 */
  assign n4893 = {n4892, n4890, n4888};
  /*# T80_MCode.vhd:1532:41 */
  always @*
    case (n4893)
      3'b100: n4895 = n1889;
      3'b010: n4895 = 3'b100;
      3'b001: n4895 = n1889;
      default: n4895 = n1889;
    endcase
  /*# T80_MCode.vhd:1532:41 */
  always @*
    case (n4893)
      3'b100: n4898 = 1'b0;
      3'b010: n4898 = 1'b1;
      3'b001: n4898 = 1'b0;
      default: n4898 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1532:41 */
  always @*
    case (n4893)
      3'b100: n4900 = n1892;
      3'b010: n4900 = 4'b1011;
      3'b001: n4900 = n1892;
      default: n4900 = n1892;
    endcase
  /*# T80_MCode.vhd:1532:41 */
  always @*
    case (n4893)
      3'b100: n4903 = 1'b0;
      3'b010: n4903 = 1'b1;
      3'b001: n4903 = 1'b0;
      default: n4903 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1532:41 */
  always @*
    case (n4893)
      3'b100: n4907 = 3'b111;
      3'b010: n4907 = 3'b010;
      3'b001: n4907 = 3'b010;
      default: n4907 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1532:41 */
  always @*
    case (n4893)
      3'b100: n4910 = 1'b1;
      3'b010: n4910 = 1'b0;
      3'b001: n4910 = 1'b0;
      default: n4910 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1522:33 */
  assign n4913 = n4872 ? 3'b001 : 3'b011;
  /*# T80_MCode.vhd:1522:33 */
  assign n4914 = n4872 ? n1889 : n4895;
  /*# T80_MCode.vhd:1522:33 */
  assign n4915 = n4872 ? n4877 : n4898;
  /*# T80_MCode.vhd:1522:33 */
  assign n4916 = n4872 ? n4879 : n4900;
  /*# T80_MCode.vhd:1522:33 */
  assign n4917 = n4872 ? n4882 : n4903;
  /*# T80_MCode.vhd:1522:33 */
  assign n4919 = n4872 ? 3'b111 : n4907;
  /*# T80_MCode.vhd:1522:33 */
  assign n4921 = n4872 ? 1'b0 : n4910;
  /*# T80_MCode.vhd:1522:33 */
  assign n4924 = n4872 ? 1'b0 : 1'b1;
  /*# T80_MCode.vhd:1513:25 */
  assign n4926 = ir == 8'b10000000;
  /*# T80_MCode.vhd:1513:40 */
  assign n4928 = ir == 8'b10000001;
  /*# T80_MCode.vhd:1513:40 */
  assign n4929 = n4926 | n4928;
  /*# T80_MCode.vhd:1513:51 */
  assign n4931 = ir == 8'b10000010;
  /*# T80_MCode.vhd:1513:51 */
  assign n4932 = n4929 | n4931;
  /*# T80_MCode.vhd:1513:62 */
  assign n4934 = ir == 8'b10000011;
  /*# T80_MCode.vhd:1513:62 */
  assign n4935 = n4932 | n4934;
  /*# T80_MCode.vhd:1513:73 */
  assign n4937 = ir == 8'b10000100;
  /*# T80_MCode.vhd:1513:73 */
  assign n4938 = n4935 | n4937;
  /*# T80_MCode.vhd:1513:84 */
  assign n4940 = ir == 8'b10000101;
  /*# T80_MCode.vhd:1513:84 */
  assign n4941 = n4938 | n4940;
  /*# T80_MCode.vhd:1513:95 */
  assign n4943 = ir == 8'b10000111;
  /*# T80_MCode.vhd:1513:95 */
  assign n4944 = n4941 | n4943;
  /*# T80_MCode.vhd:1514:33 */
  assign n4946 = ir == 8'b10001000;
  /*# T80_MCode.vhd:1514:33 */
  assign n4947 = n4944 | n4946;
  /*# T80_MCode.vhd:1514:44 */
  assign n4949 = ir == 8'b10001001;
  /*# T80_MCode.vhd:1514:44 */
  assign n4950 = n4947 | n4949;
  /*# T80_MCode.vhd:1514:55 */
  assign n4952 = ir == 8'b10001010;
  /*# T80_MCode.vhd:1514:55 */
  assign n4953 = n4950 | n4952;
  /*# T80_MCode.vhd:1514:66 */
  assign n4955 = ir == 8'b10001011;
  /*# T80_MCode.vhd:1514:66 */
  assign n4956 = n4953 | n4955;
  /*# T80_MCode.vhd:1514:77 */
  assign n4958 = ir == 8'b10001100;
  /*# T80_MCode.vhd:1514:77 */
  assign n4959 = n4956 | n4958;
  /*# T80_MCode.vhd:1514:88 */
  assign n4961 = ir == 8'b10001101;
  /*# T80_MCode.vhd:1514:88 */
  assign n4962 = n4959 | n4961;
  /*# T80_MCode.vhd:1514:99 */
  assign n4964 = ir == 8'b10001111;
  /*# T80_MCode.vhd:1514:99 */
  assign n4965 = n4962 | n4964;
  /*# T80_MCode.vhd:1515:33 */
  assign n4967 = ir == 8'b10010000;
  /*# T80_MCode.vhd:1515:33 */
  assign n4968 = n4965 | n4967;
  /*# T80_MCode.vhd:1515:44 */
  assign n4970 = ir == 8'b10010001;
  /*# T80_MCode.vhd:1515:44 */
  assign n4971 = n4968 | n4970;
  /*# T80_MCode.vhd:1515:55 */
  assign n4973 = ir == 8'b10010010;
  /*# T80_MCode.vhd:1515:55 */
  assign n4974 = n4971 | n4973;
  /*# T80_MCode.vhd:1515:66 */
  assign n4976 = ir == 8'b10010011;
  /*# T80_MCode.vhd:1515:66 */
  assign n4977 = n4974 | n4976;
  /*# T80_MCode.vhd:1515:77 */
  assign n4979 = ir == 8'b10010100;
  /*# T80_MCode.vhd:1515:77 */
  assign n4980 = n4977 | n4979;
  /*# T80_MCode.vhd:1515:88 */
  assign n4982 = ir == 8'b10010101;
  /*# T80_MCode.vhd:1515:88 */
  assign n4983 = n4980 | n4982;
  /*# T80_MCode.vhd:1515:99 */
  assign n4985 = ir == 8'b10010111;
  /*# T80_MCode.vhd:1515:99 */
  assign n4986 = n4983 | n4985;
  /*# T80_MCode.vhd:1516:33 */
  assign n4988 = ir == 8'b10011000;
  /*# T80_MCode.vhd:1516:33 */
  assign n4989 = n4986 | n4988;
  /*# T80_MCode.vhd:1516:44 */
  assign n4991 = ir == 8'b10011001;
  /*# T80_MCode.vhd:1516:44 */
  assign n4992 = n4989 | n4991;
  /*# T80_MCode.vhd:1516:55 */
  assign n4994 = ir == 8'b10011010;
  /*# T80_MCode.vhd:1516:55 */
  assign n4995 = n4992 | n4994;
  /*# T80_MCode.vhd:1516:66 */
  assign n4997 = ir == 8'b10011011;
  /*# T80_MCode.vhd:1516:66 */
  assign n4998 = n4995 | n4997;
  /*# T80_MCode.vhd:1516:77 */
  assign n5000 = ir == 8'b10011100;
  /*# T80_MCode.vhd:1516:77 */
  assign n5001 = n4998 | n5000;
  /*# T80_MCode.vhd:1516:88 */
  assign n5003 = ir == 8'b10011101;
  /*# T80_MCode.vhd:1516:88 */
  assign n5004 = n5001 | n5003;
  /*# T80_MCode.vhd:1516:99 */
  assign n5006 = ir == 8'b10011111;
  /*# T80_MCode.vhd:1516:99 */
  assign n5007 = n5004 | n5006;
  /*# T80_MCode.vhd:1517:33 */
  assign n5009 = ir == 8'b10100000;
  /*# T80_MCode.vhd:1517:33 */
  assign n5010 = n5007 | n5009;
  /*# T80_MCode.vhd:1517:44 */
  assign n5012 = ir == 8'b10100001;
  /*# T80_MCode.vhd:1517:44 */
  assign n5013 = n5010 | n5012;
  /*# T80_MCode.vhd:1517:55 */
  assign n5015 = ir == 8'b10100010;
  /*# T80_MCode.vhd:1517:55 */
  assign n5016 = n5013 | n5015;
  /*# T80_MCode.vhd:1517:66 */
  assign n5018 = ir == 8'b10100011;
  /*# T80_MCode.vhd:1517:66 */
  assign n5019 = n5016 | n5018;
  /*# T80_MCode.vhd:1517:77 */
  assign n5021 = ir == 8'b10100100;
  /*# T80_MCode.vhd:1517:77 */
  assign n5022 = n5019 | n5021;
  /*# T80_MCode.vhd:1517:88 */
  assign n5024 = ir == 8'b10100101;
  /*# T80_MCode.vhd:1517:88 */
  assign n5025 = n5022 | n5024;
  /*# T80_MCode.vhd:1517:99 */
  assign n5027 = ir == 8'b10100111;
  /*# T80_MCode.vhd:1517:99 */
  assign n5028 = n5025 | n5027;
  /*# T80_MCode.vhd:1518:33 */
  assign n5030 = ir == 8'b10101000;
  /*# T80_MCode.vhd:1518:33 */
  assign n5031 = n5028 | n5030;
  /*# T80_MCode.vhd:1518:44 */
  assign n5033 = ir == 8'b10101001;
  /*# T80_MCode.vhd:1518:44 */
  assign n5034 = n5031 | n5033;
  /*# T80_MCode.vhd:1518:55 */
  assign n5036 = ir == 8'b10101010;
  /*# T80_MCode.vhd:1518:55 */
  assign n5037 = n5034 | n5036;
  /*# T80_MCode.vhd:1518:66 */
  assign n5039 = ir == 8'b10101011;
  /*# T80_MCode.vhd:1518:66 */
  assign n5040 = n5037 | n5039;
  /*# T80_MCode.vhd:1518:77 */
  assign n5042 = ir == 8'b10101100;
  /*# T80_MCode.vhd:1518:77 */
  assign n5043 = n5040 | n5042;
  /*# T80_MCode.vhd:1518:88 */
  assign n5045 = ir == 8'b10101101;
  /*# T80_MCode.vhd:1518:88 */
  assign n5046 = n5043 | n5045;
  /*# T80_MCode.vhd:1518:99 */
  assign n5048 = ir == 8'b10101111;
  /*# T80_MCode.vhd:1518:99 */
  assign n5049 = n5046 | n5048;
  /*# T80_MCode.vhd:1519:33 */
  assign n5051 = ir == 8'b10110000;
  /*# T80_MCode.vhd:1519:33 */
  assign n5052 = n5049 | n5051;
  /*# T80_MCode.vhd:1519:44 */
  assign n5054 = ir == 8'b10110001;
  /*# T80_MCode.vhd:1519:44 */
  assign n5055 = n5052 | n5054;
  /*# T80_MCode.vhd:1519:55 */
  assign n5057 = ir == 8'b10110010;
  /*# T80_MCode.vhd:1519:55 */
  assign n5058 = n5055 | n5057;
  /*# T80_MCode.vhd:1519:66 */
  assign n5060 = ir == 8'b10110011;
  /*# T80_MCode.vhd:1519:66 */
  assign n5061 = n5058 | n5060;
  /*# T80_MCode.vhd:1519:77 */
  assign n5063 = ir == 8'b10110100;
  /*# T80_MCode.vhd:1519:77 */
  assign n5064 = n5061 | n5063;
  /*# T80_MCode.vhd:1519:88 */
  assign n5066 = ir == 8'b10110101;
  /*# T80_MCode.vhd:1519:88 */
  assign n5067 = n5064 | n5066;
  /*# T80_MCode.vhd:1519:99 */
  assign n5069 = ir == 8'b10110111;
  /*# T80_MCode.vhd:1519:99 */
  assign n5070 = n5067 | n5069;
  /*# T80_MCode.vhd:1520:33 */
  assign n5072 = ir == 8'b10111000;
  /*# T80_MCode.vhd:1520:33 */
  assign n5073 = n5070 | n5072;
  /*# T80_MCode.vhd:1520:44 */
  assign n5075 = ir == 8'b10111001;
  /*# T80_MCode.vhd:1520:44 */
  assign n5076 = n5073 | n5075;
  /*# T80_MCode.vhd:1520:55 */
  assign n5078 = ir == 8'b10111010;
  /*# T80_MCode.vhd:1520:55 */
  assign n5079 = n5076 | n5078;
  /*# T80_MCode.vhd:1520:66 */
  assign n5081 = ir == 8'b10111011;
  /*# T80_MCode.vhd:1520:66 */
  assign n5082 = n5079 | n5081;
  /*# T80_MCode.vhd:1520:77 */
  assign n5084 = ir == 8'b10111100;
  /*# T80_MCode.vhd:1520:77 */
  assign n5085 = n5082 | n5084;
  /*# T80_MCode.vhd:1520:88 */
  assign n5087 = ir == 8'b10111101;
  /*# T80_MCode.vhd:1520:88 */
  assign n5088 = n5085 | n5087;
  /*# T80_MCode.vhd:1520:99 */
  assign n5090 = ir == 8'b10111111;
  /*# T80_MCode.vhd:1520:99 */
  assign n5091 = n5088 | n5090;
  /*# T80_MCode.vhd:1550:38 */
  assign n5092 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1551:33 */
  assign n5094 = n5092 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1551:40 */
  assign n5096 = n5092 == 31'b0000000000000000000000000000111;
  /*# T80_MCode.vhd:1551:40 */
  assign n5097 = n5094 | n5096;
  /*# T80_MCode.vhd:1553:33 */
  assign n5099 = n5092 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1559:33 */
  assign n5101 = n5092 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1550:33 */
  assign n5102 = {n5101, n5099, n5097};
  /*# T80_MCode.vhd:1550:33 */
  always @*
    case (n5102)
      3'b100: n5104 = n1889;
      3'b010: n5104 = 3'b100;
      3'b001: n5104 = n1889;
      default: n5104 = n1889;
    endcase
  /*# T80_MCode.vhd:1550:33 */
  always @*
    case (n5102)
      3'b100: n5107 = 1'b0;
      3'b010: n5107 = 1'b1;
      3'b001: n5107 = 1'b0;
      default: n5107 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1550:33 */
  always @*
    case (n5102)
      3'b100: n5109 = n1892;
      3'b010: n5109 = 4'b1011;
      3'b001: n5109 = n1892;
      default: n5109 = n1892;
    endcase
  /*# T80_MCode.vhd:1550:33 */
  always @*
    case (n5102)
      3'b100: n5112 = 1'b0;
      3'b010: n5112 = 1'b1;
      3'b001: n5112 = 1'b0;
      default: n5112 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1550:33 */
  always @*
    case (n5102)
      3'b100: n5116 = 3'b111;
      3'b010: n5116 = 3'b010;
      3'b001: n5116 = 3'b010;
      default: n5116 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1550:33 */
  always @*
    case (n5102)
      3'b100: n5119 = 1'b1;
      3'b010: n5119 = 1'b0;
      3'b001: n5119 = 1'b0;
      default: n5119 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1547:25 */
  assign n5121 = ir == 8'b10000110;
  /*# T80_MCode.vhd:1547:40 */
  assign n5123 = ir == 8'b10001110;
  /*# T80_MCode.vhd:1547:40 */
  assign n5124 = n5121 | n5123;
  /*# T80_MCode.vhd:1547:51 */
  assign n5126 = ir == 8'b10010110;
  /*# T80_MCode.vhd:1547:51 */
  assign n5127 = n5124 | n5126;
  /*# T80_MCode.vhd:1547:62 */
  assign n5129 = ir == 8'b10011110;
  /*# T80_MCode.vhd:1547:62 */
  assign n5130 = n5127 | n5129;
  /*# T80_MCode.vhd:1547:73 */
  assign n5132 = ir == 8'b10100110;
  /*# T80_MCode.vhd:1547:73 */
  assign n5133 = n5130 | n5132;
  /*# T80_MCode.vhd:1547:84 */
  assign n5135 = ir == 8'b10101110;
  /*# T80_MCode.vhd:1547:84 */
  assign n5136 = n5133 | n5135;
  /*# T80_MCode.vhd:1547:95 */
  assign n5138 = ir == 8'b10110110;
  /*# T80_MCode.vhd:1547:95 */
  assign n5139 = n5136 | n5138;
  /*# T80_MCode.vhd:1547:106 */
  assign n5141 = ir == 8'b10111110;
  /*# T80_MCode.vhd:1547:106 */
  assign n5142 = n5139 | n5141;
  /*# T80_MCode.vhd:1359:25 */
  assign n5143 = {n5142, n5091, n4870, n4819, n4598, n4559, n4357, n4306};
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5149 = 3'b011;
      8'b01000000: n5149 = n4913;
      8'b00100000: n5149 = 3'b011;
      8'b00010000: n5149 = n4641;
      8'b00001000: n5149 = 3'b010;
      8'b00000100: n5149 = n4384;
      8'b00000010: n5149 = 3'b011;
      8'b00000001: n5149 = n4128;
      default: n5149 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5151 = n5104;
      8'b01000000: n5151 = n4914;
      8'b00100000: n5151 = n4832;
      8'b00010000: n5151 = n4642;
      8'b00001000: n5151 = n4570;
      8'b00000100: n5151 = n4385;
      8'b00000010: n5151 = n4319;
      8'b00000001: n5151 = n4129;
      default: n5151 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5154 = n5107;
      8'b01000000: n5154 = n4915;
      8'b00100000: n5154 = n4835;
      8'b00010000: n5154 = n4643;
      8'b00001000: n5154 = 1'b0;
      8'b00000100: n5154 = 1'b0;
      8'b00000010: n5154 = n4322;
      8'b00000001: n5154 = n4130;
      default: n5154 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5156 = n4085;
      8'b01000000: n5156 = n4085;
      8'b00100000: n5156 = n4085;
      8'b00010000: n5156 = n4085;
      8'b00001000: n5156 = n4085;
      8'b00000100: n5156 = n4363;
      8'b00000010: n5156 = n4085;
      8'b00000001: n5156 = n4085;
      default: n5156 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5158 = n5109;
      8'b01000000: n5158 = n4916;
      8'b00100000: n5158 = n4837;
      8'b00010000: n5158 = n4644;
      8'b00001000: n5158 = n4572;
      8'b00000100: n5158 = n4387;
      8'b00000010: n5158 = n4324;
      8'b00000001: n5158 = n4131;
      default: n5158 = 4'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5161 = n5112;
      8'b01000000: n5161 = n4917;
      8'b00100000: n5161 = n4840;
      8'b00010000: n5161 = n4645;
      8'b00001000: n5161 = 1'b0;
      8'b00000100: n5161 = 1'b0;
      8'b00000010: n5161 = n4327;
      8'b00000001: n5161 = n4132;
      default: n5161 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5163 = n5116;
      8'b01000000: n5163 = n4919;
      8'b00100000: n5163 = n4844;
      8'b00010000: n5163 = n4647;
      8'b00001000: n5163 = n4575;
      8'b00000100: n5163 = n4389;
      8'b00000010: n5163 = n4331;
      8'b00000001: n5163 = n4134;
      default: n5163 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5166 = n5119;
      8'b01000000: n5166 = n4921;
      8'b00100000: n5166 = n4847;
      8'b00010000: n5166 = n4649;
      8'b00001000: n5166 = 1'b0;
      8'b00000100: n5166 = 1'b0;
      8'b00000010: n5166 = n4334;
      8'b00000001: n5166 = n4136;
      default: n5166 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  always @*
    case (n5143)
      8'b10000000: n5169 = 1'b0;
      8'b01000000: n5169 = n4924;
      8'b00100000: n5169 = 1'b0;
      8'b00010000: n5169 = n4652;
      8'b00001000: n5169 = 1'b0;
      8'b00000100: n5169 = n4392;
      8'b00000010: n5169 = 1'b0;
      8'b00000001: n5169 = n4139;
      default: n5169 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1348:17 */
  assign n5171 = iset == 2'b01;
  /*# T80_MCode.vhd:1574:25 */
  assign n5173 = ir == 8'b00000000;
  /*# T80_MCode.vhd:1574:40 */
  assign n5175 = ir == 8'b00000001;
  /*# T80_MCode.vhd:1574:40 */
  assign n5176 = n5173 | n5175;
  /*# T80_MCode.vhd:1574:51 */
  assign n5178 = ir == 8'b00000010;
  /*# T80_MCode.vhd:1574:51 */
  assign n5179 = n5176 | n5178;
  /*# T80_MCode.vhd:1574:62 */
  assign n5181 = ir == 8'b00000011;
  /*# T80_MCode.vhd:1574:62 */
  assign n5182 = n5179 | n5181;
  /*# T80_MCode.vhd:1574:73 */
  assign n5184 = ir == 8'b00000100;
  /*# T80_MCode.vhd:1574:73 */
  assign n5185 = n5182 | n5184;
  /*# T80_MCode.vhd:1574:84 */
  assign n5187 = ir == 8'b00000101;
  /*# T80_MCode.vhd:1574:84 */
  assign n5188 = n5185 | n5187;
  /*# T80_MCode.vhd:1574:95 */
  assign n5190 = ir == 8'b00000110;
  /*# T80_MCode.vhd:1574:95 */
  assign n5191 = n5188 | n5190;
  /*# T80_MCode.vhd:1574:106 */
  assign n5193 = ir == 8'b00000111;
  /*# T80_MCode.vhd:1574:106 */
  assign n5194 = n5191 | n5193;
  /*# T80_MCode.vhd:1575:33 */
  assign n5196 = ir == 8'b00001000;
  /*# T80_MCode.vhd:1575:33 */
  assign n5197 = n5194 | n5196;
  /*# T80_MCode.vhd:1575:44 */
  assign n5199 = ir == 8'b00001001;
  /*# T80_MCode.vhd:1575:44 */
  assign n5200 = n5197 | n5199;
  /*# T80_MCode.vhd:1575:55 */
  assign n5202 = ir == 8'b00001010;
  /*# T80_MCode.vhd:1575:55 */
  assign n5203 = n5200 | n5202;
  /*# T80_MCode.vhd:1575:66 */
  assign n5205 = ir == 8'b00001011;
  /*# T80_MCode.vhd:1575:66 */
  assign n5206 = n5203 | n5205;
  /*# T80_MCode.vhd:1575:77 */
  assign n5208 = ir == 8'b00001100;
  /*# T80_MCode.vhd:1575:77 */
  assign n5209 = n5206 | n5208;
  /*# T80_MCode.vhd:1575:88 */
  assign n5211 = ir == 8'b00001101;
  /*# T80_MCode.vhd:1575:88 */
  assign n5212 = n5209 | n5211;
  /*# T80_MCode.vhd:1575:99 */
  assign n5214 = ir == 8'b00001110;
  /*# T80_MCode.vhd:1575:99 */
  assign n5215 = n5212 | n5214;
  /*# T80_MCode.vhd:1575:110 */
  assign n5217 = ir == 8'b00001111;
  /*# T80_MCode.vhd:1575:110 */
  assign n5218 = n5215 | n5217;
  /*# T80_MCode.vhd:1576:33 */
  assign n5220 = ir == 8'b00010000;
  /*# T80_MCode.vhd:1576:33 */
  assign n5221 = n5218 | n5220;
  /*# T80_MCode.vhd:1576:44 */
  assign n5223 = ir == 8'b00010001;
  /*# T80_MCode.vhd:1576:44 */
  assign n5224 = n5221 | n5223;
  /*# T80_MCode.vhd:1576:55 */
  assign n5226 = ir == 8'b00010010;
  /*# T80_MCode.vhd:1576:55 */
  assign n5227 = n5224 | n5226;
  /*# T80_MCode.vhd:1576:66 */
  assign n5229 = ir == 8'b00010011;
  /*# T80_MCode.vhd:1576:66 */
  assign n5230 = n5227 | n5229;
  /*# T80_MCode.vhd:1576:77 */
  assign n5232 = ir == 8'b00010100;
  /*# T80_MCode.vhd:1576:77 */
  assign n5233 = n5230 | n5232;
  /*# T80_MCode.vhd:1576:88 */
  assign n5235 = ir == 8'b00010101;
  /*# T80_MCode.vhd:1576:88 */
  assign n5236 = n5233 | n5235;
  /*# T80_MCode.vhd:1576:99 */
  assign n5238 = ir == 8'b00010110;
  /*# T80_MCode.vhd:1576:99 */
  assign n5239 = n5236 | n5238;
  /*# T80_MCode.vhd:1576:110 */
  assign n5241 = ir == 8'b00010111;
  /*# T80_MCode.vhd:1576:110 */
  assign n5242 = n5239 | n5241;
  /*# T80_MCode.vhd:1577:33 */
  assign n5244 = ir == 8'b00011000;
  /*# T80_MCode.vhd:1577:33 */
  assign n5245 = n5242 | n5244;
  /*# T80_MCode.vhd:1577:44 */
  assign n5247 = ir == 8'b00011001;
  /*# T80_MCode.vhd:1577:44 */
  assign n5248 = n5245 | n5247;
  /*# T80_MCode.vhd:1577:55 */
  assign n5250 = ir == 8'b00011010;
  /*# T80_MCode.vhd:1577:55 */
  assign n5251 = n5248 | n5250;
  /*# T80_MCode.vhd:1577:66 */
  assign n5253 = ir == 8'b00011011;
  /*# T80_MCode.vhd:1577:66 */
  assign n5254 = n5251 | n5253;
  /*# T80_MCode.vhd:1577:77 */
  assign n5256 = ir == 8'b00011100;
  /*# T80_MCode.vhd:1577:77 */
  assign n5257 = n5254 | n5256;
  /*# T80_MCode.vhd:1577:88 */
  assign n5259 = ir == 8'b00011101;
  /*# T80_MCode.vhd:1577:88 */
  assign n5260 = n5257 | n5259;
  /*# T80_MCode.vhd:1577:99 */
  assign n5262 = ir == 8'b00011110;
  /*# T80_MCode.vhd:1577:99 */
  assign n5263 = n5260 | n5262;
  /*# T80_MCode.vhd:1577:110 */
  assign n5265 = ir == 8'b00011111;
  /*# T80_MCode.vhd:1577:110 */
  assign n5266 = n5263 | n5265;
  /*# T80_MCode.vhd:1578:33 */
  assign n5268 = ir == 8'b00100000;
  /*# T80_MCode.vhd:1578:33 */
  assign n5269 = n5266 | n5268;
  /*# T80_MCode.vhd:1578:44 */
  assign n5271 = ir == 8'b00100001;
  /*# T80_MCode.vhd:1578:44 */
  assign n5272 = n5269 | n5271;
  /*# T80_MCode.vhd:1578:55 */
  assign n5274 = ir == 8'b00100010;
  /*# T80_MCode.vhd:1578:55 */
  assign n5275 = n5272 | n5274;
  /*# T80_MCode.vhd:1578:66 */
  assign n5277 = ir == 8'b00100011;
  /*# T80_MCode.vhd:1578:66 */
  assign n5278 = n5275 | n5277;
  /*# T80_MCode.vhd:1578:77 */
  assign n5280 = ir == 8'b00100100;
  /*# T80_MCode.vhd:1578:77 */
  assign n5281 = n5278 | n5280;
  /*# T80_MCode.vhd:1578:88 */
  assign n5283 = ir == 8'b00100101;
  /*# T80_MCode.vhd:1578:88 */
  assign n5284 = n5281 | n5283;
  /*# T80_MCode.vhd:1578:99 */
  assign n5286 = ir == 8'b00100110;
  /*# T80_MCode.vhd:1578:99 */
  assign n5287 = n5284 | n5286;
  /*# T80_MCode.vhd:1578:110 */
  assign n5289 = ir == 8'b00100111;
  /*# T80_MCode.vhd:1578:110 */
  assign n5290 = n5287 | n5289;
  /*# T80_MCode.vhd:1579:33 */
  assign n5292 = ir == 8'b00101000;
  /*# T80_MCode.vhd:1579:33 */
  assign n5293 = n5290 | n5292;
  /*# T80_MCode.vhd:1579:44 */
  assign n5295 = ir == 8'b00101001;
  /*# T80_MCode.vhd:1579:44 */
  assign n5296 = n5293 | n5295;
  /*# T80_MCode.vhd:1579:55 */
  assign n5298 = ir == 8'b00101010;
  /*# T80_MCode.vhd:1579:55 */
  assign n5299 = n5296 | n5298;
  /*# T80_MCode.vhd:1579:66 */
  assign n5301 = ir == 8'b00101011;
  /*# T80_MCode.vhd:1579:66 */
  assign n5302 = n5299 | n5301;
  /*# T80_MCode.vhd:1579:77 */
  assign n5304 = ir == 8'b00101100;
  /*# T80_MCode.vhd:1579:77 */
  assign n5305 = n5302 | n5304;
  /*# T80_MCode.vhd:1579:88 */
  assign n5307 = ir == 8'b00101101;
  /*# T80_MCode.vhd:1579:88 */
  assign n5308 = n5305 | n5307;
  /*# T80_MCode.vhd:1579:99 */
  assign n5310 = ir == 8'b00101110;
  /*# T80_MCode.vhd:1579:99 */
  assign n5311 = n5308 | n5310;
  /*# T80_MCode.vhd:1579:110 */
  assign n5313 = ir == 8'b00101111;
  /*# T80_MCode.vhd:1579:110 */
  assign n5314 = n5311 | n5313;
  /*# T80_MCode.vhd:1580:33 */
  assign n5316 = ir == 8'b00110000;
  /*# T80_MCode.vhd:1580:33 */
  assign n5317 = n5314 | n5316;
  /*# T80_MCode.vhd:1580:44 */
  assign n5319 = ir == 8'b00110001;
  /*# T80_MCode.vhd:1580:44 */
  assign n5320 = n5317 | n5319;
  /*# T80_MCode.vhd:1580:55 */
  assign n5322 = ir == 8'b00110010;
  /*# T80_MCode.vhd:1580:55 */
  assign n5323 = n5320 | n5322;
  /*# T80_MCode.vhd:1580:66 */
  assign n5325 = ir == 8'b00110011;
  /*# T80_MCode.vhd:1580:66 */
  assign n5326 = n5323 | n5325;
  /*# T80_MCode.vhd:1580:77 */
  assign n5328 = ir == 8'b00110100;
  /*# T80_MCode.vhd:1580:77 */
  assign n5329 = n5326 | n5328;
  /*# T80_MCode.vhd:1580:88 */
  assign n5331 = ir == 8'b00110101;
  /*# T80_MCode.vhd:1580:88 */
  assign n5332 = n5329 | n5331;
  /*# T80_MCode.vhd:1580:99 */
  assign n5334 = ir == 8'b00110110;
  /*# T80_MCode.vhd:1580:99 */
  assign n5335 = n5332 | n5334;
  /*# T80_MCode.vhd:1580:110 */
  assign n5337 = ir == 8'b00110111;
  /*# T80_MCode.vhd:1580:110 */
  assign n5338 = n5335 | n5337;
  /*# T80_MCode.vhd:1581:33 */
  assign n5340 = ir == 8'b00111000;
  /*# T80_MCode.vhd:1581:33 */
  assign n5341 = n5338 | n5340;
  /*# T80_MCode.vhd:1581:44 */
  assign n5343 = ir == 8'b00111001;
  /*# T80_MCode.vhd:1581:44 */
  assign n5344 = n5341 | n5343;
  /*# T80_MCode.vhd:1581:55 */
  assign n5346 = ir == 8'b00111010;
  /*# T80_MCode.vhd:1581:55 */
  assign n5347 = n5344 | n5346;
  /*# T80_MCode.vhd:1581:66 */
  assign n5349 = ir == 8'b00111011;
  /*# T80_MCode.vhd:1581:66 */
  assign n5350 = n5347 | n5349;
  /*# T80_MCode.vhd:1581:77 */
  assign n5352 = ir == 8'b00111100;
  /*# T80_MCode.vhd:1581:77 */
  assign n5353 = n5350 | n5352;
  /*# T80_MCode.vhd:1581:88 */
  assign n5355 = ir == 8'b00111101;
  /*# T80_MCode.vhd:1581:88 */
  assign n5356 = n5353 | n5355;
  /*# T80_MCode.vhd:1581:99 */
  assign n5358 = ir == 8'b00111110;
  /*# T80_MCode.vhd:1581:99 */
  assign n5359 = n5356 | n5358;
  /*# T80_MCode.vhd:1581:110 */
  assign n5361 = ir == 8'b00111111;
  /*# T80_MCode.vhd:1581:110 */
  assign n5362 = n5359 | n5361;
  /*# T80_MCode.vhd:1584:33 */
  assign n5364 = ir == 8'b10000000;
  /*# T80_MCode.vhd:1584:33 */
  assign n5365 = n5362 | n5364;
  /*# T80_MCode.vhd:1584:44 */
  assign n5367 = ir == 8'b10000001;
  /*# T80_MCode.vhd:1584:44 */
  assign n5368 = n5365 | n5367;
  /*# T80_MCode.vhd:1584:55 */
  assign n5370 = ir == 8'b10000010;
  /*# T80_MCode.vhd:1584:55 */
  assign n5371 = n5368 | n5370;
  /*# T80_MCode.vhd:1584:66 */
  assign n5373 = ir == 8'b10000011;
  /*# T80_MCode.vhd:1584:66 */
  assign n5374 = n5371 | n5373;
  /*# T80_MCode.vhd:1584:77 */
  assign n5376 = ir == 8'b10000100;
  /*# T80_MCode.vhd:1584:77 */
  assign n5377 = n5374 | n5376;
  /*# T80_MCode.vhd:1584:88 */
  assign n5379 = ir == 8'b10000101;
  /*# T80_MCode.vhd:1584:88 */
  assign n5380 = n5377 | n5379;
  /*# T80_MCode.vhd:1584:99 */
  assign n5382 = ir == 8'b10000110;
  /*# T80_MCode.vhd:1584:99 */
  assign n5383 = n5380 | n5382;
  /*# T80_MCode.vhd:1584:110 */
  assign n5385 = ir == 8'b10000111;
  /*# T80_MCode.vhd:1584:110 */
  assign n5386 = n5383 | n5385;
  /*# T80_MCode.vhd:1585:33 */
  assign n5388 = ir == 8'b10001000;
  /*# T80_MCode.vhd:1585:33 */
  assign n5389 = n5386 | n5388;
  /*# T80_MCode.vhd:1585:44 */
  assign n5391 = ir == 8'b10001001;
  /*# T80_MCode.vhd:1585:44 */
  assign n5392 = n5389 | n5391;
  /*# T80_MCode.vhd:1585:55 */
  assign n5394 = ir == 8'b10001010;
  /*# T80_MCode.vhd:1585:55 */
  assign n5395 = n5392 | n5394;
  /*# T80_MCode.vhd:1585:66 */
  assign n5397 = ir == 8'b10001011;
  /*# T80_MCode.vhd:1585:66 */
  assign n5398 = n5395 | n5397;
  /*# T80_MCode.vhd:1585:77 */
  assign n5400 = ir == 8'b10001100;
  /*# T80_MCode.vhd:1585:77 */
  assign n5401 = n5398 | n5400;
  /*# T80_MCode.vhd:1585:88 */
  assign n5403 = ir == 8'b10001101;
  /*# T80_MCode.vhd:1585:88 */
  assign n5404 = n5401 | n5403;
  /*# T80_MCode.vhd:1585:99 */
  assign n5406 = ir == 8'b10001110;
  /*# T80_MCode.vhd:1585:99 */
  assign n5407 = n5404 | n5406;
  /*# T80_MCode.vhd:1585:110 */
  assign n5409 = ir == 8'b10001111;
  /*# T80_MCode.vhd:1585:110 */
  assign n5410 = n5407 | n5409;
  /*# T80_MCode.vhd:1586:33 */
  assign n5412 = ir == 8'b10010000;
  /*# T80_MCode.vhd:1586:33 */
  assign n5413 = n5410 | n5412;
  /*# T80_MCode.vhd:1586:44 */
  assign n5415 = ir == 8'b10010001;
  /*# T80_MCode.vhd:1586:44 */
  assign n5416 = n5413 | n5415;
  /*# T80_MCode.vhd:1586:55 */
  assign n5418 = ir == 8'b10010010;
  /*# T80_MCode.vhd:1586:55 */
  assign n5419 = n5416 | n5418;
  /*# T80_MCode.vhd:1586:66 */
  assign n5421 = ir == 8'b10010011;
  /*# T80_MCode.vhd:1586:66 */
  assign n5422 = n5419 | n5421;
  /*# T80_MCode.vhd:1586:77 */
  assign n5424 = ir == 8'b10010100;
  /*# T80_MCode.vhd:1586:77 */
  assign n5425 = n5422 | n5424;
  /*# T80_MCode.vhd:1586:88 */
  assign n5427 = ir == 8'b10010101;
  /*# T80_MCode.vhd:1586:88 */
  assign n5428 = n5425 | n5427;
  /*# T80_MCode.vhd:1586:99 */
  assign n5430 = ir == 8'b10010110;
  /*# T80_MCode.vhd:1586:99 */
  assign n5431 = n5428 | n5430;
  /*# T80_MCode.vhd:1586:110 */
  assign n5433 = ir == 8'b10010111;
  /*# T80_MCode.vhd:1586:110 */
  assign n5434 = n5431 | n5433;
  /*# T80_MCode.vhd:1587:33 */
  assign n5436 = ir == 8'b10011000;
  /*# T80_MCode.vhd:1587:33 */
  assign n5437 = n5434 | n5436;
  /*# T80_MCode.vhd:1587:44 */
  assign n5439 = ir == 8'b10011001;
  /*# T80_MCode.vhd:1587:44 */
  assign n5440 = n5437 | n5439;
  /*# T80_MCode.vhd:1587:55 */
  assign n5442 = ir == 8'b10011010;
  /*# T80_MCode.vhd:1587:55 */
  assign n5443 = n5440 | n5442;
  /*# T80_MCode.vhd:1587:66 */
  assign n5445 = ir == 8'b10011011;
  /*# T80_MCode.vhd:1587:66 */
  assign n5446 = n5443 | n5445;
  /*# T80_MCode.vhd:1587:77 */
  assign n5448 = ir == 8'b10011100;
  /*# T80_MCode.vhd:1587:77 */
  assign n5449 = n5446 | n5448;
  /*# T80_MCode.vhd:1587:88 */
  assign n5451 = ir == 8'b10011101;
  /*# T80_MCode.vhd:1587:88 */
  assign n5452 = n5449 | n5451;
  /*# T80_MCode.vhd:1587:99 */
  assign n5454 = ir == 8'b10011110;
  /*# T80_MCode.vhd:1587:99 */
  assign n5455 = n5452 | n5454;
  /*# T80_MCode.vhd:1587:110 */
  assign n5457 = ir == 8'b10011111;
  /*# T80_MCode.vhd:1587:110 */
  assign n5458 = n5455 | n5457;
  /*# T80_MCode.vhd:1588:33 */
  assign n5460 = ir == 8'b10100100;
  /*# T80_MCode.vhd:1588:33 */
  assign n5461 = n5458 | n5460;
  /*# T80_MCode.vhd:1588:88 */
  assign n5463 = ir == 8'b10100101;
  /*# T80_MCode.vhd:1588:88 */
  assign n5464 = n5461 | n5463;
  /*# T80_MCode.vhd:1588:99 */
  assign n5466 = ir == 8'b10100110;
  /*# T80_MCode.vhd:1588:99 */
  assign n5467 = n5464 | n5466;
  /*# T80_MCode.vhd:1588:110 */
  assign n5469 = ir == 8'b10100111;
  /*# T80_MCode.vhd:1588:110 */
  assign n5470 = n5467 | n5469;
  /*# T80_MCode.vhd:1589:33 */
  assign n5472 = ir == 8'b10101100;
  /*# T80_MCode.vhd:1589:33 */
  assign n5473 = n5470 | n5472;
  /*# T80_MCode.vhd:1589:88 */
  assign n5475 = ir == 8'b10101101;
  /*# T80_MCode.vhd:1589:88 */
  assign n5476 = n5473 | n5475;
  /*# T80_MCode.vhd:1589:99 */
  assign n5478 = ir == 8'b10101110;
  /*# T80_MCode.vhd:1589:99 */
  assign n5479 = n5476 | n5478;
  /*# T80_MCode.vhd:1589:110 */
  assign n5481 = ir == 8'b10101111;
  /*# T80_MCode.vhd:1589:110 */
  assign n5482 = n5479 | n5481;
  /*# T80_MCode.vhd:1590:33 */
  assign n5484 = ir == 8'b10110100;
  /*# T80_MCode.vhd:1590:33 */
  assign n5485 = n5482 | n5484;
  /*# T80_MCode.vhd:1590:88 */
  assign n5487 = ir == 8'b10110101;
  /*# T80_MCode.vhd:1590:88 */
  assign n5488 = n5485 | n5487;
  /*# T80_MCode.vhd:1590:99 */
  assign n5490 = ir == 8'b10110110;
  /*# T80_MCode.vhd:1590:99 */
  assign n5491 = n5488 | n5490;
  /*# T80_MCode.vhd:1590:110 */
  assign n5493 = ir == 8'b10110111;
  /*# T80_MCode.vhd:1590:110 */
  assign n5494 = n5491 | n5493;
  /*# T80_MCode.vhd:1591:33 */
  assign n5496 = ir == 8'b10111100;
  /*# T80_MCode.vhd:1591:33 */
  assign n5497 = n5494 | n5496;
  /*# T80_MCode.vhd:1591:88 */
  assign n5499 = ir == 8'b10111101;
  /*# T80_MCode.vhd:1591:88 */
  assign n5500 = n5497 | n5499;
  /*# T80_MCode.vhd:1591:99 */
  assign n5502 = ir == 8'b10111110;
  /*# T80_MCode.vhd:1591:99 */
  assign n5503 = n5500 | n5502;
  /*# T80_MCode.vhd:1591:110 */
  assign n5505 = ir == 8'b10111111;
  /*# T80_MCode.vhd:1591:110 */
  assign n5506 = n5503 | n5505;
  /*# T80_MCode.vhd:1592:33 */
  assign n5508 = ir == 8'b11000000;
  /*# T80_MCode.vhd:1592:33 */
  assign n5509 = n5506 | n5508;
  /*# T80_MCode.vhd:1592:44 */
  assign n5511 = ir == 8'b11000001;
  /*# T80_MCode.vhd:1592:44 */
  assign n5512 = n5509 | n5511;
  /*# T80_MCode.vhd:1592:55 */
  assign n5514 = ir == 8'b11000010;
  /*# T80_MCode.vhd:1592:55 */
  assign n5515 = n5512 | n5514;
  /*# T80_MCode.vhd:1592:66 */
  assign n5517 = ir == 8'b11000011;
  /*# T80_MCode.vhd:1592:66 */
  assign n5518 = n5515 | n5517;
  /*# T80_MCode.vhd:1592:77 */
  assign n5520 = ir == 8'b11000100;
  /*# T80_MCode.vhd:1592:77 */
  assign n5521 = n5518 | n5520;
  /*# T80_MCode.vhd:1592:88 */
  assign n5523 = ir == 8'b11000101;
  /*# T80_MCode.vhd:1592:88 */
  assign n5524 = n5521 | n5523;
  /*# T80_MCode.vhd:1592:99 */
  assign n5526 = ir == 8'b11000110;
  /*# T80_MCode.vhd:1592:99 */
  assign n5527 = n5524 | n5526;
  /*# T80_MCode.vhd:1592:110 */
  assign n5529 = ir == 8'b11000111;
  /*# T80_MCode.vhd:1592:110 */
  assign n5530 = n5527 | n5529;
  /*# T80_MCode.vhd:1593:33 */
  assign n5532 = ir == 8'b11001000;
  /*# T80_MCode.vhd:1593:33 */
  assign n5533 = n5530 | n5532;
  /*# T80_MCode.vhd:1593:44 */
  assign n5535 = ir == 8'b11001001;
  /*# T80_MCode.vhd:1593:44 */
  assign n5536 = n5533 | n5535;
  /*# T80_MCode.vhd:1593:55 */
  assign n5538 = ir == 8'b11001010;
  /*# T80_MCode.vhd:1593:55 */
  assign n5539 = n5536 | n5538;
  /*# T80_MCode.vhd:1593:66 */
  assign n5541 = ir == 8'b11001011;
  /*# T80_MCode.vhd:1593:66 */
  assign n5542 = n5539 | n5541;
  /*# T80_MCode.vhd:1593:77 */
  assign n5544 = ir == 8'b11001100;
  /*# T80_MCode.vhd:1593:77 */
  assign n5545 = n5542 | n5544;
  /*# T80_MCode.vhd:1593:88 */
  assign n5547 = ir == 8'b11001101;
  /*# T80_MCode.vhd:1593:88 */
  assign n5548 = n5545 | n5547;
  /*# T80_MCode.vhd:1593:99 */
  assign n5550 = ir == 8'b11001110;
  /*# T80_MCode.vhd:1593:99 */
  assign n5551 = n5548 | n5550;
  /*# T80_MCode.vhd:1593:110 */
  assign n5553 = ir == 8'b11001111;
  /*# T80_MCode.vhd:1593:110 */
  assign n5554 = n5551 | n5553;
  /*# T80_MCode.vhd:1594:33 */
  assign n5556 = ir == 8'b11010000;
  /*# T80_MCode.vhd:1594:33 */
  assign n5557 = n5554 | n5556;
  /*# T80_MCode.vhd:1594:44 */
  assign n5559 = ir == 8'b11010001;
  /*# T80_MCode.vhd:1594:44 */
  assign n5560 = n5557 | n5559;
  /*# T80_MCode.vhd:1594:55 */
  assign n5562 = ir == 8'b11010010;
  /*# T80_MCode.vhd:1594:55 */
  assign n5563 = n5560 | n5562;
  /*# T80_MCode.vhd:1594:66 */
  assign n5565 = ir == 8'b11010011;
  /*# T80_MCode.vhd:1594:66 */
  assign n5566 = n5563 | n5565;
  /*# T80_MCode.vhd:1594:77 */
  assign n5568 = ir == 8'b11010100;
  /*# T80_MCode.vhd:1594:77 */
  assign n5569 = n5566 | n5568;
  /*# T80_MCode.vhd:1594:88 */
  assign n5571 = ir == 8'b11010101;
  /*# T80_MCode.vhd:1594:88 */
  assign n5572 = n5569 | n5571;
  /*# T80_MCode.vhd:1594:99 */
  assign n5574 = ir == 8'b11010110;
  /*# T80_MCode.vhd:1594:99 */
  assign n5575 = n5572 | n5574;
  /*# T80_MCode.vhd:1594:110 */
  assign n5577 = ir == 8'b11010111;
  /*# T80_MCode.vhd:1594:110 */
  assign n5578 = n5575 | n5577;
  /*# T80_MCode.vhd:1595:33 */
  assign n5580 = ir == 8'b11011000;
  /*# T80_MCode.vhd:1595:33 */
  assign n5581 = n5578 | n5580;
  /*# T80_MCode.vhd:1595:44 */
  assign n5583 = ir == 8'b11011001;
  /*# T80_MCode.vhd:1595:44 */
  assign n5584 = n5581 | n5583;
  /*# T80_MCode.vhd:1595:55 */
  assign n5586 = ir == 8'b11011010;
  /*# T80_MCode.vhd:1595:55 */
  assign n5587 = n5584 | n5586;
  /*# T80_MCode.vhd:1595:66 */
  assign n5589 = ir == 8'b11011011;
  /*# T80_MCode.vhd:1595:66 */
  assign n5590 = n5587 | n5589;
  /*# T80_MCode.vhd:1595:77 */
  assign n5592 = ir == 8'b11011100;
  /*# T80_MCode.vhd:1595:77 */
  assign n5593 = n5590 | n5592;
  /*# T80_MCode.vhd:1595:88 */
  assign n5595 = ir == 8'b11011101;
  /*# T80_MCode.vhd:1595:88 */
  assign n5596 = n5593 | n5595;
  /*# T80_MCode.vhd:1595:99 */
  assign n5598 = ir == 8'b11011110;
  /*# T80_MCode.vhd:1595:99 */
  assign n5599 = n5596 | n5598;
  /*# T80_MCode.vhd:1595:110 */
  assign n5601 = ir == 8'b11011111;
  /*# T80_MCode.vhd:1595:110 */
  assign n5602 = n5599 | n5601;
  /*# T80_MCode.vhd:1596:33 */
  assign n5604 = ir == 8'b11100000;
  /*# T80_MCode.vhd:1596:33 */
  assign n5605 = n5602 | n5604;
  /*# T80_MCode.vhd:1596:44 */
  assign n5607 = ir == 8'b11100001;
  /*# T80_MCode.vhd:1596:44 */
  assign n5608 = n5605 | n5607;
  /*# T80_MCode.vhd:1596:55 */
  assign n5610 = ir == 8'b11100010;
  /*# T80_MCode.vhd:1596:55 */
  assign n5611 = n5608 | n5610;
  /*# T80_MCode.vhd:1596:66 */
  assign n5613 = ir == 8'b11100011;
  /*# T80_MCode.vhd:1596:66 */
  assign n5614 = n5611 | n5613;
  /*# T80_MCode.vhd:1596:77 */
  assign n5616 = ir == 8'b11100100;
  /*# T80_MCode.vhd:1596:77 */
  assign n5617 = n5614 | n5616;
  /*# T80_MCode.vhd:1596:88 */
  assign n5619 = ir == 8'b11100101;
  /*# T80_MCode.vhd:1596:88 */
  assign n5620 = n5617 | n5619;
  /*# T80_MCode.vhd:1596:99 */
  assign n5622 = ir == 8'b11100110;
  /*# T80_MCode.vhd:1596:99 */
  assign n5623 = n5620 | n5622;
  /*# T80_MCode.vhd:1596:110 */
  assign n5625 = ir == 8'b11100111;
  /*# T80_MCode.vhd:1596:110 */
  assign n5626 = n5623 | n5625;
  /*# T80_MCode.vhd:1597:33 */
  assign n5628 = ir == 8'b11101000;
  /*# T80_MCode.vhd:1597:33 */
  assign n5629 = n5626 | n5628;
  /*# T80_MCode.vhd:1597:44 */
  assign n5631 = ir == 8'b11101001;
  /*# T80_MCode.vhd:1597:44 */
  assign n5632 = n5629 | n5631;
  /*# T80_MCode.vhd:1597:55 */
  assign n5634 = ir == 8'b11101010;
  /*# T80_MCode.vhd:1597:55 */
  assign n5635 = n5632 | n5634;
  /*# T80_MCode.vhd:1597:66 */
  assign n5637 = ir == 8'b11101011;
  /*# T80_MCode.vhd:1597:66 */
  assign n5638 = n5635 | n5637;
  /*# T80_MCode.vhd:1597:77 */
  assign n5640 = ir == 8'b11101100;
  /*# T80_MCode.vhd:1597:77 */
  assign n5641 = n5638 | n5640;
  /*# T80_MCode.vhd:1597:88 */
  assign n5643 = ir == 8'b11101101;
  /*# T80_MCode.vhd:1597:88 */
  assign n5644 = n5641 | n5643;
  /*# T80_MCode.vhd:1597:99 */
  assign n5646 = ir == 8'b11101110;
  /*# T80_MCode.vhd:1597:99 */
  assign n5647 = n5644 | n5646;
  /*# T80_MCode.vhd:1597:110 */
  assign n5649 = ir == 8'b11101111;
  /*# T80_MCode.vhd:1597:110 */
  assign n5650 = n5647 | n5649;
  /*# T80_MCode.vhd:1598:33 */
  assign n5652 = ir == 8'b11110000;
  /*# T80_MCode.vhd:1598:33 */
  assign n5653 = n5650 | n5652;
  /*# T80_MCode.vhd:1598:44 */
  assign n5655 = ir == 8'b11110001;
  /*# T80_MCode.vhd:1598:44 */
  assign n5656 = n5653 | n5655;
  /*# T80_MCode.vhd:1598:55 */
  assign n5658 = ir == 8'b11110010;
  /*# T80_MCode.vhd:1598:55 */
  assign n5659 = n5656 | n5658;
  /*# T80_MCode.vhd:1598:66 */
  assign n5661 = ir == 8'b11110011;
  /*# T80_MCode.vhd:1598:66 */
  assign n5662 = n5659 | n5661;
  /*# T80_MCode.vhd:1598:77 */
  assign n5664 = ir == 8'b11110100;
  /*# T80_MCode.vhd:1598:77 */
  assign n5665 = n5662 | n5664;
  /*# T80_MCode.vhd:1598:88 */
  assign n5667 = ir == 8'b11110101;
  /*# T80_MCode.vhd:1598:88 */
  assign n5668 = n5665 | n5667;
  /*# T80_MCode.vhd:1598:99 */
  assign n5670 = ir == 8'b11110110;
  /*# T80_MCode.vhd:1598:99 */
  assign n5671 = n5668 | n5670;
  /*# T80_MCode.vhd:1598:110 */
  assign n5673 = ir == 8'b11110111;
  /*# T80_MCode.vhd:1598:110 */
  assign n5674 = n5671 | n5673;
  /*# T80_MCode.vhd:1599:33 */
  assign n5676 = ir == 8'b11111000;
  /*# T80_MCode.vhd:1599:33 */
  assign n5677 = n5674 | n5676;
  /*# T80_MCode.vhd:1599:44 */
  assign n5679 = ir == 8'b11111001;
  /*# T80_MCode.vhd:1599:44 */
  assign n5680 = n5677 | n5679;
  /*# T80_MCode.vhd:1599:55 */
  assign n5682 = ir == 8'b11111010;
  /*# T80_MCode.vhd:1599:55 */
  assign n5683 = n5680 | n5682;
  /*# T80_MCode.vhd:1599:66 */
  assign n5685 = ir == 8'b11111011;
  /*# T80_MCode.vhd:1599:66 */
  assign n5686 = n5683 | n5685;
  /*# T80_MCode.vhd:1599:77 */
  assign n5688 = ir == 8'b11111100;
  /*# T80_MCode.vhd:1599:77 */
  assign n5689 = n5686 | n5688;
  /*# T80_MCode.vhd:1599:88 */
  assign n5691 = ir == 8'b11111101;
  /*# T80_MCode.vhd:1599:88 */
  assign n5692 = n5689 | n5691;
  /*# T80_MCode.vhd:1599:99 */
  assign n5694 = ir == 8'b11111110;
  /*# T80_MCode.vhd:1599:99 */
  assign n5695 = n5692 | n5694;
  /*# T80_MCode.vhd:1599:110 */
  assign n5697 = ir == 8'b11111111;
  /*# T80_MCode.vhd:1599:110 */
  assign n5698 = n5695 | n5697;
  /*# T80_MCode.vhd:1601:25 */
  assign n5700 = ir == 8'b01111110;
  /*# T80_MCode.vhd:1601:40 */
  assign n5702 = ir == 8'b01111111;
  /*# T80_MCode.vhd:1601:40 */
  assign n5703 = n5700 | n5702;
  /*# T80_MCode.vhd:1605:25 */
  assign n5705 = ir == 8'b01010111;
  /*# T80_MCode.vhd:1609:25 */
  assign n5707 = ir == 8'b01011111;
  /*# T80_MCode.vhd:1613:25 */
  assign n5709 = ir == 8'b01000111;
  /*# T80_MCode.vhd:1617:25 */
  assign n5711 = ir == 8'b01001111;
  /*# T80_MCode.vhd:1625:38 */
  assign n5712 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1626:33 */
  assign n5714 = n5712 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1629:33 */
  assign n5716 = n5712 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1635:46 */
  assign n5717 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1635:59 */
  assign n5719 = n5717 == 2'b11;
  /*# T80_MCode.vhd:1638:78 */
  assign n5720 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1635:41 */
  assign n5722 = {n5720, 1'b1};
  /*# T80_MCode.vhd:1635:41 */
  assign n5724 = n5719 ? 3'b000 : n5722;
  /*# T80_MCode.vhd:1635:41 */
  assign n5727 = n5719 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1633:33 */
  assign n5729 = n5712 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1645:46 */
  assign n5730 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1645:59 */
  assign n5732 = n5730 == 2'b11;
  /*# T80_MCode.vhd:1648:78 */
  assign n5733 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1645:41 */
  assign n5735 = {n5733, 1'b0};
  /*# T80_MCode.vhd:1645:41 */
  assign n5737 = n5732 ? 3'b001 : n5735;
  /*# T80_MCode.vhd:1645:41 */
  assign n5740 = n5732 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1643:33 */
  assign n5742 = n5712 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:1625:33 */
  assign n5743 = {n5742, n5729, n5716, n5714};
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5747 = 1'b0;
      4'b0100: n5747 = 1'b0;
      4'b0010: n5747 = 1'b1;
      4'b0001: n5747 = 1'b1;
      default: n5747 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5750 = 1'b0;
      4'b0100: n5750 = 1'b1;
      4'b0010: n5750 = 1'b0;
      4'b0001: n5750 = 1'b0;
      default: n5750 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5754 = 1'b1;
      4'b0100: n5754 = 1'b1;
      4'b0010: n5754 = 1'b0;
      4'b0001: n5754 = 1'b0;
      default: n5754 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5756 = n5737;
      4'b0100: n5756 = n5724;
      4'b0010: n5756 = 3'b000;
      4'b0001: n5756 = 3'b000;
      default: n5756 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5758 = n5740;
      4'b0100: n5758 = n5727;
      4'b0010: n5758 = 1'b0;
      4'b0001: n5758 = 1'b0;
      default: n5758 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5762 = 3'b111;
      4'b0100: n5762 = 3'b110;
      4'b0010: n5762 = 3'b110;
      4'b0001: n5762 = 3'b111;
      default: n5762 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5765 = 1'b0;
      4'b0100: n5765 = 1'b0;
      4'b0010: n5765 = 1'b0;
      4'b0001: n5765 = 1'b1;
      default: n5765 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1625:33 */
  always @*
    case (n5743)
      4'b1000: n5768 = 1'b0;
      4'b0100: n5768 = 1'b0;
      4'b0010: n5768 = 1'b1;
      4'b0001: n5768 = 1'b0;
      default: n5768 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1622:25 */
  assign n5770 = ir == 8'b01001011;
  /*# T80_MCode.vhd:1622:40 */
  assign n5772 = ir == 8'b01011011;
  /*# T80_MCode.vhd:1622:40 */
  assign n5773 = n5770 | n5772;
  /*# T80_MCode.vhd:1622:51 */
  assign n5775 = ir == 8'b01101011;
  /*# T80_MCode.vhd:1622:51 */
  assign n5776 = n5773 | n5775;
  /*# T80_MCode.vhd:1622:62 */
  assign n5778 = ir == 8'b01111011;
  /*# T80_MCode.vhd:1622:62 */
  assign n5779 = n5776 | n5778;
  /*# T80_MCode.vhd:1656:38 */
  assign n5780 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1657:33 */
  assign n5782 = n5780 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1664:46 */
  assign n5783 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1664:59 */
  assign n5785 = n5783 == 2'b11;
  /*# T80_MCode.vhd:1667:78 */
  assign n5786 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1664:41 */
  assign n5789 = {1'b0, n5786, 1'b1};
  /*# T80_MCode.vhd:1664:41 */
  assign n5791 = n5785 ? 4'b1000 : n5789;
  /*# T80_MCode.vhd:1660:33 */
  assign n5793 = n5780 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1675:46 */
  assign n5794 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1675:59 */
  assign n5796 = n5794 == 2'b11;
  /*# T80_MCode.vhd:1678:78 */
  assign n5797 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1675:41 */
  assign n5800 = {1'b0, n5797, 1'b0};
  /*# T80_MCode.vhd:1675:41 */
  assign n5802 = n5796 ? 4'b1001 : n5800;
  /*# T80_MCode.vhd:1671:33 */
  assign n5804 = n5780 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1682:33 */
  assign n5806 = n5780 == 31'b0000000000000000000000000000101;
  /*# T80_MCode.vhd:1656:33 */
  assign n5807 = {n5806, n5804, n5793, n5782};
  /*# T80_MCode.vhd:1656:33 */
  always @*
    case (n5807)
      4'b1000: n5811 = 1'b0;
      4'b0100: n5811 = 1'b0;
      4'b0010: n5811 = 1'b1;
      4'b0001: n5811 = 1'b1;
      default: n5811 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  always @*
    case (n5807)
      4'b1000: n5814 = 1'b0;
      4'b0100: n5814 = 1'b1;
      4'b0010: n5814 = 1'b0;
      4'b0001: n5814 = 1'b0;
      default: n5814 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  always @*
    case (n5807)
      4'b1000: n5816 = 4'b0000;
      4'b0100: n5816 = n5802;
      4'b0010: n5816 = n5791;
      4'b0001: n5816 = 4'b0000;
      default: n5816 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  always @*
    case (n5807)
      4'b1000: n5820 = 3'b111;
      4'b0100: n5820 = 3'b110;
      4'b0010: n5820 = 3'b110;
      4'b0001: n5820 = 3'b111;
      default: n5820 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  always @*
    case (n5807)
      4'b1000: n5823 = 1'b0;
      4'b0100: n5823 = 1'b0;
      4'b0010: n5823 = 1'b0;
      4'b0001: n5823 = 1'b1;
      default: n5823 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  always @*
    case (n5807)
      4'b1000: n5826 = 1'b0;
      4'b0100: n5826 = 1'b0;
      4'b0010: n5826 = 1'b1;
      4'b0001: n5826 = 1'b0;
      default: n5826 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  always @*
    case (n5807)
      4'b1000: n5830 = 1'b1;
      4'b0100: n5830 = 1'b1;
      4'b0010: n5830 = 1'b0;
      4'b0001: n5830 = 1'b0;
      default: n5830 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1653:25 */
  assign n5832 = ir == 8'b01000011;
  /*# T80_MCode.vhd:1653:40 */
  assign n5834 = ir == 8'b01010011;
  /*# T80_MCode.vhd:1653:40 */
  assign n5835 = n5832 | n5834;
  /*# T80_MCode.vhd:1653:51 */
  assign n5837 = ir == 8'b01100011;
  /*# T80_MCode.vhd:1653:51 */
  assign n5838 = n5835 | n5837;
  /*# T80_MCode.vhd:1653:62 */
  assign n5840 = ir == 8'b01110011;
  /*# T80_MCode.vhd:1653:62 */
  assign n5841 = n5838 | n5840;
  /*# T80_MCode.vhd:1689:38 */
  assign n5842 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1690:33 */
  assign n5844 = n5842 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1698:46 */
  assign n5846 = ir[3]; // extract
  /*# T80_MCode.vhd:1698:50 */
  assign n5847 = ~n5846;
  /*# T80_MCode.vhd:1698:41 */
  assign n5850 = n5847 ? 4'b0110 : 4'b1110;
  /*# T80_MCode.vhd:1693:33 */
  assign n5852 = n5842 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1707:46 */
  assign n5853 = ir[3]; // extract
  /*# T80_MCode.vhd:1707:50 */
  assign n5854 = ~n5853;
  /*# T80_MCode.vhd:1707:41 */
  assign n5857 = n5854 ? 4'b0101 : 4'b1101;
  /*# T80_MCode.vhd:1703:33 */
  assign n5859 = n5842 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1712:33 */
  assign n5861 = n5842 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1689:33 */
  assign n5862 = {n5861, n5859, n5852, n5844};
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5865 = 3'b101;
      4'b0100: n5865 = 3'b101;
      4'b0010: n5865 = n1889;
      4'b0001: n5865 = n1889;
      default: n5865 = n1889;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5868 = 4'b0000;
      4'b0100: n5868 = n5857;
      4'b0010: n5868 = n5850;
      4'b0001: n5868 = 4'b1100;
      default: n5868 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5870 = 3'b000;
      4'b0100: n5870 = 3'b000;
      4'b0010: n5870 = 3'b111;
      4'b0001: n5870 = 3'b000;
      default: n5870 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5873 = 4'b0000;
      4'b0100: n5873 = 4'b0000;
      4'b0010: n5873 = 4'b0110;
      4'b0001: n5873 = 4'b0000;
      default: n5873 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5875 = n1892;
      4'b0100: n5875 = n1892;
      4'b0010: n5875 = 4'b0000;
      4'b0001: n5875 = n1892;
      default: n5875 = n1892;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5879 = 3'b111;
      4'b0100: n5879 = 3'b111;
      4'b0010: n5879 = 3'b001;
      4'b0001: n5879 = 3'b010;
      default: n5879 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5882 = 1'b0;
      4'b0100: n5882 = 1'b1;
      4'b0010: n5882 = 1'b0;
      4'b0001: n5882 = 1'b0;
      default: n5882 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5885 = 1'b1;
      4'b0100: n5885 = 1'b0;
      4'b0010: n5885 = 1'b0;
      4'b0001: n5885 = 1'b0;
      default: n5885 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  always @*
    case (n5862)
      4'b1000: n5888 = 1'b0;
      4'b0100: n5888 = 1'b1;
      4'b0010: n5888 = 1'b0;
      4'b0001: n5888 = 1'b0;
      default: n5888 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1686:25 */
  assign n5890 = ir == 8'b10100000;
  /*# T80_MCode.vhd:1686:41 */
  assign n5892 = ir == 8'b10101000;
  /*# T80_MCode.vhd:1686:41 */
  assign n5893 = n5890 | n5892;
  /*# T80_MCode.vhd:1686:54 */
  assign n5895 = ir == 8'b10110000;
  /*# T80_MCode.vhd:1686:54 */
  assign n5896 = n5893 | n5895;
  /*# T80_MCode.vhd:1686:67 */
  assign n5898 = ir == 8'b10111000;
  /*# T80_MCode.vhd:1686:67 */
  assign n5899 = n5896 | n5898;
  /*# T80_MCode.vhd:1720:38 */
  assign n5900 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1721:33 */
  assign n5902 = n5900 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1730:46 */
  assign n5904 = ir[3]; // extract
  /*# T80_MCode.vhd:1730:50 */
  assign n5905 = ~n5904;
  /*# T80_MCode.vhd:1730:41 */
  assign n5908 = n5905 ? 4'b0110 : 4'b1110;
  /*# T80_MCode.vhd:1724:33 */
  assign n5910 = n5900 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1735:33 */
  assign n5912 = n5900 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1739:33 */
  assign n5914 = n5900 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1720:33 */
  assign n5915 = {n5914, n5912, n5910, n5902};
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5918 = 3'b101;
      4'b0100: n5918 = 3'b101;
      4'b0010: n5918 = n1889;
      4'b0001: n5918 = n1889;
      default: n5918 = n1889;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5921 = 4'b0000;
      4'b0100: n5921 = 4'b0000;
      4'b0010: n5921 = n5908;
      4'b0001: n5921 = 4'b1100;
      default: n5921 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5923 = 3'b000;
      4'b0100: n5923 = 3'b000;
      4'b0010: n5923 = 3'b111;
      4'b0001: n5923 = 3'b000;
      default: n5923 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5926 = 4'b0000;
      4'b0100: n5926 = 4'b0000;
      4'b0010: n5926 = 4'b0110;
      4'b0001: n5926 = 4'b0000;
      default: n5926 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5928 = n1892;
      4'b0100: n5928 = n1892;
      4'b0010: n5928 = 4'b0111;
      4'b0001: n5928 = n1892;
      default: n5928 = n1892;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5931 = 1'b0;
      4'b0100: n5931 = 1'b0;
      4'b0010: n5931 = 1'b1;
      4'b0001: n5931 = 1'b0;
      default: n5931 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5934 = 1'b0;
      4'b0100: n5934 = 1'b0;
      4'b0010: n5934 = 1'b1;
      4'b0001: n5934 = 1'b0;
      default: n5934 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5937 = 3'b111;
      4'b0100: n5937 = 3'b111;
      4'b0010: n5937 = 3'b111;
      4'b0001: n5937 = 3'b010;
      default: n5937 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5940 = 1'b0;
      4'b0100: n5940 = 1'b1;
      4'b0010: n5940 = 1'b0;
      4'b0001: n5940 = 1'b0;
      default: n5940 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1720:33 */
  always @*
    case (n5915)
      4'b1000: n5944 = 1'b1;
      4'b0100: n5944 = 1'b1;
      4'b0010: n5944 = 1'b0;
      4'b0001: n5944 = 1'b0;
      default: n5944 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1717:25 */
  assign n5946 = ir == 8'b10100001;
  /*# T80_MCode.vhd:1717:41 */
  assign n5948 = ir == 8'b10101001;
  /*# T80_MCode.vhd:1717:41 */
  assign n5949 = n5946 | n5948;
  /*# T80_MCode.vhd:1717:54 */
  assign n5951 = ir == 8'b10110001;
  /*# T80_MCode.vhd:1717:54 */
  assign n5952 = n5949 | n5951;
  /*# T80_MCode.vhd:1717:67 */
  assign n5954 = ir == 8'b10111001;
  /*# T80_MCode.vhd:1717:67 */
  assign n5955 = n5952 | n5954;
  /*# T80_MCode.vhd:1744:25 */
  assign n5957 = ir == 8'b01000100;
  /*# T80_MCode.vhd:1744:40 */
  assign n5959 = ir == 8'b01001100;
  /*# T80_MCode.vhd:1744:40 */
  assign n5960 = n5957 | n5959;
  /*# T80_MCode.vhd:1744:51 */
  assign n5962 = ir == 8'b01010100;
  /*# T80_MCode.vhd:1744:51 */
  assign n5963 = n5960 | n5962;
  /*# T80_MCode.vhd:1744:62 */
  assign n5965 = ir == 8'b01011100;
  /*# T80_MCode.vhd:1744:62 */
  assign n5966 = n5963 | n5965;
  /*# T80_MCode.vhd:1744:73 */
  assign n5968 = ir == 8'b01100100;
  /*# T80_MCode.vhd:1744:73 */
  assign n5969 = n5966 | n5968;
  /*# T80_MCode.vhd:1744:84 */
  assign n5971 = ir == 8'b01101100;
  /*# T80_MCode.vhd:1744:84 */
  assign n5972 = n5969 | n5971;
  /*# T80_MCode.vhd:1744:95 */
  assign n5974 = ir == 8'b01110100;
  /*# T80_MCode.vhd:1744:95 */
  assign n5975 = n5972 | n5974;
  /*# T80_MCode.vhd:1744:106 */
  assign n5977 = ir == 8'b01111100;
  /*# T80_MCode.vhd:1744:106 */
  assign n5978 = n5975 | n5977;
  /*# T80_MCode.vhd:1751:25 */
  assign n5980 = ir == 8'b01000110;
  /*# T80_MCode.vhd:1751:40 */
  assign n5982 = ir == 8'b01001110;
  /*# T80_MCode.vhd:1751:40 */
  assign n5983 = n5980 | n5982;
  /*# T80_MCode.vhd:1751:51 */
  assign n5985 = ir == 8'b01100110;
  /*# T80_MCode.vhd:1751:51 */
  assign n5986 = n5983 | n5985;
  /*# T80_MCode.vhd:1751:62 */
  assign n5988 = ir == 8'b01101110;
  /*# T80_MCode.vhd:1751:62 */
  assign n5989 = n5986 | n5988;
  /*# T80_MCode.vhd:1754:25 */
  assign n5991 = ir == 8'b01010110;
  /*# T80_MCode.vhd:1754:40 */
  assign n5993 = ir == 8'b01110110;
  /*# T80_MCode.vhd:1754:40 */
  assign n5994 = n5991 | n5993;
  /*# T80_MCode.vhd:1757:25 */
  assign n5996 = ir == 8'b01011110;
  /*# T80_MCode.vhd:1757:40 */
  assign n5998 = ir == 8'b01110111;
  /*# T80_MCode.vhd:1757:40 */
  assign n5999 = n5996 | n5998;
  /*# T80_MCode.vhd:1764:38 */
  assign n6000 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1771:68 */
  assign n6002 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1771:46 */
  assign n6003 = {29'b0, n6002};  // uext
  /*# T80_MCode.vhd:1773:78 */
  assign n6004 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1772:41 */
  assign n6007 = n6003 == 31'b0000000000000000000000000000000;
  /*# T80_MCode.vhd:1772:47 */
  assign n6009 = n6003 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1772:47 */
  assign n6010 = n6007 | n6009;
  /*# T80_MCode.vhd:1772:49 */
  assign n6012 = n6003 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1772:49 */
  assign n6013 = n6010 | n6012;
  /*# T80_MCode.vhd:1771:41 */
  always @*
    case (n6013)
      1'b1: n6015 = 1'b1;
      default: n6015 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1771:41 */
  always @*
    case (n6013)
      1'b1: n6017 = n6004;
      default: n6017 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1771:41 */
  always @*
    case (n6013)
      1'b1: n6020 = 1'b0;
      default: n6020 = 1'b1;
    endcase
  /*# T80_MCode.vhd:1765:33 */
  assign n6022 = n6000 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1786:68 */
  assign n6024 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1786:46 */
  assign n6025 = {29'b0, n6024};  // uext
  /*# T80_MCode.vhd:1788:78 */
  assign n6026 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1787:41 */
  assign n6029 = n6025 == 31'b0000000000000000000000000000000;
  /*# T80_MCode.vhd:1787:47 */
  assign n6031 = n6025 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1787:47 */
  assign n6032 = n6029 | n6031;
  /*# T80_MCode.vhd:1787:49 */
  assign n6034 = n6025 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1787:49 */
  assign n6035 = n6032 | n6034;
  /*# T80_MCode.vhd:1786:41 */
  always @*
    case (n6035)
      1'b1: n6037 = 1'b0;
      default: n6037 = 1'b1;
    endcase
  /*# T80_MCode.vhd:1786:41 */
  always @*
    case (n6035)
      1'b1: n6039 = n6026;
      default: n6039 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1786:41 */
  always @*
    case (n6035)
      1'b1: n6042 = 1'b0;
      default: n6042 = 1'b1;
    endcase
  /*# T80_MCode.vhd:1780:33 */
  assign n6044 = n6000 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1764:33 */
  assign n6045 = {n6044, n6022};
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6047 = n1889;
      2'b01: n6047 = 3'b100;
      default: n6047 = n1889;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6051 = 1'b1;
      2'b01: n6051 = 1'b1;
      default: n6051 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6053 = 3'b100;
      2'b01: n6053 = 3'b101;
      default: n6053 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6055 = n6037;
      2'b01: n6055 = n6015;
      default: n6055 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6057 = n6039;
      2'b01: n6057 = n6017;
      default: n6057 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6059 = n6042;
      2'b01: n6059 = n6020;
      default: n6059 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6062 = 4'b0001;
      2'b01: n6062 = 4'b0001;
      default: n6062 = n1892;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6066 = 1'b1;
      2'b01: n6066 = 1'b1;
      default: n6066 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6069 = 2'b00;
      2'b01: n6069 = 2'b11;
      default: n6069 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1764:33 */
  always @*
    case (n6045)
      2'b10: n6073 = 1'b1;
      2'b01: n6073 = 1'b1;
      default: n6073 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1761:25 */
  assign n6075 = ir == 8'b01001010;
  /*# T80_MCode.vhd:1761:40 */
  assign n6077 = ir == 8'b01011010;
  /*# T80_MCode.vhd:1761:40 */
  assign n6078 = n6075 | n6077;
  /*# T80_MCode.vhd:1761:51 */
  assign n6080 = ir == 8'b01101010;
  /*# T80_MCode.vhd:1761:51 */
  assign n6081 = n6078 | n6080;
  /*# T80_MCode.vhd:1761:62 */
  assign n6083 = ir == 8'b01111010;
  /*# T80_MCode.vhd:1761:62 */
  assign n6084 = n6081 | n6083;
  /*# T80_MCode.vhd:1798:38 */
  assign n6085 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1805:68 */
  assign n6087 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1805:46 */
  assign n6088 = {29'b0, n6087};  // uext
  /*# T80_MCode.vhd:1807:78 */
  assign n6089 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1806:41 */
  assign n6092 = n6088 == 31'b0000000000000000000000000000000;
  /*# T80_MCode.vhd:1806:47 */
  assign n6094 = n6088 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1806:47 */
  assign n6095 = n6092 | n6094;
  /*# T80_MCode.vhd:1806:49 */
  assign n6097 = n6088 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1806:49 */
  assign n6098 = n6095 | n6097;
  /*# T80_MCode.vhd:1805:41 */
  always @*
    case (n6098)
      1'b1: n6100 = 1'b1;
      default: n6100 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1805:41 */
  always @*
    case (n6098)
      1'b1: n6102 = n6089;
      default: n6102 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1805:41 */
  always @*
    case (n6098)
      1'b1: n6105 = 1'b0;
      default: n6105 = 1'b1;
    endcase
  /*# T80_MCode.vhd:1799:33 */
  assign n6107 = n6085 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1820:68 */
  assign n6109 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1820:46 */
  assign n6110 = {29'b0, n6109};  // uext
  /*# T80_MCode.vhd:1822:78 */
  assign n6111 = ir[5:4]; // extract
  /*# T80_MCode.vhd:1821:41 */
  assign n6113 = n6110 == 31'b0000000000000000000000000000000;
  /*# T80_MCode.vhd:1821:47 */
  assign n6115 = n6110 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1821:47 */
  assign n6116 = n6113 | n6115;
  /*# T80_MCode.vhd:1821:49 */
  assign n6118 = n6110 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1821:49 */
  assign n6119 = n6116 | n6118;
  /*# T80_MCode.vhd:1820:41 */
  always @*
    case (n6119)
      1'b1: n6122 = 1'b0;
      default: n6122 = 1'b1;
    endcase
  /*# T80_MCode.vhd:1820:41 */
  always @*
    case (n6119)
      1'b1: n6124 = n6111;
      default: n6124 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1820:41 */
  always @*
    case (n6119)
      1'b1: n6127 = 1'b0;
      default: n6127 = 1'b1;
    endcase
  /*# T80_MCode.vhd:1814:33 */
  assign n6129 = n6085 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1798:33 */
  assign n6130 = {n6129, n6107};
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6132 = n1889;
      2'b01: n6132 = 3'b100;
      default: n6132 = n1889;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6136 = 1'b1;
      2'b01: n6136 = 1'b1;
      default: n6136 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6138 = 3'b100;
      2'b01: n6138 = 3'b101;
      default: n6138 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6140 = n6122;
      2'b01: n6140 = n6100;
      default: n6140 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6142 = n6124;
      2'b01: n6142 = n6102;
      default: n6142 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6144 = n6127;
      2'b01: n6144 = n6105;
      default: n6144 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6147 = 4'b0011;
      2'b01: n6147 = 4'b0011;
      default: n6147 = n1892;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6151 = 1'b1;
      2'b01: n6151 = 1'b1;
      default: n6151 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6154 = 2'b00;
      2'b01: n6154 = 2'b11;
      default: n6154 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1798:33 */
  always @*
    case (n6130)
      2'b10: n6158 = 1'b1;
      2'b01: n6158 = 1'b1;
      default: n6158 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1795:25 */
  assign n6160 = ir == 8'b01000010;
  /*# T80_MCode.vhd:1795:40 */
  assign n6162 = ir == 8'b01010010;
  /*# T80_MCode.vhd:1795:40 */
  assign n6163 = n6160 | n6162;
  /*# T80_MCode.vhd:1795:51 */
  assign n6165 = ir == 8'b01100010;
  /*# T80_MCode.vhd:1795:51 */
  assign n6166 = n6163 | n6165;
  /*# T80_MCode.vhd:1795:62 */
  assign n6168 = ir == 8'b01110010;
  /*# T80_MCode.vhd:1795:62 */
  assign n6169 = n6166 | n6168;
  /*# T80_MCode.vhd:1831:38 */
  assign n6170 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1832:33 */
  assign n6172 = n6170 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1834:33 */
  assign n6176 = n6170 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1840:33 */
  assign n6178 = n6170 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1845:33 */
  assign n6180 = n6170 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1831:33 */
  assign n6181 = {n6180, n6178, n6176, n6172};
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6183 = n1889;
      4'b0100: n6183 = 3'b100;
      4'b0010: n6183 = n1889;
      4'b0001: n6183 = n1889;
      default: n6183 = n1889;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6186 = 1'b0;
      4'b0100: n6186 = 1'b0;
      4'b0010: n6186 = 1'b1;
      4'b0001: n6186 = 1'b0;
      default: n6186 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6188 = 3'b000;
      4'b0100: n6188 = 3'b000;
      4'b0010: n6188 = 3'b111;
      4'b0001: n6188 = 3'b000;
      default: n6188 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6190 = 3'b000;
      4'b0100: n6190 = 3'b000;
      4'b0010: n6190 = 3'b110;
      4'b0001: n6190 = 3'b000;
      default: n6190 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6192 = n1892;
      4'b0100: n6192 = n1892;
      4'b0010: n6192 = 4'b1101;
      4'b0001: n6192 = n1892;
      default: n6192 = n1892;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6195 = 1'b0;
      4'b0100: n6195 = 1'b0;
      4'b0010: n6195 = 1'b1;
      4'b0001: n6195 = 1'b0;
      default: n6195 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6199 = 3'b111;
      4'b0100: n6199 = 3'b010;
      4'b0010: n6199 = 3'b111;
      4'b0001: n6199 = 3'b010;
      default: n6199 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6202 = 1'b0;
      4'b0100: n6202 = 1'b1;
      4'b0010: n6202 = 1'b0;
      4'b0001: n6202 = 1'b0;
      default: n6202 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6205 = 1'b0;
      4'b0100: n6205 = 1'b1;
      4'b0010: n6205 = 1'b0;
      4'b0001: n6205 = 1'b0;
      default: n6205 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1831:33 */
  always @*
    case (n6181)
      4'b1000: n6208 = 1'b1;
      4'b0100: n6208 = 1'b0;
      4'b0010: n6208 = 1'b0;
      4'b0001: n6208 = 1'b0;
      default: n6208 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1828:25 */
  assign n6210 = ir == 8'b01101111;
  /*# T80_MCode.vhd:1852:38 */
  assign n6211 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1853:33 */
  assign n6213 = n6211 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1855:33 */
  assign n6217 = n6211 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1861:33 */
  assign n6219 = n6211 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1866:33 */
  assign n6221 = n6211 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1852:33 */
  assign n6222 = {n6221, n6219, n6217, n6213};
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6224 = n1889;
      4'b0100: n6224 = 3'b100;
      4'b0010: n6224 = n1889;
      4'b0001: n6224 = n1889;
      default: n6224 = n1889;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6227 = 1'b0;
      4'b0100: n6227 = 1'b0;
      4'b0010: n6227 = 1'b1;
      4'b0001: n6227 = 1'b0;
      default: n6227 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6229 = 3'b000;
      4'b0100: n6229 = 3'b000;
      4'b0010: n6229 = 3'b111;
      4'b0001: n6229 = 3'b000;
      default: n6229 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6231 = 3'b000;
      4'b0100: n6231 = 3'b000;
      4'b0010: n6231 = 3'b110;
      4'b0001: n6231 = 3'b000;
      default: n6231 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6233 = n1892;
      4'b0100: n6233 = n1892;
      4'b0010: n6233 = 4'b1110;
      4'b0001: n6233 = n1892;
      default: n6233 = n1892;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6236 = 1'b0;
      4'b0100: n6236 = 1'b0;
      4'b0010: n6236 = 1'b1;
      4'b0001: n6236 = 1'b0;
      default: n6236 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6240 = 3'b111;
      4'b0100: n6240 = 3'b010;
      4'b0010: n6240 = 3'b111;
      4'b0001: n6240 = 3'b010;
      default: n6240 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6243 = 1'b0;
      4'b0100: n6243 = 1'b1;
      4'b0010: n6243 = 1'b0;
      4'b0001: n6243 = 1'b0;
      default: n6243 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6246 = 1'b0;
      4'b0100: n6246 = 1'b1;
      4'b0010: n6246 = 1'b0;
      4'b0001: n6246 = 1'b0;
      default: n6246 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1852:33 */
  always @*
    case (n6222)
      4'b1000: n6249 = 1'b1;
      4'b0100: n6249 = 1'b0;
      4'b0010: n6249 = 1'b0;
      4'b0001: n6249 = 1'b0;
      default: n6249 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1849:25 */
  assign n6251 = ir == 8'b01100111;
  /*# T80_MCode.vhd:1873:38 */
  assign n6252 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1874:33 */
  assign n6254 = n6252 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1876:33 */
  assign n6256 = n6252 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1880:33 */
  assign n6258 = n6252 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1873:33 */
  assign n6259 = {n6258, n6256, n6254};
  /*# T80_MCode.vhd:1873:33 */
  always @*
    case (n6259)
      3'b100: n6263 = 4'b0111;
      3'b010: n6263 = 4'b0111;
      3'b001: n6263 = 4'b0000;
      default: n6263 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1873:33 */
  always @*
    case (n6259)
      3'b100: n6267 = 3'b111;
      3'b010: n6267 = 3'b101;
      3'b001: n6267 = 3'b101;
      default: n6267 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1873:33 */
  always @*
    case (n6259)
      3'b100: n6270 = 1'b1;
      3'b010: n6270 = 1'b0;
      3'b001: n6270 = 1'b0;
      default: n6270 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1873:33 */
  always @*
    case (n6259)
      3'b100: n6273 = 1'b0;
      3'b010: n6273 = 1'b1;
      3'b001: n6273 = 1'b0;
      default: n6273 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1873:33 */
  always @*
    case (n6259)
      3'b100: n6276 = 1'b1;
      3'b010: n6276 = 1'b0;
      3'b001: n6276 = 1'b0;
      default: n6276 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1873:33 */
  always @*
    case (n6259)
      3'b100: n6279 = 1'b1;
      3'b010: n6279 = 1'b0;
      3'b001: n6279 = 1'b0;
      default: n6279 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1870:25 */
  assign n6281 = ir == 8'b01000101;
  /*# T80_MCode.vhd:1870:40 */
  assign n6283 = ir == 8'b01001101;
  /*# T80_MCode.vhd:1870:40 */
  assign n6284 = n6281 | n6283;
  /*# T80_MCode.vhd:1870:51 */
  assign n6286 = ir == 8'b01010101;
  /*# T80_MCode.vhd:1870:51 */
  assign n6287 = n6284 | n6286;
  /*# T80_MCode.vhd:1870:62 */
  assign n6289 = ir == 8'b01011101;
  /*# T80_MCode.vhd:1870:62 */
  assign n6290 = n6287 | n6289;
  /*# T80_MCode.vhd:1870:73 */
  assign n6292 = ir == 8'b01100101;
  /*# T80_MCode.vhd:1870:73 */
  assign n6293 = n6290 | n6292;
  /*# T80_MCode.vhd:1870:84 */
  assign n6295 = ir == 8'b01101101;
  /*# T80_MCode.vhd:1870:84 */
  assign n6296 = n6293 | n6295;
  /*# T80_MCode.vhd:1870:95 */
  assign n6298 = ir == 8'b01110101;
  /*# T80_MCode.vhd:1870:95 */
  assign n6299 = n6296 | n6298;
  /*# T80_MCode.vhd:1870:106 */
  assign n6301 = ir == 8'b01111101;
  /*# T80_MCode.vhd:1870:106 */
  assign n6302 = n6299 | n6301;
  /*# T80_MCode.vhd:1890:38 */
  assign n6303 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1891:33 */
  assign n6305 = n6303 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1896:46 */
  assign n6306 = ir[5:3]; // extract
  /*# T80_MCode.vhd:1896:59 */
  assign n6308 = n6306 != 3'b110;
  /*# T80_MCode.vhd:1898:78 */
  assign n6309 = ir[5:3]; // extract
  /*# T80_MCode.vhd:1896:41 */
  assign n6312 = n6308 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1896:41 */
  assign n6314 = n6308 ? n6309 : 3'b000;
  /*# T80_MCode.vhd:1894:33 */
  assign n6316 = n6303 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1890:33 */
  assign n6317 = {n6316, n6305};
  /*# T80_MCode.vhd:1890:33 */
  always @*
    case (n6317)
      2'b10: n6319 = n6312;
      2'b01: n6319 = 1'b0;
      default: n6319 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1890:33 */
  always @*
    case (n6317)
      2'b10: n6321 = n6314;
      2'b01: n6321 = 3'b000;
      default: n6321 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1890:33 */
  always @*
    case (n6317)
      2'b10: n6324 = 3'b111;
      2'b01: n6324 = 3'b000;
      default: n6324 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1890:33 */
  always @*
    case (n6317)
      2'b10: n6327 = 1'b1;
      2'b01: n6327 = 1'b0;
      default: n6327 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1890:33 */
  always @*
    case (n6317)
      2'b10: n6330 = 1'b1;
      2'b01: n6330 = 1'b0;
      default: n6330 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1890:33 */
  always @*
    case (n6317)
      2'b10: n6333 = 2'b00;
      2'b01: n6333 = 2'b01;
      default: n6333 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1887:25 */
  assign n6335 = ir == 8'b01000000;
  /*# T80_MCode.vhd:1887:40 */
  assign n6337 = ir == 8'b01001000;
  /*# T80_MCode.vhd:1887:40 */
  assign n6338 = n6335 | n6337;
  /*# T80_MCode.vhd:1887:51 */
  assign n6340 = ir == 8'b01010000;
  /*# T80_MCode.vhd:1887:51 */
  assign n6341 = n6338 | n6340;
  /*# T80_MCode.vhd:1887:62 */
  assign n6343 = ir == 8'b01011000;
  /*# T80_MCode.vhd:1887:62 */
  assign n6344 = n6341 | n6343;
  /*# T80_MCode.vhd:1887:73 */
  assign n6346 = ir == 8'b01100000;
  /*# T80_MCode.vhd:1887:73 */
  assign n6347 = n6344 | n6346;
  /*# T80_MCode.vhd:1887:84 */
  assign n6349 = ir == 8'b01101000;
  /*# T80_MCode.vhd:1887:84 */
  assign n6350 = n6347 | n6349;
  /*# T80_MCode.vhd:1887:95 */
  assign n6352 = ir == 8'b01110000;
  /*# T80_MCode.vhd:1887:95 */
  assign n6353 = n6350 | n6352;
  /*# T80_MCode.vhd:1887:106 */
  assign n6355 = ir == 8'b01111000;
  /*# T80_MCode.vhd:1887:106 */
  assign n6356 = n6353 | n6355;
  /*# T80_MCode.vhd:1907:38 */
  assign n6357 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1911:78 */
  assign n6358 = ir[5:3]; // extract
  /*# T80_MCode.vhd:1912:46 */
  assign n6359 = ir[5:3]; // extract
  /*# T80_MCode.vhd:1912:59 */
  assign n6361 = n6359 == 3'b110;
  /*# T80_MCode.vhd:1912:41 */
  assign n6364 = n6361 ? 1'b1 : 1'b0;
  /*# T80_MCode.vhd:1908:33 */
  assign n6366 = n6357 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1915:33 */
  assign n6368 = n6357 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1907:33 */
  assign n6369 = {n6368, n6366};
  /*# T80_MCode.vhd:1907:33 */
  always @*
    case (n6369)
      2'b10: n6371 = 3'b000;
      2'b01: n6371 = n6358;
      default: n6371 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1907:33 */
  always @*
    case (n6369)
      2'b10: n6373 = 1'b0;
      2'b01: n6373 = n6364;
      default: n6373 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1907:33 */
  always @*
    case (n6369)
      2'b10: n6376 = 3'b111;
      2'b01: n6376 = 3'b000;
      default: n6376 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1907:33 */
  always @*
    case (n6369)
      2'b10: n6379 = 1'b1;
      2'b01: n6379 = 1'b0;
      default: n6379 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1907:33 */
  always @*
    case (n6369)
      2'b10: n6382 = 2'b00;
      2'b01: n6382 = 2'b01;
      default: n6382 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1907:33 */
  always @*
    case (n6369)
      2'b10: n6385 = 1'b1;
      2'b01: n6385 = 1'b0;
      default: n6385 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1903:25 */
  assign n6387 = ir == 8'b01000001;
  /*# T80_MCode.vhd:1903:40 */
  assign n6389 = ir == 8'b01001001;
  /*# T80_MCode.vhd:1903:40 */
  assign n6390 = n6387 | n6389;
  /*# T80_MCode.vhd:1903:51 */
  assign n6392 = ir == 8'b01010001;
  /*# T80_MCode.vhd:1903:51 */
  assign n6393 = n6390 | n6392;
  /*# T80_MCode.vhd:1903:62 */
  assign n6395 = ir == 8'b01011001;
  /*# T80_MCode.vhd:1903:62 */
  assign n6396 = n6393 | n6395;
  /*# T80_MCode.vhd:1903:73 */
  assign n6398 = ir == 8'b01100001;
  /*# T80_MCode.vhd:1903:73 */
  assign n6399 = n6396 | n6398;
  /*# T80_MCode.vhd:1903:84 */
  assign n6401 = ir == 8'b01101001;
  /*# T80_MCode.vhd:1903:84 */
  assign n6402 = n6399 | n6401;
  /*# T80_MCode.vhd:1903:95 */
  assign n6404 = ir == 8'b01110001;
  /*# T80_MCode.vhd:1903:95 */
  assign n6405 = n6402 | n6404;
  /*# T80_MCode.vhd:1903:106 */
  assign n6407 = ir == 8'b01111001;
  /*# T80_MCode.vhd:1903:106 */
  assign n6408 = n6405 | n6407;
  /*# T80_MCode.vhd:1923:38 */
  assign n6409 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1933:59 */
  assign n6410 = ir[3]; // extract
  /*# T80_MCode.vhd:1924:33 */
  assign n6412 = n6409 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1934:33 */
  assign n6414 = n6409 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1939:46 */
  assign n6415 = ir[3]; // extract
  /*# T80_MCode.vhd:1939:50 */
  assign n6416 = ~n6415;
  /*# T80_MCode.vhd:1939:41 */
  assign n6419 = n6416 ? 4'b0110 : 4'b1110;
  /*# T80_MCode.vhd:1938:33 */
  assign n6421 = n6409 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1946:33 */
  assign n6423 = n6409 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1923:33 */
  assign n6424 = {n6423, n6421, n6414, n6412};
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6427 = 3'b101;
      4'b0100: n6427 = n1889;
      4'b0010: n6427 = n1889;
      4'b0001: n6427 = 3'b101;
      default: n6427 = n1889;
    endcase
  /*# T80_MCode.vhd:1939:41 */
  assign n6428 = n6419[2:0]; // extract
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6430 = 3'b000;
      4'b0100: n6430 = n6428;
      4'b0010: n6430 = 3'b000;
      4'b0001: n6430 = 3'b000;
      default: n6430 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1939:41 */
  assign n6431 = n6419[3]; // extract
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6433 = 1'b0;
      4'b0100: n6433 = n6431;
      4'b0010: n6433 = 1'b0;
      4'b0001: n6433 = n6410;
      default: n6433 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6436 = 1'b0;
      4'b0100: n6436 = 1'b0;
      4'b0010: n6436 = 1'b0;
      4'b0001: n6436 = 1'b1;
      default: n6436 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6439 = 4'b0000;
      4'b0100: n6439 = 4'b0000;
      4'b0010: n6439 = 4'b0000;
      4'b0001: n6439 = 4'b0000;
      default: n6439 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6443 = 4'b0000;
      4'b0100: n6443 = 4'b0000;
      4'b0010: n6443 = 4'b0110;
      4'b0001: n6443 = 4'b1010;
      default: n6443 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6445 = n1892;
      4'b0100: n6445 = n1892;
      4'b0010: n6445 = n1892;
      4'b0001: n6445 = 4'b0010;
      default: n6445 = n1892;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6448 = 1'b0;
      4'b0100: n6448 = 1'b0;
      4'b0010: n6448 = 1'b0;
      4'b0001: n6448 = 1'b1;
      default: n6448 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6452 = 3'b111;
      4'b0100: n6452 = 3'b111;
      4'b0010: n6452 = 3'b010;
      4'b0001: n6452 = 3'b000;
      default: n6452 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6455 = 1'b0;
      4'b0100: n6455 = 1'b0;
      4'b0010: n6455 = 1'b1;
      4'b0001: n6455 = 1'b0;
      default: n6455 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6458 = 1'b0;
      4'b0100: n6458 = 1'b1;
      4'b0010: n6458 = 1'b0;
      4'b0001: n6458 = 1'b0;
      default: n6458 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6461 = 2'b00;
      4'b0100: n6461 = 2'b00;
      4'b0010: n6461 = 2'b00;
      4'b0001: n6461 = 2'b11;
      default: n6461 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6464 = 1'b1;
      4'b0100: n6464 = 1'b0;
      4'b0010: n6464 = 1'b0;
      4'b0001: n6464 = 1'b0;
      default: n6464 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  always @*
    case (n6424)
      4'b1000: n6467 = 1'b0;
      4'b0100: n6467 = 1'b1;
      4'b0010: n6467 = 1'b0;
      4'b0001: n6467 = 1'b0;
      default: n6467 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1920:25 */
  assign n6469 = ir == 8'b10100010;
  /*# T80_MCode.vhd:1920:41 */
  assign n6471 = ir == 8'b10101010;
  /*# T80_MCode.vhd:1920:41 */
  assign n6472 = n6469 | n6471;
  /*# T80_MCode.vhd:1920:54 */
  assign n6474 = ir == 8'b10110010;
  /*# T80_MCode.vhd:1920:54 */
  assign n6475 = n6472 | n6474;
  /*# T80_MCode.vhd:1920:67 */
  assign n6477 = ir == 8'b10111010;
  /*# T80_MCode.vhd:1920:67 */
  assign n6478 = n6475 | n6477;
  /*# T80_MCode.vhd:1954:38 */
  assign n6479 = {28'b0, mcycle};  // uext
  /*# T80_MCode.vhd:1955:33 */
  assign n6481 = n6479 == 31'b0000000000000000000000000000001;
  /*# T80_MCode.vhd:1967:59 */
  assign n6482 = ir[3]; // extract
  /*# T80_MCode.vhd:1963:33 */
  assign n6484 = n6479 == 31'b0000000000000000000000000000010;
  /*# T80_MCode.vhd:1969:46 */
  assign n6485 = ir[3]; // extract
  /*# T80_MCode.vhd:1969:50 */
  assign n6486 = ~n6485;
  /*# T80_MCode.vhd:1969:41 */
  assign n6489 = n6486 ? 4'b0110 : 4'b1110;
  /*# T80_MCode.vhd:1968:33 */
  assign n6491 = n6479 == 31'b0000000000000000000000000000011;
  /*# T80_MCode.vhd:1977:33 */
  assign n6493 = n6479 == 31'b0000000000000000000000000000100;
  /*# T80_MCode.vhd:1954:33 */
  assign n6494 = {n6493, n6491, n6484, n6481};
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6497 = 3'b101;
      4'b0100: n6497 = n1889;
      4'b0010: n6497 = n1889;
      4'b0001: n6497 = 3'b101;
      default: n6497 = n1889;
    endcase
  /*# T80_MCode.vhd:1969:41 */
  assign n6498 = n6489[2:0]; // extract
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6500 = 3'b000;
      4'b0100: n6500 = n6498;
      4'b0010: n6500 = 3'b000;
      4'b0001: n6500 = 3'b000;
      default: n6500 = 3'b000;
    endcase
  /*# T80_MCode.vhd:1969:41 */
  assign n6501 = n6489[3]; // extract
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6503 = 1'b0;
      4'b0100: n6503 = n6501;
      4'b0010: n6503 = n6482;
      4'b0001: n6503 = 1'b0;
      default: n6503 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6506 = 1'b0;
      4'b0100: n6506 = 1'b0;
      4'b0010: n6506 = 1'b0;
      4'b0001: n6506 = 1'b1;
      default: n6506 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6509 = 4'b0000;
      4'b0100: n6509 = 4'b0000;
      4'b0010: n6509 = 4'b0000;
      4'b0001: n6509 = 4'b0000;
      default: n6509 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6513 = 4'b0000;
      4'b0100: n6513 = 4'b0000;
      4'b0010: n6513 = 4'b0110;
      4'b0001: n6513 = 4'b1010;
      default: n6513 = 4'b0000;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6515 = n1892;
      4'b0100: n6515 = n1892;
      4'b0010: n6515 = n1892;
      4'b0001: n6515 = 4'b0010;
      default: n6515 = n1892;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6518 = 1'b0;
      4'b0100: n6518 = 1'b0;
      4'b0010: n6518 = 1'b0;
      4'b0001: n6518 = 1'b1;
      default: n6518 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6522 = 3'b111;
      4'b0100: n6522 = 3'b111;
      4'b0010: n6522 = 3'b000;
      4'b0001: n6522 = 3'b010;
      default: n6522 = 3'b111;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6525 = 1'b0;
      4'b0100: n6525 = 1'b1;
      4'b0010: n6525 = 1'b0;
      4'b0001: n6525 = 1'b0;
      default: n6525 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6528 = 1'b0;
      4'b0100: n6528 = 1'b1;
      4'b0010: n6528 = 1'b0;
      4'b0001: n6528 = 1'b0;
      default: n6528 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6531 = 2'b00;
      4'b0100: n6531 = 2'b00;
      4'b0010: n6531 = 2'b11;
      4'b0001: n6531 = 2'b00;
      default: n6531 = 2'b00;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6534 = 1'b1;
      4'b0100: n6534 = 1'b0;
      4'b0010: n6534 = 1'b0;
      4'b0001: n6534 = 1'b0;
      default: n6534 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1954:33 */
  always @*
    case (n6494)
      4'b1000: n6537 = 1'b0;
      4'b0100: n6537 = 1'b1;
      4'b0010: n6537 = 1'b0;
      4'b0001: n6537 = 1'b0;
      default: n6537 = 1'b0;
    endcase
  /*# T80_MCode.vhd:1951:25 */
  assign n6539 = ir == 8'b10100011;
  /*# T80_MCode.vhd:1951:41 */
  assign n6541 = ir == 8'b10101011;
  /*# T80_MCode.vhd:1951:41 */
  assign n6542 = n6539 | n6541;
  /*# T80_MCode.vhd:1951:54 */
  assign n6544 = ir == 8'b10110011;
  /*# T80_MCode.vhd:1951:54 */
  assign n6545 = n6542 | n6544;
  /*# T80_MCode.vhd:1951:67 */
  assign n6547 = ir == 8'b10111011;
  /*# T80_MCode.vhd:1951:67 */
  assign n6548 = n6545 | n6547;
  /*# T80_MCode.vhd:1573:25 */
  assign n6549 = {n6548, n6478, n6408, n6356, n6302, n6251, n6210, n6169, n6084, n5999, n5994, n5989, n5978, n5955, n5899, n5841, n5779, n5711, n5709, n5707, n5705, n5703, n5698};
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6565 = 3'b100;
      23'b01000000000000000000000: n6565 = 3'b100;
      23'b00100000000000000000000: n6565 = 3'b010;
      23'b00010000000000000000000: n6565 = 3'b010;
      23'b00001000000000000000000: n6565 = 3'b011;
      23'b00000100000000000000000: n6565 = 3'b100;
      23'b00000010000000000000000: n6565 = 3'b100;
      23'b00000001000000000000000: n6565 = 3'b011;
      23'b00000000100000000000000: n6565 = 3'b011;
      23'b00000000010000000000000: n6565 = 3'b001;
      23'b00000000001000000000000: n6565 = 3'b001;
      23'b00000000000100000000000: n6565 = 3'b001;
      23'b00000000000010000000000: n6565 = 3'b001;
      23'b00000000000001000000000: n6565 = 3'b100;
      23'b00000000000000100000000: n6565 = 3'b100;
      23'b00000000000000010000000: n6565 = 3'b101;
      23'b00000000000000001000000: n6565 = 3'b101;
      23'b00000000000000000100000: n6565 = 3'b001;
      23'b00000000000000000010000: n6565 = 3'b001;
      23'b00000000000000000001000: n6565 = 3'b001;
      23'b00000000000000000000100: n6565 = 3'b001;
      23'b00000000000000000000010: n6565 = 3'b001;
      23'b00000000000000000000001: n6565 = 3'b001;
      default: n6565 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6571 = n6497;
      23'b01000000000000000000000: n6571 = n6427;
      23'b00100000000000000000000: n6571 = n1889;
      23'b00010000000000000000000: n6571 = n1889;
      23'b00001000000000000000000: n6571 = n1889;
      23'b00000100000000000000000: n6571 = n6224;
      23'b00000010000000000000000: n6571 = n6183;
      23'b00000001000000000000000: n6571 = n6132;
      23'b00000000100000000000000: n6571 = n6047;
      23'b00000000010000000000000: n6571 = n1889;
      23'b00000000001000000000000: n6571 = n1889;
      23'b00000000000100000000000: n6571 = n1889;
      23'b00000000000010000000000: n6571 = n1889;
      23'b00000000000001000000000: n6571 = n5918;
      23'b00000000000000100000000: n6571 = n5865;
      23'b00000000000000010000000: n6571 = n1889;
      23'b00000000000000001000000: n6571 = n1889;
      23'b00000000000000000100000: n6571 = 3'b101;
      23'b00000000000000000010000: n6571 = 3'b101;
      23'b00000000000000000001000: n6571 = 3'b101;
      23'b00000000000000000000100: n6571 = 3'b101;
      23'b00000000000000000000010: n6571 = n1889;
      23'b00000000000000000000001: n6571 = n1889;
      default: n6571 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6574 = 1'b0;
      23'b01000000000000000000000: n6574 = 1'b0;
      23'b00100000000000000000000: n6574 = 1'b0;
      23'b00010000000000000000000: n6574 = 1'b0;
      23'b00001000000000000000000: n6574 = 1'b0;
      23'b00000100000000000000000: n6574 = 1'b0;
      23'b00000010000000000000000: n6574 = 1'b0;
      23'b00000001000000000000000: n6574 = 1'b0;
      23'b00000000100000000000000: n6574 = 1'b0;
      23'b00000000010000000000000: n6574 = 1'b0;
      23'b00000000001000000000000: n6574 = 1'b0;
      23'b00000000000100000000000: n6574 = 1'b0;
      23'b00000000000010000000000: n6574 = 1'b0;
      23'b00000000000001000000000: n6574 = 1'b0;
      23'b00000000000000100000000: n6574 = 1'b0;
      23'b00000000000000010000000: n6574 = n5811;
      23'b00000000000000001000000: n6574 = n5747;
      23'b00000000000000000100000: n6574 = 1'b0;
      23'b00000000000000000010000: n6574 = 1'b0;
      23'b00000000000000000001000: n6574 = 1'b0;
      23'b00000000000000000000100: n6574 = 1'b0;
      23'b00000000000000000000010: n6574 = 1'b0;
      23'b00000000000000000000001: n6574 = 1'b0;
      default: n6574 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6577 = 1'b0;
      23'b01000000000000000000000: n6577 = 1'b0;
      23'b00100000000000000000000: n6577 = 1'b0;
      23'b00010000000000000000000: n6577 = 1'b0;
      23'b00001000000000000000000: n6577 = 1'b0;
      23'b00000100000000000000000: n6577 = 1'b0;
      23'b00000010000000000000000: n6577 = 1'b0;
      23'b00000001000000000000000: n6577 = 1'b0;
      23'b00000000100000000000000: n6577 = 1'b0;
      23'b00000000010000000000000: n6577 = 1'b0;
      23'b00000000001000000000000: n6577 = 1'b0;
      23'b00000000000100000000000: n6577 = 1'b0;
      23'b00000000000010000000000: n6577 = 1'b0;
      23'b00000000000001000000000: n6577 = 1'b0;
      23'b00000000000000100000000: n6577 = 1'b0;
      23'b00000000000000010000000: n6577 = n5814;
      23'b00000000000000001000000: n6577 = n5750;
      23'b00000000000000000100000: n6577 = 1'b0;
      23'b00000000000000000010000: n6577 = 1'b0;
      23'b00000000000000000001000: n6577 = 1'b0;
      23'b00000000000000000000100: n6577 = 1'b0;
      23'b00000000000000000000010: n6577 = 1'b0;
      23'b00000000000000000000001: n6577 = 1'b0;
      default: n6577 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  assign n6578 = n5868[2:0]; // extract
  /*# T80_MCode.vhd:1720:33 */
  assign n6579 = n5921[2:0]; // extract
  /*# T80_MCode.vhd:1873:33 */
  assign n6580 = n6263[2:0]; // extract
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6583 = n6500;
      23'b01000000000000000000000: n6583 = n6430;
      23'b00100000000000000000000: n6583 = 3'b000;
      23'b00010000000000000000000: n6583 = 3'b000;
      23'b00001000000000000000000: n6583 = n6580;
      23'b00000100000000000000000: n6583 = 3'b000;
      23'b00000010000000000000000: n6583 = 3'b000;
      23'b00000001000000000000000: n6583 = 3'b000;
      23'b00000000100000000000000: n6583 = 3'b000;
      23'b00000000010000000000000: n6583 = 3'b000;
      23'b00000000001000000000000: n6583 = 3'b000;
      23'b00000000000100000000000: n6583 = 3'b000;
      23'b00000000000010000000000: n6583 = 3'b000;
      23'b00000000000001000000000: n6583 = n6579;
      23'b00000000000000100000000: n6583 = n6578;
      23'b00000000000000010000000: n6583 = 3'b000;
      23'b00000000000000001000000: n6583 = 3'b000;
      23'b00000000000000000100000: n6583 = 3'b000;
      23'b00000000000000000010000: n6583 = 3'b000;
      23'b00000000000000000001000: n6583 = 3'b000;
      23'b00000000000000000000100: n6583 = 3'b000;
      23'b00000000000000000000010: n6583 = 3'b000;
      23'b00000000000000000000001: n6583 = 3'b000;
      default: n6583 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1689:33 */
  assign n6584 = n5868[3]; // extract
  /*# T80_MCode.vhd:1720:33 */
  assign n6585 = n5921[3]; // extract
  /*# T80_MCode.vhd:1873:33 */
  assign n6586 = n6263[3]; // extract
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6589 = n6503;
      23'b01000000000000000000000: n6589 = n6433;
      23'b00100000000000000000000: n6589 = 1'b0;
      23'b00010000000000000000000: n6589 = 1'b0;
      23'b00001000000000000000000: n6589 = n6586;
      23'b00000100000000000000000: n6589 = 1'b0;
      23'b00000010000000000000000: n6589 = 1'b0;
      23'b00000001000000000000000: n6589 = 1'b0;
      23'b00000000100000000000000: n6589 = 1'b0;
      23'b00000000010000000000000: n6589 = 1'b0;
      23'b00000000001000000000000: n6589 = 1'b0;
      23'b00000000000100000000000: n6589 = 1'b0;
      23'b00000000000010000000000: n6589 = 1'b0;
      23'b00000000000001000000000: n6589 = n6585;
      23'b00000000000000100000000: n6589 = n6584;
      23'b00000000000000010000000: n6589 = 1'b0;
      23'b00000000000000001000000: n6589 = 1'b0;
      23'b00000000000000000100000: n6589 = 1'b0;
      23'b00000000000000000010000: n6589 = 1'b0;
      23'b00000000000000000001000: n6589 = 1'b0;
      23'b00000000000000000000100: n6589 = 1'b0;
      23'b00000000000000000000010: n6589 = 1'b0;
      23'b00000000000000000000001: n6589 = 1'b0;
      default: n6589 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6592 = n6506;
      23'b01000000000000000000000: n6592 = n6436;
      23'b00100000000000000000000: n6592 = 1'b0;
      23'b00010000000000000000000: n6592 = n6319;
      23'b00001000000000000000000: n6592 = 1'b0;
      23'b00000100000000000000000: n6592 = n6227;
      23'b00000010000000000000000: n6592 = n6186;
      23'b00000001000000000000000: n6592 = n6136;
      23'b00000000100000000000000: n6592 = n6051;
      23'b00000000010000000000000: n6592 = 1'b0;
      23'b00000000001000000000000: n6592 = 1'b0;
      23'b00000000000100000000000: n6592 = 1'b0;
      23'b00000000000010000000000: n6592 = 1'b0;
      23'b00000000000001000000000: n6592 = 1'b0;
      23'b00000000000000100000000: n6592 = 1'b0;
      23'b00000000000000010000000: n6592 = 1'b0;
      23'b00000000000000001000000: n6592 = n5754;
      23'b00000000000000000100000: n6592 = 1'b0;
      23'b00000000000000000010000: n6592 = 1'b0;
      23'b00000000000000000001000: n6592 = 1'b0;
      23'b00000000000000000000100: n6592 = 1'b0;
      23'b00000000000000000000010: n6592 = 1'b0;
      23'b00000000000000000000001: n6592 = 1'b0;
      default: n6592 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6596 = 1'b0;
      23'b01000000000000000000000: n6596 = 1'b0;
      23'b00100000000000000000000: n6596 = 1'b0;
      23'b00010000000000000000000: n6596 = 1'b0;
      23'b00001000000000000000000: n6596 = 1'b0;
      23'b00000100000000000000000: n6596 = 1'b0;
      23'b00000010000000000000000: n6596 = 1'b0;
      23'b00000001000000000000000: n6596 = 1'b0;
      23'b00000000100000000000000: n6596 = 1'b0;
      23'b00000000010000000000000: n6596 = 1'b0;
      23'b00000000001000000000000: n6596 = 1'b0;
      23'b00000000000100000000000: n6596 = 1'b0;
      23'b00000000000010000000000: n6596 = 1'b1;
      23'b00000000000001000000000: n6596 = 1'b0;
      23'b00000000000000100000000: n6596 = 1'b0;
      23'b00000000000000010000000: n6596 = 1'b0;
      23'b00000000000000001000000: n6596 = 1'b0;
      23'b00000000000000000100000: n6596 = 1'b0;
      23'b00000000000000000010000: n6596 = 1'b0;
      23'b00000000000000000001000: n6596 = 1'b0;
      23'b00000000000000000000100: n6596 = 1'b0;
      23'b00000000000000000000010: n6596 = 1'b0;
      23'b00000000000000000000001: n6596 = 1'b0;
      default: n6596 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  assign n6598 = n6439[2:0]; // extract
  /*# T80_MCode.vhd:1954:33 */
  assign n6599 = n6509[2:0]; // extract
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6602 = n6599;
      23'b01000000000000000000000: n6602 = n6598;
      23'b00100000000000000000000: n6602 = 3'b000;
      23'b00010000000000000000000: n6602 = n6321;
      23'b00001000000000000000000: n6602 = 3'b000;
      23'b00000100000000000000000: n6602 = n6229;
      23'b00000010000000000000000: n6602 = n6188;
      23'b00000001000000000000000: n6602 = n6138;
      23'b00000000100000000000000: n6602 = n6053;
      23'b00000000010000000000000: n6602 = 3'b000;
      23'b00000000001000000000000: n6602 = 3'b000;
      23'b00000000000100000000000: n6602 = 3'b000;
      23'b00000000000010000000000: n6602 = 3'b010;
      23'b00000000000001000000000: n6602 = n5923;
      23'b00000000000000100000000: n6602 = n5870;
      23'b00000000000000010000000: n6602 = 3'b000;
      23'b00000000000000001000000: n6602 = n5756;
      23'b00000000000000000100000: n6602 = 3'b000;
      23'b00000000000000000010000: n6602 = 3'b000;
      23'b00000000000000000001000: n6602 = 3'b000;
      23'b00000000000000000000100: n6602 = 3'b000;
      23'b00000000000000000000010: n6602 = 3'b000;
      23'b00000000000000000000001: n6602 = 3'b000;
      default: n6602 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1923:33 */
  assign n6604 = n6439[3]; // extract
  /*# T80_MCode.vhd:1954:33 */
  assign n6605 = n6509[3]; // extract
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6608 = n6605;
      23'b01000000000000000000000: n6608 = n6604;
      23'b00100000000000000000000: n6608 = 1'b0;
      23'b00010000000000000000000: n6608 = 1'b0;
      23'b00001000000000000000000: n6608 = 1'b0;
      23'b00000100000000000000000: n6608 = 1'b0;
      23'b00000010000000000000000: n6608 = 1'b0;
      23'b00000001000000000000000: n6608 = 1'b0;
      23'b00000000100000000000000: n6608 = 1'b0;
      23'b00000000010000000000000: n6608 = 1'b0;
      23'b00000000001000000000000: n6608 = 1'b0;
      23'b00000000000100000000000: n6608 = 1'b0;
      23'b00000000000010000000000: n6608 = 1'b1;
      23'b00000000000001000000000: n6608 = 1'b0;
      23'b00000000000000100000000: n6608 = 1'b0;
      23'b00000000000000010000000: n6608 = 1'b0;
      23'b00000000000000001000000: n6608 = n5758;
      23'b00000000000000000100000: n6608 = 1'b0;
      23'b00000000000000000010000: n6608 = 1'b0;
      23'b00000000000000000001000: n6608 = 1'b0;
      23'b00000000000000000000100: n6608 = 1'b0;
      23'b00000000000000000000010: n6608 = 1'b0;
      23'b00000000000000000000001: n6608 = 1'b0;
      default: n6608 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  assign n6609 = n5816[0]; // extract
  /*# T80_MCode.vhd:1689:33 */
  assign n6610 = n5873[0]; // extract
  /*# T80_MCode.vhd:1720:33 */
  assign n6611 = n5926[0]; // extract
  /*# T80_MCode.vhd:1831:33 */
  assign n6613 = n6190[0]; // extract
  /*# T80_MCode.vhd:1852:33 */
  assign n6614 = n6231[0]; // extract
  /*# T80_MCode.vhd:1907:33 */
  assign n6615 = n6371[0]; // extract
  /*# T80_MCode.vhd:1923:33 */
  assign n6616 = n6443[0]; // extract
  /*# T80_MCode.vhd:1954:33 */
  assign n6617 = n6513[0]; // extract
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6620 = n6617;
      23'b01000000000000000000000: n6620 = n6616;
      23'b00100000000000000000000: n6620 = n6615;
      23'b00010000000000000000000: n6620 = 1'b0;
      23'b00001000000000000000000: n6620 = 1'b0;
      23'b00000100000000000000000: n6620 = n6614;
      23'b00000010000000000000000: n6620 = n6613;
      23'b00000001000000000000000: n6620 = n6140;
      23'b00000000100000000000000: n6620 = n6055;
      23'b00000000010000000000000: n6620 = 1'b0;
      23'b00000000001000000000000: n6620 = 1'b0;
      23'b00000000000100000000000: n6620 = 1'b0;
      23'b00000000000010000000000: n6620 = 1'b1;
      23'b00000000000001000000000: n6620 = n6611;
      23'b00000000000000100000000: n6620 = n6610;
      23'b00000000000000010000000: n6620 = n6609;
      23'b00000000000000001000000: n6620 = 1'b0;
      23'b00000000000000000100000: n6620 = 1'b0;
      23'b00000000000000000010000: n6620 = 1'b0;
      23'b00000000000000000001000: n6620 = 1'b0;
      23'b00000000000000000000100: n6620 = 1'b0;
      23'b00000000000000000000010: n6620 = 1'b0;
      23'b00000000000000000000001: n6620 = 1'b0;
      default: n6620 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  assign n6621 = n5816[2:1]; // extract
  /*# T80_MCode.vhd:1689:33 */
  assign n6622 = n5873[2:1]; // extract
  /*# T80_MCode.vhd:1720:33 */
  assign n6623 = n5926[2:1]; // extract
  /*# T80_MCode.vhd:1831:33 */
  assign n6625 = n6190[2:1]; // extract
  /*# T80_MCode.vhd:1852:33 */
  assign n6626 = n6231[2:1]; // extract
  /*# T80_MCode.vhd:1907:33 */
  assign n6627 = n6371[2:1]; // extract
  /*# T80_MCode.vhd:1923:33 */
  assign n6628 = n6443[2:1]; // extract
  /*# T80_MCode.vhd:1954:33 */
  assign n6629 = n6513[2:1]; // extract
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6632 = n6629;
      23'b01000000000000000000000: n6632 = n6628;
      23'b00100000000000000000000: n6632 = n6627;
      23'b00010000000000000000000: n6632 = 2'b00;
      23'b00001000000000000000000: n6632 = 2'b00;
      23'b00000100000000000000000: n6632 = n6626;
      23'b00000010000000000000000: n6632 = n6625;
      23'b00000001000000000000000: n6632 = n6142;
      23'b00000000100000000000000: n6632 = n6057;
      23'b00000000010000000000000: n6632 = 2'b00;
      23'b00000000001000000000000: n6632 = 2'b00;
      23'b00000000000100000000000: n6632 = 2'b00;
      23'b00000000000010000000000: n6632 = 2'b11;
      23'b00000000000001000000000: n6632 = n6623;
      23'b00000000000000100000000: n6632 = n6622;
      23'b00000000000000010000000: n6632 = n6621;
      23'b00000000000000001000000: n6632 = 2'b00;
      23'b00000000000000000100000: n6632 = 2'b00;
      23'b00000000000000000010000: n6632 = 2'b00;
      23'b00000000000000000001000: n6632 = 2'b00;
      23'b00000000000000000000100: n6632 = 2'b00;
      23'b00000000000000000000010: n6632 = 2'b00;
      23'b00000000000000000000001: n6632 = 2'b00;
      default: n6632 = 2'bX;
    endcase
  /*# T80_MCode.vhd:1656:33 */
  assign n6633 = n5816[3]; // extract
  /*# T80_MCode.vhd:1689:33 */
  assign n6634 = n5873[3]; // extract
  /*# T80_MCode.vhd:1720:33 */
  assign n6635 = n5926[3]; // extract
  /*# T80_MCode.vhd:1923:33 */
  assign n6637 = n6443[3]; // extract
  /*# T80_MCode.vhd:1954:33 */
  assign n6638 = n6513[3]; // extract
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6641 = n6638;
      23'b01000000000000000000000: n6641 = n6637;
      23'b00100000000000000000000: n6641 = n6373;
      23'b00010000000000000000000: n6641 = 1'b0;
      23'b00001000000000000000000: n6641 = 1'b0;
      23'b00000100000000000000000: n6641 = 1'b0;
      23'b00000010000000000000000: n6641 = 1'b0;
      23'b00000001000000000000000: n6641 = n6144;
      23'b00000000100000000000000: n6641 = n6059;
      23'b00000000010000000000000: n6641 = 1'b0;
      23'b00000000001000000000000: n6641 = 1'b0;
      23'b00000000000100000000000: n6641 = 1'b0;
      23'b00000000000010000000000: n6641 = 1'b0;
      23'b00000000000001000000000: n6641 = n6635;
      23'b00000000000000100000000: n6641 = n6634;
      23'b00000000000000010000000: n6641 = n6633;
      23'b00000000000000001000000: n6641 = 1'b0;
      23'b00000000000000000100000: n6641 = 1'b0;
      23'b00000000000000000010000: n6641 = 1'b0;
      23'b00000000000000000001000: n6641 = 1'b0;
      23'b00000000000000000000100: n6641 = 1'b0;
      23'b00000000000000000000010: n6641 = 1'b0;
      23'b00000000000000000000001: n6641 = 1'b0;
      default: n6641 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6644 = n6515;
      23'b01000000000000000000000: n6644 = n6445;
      23'b00100000000000000000000: n6644 = n1892;
      23'b00010000000000000000000: n6644 = n1892;
      23'b00001000000000000000000: n6644 = n1892;
      23'b00000100000000000000000: n6644 = n6233;
      23'b00000010000000000000000: n6644 = n6192;
      23'b00000001000000000000000: n6644 = n6147;
      23'b00000000100000000000000: n6644 = n6062;
      23'b00000000010000000000000: n6644 = n1892;
      23'b00000000001000000000000: n6644 = n1892;
      23'b00000000000100000000000: n6644 = n1892;
      23'b00000000000010000000000: n6644 = 4'b0010;
      23'b00000000000001000000000: n6644 = n5928;
      23'b00000000000000100000000: n6644 = n5875;
      23'b00000000000000010000000: n6644 = n1892;
      23'b00000000000000001000000: n6644 = n1892;
      23'b00000000000000000100000: n6644 = n1892;
      23'b00000000000000000010000: n6644 = n1892;
      23'b00000000000000000001000: n6644 = n1892;
      23'b00000000000000000000100: n6644 = n1892;
      23'b00000000000000000000010: n6644 = n1892;
      23'b00000000000000000000001: n6644 = n1892;
      default: n6644 = 4'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6648 = n6518;
      23'b01000000000000000000000: n6648 = n6448;
      23'b00100000000000000000000: n6648 = 1'b0;
      23'b00010000000000000000000: n6648 = 1'b0;
      23'b00001000000000000000000: n6648 = 1'b0;
      23'b00000100000000000000000: n6648 = n6236;
      23'b00000010000000000000000: n6648 = n6195;
      23'b00000001000000000000000: n6648 = n6151;
      23'b00000000100000000000000: n6648 = n6066;
      23'b00000000010000000000000: n6648 = 1'b0;
      23'b00000000001000000000000: n6648 = 1'b0;
      23'b00000000000100000000000: n6648 = 1'b0;
      23'b00000000000010000000000: n6648 = 1'b1;
      23'b00000000000001000000000: n6648 = n5931;
      23'b00000000000000100000000: n6648 = 1'b0;
      23'b00000000000000010000000: n6648 = 1'b0;
      23'b00000000000000001000000: n6648 = 1'b0;
      23'b00000000000000000100000: n6648 = 1'b0;
      23'b00000000000000000010000: n6648 = 1'b0;
      23'b00000000000000000001000: n6648 = 1'b0;
      23'b00000000000000000000100: n6648 = 1'b0;
      23'b00000000000000000000010: n6648 = 1'b0;
      23'b00000000000000000000001: n6648 = 1'b0;
      default: n6648 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6651 = 1'b0;
      23'b01000000000000000000000: n6651 = 1'b0;
      23'b00100000000000000000000: n6651 = 1'b0;
      23'b00010000000000000000000: n6651 = 1'b0;
      23'b00001000000000000000000: n6651 = 1'b0;
      23'b00000100000000000000000: n6651 = 1'b0;
      23'b00000010000000000000000: n6651 = 1'b0;
      23'b00000001000000000000000: n6651 = 1'b0;
      23'b00000000100000000000000: n6651 = 1'b0;
      23'b00000000010000000000000: n6651 = 1'b0;
      23'b00000000001000000000000: n6651 = 1'b0;
      23'b00000000000100000000000: n6651 = 1'b0;
      23'b00000000000010000000000: n6651 = 1'b0;
      23'b00000000000001000000000: n6651 = n5934;
      23'b00000000000000100000000: n6651 = 1'b0;
      23'b00000000000000010000000: n6651 = 1'b0;
      23'b00000000000000001000000: n6651 = 1'b0;
      23'b00000000000000000100000: n6651 = 1'b0;
      23'b00000000000000000010000: n6651 = 1'b0;
      23'b00000000000000000001000: n6651 = 1'b0;
      23'b00000000000000000000100: n6651 = 1'b0;
      23'b00000000000000000000010: n6651 = 1'b0;
      23'b00000000000000000000001: n6651 = 1'b0;
      default: n6651 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6654 = n6522;
      23'b01000000000000000000000: n6654 = n6452;
      23'b00100000000000000000000: n6654 = n6376;
      23'b00010000000000000000000: n6654 = n6324;
      23'b00001000000000000000000: n6654 = n6267;
      23'b00000100000000000000000: n6654 = n6240;
      23'b00000010000000000000000: n6654 = n6199;
      23'b00000001000000000000000: n6654 = 3'b111;
      23'b00000000100000000000000: n6654 = 3'b111;
      23'b00000000010000000000000: n6654 = 3'b111;
      23'b00000000001000000000000: n6654 = 3'b111;
      23'b00000000000100000000000: n6654 = 3'b111;
      23'b00000000000010000000000: n6654 = 3'b111;
      23'b00000000000001000000000: n6654 = n5937;
      23'b00000000000000100000000: n6654 = n5879;
      23'b00000000000000010000000: n6654 = n5820;
      23'b00000000000000001000000: n6654 = n5762;
      23'b00000000000000000100000: n6654 = 3'b111;
      23'b00000000000000000010000: n6654 = 3'b111;
      23'b00000000000000000001000: n6654 = 3'b111;
      23'b00000000000000000000100: n6654 = 3'b111;
      23'b00000000000000000000010: n6654 = 3'b111;
      23'b00000000000000000000001: n6654 = 3'b111;
      default: n6654 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6657 = n6525;
      23'b01000000000000000000000: n6657 = n6455;
      23'b00100000000000000000000: n6657 = n6379;
      23'b00010000000000000000000: n6657 = n6327;
      23'b00001000000000000000000: n6657 = 1'b0;
      23'b00000100000000000000000: n6657 = 1'b0;
      23'b00000010000000000000000: n6657 = 1'b0;
      23'b00000001000000000000000: n6657 = 1'b0;
      23'b00000000100000000000000: n6657 = 1'b0;
      23'b00000000010000000000000: n6657 = 1'b0;
      23'b00000000001000000000000: n6657 = 1'b0;
      23'b00000000000100000000000: n6657 = 1'b0;
      23'b00000000000010000000000: n6657 = 1'b0;
      23'b00000000000001000000000: n6657 = 1'b0;
      23'b00000000000000100000000: n6657 = 1'b0;
      23'b00000000000000010000000: n6657 = 1'b0;
      23'b00000000000000001000000: n6657 = 1'b0;
      23'b00000000000000000100000: n6657 = 1'b0;
      23'b00000000000000000010000: n6657 = 1'b0;
      23'b00000000000000000001000: n6657 = 1'b0;
      23'b00000000000000000000100: n6657 = 1'b0;
      23'b00000000000000000000010: n6657 = 1'b0;
      23'b00000000000000000000001: n6657 = 1'b0;
      default: n6657 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6660 = 1'b0;
      23'b01000000000000000000000: n6660 = 1'b0;
      23'b00100000000000000000000: n6660 = 1'b0;
      23'b00010000000000000000000: n6660 = 1'b0;
      23'b00001000000000000000000: n6660 = n6270;
      23'b00000100000000000000000: n6660 = 1'b0;
      23'b00000010000000000000000: n6660 = 1'b0;
      23'b00000001000000000000000: n6660 = 1'b0;
      23'b00000000100000000000000: n6660 = 1'b0;
      23'b00000000010000000000000: n6660 = 1'b0;
      23'b00000000001000000000000: n6660 = 1'b0;
      23'b00000000000100000000000: n6660 = 1'b0;
      23'b00000000000010000000000: n6660 = 1'b0;
      23'b00000000000001000000000: n6660 = 1'b0;
      23'b00000000000000100000000: n6660 = 1'b0;
      23'b00000000000000010000000: n6660 = 1'b0;
      23'b00000000000000001000000: n6660 = 1'b0;
      23'b00000000000000000100000: n6660 = 1'b0;
      23'b00000000000000000010000: n6660 = 1'b0;
      23'b00000000000000000001000: n6660 = 1'b0;
      23'b00000000000000000000100: n6660 = 1'b0;
      23'b00000000000000000000010: n6660 = 1'b0;
      23'b00000000000000000000001: n6660 = 1'b0;
      default: n6660 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6663 = 1'b0;
      23'b01000000000000000000000: n6663 = 1'b0;
      23'b00100000000000000000000: n6663 = 1'b0;
      23'b00010000000000000000000: n6663 = 1'b0;
      23'b00001000000000000000000: n6663 = n6273;
      23'b00000100000000000000000: n6663 = 1'b0;
      23'b00000010000000000000000: n6663 = 1'b0;
      23'b00000001000000000000000: n6663 = 1'b0;
      23'b00000000100000000000000: n6663 = 1'b0;
      23'b00000000010000000000000: n6663 = 1'b0;
      23'b00000000001000000000000: n6663 = 1'b0;
      23'b00000000000100000000000: n6663 = 1'b0;
      23'b00000000000010000000000: n6663 = 1'b0;
      23'b00000000000001000000000: n6663 = 1'b0;
      23'b00000000000000100000000: n6663 = 1'b0;
      23'b00000000000000010000000: n6663 = n5823;
      23'b00000000000000001000000: n6663 = n5765;
      23'b00000000000000000100000: n6663 = 1'b0;
      23'b00000000000000000010000: n6663 = 1'b0;
      23'b00000000000000000001000: n6663 = 1'b0;
      23'b00000000000000000000100: n6663 = 1'b0;
      23'b00000000000000000000010: n6663 = 1'b0;
      23'b00000000000000000000001: n6663 = 1'b0;
      default: n6663 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6666 = 1'b0;
      23'b01000000000000000000000: n6666 = 1'b0;
      23'b00100000000000000000000: n6666 = 1'b0;
      23'b00010000000000000000000: n6666 = 1'b0;
      23'b00001000000000000000000: n6666 = n6276;
      23'b00000100000000000000000: n6666 = 1'b0;
      23'b00000010000000000000000: n6666 = 1'b0;
      23'b00000001000000000000000: n6666 = 1'b0;
      23'b00000000100000000000000: n6666 = 1'b0;
      23'b00000000010000000000000: n6666 = 1'b0;
      23'b00000000001000000000000: n6666 = 1'b0;
      23'b00000000000100000000000: n6666 = 1'b0;
      23'b00000000000010000000000: n6666 = 1'b0;
      23'b00000000000001000000000: n6666 = 1'b0;
      23'b00000000000000100000000: n6666 = 1'b0;
      23'b00000000000000010000000: n6666 = n5826;
      23'b00000000000000001000000: n6666 = n5768;
      23'b00000000000000000100000: n6666 = 1'b0;
      23'b00000000000000000010000: n6666 = 1'b0;
      23'b00000000000000000001000: n6666 = 1'b0;
      23'b00000000000000000000100: n6666 = 1'b0;
      23'b00000000000000000000010: n6666 = 1'b0;
      23'b00000000000000000000001: n6666 = 1'b0;
      default: n6666 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6673 = 3'b000;
      23'b01000000000000000000000: n6673 = 3'b000;
      23'b00100000000000000000000: n6673 = 3'b000;
      23'b00010000000000000000000: n6673 = 3'b000;
      23'b00001000000000000000000: n6673 = 3'b000;
      23'b00000100000000000000000: n6673 = 3'b000;
      23'b00000010000000000000000: n6673 = 3'b000;
      23'b00000001000000000000000: n6673 = 3'b000;
      23'b00000000100000000000000: n6673 = 3'b000;
      23'b00000000010000000000000: n6673 = 3'b000;
      23'b00000000001000000000000: n6673 = 3'b000;
      23'b00000000000100000000000: n6673 = 3'b000;
      23'b00000000000010000000000: n6673 = 3'b000;
      23'b00000000000001000000000: n6673 = 3'b000;
      23'b00000000000000100000000: n6673 = 3'b000;
      23'b00000000000000010000000: n6673 = 3'b000;
      23'b00000000000000001000000: n6673 = 3'b000;
      23'b00000000000000000100000: n6673 = 3'b111;
      23'b00000000000000000010000: n6673 = 3'b110;
      23'b00000000000000000001000: n6673 = 3'b101;
      23'b00000000000000000000100: n6673 = 3'b100;
      23'b00000000000000000000010: n6673 = 3'b000;
      23'b00000000000000000000001: n6673 = 3'b000;
      default: n6673 = 3'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6676 = 1'b0;
      23'b01000000000000000000000: n6676 = 1'b0;
      23'b00100000000000000000000: n6676 = 1'b0;
      23'b00010000000000000000000: n6676 = 1'b0;
      23'b00001000000000000000000: n6676 = n6279;
      23'b00000100000000000000000: n6676 = 1'b0;
      23'b00000010000000000000000: n6676 = 1'b0;
      23'b00000001000000000000000: n6676 = 1'b0;
      23'b00000000100000000000000: n6676 = 1'b0;
      23'b00000000010000000000000: n6676 = 1'b0;
      23'b00000000001000000000000: n6676 = 1'b0;
      23'b00000000000100000000000: n6676 = 1'b0;
      23'b00000000000010000000000: n6676 = 1'b0;
      23'b00000000000001000000000: n6676 = 1'b0;
      23'b00000000000000100000000: n6676 = 1'b0;
      23'b00000000000000010000000: n6676 = 1'b0;
      23'b00000000000000001000000: n6676 = 1'b0;
      23'b00000000000000000100000: n6676 = 1'b0;
      23'b00000000000000000010000: n6676 = 1'b0;
      23'b00000000000000000001000: n6676 = 1'b0;
      23'b00000000000000000000100: n6676 = 1'b0;
      23'b00000000000000000000010: n6676 = 1'b0;
      23'b00000000000000000000001: n6676 = 1'b0;
      default: n6676 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6679 = 1'b0;
      23'b01000000000000000000000: n6679 = 1'b0;
      23'b00100000000000000000000: n6679 = 1'b0;
      23'b00010000000000000000000: n6679 = 1'b0;
      23'b00001000000000000000000: n6679 = 1'b0;
      23'b00000100000000000000000: n6679 = 1'b0;
      23'b00000010000000000000000: n6679 = 1'b0;
      23'b00000001000000000000000: n6679 = 1'b0;
      23'b00000000100000000000000: n6679 = 1'b0;
      23'b00000000010000000000000: n6679 = 1'b0;
      23'b00000000001000000000000: n6679 = 1'b0;
      23'b00000000000100000000000: n6679 = 1'b0;
      23'b00000000000010000000000: n6679 = 1'b0;
      23'b00000000000001000000000: n6679 = 1'b0;
      23'b00000000000000100000000: n6679 = n5882;
      23'b00000000000000010000000: n6679 = 1'b0;
      23'b00000000000000001000000: n6679 = 1'b0;
      23'b00000000000000000100000: n6679 = 1'b0;
      23'b00000000000000000010000: n6679 = 1'b0;
      23'b00000000000000000001000: n6679 = 1'b0;
      23'b00000000000000000000100: n6679 = 1'b0;
      23'b00000000000000000000010: n6679 = 1'b0;
      23'b00000000000000000000001: n6679 = 1'b0;
      default: n6679 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6682 = 1'b0;
      23'b01000000000000000000000: n6682 = 1'b0;
      23'b00100000000000000000000: n6682 = 1'b0;
      23'b00010000000000000000000: n6682 = 1'b0;
      23'b00001000000000000000000: n6682 = 1'b0;
      23'b00000100000000000000000: n6682 = 1'b0;
      23'b00000010000000000000000: n6682 = 1'b0;
      23'b00000001000000000000000: n6682 = 1'b0;
      23'b00000000100000000000000: n6682 = 1'b0;
      23'b00000000010000000000000: n6682 = 1'b0;
      23'b00000000001000000000000: n6682 = 1'b0;
      23'b00000000000100000000000: n6682 = 1'b0;
      23'b00000000000010000000000: n6682 = 1'b0;
      23'b00000000000001000000000: n6682 = n5940;
      23'b00000000000000100000000: n6682 = 1'b0;
      23'b00000000000000010000000: n6682 = 1'b0;
      23'b00000000000000001000000: n6682 = 1'b0;
      23'b00000000000000000100000: n6682 = 1'b0;
      23'b00000000000000000010000: n6682 = 1'b0;
      23'b00000000000000000001000: n6682 = 1'b0;
      23'b00000000000000000000100: n6682 = 1'b0;
      23'b00000000000000000000010: n6682 = 1'b0;
      23'b00000000000000000000001: n6682 = 1'b0;
      default: n6682 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6685 = n6528;
      23'b01000000000000000000000: n6685 = n6458;
      23'b00100000000000000000000: n6685 = 1'b0;
      23'b00010000000000000000000: n6685 = 1'b0;
      23'b00001000000000000000000: n6685 = 1'b0;
      23'b00000100000000000000000: n6685 = 1'b0;
      23'b00000010000000000000000: n6685 = 1'b0;
      23'b00000001000000000000000: n6685 = 1'b0;
      23'b00000000100000000000000: n6685 = 1'b0;
      23'b00000000010000000000000: n6685 = 1'b0;
      23'b00000000001000000000000: n6685 = 1'b0;
      23'b00000000000100000000000: n6685 = 1'b0;
      23'b00000000000010000000000: n6685 = 1'b0;
      23'b00000000000001000000000: n6685 = 1'b0;
      23'b00000000000000100000000: n6685 = 1'b0;
      23'b00000000000000010000000: n6685 = 1'b0;
      23'b00000000000000001000000: n6685 = 1'b0;
      23'b00000000000000000100000: n6685 = 1'b0;
      23'b00000000000000000010000: n6685 = 1'b0;
      23'b00000000000000000001000: n6685 = 1'b0;
      23'b00000000000000000000100: n6685 = 1'b0;
      23'b00000000000000000000010: n6685 = 1'b0;
      23'b00000000000000000000001: n6685 = 1'b0;
      default: n6685 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6688 = 1'b0;
      23'b01000000000000000000000: n6688 = 1'b0;
      23'b00100000000000000000000: n6688 = 1'b0;
      23'b00010000000000000000000: n6688 = 1'b0;
      23'b00001000000000000000000: n6688 = 1'b0;
      23'b00000100000000000000000: n6688 = 1'b0;
      23'b00000010000000000000000: n6688 = n6202;
      23'b00000001000000000000000: n6688 = 1'b0;
      23'b00000000100000000000000: n6688 = 1'b0;
      23'b00000000010000000000000: n6688 = 1'b0;
      23'b00000000001000000000000: n6688 = 1'b0;
      23'b00000000000100000000000: n6688 = 1'b0;
      23'b00000000000010000000000: n6688 = 1'b0;
      23'b00000000000001000000000: n6688 = 1'b0;
      23'b00000000000000100000000: n6688 = 1'b0;
      23'b00000000000000010000000: n6688 = 1'b0;
      23'b00000000000000001000000: n6688 = 1'b0;
      23'b00000000000000000100000: n6688 = 1'b0;
      23'b00000000000000000010000: n6688 = 1'b0;
      23'b00000000000000000001000: n6688 = 1'b0;
      23'b00000000000000000000100: n6688 = 1'b0;
      23'b00000000000000000000010: n6688 = 1'b0;
      23'b00000000000000000000001: n6688 = 1'b0;
      default: n6688 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6691 = 1'b0;
      23'b01000000000000000000000: n6691 = 1'b0;
      23'b00100000000000000000000: n6691 = 1'b0;
      23'b00010000000000000000000: n6691 = 1'b0;
      23'b00001000000000000000000: n6691 = 1'b0;
      23'b00000100000000000000000: n6691 = n6243;
      23'b00000010000000000000000: n6691 = 1'b0;
      23'b00000001000000000000000: n6691 = 1'b0;
      23'b00000000100000000000000: n6691 = 1'b0;
      23'b00000000010000000000000: n6691 = 1'b0;
      23'b00000000001000000000000: n6691 = 1'b0;
      23'b00000000000100000000000: n6691 = 1'b0;
      23'b00000000000010000000000: n6691 = 1'b0;
      23'b00000000000001000000000: n6691 = 1'b0;
      23'b00000000000000100000000: n6691 = 1'b0;
      23'b00000000000000010000000: n6691 = 1'b0;
      23'b00000000000000001000000: n6691 = 1'b0;
      23'b00000000000000000100000: n6691 = 1'b0;
      23'b00000000000000000010000: n6691 = 1'b0;
      23'b00000000000000000001000: n6691 = 1'b0;
      23'b00000000000000000000100: n6691 = 1'b0;
      23'b00000000000000000000010: n6691 = 1'b0;
      23'b00000000000000000000001: n6691 = 1'b0;
      default: n6691 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6694 = 1'b0;
      23'b01000000000000000000000: n6694 = 1'b0;
      23'b00100000000000000000000: n6694 = 1'b0;
      23'b00010000000000000000000: n6694 = n6330;
      23'b00001000000000000000000: n6694 = 1'b0;
      23'b00000100000000000000000: n6694 = 1'b0;
      23'b00000010000000000000000: n6694 = 1'b0;
      23'b00000001000000000000000: n6694 = 1'b0;
      23'b00000000100000000000000: n6694 = 1'b0;
      23'b00000000010000000000000: n6694 = 1'b0;
      23'b00000000001000000000000: n6694 = 1'b0;
      23'b00000000000100000000000: n6694 = 1'b0;
      23'b00000000000010000000000: n6694 = 1'b0;
      23'b00000000000001000000000: n6694 = 1'b0;
      23'b00000000000000100000000: n6694 = 1'b0;
      23'b00000000000000010000000: n6694 = 1'b0;
      23'b00000000000000001000000: n6694 = 1'b0;
      23'b00000000000000000100000: n6694 = 1'b0;
      23'b00000000000000000010000: n6694 = 1'b0;
      23'b00000000000000000001000: n6694 = 1'b0;
      23'b00000000000000000000100: n6694 = 1'b0;
      23'b00000000000000000000010: n6694 = 1'b0;
      23'b00000000000000000000001: n6694 = 1'b0;
      default: n6694 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6697 = n6531;
      23'b01000000000000000000000: n6697 = n6461;
      23'b00100000000000000000000: n6697 = n6382;
      23'b00010000000000000000000: n6697 = n6333;
      23'b00001000000000000000000: n6697 = 2'b00;
      23'b00000100000000000000000: n6697 = 2'b00;
      23'b00000010000000000000000: n6697 = 2'b00;
      23'b00000001000000000000000: n6697 = n6154;
      23'b00000000100000000000000: n6697 = n6069;
      23'b00000000010000000000000: n6697 = 2'b00;
      23'b00000000001000000000000: n6697 = 2'b00;
      23'b00000000000100000000000: n6697 = 2'b00;
      23'b00000000000010000000000: n6697 = 2'b00;
      23'b00000000000001000000000: n6697 = 2'b00;
      23'b00000000000000100000000: n6697 = 2'b00;
      23'b00000000000000010000000: n6697 = 2'b00;
      23'b00000000000000001000000: n6697 = 2'b00;
      23'b00000000000000000100000: n6697 = 2'b00;
      23'b00000000000000000010000: n6697 = 2'b00;
      23'b00000000000000000001000: n6697 = 2'b00;
      23'b00000000000000000000100: n6697 = 2'b00;
      23'b00000000000000000000010: n6697 = 2'b00;
      23'b00000000000000000000001: n6697 = 2'b00;
      default: n6697 = 2'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6703 = 2'b11;
      23'b01000000000000000000000: n6703 = 2'b11;
      23'b00100000000000000000000: n6703 = 2'b11;
      23'b00010000000000000000000: n6703 = 2'b11;
      23'b00001000000000000000000: n6703 = 2'b11;
      23'b00000100000000000000000: n6703 = 2'b11;
      23'b00000010000000000000000: n6703 = 2'b11;
      23'b00000001000000000000000: n6703 = 2'b11;
      23'b00000000100000000000000: n6703 = 2'b11;
      23'b00000000010000000000000: n6703 = 2'b10;
      23'b00000000001000000000000: n6703 = 2'b01;
      23'b00000000000100000000000: n6703 = 2'b00;
      23'b00000000000010000000000: n6703 = 2'b11;
      23'b00000000000001000000000: n6703 = 2'b11;
      23'b00000000000000100000000: n6703 = 2'b11;
      23'b00000000000000010000000: n6703 = 2'b11;
      23'b00000000000000001000000: n6703 = 2'b11;
      23'b00000000000000000100000: n6703 = 2'b11;
      23'b00000000000000000010000: n6703 = 2'b11;
      23'b00000000000000000001000: n6703 = 2'b11;
      23'b00000000000000000000100: n6703 = 2'b11;
      23'b00000000000000000000010: n6703 = 2'b11;
      23'b00000000000000000000001: n6703 = 2'b11;
      default: n6703 = 2'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6706 = n6534;
      23'b01000000000000000000000: n6706 = n6464;
      23'b00100000000000000000000: n6706 = 1'b0;
      23'b00010000000000000000000: n6706 = 1'b0;
      23'b00001000000000000000000: n6706 = 1'b0;
      23'b00000100000000000000000: n6706 = n6246;
      23'b00000010000000000000000: n6706 = n6205;
      23'b00000001000000000000000: n6706 = n6158;
      23'b00000000100000000000000: n6706 = n6073;
      23'b00000000010000000000000: n6706 = 1'b0;
      23'b00000000001000000000000: n6706 = 1'b0;
      23'b00000000000100000000000: n6706 = 1'b0;
      23'b00000000000010000000000: n6706 = 1'b0;
      23'b00000000000001000000000: n6706 = n5944;
      23'b00000000000000100000000: n6706 = n5885;
      23'b00000000000000010000000: n6706 = 1'b0;
      23'b00000000000000001000000: n6706 = 1'b0;
      23'b00000000000000000100000: n6706 = 1'b0;
      23'b00000000000000000010000: n6706 = 1'b0;
      23'b00000000000000000001000: n6706 = 1'b0;
      23'b00000000000000000000100: n6706 = 1'b0;
      23'b00000000000000000000010: n6706 = 1'b0;
      23'b00000000000000000000001: n6706 = 1'b0;
      default: n6706 = 1'bX;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  always @*
    case (n6549)
      23'b10000000000000000000000: n6709 = n6537;
      23'b01000000000000000000000: n6709 = n6467;
      23'b00100000000000000000000: n6709 = n6385;
      23'b00010000000000000000000: n6709 = 1'b0;
      23'b00001000000000000000000: n6709 = 1'b0;
      23'b00000100000000000000000: n6709 = n6249;
      23'b00000010000000000000000: n6709 = n6208;
      23'b00000001000000000000000: n6709 = 1'b0;
      23'b00000000100000000000000: n6709 = 1'b0;
      23'b00000000010000000000000: n6709 = 1'b0;
      23'b00000000001000000000000: n6709 = 1'b0;
      23'b00000000000100000000000: n6709 = 1'b0;
      23'b00000000000010000000000: n6709 = 1'b0;
      23'b00000000000001000000000: n6709 = 1'b0;
      23'b00000000000000100000000: n6709 = n5888;
      23'b00000000000000010000000: n6709 = n5830;
      23'b00000000000000001000000: n6709 = 1'b0;
      23'b00000000000000000100000: n6709 = 1'b0;
      23'b00000000000000000010000: n6709 = 1'b0;
      23'b00000000000000000001000: n6709 = 1'b0;
      23'b00000000000000000000100: n6709 = 1'b0;
      23'b00000000000000000000010: n6709 = 1'b0;
      23'b00000000000000000000001: n6709 = 1'b0;
      default: n6709 = 1'bX;
    endcase
  /*# T80_MCode.vhd:256:17 */
  assign n6710 = {n5171, n4083};
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6711 = n5149;
      2'b01: n6711 = n3845;
      default: n6711 = n6565;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6713 = n5151;
      2'b01: n6713 = n3850;
      default: n6713 = n6571;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6715 = 2'b00;
      2'b01: n6715 = n3856;
      default: n6715 = 2'b00;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6718 = 1'b0;
      2'b01: n6718 = n3859;
      default: n6718 = n6574;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6721 = 1'b0;
      2'b01: n6721 = n3862;
      default: n6721 = n6577;
    endcase
  /*# T80_MCode.vhd:1573:25 */
  assign n6723 = n6583[1:0]; // extract
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6725 = 2'b00;
      2'b01: n6725 = n3874;
      default: n6725 = n6723;
    endcase
  /*# T80_MCode.vhd:265:17 */
  assign n6726 = n3886[0]; // extract
  /*# T80_MCode.vhd:1573:25 */
  assign n6727 = n6583[2]; // extract
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6729 = 1'b0;
      2'b01: n6729 = n6726;
      default: n6729 = n6727;
    endcase
  /*# T80_MCode.vhd:265:17 */
  assign n6730 = n3886[1]; // extract
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6732 = 1'b0;
      2'b01: n6732 = n6730;
      default: n6732 = n6589;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6736 = n5154;
      2'b01: n6736 = n3895;
      default: n6736 = n6592;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6739 = 1'b0;
      2'b01: n6739 = n3898;
      default: n6739 = n6596;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6741 = n4084;
      2'b01: n6741 = n3902;
      default: n6741 = n6602;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6743 = 1'b0;
      2'b01: n6743 = n3906;
      default: n6743 = n6608;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  assign n6746 = n5156[0]; // extract
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6747 = n6746;
      2'b01: n6747 = n3931;
      default: n6747 = n6620;
    endcase
  /*# T80_MCode.vhd:1359:25 */
  assign n6748 = n5156[2:1]; // extract
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6749 = n6748;
      2'b01: n6749 = n3956;
      default: n6749 = n6632;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6751 = 1'b0;
      2'b01: n6751 = n3975;
      default: n6751 = n6641;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6755 = n5158;
      2'b01: n6755 = n3981;
      default: n6755 = n6644;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6756 = n5161;
      2'b01: n6756 = n3989;
      default: n6756 = n6648;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6759 = 1'b0;
      2'b01: n6759 = n3994;
      default: n6759 = n6651;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6762 = 1'b0;
      2'b01: n6762 = n3997;
      default: n6762 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6764 = n5163;
      2'b01: n6764 = n4000;
      default: n6764 = n6654;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6767 = 1'b0;
      2'b01: n6767 = n4003;
      default: n6767 = n6657;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6770 = 1'b0;
      2'b01: n6770 = n4006;
      default: n6770 = n6660;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6773 = 1'b0;
      2'b01: n6773 = n4009;
      default: n6773 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6776 = 1'b0;
      2'b01: n6776 = n4013;
      default: n6776 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6779 = 1'b0;
      2'b01: n6779 = n4016;
      default: n6779 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6782 = 1'b0;
      2'b01: n6782 = n4019;
      default: n6782 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6785 = 1'b0;
      2'b01: n6785 = n4022;
      default: n6785 = n6663;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6788 = 1'b0;
      2'b01: n6788 = n4025;
      default: n6788 = n6666;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6791 = 1'b0;
      2'b01: n6791 = n4029;
      default: n6791 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6794 = 3'b000;
      2'b01: n6794 = 3'b000;
      default: n6794 = n6673;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6797 = 1'b0;
      2'b01: n6797 = n4033;
      default: n6797 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6800 = 1'b0;
      2'b01: n6800 = n4037;
      default: n6800 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6803 = 1'b0;
      2'b01: n6803 = n4041;
      default: n6803 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6806 = 1'b0;
      2'b01: n6806 = n4045;
      default: n6806 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6809 = 1'b0;
      2'b01: n6809 = n4048;
      default: n6809 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6812 = 1'b0;
      2'b01: n6812 = n4052;
      default: n6812 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6815 = 1'b0;
      2'b01: n6815 = n4056;
      default: n6815 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6818 = 1'b0;
      2'b01: n6818 = n4060;
      default: n6818 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6821 = 1'b0;
      2'b01: n6821 = 1'b0;
      default: n6821 = n6676;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6824 = 1'b0;
      2'b01: n6824 = 1'b0;
      default: n6824 = n6679;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6827 = 1'b0;
      2'b01: n6827 = 1'b0;
      default: n6827 = n6682;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6830 = 1'b0;
      2'b01: n6830 = 1'b0;
      default: n6830 = n6685;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6833 = 1'b0;
      2'b01: n6833 = 1'b0;
      default: n6833 = n6688;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6836 = 1'b0;
      2'b01: n6836 = 1'b0;
      default: n6836 = n6691;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6839 = 1'b0;
      2'b01: n6839 = 1'b0;
      default: n6839 = n6694;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6842 = 2'b00;
      2'b01: n6842 = n4063;
      default: n6842 = n6697;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6845 = 1'b0;
      2'b01: n6845 = n4067;
      default: n6845 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6848 = 1'b0;
      2'b01: n6848 = n4071;
      default: n6848 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6851 = 2'b11;
      2'b01: n6851 = 2'b11;
      default: n6851 = n6703;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6854 = 1'b0;
      2'b01: n6854 = n4075;
      default: n6854 = 1'b0;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6857 = 1'b0;
      2'b01: n6857 = n4078;
      default: n6857 = n6706;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6859 = n5166;
      2'b01: n6859 = n4081;
      default: n6859 = n6709;
    endcase
  /*# T80_MCode.vhd:256:17 */
  always @*
    case (n6710)
      2'b10: n6862 = n5169;
      2'b01: n6862 = 1'b0;
      default: n6862 = 1'b0;
    endcase
  /*# T80_MCode.vhd:2003:35 */
  assign n6865 = mcycle == 3'b110;
  /*# T80_MCode.vhd:2011:40 */
  assign n6867 = ir == 8'b00110110;
  /*# T80_MCode.vhd:2011:60 */
  assign n6869 = ir == 8'b11001011;
  /*# T80_MCode.vhd:2011:53 */
  assign n6870 = n6867 | n6869;
  /*# T80_MCode.vhd:2003:25 */
  assign n6872 = n6875 ? 3'b111 : n6764;
  /*# T80_MCode.vhd:2003:25 */
  assign n6874 = n6865 ? 1'b1 : n6718;
  /*# T80_MCode.vhd:2003:25 */
  assign n6875 = n6870 & n6865;
  /*# T80_MCode.vhd:2015:35 */
  assign n6877 = mcycle == 3'b111;
  /*# T80_MCode.vhd:2019:41 */
  assign n6879 = iset != 2'b01;
  /*# T80_MCode.vhd:2015:25 */
  assign n6881 = n6898 ? 3'b010 : n6872;
  /*# T80_MCode.vhd:2024:40 */
  assign n6884 = ir == 8'b00110110;
  /*# T80_MCode.vhd:2024:61 */
  assign n6886 = iset == 2'b01;
  /*# T80_MCode.vhd:2024:53 */
  assign n6887 = n6884 | n6886;
  /*# T80_MCode.vhd:2015:25 */
  assign n6889 = n6894 ? 1'b1 : n6874;
  /*# T80_MCode.vhd:2024:33 */
  assign n6891 = n6887 ? n6857 : 1'b1;
  /*# T80_MCode.vhd:2015:25 */
  assign n6893 = n6877 ? 3'b101 : n6713;
  /*# T80_MCode.vhd:2015:25 */
  assign n6894 = n6887 & n6877;
  /*# T80_MCode.vhd:2015:25 */
  assign n6895 = {1'b0, n1883};
  /*# T80_MCode.vhd:107:7 */
  assign n6896 = {n6751, n6749, n6747};
  /*# T80_MCode.vhd:2015:25 */
  assign n6897 = n6877 ? n6895 : n6896;
  /*# T80_MCode.vhd:2015:25 */
  assign n6898 = n6879 & n6877;
  /*# T80_MCode.vhd:2015:25 */
  assign n6899 = n6877 ? n6891 : n6857;
  /*# T80_MCode.vhd:103:7 */
  assign n6901 = {n6732, n6729, n6725};
  /*# T80_MCode.vhd:106:7 */
  assign n6902 = {n6743, n6741};
endmodule

module t80_Brtl_0_1_0_1_2_3_4_5_6_7
  (input  reset_n,
   input  clk_n,
   input  cen,
   input  wait_n,
   input  int_n,
   input  nmi_n,
   input  busrq_n,
   output m1_n,
   output iorq,
   output noread,
   output write,
   output rfsh_n,
   output halt_n,
   output busak_n,
   output [15:0] a,
   input  [7:0] dinst,
   input  [7:0] di,
   output [7:0] \do ,
   output [2:0] mc,
   output [2:0] ts,
   output intcycle_n,
   output inte,
   output stop,
   input  out0,
   output [211:0] \reg ,
   input  dirset,
   input  [211:0] dir);
  wire [7:0] acc;
  wire [7:0] f;
  wire [7:0] ap;
  wire [7:0] fp;
  wire [7:0] i;
  wire [7:0] r;
  wire [15:0] sp;
  wire [15:0] pc;
  wire [7:0] regdih;
  wire [7:0] regdil;
  wire [15:0] regbusa;
  wire [15:0] regbusb;
  wire [15:0] regbusc;
  wire [2:0] regaddra_r;
  wire [2:0] regaddra;
  wire [2:0] regaddrb_r;
  wire [2:0] regaddrb;
  wire [2:0] regaddrc;
  wire regweh;
  wire regwel;
  wire alternate;
  wire [15:0] wz;
  wire [7:0] ir;
  wire [1:0] iset;
  wire [15:0] regbusa_r;
  wire [15:0] id16;
  wire [7:0] save_mux;
  wire [2:0] tstate;
  wire [2:0] mcycle;
  wire inte_ff1;
  wire inte_ff2;
  wire halt_ff;
  wire busreq_s;
  wire busack;
  wire clken;
  wire nmi_s;
  wire [1:0] istatus;
  wire [7:0] di_reg;
  wire t_res;
  wire [1:0] xy_state;
  wire [2:0] pre_xy_f_m;
  wire nextis_xy_fetch;
  wire xy_ind;
  wire no_btr;
  wire btr_r;
  wire auto_wait;
  wire auto_wait_t1;
  wire auto_wait_t2;
  wire incdecz;
  wire [7:0] busb;
  wire [7:0] busa;
  wire [7:0] alu_q;
  wire [7:0] f_out;
  wire [4:0] read_to_reg_r;
  wire arith16_r;
  wire z16_r;
  wire [3:0] alu_op_r;
  wire save_alu_r;
  wire preservec_r;
  wire [2:0] mcycles;
  wire [2:0] mcycles_d;
  wire [2:0] tstates;
  wire intcycle;
  wire nmicycle;
  wire inc_pc;
  wire inc_wz;
  wire [3:0] incdec_16;
  wire [1:0] prefix;
  wire read_to_acc;
  wire read_to_reg;
  wire [3:0] set_busb_to;
  wire [3:0] set_busa_to;
  wire [3:0] alu_op;
  wire save_alu;
  wire preservec;
  wire arith16;
  wire [2:0] set_addr_to;
  wire jump;
  wire jumpe;
  wire jumpxy;
  wire call;
  wire rstp;
  wire ldz;
  wire ldw;
  wire ldsphl;
  wire iorq_i;
  wire [2:0] special_ld;
  wire exchangedh;
  wire exchangerp;
  wire exchangeaf;
  wire exchangers;
  wire i_djnz;
  wire i_cpl;
  wire i_ccf;
  wire i_scf;
  wire i_retn;
  wire i_bt;
  wire i_bc;
  wire i_btr;
  wire i_rld;
  wire i_rrd;
  wire i_rxdd;
  wire i_inrc;
  wire [1:0] setwz;
  wire setdi;
  wire setei;
  wire [1:0] imode;
  wire halt;
  wire xybit_undoc;
  wire [127:0] dor;
  wire [1:0] n189;
  wire [3:0] n190;
  wire [131:0] n191;
  wire [147:0] n192;
  wire [163:0] n193;
  wire [171:0] n194;
  wire [179:0] n195;
  wire [187:0] n196;
  wire [195:0] n197;
  wire [203:0] n198;
  wire [211:0] n199;
  wire n200;
  wire [211:0] n201;
  wire [1:0] n202;
  wire [3:0] n203;
  wire [15:0] n204;
  wire [19:0] n205;
  wire [47:0] n206;
  wire [67:0] n207;
  wire [15:0] n208;
  wire [83:0] n209;
  wire [47:0] n210;
  wire [131:0] n211;
  wire [147:0] n212;
  wire [163:0] n213;
  wire [171:0] n214;
  wire [179:0] n215;
  wire [187:0] n216;
  wire [195:0] n217;
  wire [203:0] n218;
  wire [211:0] n219;
  wire \mcode.noread ;
  wire \mcode.write ;
  wire [5:0] n268;
  wire n271;
  wire n272;
  wire n274;
  wire n275;
  wire n279;
  wire n280;
  wire n281;
  wire n283;
  wire n285;
  wire n287;
  wire n288;
  wire n289;
  wire n291;
  wire n293;
  wire n294;
  wire n295;
  wire n296;
  wire n297;
  wire [7:0] n299;
  wire n300;
  wire [7:0] n301;
  wire n306;
  wire [7:0] n308;
  wire [7:0] n309;
  wire [7:0] n310;
  wire [7:0] n311;
  wire [7:0] n312;
  wire [7:0] n313;
  wire [15:0] n314;
  wire [15:0] n315;
  wire [15:0] n316;
  wire [1:0] n317;
  wire n319;
  wire [1:0] n320;
  wire n322;
  wire n323;
  wire n324;
  wire n325;
  wire n326;
  wire n327;
  wire n329;
  wire n330;
  wire n333;
  wire n335;
  wire n336;
  wire n337;
  wire n338;
  wire n340;
  wire n341;
  wire [6:0] n342;
  wire [6:0] n344;
  wire n345;
  wire n346;
  wire n347;
  wire n348;
  wire n349;
  wire n350;
  wire n351;
  wire n352;
  wire n353;
  wire n354;
  wire [15:0] n356;
  wire [15:0] n357;
  wire n359;
  wire n360;
  wire n362;
  wire n363;
  wire n364;
  wire n365;
  wire [7:0] n367;
  wire [7:0] n369;
  wire n371;
  wire n373;
  wire n374;
  wire [1:0] n377;
  wire n379;
  wire [1:0] n381;
  wire n383;
  wire [1:0] n385;
  wire [1:0] n386;
  wire n387;
  wire [1:0] n389;
  wire [1:0] n392;
  wire n394;
  wire [15:0] n395;
  wire [15:0] n396;
  wire [6:0] n397;
  wire [6:0] n398;
  wire n399;
  wire [7:0] n400;
  wire [1:0] n401;
  wire [1:0] n402;
  wire n403;
  wire n405;
  wire n407;
  wire [1:0] n409;
  wire n410;
  wire n412;
  wire n413;
  wire n414;
  wire n415;
  wire n416;
  wire [7:0] n417;
  wire [7:0] n418;
  wire n419;
  wire n420;
  wire n421;
  wire n423;
  wire n424;
  wire n426;
  wire n427;
  wire [7:0] n428;
  wire [7:0] n429;
  wire n431;
  wire [15:0] n432;
  wire [15:0] n433;
  wire n435;
  wire [15:0] n436;
  wire [15:0] n439;
  wire n441;
  wire n443;
  wire n445;
  wire [15:0] n448;
  wire [15:0] n449;
  wire n451;
  wire [7:0] n452;
  wire [7:0] n455;
  wire [15:0] n456;
  wire [15:0] n457;
  wire n459;
  wire n461;
  wire [7:0] n462;
  wire [7:0] n465;
  wire [15:0] n466;
  wire [15:0] n467;
  wire n469;
  wire [15:0] n471;
  wire [7:0] n472;
  wire n474;
  wire [7:0] n475;
  wire [7:0] n478;
  wire [15:0] n479;
  wire [15:0] n480;
  wire [15:0] n481;
  wire [15:0] n482;
  wire [15:0] n483;
  wire n485;
  wire [5:0] n486;
  wire [7:0] n487;
  wire [7:0] n488;
  wire [7:0] n489;
  wire [7:0] n490;
  wire [7:0] n491;
  wire [7:0] n492;
  reg [7:0] n493;
  wire [7:0] n494;
  wire [7:0] n495;
  wire [7:0] n496;
  wire [7:0] n497;
  wire [7:0] n498;
  wire [7:0] n499;
  reg [7:0] n500;
  reg [15:0] n501;
  wire [15:0] n502;
  wire [15:0] n503;
  wire [15:0] n504;
  wire [15:0] n505;
  wire [15:0] n506;
  wire [15:0] n507;
  wire [15:0] n509;
  wire [15:0] n511;
  wire [15:0] n512;
  wire [15:0] n513;
  wire [15:0] n514;
  wire [15:0] n515;
  wire [15:0] n516;
  wire [15:0] n517;
  wire [15:0] n518;
  wire [15:0] n519;
  wire [15:0] n520;
  wire [15:0] n521;
  wire [15:0] n522;
  wire [15:0] n523;
  wire n525;
  wire [15:0] n526;
  wire [7:0] n527;
  wire n528;
  wire n529;
  wire n531;
  wire n532;
  wire [7:0] n534;
  wire [2:0] n535;
  wire n536;
  wire n537;
  wire [2:0] n538;
  wire [2:0] n539;
  wire n540;
  wire n541;
  wire n542;
  wire n543;
  wire n544;
  wire [1:0] n546;
  wire [2:0] n547;
  wire n548;
  wire [1:0] n549;
  wire [1:0] n550;
  wire [2:0] n551;
  wire n553;
  wire n555;
  wire [1:0] n557;
  wire [2:0] n558;
  wire [1:0] n559;
  wire [2:0] n560;
  wire [15:0] n561;
  wire n562;
  wire [1:0] n563;
  wire [1:0] n564;
  wire [2:0] n565;
  wire [2:0] n566;
  wire [15:0] n567;
  wire [15:0] n568;
  wire n569;
  wire [3:0] n571;
  wire n573;
  wire n575;
  wire n576;
  wire n577;
  wire n578;
  wire n580;
  wire n581;
  wire n582;
  wire n583;
  wire n584;
  wire n585;
  wire [8:0] n587;
  wire [7:0] n588;
  wire [8:0] n590;
  wire [8:0] n591;
  wire n592;
  wire n593;
  wire n594;
  wire [8:0] n596;
  wire [8:0] n598;
  wire [8:0] n599;
  wire n600;
  wire n601;
  wire n602;
  wire n603;
  wire n604;
  wire n605;
  wire n606;
  wire n607;
  wire n608;
  wire n609;
  wire n610;
  wire n611;
  wire n612;
  wire n613;
  wire n614;
  wire n615;
  wire [2:0] n616;
  wire n617;
  wire [2:0] n618;
  wire [2:0] n619;
  wire n620;
  wire n621;
  wire n622;
  wire n623;
  wire n626;
  wire n627;
  wire n629;
  wire n631;
  wire n632;
  wire [7:0] n633;
  wire [15:0] n634;
  wire [15:0] n635;
  wire [15:0] n636;
  wire [15:0] n637;
  wire [15:0] n639;
  wire [15:0] n640;
  wire [15:0] n641;
  wire [15:0] n642;
  wire [15:0] n644;
  wire [15:0] n645;
  wire [2:0] n646;
  localparam [15:0] n647 = 16'b0000000000000000;
  wire [9:0] n648;
  wire [2:0] n649;
  wire [15:0] n650;
  wire [15:0] n651;
  wire [15:0] n652;
  wire [15:0] n653;
  wire n654;
  wire n656;
  wire n658;
  wire n659;
  wire [15:0] n660;
  wire [15:0] n661;
  wire [15:0] n662;
  wire n664;
  wire n666;
  wire n667;
  wire n668;
  wire n669;
  wire n670;
  wire [15:0] n673;
  wire [15:0] n674;
  wire n675;
  wire n677;
  wire n678;
  wire n680;
  wire n682;
  wire n683;
  wire n684;
  wire [2:0] n685;
  wire n687;
  wire n688;
  wire [15:0] n690;
  wire [15:0] n692;
  wire [15:0] n693;
  wire [15:0] n694;
  wire n695;
  wire [15:0] n696;
  wire [7:0] n697;
  wire [1:0] n698;
  wire [7:0] n699;
  wire [7:0] n700;
  wire [7:0] n701;
  wire [7:0] n702;
  wire n703;
  wire n704;
  wire [15:0] n705;
  wire [7:0] n706;
  wire [7:0] n707;
  wire [7:0] n708;
  wire [7:0] n709;
  wire n711;
  wire [15:0] n712;
  wire [15:0] n713;
  wire n714;
  wire [15:0] n715;
  wire [7:0] n716;
  wire [1:0] n717;
  wire n718;
  wire n719;
  wire n720;
  wire [3:0] n722;
  wire n725;
  wire n729;
  wire [7:0] n730;
  wire [7:0] n731;
  wire [7:0] n732;
  wire [7:0] n733;
  wire n734;
  wire [1:0] n735;
  wire n736;
  wire n738;
  wire n741;
  wire n742;
  wire n744;
  wire n747;
  wire n748;
  wire n750;
  wire n753;
  wire n754;
  wire n756;
  wire n759;
  wire n761;
  wire [2:0] n762;
  reg [7:0] n763;
  wire n764;
  reg n765;
  wire n766;
  reg n767;
  wire n768;
  reg n769;
  wire n770;
  reg n771;
  wire n772;
  reg n773;
  wire n774;
  reg n775;
  wire n776;
  reg n777;
  reg [7:0] n778;
  wire n779;
  wire [7:0] n780;
  reg [7:0] n781;
  wire [7:0] n782;
  wire [6:0] n783;
  wire [6:0] n784;
  wire [6:0] n785;
  wire [7:0] n786;
  wire n787;
  wire [7:0] n788;
  wire [7:0] n789;
  wire n790;
  wire n792;
  wire n793;
  wire n794;
  wire n795;
  wire [7:0] n796;
  wire [7:0] n797;
  wire [15:0] n798;
  wire [15:0] n799;
  wire n800;
  wire n801;
  wire n803;
  wire n804;
  wire [6:0] n805;
  wire n806;
  wire n807;
  wire n808;
  wire [7:0] n809;
  wire [7:0] n810;
  wire [7:0] n811;
  wire n812;
  wire n815;
  wire n816;
  wire n818;
  wire n821;
  wire n822;
  wire n823;
  wire n824;
  wire n825;
  wire n826;
  wire n827;
  wire n828;
  wire n829;
  wire n830;
  wire n831;
  wire n832;
  wire n833;
  wire n834;
  wire n835;
  wire n836;
  wire n837;
  wire n838;
  wire [6:0] n839;
  wire [6:0] n840;
  wire [6:0] n841;
  wire n842;
  wire n844;
  wire n845;
  wire n846;
  wire n847;
  wire n848;
  wire [7:0] n849;
  wire [3:0] n850;
  wire [3:0] n851;
  wire [7:0] n852;
  wire [7:0] n853;
  wire [3:0] n854;
  wire [3:0] n855;
  wire [7:0] n856;
  wire [7:0] n857;
  wire [7:0] n858;
  wire n859;
  wire [4:0] n862;
  wire [4:0] n863;
  wire [4:0] n864;
  wire [4:0] n866;
  wire n869;
  wire n870;
  wire n871;
  wire n872;
  wire [2:0] n875;
  wire n876;
  wire n877;
  wire [2:0] n878;
  wire [2:0] n879;
  wire [1:0] n881;
  wire n882;
  wire n884;
  wire n885;
  wire n886;
  wire [7:0] n888;
  wire [7:0] n889;
  wire n890;
  wire n891;
  wire n892;
  wire n893;
  wire n894;
  wire n895;
  wire n897;
  wire n899;
  wire n900;
  wire n902;
  wire n903;
  wire n904;
  wire n905;
  wire n906;
  wire n908;
  wire n909;
  wire n910;
  wire n912;
  wire n914;
  wire n916;
  wire n918;
  wire n920;
  wire [4:0] n921;
  reg [7:0] n922;
  reg [7:0] n923;
  wire [7:0] n924;
  reg [7:0] n925;
  wire [7:0] n926;
  reg [7:0] n927;
  wire [7:0] n928;
  reg [7:0] n929;
  wire [7:0] n930;
  wire [7:0] n931;
  wire [7:0] n932;
  wire [7:0] n933;
  wire [7:0] n934;
  wire [15:0] n935;
  wire [15:0] n936;
  wire [15:0] n937;
  wire [7:0] n938;
  wire [7:0] n939;
  wire [7:0] n940;
  wire [7:0] n941;
  wire [7:0] n942;
  wire n943;
  wire [7:0] n944;
  wire [15:0] n945;
  wire [15:0] n946;
  wire n947;
  wire [15:0] n948;
  wire [7:0] n949;
  wire [1:0] n950;
  wire n951;
  wire n952;
  wire n953;
  wire n954;
  wire [4:0] n955;
  wire n956;
  wire n957;
  wire [3:0] n958;
  wire n959;
  wire n960;
  wire [2:0] n961;
  wire n962;
  wire [15:0] n965;
  wire [7:0] n966;
  wire [7:0] n967;
  wire [7:0] n968;
  wire [7:0] n969;
  wire [7:0] n970;
  wire [7:0] n971;
  wire [7:0] n972;
  wire [15:0] n973;
  wire [15:0] n974;
  wire n975;
  wire [15:0] n976;
  wire [7:0] n977;
  wire [1:0] n978;
  wire [1:0] n979;
  wire [1:0] n980;
  wire n981;
  wire n982;
  wire [4:0] n983;
  wire n984;
  wire n985;
  wire [3:0] n986;
  wire n987;
  wire n988;
  wire [2:0] n989;
  wire n990;
  wire [1:0] n1079;
  wire [2:0] n1080;
  wire n1081;
  wire n1083;
  wire n1084;
  wire [1:0] n1085;
  wire n1087;
  wire n1088;
  wire n1089;
  wire [2:0] n1091;
  wire [2:0] n1092;
  wire [1:0] n1093;
  wire [2:0] n1094;
  wire n1095;
  wire n1097;
  wire n1098;
  wire [1:0] n1099;
  wire n1101;
  wire n1102;
  wire n1103;
  wire [2:0] n1105;
  wire [2:0] n1106;
  wire [1:0] n1107;
  wire [2:0] n1108;
  wire n1109;
  wire [2:0] n1111;
  wire [2:0] n1112;
  wire n1113;
  wire n1115;
  wire n1116;
  wire n1118;
  wire n1119;
  wire n1120;
  wire [2:0] n1122;
  wire [2:0] n1123;
  wire n1124;
  wire n1126;
  wire n1127;
  wire n1128;
  wire n1130;
  wire n1132;
  wire n1134;
  wire n1135;
  wire n1136;
  wire [2:0] n1137;
  wire n1139;
  wire n1140;
  wire n1142;
  wire n1145;
  wire n1146;
  wire [1:0] n1158;
  wire [2:0] n1159;
  wire n1161;
  wire n1163;
  wire n1165;
  wire n1166;
  wire n1167;
  wire n1168;
  wire n1169;
  wire n1171;
  wire n1172;
  wire [2:0] n1173;
  wire n1174;
  wire [2:0] n1176;
  wire n1178;
  wire n1180;
  wire n1182;
  wire n1183;
  wire n1184;
  wire n1185;
  wire n1186;
  wire [1:0] n1187;
  wire n1189;
  wire n1190;
  wire [2:0] n1191;
  wire [2:0] n1193;
  wire n1195;
  wire n1196;
  wire [2:0] n1197;
  wire [2:0] n1199;
  wire n1201;
  wire n1202;
  wire [2:0] n1203;
  wire [2:0] n1205;
  wire n1207;
  wire n1208;
  wire [2:0] n1209;
  wire [15:0] n1211;
  wire n1212;
  wire [15:0] n1213;
  wire [15:0] n1215;
  wire n1219;
  wire n1220;
  wire n1221;
  wire n1222;
  wire n1223;
  wire n1225;
  wire n1226;
  wire n1227;
  wire n1228;
  wire n1229;
  wire n1230;
  wire n1232;
  wire n1234;
  wire n1235;
  wire n1237;
  wire n1238;
  wire n1240;
  wire n1241;
  wire n1243;
  wire n1244;
  wire n1246;
  wire n1247;
  reg n1249;
  reg n1251;
  wire n1253;
  wire n1256;
  wire n1259;
  wire n1261;
  wire n1262;
  wire n1263;
  wire n1265;
  wire n1267;
  wire n1268;
  wire n1270;
  wire n1271;
  wire n1273;
  wire n1274;
  wire n1276;
  wire n1278;
  wire n1279;
  wire n1280;
  wire n1281;
  wire [1:0] n1282;
  wire n1284;
  wire n1286;
  wire n1287;
  wire n1289;
  wire n1290;
  reg n1292;
  reg n1294;
  wire n1295;
  wire n1296;
  wire n1301;
  wire n1302;
  wire [7:0] n1303;
  wire [7:0] n1304;
  wire [7:0] n1305;
  wire [7:0] n1306;
  wire n1308;
  wire n1309;
  wire [7:0] n1310;
  wire [7:0] n1311;
  wire [7:0] n1312;
  wire [7:0] n1313;
  wire n1314;
  wire n1316;
  wire n1318;
  wire n1319;
  wire n1321;
  wire n1323;
  wire n1324;
  wire n1325;
  wire n1326;
  wire [7:0] n1327;
  wire [7:0] n1328;
  wire [7:0] n1329;
  wire [7:0] n1330;
  wire [7:0] \regs.doah ;
  wire [7:0] \regs.doal ;
  wire [7:0] \regs.dobh ;
  wire [7:0] \regs.dobl ;
  wire [7:0] \regs.doch ;
  wire [7:0] \regs.docl ;
  wire [127:0] n1339;
  wire n1344;
  wire n1345;
  wire [7:0] n1346;
  wire [7:0] n1347;
  wire [7:0] n1348;
  wire n1350;
  wire n1352;
  wire n1353;
  wire n1355;
  wire n1356;
  wire n1358;
  wire n1359;
  wire n1361;
  wire n1362;
  wire n1364;
  wire n1365;
  wire n1367;
  wire [7:0] n1368;
  wire n1370;
  wire [7:0] n1371;
  wire n1373;
  wire n1375;
  wire n1377;
  wire [7:0] n1378;
  wire n1380;
  wire [7:0] n1381;
  wire n1383;
  wire n1385;
  wire n1386;
  wire [7:0] n1389;
  wire n1391;
  wire [9:0] n1392;
  reg [7:0] n1395;
  wire n1397;
  wire n1398;
  wire [7:0] n1399;
  wire [7:0] n1400;
  wire [7:0] n1401;
  wire n1403;
  wire n1405;
  wire n1406;
  wire n1408;
  wire n1409;
  wire n1411;
  wire n1412;
  wire n1414;
  wire n1415;
  wire n1417;
  wire n1418;
  wire n1420;
  wire [7:0] n1421;
  wire n1423;
  wire [7:0] n1424;
  wire n1426;
  wire n1428;
  wire [5:0] n1429;
  reg [7:0] n1432;
  wire [7:0] n1433;
  wire [7:0] n1434;
  wire n1442;
  wire n1444;
  wire n1445;
  wire n1447;
  wire n1449;
  wire n1450;
  wire n1452;
  wire n1453;
  wire n1454;
  wire n1457;
  wire n1463;
  wire n1464;
  wire n1465;
  reg n1466_oldnmi_n;
  wire n1469;
  wire n1471;
  wire n1472;
  wire n1473;
  wire n1474;
  wire n1476;
  wire n1477;
  wire n1478;
  wire n1480;
  wire n1482;
  wire n1483;
  wire n1484;
  wire n1485;
  wire n1486;
  wire n1487;
  wire n1488;
  wire n1489;
  wire n1490;
  wire n1491;
  wire n1492;
  wire n1493;
  wire n1494;
  wire n1495;
  wire n1496;
  wire n1497;
  wire n1498;
  wire n1499;
  wire n1500;
  wire n1501;
  wire n1502;
  wire n1503;
  wire n1505;
  wire n1507;
  wire n1509;
  wire n1510;
  wire n1511;
  wire n1512;
  wire n1514;
  wire n1516;
  wire n1518;
  wire n1519;
  wire n1520;
  wire n1521;
  wire n1523;
  wire n1525;
  wire n1527;
  wire n1528;
  wire n1529;
  wire n1531;
  wire n1532;
  wire n1534;
  wire n1535;
  wire n1536;
  wire n1538;
  wire n1540;
  wire n1542;
  wire [2:0] n1544;
  wire n1546;
  wire n1550;
  wire [2:0] n1552;
  wire n1553;
  wire n1554;
  wire n1556;
  wire n1557;
  wire n1558;
  wire n1559;
  wire n1561;
  wire n1562;
  wire n1563;
  wire n1564;
  wire n1566;
  wire n1567;
  wire n1568;
  wire n1569;
  wire n1571;
  wire n1573;
  wire n1576;
  wire n1578;
  wire n1579;
  wire n1581;
  wire n1583;
  wire n1587;
  wire [2:0] n1590;
  wire n1592;
  wire [2:0] n1594;
  wire n1595;
  wire n1596;
  wire n1597;
  wire n1598;
  wire n1599;
  wire n1600;
  wire [2:0] n1601;
  wire n1602;
  wire n1603;
  wire n1604;
  wire n1605;
  wire n1606;
  wire n1607;
  wire [2:0] n1609;
  wire n1610;
  wire n1611;
  wire n1612;
  wire [2:0] n1613;
  wire n1614;
  wire n1615;
  wire n1616;
  wire [2:0] n1618;
  wire [2:0] n1619;
  wire n1620;
  wire n1621;
  wire n1624;
  wire n1625;
  wire [2:0] n1626;
  wire n1627;
  wire n1628;
  wire n1629;
  wire n1630;
  wire n1632;
  wire n1633;
  wire n1634;
  wire n1635;
  wire n1636;
  wire [2:0] n1638;
  wire [2:0] n1639;
  wire n1640;
  wire [2:0] n1641;
  wire [2:0] n1642;
  wire n1643;
  wire n1644;
  wire n1645;
  wire n1647;
  wire n1648;
  wire [2:0] n1649;
  wire n1650;
  wire n1651;
  wire n1652;
  wire [2:0] n1653;
  wire [2:0] n1654;
  wire n1655;
  wire n1656;
  wire n1657;
  wire n1659;
  wire n1661;
  wire [2:0] n1662;
  wire n1663;
  wire n1664;
  wire n1665;
  wire [2:0] n1666;
  wire [2:0] n1667;
  wire n1668;
  wire n1669;
  wire n1670;
  wire n1671;
  wire n1672;
  wire [2:0] n1673;
  wire n1674;
  wire n1675;
  wire n1677;
  wire n1679;
  wire n1680;
  wire [2:0] n1681;
  wire [2:0] n1682;
  wire n1683;
  wire n1684;
  wire n1685;
  wire n1686;
  wire n1687;
  wire n1688;
  wire [2:0] n1689;
  wire n1690;
  wire n1691;
  wire n1692;
  wire n1693;
  wire n1694;
  wire n1695;
  wire [2:0] n1696;
  wire [2:0] n1697;
  wire n1698;
  wire n1699;
  wire n1700;
  wire n1701;
  wire n1702;
  wire n1703;
  wire [2:0] n1704;
  wire n1705;
  wire n1706;
  wire n1707;
  wire n1708;
  wire n1709;
  wire n1710;
  wire n1761;
  wire n1762;
  wire n1763;
  wire [15:0] n1765;
  wire [15:0] n1766;
  wire [15:0] n1767;
  reg n1768;
  wire n1769;
  reg n1770;
  reg [15:0] n1771;
  reg [7:0] n1772;
  reg [7:0] n1773;
  reg [7:0] n1774;
  reg [7:0] n1775;
  reg [7:0] n1776;
  reg [7:0] n1777;
  reg [7:0] n1778;
  reg [15:0] n1779;
  reg [15:0] n1780;
  wire [2:0] n1781;
  reg [2:0] n1782;
  wire [2:0] n1783;
  reg [2:0] n1784;
  wire [2:0] n1785;
  reg [2:0] n1786;
  reg n1787;
  reg [15:0] n1788;
  reg [7:0] n1789;
  reg [1:0] n1790;
  wire [15:0] n1791;
  reg [15:0] n1792;
  reg [2:0] n1793;
  reg [2:0] n1794;
  reg n1795;
  reg n1796;
  reg n1797;
  reg n1798;
  reg n1799;
  reg n1800;
  reg [1:0] n1801;
  reg [1:0] n1802;
  reg [2:0] n1803;
  reg n1804;
  reg n1805;
  reg n1806;
  reg n1807;
  reg n1808;
  wire n1809;
  reg n1810;
  wire [7:0] n1811;
  reg [7:0] n1812;
  wire [7:0] n1813;
  reg [7:0] n1814;
  reg [4:0] n1815;
  reg n1816;
  reg n1817;
  reg [3:0] n1818;
  reg n1819;
  reg n1820;
  reg [2:0] n1821;
  reg n1822;
  reg n1823;
  reg n1824;
  wire n1825;
  wire n1826;
  reg n1827;
  assign m1_n = n1768; //(module output)
  assign iorq = iorq_i; //(module output)
  assign noread = \mcode.noread ; //(module output)
  assign write = \mcode.write ; //(module output)
  assign rfsh_n = n1770; //(module output)
  assign halt_n = n1463; //(module output)
  assign busak_n = n1464; //(module output)
  assign a = n1771; //(module output)
  assign \do  = n1772; //(module output)
  assign mc = mcycle; //(module output)
  assign ts = tstate; //(module output)
  assign intcycle_n = n1465; //(module output)
  assign inte = inte_ff1; //(module output)
  assign stop = i_djnz; //(module output)
  assign \reg  = n201; //(module output)
  /*# T80.vhd:139:16 */
  assign acc = n1773; // (signal)
  /*# T80.vhd:139:21 */
  assign f = n1774; // (signal)
  /*# T80.vhd:140:16 */
  assign ap = n1775; // (signal)
  /*# T80.vhd:140:20 */
  assign fp = n1776; // (signal)
  /*# T80.vhd:141:16 */
  assign i = n1777; // (signal)
  /*# T80.vhd:142:16 */
  assign r = n1778; // (signal)
  /*# T80.vhd:143:16 */
  assign sp = n1779; // (signal)
  /*# T80.vhd:143:20 */
  assign pc = n1780; // (signal)
  /*# T80.vhd:145:16 */
  assign regdih = n1329; // (signal)
  /*# T80.vhd:146:16 */
  assign regdil = n1330; // (signal)
  /*# T80.vhd:147:16 */
  assign regbusa = n1765; // (signal)
  /*# T80.vhd:148:16 */
  assign regbusb = n1766; // (signal)
  /*# T80.vhd:149:16 */
  assign regbusc = n1767; // (signal)
  /*# T80.vhd:150:16 */
  assign regaddra_r = n1782; // (signal)
  /*# T80.vhd:151:16 */
  assign regaddra = n1173; // (signal)
  /*# T80.vhd:152:16 */
  assign regaddrb_r = n1784; // (signal)
  /*# T80.vhd:153:16 */
  assign regaddrb = n1209; // (signal)
  /*# T80.vhd:154:16 */
  assign regaddrc = n1786; // (signal)
  /*# T80.vhd:155:16 */
  assign regweh = n1295; // (signal)
  /*# T80.vhd:156:16 */
  assign regwel = n1296; // (signal)
  /*# T80.vhd:157:16 */
  assign alternate = n1787; // (signal)
  /*# T80.vhd:160:16 */
  assign wz = n1788; // (signal)
  /*# T80.vhd:161:16 */
  assign ir = n1789; // (signal)
  /*# T80.vhd:162:16 */
  assign iset = n1790; // (signal)
  /*# T80.vhd:163:16 */
  assign regbusa_r = n1792; // (signal)
  /*# T80.vhd:165:16 */
  assign id16 = n1213; // (signal)
  /*# T80.vhd:166:16 */
  assign save_mux = n299; // (signal)
  /*# T80.vhd:168:16 */
  assign tstate = n1793; // (signal)
  /*# T80.vhd:169:16 */
  assign mcycle = n1794; // (signal)
  /*# T80.vhd:170:16 */
  assign inte_ff1 = n1795; // (signal)
  /*# T80.vhd:171:16 */
  assign inte_ff2 = n1796; // (signal)
  /*# T80.vhd:172:16 */
  assign halt_ff = n1797; // (signal)
  /*# T80.vhd:173:16 */
  assign busreq_s = n1798; // (signal)
  /*# T80.vhd:174:16 */
  assign busack = n1799; // (signal)
  /*# T80.vhd:175:16 */
  assign clken = n272; // (signal)
  /*# T80.vhd:176:16 */
  assign nmi_s = n1800; // (signal)
  /*# T80.vhd:177:16 */
  assign istatus = n1801; // (signal)
  /*# T80.vhd:179:16 */
  assign di_reg = di; // (signal)
  /*# T80.vhd:180:16 */
  assign t_res = n275; // (signal)
  /*# T80.vhd:181:16 */
  assign xy_state = n1802; // (signal)
  /*# T80.vhd:182:16 */
  assign pre_xy_f_m = n1803; // (signal)
  /*# T80.vhd:183:16 */
  assign nextis_xy_fetch = n297; // (signal)
  /*# T80.vhd:184:16 */
  assign xy_ind = n1804; // (signal)
  /*# T80.vhd:185:16 */
  assign no_btr = n1805; // (signal)
  /*# T80.vhd:186:16 */
  assign btr_r = n1806; // (signal)
  /*# T80.vhd:187:16 */
  assign auto_wait = n1763; // (signal)
  /*# T80.vhd:188:16 */
  assign auto_wait_t1 = n1807; // (signal)
  /*# T80.vhd:189:16 */
  assign auto_wait_t2 = n1808; // (signal)
  /*# T80.vhd:190:16 */
  assign incdecz = n1810; // (signal)
  /*# T80.vhd:193:16 */
  assign busb = n1812; // (signal)
  /*# T80.vhd:194:16 */
  assign busa = n1814; // (signal)
  /*# T80.vhd:199:16 */
  assign read_to_reg_r = n1815; // (signal)
  /*# T80.vhd:200:16 */
  assign arith16_r = n1816; // (signal)
  /*# T80.vhd:201:16 */
  assign z16_r = n1817; // (signal)
  /*# T80.vhd:202:16 */
  assign alu_op_r = n1818; // (signal)
  /*# T80.vhd:203:16 */
  assign save_alu_r = n1819; // (signal)
  /*# T80.vhd:204:16 */
  assign preservec_r = n1820; // (signal)
  /*# T80.vhd:205:16 */
  assign mcycles = n1821; // (signal)
  /*# T80.vhd:210:16 */
  assign intcycle = n1822; // (signal)
  /*# T80.vhd:211:16 */
  assign nmicycle = n1823; // (signal)
  /*# T80.vhd:249:16 */
  assign i_rxdd = n1824; // (signal)
  /*# T80.vhd:261:25 */
  assign n189 = {inte_ff2, inte_ff1};
  /*# T80.vhd:261:36 */
  assign n190 = {n189, istatus};
  /*# T80.vhd:261:46 */
  assign n191 = {n190, dor};
  /*# T80.vhd:261:52 */
  assign n192 = {n191, pc};
  /*# T80.vhd:261:75 */
  assign n193 = {n192, sp};
  /*# T80.vhd:261:98 */
  assign n194 = {n193, r};
  /*# T80.vhd:261:120 */
  assign n195 = {n194, i};
  /*# T80.vhd:261:124 */
  assign n196 = {n195, fp};
  /*# T80.vhd:261:129 */
  assign n197 = {n196, ap};
  /*# T80.vhd:261:134 */
  assign n198 = {n197, f};
  /*# T80.vhd:261:138 */
  assign n199 = {n198, acc};
  /*# T80.vhd:261:159 */
  assign n200 = ~alternate;
  /*# T80.vhd:261:144 */
  assign n201 = n200 ? n199 : n219;
  /*# T80.vhd:262:40 */
  assign n202 = {inte_ff2, inte_ff1};
  /*# T80.vhd:262:51 */
  assign n203 = {n202, istatus};
  /*# T80.vhd:262:66 */
  assign n204 = dor[127:112]; // extract
  /*# T80.vhd:262:61 */
  assign n205 = {n203, n204};
  /*# T80.vhd:262:88 */
  assign n206 = dor[47:0]; // extract
  /*# T80.vhd:262:83 */
  assign n207 = {n205, n206};
  /*# T80.vhd:262:107 */
  assign n208 = dor[63:48]; // extract
  /*# T80.vhd:262:102 */
  assign n209 = {n207, n208};
  /*# T80.vhd:262:127 */
  assign n210 = dor[111:64]; // extract
  /*# T80.vhd:262:122 */
  assign n211 = {n209, n210};
  /*# T80.vhd:262:143 */
  assign n212 = {n211, pc};
  /*# T80.vhd:263:70 */
  assign n213 = {n212, sp};
  /*# T80.vhd:263:93 */
  assign n214 = {n213, r};
  /*# T80.vhd:263:115 */
  assign n215 = {n214, i};
  /*# T80.vhd:263:119 */
  assign n216 = {n215, fp};
  /*# T80.vhd:263:124 */
  assign n217 = {n216, ap};
  /*# T80.vhd:263:129 */
  assign n218 = {n217, f};
  /*# T80.vhd:263:133 */
  assign n219 = {n218, acc};
  /*# T80.vhd:265:9 */
  t80_mcode_Brtl_0_0_1_2_3_4_5_6_7 mcode (
    .ir(ir),
    .iset(iset),
    .mcycle(mcycle),
    .f(f),
    .nmicycle(nmicycle),
    .intcycle(intcycle),
    .xy_state(xy_state),
    .mcycles(mcycles_d),
    .tstates(tstates),
    .prefix(prefix),
    .inc_pc(inc_pc),
    .inc_wz(inc_wz),
    .incdec_16(incdec_16),
    .read_to_reg(read_to_reg),
    .read_to_acc(read_to_acc),
    .set_busa_to(set_busa_to),
    .set_busb_to(set_busb_to),
    .alu_op(alu_op),
    .save_alu(save_alu),
    .preservec(preservec),
    .arith16(arith16),
    .set_addr_to(set_addr_to),
    .iorq(iorq_i),
    .jump(jump),
    .jumpe(jumpe),
    .jumpxy(jumpxy),
    .call(call),
    .rstp(rstp),
    .ldz(ldz),
    .ldw(ldw),
    .ldsphl(ldsphl),
    .special_ld(special_ld),
    .exchangedh(exchangedh),
    .exchangerp(exchangerp),
    .exchangeaf(exchangeaf),
    .exchangers(exchangers),
    .i_djnz(i_djnz),
    .i_cpl(i_cpl),
    .i_ccf(i_ccf),
    .i_scf(i_scf),
    .i_retn(i_retn),
    .i_bt(i_bt),
    .i_bc(i_bc),
    .i_btr(i_btr),
    .i_rld(i_rld),
    .i_rrd(i_rrd),
    .i_inrc(i_inrc),
    .setwz(setwz),
    .setdi(setdi),
    .setei(setei),
    .imode(imode),
    .halt(halt),
    .noread(\mcode.noread ),
    .write(\mcode.write ),
    .xybit_undoc(xybit_undoc));
  /*# T80.vhd:333:9 */
  t80_alu_Brtl_0_0_1_2_3_4_5_6_7 alu (
    .arith16(arith16_r),
    .z16(z16_r),
    .wz(wz),
    .xy_state(xy_state),
    .alu_op(alu_op_r),
    .ir(n268),
    .iset(iset),
    .busa(busa),
    .busb(busb),
    .f_in(f),
    .q(alu_q),
    .f_out(f_out));
  /*# T80.vhd:350:38 */
  assign n268 = ir[5:0]; // extract
  /*# T80.vhd:358:26 */
  assign n271 = ~busack;
  /*# T80.vhd:358:22 */
  assign n272 = cen & n271;
  /*# T80.vhd:360:34 */
  assign n274 = tstate == tstates;
  /*# T80.vhd:360:22 */
  assign n275 = n274 ? 1'b1 : 1'b0;
  /*# T80.vhd:362:46 */
  assign n279 = xy_state != 2'b00;
  /*# T80.vhd:362:65 */
  assign n280 = ~xy_ind;
  /*# T80.vhd:362:54 */
  assign n281 = n280 & n279;
  /*# T80.vhd:363:71 */
  assign n283 = set_addr_to == 3'b010;
  /*# T80.vhd:364:65 */
  assign n285 = mcycle == 3'b001;
  /*# T80.vhd:364:80 */
  assign n287 = ir == 8'b11001011;
  /*# T80.vhd:364:73 */
  assign n288 = n287 & n285;
  /*# T80.vhd:363:78 */
  assign n289 = n283 | n288;
  /*# T80.vhd:365:65 */
  assign n291 = mcycle == 3'b001;
  /*# T80.vhd:365:80 */
  assign n293 = ir == 8'b00110110;
  /*# T80.vhd:365:73 */
  assign n294 = n293 & n291;
  /*# T80.vhd:364:94 */
  assign n295 = n289 | n294;
  /*# T80.vhd:362:71 */
  assign n296 = n295 & n281;
  /*# T80.vhd:362:32 */
  assign n297 = n296 ? 1'b1 : 1'b0;
  /*# T80.vhd:367:26 */
  assign n299 = exchangerp ? busb : n301;
  /*# T80.vhd:368:40 */
  assign n300 = ~save_alu_r;
  /*# T80.vhd:367:48 */
  assign n301 = n300 ? di_reg : alu_q;
  /*# T80.vhd:375:28 */
  assign n306 = ~reset_n;
  /*# T80.vhd:408:43 */
  assign n308 = dir[7:0]; // extract
  /*# T80.vhd:409:43 */
  assign n309 = dir[15:8]; // extract
  /*# T80.vhd:410:43 */
  assign n310 = dir[23:16]; // extract
  /*# T80.vhd:411:43 */
  assign n311 = dir[31:24]; // extract
  /*# T80.vhd:412:43 */
  assign n312 = dir[39:32]; // extract
  /*# T80.vhd:413:52 */
  assign n313 = dir[47:40]; // extract
  /*# T80.vhd:414:52 */
  assign n314 = dir[63:48]; // extract
  /*# T80.vhd:415:52 */
  assign n315 = dir[79:64]; // extract
  /*# T80.vhd:416:43 */
  assign n316 = dir[79:64]; // extract
  /*# T80.vhd:417:47 */
  assign n317 = dir[209:208]; // extract
  /*# T80.vhd:426:42 */
  assign n319 = imode != 2'b11;
  /*# T80.vhd:419:25 */
  assign n320 = n951 ? imode : istatus;
  /*# T80.vhd:432:41 */
  assign n322 = iset == 2'b10;
  /*# T80.vhd:432:58 */
  assign n323 = alu_op[2]; // extract
  /*# T80.vhd:432:62 */
  assign n324 = ~n323;
  /*# T80.vhd:432:48 */
  assign n325 = n324 & n322;
  /*# T80.vhd:432:78 */
  assign n326 = alu_op[0]; // extract
  /*# T80.vhd:432:68 */
  assign n327 = n326 & n325;
  /*# T80.vhd:432:99 */
  assign n329 = mcycle == 3'b011;
  /*# T80.vhd:432:88 */
  assign n330 = n329 & n327;
  /*# T80.vhd:432:33 */
  assign n333 = n330 ? 1'b1 : 1'b0;
  /*# T80.vhd:438:44 */
  assign n335 = mcycle == 3'b001;
  /*# T80.vhd:438:62 */
  assign n336 = tstate[2]; // extract
  /*# T80.vhd:438:66 */
  assign n337 = ~n336;
  /*# T80.vhd:438:52 */
  assign n338 = n337 & n335;
  /*# T80.vhd:441:51 */
  assign n340 = tstate == 3'b010;
  /*# T80.vhd:441:55 */
  assign n341 = wait_n & n340;
  /*# T80.vhd:445:75 */
  assign n342 = r[6:0]; // extract
  /*# T80.vhd:445:88 */
  assign n344 = n342 + 7'b0000001;
  /*# T80.vhd:448:57 */
  assign n345 = ~jump;
  /*# T80.vhd:448:72 */
  assign n346 = ~call;
  /*# T80.vhd:448:63 */
  assign n347 = n346 & n345;
  /*# T80.vhd:448:91 */
  assign n348 = ~nmicycle;
  /*# T80.vhd:448:78 */
  assign n349 = n348 & n347;
  /*# T80.vhd:448:110 */
  assign n350 = ~intcycle;
  /*# T80.vhd:448:97 */
  assign n351 = n350 & n349;
  /*# T80.vhd:448:139 */
  assign n352 = halt_ff | halt;
  /*# T80.vhd:448:120 */
  assign n353 = ~n352;
  /*# T80.vhd:448:116 */
  assign n354 = n353 & n351;
  /*# T80.vhd:449:66 */
  assign n356 = pc + 16'b0000000000000001;
  /*# T80.vhd:441:41 */
  assign n357 = n399 ? n356 : pc;
  /*# T80.vhd:452:79 */
  assign n359 = istatus == 2'b01;
  /*# T80.vhd:452:67 */
  assign n360 = n359 & intcycle;
  /*# T80.vhd:454:100 */
  assign n362 = istatus == 2'b10;
  /*# T80.vhd:454:88 */
  assign n363 = n362 & intcycle;
  /*# T80.vhd:454:69 */
  assign n364 = halt_ff | n363;
  /*# T80.vhd:454:108 */
  assign n365 = n364 | nmicycle;
  /*# T80.vhd:454:49 */
  assign n367 = n365 ? 8'b00000000 : dinst;
  /*# T80.vhd:452:49 */
  assign n369 = n360 ? 8'b11111111 : n367;
  /*# T80.vhd:461:59 */
  assign n371 = prefix != 2'b00;
  /*# T80.vhd:462:67 */
  assign n373 = prefix == 2'b11;
  /*# T80.vhd:463:70 */
  assign n374 = ir[5]; // extract
  /*# T80.vhd:463:65 */
  assign n377 = n374 ? 2'b10 : 2'b01;
  /*# T80.vhd:469:75 */
  assign n379 = prefix == 2'b10;
  /*# T80.vhd:469:65 */
  assign n381 = n379 ? 2'b00 : xy_state;
  /*# T80.vhd:469:65 */
  assign n383 = n379 ? 1'b0 : xy_ind;
  /*# T80.vhd:462:57 */
  assign n385 = n373 ? 2'b00 : prefix;
  /*# T80.vhd:462:57 */
  assign n386 = n373 ? n377 : n381;
  /*# T80.vhd:462:57 */
  assign n387 = n373 ? xy_ind : n383;
  /*# T80.vhd:461:49 */
  assign n389 = n371 ? n385 : 2'b00;
  /*# T80.vhd:461:49 */
  assign n392 = n371 ? n386 : 2'b00;
  /*# T80.vhd:461:49 */
  assign n394 = n371 ? n387 : 1'b0;
  /*# T80.vhd:441:41 */
  assign n395 = {i, r};
  /*# T80.vhd:441:41 */
  assign n396 = n341 ? n395 : n1771;
  /*# T80.vhd:142:16 */
  assign n397 = r[6:0]; // extract
  /*# T80.vhd:438:33 */
  assign n398 = n711 ? n344 : n397;
  /*# T80.vhd:441:41 */
  assign n399 = n354 & n341;
  /*# T80.vhd:441:41 */
  assign n400 = n341 ? n369 : ir;
  /*# T80.vhd:441:41 */
  assign n401 = n341 ? n389 : iset;
  /*# T80.vhd:419:25 */
  assign n402 = n952 ? n392 : xy_state;
  /*# T80.vhd:441:41 */
  assign n403 = n341 ? n394 : xy_ind;
  /*# T80.vhd:484:51 */
  assign n405 = mcycle == 3'b110;
  /*# T80.vhd:486:59 */
  assign n407 = prefix == 2'b01;
  /*# T80.vhd:484:41 */
  assign n409 = n410 ? 2'b01 : iset;
  /*# T80.vhd:484:41 */
  assign n410 = n407 & n405;
  /*# T80.vhd:484:41 */
  assign n412 = n405 ? 1'b1 : xy_ind;
  /*# T80.vhd:492:64 */
  assign n413 = i_bt | i_bc;
  /*# T80.vhd:492:72 */
  assign n414 = n413 | i_btr;
  /*# T80.vhd:492:86 */
  assign n415 = ~no_btr;
  /*# T80.vhd:492:82 */
  assign n416 = n414 & n415;
  /*# T80.vhd:495:76 */
  assign n417 = wz[7:0]; // extract
  /*# T80.vhd:497:86 */
  assign n418 = wz[7:0]; // extract
  /*# T80.vhd:501:66 */
  assign n419 = call | rstp;
  /*# T80.vhd:504:62 */
  assign n420 = mcycle == mcycles;
  /*# T80.vhd:504:72 */
  assign n421 = nmicycle & n420;
  /*# T80.vhd:507:62 */
  assign n423 = mcycle == 3'b011;
  /*# T80.vhd:507:70 */
  assign n424 = intcycle & n423;
  /*# T80.vhd:507:101 */
  assign n426 = istatus == 2'b10;
  /*# T80.vhd:507:89 */
  assign n427 = n426 & n424;
  /*# T80.vhd:509:76 */
  assign n428 = wz[7:0]; // extract
  /*# T80.vhd:511:86 */
  assign n429 = wz[7:0]; // extract
  /*# T80.vhd:515:77 */
  assign n431 = xy_state == 2'b00;
  /*# T80.vhd:518:73 */
  assign n432 = nextis_xy_fetch ? pc : wz;
  /*# T80.vhd:515:65 */
  assign n433 = n431 ? regbusc : n432;
  /*# T80.vhd:514:57 */
  assign n435 = set_addr_to == 3'b010;
  /*# T80.vhd:535:76 */
  assign n436 = {acc, di_reg};
  /*# T80.vhd:535:86 */
  assign n439 = n436 + 16'b0000000000000001;
  /*# T80.vhd:524:57 */
  assign n441 = set_addr_to == 3'b100;
  /*# T80.vhd:536:57 */
  assign n443 = set_addr_to == 3'b101;
  /*# T80.vhd:545:82 */
  assign n445 = setwz == 2'b01;
  /*# T80.vhd:546:95 */
  assign n448 = regbusc + 16'b0000000000000001;
  /*# T80.vhd:545:73 */
  assign n449 = n445 ? n448 : wz;
  /*# T80.vhd:548:82 */
  assign n451 = setwz == 2'b10;
  /*# T80.vhd:549:106 */
  assign n452 = regbusc[7:0]; // extract
  /*# T80.vhd:549:119 */
  assign n455 = n452 + 8'b00000001;
  /*# T80.vhd:548:73 */
  assign n456 = {acc, n455};
  /*# T80.vhd:548:73 */
  assign n457 = n451 ? n456 : n449;
  /*# T80.vhd:538:57 */
  assign n459 = set_addr_to == 3'b000;
  /*# T80.vhd:555:74 */
  assign n461 = setwz == 2'b10;
  /*# T80.vhd:556:98 */
  assign n462 = regbusc[7:0]; // extract
  /*# T80.vhd:556:111 */
  assign n465 = n462 + 8'b00000001;
  /*# T80.vhd:555:65 */
  assign n466 = {acc, n465};
  /*# T80.vhd:555:65 */
  assign n467 = n461 ? n466 : wz;
  /*# T80.vhd:553:57 */
  assign n469 = set_addr_to == 3'b001;
  /*# T80.vhd:561:108 */
  assign n471 = wz + 16'b0000000000000001;
  /*# T80.vhd:564:92 */
  assign n472 = wz[7:0]; // extract
  /*# T80.vhd:565:82 */
  assign n474 = setwz == 2'b10;
  /*# T80.vhd:566:101 */
  assign n475 = wz[7:0]; // extract
  /*# T80.vhd:566:114 */
  assign n478 = n475 + 8'b00000001;
  /*# T80.vhd:565:73 */
  assign n479 = {acc, n478};
  /*# T80.vhd:565:73 */
  assign n480 = n474 ? n479 : wz;
  /*# T80.vhd:560:65 */
  assign n481 = {di_reg, n472};
  /*# T80.vhd:560:65 */
  assign n482 = inc_wz ? n471 : n481;
  /*# T80.vhd:560:65 */
  assign n483 = inc_wz ? wz : n480;
  /*# T80.vhd:559:57 */
  assign n485 = set_addr_to == 3'b110;
  /*# T80.vhd:513:57 */
  assign n486 = {n485, n469, n459, n443, n441, n435};
  /*# T80.vhd:515:65 */
  assign n487 = n433[7:0]; // extract
  /*# T80.vhd:143:16 */
  assign n488 = sp[7:0]; // extract
  /*# T80.vhd:149:16 */
  assign n489 = regbusc[7:0]; // extract
  /*# T80.vhd:149:16 */
  assign n490 = regbusc[7:0]; // extract
  /*# T80.vhd:560:65 */
  assign n491 = n482[7:0]; // extract
  /*# T80.vhd:143:20 */
  assign n492 = pc[7:0]; // extract
  /*# T80.vhd:513:57 */
  always @*
    case (n486)
      6'b100000: n493 = n491;
      6'b010000: n493 = n490;
      6'b001000: n493 = n489;
      6'b000100: n493 = n488;
      6'b000010: n493 = di_reg;
      6'b000001: n493 = n487;
      default: n493 = n492;
    endcase
  /*# T80.vhd:515:65 */
  assign n494 = n433[15:8]; // extract
  /*# T80.vhd:143:16 */
  assign n495 = sp[15:8]; // extract
  /*# T80.vhd:149:16 */
  assign n496 = regbusc[15:8]; // extract
  /*# T80.vhd:149:16 */
  assign n497 = regbusc[15:8]; // extract
  /*# T80.vhd:560:65 */
  assign n498 = n482[15:8]; // extract
  /*# T80.vhd:143:20 */
  assign n499 = pc[15:8]; // extract
  /*# T80.vhd:513:57 */
  always @*
    case (n486)
      6'b100000: n500 = n498;
      6'b010000: n500 = n497;
      6'b001000: n500 = n496;
      6'b000100: n500 = n495;
      6'b000010: n500 = acc;
      6'b000001: n500 = n494;
      default: n500 = n499;
    endcase
  /*# T80.vhd:513:57 */
  always @*
    case (n486)
      6'b100000: n501 = n483;
      6'b010000: n501 = n467;
      6'b001000: n501 = n457;
      6'b000100: n501 = wz;
      6'b000010: n501 = n439;
      6'b000001: n501 = wz;
      default: n501 = wz;
    endcase
  /*# T80.vhd:507:49 */
  assign n502 = {n500, n493};
  /*# T80.vhd:507:49 */
  assign n503 = {i, n428};
  /*# T80.vhd:507:49 */
  assign n504 = n427 ? n503 : n502;
  /*# T80.vhd:507:49 */
  assign n505 = {i, n429};
  /*# T80.vhd:507:49 */
  assign n506 = n427 ? n505 : pc;
  /*# T80.vhd:507:49 */
  assign n507 = n427 ? wz : n501;
  /*# T80.vhd:504:49 */
  assign n509 = n421 ? 16'b0000000001100110 : n504;
  /*# T80.vhd:504:49 */
  assign n511 = n421 ? 16'b0000000001100110 : n506;
  /*# T80.vhd:504:49 */
  assign n512 = n421 ? wz : n507;
  /*# T80.vhd:501:49 */
  assign n513 = n419 ? wz : n509;
  /*# T80.vhd:501:49 */
  assign n514 = n419 ? wz : n511;
  /*# T80.vhd:501:49 */
  assign n515 = n419 ? wz : n512;
  /*# T80.vhd:498:49 */
  assign n516 = jumpxy ? regbusc : n513;
  /*# T80.vhd:498:49 */
  assign n517 = jumpxy ? regbusc : n514;
  /*# T80.vhd:498:49 */
  assign n518 = jumpxy ? wz : n515;
  /*# T80.vhd:493:49 */
  assign n519 = {di_reg, n417};
  /*# T80.vhd:493:49 */
  assign n520 = jump ? n519 : n516;
  /*# T80.vhd:493:49 */
  assign n521 = {di_reg, n418};
  /*# T80.vhd:493:49 */
  assign n522 = jump ? n521 : n517;
  /*# T80.vhd:493:49 */
  assign n523 = jump ? wz : n518;
  /*# T80.vhd:575:58 */
  assign n525 = setwz == 2'b11;
  /*# T80.vhd:575:49 */
  assign n526 = n525 ? id16 : n523;
  /*# T80.vhd:584:64 */
  assign n527 = ~acc;
  /*# T80.vhd:585:77 */
  assign n528 = acc[5]; // extract
  /*# T80.vhd:585:70 */
  assign n529 = ~n528;
  /*# T80.vhd:587:77 */
  assign n531 = acc[3]; // extract
  /*# T80.vhd:587:70 */
  assign n532 = ~n531;
  /*# T80.vhd:491:41 */
  assign n534 = n562 ? n527 : acc;
  /*# T80.vhd:582:49 */
  assign n535 = {n529, 1'b1, n532};
  /*# T80.vhd:139:21 */
  assign n536 = f[1]; // extract
  /*# T80.vhd:582:49 */
  assign n537 = i_cpl ? 1'b1 : n536;
  /*# T80.vhd:139:21 */
  assign n538 = f[5:3]; // extract
  /*# T80.vhd:582:49 */
  assign n539 = i_cpl ? n535 : n538;
  /*# T80.vhd:592:75 */
  assign n540 = f[0]; // extract
  /*# T80.vhd:592:70 */
  assign n541 = ~n540;
  /*# T80.vhd:593:73 */
  assign n542 = acc[5]; // extract
  /*# T80.vhd:594:71 */
  assign n543 = f[0]; // extract
  /*# T80.vhd:595:73 */
  assign n544 = acc[3]; // extract
  /*# T80.vhd:590:49 */
  assign n546 = {1'b0, n541};
  /*# T80.vhd:590:49 */
  assign n547 = {n542, n543, n544};
  /*# T80.vhd:139:21 */
  assign n548 = f[0]; // extract
  /*# T80.vhd:139:21 */
  assign n549 = {n537, n548};
  /*# T80.vhd:590:49 */
  assign n550 = i_ccf ? n546 : n549;
  /*# T80.vhd:590:49 */
  assign n551 = i_ccf ? n547 : n539;
  /*# T80.vhd:601:73 */
  assign n553 = acc[5]; // extract
  /*# T80.vhd:603:73 */
  assign n555 = acc[3]; // extract
  /*# T80.vhd:598:49 */
  assign n557 = {1'b0, 1'b1};
  /*# T80.vhd:598:49 */
  assign n558 = {n553, 1'b0, n555};
  /*# T80.vhd:598:49 */
  assign n559 = i_scf ? n557 : n550;
  /*# T80.vhd:598:49 */
  assign n560 = i_scf ? n558 : n551;
  /*# T80.vhd:491:41 */
  assign n561 = t_res ? n520 : n1771;
  /*# T80.vhd:491:41 */
  assign n562 = i_cpl & t_res;
  /*# T80.vhd:139:21 */
  assign n563 = f[1:0]; // extract
  /*# T80.vhd:491:41 */
  assign n564 = t_res ? n559 : n563;
  /*# T80.vhd:139:21 */
  assign n565 = f[5:3]; // extract
  /*# T80.vhd:491:41 */
  assign n566 = t_res ? n560 : n565;
  /*# T80.vhd:491:41 */
  assign n567 = t_res ? n522 : pc;
  /*# T80.vhd:491:41 */
  assign n568 = t_res ? n526 : wz;
  /*# T80.vhd:491:41 */
  assign n569 = t_res ? n416 : btr_r;
  /*# T80.vhd:491:41 */
  assign n571 = t_res ? alu_op : 4'b0000;
  /*# T80.vhd:491:41 */
  assign n573 = t_res ? save_alu : 1'b0;
  /*# T80.vhd:608:52 */
  assign n575 = tstate == 3'b010;
  /*# T80.vhd:608:56 */
  assign n576 = i_btr & n575;
  /*# T80.vhd:608:78 */
  assign n577 = ir[0]; // extract
  /*# T80.vhd:608:72 */
  assign n578 = n577 & n576;
  /*# T80.vhd:608:100 */
  assign n580 = tstate == 3'b001;
  /*# T80.vhd:608:104 */
  assign n581 = i_btr & n580;
  /*# T80.vhd:608:126 */
  assign n582 = ir[0]; // extract
  /*# T80.vhd:608:130 */
  assign n583 = ~n582;
  /*# T80.vhd:608:120 */
  assign n584 = n583 & n581;
  /*# T80.vhd:608:89 */
  assign n585 = n578 | n584;
  /*# T80.vhd:609:61 */
  assign n587 = {1'b0, di_reg};
  /*# T80.vhd:609:101 */
  assign n588 = id16[7:0]; // extract
  /*# T80.vhd:609:78 */
  assign n590 = {1'b0, n588};
  /*# T80.vhd:609:71 */
  assign n591 = n587 + n590;
  /*# T80.vhd:610:68 */
  assign n592 = di_reg[7]; // extract
  /*# T80.vhd:611:65 */
  assign n593 = n591[8]; // extract
  /*# T80.vhd:612:65 */
  assign n594 = n591[8]; // extract
  /*# T80.vhd:613:61 */
  assign n596 = n591 & 9'b000000111;
  /*# T80.vhd:613:86 */
  assign n598 = {1'b0, busa};
  /*# T80.vhd:613:78 */
  assign n599 = n596 ^ n598;
  /*# T80.vhd:614:70 */
  assign n600 = n599[0]; // extract
  /*# T80.vhd:614:81 */
  assign n601 = n599[1]; // extract
  /*# T80.vhd:614:74 */
  assign n602 = n600 ^ n601;
  /*# T80.vhd:614:92 */
  assign n603 = n599[2]; // extract
  /*# T80.vhd:614:85 */
  assign n604 = n602 ^ n603;
  /*# T80.vhd:614:103 */
  assign n605 = n599[3]; // extract
  /*# T80.vhd:614:96 */
  assign n606 = n604 ^ n605;
  /*# T80.vhd:614:114 */
  assign n607 = n599[4]; // extract
  /*# T80.vhd:614:107 */
  assign n608 = n606 ^ n607;
  /*# T80.vhd:614:125 */
  assign n609 = n599[5]; // extract
  /*# T80.vhd:614:118 */
  assign n610 = n608 ^ n609;
  /*# T80.vhd:614:136 */
  assign n611 = n599[6]; // extract
  /*# T80.vhd:614:129 */
  assign n612 = n610 ^ n611;
  /*# T80.vhd:614:147 */
  assign n613 = n599[7]; // extract
  /*# T80.vhd:614:140 */
  assign n614 = n612 ^ n613;
  /*# T80.vhd:614:62 */
  assign n615 = ~n614;
  /*# T80.vhd:608:41 */
  assign n616 = {n615, n592, n593};
  /*# T80.vhd:139:21 */
  assign n617 = f[2]; // extract
  /*# T80.vhd:139:21 */
  assign n618 = {n617, n564};
  /*# T80.vhd:608:41 */
  assign n619 = n585 ? n616 : n618;
  /*# T80.vhd:139:21 */
  assign n620 = n566[1]; // extract
  /*# T80.vhd:608:41 */
  assign n621 = n585 ? n594 : n620;
  /*# T80.vhd:139:21 */
  assign n622 = n566[2]; // extract
  /*# T80.vhd:139:21 */
  assign n623 = n566[0]; // extract
  /*# T80.vhd:617:51 */
  assign n626 = tstate == 3'b010;
  /*# T80.vhd:617:55 */
  assign n627 = wait_n & n626;
  /*# T80.vhd:618:57 */
  assign n629 = iset == 2'b01;
  /*# T80.vhd:618:75 */
  assign n631 = mcycle == 3'b111;
  /*# T80.vhd:618:64 */
  assign n632 = n631 & n629;
  /*# T80.vhd:617:41 */
  assign n633 = n654 ? dinst : ir;
  /*# T80.vhd:622:83 */
  assign n634 = {{8{di_reg[7]}}, di_reg}; // sext
  /*# T80.vhd:622:83 */
  assign n635 = pc + n634;
  /*# T80.vhd:623:91 */
  assign n636 = {{8{di_reg[7]}}, di_reg}; // sext
  /*# T80.vhd:623:91 */
  assign n637 = pc + n636;
  /*# T80.vhd:625:66 */
  assign n639 = pc + 16'b0000000000000001;
  /*# T80.vhd:624:49 */
  assign n640 = inc_pc ? n639 : n567;
  /*# T80.vhd:621:49 */
  assign n641 = jumpe ? n635 : n640;
  /*# T80.vhd:621:49 */
  assign n642 = jumpe ? n637 : n568;
  /*# T80.vhd:628:66 */
  assign n644 = pc - 16'b0000000000000010;
  /*# T80.vhd:627:49 */
  assign n645 = btr_r ? n644 : n641;
  /*# T80.vhd:632:77 */
  assign n646 = ir[5:3]; // extract
  /*# T80.vhd:160:16 */
  assign n648 = n647[15:6]; // extract
  /*# T80.vhd:160:16 */
  assign n649 = n647[2:0]; // extract
  /*# T80.vhd:630:49 */
  assign n650 = {n648, n646, n649};
  /*# T80.vhd:630:49 */
  assign n651 = rstp ? n650 : n642;
  /*# T80.vhd:617:41 */
  assign n652 = n627 ? n645 : n567;
  /*# T80.vhd:617:41 */
  assign n653 = n627 ? n651 : n568;
  /*# T80.vhd:617:41 */
  assign n654 = n632 & n627;
  /*# T80.vhd:635:51 */
  assign n656 = tstate == 3'b011;
  /*# T80.vhd:635:66 */
  assign n658 = mcycle == 3'b110;
  /*# T80.vhd:635:55 */
  assign n659 = n658 & n656;
  /*# T80.vhd:636:88 */
  assign n660 = {{8{di_reg[7]}}, di_reg}; // sext
  /*# T80.vhd:636:88 */
  assign n661 = regbusc + n660;
  /*# T80.vhd:635:41 */
  assign n662 = n659 ? n661 : n653;
  /*# T80.vhd:639:51 */
  assign n664 = mcycle == 3'b011;
  /*# T80.vhd:639:70 */
  assign n666 = tstate == 3'b100;
  /*# T80.vhd:639:59 */
  assign n667 = n666 & n664;
  /*# T80.vhd:639:85 */
  assign n668 = ~no_btr;
  /*# T80.vhd:639:74 */
  assign n669 = n668 & n667;
  /*# T80.vhd:640:63 */
  assign n670 = i_bt | i_bc;
  /*# T80.vhd:641:83 */
  assign n673 = pc - 16'b0000000000000001;
  /*# T80.vhd:639:41 */
  assign n674 = n675 ? n673 : n662;
  /*# T80.vhd:639:41 */
  assign n675 = n670 & n669;
  /*# T80.vhd:645:52 */
  assign n677 = tstate == 3'b010;
  /*# T80.vhd:645:56 */
  assign n678 = wait_n & n677;
  /*# T80.vhd:645:85 */
  assign n680 = tstate == 3'b100;
  /*# T80.vhd:645:100 */
  assign n682 = mcycle == 3'b001;
  /*# T80.vhd:645:89 */
  assign n683 = n682 & n680;
  /*# T80.vhd:645:74 */
  assign n684 = n678 | n683;
  /*# T80.vhd:646:61 */
  assign n685 = incdec_16[2:0]; // extract
  /*# T80.vhd:646:74 */
  assign n687 = n685 == 3'b111;
  /*# T80.vhd:647:69 */
  assign n688 = incdec_16[3]; // extract
  /*# T80.vhd:648:74 */
  assign n690 = sp - 16'b0000000000000001;
  /*# T80.vhd:650:74 */
  assign n692 = sp + 16'b0000000000000001;
  /*# T80.vhd:647:57 */
  assign n693 = n688 ? n690 : n692;
  /*# T80.vhd:645:41 */
  assign n694 = n695 ? n693 : sp;
  /*# T80.vhd:645:41 */
  assign n695 = n687 & n684;
  /*# T80.vhd:655:41 */
  assign n696 = ldsphl ? regbusc : n694;
  /*# T80.vhd:658:41 */
  assign n697 = exchangeaf ? ap : n534;
  /*# T80.vhd:139:21 */
  assign n698 = f[7:6]; // extract
  /*# T80.vhd:139:21 */
  assign n699 = {n698, n622, n621, n623, n619};
  /*# T80.vhd:658:41 */
  assign n700 = exchangeaf ? fp : n699;
  /*# T80.vhd:658:41 */
  assign n701 = exchangeaf ? acc : ap;
  /*# T80.vhd:658:41 */
  assign n702 = exchangeaf ? f : fp;
  /*# T80.vhd:665:62 */
  assign n703 = ~alternate;
  /*# T80.vhd:664:41 */
  assign n704 = exchangers ? n703 : alternate;
  /*# T80.vhd:438:33 */
  assign n705 = n338 ? n396 : n561;
  /*# T80.vhd:438:33 */
  assign n706 = n338 ? acc : n697;
  /*# T80.vhd:438:33 */
  assign n707 = n338 ? f : n700;
  /*# T80.vhd:438:33 */
  assign n708 = n338 ? ap : n701;
  /*# T80.vhd:438:33 */
  assign n709 = n338 ? fp : n702;
  /*# T80.vhd:438:33 */
  assign n711 = n341 & n338;
  /*# T80.vhd:438:33 */
  assign n712 = n338 ? sp : n696;
  /*# T80.vhd:438:33 */
  assign n713 = n338 ? n357 : n652;
  /*# T80.vhd:438:33 */
  assign n714 = n338 ? alternate : n704;
  /*# T80.vhd:438:33 */
  assign n715 = n338 ? wz : n674;
  /*# T80.vhd:438:33 */
  assign n716 = n338 ? n400 : n633;
  /*# T80.vhd:438:33 */
  assign n717 = n338 ? n401 : n409;
  /*# T80.vhd:438:33 */
  assign n718 = n341 & n338;
  /*# T80.vhd:438:33 */
  assign n719 = n338 ? n403 : n412;
  /*# T80.vhd:438:33 */
  assign n720 = n338 ? btr_r : n569;
  /*# T80.vhd:438:33 */
  assign n722 = n338 ? 4'b0000 : n571;
  /*# T80.vhd:438:33 */
  assign n725 = n338 ? 1'b0 : n573;
  /*# T80.vhd:669:43 */
  assign n729 = tstate == 3'b011;
  /*# T80.vhd:160:16 */
  assign n730 = n715[7:0]; // extract
  /*# T80.vhd:670:41 */
  assign n731 = ldz ? di_reg : n730;
  /*# T80.vhd:160:16 */
  assign n732 = n715[15:8]; // extract
  /*# T80.vhd:673:41 */
  assign n733 = ldw ? di_reg : n732;
  /*# T80.vhd:677:54 */
  assign n734 = special_ld[2]; // extract
  /*# T80.vhd:678:64 */
  assign n735 = special_ld[1:0]; // extract
  /*# T80.vhd:682:71 */
  assign n736 = i[7]; // extract
  /*# T80.vhd:684:62 */
  assign n738 = i == 8'b00000000;
  /*# T80.vhd:684:57 */
  assign n741 = n738 ? 1'b1 : 1'b0;
  /*# T80.vhd:690:71 */
  assign n742 = i[5]; // extract
  /*# T80.vhd:692:71 */
  assign n744 = i[3]; // extract
  /*# T80.vhd:679:49 */
  assign n747 = n735 == 2'b00;
  /*# T80.vhd:699:71 */
  assign n748 = r[7]; // extract
  /*# T80.vhd:701:62 */
  assign n750 = r == 8'b00000000;
  /*# T80.vhd:701:57 */
  assign n753 = n750 ? 1'b1 : 1'b0;
  /*# T80.vhd:707:71 */
  assign n754 = r[5]; // extract
  /*# T80.vhd:709:71 */
  assign n756 = r[3]; // extract
  /*# T80.vhd:696:49 */
  assign n759 = n735 == 2'b01;
  /*# T80.vhd:712:49 */
  assign n761 = n735 == 2'b10;
  /*# T80.vhd:678:49 */
  assign n762 = {n761, n759, n747};
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n763 = n706;
      3'b010: n763 = r;
      3'b001: n763 = i;
      default: n763 = n706;
    endcase
  /*# T80.vhd:139:21 */
  assign n764 = n707[1]; // extract
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n765 = n764;
      3'b010: n765 = 1'b0;
      3'b001: n765 = 1'b0;
      default: n765 = n764;
    endcase
  /*# T80.vhd:139:21 */
  assign n766 = n707[2]; // extract
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n767 = n766;
      3'b010: n767 = inte_ff2;
      3'b001: n767 = inte_ff2;
      default: n767 = n766;
    endcase
  /*# T80.vhd:139:21 */
  assign n768 = n707[3]; // extract
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n769 = n768;
      3'b010: n769 = n756;
      3'b001: n769 = n744;
      default: n769 = n768;
    endcase
  /*# T80.vhd:139:21 */
  assign n770 = n707[4]; // extract
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n771 = n770;
      3'b010: n771 = 1'b0;
      3'b001: n771 = 1'b0;
      default: n771 = n770;
    endcase
  /*# T80.vhd:139:21 */
  assign n772 = n707[5]; // extract
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n773 = n772;
      3'b010: n773 = n754;
      3'b001: n773 = n742;
      default: n773 = n772;
    endcase
  /*# T80.vhd:139:21 */
  assign n774 = n707[6]; // extract
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n775 = n774;
      3'b010: n775 = n753;
      3'b001: n775 = n741;
      default: n775 = n774;
    endcase
  /*# T80.vhd:139:21 */
  assign n776 = n707[7]; // extract
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n777 = n776;
      3'b010: n777 = n748;
      3'b001: n777 = n736;
      default: n777 = n776;
    endcase
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n778 = acc;
      3'b010: n778 = i;
      3'b001: n778 = i;
      default: n778 = i;
    endcase
  /*# T80.vhd:142:16 */
  assign n779 = r[7]; // extract
  /*# T80.vhd:142:16 */
  assign n780 = {n779, n398};
  /*# T80.vhd:678:49 */
  always @*
    case (n762)
      3'b100: n781 = n780;
      3'b010: n781 = n780;
      3'b001: n781 = n780;
      default: n781 = acc;
    endcase
  /*# T80.vhd:669:33 */
  assign n782 = n790 ? n763 : n706;
  /*# T80.vhd:677:41 */
  assign n783 = {n777, n775, n773, n771, n769, n767, n765};
  /*# T80.vhd:139:21 */
  assign n784 = n707[7:1]; // extract
  /*# T80.vhd:669:33 */
  assign n785 = n792 ? n783 : n784;
  /*# T80.vhd:419:25 */
  assign n786 = n943 ? n778 : i;
  /*# T80.vhd:142:16 */
  assign n787 = r[7]; // extract
  /*# T80.vhd:142:16 */
  assign n788 = {n787, n398};
  /*# T80.vhd:677:41 */
  assign n789 = n734 ? n781 : n788;
  /*# T80.vhd:669:33 */
  assign n790 = n734 & n729;
  /*# T80.vhd:669:33 */
  assign n792 = n734 & n729;
  /*# T80.vhd:139:21 */
  assign n793 = n707[0]; // extract
  /*# T80.vhd:669:33 */
  assign n794 = n734 & n729;
  /*# T80.vhd:142:16 */
  assign n795 = r[7]; // extract
  /*# T80.vhd:142:16 */
  assign n796 = {n795, n398};
  /*# T80.vhd:669:33 */
  assign n797 = n729 ? n789 : n796;
  /*# T80.vhd:669:33 */
  assign n798 = {n733, n731};
  /*# T80.vhd:669:33 */
  assign n799 = n729 ? n798 : n715;
  /*# T80.vhd:720:44 */
  assign n800 = ~i_djnz;
  /*# T80.vhd:720:50 */
  assign n801 = save_alu_r & n800;
  /*# T80.vhd:720:84 */
  assign n803 = alu_op_r == 4'b1001;
  /*# T80.vhd:720:72 */
  assign n804 = n801 | n803;
  /*# T80.vhd:729:71 */
  assign n805 = f_out[7:1]; // extract
  /*# T80.vhd:730:64 */
  assign n806 = ~preservec_r;
  /*# T80.vhd:731:75 */
  assign n807 = f_out[0]; // extract
  /*# T80.vhd:730:49 */
  assign n808 = n806 ? n807 : n793;
  /*# T80.vhd:720:33 */
  assign n809 = {n805, n808};
  /*# T80.vhd:139:21 */
  assign n810 = {n785, n793};
  /*# T80.vhd:720:33 */
  assign n811 = n804 ? n809 : n810;
  /*# T80.vhd:735:48 */
  assign n812 = i_inrc & t_res;
  /*# T80.vhd:738:60 */
  assign n815 = di_reg[3]; // extract
  /*# T80.vhd:739:60 */
  assign n816 = di_reg[5]; // extract
  /*# T80.vhd:740:63 */
  assign n818 = di_reg == 8'b00000000;
  /*# T80.vhd:740:41 */
  assign n821 = n818 ? 1'b1 : 1'b0;
  /*# T80.vhd:745:60 */
  assign n822 = di_reg[7]; // extract
  /*# T80.vhd:746:65 */
  assign n823 = di_reg[0]; // extract
  /*# T80.vhd:746:79 */
  assign n824 = di_reg[1]; // extract
  /*# T80.vhd:746:69 */
  assign n825 = n823 ^ n824;
  /*# T80.vhd:746:93 */
  assign n826 = di_reg[2]; // extract
  /*# T80.vhd:746:83 */
  assign n827 = n825 ^ n826;
  /*# T80.vhd:746:107 */
  assign n828 = di_reg[3]; // extract
  /*# T80.vhd:746:97 */
  assign n829 = n827 ^ n828;
  /*# T80.vhd:747:55 */
  assign n830 = di_reg[4]; // extract
  /*# T80.vhd:746:111 */
  assign n831 = n829 ^ n830;
  /*# T80.vhd:747:69 */
  assign n832 = di_reg[5]; // extract
  /*# T80.vhd:747:59 */
  assign n833 = n831 ^ n832;
  /*# T80.vhd:747:83 */
  assign n834 = di_reg[6]; // extract
  /*# T80.vhd:747:73 */
  assign n835 = n833 ^ n834;
  /*# T80.vhd:747:97 */
  assign n836 = di_reg[7]; // extract
  /*# T80.vhd:747:87 */
  assign n837 = n835 ^ n836;
  /*# T80.vhd:746:54 */
  assign n838 = ~n837;
  /*# T80.vhd:735:33 */
  assign n839 = {n822, n821, n816, 1'b0, n815, n838, 1'b0};
  /*# T80.vhd:139:21 */
  assign n840 = n811[7:1]; // extract
  /*# T80.vhd:735:33 */
  assign n841 = n812 ? n839 : n840;
  /*# T80.vhd:139:21 */
  assign n842 = n811[0]; // extract
  /*# T80.vhd:750:43 */
  assign n844 = tstate == 3'b001;
  /*# T80.vhd:750:64 */
  assign n845 = ~auto_wait_t1;
  /*# T80.vhd:750:47 */
  assign n846 = n845 & n844;
  /*# T80.vhd:752:57 */
  assign n847 = i_rld | i_rrd;
  /*# T80.vhd:753:50 */
  assign n848 = ~i_rxdd;
  /*# T80.vhd:753:41 */
  assign n849 = n848 ? busb : n1772;
  /*# T80.vhd:757:71 */
  assign n850 = busa[3:0]; // extract
  /*# T80.vhd:758:71 */
  assign n851 = busb[3:0]; // extract
  /*# T80.vhd:756:41 */
  assign n852 = {n851, n850};
  /*# T80.vhd:756:41 */
  assign n853 = i_rld ? n852 : n849;
  /*# T80.vhd:761:71 */
  assign n854 = busb[7:4]; // extract
  /*# T80.vhd:762:71 */
  assign n855 = busa[3:0]; // extract
  /*# T80.vhd:760:41 */
  assign n856 = {n855, n854};
  /*# T80.vhd:760:41 */
  assign n857 = i_rrd ? n856 : n853;
  /*# T80.vhd:750:33 */
  assign n858 = n846 ? n857 : n1772;
  /*# T80.vhd:419:25 */
  assign n859 = n962 ? n847 : i_rxdd;
  /*# T80.vhd:769:41 */
  assign n862 = {1'b1, 4'b0111};
  /*# T80.vhd:199:16 */
  assign n863 = {read_to_reg, set_busa_to};
  /*# T80.vhd:769:41 */
  assign n864 = read_to_acc ? n862 : n863;
  /*# T80.vhd:766:33 */
  assign n866 = t_res ? n864 : 5'b00000;
  /*# T80.vhd:775:43 */
  assign n869 = tstate == 3'b001;
  /*# T80.vhd:775:47 */
  assign n870 = i_bt & n869;
  /*# T80.vhd:776:59 */
  assign n871 = alu_q[3]; // extract
  /*# T80.vhd:777:59 */
  assign n872 = alu_q[1]; // extract
  /*# T80.vhd:775:33 */
  assign n875 = {n872, 1'b0, n871};
  /*# T80.vhd:139:21 */
  assign n876 = n841[0]; // extract
  /*# T80.vhd:775:33 */
  assign n877 = n870 ? 1'b0 : n876;
  /*# T80.vhd:139:21 */
  assign n878 = n841[4:2]; // extract
  /*# T80.vhd:775:33 */
  assign n879 = n870 ? n875 : n878;
  /*# T80.vhd:139:21 */
  assign n881 = n841[6:5]; // extract
  /*# T80.vhd:139:21 */
  assign n882 = n841[1]; // extract
  /*# T80.vhd:781:43 */
  assign n884 = tstate == 3'b001;
  /*# T80.vhd:781:47 */
  assign n885 = i_bc & n884;
  /*# T80.vhd:782:72 */
  assign n886 = f_out[4]; // extract
  /*# T80.vhd:782:65 */
  assign n888 = {7'b0000000, n886};
  /*# T80.vhd:782:52 */
  assign n889 = alu_q - n888;
  /*# T80.vhd:783:55 */
  assign n890 = n889[3]; // extract
  /*# T80.vhd:784:55 */
  assign n891 = n889[1]; // extract
  /*# T80.vhd:139:21 */
  assign n892 = n879[0]; // extract
  /*# T80.vhd:781:33 */
  assign n893 = n885 ? n890 : n892;
  /*# T80.vhd:139:21 */
  assign n894 = n879[2]; // extract
  /*# T80.vhd:781:33 */
  assign n895 = n885 ? n891 : n894;
  /*# T80.vhd:139:21 */
  assign n897 = n879[1]; // extract
  /*# T80.vhd:786:47 */
  assign n899 = i_bc | i_bt;
  /*# T80.vhd:786:33 */
  assign n900 = n899 ? incdecz : n882;
  /*# T80.vhd:790:44 */
  assign n902 = tstate == 3'b001;
  /*# T80.vhd:790:63 */
  assign n903 = ~save_alu_r;
  /*# T80.vhd:790:48 */
  assign n904 = n903 & n902;
  /*# T80.vhd:790:86 */
  assign n905 = ~auto_wait_t1;
  /*# T80.vhd:790:69 */
  assign n906 = n905 & n904;
  /*# T80.vhd:791:72 */
  assign n908 = alu_op_r != 4'b0111;
  /*# T80.vhd:791:59 */
  assign n909 = n908 & save_alu_r;
  /*# T80.vhd:790:93 */
  assign n910 = n906 | n909;
  /*# T80.vhd:793:41 */
  assign n912 = read_to_reg_r == 5'b10111;
  /*# T80.vhd:795:41 */
  assign n914 = read_to_reg_r == 5'b10110;
  /*# T80.vhd:797:41 */
  assign n916 = read_to_reg_r == 5'b11000;
  /*# T80.vhd:799:41 */
  assign n918 = read_to_reg_r == 5'b11001;
  /*# T80.vhd:801:41 */
  assign n920 = read_to_reg_r == 5'b11011;
  /*# T80.vhd:792:41 */
  assign n921 = {n920, n918, n916, n914, n912};
  /*# T80.vhd:792:41 */
  always @*
    case (n921)
      5'b10000: n922 = n858;
      5'b01000: n922 = n858;
      5'b00100: n922 = n858;
      5'b00010: n922 = save_mux;
      5'b00001: n922 = n858;
      default: n922 = n858;
    endcase
  /*# T80.vhd:792:41 */
  always @*
    case (n921)
      5'b10000: n923 = n782;
      5'b01000: n923 = n782;
      5'b00100: n923 = n782;
      5'b00010: n923 = n782;
      5'b00001: n923 = save_mux;
      default: n923 = n782;
    endcase
  /*# T80.vhd:139:21 */
  assign n924 = {n881, n895, n897, n893, n900, n877, n842};
  /*# T80.vhd:792:41 */
  always @*
    case (n921)
      5'b10000: n925 = save_mux;
      5'b01000: n925 = n924;
      5'b00100: n925 = n924;
      5'b00010: n925 = n924;
      5'b00001: n925 = n924;
      default: n925 = n924;
    endcase
  /*# T80.vhd:143:16 */
  assign n926 = n712[7:0]; // extract
  /*# T80.vhd:792:41 */
  always @*
    case (n921)
      5'b10000: n927 = n926;
      5'b01000: n927 = n926;
      5'b00100: n927 = save_mux;
      5'b00010: n927 = n926;
      5'b00001: n927 = n926;
      default: n927 = n926;
    endcase
  /*# T80.vhd:143:16 */
  assign n928 = n712[15:8]; // extract
  /*# T80.vhd:792:41 */
  always @*
    case (n921)
      5'b10000: n929 = n928;
      5'b01000: n929 = save_mux;
      5'b00100: n929 = n928;
      5'b00010: n929 = n928;
      5'b00001: n929 = n928;
      default: n929 = n928;
    endcase
  /*# T80.vhd:805:41 */
  assign n930 = xybit_undoc ? alu_q : n922;
  /*# T80.vhd:790:33 */
  assign n931 = n910 ? n930 : n858;
  /*# T80.vhd:790:33 */
  assign n932 = n910 ? n923 : n782;
  /*# T80.vhd:139:21 */
  assign n933 = {n881, n895, n897, n893, n900, n877, n842};
  /*# T80.vhd:790:33 */
  assign n934 = n910 ? n925 : n933;
  /*# T80.vhd:790:33 */
  assign n935 = {n929, n927};
  /*# T80.vhd:790:33 */
  assign n936 = n910 ? n935 : n712;
  /*# T80.vhd:419:25 */
  assign n937 = clken ? n705 : n1771;
  /*# T80.vhd:419:25 */
  assign n938 = clken ? n931 : n1772;
  /*# T80.vhd:419:25 */
  assign n939 = clken ? n932 : acc;
  /*# T80.vhd:419:25 */
  assign n940 = clken ? n934 : f;
  /*# T80.vhd:419:25 */
  assign n941 = clken ? n708 : ap;
  /*# T80.vhd:419:25 */
  assign n942 = clken ? n709 : fp;
  /*# T80.vhd:419:25 */
  assign n943 = n794 & clken;
  /*# T80.vhd:419:25 */
  assign n944 = clken ? n797 : r;
  /*# T80.vhd:419:25 */
  assign n945 = clken ? n936 : sp;
  /*# T80.vhd:419:25 */
  assign n946 = clken ? n713 : pc;
  /*# T80.vhd:419:25 */
  assign n947 = clken ? n714 : alternate;
  /*# T80.vhd:419:25 */
  assign n948 = clken ? n799 : wz;
  /*# T80.vhd:419:25 */
  assign n949 = clken ? n716 : ir;
  /*# T80.vhd:419:25 */
  assign n950 = clken ? n717 : iset;
  /*# T80.vhd:419:25 */
  assign n951 = n319 & clken;
  /*# T80.vhd:419:25 */
  assign n952 = n718 & clken;
  /*# T80.vhd:419:25 */
  assign n953 = clken ? n719 : xy_ind;
  /*# T80.vhd:419:25 */
  assign n954 = clken ? n720 : btr_r;
  /*# T80.vhd:419:25 */
  assign n955 = clken ? n866 : read_to_reg_r;
  /*# T80.vhd:419:25 */
  assign n956 = clken ? arith16 : arith16_r;
  /*# T80.vhd:419:25 */
  assign n957 = clken ? n333 : z16_r;
  /*# T80.vhd:419:25 */
  assign n958 = clken ? n722 : alu_op_r;
  /*# T80.vhd:419:25 */
  assign n959 = clken ? n725 : save_alu_r;
  /*# T80.vhd:419:25 */
  assign n960 = clken ? preservec : preservec_r;
  /*# T80.vhd:419:25 */
  assign n961 = clken ? mcycles_d : mcycles;
  /*# T80.vhd:419:25 */
  assign n962 = n846 & clken;
  /*# T80.vhd:407:25 */
  assign n965 = dirset ? n316 : n937;
  /*# T80.vhd:407:25 */
  assign n966 = dirset ? n1772 : n938;
  /*# T80.vhd:407:25 */
  assign n967 = dirset ? n308 : n939;
  /*# T80.vhd:407:25 */
  assign n968 = dirset ? n309 : n940;
  /*# T80.vhd:407:25 */
  assign n969 = dirset ? n310 : n941;
  /*# T80.vhd:407:25 */
  assign n970 = dirset ? n311 : n942;
  /*# T80.vhd:407:25 */
  assign n971 = dirset ? n312 : n786;
  /*# T80.vhd:407:25 */
  assign n972 = dirset ? n313 : n944;
  /*# T80.vhd:407:25 */
  assign n973 = dirset ? n314 : n945;
  /*# T80.vhd:407:25 */
  assign n974 = dirset ? n315 : n946;
  /*# T80.vhd:407:25 */
  assign n975 = dirset ? alternate : n947;
  /*# T80.vhd:407:25 */
  assign n976 = dirset ? wz : n948;
  /*# T80.vhd:407:25 */
  assign n977 = dirset ? ir : n949;
  /*# T80.vhd:407:25 */
  assign n978 = dirset ? iset : n950;
  /*# T80.vhd:407:25 */
  assign n979 = dirset ? n317 : n320;
  /*# T80.vhd:407:25 */
  assign n980 = dirset ? xy_state : n402;
  /*# T80.vhd:407:25 */
  assign n981 = dirset ? xy_ind : n953;
  /*# T80.vhd:407:25 */
  assign n982 = dirset ? btr_r : n954;
  /*# T80.vhd:407:25 */
  assign n983 = dirset ? read_to_reg_r : n955;
  /*# T80.vhd:407:25 */
  assign n984 = dirset ? arith16_r : n956;
  /*# T80.vhd:407:25 */
  assign n985 = dirset ? z16_r : n957;
  /*# T80.vhd:407:25 */
  assign n986 = dirset ? alu_op_r : n958;
  /*# T80.vhd:407:25 */
  assign n987 = dirset ? save_alu_r : n959;
  /*# T80.vhd:407:25 */
  assign n988 = dirset ? preservec_r : n960;
  /*# T80.vhd:407:25 */
  assign n989 = dirset ? mcycles : n961;
  /*# T80.vhd:407:25 */
  assign n990 = dirset ? i_rxdd : n859;
  /*# T80.vhd:823:70 */
  assign n1079 = set_busa_to[2:1]; // extract
  /*# T80.vhd:823:57 */
  assign n1080 = {alternate, n1079};
  /*# T80.vhd:824:43 */
  assign n1081 = ~xy_ind;
  /*# T80.vhd:824:62 */
  assign n1083 = xy_state != 2'b00;
  /*# T80.vhd:824:49 */
  assign n1084 = n1083 & n1081;
  /*# T80.vhd:824:85 */
  assign n1085 = set_busa_to[2:1]; // extract
  /*# T80.vhd:824:98 */
  assign n1087 = n1085 == 2'b10;
  /*# T80.vhd:824:70 */
  assign n1088 = n1087 & n1084;
  /*# T80.vhd:825:63 */
  assign n1089 = xy_state[1]; // extract
  /*# T80.vhd:825:67 */
  assign n1091 = {n1089, 2'b11};
  /*# T80.vhd:824:33 */
  assign n1092 = n1088 ? n1091 : n1080;
  /*# T80.vhd:829:70 */
  assign n1093 = set_busb_to[2:1]; // extract
  /*# T80.vhd:829:57 */
  assign n1094 = {alternate, n1093};
  /*# T80.vhd:830:43 */
  assign n1095 = ~xy_ind;
  /*# T80.vhd:830:62 */
  assign n1097 = xy_state != 2'b00;
  /*# T80.vhd:830:49 */
  assign n1098 = n1097 & n1095;
  /*# T80.vhd:830:85 */
  assign n1099 = set_busb_to[2:1]; // extract
  /*# T80.vhd:830:98 */
  assign n1101 = n1099 == 2'b10;
  /*# T80.vhd:830:70 */
  assign n1102 = n1101 & n1098;
  /*# T80.vhd:831:63 */
  assign n1103 = xy_state[1]; // extract
  /*# T80.vhd:831:67 */
  assign n1105 = {n1103, 2'b11};
  /*# T80.vhd:830:33 */
  assign n1106 = n1102 ? n1105 : n1094;
  /*# T80.vhd:835:68 */
  assign n1107 = set_addr_to[1:0]; // extract
  /*# T80.vhd:835:55 */
  assign n1108 = {alternate, n1107};
  /*# T80.vhd:837:50 */
  assign n1109 = jumpxy | ldsphl;
  /*# T80.vhd:838:63 */
  assign n1111 = {alternate, 2'b10};
  /*# T80.vhd:837:33 */
  assign n1112 = n1109 ? n1111 : n1108;
  /*# T80.vhd:840:51 */
  assign n1113 = jumpxy | ldsphl;
  /*# T80.vhd:840:81 */
  assign n1115 = xy_state != 2'b00;
  /*# T80.vhd:840:68 */
  assign n1116 = n1115 & n1113;
  /*# T80.vhd:840:101 */
  assign n1118 = mcycle == 3'b110;
  /*# T80.vhd:840:90 */
  assign n1119 = n1116 | n1118;
  /*# T80.vhd:841:61 */
  assign n1120 = xy_state[1]; // extract
  /*# T80.vhd:841:65 */
  assign n1122 = {n1120, 2'b11};
  /*# T80.vhd:840:33 */
  assign n1123 = n1119 ? n1122 : n1112;
  /*# T80.vhd:844:49 */
  assign n1124 = save_alu_r & i_djnz;
  /*# T80.vhd:844:70 */
  assign n1126 = 1'b1 & n1124;
  /*# T80.vhd:845:57 */
  assign n1127 = f_out[6]; // extract
  /*# T80.vhd:844:33 */
  assign n1128 = n1126 ? n1127 : incdecz;
  /*# T80.vhd:847:44 */
  assign n1130 = tstate == 3'b010;
  /*# T80.vhd:847:59 */
  assign n1132 = tstate == 3'b011;
  /*# T80.vhd:847:74 */
  assign n1134 = mcycle == 3'b001;
  /*# T80.vhd:847:63 */
  assign n1135 = n1134 & n1132;
  /*# T80.vhd:847:48 */
  assign n1136 = n1130 | n1135;
  /*# T80.vhd:847:97 */
  assign n1137 = incdec_16[2:0]; // extract
  /*# T80.vhd:847:110 */
  assign n1139 = n1137 == 3'b100;
  /*# T80.vhd:847:84 */
  assign n1140 = n1139 & n1136;
  /*# T80.vhd:848:49 */
  assign n1142 = id16 == 16'b0000000000000000;
  /*# T80.vhd:848:41 */
  assign n1145 = n1142 ? 1'b0 : 1'b1;
  /*# T80.vhd:847:33 */
  assign n1146 = n1140 ? n1145 : n1128;
  /*# T80.vhd:862:46 */
  assign n1158 = incdec_16[1:0]; // extract
  /*# T80.vhd:862:35 */
  assign n1159 = {alternate, n1158};
  /*# T80.vhd:862:72 */
  assign n1161 = tstate == 3'b010;
  /*# T80.vhd:863:41 */
  assign n1163 = tstate == 3'b011;
  /*# T80.vhd:863:56 */
  assign n1165 = mcycle == 3'b001;
  /*# T80.vhd:863:45 */
  assign n1166 = n1165 & n1163;
  /*# T80.vhd:863:77 */
  assign n1167 = incdec_16[2]; // extract
  /*# T80.vhd:863:64 */
  assign n1168 = n1167 & n1166;
  /*# T80.vhd:862:76 */
  assign n1169 = n1161 | n1168;
  /*# T80.vhd:863:102 */
  assign n1171 = xy_state == 2'b00;
  /*# T80.vhd:863:89 */
  assign n1172 = n1171 & n1169;
  /*# T80.vhd:862:59 */
  assign n1173 = n1172 ? n1159 : n1191;
  /*# T80.vhd:864:33 */
  assign n1174 = xy_state[1]; // extract
  /*# T80.vhd:864:37 */
  assign n1176 = {n1174, 2'b11};
  /*# T80.vhd:864:57 */
  assign n1178 = tstate == 3'b010;
  /*# T80.vhd:865:41 */
  assign n1180 = tstate == 3'b011;
  /*# T80.vhd:865:56 */
  assign n1182 = mcycle == 3'b001;
  /*# T80.vhd:865:45 */
  assign n1183 = n1182 & n1180;
  /*# T80.vhd:865:77 */
  assign n1184 = incdec_16[2]; // extract
  /*# T80.vhd:865:64 */
  assign n1185 = n1184 & n1183;
  /*# T80.vhd:864:61 */
  assign n1186 = n1178 | n1185;
  /*# T80.vhd:865:102 */
  assign n1187 = incdec_16[1:0]; // extract
  /*# T80.vhd:865:115 */
  assign n1189 = n1187 == 2'b10;
  /*# T80.vhd:865:89 */
  assign n1190 = n1189 & n1186;
  /*# T80.vhd:863:109 */
  assign n1191 = n1190 ? n1176 : n1197;
  /*# T80.vhd:867:35 */
  assign n1193 = {alternate, 2'b10};
  /*# T80.vhd:867:75 */
  assign n1195 = tstate == 3'b011;
  /*# T80.vhd:867:64 */
  assign n1196 = n1195 & exchangedh;
  /*# T80.vhd:865:122 */
  assign n1197 = n1196 ? n1193 : n1203;
  /*# T80.vhd:868:35 */
  assign n1199 = {alternate, 2'b01};
  /*# T80.vhd:868:75 */
  assign n1201 = tstate == 3'b100;
  /*# T80.vhd:868:64 */
  assign n1202 = n1201 & exchangedh;
  /*# T80.vhd:867:79 */
  assign n1203 = n1202 ? n1199 : regaddra_r;
  /*# T80.vhd:874:35 */
  assign n1205 = {alternate, 2'b01};
  /*# T80.vhd:874:75 */
  assign n1207 = tstate == 3'b011;
  /*# T80.vhd:874:64 */
  assign n1208 = n1207 & exchangedh;
  /*# T80.vhd:874:42 */
  assign n1209 = n1208 ? n1205 : regaddrb_r;
  /*# T80.vhd:878:33 */
  assign n1211 = regbusa - 16'b0000000000000001;
  /*# T80.vhd:878:51 */
  assign n1212 = incdec_16[3]; // extract
  /*# T80.vhd:878:37 */
  assign n1213 = n1212 ? n1211 : n1215;
  /*# T80.vhd:879:41 */
  assign n1215 = regbusa + 16'b0000000000000001;
  /*# T80.vhd:886:28 */
  assign n1219 = tstate == 3'b001;
  /*# T80.vhd:886:47 */
  assign n1220 = ~save_alu_r;
  /*# T80.vhd:886:32 */
  assign n1221 = n1220 & n1219;
  /*# T80.vhd:886:70 */
  assign n1222 = ~auto_wait_t1;
  /*# T80.vhd:886:53 */
  assign n1223 = n1222 & n1221;
  /*# T80.vhd:887:56 */
  assign n1225 = alu_op_r != 4'b0111;
  /*# T80.vhd:887:43 */
  assign n1226 = n1225 & save_alu_r;
  /*# T80.vhd:886:77 */
  assign n1227 = n1223 | n1226;
  /*# T80.vhd:890:60 */
  assign n1228 = read_to_reg_r[0]; // extract
  /*# T80.vhd:890:43 */
  assign n1229 = ~n1228;
  /*# T80.vhd:891:56 */
  assign n1230 = read_to_reg_r[0]; // extract
  /*# T80.vhd:889:25 */
  assign n1232 = read_to_reg_r == 5'b10000;
  /*# T80.vhd:889:38 */
  assign n1234 = read_to_reg_r == 5'b10001;
  /*# T80.vhd:889:38 */
  assign n1235 = n1232 | n1234;
  /*# T80.vhd:889:48 */
  assign n1237 = read_to_reg_r == 5'b10010;
  /*# T80.vhd:889:48 */
  assign n1238 = n1235 | n1237;
  /*# T80.vhd:889:58 */
  assign n1240 = read_to_reg_r == 5'b10011;
  /*# T80.vhd:889:58 */
  assign n1241 = n1238 | n1240;
  /*# T80.vhd:889:68 */
  assign n1243 = read_to_reg_r == 5'b10100;
  /*# T80.vhd:889:68 */
  assign n1244 = n1241 | n1243;
  /*# T80.vhd:889:78 */
  assign n1246 = read_to_reg_r == 5'b10101;
  /*# T80.vhd:889:78 */
  assign n1247 = n1244 | n1246;
  /*# T80.vhd:888:25 */
  always @*
    case (n1247)
      1'b1: n1249 = n1229;
      default: n1249 = 1'b0;
    endcase
  /*# T80.vhd:888:25 */
  always @*
    case (n1247)
      1'b1: n1251 = n1230;
      default: n1251 = 1'b0;
    endcase
  /*# T80.vhd:886:17 */
  assign n1253 = n1227 ? n1249 : 1'b0;
  /*# T80.vhd:886:17 */
  assign n1256 = n1227 ? n1251 : 1'b0;
  /*# T80.vhd:896:49 */
  assign n1259 = tstate == 3'b011;
  /*# T80.vhd:896:63 */
  assign n1261 = tstate == 3'b100;
  /*# T80.vhd:896:53 */
  assign n1262 = n1259 | n1261;
  /*# T80.vhd:896:37 */
  assign n1263 = n1262 & exchangedh;
  /*# T80.vhd:896:17 */
  assign n1265 = n1263 ? 1'b1 : n1253;
  /*# T80.vhd:896:17 */
  assign n1267 = n1263 ? 1'b1 : n1256;
  /*# T80.vhd:901:29 */
  assign n1268 = incdec_16[2]; // extract
  /*# T80.vhd:901:52 */
  assign n1270 = tstate == 3'b010;
  /*# T80.vhd:901:56 */
  assign n1271 = wait_n & n1270;
  /*# T80.vhd:901:84 */
  assign n1273 = mcycle != 3'b001;
  /*# T80.vhd:901:73 */
  assign n1274 = n1273 & n1271;
  /*# T80.vhd:901:105 */
  assign n1276 = tstate == 3'b011;
  /*# T80.vhd:901:120 */
  assign n1278 = mcycle == 3'b001;
  /*# T80.vhd:901:109 */
  assign n1279 = n1278 & n1276;
  /*# T80.vhd:901:94 */
  assign n1280 = n1274 | n1279;
  /*# T80.vhd:901:39 */
  assign n1281 = n1280 & n1268;
  /*# T80.vhd:902:39 */
  assign n1282 = incdec_16[1:0]; // extract
  /*# T80.vhd:903:25 */
  assign n1284 = n1282 == 2'b00;
  /*# T80.vhd:903:35 */
  assign n1286 = n1282 == 2'b01;
  /*# T80.vhd:903:35 */
  assign n1287 = n1284 | n1286;
  /*# T80.vhd:903:42 */
  assign n1289 = n1282 == 2'b10;
  /*# T80.vhd:903:42 */
  assign n1290 = n1287 | n1289;
  /*# T80.vhd:902:25 */
  always @*
    case (n1290)
      1'b1: n1292 = 1'b1;
      default: n1292 = n1265;
    endcase
  /*# T80.vhd:902:25 */
  always @*
    case (n1290)
      1'b1: n1294 = 1'b1;
      default: n1294 = n1267;
    endcase
  /*# T80.vhd:901:17 */
  assign n1295 = n1281 ? n1292 : n1265;
  /*# T80.vhd:901:17 */
  assign n1296 = n1281 ? n1294 : n1267;
  /*# T80.vhd:917:48 */
  assign n1301 = tstate == 3'b011;
  /*# T80.vhd:917:37 */
  assign n1302 = n1301 & exchangedh;
  /*# T80.vhd:918:42 */
  assign n1303 = regbusb[15:8]; // extract
  /*# T80.vhd:919:42 */
  assign n1304 = regbusb[7:0]; // extract
  /*# T80.vhd:917:17 */
  assign n1305 = n1302 ? n1303 : save_mux;
  /*# T80.vhd:917:17 */
  assign n1306 = n1302 ? n1304 : save_mux;
  /*# T80.vhd:921:48 */
  assign n1308 = tstate == 3'b100;
  /*# T80.vhd:921:37 */
  assign n1309 = n1308 & exchangedh;
  /*# T80.vhd:922:44 */
  assign n1310 = regbusa_r[15:8]; // extract
  /*# T80.vhd:923:44 */
  assign n1311 = regbusa_r[7:0]; // extract
  /*# T80.vhd:921:17 */
  assign n1312 = n1309 ? n1310 : n1305;
  /*# T80.vhd:921:17 */
  assign n1313 = n1309 ? n1311 : n1306;
  /*# T80.vhd:926:29 */
  assign n1314 = incdec_16[2]; // extract
  /*# T80.vhd:926:52 */
  assign n1316 = tstate == 3'b010;
  /*# T80.vhd:926:67 */
  assign n1318 = mcycle != 3'b001;
  /*# T80.vhd:926:56 */
  assign n1319 = n1318 & n1316;
  /*# T80.vhd:926:88 */
  assign n1321 = tstate == 3'b011;
  /*# T80.vhd:926:103 */
  assign n1323 = mcycle == 3'b001;
  /*# T80.vhd:926:92 */
  assign n1324 = n1323 & n1321;
  /*# T80.vhd:926:77 */
  assign n1325 = n1319 | n1324;
  /*# T80.vhd:926:39 */
  assign n1326 = n1325 & n1314;
  /*# T80.vhd:927:56 */
  assign n1327 = id16[15:8]; // extract
  /*# T80.vhd:928:56 */
  assign n1328 = id16[7:0]; // extract
  /*# T80.vhd:926:17 */
  assign n1329 = n1326 ? n1327 : n1312;
  /*# T80.vhd:926:17 */
  assign n1330 = n1326 ? n1328 : n1313;
  /*# T80.vhd:932:9 */
  t80_reg_Brtl regs (
    .clk(clk_n),
    .cen(clken),
    .weh(regweh),
    .wel(regwel),
    .addra(regaddra),
    .addrb(regaddrb),
    .addrc(regaddrc),
    .dih(regdih),
    .dil(regdil),
    .dirset(dirset),
    .dir(n1339),
    .doah(\regs.doah ),
    .doal(\regs.doal ),
    .dobh(\regs.dobh ),
    .dobl(\regs.dobl ),
    .doch(\regs.doch ),
    .docl(\regs.docl ),
    .dor(dor));
  /*# T80.vhd:951:36 */
  assign n1339 = dir[207:80]; // extract
  /*# T80.vhd:963:33 */
  assign n1344 = set_busb_to == 4'b0111;
  /*# T80.vhd:966:55 */
  assign n1345 = set_busb_to[0]; // extract
  /*# T80.vhd:967:64 */
  assign n1346 = regbusb[7:0]; // extract
  /*# T80.vhd:969:64 */
  assign n1347 = regbusb[15:8]; // extract
  /*# T80.vhd:966:41 */
  assign n1348 = n1345 ? n1346 : n1347;
  /*# T80.vhd:965:33 */
  assign n1350 = set_busb_to == 4'b0000;
  /*# T80.vhd:965:45 */
  assign n1352 = set_busb_to == 4'b0001;
  /*# T80.vhd:965:45 */
  assign n1353 = n1350 | n1352;
  /*# T80.vhd:965:54 */
  assign n1355 = set_busb_to == 4'b0010;
  /*# T80.vhd:965:54 */
  assign n1356 = n1353 | n1355;
  /*# T80.vhd:965:63 */
  assign n1358 = set_busb_to == 4'b0011;
  /*# T80.vhd:965:63 */
  assign n1359 = n1356 | n1358;
  /*# T80.vhd:965:72 */
  assign n1361 = set_busb_to == 4'b0100;
  /*# T80.vhd:965:72 */
  assign n1362 = n1359 | n1361;
  /*# T80.vhd:965:81 */
  assign n1364 = set_busb_to == 4'b0101;
  /*# T80.vhd:965:81 */
  assign n1365 = n1362 | n1364;
  /*# T80.vhd:971:33 */
  assign n1367 = set_busb_to == 4'b0110;
  /*# T80.vhd:974:68 */
  assign n1368 = sp[7:0]; // extract
  /*# T80.vhd:973:33 */
  assign n1370 = set_busb_to == 4'b1000;
  /*# T80.vhd:976:68 */
  assign n1371 = sp[15:8]; // extract
  /*# T80.vhd:975:33 */
  assign n1373 = set_busb_to == 4'b1001;
  /*# T80.vhd:977:33 */
  assign n1375 = set_busb_to == 4'b1010;
  /*# T80.vhd:979:33 */
  assign n1377 = set_busb_to == 4'b1011;
  /*# T80.vhd:982:68 */
  assign n1378 = pc[7:0]; // extract
  /*# T80.vhd:981:33 */
  assign n1380 = set_busb_to == 4'b1100;
  /*# T80.vhd:984:68 */
  assign n1381 = pc[15:8]; // extract
  /*# T80.vhd:983:33 */
  assign n1383 = set_busb_to == 4'b1101;
  /*# T80.vhd:986:47 */
  assign n1385 = ir == 8'b01110001;
  /*# T80.vhd:986:55 */
  assign n1386 = out0 & n1385;
  /*# T80.vhd:986:41 */
  assign n1389 = n1386 ? 8'b11111111 : 8'b00000000;
  /*# T80.vhd:985:33 */
  assign n1391 = set_busb_to == 4'b1110;
  /*# T80.vhd:962:33 */
  assign n1392 = {n1391, n1383, n1380, n1377, n1375, n1373, n1370, n1367, n1365, n1344};
  /*# T80.vhd:962:33 */
  always @*
    case (n1392)
      10'b1000000000: n1395 = n1389;
      10'b0100000000: n1395 = n1381;
      10'b0010000000: n1395 = n1378;
      10'b0001000000: n1395 = f;
      10'b0000100000: n1395 = 8'b00000001;
      10'b0000010000: n1395 = n1371;
      10'b0000001000: n1395 = n1368;
      10'b0000000100: n1395 = di_reg;
      10'b0000000010: n1395 = n1348;
      10'b0000000001: n1395 = acc;
      default: n1395 = 8'bX;
    endcase
  /*# T80.vhd:996:33 */
  assign n1397 = set_busa_to == 4'b0111;
  /*# T80.vhd:999:55 */
  assign n1398 = set_busa_to[0]; // extract
  /*# T80.vhd:1000:64 */
  assign n1399 = regbusa[7:0]; // extract
  /*# T80.vhd:1002:64 */
  assign n1400 = regbusa[15:8]; // extract
  /*# T80.vhd:999:41 */
  assign n1401 = n1398 ? n1399 : n1400;
  /*# T80.vhd:998:33 */
  assign n1403 = set_busa_to == 4'b0000;
  /*# T80.vhd:998:45 */
  assign n1405 = set_busa_to == 4'b0001;
  /*# T80.vhd:998:45 */
  assign n1406 = n1403 | n1405;
  /*# T80.vhd:998:54 */
  assign n1408 = set_busa_to == 4'b0010;
  /*# T80.vhd:998:54 */
  assign n1409 = n1406 | n1408;
  /*# T80.vhd:998:63 */
  assign n1411 = set_busa_to == 4'b0011;
  /*# T80.vhd:998:63 */
  assign n1412 = n1409 | n1411;
  /*# T80.vhd:998:72 */
  assign n1414 = set_busa_to == 4'b0100;
  /*# T80.vhd:998:72 */
  assign n1415 = n1412 | n1414;
  /*# T80.vhd:998:81 */
  assign n1417 = set_busa_to == 4'b0101;
  /*# T80.vhd:998:81 */
  assign n1418 = n1415 | n1417;
  /*# T80.vhd:1004:33 */
  assign n1420 = set_busa_to == 4'b0110;
  /*# T80.vhd:1007:68 */
  assign n1421 = sp[7:0]; // extract
  /*# T80.vhd:1006:33 */
  assign n1423 = set_busa_to == 4'b1000;
  /*# T80.vhd:1009:68 */
  assign n1424 = sp[15:8]; // extract
  /*# T80.vhd:1008:33 */
  assign n1426 = set_busa_to == 4'b1001;
  /*# T80.vhd:1010:33 */
  assign n1428 = set_busa_to == 4'b1010;
  /*# T80.vhd:995:33 */
  assign n1429 = {n1428, n1426, n1423, n1420, n1418, n1397};
  /*# T80.vhd:995:33 */
  always @*
    case (n1429)
      6'b100000: n1432 = 8'b00000000;
      6'b010000: n1432 = n1424;
      6'b001000: n1432 = n1421;
      6'b000100: n1432 = di_reg;
      6'b000010: n1432 = n1401;
      6'b000001: n1432 = acc;
      default: n1432 = 8'bX;
    endcase
  /*# T80.vhd:1015:33 */
  assign n1433 = xybit_undoc ? di_reg : n1395;
  /*# T80.vhd:1015:33 */
  assign n1434 = xybit_undoc ? di_reg : n1432;
  /*# T80.vhd:1030:28 */
  assign n1442 = ~reset_n;
  /*# T80.vhd:1033:35 */
  assign n1444 = ~dirset;
  /*# T80.vhd:1033:41 */
  assign n1445 = cen & n1444;
  /*# T80.vhd:1034:43 */
  assign n1447 = mcycle == 3'b001;
  /*# T80.vhd:1034:64 */
  assign n1449 = tstate == 3'b010;
  /*# T80.vhd:1034:69 */
  assign n1450 = wait_n & n1449;
  /*# T80.vhd:1034:97 */
  assign n1452 = tstate == 3'b011;
  /*# T80.vhd:1034:87 */
  assign n1453 = n1450 | n1452;
  /*# T80.vhd:1034:51 */
  assign n1454 = n1453 & n1447;
  /*# T80.vhd:1034:33 */
  assign n1457 = n1454 ? 1'b0 : 1'b1;
  /*# T80.vhd:1046:19 */
  assign n1463 = ~halt_ff;
  /*# T80.vhd:1047:20 */
  assign n1464 = ~busack;
  /*# T80.vhd:1048:23 */
  assign n1465 = ~intcycle;
  /*# T80.vhd:1059:26 */
  always @*
    n1466_oldnmi_n = n1827; // (isignal)
  initial
    n1466_oldnmi_n = 1'bX;
  /*# T80.vhd:1061:28 */
  assign n1469 = ~reset_n;
  /*# T80.vhd:1080:48 */
  assign n1471 = dir[211]; // extract
  /*# T80.vhd:1081:48 */
  assign n1472 = dir[210]; // extract
  /*# T80.vhd:1083:42 */
  assign n1473 = ~nmi_n;
  /*# T80.vhd:1083:48 */
  assign n1474 = n1466_oldnmi_n & n1473;
  /*# T80.vhd:1083:33 */
  assign n1476 = n1474 ? 1'b1 : nmi_s;
  /*# T80.vhd:1089:53 */
  assign n1477 = ~busrq_n;
  /*# T80.vhd:1095:75 */
  assign n1478 = auto_wait | iorq_i;
  /*# T80.vhd:1091:41 */
  assign n1480 = t_res ? 1'b0 : n1478;
  /*# T80.vhd:1091:41 */
  assign n1482 = t_res ? 1'b0 : auto_wait_t1;
  /*# T80.vhd:1097:68 */
  assign n1483 = ir[4]; // extract
  /*# T80.vhd:1097:62 */
  assign n1484 = ~n1483;
  /*# T80.vhd:1097:80 */
  assign n1485 = f[2]; // extract
  /*# T80.vhd:1097:75 */
  assign n1486 = ~n1485;
  /*# T80.vhd:1097:72 */
  assign n1487 = n1484 | n1486;
  /*# T80.vhd:1097:57 */
  assign n1488 = i_bt & n1487;
  /*# T80.vhd:1098:74 */
  assign n1489 = ir[4]; // extract
  /*# T80.vhd:1098:68 */
  assign n1490 = ~n1489;
  /*# T80.vhd:1098:82 */
  assign n1491 = f[6]; // extract
  /*# T80.vhd:1098:78 */
  assign n1492 = n1490 | n1491;
  /*# T80.vhd:1098:99 */
  assign n1493 = f[2]; // extract
  /*# T80.vhd:1098:94 */
  assign n1494 = ~n1493;
  /*# T80.vhd:1098:91 */
  assign n1495 = n1492 | n1494;
  /*# T80.vhd:1098:63 */
  assign n1496 = i_bc & n1495;
  /*# T80.vhd:1097:91 */
  assign n1497 = n1488 | n1496;
  /*# T80.vhd:1099:75 */
  assign n1498 = ir[4]; // extract
  /*# T80.vhd:1099:69 */
  assign n1499 = ~n1498;
  /*# T80.vhd:1099:83 */
  assign n1500 = f[6]; // extract
  /*# T80.vhd:1099:79 */
  assign n1501 = n1499 | n1500;
  /*# T80.vhd:1099:64 */
  assign n1502 = i_btr & n1501;
  /*# T80.vhd:1098:110 */
  assign n1503 = n1497 | n1502;
  /*# T80.vhd:1100:51 */
  assign n1505 = tstate == 3'b010;
  /*# T80.vhd:1101:49 */
  assign n1507 = setei ? 1'b1 : inte_ff1;
  /*# T80.vhd:1100:41 */
  assign n1509 = n1512 ? 1'b1 : inte_ff2;
  /*# T80.vhd:1105:49 */
  assign n1510 = i_retn ? inte_ff2 : n1507;
  /*# T80.vhd:1100:41 */
  assign n1511 = n1505 ? n1510 : inte_ff1;
  /*# T80.vhd:1100:41 */
  assign n1512 = setei & n1505;
  /*# T80.vhd:1109:51 */
  assign n1514 = tstate == 3'b011;
  /*# T80.vhd:1109:41 */
  assign n1516 = n1519 ? 1'b0 : n1511;
  /*# T80.vhd:1109:41 */
  assign n1518 = n1520 ? 1'b0 : n1509;
  /*# T80.vhd:1109:41 */
  assign n1519 = setdi & n1514;
  /*# T80.vhd:1109:41 */
  assign n1520 = setdi & n1514;
  /*# T80.vhd:1115:59 */
  assign n1521 = intcycle | nmicycle;
  /*# T80.vhd:1115:41 */
  assign n1523 = n1521 ? 1'b0 : halt_ff;
  /*# T80.vhd:1118:51 */
  assign n1525 = mcycle == 3'b001;
  /*# T80.vhd:1118:70 */
  assign n1527 = tstate == 3'b010;
  /*# T80.vhd:1118:59 */
  assign n1528 = n1527 & n1525;
  /*# T80.vhd:1118:74 */
  assign n1529 = wait_n & n1528;
  /*# T80.vhd:1118:41 */
  assign n1531 = n1529 ? 1'b1 : n1768;
  /*# T80.vhd:1121:59 */
  assign n1532 = busack & busreq_s;
  /*# T80.vhd:1124:59 */
  assign n1534 = tstate == 3'b010;
  /*# T80.vhd:1124:74 */
  assign n1535 = ~wait_n;
  /*# T80.vhd:1124:63 */
  assign n1536 = n1535 & n1534;
  /*# T80.vhd:1125:49 */
  assign n1538 = n1645 ? 1'b1 : n1523;
  /*# T80.vhd:1136:79 */
  assign n1540 = ir == 8'b00110110;
  /*# T80.vhd:1136:92 */
  assign n1542 = 1'b1 & n1540;
  /*# T80.vhd:1136:73 */
  assign n1544 = n1542 ? 3'b010 : mcycle;
  /*# T80.vhd:1139:79 */
  assign n1546 = mcycle == 3'b111;
  /*# T80.vhd:1139:88 */
  assign n1550 = n1546 | 1'b0;
  /*# T80.vhd:1140:121 */
  assign n1552 = pre_xy_f_m + 3'b001;
  /*# T80.vhd:1141:79 */
  assign n1553 = mcycle == mcycles;
  /*# T80.vhd:1141:90 */
  assign n1554 = n1553 | no_btr;
  /*# T80.vhd:1141:117 */
  assign n1556 = mcycle == 3'b010;
  /*# T80.vhd:1141:125 */
  assign n1557 = i_djnz & n1556;
  /*# T80.vhd:1141:142 */
  assign n1558 = incdecz & n1557;
  /*# T80.vhd:1141:106 */
  assign n1559 = n1554 | n1558;
  /*# T80.vhd:1146:99 */
  assign n1561 = prefix == 2'b00;
  /*# T80.vhd:1146:88 */
  assign n1562 = n1561 & nmi_s;
  /*# T80.vhd:1150:103 */
  assign n1563 = ~int_n;
  /*# T80.vhd:1150:94 */
  assign n1564 = n1563 & inte_ff1;
  /*# T80.vhd:1150:119 */
  assign n1566 = prefix == 2'b00;
  /*# T80.vhd:1150:108 */
  assign n1567 = n1566 & n1564;
  /*# T80.vhd:1150:136 */
  assign n1568 = ~setei;
  /*# T80.vhd:1150:126 */
  assign n1569 = n1568 & n1567;
  /*# T80.vhd:1150:73 */
  assign n1571 = n1569 ? 1'b0 : n1516;
  /*# T80.vhd:1150:73 */
  assign n1573 = n1569 ? 1'b0 : n1518;
  /*# T80.vhd:1150:73 */
  assign n1576 = n1569 ? 1'b1 : 1'b0;
  /*# T80.vhd:1146:73 */
  assign n1578 = n1562 ? 1'b0 : n1571;
  /*# T80.vhd:1146:73 */
  assign n1579 = n1562 ? n1518 : n1573;
  /*# T80.vhd:1141:65 */
  assign n1581 = n1597 ? 1'b0 : n1476;
  /*# T80.vhd:1146:73 */
  assign n1583 = n1562 ? 1'b0 : n1576;
  /*# T80.vhd:1146:73 */
  assign n1587 = n1562 ? 1'b1 : 1'b0;
  /*# T80.vhd:1156:117 */
  assign n1590 = mcycle + 3'b001;
  /*# T80.vhd:1141:65 */
  assign n1592 = n1559 ? 1'b0 : n1531;
  /*# T80.vhd:1141:65 */
  assign n1594 = n1559 ? 3'b001 : n1590;
  /*# T80.vhd:1141:65 */
  assign n1595 = n1559 ? n1578 : n1516;
  /*# T80.vhd:1141:65 */
  assign n1596 = n1559 ? n1579 : n1518;
  /*# T80.vhd:1141:65 */
  assign n1597 = n1562 & n1559;
  /*# T80.vhd:1141:65 */
  assign n1598 = n1559 ? n1583 : intcycle;
  /*# T80.vhd:1141:65 */
  assign n1599 = n1559 ? n1587 : nmicycle;
  /*# T80.vhd:1139:65 */
  assign n1600 = n1550 ? n1531 : n1592;
  /*# T80.vhd:1139:65 */
  assign n1601 = n1550 ? n1552 : n1594;
  /*# T80.vhd:1139:65 */
  assign n1602 = n1550 ? n1516 : n1595;
  /*# T80.vhd:1139:65 */
  assign n1603 = n1550 ? n1518 : n1596;
  /*# T80.vhd:1139:65 */
  assign n1604 = n1550 ? n1476 : n1581;
  /*# T80.vhd:1139:65 */
  assign n1605 = n1550 ? intcycle : n1598;
  /*# T80.vhd:1139:65 */
  assign n1606 = n1550 ? nmicycle : n1599;
  /*# T80.vhd:1133:65 */
  assign n1607 = nextis_xy_fetch ? n1531 : n1600;
  /*# T80.vhd:1133:65 */
  assign n1609 = nextis_xy_fetch ? 3'b110 : n1601;
  /*# T80.vhd:1133:65 */
  assign n1610 = nextis_xy_fetch ? n1516 : n1602;
  /*# T80.vhd:1133:65 */
  assign n1611 = nextis_xy_fetch ? n1518 : n1603;
  /*# T80.vhd:1133:65 */
  assign n1612 = nextis_xy_fetch ? n1476 : n1604;
  /*# T80.vhd:1133:65 */
  assign n1613 = nextis_xy_fetch ? n1544 : pre_xy_f_m;
  /*# T80.vhd:1133:65 */
  assign n1614 = nextis_xy_fetch ? intcycle : n1605;
  /*# T80.vhd:1133:65 */
  assign n1615 = nextis_xy_fetch ? nmicycle : n1606;
  /*# T80.vhd:1129:57 */
  assign n1616 = busreq_s ? n1531 : n1607;
  /*# T80.vhd:1129:57 */
  assign n1618 = busreq_s ? tstate : 3'b001;
  /*# T80.vhd:1129:57 */
  assign n1619 = busreq_s ? mcycle : n1609;
  /*# T80.vhd:1129:57 */
  assign n1620 = busreq_s ? n1516 : n1610;
  /*# T80.vhd:1129:57 */
  assign n1621 = busreq_s ? n1518 : n1611;
  /*# T80.vhd:1129:57 */
  assign n1624 = busreq_s ? 1'b1 : 1'b0;
  /*# T80.vhd:1129:57 */
  assign n1625 = busreq_s ? n1476 : n1612;
  /*# T80.vhd:1129:57 */
  assign n1626 = busreq_s ? pre_xy_f_m : n1613;
  /*# T80.vhd:1129:57 */
  assign n1627 = busreq_s ? intcycle : n1614;
  /*# T80.vhd:1129:57 */
  assign n1628 = busreq_s ? nmicycle : n1615;
  /*# T80.vhd:1160:94 */
  assign n1629 = ~auto_wait_t2;
  /*# T80.vhd:1160:77 */
  assign n1630 = n1629 & auto_wait;
  /*# T80.vhd:1161:77 */
  assign n1632 = iorq_i & 1'b1;
  /*# T80.vhd:1161:111 */
  assign n1633 = ~auto_wait_t1;
  /*# T80.vhd:1161:94 */
  assign n1634 = n1633 & n1632;
  /*# T80.vhd:1160:101 */
  assign n1635 = n1630 | n1634;
  /*# T80.vhd:1160:101 */
  assign n1636 = ~n1635;
  /*# T80.vhd:1162:82 */
  assign n1638 = tstate + 3'b001;
  /*# T80.vhd:1160:57 */
  assign n1639 = n1636 ? n1638 : tstate;
  /*# T80.vhd:1125:49 */
  assign n1640 = t_res ? n1616 : n1531;
  /*# T80.vhd:1125:49 */
  assign n1641 = t_res ? n1618 : n1639;
  /*# T80.vhd:1125:49 */
  assign n1642 = t_res ? n1619 : mcycle;
  /*# T80.vhd:1125:49 */
  assign n1643 = t_res ? n1620 : n1516;
  /*# T80.vhd:1125:49 */
  assign n1644 = t_res ? n1621 : n1518;
  /*# T80.vhd:1125:49 */
  assign n1645 = halt & t_res;
  /*# T80.vhd:1125:49 */
  assign n1647 = t_res ? n1624 : 1'b0;
  /*# T80.vhd:1125:49 */
  assign n1648 = t_res ? n1625 : n1476;
  /*# T80.vhd:1125:49 */
  assign n1649 = t_res ? n1626 : pre_xy_f_m;
  /*# T80.vhd:1125:49 */
  assign n1650 = t_res ? n1627 : intcycle;
  /*# T80.vhd:1125:49 */
  assign n1651 = t_res ? n1628 : nmicycle;
  /*# T80.vhd:1124:49 */
  assign n1652 = n1536 ? n1531 : n1640;
  /*# T80.vhd:1124:49 */
  assign n1653 = n1536 ? tstate : n1641;
  /*# T80.vhd:1124:49 */
  assign n1654 = n1536 ? mcycle : n1642;
  /*# T80.vhd:1124:49 */
  assign n1655 = n1536 ? n1516 : n1643;
  /*# T80.vhd:1124:49 */
  assign n1656 = n1536 ? n1518 : n1644;
  /*# T80.vhd:1124:49 */
  assign n1657 = n1536 ? n1523 : n1538;
  /*# T80.vhd:1124:49 */
  assign n1659 = n1536 ? 1'b0 : n1647;
  /*# T80.vhd:1124:49 */
  assign n1661 = n1536 ? n1476 : n1648;
  /*# T80.vhd:1124:49 */
  assign n1662 = n1536 ? pre_xy_f_m : n1649;
  /*# T80.vhd:1124:49 */
  assign n1663 = n1536 ? intcycle : n1650;
  /*# T80.vhd:1124:49 */
  assign n1664 = n1536 ? nmicycle : n1651;
  /*# T80.vhd:1121:41 */
  assign n1665 = n1532 ? n1531 : n1652;
  /*# T80.vhd:1121:41 */
  assign n1666 = n1532 ? tstate : n1653;
  /*# T80.vhd:1121:41 */
  assign n1667 = n1532 ? mcycle : n1654;
  /*# T80.vhd:1121:41 */
  assign n1668 = n1532 ? n1516 : n1655;
  /*# T80.vhd:1121:41 */
  assign n1669 = n1532 ? n1518 : n1656;
  /*# T80.vhd:1121:41 */
  assign n1670 = n1532 ? n1523 : n1657;
  /*# T80.vhd:1121:41 */
  assign n1671 = n1532 ? busack : n1659;
  /*# T80.vhd:1121:41 */
  assign n1672 = n1532 ? n1476 : n1661;
  /*# T80.vhd:1121:41 */
  assign n1673 = n1532 ? pre_xy_f_m : n1662;
  /*# T80.vhd:1121:41 */
  assign n1674 = n1532 ? intcycle : n1663;
  /*# T80.vhd:1121:41 */
  assign n1675 = n1532 ? nmicycle : n1664;
  /*# T80.vhd:1166:51 */
  assign n1677 = tstate == 3'b000;
  /*# T80.vhd:1166:41 */
  assign n1679 = n1677 ? 1'b0 : n1665;
  /*# T80.vhd:1088:33 */
  assign n1680 = cen ? n1679 : n1768;
  /*# T80.vhd:1088:33 */
  assign n1681 = cen ? n1666 : tstate;
  /*# T80.vhd:1088:33 */
  assign n1682 = cen ? n1667 : mcycle;
  /*# T80.vhd:1088:33 */
  assign n1683 = cen ? n1668 : inte_ff1;
  /*# T80.vhd:1088:33 */
  assign n1684 = cen ? n1669 : inte_ff2;
  /*# T80.vhd:1088:33 */
  assign n1685 = cen ? n1670 : halt_ff;
  /*# T80.vhd:1088:33 */
  assign n1686 = cen ? n1477 : busreq_s;
  /*# T80.vhd:1088:33 */
  assign n1687 = cen ? n1671 : busack;
  /*# T80.vhd:1088:33 */
  assign n1688 = cen ? n1672 : n1476;
  /*# T80.vhd:1088:33 */
  assign n1689 = cen ? n1673 : pre_xy_f_m;
  /*# T80.vhd:1088:33 */
  assign n1690 = cen ? n1503 : no_btr;
  /*# T80.vhd:1088:33 */
  assign n1691 = cen ? n1480 : auto_wait_t1;
  /*# T80.vhd:1088:33 */
  assign n1692 = cen ? n1482 : auto_wait_t2;
  /*# T80.vhd:1088:33 */
  assign n1693 = cen ? n1674 : intcycle;
  /*# T80.vhd:1088:33 */
  assign n1694 = cen ? n1675 : nmicycle;
  /*# T80.vhd:1079:25 */
  assign n1695 = dirset ? n1768 : n1680;
  /*# T80.vhd:1079:25 */
  assign n1696 = dirset ? tstate : n1681;
  /*# T80.vhd:1079:25 */
  assign n1697 = dirset ? mcycle : n1682;
  /*# T80.vhd:1079:25 */
  assign n1698 = dirset ? n1472 : n1683;
  /*# T80.vhd:1079:25 */
  assign n1699 = dirset ? n1471 : n1684;
  /*# T80.vhd:1079:25 */
  assign n1700 = dirset ? halt_ff : n1685;
  /*# T80.vhd:1079:25 */
  assign n1701 = dirset ? busreq_s : n1686;
  /*# T80.vhd:1079:25 */
  assign n1702 = dirset ? busack : n1687;
  /*# T80.vhd:1079:25 */
  assign n1703 = dirset ? nmi_s : n1688;
  /*# T80.vhd:1079:25 */
  assign n1704 = dirset ? pre_xy_f_m : n1689;
  /*# T80.vhd:1079:25 */
  assign n1705 = dirset ? no_btr : n1690;
  /*# T80.vhd:1079:25 */
  assign n1706 = dirset ? auto_wait_t1 : n1691;
  /*# T80.vhd:1079:25 */
  assign n1707 = dirset ? auto_wait_t2 : n1692;
  /*# T80.vhd:1079:25 */
  assign n1708 = dirset ? intcycle : n1693;
  /*# T80.vhd:1079:25 */
  assign n1709 = dirset ? nmicycle : n1694;
  /*# T80.vhd:1079:25 */
  assign n1710 = dirset ? n1466_oldnmi_n : nmi_n;
  /*# T80.vhd:1174:57 */
  assign n1761 = mcycle == 3'b001;
  /*# T80.vhd:1174:46 */
  assign n1762 = n1761 & intcycle;
  /*# T80.vhd:1174:26 */
  assign n1763 = n1762 ? 1'b1 : 1'b0;
  /*# T80.vhd:147:16 */
  assign n1765 = {\regs.doah , \regs.doal };
  /*# T80.vhd:148:16 */
  assign n1766 = {\regs.dobh , \regs.dobl };
  /*# T80.vhd:149:16 */
  assign n1767 = {\regs.doch , \regs.docl };
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1768 <= 1'b1;
    else
      n1768 <= n1695;
  /*# T80.vhd:1032:17 */
  assign n1769 = n1445 ? n1457 : n1770;
  /*# T80.vhd:1032:17 */
  always @(posedge clk_n or posedge n1442)
    if (n1442)
      n1770 <= 1'b1;
    else
      n1770 <= n1769;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1771 <= 16'b0000000000000000;
    else
      n1771 <= n965;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1772 <= 8'b00000000;
    else
      n1772 <= n966;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1773 <= 8'b11111111;
    else
      n1773 <= n967;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1774 <= 8'b11111111;
    else
      n1774 <= n968;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1775 <= 8'b11111111;
    else
      n1775 <= n969;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1776 <= 8'b11111111;
    else
      n1776 <= n970;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1777 <= 8'b00000000;
    else
      n1777 <= n971;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1778 <= 8'b00000000;
    else
      n1778 <= n972;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1779 <= 16'b1111111111111111;
    else
      n1779 <= n973;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1780 <= 16'b0000000000000000;
    else
      n1780 <= n974;
  /*# T80.vhd:820:17 */
  assign n1781 = clken ? n1092 : regaddra_r;
  /*# T80.vhd:820:17 */
  always @(posedge clk_n)
    n1782 <= n1781;
  /*# T80.vhd:820:17 */
  assign n1783 = clken ? n1106 : regaddrb_r;
  /*# T80.vhd:820:17 */
  always @(posedge clk_n)
    n1784 <= n1783;
  /*# T80.vhd:820:17 */
  assign n1785 = clken ? n1123 : regaddrc;
  /*# T80.vhd:820:17 */
  always @(posedge clk_n)
    n1786 <= n1785;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1787 <= 1'b0;
    else
      n1787 <= n975;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1788 <= 16'b0000000000000000;
    else
      n1788 <= n976;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1789 <= 8'b00000000;
    else
      n1789 <= n977;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1790 <= 2'b00;
    else
      n1790 <= n978;
  /*# T80.vhd:820:17 */
  assign n1791 = clken ? regbusa : regbusa_r;
  /*# T80.vhd:820:17 */
  always @(posedge clk_n)
    n1792 <= n1791;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1793 <= 3'b000;
    else
      n1793 <= n1696;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1794 <= 3'b001;
    else
      n1794 <= n1697;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1795 <= 1'b0;
    else
      n1795 <= n1698;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1796 <= 1'b0;
    else
      n1796 <= n1699;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1797 <= 1'b0;
    else
      n1797 <= n1700;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1798 <= 1'b0;
    else
      n1798 <= n1701;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1799 <= 1'b0;
    else
      n1799 <= n1702;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1800 <= 1'b0;
    else
      n1800 <= n1703;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1801 <= 2'b00;
    else
      n1801 <= n979;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1802 <= 2'b00;
    else
      n1802 <= n980;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1803 <= 3'b000;
    else
      n1803 <= n1704;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1804 <= 1'b0;
    else
      n1804 <= n981;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1805 <= 1'b0;
    else
      n1805 <= n1705;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1806 <= 1'b0;
    else
      n1806 <= n982;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1807 <= 1'b0;
    else
      n1807 <= n1706;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1808 <= 1'b0;
    else
      n1808 <= n1707;
  /*# T80.vhd:820:17 */
  assign n1809 = clken ? n1146 : incdecz;
  /*# T80.vhd:820:17 */
  always @(posedge clk_n)
    n1810 <= n1809;
  /*# T80.vhd:960:17 */
  assign n1811 = clken ? n1433 : busb;
  /*# T80.vhd:960:17 */
  always @(posedge clk_n)
    n1812 <= n1811;
  /*# T80.vhd:960:17 */
  assign n1813 = clken ? n1434 : busa;
  /*# T80.vhd:960:17 */
  always @(posedge clk_n)
    n1814 <= n1813;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1815 <= 5'b00000;
    else
      n1815 <= n983;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1816 <= 1'b0;
    else
      n1816 <= n984;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1817 <= 1'b0;
    else
      n1817 <= n985;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1818 <= 4'b0000;
    else
      n1818 <= n986;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1819 <= 1'b0;
    else
      n1819 <= n987;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1820 <= 1'b0;
    else
      n1820 <= n988;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1821 <= 3'b000;
    else
      n1821 <= n989;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1822 <= 1'b0;
    else
      n1822 <= n1708;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n or posedge n1469)
    if (n1469)
      n1823 <= 1'b0;
    else
      n1823 <= n1709;
  /*# T80.vhd:405:17 */
  always @(posedge clk_n or posedge n306)
    if (n306)
      n1824 <= 1'b0;
    else
      n1824 <= n990;
  /*# T80.vhd:1059:26 */
  assign n1825 = ~n1469;
  /*# T80.vhd:1077:17 */
  assign n1826 = n1825 ? n1710 : n1466_oldnmi_n;
  /*# T80.vhd:1077:17 */
  always @(posedge clk_n)
    n1827 <= n1826;
endmodule

module T80pa_ghdl
  (input  RESET_n,
   input  CLK,
   input  CEN_p,
   input  CEN_n,
   input  WAIT_n,
   input  INT_n,
   input  NMI_n,
   input  BUSRQ_n,
   output M1_n,
   output MREQ_n,
   output IORQ_n,
   output RD_n,
   output WR_n,
   output RFSH_n,
   output HALT_n,
   output BUSAK_n,
   input  OUT0,
   output [15:0] A,
   input  [7:0] DI,
   output [7:0] DO,
   output [211:0] REG,
   input  DIRSet,
   input  [211:0] DIR);
  wire intcycle_n;
  wire [1:0] intcycled_n;
  wire iorq;
  wire noread;
  wire write;
  wire busak;
  wire [7:0] di_reg;
  wire [2:0] mcycle;
  wire [2:0] tstate;
  wire cen_pol;
  wire [15:0] a_int;
  wire [15:0] a_last;
  wire n11;
  wire n12;
  wire [15:0] n13;
  wire \u0.m1_n ;
  wire \u0.rfsh_n ;
  wire \u0.halt_n ;
  wire \u0.inte ;
  wire \u0.stop ;
  wire n14;
  wire n15;
  localparam n16 = 1'b1;
  wire n33;
  wire n34;
  wire n35;
  wire n37;
  wire n39;
  wire n41;
  wire n43;
  wire n45;
  wire n47;
  wire n48;
  wire n49;
  wire n51;
  wire n52;
  wire n53;
  wire n54;
  wire n55;
  wire n56;
  wire n57;
  wire n58;
  wire n60;
  wire n61;
  wire n63;
  wire n65;
  wire n66;
  wire [7:0] n67;
  wire n69;
  wire n71;
  wire n72;
  wire [1:0] n73;
  wire n74;
  wire n75;
  wire n76;
  wire n77;
  wire n78;
  wire n79;
  wire [1:0] n80;
  wire [15:0] n81;
  wire n83;
  wire n85;
  wire n87;
  wire [1:0] n89;
  wire n91;
  wire n93;
  wire n94;
  wire n95;
  wire n96;
  wire n98;
  wire n100;
  wire n101;
  wire [15:0] n102;
  wire n103;
  wire n104;
  wire n105;
  wire n107;
  wire n108;
  wire n109;
  wire n111;
  wire n113;
  wire n115;
  wire n117;
  wire n119;
  wire n120;
  wire n121;
  wire n122;
  wire n123;
  wire [1:0] n124;
  wire [15:0] n125;
  wire n126;
  wire n127;
  wire n128;
  wire n129;
  wire n130;
  wire n131;
  wire n132;
  wire [15:0] n133;
  wire n134;
  wire n135;
  wire n136;
  wire n137;
  wire [1:0] n138;
  wire [7:0] n139;
  wire n141;
  wire [15:0] n142;
  wire n144;
  wire n146;
  wire n148;
  wire n150;
  wire [1:0] n151;
  wire [7:0] n153;
  wire n155;
  wire [15:0] n156;
  reg n166;
  reg n167;
  reg n168;
  reg n169;
  reg [1:0] n170;
  reg [7:0] n171;
  reg n172;
  reg [15:0] n173;
  wire [7:0] n7669;
  wire [211:0] n7670;
  assign M1_n = \u0.m1_n ; //(module output)
  assign MREQ_n = n166; //(module output)
  assign IORQ_n = n167; //(module output)
  assign RD_n = n168; //(module output)
  assign WR_n = n169; //(module output)
  assign RFSH_n = \u0.rfsh_n ; //(module output)
  assign HALT_n = \u0.halt_n ; //(module output)
  assign BUSAK_n = busak; //(module output)
  assign A = n13; //(module output)
  assign DO = n7669; //(module output)
  assign REG = n7670; //(module output)
  /*# T80pa.vhd:94:16 */
  assign intcycled_n = n170; // (signal)
  /*# T80pa.vhd:99:16 */
  assign di_reg = n171; // (signal)
  /*# T80pa.vhd:102:16 */
  assign cen_pol = n172; // (signal)
  /*# T80pa.vhd:104:16 */
  assign a_last = n173; // (signal)
  /*# T80pa.vhd:108:32 */
  assign n11 = ~noread;
  /*# T80pa.vhd:108:38 */
  assign n12 = n11 | write;
  /*# T80pa.vhd:108:20 */
  assign n13 = n12 ? a_int : a_last;
  /*# T80pa.vhd:112:9 */
  t80_Brtl_0_1_0_1_2_3_4_5_6_7 u0 (
    .reset_n(RESET_n),
    .clk_n(CLK),
    .cen(n15),
    .wait_n(1'b1),
    .int_n(INT_n),
    .nmi_n(NMI_n),
    .busrq_n(BUSRQ_n),
    .dinst(DI),
    .di(di_reg),
    .out0(OUT0),
    .dirset(DIRSet),
    .dir(DIR),
    .m1_n(\u0.m1_n ),
    .iorq(iorq),
    .noread(noread),
    .write(write),
    .rfsh_n(\u0.rfsh_n ),
    .halt_n(\u0.halt_n ),
    .busak_n(busak),
    .a(a_int),
    .\do (n7669),
    .mc(mcycle),
    .ts(tstate),
    .intcycle_n(intcycle_n),
    .inte(),
    .stop(),
    .\reg (n7670));
  /*# T80pa.vhd:118:46 */
  assign n14 = ~cen_pol;
  /*# T80pa.vhd:118:42 */
  assign n15 = CEN_p & n14;
  /*# T80pa.vhd:148:36 */
  assign n33 = ~RESET_n;
  /*# T80pa.vhd:155:55 */
  assign n34 = ~cen_pol;
  /*# T80pa.vhd:155:43 */
  assign n35 = n34 & CEN_p;
  /*# T80pa.vhd:157:43 */
  assign n37 = mcycle == 3'b001;
  /*# T80pa.vhd:158:51 */
  assign n39 = tstate == 3'b010;
  /*# T80pa.vhd:157:33 */
  assign n41 = n54 ? 1'b1 : n166;
  /*# T80pa.vhd:158:41 */
  assign n43 = n39 ? 1'b1 : n167;
  /*# T80pa.vhd:158:41 */
  assign n45 = n39 ? 1'b1 : n168;
  /*# T80pa.vhd:164:51 */
  assign n47 = tstate == 3'b001;
  /*# T80pa.vhd:164:59 */
  assign n48 = iorq & n47;
  /*# T80pa.vhd:165:59 */
  assign n49 = ~write;
  /*# T80pa.vhd:164:41 */
  assign n51 = n48 ? 1'b0 : n167;
  /*# T80pa.vhd:164:41 */
  assign n52 = n48 ? write : n168;
  /*# T80pa.vhd:164:41 */
  assign n53 = n48 ? n49 : n169;
  /*# T80pa.vhd:157:33 */
  assign n54 = n39 & n37;
  /*# T80pa.vhd:157:33 */
  assign n55 = n37 ? n43 : n51;
  /*# T80pa.vhd:157:33 */
  assign n56 = n37 ? n45 : n52;
  /*# T80pa.vhd:157:33 */
  assign n57 = n37 ? n169 : n53;
  /*# T80pa.vhd:170:43 */
  assign n58 = cen_pol & CEN_n;
  /*# T80pa.vhd:171:43 */
  assign n60 = tstate == 3'b010;
  /*# T80pa.vhd:172:52 */
  assign n61 = ~WAIT_n;
  /*# T80pa.vhd:171:33 */
  assign n63 = n60 ? n61 : 1'b0;
  /*# T80pa.vhd:176:43 */
  assign n65 = tstate == 3'b011;
  /*# T80pa.vhd:176:51 */
  assign n66 = busak & n65;
  /*# T80pa.vhd:170:25 */
  assign n67 = n131 ? DI : di_reg;
  /*# T80pa.vhd:179:43 */
  assign n69 = mcycle == 3'b001;
  /*# T80pa.vhd:180:51 */
  assign n71 = tstate == 3'b001;
  /*# T80pa.vhd:181:75 */
  assign n72 = intcycled_n[0]; // extract
  /*# T80pa.vhd:181:79 */
  assign n73 = {n72, intcycle_n};
  /*# T80pa.vhd:182:59 */
  assign n74 = ~intcycle_n;
  /*# T80pa.vhd:183:59 */
  assign n75 = ~intcycle_n;
  /*# T80pa.vhd:184:70 */
  assign n76 = intcycled_n[1]; // extract
  /*# T80pa.vhd:180:41 */
  assign n77 = n71 ? n75 : n166;
  /*# T80pa.vhd:180:41 */
  assign n78 = n71 ? n76 : n167;
  /*# T80pa.vhd:180:41 */
  assign n79 = n71 ? n74 : n168;
  /*# T80pa.vhd:180:41 */
  assign n80 = n71 ? n73 : intcycled_n;
  /*# T80pa.vhd:180:41 */
  assign n81 = n71 ? a_int : a_last;
  /*# T80pa.vhd:187:51 */
  assign n83 = tstate == 3'b011;
  /*# T80pa.vhd:187:41 */
  assign n85 = n83 ? 1'b0 : n77;
  /*# T80pa.vhd:187:41 */
  assign n87 = n83 ? 1'b1 : n79;
  /*# T80pa.vhd:187:41 */
  assign n89 = n83 ? 2'b11 : n80;
  /*# T80pa.vhd:192:51 */
  assign n91 = tstate == 3'b100;
  /*# T80pa.vhd:192:41 */
  assign n93 = n91 ? 1'b1 : n85;
  /*# T80pa.vhd:196:51 */
  assign n94 = ~noread;
  /*# T80pa.vhd:196:66 */
  assign n95 = ~iorq;
  /*# T80pa.vhd:196:57 */
  assign n96 = n95 & n94;
  /*# T80pa.vhd:197:59 */
  assign n98 = tstate == 3'b001;
  /*# T80pa.vhd:196:41 */
  assign n100 = n103 ? 1'b0 : n166;
  /*# T80pa.vhd:196:41 */
  assign n101 = n104 ? write : n168;
  /*# T80pa.vhd:196:41 */
  assign n102 = n105 ? a_int : a_last;
  /*# T80pa.vhd:196:41 */
  assign n103 = n98 & n96;
  /*# T80pa.vhd:196:41 */
  assign n104 = n98 & n96;
  /*# T80pa.vhd:196:41 */
  assign n105 = n98 & n96;
  /*# T80pa.vhd:203:51 */
  assign n107 = tstate == 3'b010;
  /*# T80pa.vhd:204:59 */
  assign n108 = ~write;
  /*# T80pa.vhd:203:41 */
  assign n109 = n107 ? n108 : n169;
  /*# T80pa.vhd:206:51 */
  assign n111 = tstate == 3'b011;
  /*# T80pa.vhd:206:41 */
  assign n113 = n111 ? 1'b1 : n100;
  /*# T80pa.vhd:206:41 */
  assign n115 = n111 ? 1'b1 : n167;
  /*# T80pa.vhd:206:41 */
  assign n117 = n111 ? 1'b1 : n101;
  /*# T80pa.vhd:206:41 */
  assign n119 = n111 ? 1'b1 : n109;
  /*# T80pa.vhd:179:33 */
  assign n120 = n69 ? n93 : n113;
  /*# T80pa.vhd:179:33 */
  assign n121 = n69 ? n78 : n115;
  /*# T80pa.vhd:179:33 */
  assign n122 = n69 ? n87 : n117;
  /*# T80pa.vhd:179:33 */
  assign n123 = n69 ? n169 : n119;
  /*# T80pa.vhd:170:25 */
  assign n124 = n130 ? n89 : intcycled_n;
  /*# T80pa.vhd:179:33 */
  assign n125 = n69 ? n81 : n102;
  /*# T80pa.vhd:170:25 */
  assign n126 = n58 ? n120 : n166;
  /*# T80pa.vhd:170:25 */
  assign n127 = n58 ? n121 : n167;
  /*# T80pa.vhd:170:25 */
  assign n128 = n58 ? n122 : n168;
  /*# T80pa.vhd:170:25 */
  assign n129 = n58 ? n123 : n169;
  /*# T80pa.vhd:170:25 */
  assign n130 = n69 & n58;
  /*# T80pa.vhd:170:25 */
  assign n131 = n66 & n58;
  /*# T80pa.vhd:170:25 */
  assign n132 = n58 ? n63 : cen_pol;
  /*# T80pa.vhd:170:25 */
  assign n133 = n58 ? n125 : a_last;
  /*# T80pa.vhd:155:25 */
  assign n134 = n35 ? n41 : n126;
  /*# T80pa.vhd:155:25 */
  assign n135 = n35 ? n55 : n127;
  /*# T80pa.vhd:155:25 */
  assign n136 = n35 ? n56 : n128;
  /*# T80pa.vhd:155:25 */
  assign n137 = n35 ? n57 : n129;
  /*# T80pa.vhd:155:25 */
  assign n138 = n35 ? intcycled_n : n124;
  /*# T80pa.vhd:155:25 */
  assign n139 = n35 ? di_reg : n67;
  /*# T80pa.vhd:155:25 */
  assign n141 = n35 ? 1'b1 : n132;
  /*# T80pa.vhd:155:25 */
  assign n142 = n35 ? a_last : n133;
  /*# T80pa.vhd:148:25 */
  assign n144 = n33 ? 1'b1 : n134;
  /*# T80pa.vhd:148:25 */
  assign n146 = n33 ? 1'b1 : n135;
  /*# T80pa.vhd:148:25 */
  assign n148 = n33 ? 1'b1 : n136;
  /*# T80pa.vhd:148:25 */
  assign n150 = n33 ? 1'b1 : n137;
  /*# T80pa.vhd:148:25 */
  assign n151 = n33 ? intcycled_n : n138;
  /*# T80pa.vhd:148:25 */
  assign n153 = n33 ? 8'b00000000 : n139;
  /*# T80pa.vhd:148:25 */
  assign n155 = n33 ? 1'b0 : n141;
  /*# T80pa.vhd:148:25 */
  assign n156 = n33 ? a_last : n142;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n166 <= n144;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n167 <= n146;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n168 <= n148;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n169 <= n150;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n170 <= n151;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n171 <= n153;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n172 <= n155;
  /*# T80pa.vhd:147:17 */
  always @(posedge CLK)
    n173 <= n156;
endmodule


module T80pa(input RESET_n,CLK,CEN_p,CEN_n,WAIT_n,INT_n,NMI_n,BUSRQ_n,DIRSET,OUT0,
 input [211:0] DIR,input [7:0] DI,output [15:0] A,output [7:0] DO,
 output RD_n,WR_n,RFSH_n,IORQ_n,M1_n,BUSAK_n,HALT_n,MREQ_n,Stop,output [211:0] REG);
 assign Stop=1'b0;
 T80pa_ghdl u(.RESET_n(RESET_n),.CLK(CLK),.CEN_p(CEN_p),.CEN_n(CEN_n),.WAIT_n(WAIT_n),.INT_n(INT_n),
 .NMI_n(NMI_n),.BUSRQ_n(BUSRQ_n),.DIRSet(DIRSET),.OUT0(OUT0),.DIR(DIR),.DI(DI),
 .A(A),.DO(DO),.RD_n(RD_n),.WR_n(WR_n),.RFSH_n(RFSH_n),.IORQ_n(IORQ_n),.M1_n(M1_n),
 .BUSAK_n(BUSAK_n),.HALT_n(HALT_n),.MREQ_n(MREQ_n),.REG(REG));
endmodule
