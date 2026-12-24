// Write zero to the mutable external RAM interval before CPU reset release.
// All writes use complete words; one request outstanding; no inferred RAM.
module boot_ram_clear #(
 parameter [20:0] FIRST=21'h134000,
 parameter [20:0] LAST=21'h13e7ff
)(
 input wire clk,reset,start,
 output wire valid,output wire [20:0] addr,
 input wire ready,reply,
 output wire done
);
 localparam IDLE=2'd0,ISSUE=2'd1,WAIT_REPLY=2'd2,COMPLETE=2'd3;
 reg [1:0] state;
 // Only bits differing between endpoints need storage in nonwrapping ranges.
 // Retain all 21 bits for the generic wraparound interval.
 function integer address_width(input [20:0] first,last);
  integer i;
  begin
   address_width=1;
   if(last<first)address_width=21;
   else for(i=0;i<21;i=i+1)if(first[i]!=last[i])address_width=i+1;
  end
 endfunction
 localparam integer A_W=address_width(FIRST,LAST);
 reg [A_W-1:0] low_addr;
 generate if(A_W==21)begin : full_addr
  assign addr=low_addr;
 end else begin : fixed_upper
  assign addr={FIRST[20:A_W],low_addr};
 end endgenerate
 assign done=state==COMPLETE;
 assign valid=state==ISSUE;
 task advance;
 begin
  if(addr==LAST)begin state<=COMPLETE;end
  else begin low_addr<=low_addr+1'b1;state<=ISSUE;end
 end
 endtask
 always @(posedge clk)begin
  if(reset)begin state<=IDLE;low_addr<=FIRST[A_W-1:0];end
  else case(state)
   IDLE:if(start)begin state<=ISSUE;low_addr<=FIRST[A_W-1:0];end
   ISSUE:if(ready)begin if(reply)advance();else state<=WAIT_REPLY;end
   WAIT_REPLY:if(reply)advance();
   COMPLETE:begin end
   default:state<=IDLE;
  endcase
 end
endmodule
