// Preserve a side read and its stable data until native stream consumes it.
module p100_side_guard(input logic clk,rst,allow,source_req,input logic[23:0] source_addr,
 output logic source_done,output wire req,output wire[23:0] addr,input logic done,output wire idle,output logic fault);
 typedef enum logic[1:0]{IDLE,WAIT_DATA,HOLD_DATA,DROP} st_t;
 st_t st;logic[19:0] addr_l;
 assign idle=st==IDLE;
 assign req=st==WAIT_DATA||st==HOLD_DATA;
 assign addr={addr_l,4'b0};
 always_ff @(posedge clk)begin
  if(rst)begin st<=IDLE;addr_l<=0;source_done<=0;fault<=0;end
  else begin
   source_done<=0;
   if(done&&st!=WAIT_DATA)fault<=1;
   case(st)
    IDLE:if(allow&&source_req&&!fault)begin
     if(source_addr[3:0]!=0)fault<=1;
     else begin addr_l<=source_addr[23:4];st<=WAIT_DATA;end
    end
    WAIT_DATA:begin
     if(allow&&(!source_req||source_addr!=addr))fault<=1;
     if(done)begin
      if(allow&&source_req&&source_addr==addr&&!fault)begin source_done<=1;st<=HOLD_DATA;end
      else st<=DROP;
     end
    end
    HOLD_DATA:if(!source_req)st<=IDLE;else if(!allow)st<=DROP;
    DROP:if(!source_req||!allow)st<=IDLE;
   endcase
  end
 end
endmodule
