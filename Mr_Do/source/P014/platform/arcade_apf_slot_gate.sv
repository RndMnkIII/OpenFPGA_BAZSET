// Generic APF slot admission state machine. Host-clock domain.
// Invalid requests acknowledge with denial; valid slot can be admitted once per POR.
module arcade_apf_slot_gate #(parameter integer BYTES=8)(
 input wire clk,por,clock_locked,host_reset_n,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire bridge_wr,input wire [31:0] bridge_addr,input wire allcomplete,
 input wire payload_loaded,payload_failed,
 output wire boot_done,setup_done,error,slot_ack,slot_ok,
 output wire transfer_wr,transfer_complete,run_allowed
);
 (* async_reg="true" *) reg [1:0] lock_sync=0,ready_sync=0,error_sync=0;
 reg admitted=0,completed=0,ever_locked=0,lock_fault=0;
 always @(posedge clk or posedge por)
   if(por)begin lock_sync<=0;ready_sync<=0;error_sync<=0;admitted<=0;completed<=0;ever_locked<=0;lock_fault<=0;end
   else begin
     lock_sync<={lock_sync[0],clock_locked};
     ready_sync<={ready_sync[0],payload_loaded};
     error_sync<={error_sync[0],payload_failed};
     if(lock_sync[1])ever_locked<=1;
     if(ever_locked&&!lock_sync[1])lock_fault<=1;
     if(slot_req&&slot_ok)admitted<=1;
     if(transfer_complete)completed<=1;
   end
 assign error=lock_fault||error_sync[1];
 assign boot_done=lock_sync[1]&&!error&&!por;
 assign slot_ack=slot_req;
 assign slot_ok=slot_req&&boot_done&&!host_reset_n&&!admitted&&slot_id==0&&slot_size==BYTES;
 // Bridge protocol writes outside the data aperture are unrelated commands.
 // Forward in-aperture malformed addresses to the loader for rejection.
 assign transfer_wr=bridge_wr&&admitted&&!completed&&!error&&bridge_addr[31:24]==0;
 assign transfer_complete=allcomplete&&admitted&&!completed&&!error;
 assign setup_done=boot_done&&admitted&&completed&&ready_sync[1]&&!error;
 assign run_allowed=setup_done&&host_reset_n;
endmodule

