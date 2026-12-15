// SPDX-License-Identifier: BSD-3-Clause
// Original address routing generator; derived solely from MAME 0.289
// hardware address maps. Attribution and license in reference/NOTICE.md.
module licensed_upl_route(input wire [4:0] profile,input wire [15:0] address,input wire write_cycle,
 output reg [7:0] route,output reg [15:0] offset);
 reg [15:0] a;
 always @* begin
  route=0;offset=0;a=address;
  case(profile)
   5'd0: begin // ninjakd2_main_cpu
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd1;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'hbfff && !write_cycle) begin route=8'd2;offset=a-16'h8000;end
    if(a==16'hc000 && !write_cycle) begin route=8'd3;offset=a-16'hc000;end
    if(a==16'hc001 && !write_cycle) begin route=8'd4;offset=a-16'hc001;end
    if(a==16'hc002 && !write_cycle) begin route=8'd5;offset=a-16'hc002;end
    if(a==16'hc003 && !write_cycle) begin route=8'd6;offset=a-16'hc003;end
    if(a==16'hc004 && !write_cycle) begin route=8'd7;offset=a-16'hc004;end
    if(a==16'hc200 && write_cycle) begin route=8'd8;offset=a-16'hc200;end
    if(a==16'hc201 && write_cycle) begin route=8'd9;offset=a-16'hc201;end
    if(a==16'hc202 && write_cycle) begin route=8'd10;offset=a-16'hc202;end
    if(a==16'hc203 && write_cycle) begin route=8'd11;offset=a-16'hc203;end
    if(a>=16'hc208 && a<=16'hc20c && write_cycle) begin route=8'd12;offset=a-16'hc208;end
    if(a>=16'hc800 && a<=16'hcdff) begin route=8'd13;offset=a-16'hc800;end
    if(a>=16'hd000 && a<=16'hd7ff) begin route=8'd14;offset=a-16'hd000;end
    if(a>=16'hd800 && a<=16'hdfff) begin route=8'd15;offset=a-16'hd800;end
    if(a>=16'he000 && a<=16'hf9ff) begin route=8'd16;offset=a-16'he000;end
    if(a>=16'hfa00 && a<=16'hffff) begin route=8'd17;offset=a-16'hfa00;end
   end
   5'd1: begin // mnight_main_cpu
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd18;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'hbfff && !write_cycle) begin route=8'd19;offset=a-16'h8000;end
    if(a>=16'hc000 && a<=16'hd9ff) begin route=8'd20;offset=a-16'hc000;end
    if(a>=16'hda00 && a<=16'hdfff) begin route=8'd21;offset=a-16'hda00;end
    if(a>=16'he000 && a<=16'he7ff) begin route=8'd22;offset=a-16'he000;end
    if(a>=16'he800 && a<=16'hefff) begin route=8'd23;offset=a-16'he800;end
    if(a>=16'hf000 && a<=16'hf5ff) begin route=8'd24;offset=a-16'hf000;end
    if(a==16'hf800 && !write_cycle) begin route=8'd25;offset=a-16'hf800;end
    if(a==16'hf801 && !write_cycle) begin route=8'd26;offset=a-16'hf801;end
    if(a==16'hf802 && !write_cycle) begin route=8'd27;offset=a-16'hf802;end
    if(a==16'hf803 && !write_cycle) begin route=8'd28;offset=a-16'hf803;end
    if(a==16'hf804 && !write_cycle) begin route=8'd29;offset=a-16'hf804;end
    if(a==16'hfa00 && write_cycle) begin route=8'd30;offset=a-16'hfa00;end
    if(a==16'hfa01 && write_cycle) begin route=8'd31;offset=a-16'hfa01;end
    if(a==16'hfa02 && write_cycle) begin route=8'd32;offset=a-16'hfa02;end
    if(a==16'hfa03 && write_cycle) begin route=8'd33;offset=a-16'hfa03;end
    if(a>=16'hfa08 && a<=16'hfa0c && write_cycle) begin route=8'd34;offset=a-16'hfa08;end
   end
   5'd2: begin // robokid_main_cpu
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd35;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'hbfff && !write_cycle) begin route=8'd36;offset=a-16'h8000;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd37;offset=a-16'hc000;end
    if(a>=16'hc800 && a<=16'hcfff) begin route=8'd38;offset=a-16'hc800;end
    if(a>=16'hd000 && a<=16'hd3ff) begin route=8'd39;offset=a-16'hd000;end
    if(a>=16'hd400 && a<=16'hd7ff) begin route=8'd40;offset=a-16'hd400;end
    if(a>=16'hd800 && a<=16'hdbff) begin route=8'd41;offset=a-16'hd800;end
    if(a==16'hdc00) begin route=8'd42;offset=a-16'hdc00;end
    if(a==16'hdc01) begin route=8'd43;offset=a-16'hdc01;end
    if(a==16'hdc02) begin route=8'd44;offset=a-16'hdc02;end
    if(a==16'hdc03) begin route=8'd45;offset=a-16'hdc03;end
    if(a==16'hdc04 && !write_cycle) begin route=8'd46;offset=a-16'hdc04;end
    if(a>=16'hdd00 && a<=16'hdd04 && write_cycle) begin route=8'd47;offset=a-16'hdd00;end
    if(a==16'hdd05 && write_cycle) begin route=8'd48;offset=a-16'hdd05;end
    if(a>=16'hde00 && a<=16'hde04 && write_cycle) begin route=8'd49;offset=a-16'hde00;end
    if(a==16'hde05 && write_cycle) begin route=8'd50;offset=a-16'hde05;end
    if(a>=16'hdf00 && a<=16'hdf04 && write_cycle) begin route=8'd51;offset=a-16'hdf00;end
    if(a==16'hdf05 && write_cycle) begin route=8'd52;offset=a-16'hdf05;end
    if(a>=16'he000 && a<=16'hf9ff) begin route=8'd53;offset=a-16'he000;end
    if(a>=16'hfa00 && a<=16'hffff) begin route=8'd54;offset=a-16'hfa00;end
   end
   5'd3: begin // omegaf_main_cpu
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd55;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'hbfff && !write_cycle) begin route=8'd56;offset=a-16'h8000;end
    if(a==16'hc000) begin route=8'd57;offset=a-16'hc000;end
    if(a>=16'hc001 && a<=16'hc003 && !write_cycle) begin route=8'd58;offset=a-16'hc001;end
    if(a==16'hc001 && write_cycle) begin route=8'd59;offset=a-16'hc001;end
    if(a==16'hc002 && write_cycle) begin route=8'd60;offset=a-16'hc002;end
    if(a==16'hc003 && write_cycle) begin route=8'd61;offset=a-16'hc003;end
    if(a>=16'hc004 && a<=16'hc006 && write_cycle) begin route=8'd62;offset=a-16'hc004;end
    if(a>=16'hc100 && a<=16'hc104 && write_cycle) begin route=8'd63;offset=a-16'hc100;end
    if(a==16'hc105 && write_cycle) begin route=8'd64;offset=a-16'hc105;end
    if(a==16'hc1e7 && !write_cycle) begin route=8'd65;offset=a-16'hc1e7;end
    if(a>=16'hc200 && a<=16'hc204 && write_cycle) begin route=8'd66;offset=a-16'hc200;end
    if(a==16'hc205 && write_cycle) begin route=8'd67;offset=a-16'hc205;end
    if(a>=16'hc300 && a<=16'hc304 && write_cycle) begin route=8'd68;offset=a-16'hc300;end
    if(a==16'hc305 && write_cycle) begin route=8'd69;offset=a-16'hc305;end
    if(a>=16'hc400 && a<=16'hc7ff) begin route=8'd70;offset=a-16'hc400;end
    if(a>=16'hc800 && a<=16'hcbff) begin route=8'd71;offset=a-16'hc800;end
    if(a>=16'hcc00 && a<=16'hcfff) begin route=8'd72;offset=a-16'hcc00;end
    if(a>=16'hd000 && a<=16'hd7ff) begin route=8'd73;offset=a-16'hd000;end
    if(a>=16'hd800 && a<=16'hdfff) begin route=8'd74;offset=a-16'hd800;end
    if(a>=16'he000 && a<=16'hf9ff) begin route=8'd75;offset=a-16'he000;end
    if(a>=16'hfa00 && a<=16'hffff) begin route=8'd76;offset=a-16'hfa00;end
   end
   5'd4: begin // ninjakid_nopcm_sound_cpu
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd77;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'hbfff && !write_cycle) begin route=8'd78;offset=a-16'h8000;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd79;offset=a-16'hc000;end
    if(a==16'he000 && !write_cycle) begin route=8'd80;offset=a-16'he000;end
   end
   5'd5: begin // ninjakd2_sound_cpu
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd77;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'hbfff && !write_cycle) begin route=8'd78;offset=a-16'h8000;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd79;offset=a-16'hc000;end
    if(a==16'he000 && !write_cycle) begin route=8'd80;offset=a-16'he000;end
    if(a==16'hf000 && write_cycle) begin route=8'd81;offset=a-16'hf000;end
   end
   5'd6: begin // decrypted_opcodes_map
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd82;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'hbfff && !write_cycle) begin route=8'd83;offset=a-16'h8000;end
   end
   5'd7: begin // ninjakd2_sound_io
    a=address & 16'h00ff;
    if(a>=16'h0000 && a<=16'h0001 && write_cycle) begin route=8'd84;offset=a-16'h0000;end
    if(a>=16'h0080 && a<=16'h0081 && write_cycle) begin route=8'd85;offset=a-16'h0080;end
   end
   5'd8: begin // nova2001_map
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd86;offset=a-16'h0000;end
    if(a>=16'ha000 && a<=16'ha7ff) begin route=8'd87;offset=a-16'ha000;end
    if(a>=16'ha800 && a<=16'hafff) begin route=8'd88;offset=a-16'ha800;end
    if(a>=16'hb000 && a<=16'hb7ff) begin route=8'd89;offset=a-16'hb000;end
    if(a>=16'hb800 && a<=16'hbfff && write_cycle) begin route=8'd90;offset=a-16'hb800;end
    if(a==16'hc000) begin route=8'd91;offset=a-16'hc000;end
    if(a==16'hc001) begin route=8'd92;offset=a-16'hc001;end
    if(a==16'hc002 && write_cycle) begin route=8'd93;offset=a-16'hc002;end
    if(a==16'hc003 && write_cycle) begin route=8'd94;offset=a-16'hc003;end
    if(a==16'hc004 && !write_cycle) begin route=8'd95;offset=a-16'hc004;end
    if(a==16'hc006 && !write_cycle) begin route=8'd96;offset=a-16'hc006;end
    if(a==16'hc007 && !write_cycle) begin route=8'd97;offset=a-16'hc007;end
    if(a==16'hc00e && !write_cycle) begin route=8'd98;offset=a-16'hc00e;end
    if(a>=16'he000 && a<=16'he7ff) begin route=8'd99;offset=a-16'he000;end
   end
   5'd9: begin // ninjakun_cpu1_map
    if(a>=16'h2000 && a<=16'h7fff && !write_cycle) begin route=8'd100;offset=a-16'h2000;end
    if(a>=16'h8000 && a<=16'h8001 && write_cycle) begin route=8'd101;offset=a-16'h8000;end
    if(a==16'h8001 && !write_cycle) begin route=8'd102;offset=a-16'h8001;end
    if(a>=16'h8002 && a<=16'h8003 && write_cycle) begin route=8'd103;offset=a-16'h8002;end
    if(a==16'h8003 && !write_cycle) begin route=8'd104;offset=a-16'h8003;end
    if(a==16'ha000 && !write_cycle) begin route=8'd105;offset=a-16'ha000;end
    if(a==16'ha001 && !write_cycle) begin route=8'd106;offset=a-16'ha001;end
    if(a==16'ha002 && !write_cycle) begin route=8'd107;offset=a-16'ha002;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd108;offset=a-16'hc000;end
    if(a>=16'hc800 && a<=16'hcfff) begin route=8'd109;offset=a-16'hc800;end
    if(a>=16'hd000 && a<=16'hd7ff) begin route=8'd110;offset=a-16'hd000;end
    if(a>=16'hd800 && a<=16'hd9ff) begin route=8'd111;offset=a-16'hd800;end
    if(a>=16'h0000 && a<=16'h1fff && !write_cycle) begin route=8'd112;offset=a-16'h0000;end
    if(a==16'ha002 && write_cycle) begin route=8'd113;offset=a-16'ha002;end
    if(a==16'ha003 && write_cycle) begin route=8'd114;offset=a-16'ha003;end
    if(a>=16'he000 && a<=16'he3ff) begin route=8'd115;offset=a-16'he000;end
    if(a>=16'he400 && a<=16'he7ff) begin route=8'd116;offset=a-16'he400;end
   end
   5'd10: begin // ninjakun_cpu2_map
    if(a>=16'h2000 && a<=16'h7fff && !write_cycle) begin route=8'd100;offset=a-16'h2000;end
    if(a>=16'h8000 && a<=16'h8001 && write_cycle) begin route=8'd101;offset=a-16'h8000;end
    if(a==16'h8001 && !write_cycle) begin route=8'd102;offset=a-16'h8001;end
    if(a>=16'h8002 && a<=16'h8003 && write_cycle) begin route=8'd103;offset=a-16'h8002;end
    if(a==16'h8003 && !write_cycle) begin route=8'd104;offset=a-16'h8003;end
    if(a==16'ha000 && !write_cycle) begin route=8'd105;offset=a-16'ha000;end
    if(a==16'ha001 && !write_cycle) begin route=8'd106;offset=a-16'ha001;end
    if(a==16'ha002 && !write_cycle) begin route=8'd107;offset=a-16'ha002;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd108;offset=a-16'hc000;end
    if(a>=16'hc800 && a<=16'hcfff) begin route=8'd109;offset=a-16'hc800;end
    if(a>=16'hd000 && a<=16'hd7ff) begin route=8'd110;offset=a-16'hd000;end
    if(a>=16'hd800 && a<=16'hd9ff) begin route=8'd111;offset=a-16'hd800;end
    if(a>=16'h0000 && a<=16'h1fff && !write_cycle) begin route=8'd117;offset=a-16'h0000;end
    if(a==16'ha002 && write_cycle) begin route=8'd118;offset=a-16'ha002;end
    if(a==16'ha003 && write_cycle) begin route=8'd119;offset=a-16'ha003;end
    if(a>=16'he000 && a<=16'he3ff) begin route=8'd120;offset=a-16'he000;end
    if(a>=16'he400 && a<=16'he7ff) begin route=8'd121;offset=a-16'he400;end
   end
   5'd11: begin // pkunwar_map
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd122;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'h87ff) begin route=8'd123;offset=a-16'h8000;end
    if(a>=16'h8800 && a<=16'h8fff) begin route=8'd124;offset=a-16'h8800;end
    if(a>=16'ha000 && a<=16'ha001 && write_cycle) begin route=8'd125;offset=a-16'ha000;end
    if(a==16'ha001 && !write_cycle) begin route=8'd126;offset=a-16'ha001;end
    if(a>=16'ha002 && a<=16'ha003 && write_cycle) begin route=8'd127;offset=a-16'ha002;end
    if(a==16'ha003 && !write_cycle) begin route=8'd128;offset=a-16'ha003;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd129;offset=a-16'hc000;end
    if(a>=16'he000 && a<=16'hffff && !write_cycle) begin route=8'd130;offset=a-16'he000;end
   end
   5'd12: begin // pkunwar_io
    a=address & 16'h00ff;
    if(a==16'h0000 && write_cycle) begin route=8'd131;offset=a-16'h0000;end
   end
   5'd13: begin // raiders5_cpu1_map
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd132;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'h87ff) begin route=8'd133;offset=a-16'h8000;end
    if(a>=16'h8800 && a<=16'h8fff) begin route=8'd134;offset=a-16'h8800;end
    if(a>=16'h9000 && a<=16'h97ff) begin route=8'd135;offset=a-16'h9000;end
    if(a==16'ha000 && write_cycle) begin route=8'd136;offset=a-16'ha000;end
    if(a==16'ha001 && write_cycle) begin route=8'd137;offset=a-16'ha001;end
    if(a==16'ha002 && write_cycle) begin route=8'd138;offset=a-16'ha002;end
    if(a>=16'hc000 && a<=16'hc001 && write_cycle) begin route=8'd139;offset=a-16'hc000;end
    if(a==16'hc001 && !write_cycle) begin route=8'd140;offset=a-16'hc001;end
    if(a>=16'hc002 && a<=16'hc003 && write_cycle) begin route=8'd141;offset=a-16'hc002;end
    if(a==16'hc003 && !write_cycle) begin route=8'd142;offset=a-16'hc003;end
    if(a>=16'hd000 && a<=16'hd1ff) begin route=8'd143;offset=a-16'hd000;end
    if(a>=16'he000 && a<=16'he7ff) begin route=8'd144;offset=a-16'he000;end
   end
   5'd14: begin // raiders5_cpu2_map
    if(a>=16'h0000 && a<=16'h3fff && !write_cycle) begin route=8'd145;offset=a-16'h0000;end
    if(a>=16'h8000 && a<=16'h8001 && write_cycle) begin route=8'd146;offset=a-16'h8000;end
    if(a==16'h8001 && !write_cycle) begin route=8'd147;offset=a-16'h8001;end
    if(a>=16'h8002 && a<=16'h8003 && write_cycle) begin route=8'd148;offset=a-16'h8002;end
    if(a==16'h8003 && !write_cycle) begin route=8'd149;offset=a-16'h8003;end
    if(a==16'h9000 && !write_cycle) begin route=8'd150;offset=a-16'h9000;end
    if(a>=16'ha000 && a<=16'ha7ff) begin route=8'd151;offset=a-16'ha000;end
    if(a==16'hc000 && !write_cycle) begin route=8'd152;offset=a-16'hc000;end
    if(a==16'hc800 && !write_cycle) begin route=8'd153;offset=a-16'hc800;end
    if(a==16'hd000 && !write_cycle) begin route=8'd154;offset=a-16'hd000;end
    if(a==16'he000 && write_cycle) begin route=8'd155;offset=a-16'he000;end
    if(a==16'he001 && write_cycle) begin route=8'd156;offset=a-16'he001;end
    if(a==16'he002 && write_cycle) begin route=8'd157;offset=a-16'he002;end
   end
   5'd15: begin // raiders5_io
    if(a==16'h0000 && !write_cycle) begin route=8'd158;offset=a-16'h0000;end
   end
   5'd16: begin // main_map
    if(a>=16'h8000 && a<=16'h8001) begin route=8'd159;offset=a-16'h8000;end
    if(a>=16'h8002 && a<=16'h8003) begin route=8'd160;offset=a-16'h8002;end
    if(a==16'ha000 && !write_cycle) begin route=8'd161;offset=a-16'ha000;end
    if(a==16'ha001 && !write_cycle) begin route=8'd162;offset=a-16'ha001;end
    if(a==16'ha002 && !write_cycle) begin route=8'd163;offset=a-16'ha002;end
    if(a==16'ha003 && write_cycle) begin route=8'd164;offset=a-16'ha003;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd165;offset=a-16'hc000;end
    if(a>=16'hc800 && a<=16'hcfff) begin route=8'd166;offset=a-16'hc800;end
    if(a>=16'hd000 && a<=16'hd7ff) begin route=8'd167;offset=a-16'hd000;end
    if(a>=16'hd800 && a<=16'hdaff) begin route=8'd168;offset=a-16'hd800;end
    if(a>=16'h0000 && a<=16'h7fff && !write_cycle) begin route=8'd169;offset=a-16'h0000;end
    if(a==16'ha002 && write_cycle) begin route=8'd170;offset=a-16'ha002;end
    if(a>=16'he000 && a<=16'hefff) begin route=8'd171;offset=a-16'he000;end
    if(a>=16'hf000 && a<=16'hffff) begin route=8'd172;offset=a-16'hf000;end
   end
   5'd17: begin // sub_map
    if(a>=16'h8000 && a<=16'h8001) begin route=8'd159;offset=a-16'h8000;end
    if(a>=16'h8002 && a<=16'h8003) begin route=8'd160;offset=a-16'h8002;end
    if(a==16'ha000 && !write_cycle) begin route=8'd161;offset=a-16'ha000;end
    if(a==16'ha001 && !write_cycle) begin route=8'd162;offset=a-16'ha001;end
    if(a==16'ha002 && !write_cycle) begin route=8'd163;offset=a-16'ha002;end
    if(a==16'ha003 && write_cycle) begin route=8'd164;offset=a-16'ha003;end
    if(a>=16'hc000 && a<=16'hc7ff) begin route=8'd165;offset=a-16'hc000;end
    if(a>=16'hc800 && a<=16'hcfff) begin route=8'd166;offset=a-16'hc800;end
    if(a>=16'hd000 && a<=16'hd7ff) begin route=8'd167;offset=a-16'hd000;end
    if(a>=16'hd800 && a<=16'hdaff) begin route=8'd168;offset=a-16'hd800;end
    if(a>=16'h0000 && a<=16'h3fff && !write_cycle) begin route=8'd173;offset=a-16'h0000;end
    if(a>=16'h4000 && a<=16'h7fff && !write_cycle) begin route=8'd174;offset=a-16'h4000;end
    if(a==16'h8006 && write_cycle) begin route=8'd175;offset=a-16'h8006;end
    if(a==16'ha002 && write_cycle) begin route=8'd176;offset=a-16'ha002;end
    if(a>=16'he000 && a<=16'hefff) begin route=8'd177;offset=a-16'he000;end
    if(a>=16'hf000 && a<=16'hffff) begin route=8'd178;offset=a-16'hf000;end
   end
   default: begin end
  endcase
 end
endmodule
