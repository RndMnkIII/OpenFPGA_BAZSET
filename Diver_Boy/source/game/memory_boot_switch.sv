// Exclusive boot writer/runtime bus handoff. No new memory or clock domain.
// Global reset must reset the backend as well. Reload requires global reset.
module memory_boot_switch(
 input wire clk,reset,boot_done,
 input wire boot_valid,input wire [20:0] boot_addr,input wire [15:0] boot_data,input wire [1:0] boot_be,
 output wire boot_ready,boot_reply,
 input wire run_valid,input wire [20:0] run_addr,input wire run_write,input wire [15:0] run_data,input wire [1:0] run_be,
 output wire run_ready,run_reply,output wire [63:0] run_rdata,
 output wire mem_valid,output wire [20:0] mem_addr,output wire mem_write,output wire [15:0] mem_data,output wire [1:0] mem_be,
 input wire mem_ready,mem_reply,input wire [63:0] mem_rdata,
 output reg running
);
 reg pending;
 assign mem_valid=!reset&&(running?run_valid:boot_valid);
 assign mem_addr=running?run_addr:boot_addr;
 assign mem_write=running?run_write:1'b1;
 assign mem_data=running?run_data:boot_data;
 assign mem_be=running?run_be:boot_be;
 assign boot_ready=!reset&&!running&&mem_ready;
 assign boot_reply=!reset&&!running&&mem_reply;
 assign run_ready=!reset&&running&&mem_ready;
 assign run_reply=!reset&&running&&mem_reply;
 assign run_rdata=mem_rdata;
 always @(posedge clk) begin
  if(reset)begin pending<=0;running<=0;end
  else if(!running)begin
   if(mem_valid&&mem_ready)pending<=!mem_reply;
   else if(mem_reply)pending<=0;
   if(boot_done&&!pending&&!boot_valid)running<=1;
  end
 end
endmodule
