// Preserve one admitted runtime chunk through fatal game hold.
// Not a game producer-quiescence or warm reset implementation.
module p006_runtime_guard(
 input logic clk,rst,allow,
 input logic source_req,source_wr,
 input logic [1:0] source_bank,
 input logic [25:0] source_addr,
 input logic [127:0] source_din,
 output logic source_done,
 output logic [127:0] source_dout,
 output logic req,wr,
 output logic [1:0] bank,
 output logic [25:0] addr,
 output logic [127:0] din,
 input logic done,
 input logic [127:0] dout,
 output logic fault
);
 typedef enum logic [1:0] {IDLE,ACTIVE,DROP} state_t;
 state_t state;
 assign req=(state==ACTIVE);
 always_ff @(posedge clk) begin
   if(rst)begin state<=IDLE;wr<=0;bank<=0;addr<=0;din<=0;source_done<=0;source_dout<=0;fault<=0;end
   else begin
     source_done<=0;
     if(done&&state!=ACTIVE)fault<=1;
     case(state)
       IDLE:if(allow&&source_req&&!fault)begin
         wr<=source_wr;bank<=source_bank;addr<=source_addr;din<=source_din;state<=ACTIVE;
       end
       ACTIVE:begin
         if(allow&&(!source_req||{source_wr,source_bank,source_addr,source_din}!={wr,bank,addr,din}))fault<=1;
         if(done)begin
           // A faulted/held game has no valid architectural completion to observe.
           if(allow&&!fault&&source_req&&{source_wr,source_bank,source_addr,source_din}=={wr,bank,addr,din})
             begin source_done<=1;source_dout<=dout;end
           state<=DROP;
         end
       end
       DROP:if(!source_req||!allow)state<=IDLE;
       default:fault<=1;
     endcase
   end
 end
endmodule
