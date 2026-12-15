// Bonk/GTMR Kaneko HIT type 0. Behavioral equivalence to MAME 0.289 kaneko_hit_type0_*.
`timescale 1ns/1ps
`default_nettype none
module kaneko_hit_type0(
 input wire clk,input wire rst,input wire [3:0] addr,input wire [15:0] din,
 input wire we,input wire uds,input wire lds,input wire [15:0] rnd,
 output logic [15:0] dout, output logic watchdog_read
);
logic [15:0] x1p,x1s,y1p,y1s,x2p,x2s,y2p,y2s,mult_a,mult_b;
logic signed [16:0] x12,y12,x21,y21;
logic [31:0] product;
function automatic [15:0] masked16(input [15:0] newv,input bit u,input bit l);
 begin masked16=16'h0000;if(u)masked16[15:8]=newv[15:8];if(l)masked16[7:0]=newv[7:0];end
endfunction
always_comb begin
 x12=$signed({1'b0,x1p})-$signed({1'b0,x2p}+{1'b0,x2s});
 y12=$signed({1'b0,y1p})-$signed({1'b0,y2p}+{1'b0,y2s});
 x21=$signed({1'b0,x1p}+{1'b0,x1s})-$signed({1'b0,x2p});
 y21=$signed({1'b0,y1p}+{1'b0,y1s})-$signed({1'b0,y2p});
 product=mult_a*mult_b;
 watchdog_read=1'b0; dout=16'h0000;
 case(addr)
  4'h0: begin dout=16'h0000; watchdog_read=1'b1; end
  4'h1: dout=16'h0000;
  4'h2: begin
   if(x1p>x2p)dout|=16'h0200; else if(x1p==x2p)dout|=16'h0400; else dout|=16'h0800;
   if(y1p>y2p)dout|=16'h2000; else if(y1p==y2p)dout|=16'h4000; else dout|=16'h8000;
   if(x12<0 && y12<0 && x21>=0 && y21>=0)dout|=16'h0001;
  end
  4'h8: dout=product[31:16];
  4'h9: dout=product[15:0];
  4'ha: dout=rnd;
  default:dout=16'h0000;
 endcase
end
always_ff @(posedge clk) begin
 if(rst) begin x1p<=0;x1s<=0;y1p<=0;y1s<=0;x2p<=0;x2s<=0;y2p<=0;y2s<=0;mult_a<=0;mult_b<=0; end
 else if(we) case(addr)
  4'h0:x1p<=masked16(din,uds,lds); 4'h1:x1s<=masked16(din,uds,lds);
  4'h2:y1p<=masked16(din,uds,lds); 4'h3:y1s<=masked16(din,uds,lds);
  4'h4:x2p<=masked16(din,uds,lds); 4'h5:x2s<=masked16(din,uds,lds);
  4'h6:y2p<=masked16(din,uds,lds); 4'h7:y2s<=masked16(din,uds,lds);
  4'h8:mult_a<=masked16(din,uds,lds);4'h9:mult_b<=masked16(din,uds,lds); default:;
 endcase
end
endmodule
`default_nettype wire
