// BAZSET Pocket passive diagnostic reference V1.
// All sys inputs must be synchronized/qualified by the integrating core.
// Resets are CONFIGURATION resets, synchronous in each domain; never game reset.
// No feedback, memory accesses, or RAM arrays. Do not wire this into APF
// without validating that core's command semantics and existing response fields.
module bazset_pocket_diag_v1(
 input logic sys_clk,sys_reset,host_clk,host_reset,
 input logic [15:0] status_event,
 input logic [7:0] progress_event,
 input logic completion,
 input logic fault_valid,
 input logic [15:0] fault_detail,
 input logic alt_page,
 output logic [31:0] diagnostic_word
);
 logic [15:0] status_history,first_fault;
 logic [7:0] progress_history,count,count_gray;
 logic fault_seen;
 wire [7:0] count_next=count+8'd1;
 always_ff @(posedge sys_clk) begin
   if(sys_reset)begin
     status_history<=0;progress_history<=0;count<=0;count_gray<=0;
     fault_seen<=0;first_fault<=0;
   end else begin
     status_history<=status_history|status_event;
     progress_history<=progress_history|progress_event;
     if(completion)begin count<=count_next;count_gray<=count_next^(count_next>>1);end
     if(fault_valid&&!fault_seen)begin fault_seen<=1;first_fault<=fault_detail;end
   end
 end
 // Sticky bits stable after set; Gray counter one bit changes per completion.
 // Fault payload held until coordinated configuration reset, valid settles
 // one host cycle after payload's second stage. Integrator must bound bundle
 // settling and Gray skew, and verify actual synchronizer endpoints.
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"", preserve *) logic [15:0] status_meta,status_sync,fault_meta,fault_sync;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"", preserve *) logic [15:0] progress_meta,progress_sync;
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"", preserve *) logic fault_valid_meta,fault_valid_sync,fault_valid_settled;
 always_ff @(posedge host_clk) begin
   if(host_reset)begin
     status_meta<=0;status_sync<=0;progress_meta<=0;progress_sync<=0;
     fault_meta<=0;fault_sync<=0;fault_valid_meta<=0;fault_valid_sync<=0;fault_valid_settled<=0;
   end else begin
     status_meta<=status_history;status_sync<=status_meta;
     progress_meta<={progress_history,count_gray};progress_sync<=progress_meta;
     fault_meta<=first_fault;fault_sync<=fault_meta;
     fault_valid_meta<=fault_seen;fault_valid_sync<=fault_valid_meta;fault_valid_settled<=fault_valid_sync;
   end
 end
 always_comb begin
   if(!alt_page) diagnostic_word={16'hC101,status_sync};
   else if(fault_valid_settled) diagnostic_word={16'hC103,fault_sync};
   else diagnostic_word={16'hC102,progress_sync};
 end
endmodule
