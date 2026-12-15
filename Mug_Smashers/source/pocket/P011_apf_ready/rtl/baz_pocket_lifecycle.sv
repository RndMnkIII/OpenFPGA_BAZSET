 // Host-clock single-asset lifecycle, no game-specific functionality.
module baz_pocket_lifecycle #(parameter integer BYTES=64)(
 input logic clk,reset,clocks_ready,ram_ready,
 input logic host_run,request,
 input logic [15:0] slot_id,
 input logic [31:0] slot_size,
 input logic asset_ready,replay_done,verified,failed,
 output logic ack,ok,admitted,boot_done,setup_done,running,run_permit,fault
);
 logic seen; logic granted;
 assign boot_done=clocks_ready&&ram_ready&&!fault&&!reset;
 assign ack=request&&seen;
 assign ok=ack&&granted;
 // APF assets are durably staged; local replay/integrity is a separate game reset gate.
 assign setup_done=boot_done&&admitted&&asset_ready&&!failed;
 assign running=setup_done&&host_run;
 assign run_permit=running&&replay_done&&verified;
 always_ff @(posedge clk)begin
  if(reset)begin seen<=0;granted<=0;admitted<=0;fault<=0;end
  else begin
   if(failed||(!boot_done&&admitted)||(host_run&&!setup_done))fault<=1;
   if(!request)begin seen<=0;granted<=0;end
   else if(!seen)begin
    seen<=1;
    granted<=boot_done&&!host_run&&!admitted&&!failed&&slot_id==0&&slot_size==BYTES;
    if(boot_done&&!host_run&&!admitted&&!failed&&slot_id==0&&slot_size==BYTES)admitted<=1;
   end
  end
 end
endmodule
