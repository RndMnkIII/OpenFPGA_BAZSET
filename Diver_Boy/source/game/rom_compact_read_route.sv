// Logical read address to candidate compact backing store; sample fixed window aliases.
module rom_compact_read_route(input wire [2:0] region,input wire [20:0] logical_addr,
 output reg [21:0] compact_addr,output reg valid);
 always @* begin
  compact_addr=0;valid=0;
  case(region)
   0:if(logical_addr<21'h040000)begin valid=1;compact_addr={1'b0,logical_addr};end
   1:if(logical_addr<21'h008000)begin valid=1;compact_addr=22'h040000+{1'b0,logical_addr};end
   2:if(logical_addr<21'h100000)begin valid=1;compact_addr=22'h048000+{1'b0,logical_addr};end
   3:if(logical_addr<21'h080000)begin valid=1;compact_addr=22'h148000+{1'b0,logical_addr};end
   4:if(logical_addr<21'h100000)begin valid=1;
    if(logical_addr[17])compact_addr=22'h248000+{5'b0,logical_addr[16:0]};
    else compact_addr=22'h1c8000+{3'b0,logical_addr[19:18],logical_addr[16:0]};
   end
   default:;
  endcase
 end
endmodule
