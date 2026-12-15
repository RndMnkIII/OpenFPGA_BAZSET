// Host-domain request/slot filter. Generic control layer, not physical APF.
// Rearm is an explicit stopped-host transaction-reset handshake from the
// supervisor; loader_ready means the fresh loader is released from reset.
// Keep admitted set after completion so late slot writes still reach ingress.
module pocket_load_admission #(
 parameter [15:0] SLOT_ID=0,
 parameter [31:0] TOTAL_BYTES=524296,
 parameter [31:0] APERTURE_MASK=32'hf0000000,
 parameter [31:0] APERTURE_BASE=0
)(
 input wire clk,reset,rearm,boot_ready,loader_ready,host_run,
 input wire request,
 input wire [15:0] request_id,
 input wire [31:0] request_size,
 input wire allcomplete,bridge_wr,
 input wire [31:0] bridge_addr,
 output reg request_ack,request_ok,admitted,protocol_fault,
 output wire word_wr,host_complete,
 output wire [31:0] word_addr
);
 reg armed,seen,complete_prev,completed;
 wire slot_write=bridge_wr&&((bridge_addr&APERTURE_MASK)==APERTURE_BASE);
 assign word_wr=!reset&&!rearm&&!protocol_fault&&admitted&&slot_write;
 assign word_addr=bridge_addr-APERTURE_BASE;
 assign host_complete=!reset&&!rearm&&!protocol_fault&&admitted&&!completed&&allcomplete&&!complete_prev;
 always @(posedge clk or posedge reset)begin
  if(reset)begin
   armed<=0;seen<=0;complete_prev<=0;completed<=0;
   request_ack<=0;request_ok<=0;admitted<=0;protocol_fault<=0;
  end else begin
   complete_prev<=allcomplete;
   request_ack<=0;request_ok<=0;
   if(!request)seen<=0;
   if(rearm)begin
    if(host_run||request||slot_write)protocol_fault<=1;
    else begin
     armed<=1;admitted<=0;completed<=0;seen<=0;protocol_fault<=0;
    end
   end else begin
    if(request&&!seen)begin
     seen<=1;request_ack<=1;
     if(armed&&!admitted&&!protocol_fault&&boot_ready&&loader_ready&&!host_run&&!allcomplete
        &&request_id==SLOT_ID&&request_size==TOTAL_BYTES&&!slot_write)begin
      request_ok<=1;admitted<=1;armed<=0;
     end
    end
    if(slot_write&&!admitted)protocol_fault<=1;
    if(host_complete)completed<=1;
   end
  end
 end
endmodule
