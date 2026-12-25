// P006 cold-only ownership/release sequencer. Never resets physical controllers.
// All inputs are sys-clock qualified. destination_idle is already synchronized.
module p006_setup_supervisor(
 input logic clk,rst,healthy,initialized,verify_req,
 input logic source_idle,destination_idle,asset_req,
 input logic verifier_valid,verifier_ok,verifier_busy,verifier_rd,verifier_fault,
 input logic game_reset,
 output logic load_mode,select_verify,verify_enable,
 output logic verify_valid,verify_ok,runtime_release,terminal
);
 typedef enum logic [2:0] {LOAD,VREAD,VDRAIN,REPORT,ARMED,RUN,FAILED} state_t;
 state_t state;
 wire drained=source_idle&&destination_idle&&!asset_req&&!verifier_rd&&!verifier_busy;
 assign verify_enable=state==VREAD&&healthy&&!terminal&&verify_req;
 assign runtime_release=(state==ARMED||state==RUN)&&healthy&&!terminal;
 always_ff @(posedge clk) begin
   if(rst)begin state<=LOAD;load_mode<=1;select_verify<=0;verify_valid<=0;verify_ok<=0;terminal<=0;end
   else begin
     verify_valid<=0;
     if(!healthy||terminal)begin state<=FAILED;terminal<=1;end
     else case(state)
       LOAD:if(verifier_fault)begin terminal<=1;state<=FAILED;end else if(initialized&&verify_req&&drained)begin state<=VREAD;load_mode<=0;select_verify<=1;end
       VREAD:if(!verify_req)begin state<=FAILED;terminal<=1;end
             else if(verifier_valid)begin verify_ok<=verifier_ok&&!verifier_fault;state<=VDRAIN;end
             else if(verifier_fault&&!verifier_busy)begin terminal<=1;state<=FAILED;end
       VDRAIN:if(!verify_req)begin state<=FAILED;terminal<=1;end
              else if(drained)state<=REPORT;
       REPORT:if(!verify_req)begin terminal<=1;state<=FAILED;end else begin
         // Return terminal mismatch to the loader, but never release game on it.
         verify_valid<=1;
         if(verify_ok)begin select_verify<=0;state<=ARMED;end
         else begin terminal<=1;state<=FAILED;end
       end
       ARMED:if(!game_reset)state<=RUN;
       RUN:if(game_reset)begin terminal<=1;state<=FAILED;end
       FAILED:terminal<=1;
       default:begin state<=FAILED;terminal<=1;end
     endcase
   end
 end
endmodule


