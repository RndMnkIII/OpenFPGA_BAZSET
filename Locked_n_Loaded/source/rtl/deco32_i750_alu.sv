// i82750PB ALU and operand latches, source-model reference i750.cpp.
// Combinational next state; retire only after all memory handshakes.
module deco32_i750_alu(
 input wire [4:0] op,
 input wire [1:0] sel,
 input wire [15:0] av,bv,a_old,b_old,alu_old,
 input wire [4:1] cc_old,
 output wire [15:0] a_next,b_next,
 output reg [15:0] alu_next,
 output reg [4:1] cc_next,
 output wire micro_irq,prof_toggle
);
 assign a_next=sel[1]?av:a_old;
 assign b_next=sel[0]?bv:b_old;
 assign micro_irq=op==25;assign prof_toggle=op==26;
 wire [15:0] a=a_next,b=b_next;
 reg [16:0] value;
 reg logical_op,update_flags,zero,ov,carry;
 // Share one full-width add/subtract path across all scalar arithmetic opcodes.
 reg [15:0] add_a,add_b;
 reg add_c;
 always @* begin
   add_a=16'd0;add_b=16'd0;add_c=1'b0;
   case(op)
     9,16,29:begin add_a=a;add_b=b;add_c=op==9 || (op==29 && cc_old[1]);end
     13,14,17:begin add_a=a;add_b=~b;add_c=op==17 || (op==13 && cc_old[1]);end
     15,18:begin add_a=b;add_b=~a;add_c=op==18 || cc_old[1];end
     19:begin add_a=~a;add_c=1;end
     20:begin add_a=~b;add_c=1;end
     21:begin add_a=a;add_c=1;end
     22:begin add_a=b;add_c=1;end
     23:begin add_a=a;add_b=16'hffff;end
     24:begin add_a=b;add_b=16'hffff;end
     default:begin end
   endcase
 end
 wire [16:0] scalar_sum={1'b0,add_a}+{1'b0,add_b}+add_c;
 // Packed pixels: a+b-128 and a-b+128 share an unsigned 9-bit sum.
 // Offset the sum by 128 using bit 7 inversion; clamp via top two bits.
 wire packed_sub=op==31;
 function automatic [7:0] packed_sat(input [7:0] x,y,input sub);
 reg [8:0] t;
 begin
  t={1'b0,x}+{1'b0,(y^{8{sub}})}+sub;
  case(t[8:7])
   2'b00:packed_sat=8'd0;
   2'b11:packed_sat=8'd255;
   default:packed_sat=t[7:0]^8'h80;
  endcase
 end endfunction
 wire [15:0] packed_value={packed_sat(a[15:8],b[15:8],packed_sub),packed_sat(a[7:0],b[7:0],packed_sub)};
 always @*begin
  value=0;logical_op=0;update_flags=1;zero=0;ov=0;carry=0;
  alu_next=alu_old;cc_next=cc_old;
  case(op)
   0,25,26:update_flags=0;
   1:begin alu_next=0;update_flags=0;end
   2:begin value={1'b0,a};logical_op=1;end
   3:begin value={1'b0,b};logical_op=1;end
   4:begin value={1'b0,~a};logical_op=1;end
   5:begin value={1'b0,~b};logical_op=1;end
   6:begin value={1'b0,a&b};logical_op=1;end
   7:begin value={1'b0,~a&b};logical_op=1;end
   8:begin value={1'b0,a&~b};logical_op=1;end
   10:begin value={1'b0,a|b};logical_op=1;end
   11:begin value={1'b0,~(a|b)};logical_op=1;end
   12:begin value={1'b0,a^b};logical_op=1;end
   27:begin alu_next=a;update_flags=0;end
   28:begin alu_next=b;update_flags=0;end
   9,13,14,15,16,17,18,19,20,21,22,23,24,29:value=scalar_sum;
   30,31:begin value={1'b0,packed_value};logical_op=1;end
  endcase
  if(update_flags)begin
   alu_next=value[15:0];zero=alu_next==0;carry=logical_op?zero:value[16];
   if(logical_op)ov=zero;
   else case(op)
    13,14,17:ov=(a[15]^b[15])&(a[15]^alu_next[15]);
    15,18:ov=(a[15]^b[15])&(b[15]^alu_next[15]);
    19:ov=a==16'h8000;
    20:ov=b==16'h8000;
    21:ov=a==16'h7fff;
    22:ov=b==16'h7fff;
    23:ov=a==16'h8000;
    24:ov=b==16'h8000;
    default:ov=~(a[15]^b[15])&(a[15]^alu_next[15]);
   endcase
   cc_next={zero,alu_next[15],ov,carry};
  end
 end
endmodule
