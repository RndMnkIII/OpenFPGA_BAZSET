// Pocket APF digital pad to existing active-high platform control port.
// APF controller type is checked; mouse/keyboard/disconnected cannot coin/start.
module baz_pocket_arcade_pad(
 input logic [31:0] key1,key2,
 output logic [7:0] p1,p2,
 output logic [1:0] coin
);
 function automatic [8:0] mapped(input logic [31:0] k,input logic handheld);
  logic ok;
  begin
   ok=(k[31:28]==2)||(k[31:28]==3)||(handheld&&k[31:28]==1);
   mapped=ok?{k[14],k[15],k[6],k[4],k[5],k[1],k[0],k[2],k[3]}:9'd0;
  end
 endfunction
 always_comb begin
  {coin[0],p1}=mapped(key1,1'b1);
  {coin[1],p2}=mapped(key2,1'b0);
 end
endmodule

