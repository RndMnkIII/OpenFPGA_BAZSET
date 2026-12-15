// Generic passive observer for a synchronous held-request, held-metadata interface.
// Exactly one consumer commit per request; ACK may stay high during retirement.
// All inputs share clk. Outputs must never feed the transaction/control path.
module bazset_cpu_bus_observer(
 input wire clk,rst,epoch_reset,
 input wire req,ack,consumer_commit,
 input wire [23:0] addr,
 input wire write_req,rom_req,
 input wire [15:0] raw_rdata,wdata,consumer_data,
 output reg [7:0] faults,
 output reg [31:0] accepted,reads,writes,rom_reads,addr_changes,consumer_checks,
 output reg [23:0] last_addr,
 output reg [15:0] last_data,last_consumer,
 output reg [2:0] last_flags,first_count,
 output reg last_valid,last_consumer_valid,
 output wire [95:0] first_addrs,
 output wire [63:0] first_raw,first_consumer,
 output reg [3:0] first_consumer_valid,
 output reg [23:0] first_fault_addr,
 output reg [15:0] first_fault_expected,first_fault_observed
);
 reg prev_req,prev_ack,pending,verify_pending;
 reg [23:0] held_addr;
 reg held_write,held_rom;
 reg [15:0] held_wdata;
 reg [15:0] verify_expected;
 reg [23:0] verify_addr;
 reg verify_first;
 reg [1:0] verify_slot;
 reg [23:0] addr_log[0:3];
 reg [15:0] raw_log[0:3],cpu_log[0:3];
 integer i;
 genvar g;
 generate for(g=0;g<4;g=g+1) begin: pack
  assign first_addrs[g*24+:24]=addr_log[g];
  assign first_raw[g*16+:16]=raw_log[g];
  assign first_consumer[g*16+:16]=cpu_log[g];
 end endgenerate
 function automatic [31:0] inc(input [31:0] x); inc=&x?x:x+1'b1;endfunction
 wire begin_req=req&&!prev_req;
 wire owned=req&&(pending||begin_req);
 wire [23:0] observed_addr=pending?held_addr:addr;
 wire observed_write=pending?held_write:write_req;
 wire observed_rom=pending?held_rom:rom_req;
 wire [15:0] observed_wdata=pending?held_wdata:wdata;
 wire capture=owned&&ack&&consumer_commit;
 wire orphan_ack=ack&&!prev_ack&&!req;
 wire stale_ack=begin_req&&ack&&prev_ack;
 wire metadata_changed=pending&&req&&({addr,write_req,rom_req}!=={held_addr,held_write,held_rom} || (held_write&&wdata!==held_wdata));
 wire aborted=pending&&!req;
 wire invalid_commit=consumer_commit&&!(owned&&ack);
 wire wrong_read=verify_pending&&(consumer_data!==verify_expected);
 wire unconsumed_ack=owned&&ack&&!consumer_commit;
 wire [7:0] this_fault={1'b0,unconsumed_ack,wrong_read,invalid_commit,aborted,metadata_changed,stale_ack,orphan_ack};
 always @(posedge clk) begin
  if(rst||epoch_reset) begin
   prev_req<=0;prev_ack<=0;pending<=0;verify_pending<=0;
   held_addr<=0;held_write<=0;held_rom<=0;held_wdata<=0;
   verify_expected<=0;verify_addr<=0;verify_first<=0;verify_slot<=0;
   faults<=0;accepted<=0;reads<=0;writes<=0;rom_reads<=0;addr_changes<=0;consumer_checks<=0;
   last_addr<=0;last_data<=0;last_consumer<=0;last_flags<=0;last_valid<=0;last_consumer_valid<=0;
   first_count<=0;first_consumer_valid<=0;first_fault_addr<=0;first_fault_expected<=0;first_fault_observed<=0;
   for(i=0;i<4;i=i+1)begin addr_log[i]<=0;raw_log[i]<=0;cpu_log[i]<=0;end
  end else begin
   prev_req<=req;prev_ack<=ack;faults<=faults|this_fault;
   if (faults==0 && this_fault!=0) begin
    first_fault_addr<=wrong_read?verify_addr:observed_addr;
    first_fault_expected<=wrong_read?verify_expected:0;
    first_fault_observed<=wrong_read?consumer_data:0;
   end
   if(begin_req)begin
    pending<=1;held_addr<=addr;held_rom<=rom_req;held_write<=write_req;held_wdata<=wdata;
   end
   if(aborted)pending<=0;
   verify_pending<=0;
   // consumer_data is the actual registered output from the consumer's preceding commit.
   if(verify_pending)begin
    consumer_checks<=inc(consumer_checks);last_consumer<=consumer_data;last_consumer_valid<=1;
    if(verify_first)begin cpu_log[verify_slot]<=consumer_data;first_consumer_valid[verify_slot]<=1;end
   end
   if(capture)begin
    pending<=0;accepted<=inc(accepted);last_addr<=observed_addr;last_valid<=1;
    last_data<=observed_write?observed_wdata:raw_rdata;last_flags<={observed_rom,observed_write,req};
    if(last_valid&&last_addr!=observed_addr)addr_changes<=inc(addr_changes);
    if(observed_write)writes<=inc(writes);
    else begin
     reads<=inc(reads);verify_pending<=1;verify_expected<=raw_rdata;verify_addr<=observed_addr;last_consumer_valid<=0;
     verify_first<=observed_rom&&first_count<4;
     if(observed_rom)begin
      rom_reads<=inc(rom_reads);
      if(first_count<4)begin
       addr_log[first_count[1:0]]<=observed_addr;raw_log[first_count[1:0]]<=raw_rdata;
       verify_slot<=first_count[1:0];first_count<=first_count+1'b1;
      end
     end
    end
   end
  end
 end
endmodule
