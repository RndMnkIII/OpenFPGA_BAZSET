// Isolated P013 candidate: dedicated Pocket async SRAM, 96MHz fixed schedule.
// cold_reset is configuration-only/quiescent; use halt to drain active traffic.
module p013_sram_ctrl (
 input logic clk,cold_reset,halt,req_valid,req_write,
 input logic [16:0] req_addr,input logic [15:0] req_wdata,input logic [1:0] req_be,
 output logic req_ready,busy,halted,done,
 output logic [15:0] rdata,
 output logic [16:0] sram_a,
 output logic sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 output logic [15:0] dq_out, output logic dq_oe,input logic [15:0] dq_in
);
 typedef enum logic [1:0] {IDLE,READ,WRITE} state_t;
 state_t state=IDLE;
 logic [3:0] age=0;
 // Source configure-time safe values; physical FPGA startup must still be checked.
 initial begin
   sram_a=0;sram_oe_n=1;sram_we_n=1;sram_ub_n=1;sram_lb_n=1;
   dq_out=0;dq_oe=0;rdata=0;done=0;
 end
 wire terminal=(state==READ&&age==11)||(state==WRITE&&age==12);
 assign req_ready=!cold_reset&&!halt&&(state==IDLE||terminal);
 assign busy=state!=IDLE;
 assign halted=halt&&!busy;
 // Invalid zero-lane writes are harmless ordered no-op cycles.
 always_ff @(posedge clk) begin
   done<=0;
   if(cold_reset) begin
     state<=IDLE;age<=0;rdata<=0;sram_a<=0;dq_out<=0;dq_oe<=0;
     sram_oe_n<=1;sram_we_n<=1;sram_ub_n<=1;sram_lb_n<=1;
   end else begin
     if(state!=IDLE) age<=age+1'b1;
     if(state==READ) begin
       if(age==7) rdata<=dq_in; // E+8 capture
       if(age==8) sram_oe_n<=1; // E+9 release; hold address and lanes
     end
     if(state==WRITE) begin
       if(age==1) sram_we_n<=1'b0; // E+2 pulse start
       if(age==7) sram_we_n<=1'b1; // E+8 pulse end (6 clocks)
       if(age==9) dq_oe<=1'b0; // E+10 release after hold
     end
     if(terminal) begin
       done<=1;state<=IDLE;age<=0;
       sram_oe_n<=1;sram_we_n<=1;sram_ub_n<=1;sram_lb_n<=1;dq_oe<=0;
     end
     // Can launch next request exactly on terminal edge, after full guard.
     if(req_valid&&req_ready) begin
       age<=0;sram_a<=req_addr;dq_out<=req_wdata;sram_we_n<=1;
       if(req_write) begin
         state<=WRITE;sram_oe_n<=1;dq_oe<=1;
         sram_lb_n<=!req_be[0];sram_ub_n<=!req_be[1];
       end else begin
         state<=READ;sram_oe_n<=0;dq_oe<=0;sram_lb_n<=0;sram_ub_n<=0;
       end
     end
   end
 end
endmodule

// Physical pin wrapper. Explicit internal direction is independently observable.
module p013_sram_pin_wrapper (
 input logic clk,cold_reset,halt,req_valid,req_write,
 input logic [16:0] req_addr,input logic [15:0] req_wdata,input logic [1:0] req_be,
 output logic req_ready,busy,halted,done,
 output logic [15:0] rdata,output logic [16:0] sram_a,
 output logic sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 inout wire [15:0] sram_dq
);
 wire [15:0] dq_out;wire dq_oe;
 assign sram_dq=dq_oe?dq_out:16'hzzzz;
 p013_sram_ctrl u(.clk,.cold_reset,.halt,.req_valid,.req_write,.req_addr,.req_wdata,.req_be,
  .req_ready,.busy,.halted,.done,.rdata,.sram_a,.sram_oe_n,.sram_we_n,.sram_ub_n,.sram_lb_n,
  .dq_out,.dq_oe,.dq_in(sram_dq));
endmodule
