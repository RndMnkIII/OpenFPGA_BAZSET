// SPDX-License-Identifier: GPL-3.0-or-later
// Word address decode; byte enables and device completion handled downstream.
// profile 0 Dragon Gun, 1 US conversion, 2 revised PCB.
module deco32_main_decode(
 input wire [31:0] addr,
 input wire [1:0] profile,
 input wire wr,
 output wire [5:0] dev,
 output wire [23:0] offset
);
 localparam NONE=0, ROM=1, RAM=2, PROT=3, IRQ=4, PAL=5, PAL_DMA=6,
 PAL_STATUS=7, TILE0=8,TILE1=9,VRAM0=10,VRAM1=11,VRAM2=12,VRAM3=13,
 ROW0=14,ROW1=15,ROW2=16,ROW3=17,CLIP=18,FMT0=19,FMT1=20,
 STILE0=21,STILE1=22,SPR=23,INDEX=24,SPR_DMA=25,EEPROM=26,IN2=27,
 SPR_CTRL=28,CAB=29,MIX=30,I750=31,DVI_CTRL=32,OKI3=33,VOL=34,
 SPEAKER=35,GUN=36,DVI_RAM=37,DVI_ROM=38,GUN_ACK=39;
 wire [31:0] a={addr[31:2],2'b0};
 wire old_board=profile<2;

 wire g0=(profile<3) && ((a[31:20]==12'h0) && (!wr));
 wire g1=(profile<3) && ((a[31:20]==12'h3) && (!wr));
 wire g2=(profile<3) && ((a[31:17]==15'h8) && (1'b1));
 wire g3=(profile<3) && ((a[31:15]==17'h24) && (1'b1));
 wire g4=(profile<3) && ((a[31:4]==28'h12800) && (1'b1));
 wire g5=(profile<3) && ((a[31:13]==19'h98) && (1'b1));
 wire g6=(profile<3) && ((a[31:5]==27'hc000) && (1'b1));
 wire g7=(profile<3) && ((a[31:13]==19'hc8) && (1'b1));
 wire g8=(profile<3) && ((a[31:13]==19'hca) && (1'b1));
 wire g9=(profile<3) && ((a[31:14]==18'h68) && (1'b1));
 wire g10=(profile<3) && ((a[31:13]==19'hd2) && (1'b1));
 wire g11=(profile<3) && ((a[31:5]==27'he000) && (1'b1));
 wire g12=(profile<3) && ((a[31:13]==19'he8) && (1'b1));
 wire g13=(profile<3) && ((a[31:13]==19'hea) && (1'b1));
 wire g14=(profile<3) && ((a[31:14]==18'h78) && (1'b1));
 wire g15=(profile<3) && ((a[31:13]==19'hf2) && (1'b1));
 wire g16=(profile<3) && ((a[31:11]==21'h409) && (1'b1));
 wire g17=(profile<3) && ((a[31:12]==20'h208) && (1'b1));
 wire g18=(profile<3) && ((a[31:12]==20'h20c) && (1'b1));
 wire g19=(profile<3) && ((a[31:15]==17'h42) && (1'b1));
 wire g20=(profile<3) && ((a[31:15]==17'h43) && (1'b1));
 wire g21=(profile<3) && ((a[31:13]==19'h110) && (1'b1));
 wire g22=(profile<3) && ((a[31:10]==22'h8a0) && (1'b1));
 wire g23=(profile<3) && ((a[31:2]==30'h4e000) && (!wr));
 wire g24=(profile<3) && ((a[31:2]==30'h4e002) && (wr));
 wire g25=(profile<3) && ((a[31:2]==30'h54000) && (old_board && wr));
 wire g26=(profile<3) && ((a[31:2]==30'h58000) && (old_board && wr));
 wire g27=(profile<3) && ((a[31:2]==30'h5e000) && (old_board));
 wire g28=(profile<3) && ((a[31:2]==30'h8c000) && (wr));
 wire g29=(profile<3) && ((a[31:2]==30'h100000) && (old_board));
 wire g30=(profile<3) && ((a[31:2]==30'h104000) && (wr));
 wire g31=(profile<3) && ((a[31:2]==30'h106000) && (old_board && wr));
 wire g32=(profile<3) && ((a[31:2]==30'h108000) && (1'b1));
 wire g33=(profile<3) && ((a[31:2]==30'h10e000) && (old_board && !wr));
 wire g34=(profile<3) && ((a[31:2]==30'h110000) && (!wr));
 wire g35=(profile<3) && ((a[31:2]==30'h140000) && (wr));
 wire g36=(profile<3) && ((a[31:3]==29'h2e000) && (profile!=0 && !wr));
 wire g37=(profile<3) && ((a[31:10]==22'h5c0) && (old_board && !(profile!=0 && !wr && a[9:3]==0)));
 wire g38=(profile<3) && ((a[31:3]==29'h2f001) && (!old_board && wr));
 wire g39=(profile<3) && ((a[31:5]==27'h21800) && (old_board && wr));
 wire g40=(profile<3) && ((a[31:20]==12'h10) && (old_board));
 wire g41=(profile<3) && (a[31:24]==8'h01 && (|a[23:22]) && old_board && !wr);
 assign dev=({6{g0}} & 6'd1) | ({6{g1}} & 6'd1) | ({6{g2}} & 6'd2) | ({6{g3}} & 6'd3) | ({6{g4}} & 6'd4) | ({6{g5}} & 6'd5) | ({6{g6}} & 6'd8) | ({6{g7}} & 6'd10) | ({6{g8}} & 6'd11) | ({6{g9}} & 6'd14) | ({6{g10}} & 6'd15) | ({6{g11}} & 6'd9) | ({6{g12}} & 6'd12) | ({6{g13}} & 6'd13) | ({6{g14}} & 6'd16) | ({6{g15}} & 6'd17) | ({6{g16}} & 6'd18) | ({6{g17}} & 6'd19) | ({6{g18}} & 6'd20) | ({6{g19}} & 6'd21) | ({6{g20}} & 6'd22) | ({6{g21}} & 6'd23) | ({6{g22}} & 6'd24) | ({6{g23}} & 6'd7) | ({6{g24}} & 6'd6) | ({6{g25}} & 6'd29) | ({6{g26}} & 6'd30) | ({6{g27}} & 6'd32) | ({6{g28}} & 6'd25) | ({6{g29}} & 6'd33) | ({6{g30}} & 6'd34) | ({6{g31}} & 6'd35) | ({6{g32}} & 6'd26) | ({6{g33}} & 6'd36) | ({6{g34}} & 6'd27) | ({6{g35}} & 6'd28) | ({6{g36}} & 6'd36) | ({6{g37}} & 6'd31) | ({6{g38}} & 6'd39) | ({6{g39}} & 6'd36) | ({6{g40}} & 6'd37) | ({6{g41}} & 6'd38);
 assign offset=({24{g0}} & {4'b0,a[19:0]}) | ({24{g1}} & {4'd1,a[19:0]}) | ({24{g2}} & {7'b0,a[16:0]}) | ({24{g3}} & {9'b0,a[14:0]}) | ({24{g4}} & {20'b0,a[3:0]}) | ({24{g5}} & {11'b0,a[12:0]}) | ({24{g6}} & {19'b0,a[4:0]}) | ({24{g7}} & {11'b0,a[12:0]}) | ({24{g8}} & {11'b0,a[12:0]}) | ({24{g9}} & {10'b0,a[13:0]}) | ({24{g10}} & {11'b0,a[12:0]}) | ({24{g11}} & {19'b0,a[4:0]}) | ({24{g12}} & {11'b0,a[12:0]}) | ({24{g13}} & {11'b0,a[12:0]}) | ({24{g14}} & {10'b0,a[13:0]}) | ({24{g15}} & {11'b0,a[12:0]}) | ({24{g16}} & {13'b0,a[10:0]}) | ({24{g17}} & {12'b0,a[11:0]}) | ({24{g18}} & {12'b0,a[11:0]}) | ({24{g19}} & {9'b0,a[14:0]}) | ({24{g20}} & {9'b0,a[14:0]}) | ({24{g21}} & {11'b0,a[12:0]}) | ({24{g22}} & {14'b0,a[9:0]}) | ({24{g36}} & {21'b0,a[2:0]}) | ({24{g37}} & {14'b0,a[9:0]}) | ({24{g38}} & {21'b0,a[2:0]}) | ({24{g39}} & {19'b0,a[4:0]}) | ({24{g40}} & {4'b0,a[19:0]}) | ({24{g41}} & {(a[23:22]-2'd1),a[21:0]});
endmodule
