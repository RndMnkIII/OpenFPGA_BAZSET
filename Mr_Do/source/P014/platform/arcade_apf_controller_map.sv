// Pocket controller bitmap -> generic MiSTer arcade logical bitmap.
module arcade_apf_controller_map(input wire [31:0] pad1,pad2,output reg [15:0] joy1,joy2);
 function automatic [15:0] map_pad(input [31:0] pad,input player2);
  reg [15:0] j;
  begin
   j=0;
   if(pad[31:28]>=1&&pad[31:28]<=3)begin
    j[3:0]={pad[0],pad[1],pad[2],pad[3]};
    j[4]=pad[4];j[5]=pad[15]&&!player2;j[6]=pad[15]&&player2;
    j[7]=pad[14];j[8]=pad[8];
   end
   map_pad=j;
  end
 endfunction
 always @* begin joy1=map_pad(pad1,0);joy2=map_pad(pad2,1);end
endmodule

