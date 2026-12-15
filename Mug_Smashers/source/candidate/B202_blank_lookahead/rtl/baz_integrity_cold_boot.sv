// Generic boot gate. All external status signals must be synchronized into clk.
// operational means stable physical health, not momentary owner or request ready.
// preload_pass and verify_pass are sticky for one coherent hardware epoch.
// Acceptance is intentionally independent of owner transitions during verification.
// A failure never releases a CPU that has not started; runtime faults retain
// started until coordinated reset to avoid canceling issued bus operations.
module baz_integrity_cold_boot #(
 parameter integer VERIFY_ENABLE=1,
 parameter integer STAGE_TIMEOUT=268435456
)(
 input logic clk,rst,operational,transport_idle,
 input logic host_download,host_wr,
 input logic loader_ready,loader_busy,loader_fault,loader_wait,
 input logic preload_pass,verify_pass,integrity_fault,
 output logic begin_set,download,wr,host_wait,game_reset,
 output logic started,fault,verify_request
);
 localparam integer TW=STAGE_TIMEOUT>1 ? $clog2(STAGE_TIMEOUT) : 1;
 typedef enum logic [2:0] {WAIT_MEM,ARM,LOAD,VERIFY,RUN,FAIL} state_t;
 state_t state;
 logic [TW-1:0] timer;
 wire admitted=operational&&(!VERIFY_ENABLE||preload_pass);
 wire rejected=loader_fault||(VERIFY_ENABLE&&integrity_fault);
 wire can_load=admitted&&!rejected&&!fault;
 wire time_out=timer==TW'(STAGE_TIMEOUT-1);
 // Actively release the HPS stream upon quarantine, including the cycle
 // a sticky synchronized failure first becomes visible, and suppress writes.
 assign begin_set=!rst&&state==ARM&&can_load&&transport_idle&&!host_wr;
 assign download=!rst&&state==LOAD&&can_load&&host_download;
 assign wr=!rst&&state==LOAD&&can_load&&host_wr;
 assign host_wait=rst||(!fault&&!rejected&&(state!=LOAD||!can_load||loader_wait));
 assign game_reset=rst||!started;
 assign verify_request=!rst&&VERIFY_ENABLE&&state==VERIFY&&can_load;
 task automatic reject_epoch;
   begin state<=FAIL;fault<=1'b1;timer<=0;end
 endtask
 always_ff @(posedge clk) begin
  if(rst) begin
   state<=WAIT_MEM;started<=0;fault<=0;timer<=0;
  end else if(state==FAIL) begin
   state<=FAIL;
  end else if(rejected) begin
   reject_epoch();
  end else case(state)
   WAIT_MEM:if(host_wr)reject_epoch();
      else if(admitted&&transport_idle)begin state<=ARM;timer<=0;end
      else if(time_out)reject_epoch(); else timer<=timer+1'b1;
   ARM:if(!admitted||host_wr)reject_epoch();
      else if(transport_idle)begin state<=LOAD;timer<=0;end
      else if(time_out)reject_epoch(); else timer<=timer+1'b1;
   LOAD:if(!admitted)reject_epoch();
      else if(loader_ready&&!loader_busy&&!host_download&&!host_wr&&transport_idle)begin
       if(VERIFY_ENABLE)begin state<=VERIFY;timer<=0;end
       else begin started<=1;state<=RUN;end
      end
   VERIFY:if(!admitted||host_download||host_wr)reject_epoch();
      // The owner guarantees verify_pass includes backend drain. Require
      // transport_idle independently as a guard against accidental early release.
      else if(verify_pass&&transport_idle)begin started<=1;state<=RUN;timer<=0;end
      else if(time_out)reject_epoch(); else timer<=timer+1'b1;
   RUN:if(!admitted||host_download||host_wr||(VERIFY_ENABLE&&!verify_pass))reject_epoch();
   default:reject_epoch();
  endcase
 end
 initial if(STAGE_TIMEOUT<1||(VERIFY_ENABLE!=0&&VERIFY_ENABLE!=1))
   $fatal(1,"invalid boot-gate configuration");
endmodule
