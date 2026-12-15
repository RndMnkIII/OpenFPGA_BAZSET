// Generic configurable non-fall-through elastic ready/valid FIFO.
// Same handshake, reset and flush contract as B25. Flush cancels only
// items still queued at its sampled edge, not previously emitted work.
module B54_elastic_fifo #(
 parameter integer WIDTH=8,
 parameter integer DEPTH=2
)(
 input logic clk,rst,flush,
 input logic in_valid,
 output logic in_ready,
 input logic [WIDTH-1:0] in_data,
 output logic out_valid,
 input logic out_ready,
 output logic [WIDTH-1:0] out_data
);
 localparam integer PTR_W=$clog2(DEPTH);
 localparam integer COUNT_W=PTR_W+1;
 logic [WIDTH-1:0] payload[0:DEPTH-1];
 logic [PTR_W-1:0] rd_ptr,wr_ptr;
 logic [COUNT_W-1:0] count;
 wire push=in_valid&&in_ready;
 wire pop=out_valid&&out_ready;
 assign out_valid=!rst&&!flush&&(count!=0);
 assign out_data=payload[rd_ptr];
 assign in_ready=!rst&&!flush&&((count!=COUNT_W'(DEPTH))||out_ready);
 always_ff @(posedge clk)begin
  if(rst)begin
   rd_ptr<=0;wr_ptr<=0;count<=0;
   for(integer i=0;i<DEPTH;i=i+1)payload[i]<='0;
  end else if(flush)begin rd_ptr<=0;wr_ptr<=0;count<=0;end
  else begin
   if(push)begin payload[wr_ptr]<=in_data;wr_ptr<=wr_ptr+1'b1;end
   if(pop)rd_ptr<=rd_ptr+1'b1;
   case({push,pop})
    2'b10:count<=count+1'b1;
    2'b01:count<=count-1'b1;
    default:;
   endcase
  end
 end
 initial if(WIDTH<1||(DEPTH!=2&&DEPTH!=4))
  $fatal(1,"FIFO geometry requires positive WIDTH, DEPTH 2 or 4");
endmodule
