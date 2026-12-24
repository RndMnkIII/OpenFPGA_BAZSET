// Physical-pin candidate backend. System and SDRAM clocks are external PLL
// outputs; SDRAM chip clock phase requires device timing verification.
module sdram_backend(
 input wire sys_clk,sys_reset,fast_clk,fast_reset,
 input wire valid,burst4,input wire [20:0] addr,input wire write,input wire [15:0] wdata,input wire [1:0] be,
 output wire ready,reply,output wire [63:0] rdata,output wire fast_fault,
 output wire [12:0] sdram_a,output wire [1:0] sdram_ba,sdram_dqm,
 output wire sdram_cke,sdram_cs_n,sdram_ras_n,sdram_cas_n,sdram_we_n,
 inout wire [15:0] sdram_dq
);

 // DIAGNOSTIC ONLY: controller and upstream share the exact same clock and reset.
 // No independent fast clock, synchronizers or adapter. Always hold payload until done.
 wire [23:0] mapped;
 sdram_bank_map map(.logical_addr(addr),.physical_addr(mapped));
 reg busy,reply_q,fast_fault_q,hold_write,hold_burst;
 reg [23:0] hold_addr;
 reg [15:0] hold_data;
 reg [63:0] rdata_q;
 reg [1:0] hold_be;
 wire ci,cdone,cf; wire [63:0] crdata;
 assign ready=!sys_reset&&!busy;
 assign reply=reply_q;
 assign rdata=rdata_q;
 // Diagnostic observation only: same-clock SYS period is twice D211's FAST
 // period. 128 eligible SYS edges = 256 D211 FAST edges (~2.034 us).
 // D212 accepts a first request during init; D211's adapter did not start
 // aging before controller-ready. ci is sticky after mode-register init.
 // Preserve that boundary; this is not an initialization or PHY integrity test.
 // Counter and sticky fault never affect ready, req, reply, data, or pins.
 reg [6:0] watchdog_age;
 reg watchdog_sticky;
 assign fast_fault=fast_fault_q|watchdog_sticky;
 always @(posedge sys_clk) begin
   if(sys_reset)begin watchdog_age<=0;watchdog_sticky<=0;end
   else if(!ci||!busy||cdone)watchdog_age<=0;
   else if(&watchdog_age)watchdog_sticky<=1;
   else watchdog_age<=watchdog_age+1'b1;
 end
 always @(posedge sys_clk) begin
   if(sys_reset)begin busy<=0;reply_q<=0;fast_fault_q<=0;hold_write<=0;hold_burst<=0;hold_addr<=0;hold_data<=0;hold_be<=0;rdata_q<=0;end
   else begin
     reply_q<=0;
     if(valid&&ready)begin busy<=1;hold_write<=write;hold_burst<=burst4&&!write;hold_addr<=mapped;hold_data<=wdata;hold_be<=be;end
     if(busy&&cdone)begin busy<=0;reply_q<=1;rdata_q<=crdata;if(cf)fast_fault_q<=1;end
   end
 end
 sdram_word_controller #(.SINGLE_WORD(1),.DIRECT_WRITE_PAYLOAD(1),.INIT_CYCLES(12583),.REFRESH_CYCLES(410)) dram(.clk(sys_clk),.reset(sys_reset),.req(busy),.write(hold_write),.burst4(hold_burst),.addr(hold_addr),.words(3'd1),.wdata({48'b0,hold_data}),.mask({6'b0,hold_be}),.done(cdone),.data(crdata),.ready(ci),.fault(cf),
  .sdram_a(sdram_a),.sdram_ba(sdram_ba),.sdram_dqm(sdram_dqm),.sdram_cke(sdram_cke),.sdram_cs_n(sdram_cs_n),.sdram_ras_n(sdram_ras_n),.sdram_cas_n(sdram_cas_n),.sdram_we_n(sdram_we_n),.sdram_dq(sdram_dq));
endmodule
