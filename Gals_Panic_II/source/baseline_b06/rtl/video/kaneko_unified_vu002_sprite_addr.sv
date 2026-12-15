// U94 isolated source-only candidate; byte-for-byte compared with original RTL.
`timescale 1ns/1ps
module kaneko_unified_vu002_sprite_addr(
 input wire [16:0] code, input wire [17:0] sprite_elements,
 input wire [3:0] fine_x,fine_y,input wire flip_x,flip_y,
 output wire [23:0] rom_addr,output wire nibble_hi,output wire invalid_elements
);
wire [17:0] e=sprite_elements;
wire [17:0] c={1'b0,code};
wire [17:0] e4=e<<2,e2=e<<1;
wire [17:0] t4=c>=e4 ? c-e4 : c;
wire [17:0] t2=t4>=e2 ? t4-e2 : t4;
wire [17:0] t1=t2>=e ? t2-e : t2;
wire non_pow2=(e==18'd18432 || e==18'd20480);
wire known=(e==18'd131072 || e==18'd65536 || e==18'd16384 || non_pow2);
wire [16:0] fast_value =
 e==18'd131072 ? code :
 e==18'd65536 ? {1'b0,code[15:0]} :
 e==18'd16384 ? {3'b000,code[13:0]} :
 t1[16:0];
// All five MAME game modes are enumerated by original kaneko_gamecfg.
 // Any unsupported/missing sprite region must fail closed (transparent sprite).
 wire [21:0] rvalue={5'd0,fast_value};
 wire [3:0] px=flip_x?~fine_x:fine_x;
wire [3:0] py=flip_y?~fine_y:fine_y;
wire [6:0] in_tile={py[3],px[3],py[2:0],px[2:1]};
assign invalid_elements=(!known)||(rvalue>={4'd0,e});
assign rom_addr=invalid_elements?24'd0:{rvalue[16:0],in_tile};
assign nibble_hi=~px[0];
endmodule
