// Preserve one admitted runtime chunk through fatal game hold.
// Not a game producer-quiescence or warm reset implementation.
module p006_runtime_guard #(parameter bit ENABLE_STREAM=0)(
 input logic clk,rst,allow,
 input logic source_req,source_wr,source_stream,
 input logic [1:0] source_bank,
 input logic [25:0] source_addr,
 input logic [127:0] source_din,
 output logic source_done,
 output logic [127:0] source_dout,
 output logic req,wr,stream,
 output logic [1:0] bank,
 output logic [25:0] addr,
 output logic [127:0] din,
 input logic done,
 input logic [127:0] dout,
 output logic fault
);
 typedef enum logic [1:0] {IDLE,ACTIVE,DROP} state_t;
 state_t state;
 wire source_stream_eff=ENABLE_STREAM&&source_stream;
 assign req=(state==ACTIVE);
 always_ff @(posedge clk) begin
   if(rst)begin state<=IDLE;wr<=0;stream<=0;bank<=0;addr<=0;din<=0;source_done<=0;source_dout<=0;fault<=0;end
   else begin
     // Payload can be sampled speculatively while IDLE. Admission,
     // ownership, fault checks and request visibility remain unchanged.
     // Once ACTIVE the payload is held exactly through completion.
     // P755: source_req only qualifies admission, not inactive payload.
     if(state==IDLE)din<=source_din;
     source_done<=0;
     if(done&&state!=ACTIVE)fault<=1;
     case(state)
       IDLE:if(allow&&source_req&&!fault)begin
         wr<=source_wr;stream<=source_stream_eff;bank<=source_bank;addr<=source_addr;state<=ACTIVE;
       end
       ACTIVE:begin
         if(allow&&(!source_req||{source_stream_eff,source_wr,source_bank,source_addr,source_din}!={stream,wr,bank,addr,din}))fault<=1;
         if(done)begin
           // A faulted/held game has no valid architectural completion to observe.
           // Physical return payload is unobservable without source_done.
           // Retain exact admission/fault/retirement gating on source_done.
           source_dout<=dout;
           if(allow&&!fault&&source_req&&{source_stream_eff,source_wr,source_bank,source_addr,source_din}=={stream,wr,bank,addr,din})
             source_done<=1;
           state<=DROP;
         end
       end
       DROP:if(!source_req||!allow)state<=IDLE;
       default:fault<=1;
     endcase
   end
 end
endmodule
