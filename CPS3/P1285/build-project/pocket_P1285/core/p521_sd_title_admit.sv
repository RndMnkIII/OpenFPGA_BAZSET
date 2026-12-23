// P521 one-asset-per-cold-reset title admission; isolated candidate.
module p521_sd_title_admit(
 input logic host_clk,host_rst,epoch_rst,host_begin,host_invalidate,
 input logic host_profile2,host_title_ready,host_si,host_title_fault,
 input logic sys_clk,sys_rst,sys_header_retire,sys_si,sys_profile2,
 output logic admit,fault
);
 // Shared cold reset assertion, local release. A host-only reset MUST NOT
 // clear the one-shot asset epoch reservation.
 (* async_reg="true",preserve *) logic [1:0] epoch_release;
 always_ff @(posedge host_clk or posedge epoch_rst)
   if(epoch_rst)epoch_release<=0;
   else epoch_release<={epoch_release[0],1'b1};
 wire local_epoch_rst=!epoch_release[1];

 // Exactly one accepted header per system hard reset. One-hot mailbox
 // asserts one bit only and remains immutable until system reset.
 (* preserve *) logic [2:0] sys_mailbox;
 logic sys_duplicate;
 always_ff @(posedge sys_clk or posedge sys_rst)
   if(sys_rst)begin sys_mailbox<=0;sys_duplicate<=0;end
   else if(sys_header_retire)begin
     if(sys_mailbox!=0)sys_duplicate<=1;
     else if(sys_si&&!sys_profile2)sys_duplicate<=1;
     else if(!sys_profile2)sys_mailbox<=3'b001;
     else if(sys_si)sys_mailbox<=3'b100;
     else sys_mailbox<=3'b010;
   end

 (* async_reg="true",preserve *) logic [2:0] mailbox_meta,mailbox_sync;
 (* async_reg="true",preserve *) logic dup_meta,dup_sync;
 (* async_reg="true",preserve *) logic [1:0] sys_alive;
 always_ff @(posedge host_clk or posedge sys_rst)
   if(sys_rst)sys_alive<=0;
   else sys_alive<={sys_alive[0],1'b1};
 logic [2:0] host_flush;
 always_ff @(posedge host_clk or posedge host_rst)
   if(host_rst)begin mailbox_meta<=0;mailbox_sync<=0;dup_meta<=0;dup_sync<=0;host_flush<=0;end
   else begin
     mailbox_meta<=sys_mailbox;mailbox_sync<=mailbox_meta;
     dup_meta<=sys_duplicate;dup_sync<=dup_meta;
     host_flush<={host_flush[1:0],1'b1};
   end

 logic used_epoch,active,admitted,local_fault;
 wire clean_begin=host_begin&&!host_invalidate&&!host_rst&&!local_epoch_rst&&
        (&host_flush)&&sys_alive[1]&&!used_epoch&&!active&&mailbox_sync==0&&!dup_sync;
 always_ff @(posedge host_clk or posedge local_epoch_rst)
   if(local_epoch_rst)used_epoch<=0;
   else if(clean_begin)used_epoch<=1;

 wire match=host_profile2 ?
     (host_title_ready&&(host_si?mailbox_sync==3'b100:mailbox_sync==3'b010)):
     mailbox_sync==3'b001;
 // Never interpret a reset synchronization transient as a new mailbox.
 always_comb begin
   fault=local_fault||(active&&(host_title_fault||dup_sync||!sys_alive[1]));
   admit=active&&admitted&&match&&!fault&&!host_rst&&!local_epoch_rst&&
         !host_begin&&!host_invalidate;
 end
 always_ff @(posedge host_clk or posedge host_rst)
   if(host_rst)begin active<=0;admitted<=0;local_fault<=0;end
   else if(local_epoch_rst)begin active<=0;admitted<=0;local_fault<=0;end
   else begin
     if(host_begin)begin
       active<=clean_begin;admitted<=0;
       if(!clean_begin)local_fault<=1;
     end else if(host_invalidate)begin
       active<=0;admitted<=0;
     end else if(active)begin
       if(host_title_fault||dup_sync||!sys_alive[1])local_fault<=1;
       else if(admitted&&!match)local_fault<=1;
       else if(mailbox_sync!=0)begin
         if(match&&!local_fault)admitted<=1;
         else local_fault<=1;
       end
     end
   end
endmodule
