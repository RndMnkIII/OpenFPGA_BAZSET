// Reload ordering: stop admission at the ARM bus first. A pending ARM
// peripheral operation may still need PB, DVI or OKI command progress.
// Only after ARM retirement and local peripheral drain may those clients
// stop admitting new work. Not a pause controller: reset must follow reload.
module deco32_client_drain_order(
 input wire cpu_clk,cpu_reset,cpu_quiesce,
 input wire bus_idle,peripheral_idle,pb_idle,dvi_idle,audio_idle,
 output wire bus_quiesce,output reg dependent_quiesce,output wire cpu_idle
);
 assign bus_quiesce=cpu_quiesce;
 always @(posedge cpu_clk)begin
  if(cpu_reset||!cpu_quiesce)dependent_quiesce<=0;
  else if(bus_idle&&peripheral_idle)dependent_quiesce<=1;
 end
 assign cpu_idle=cpu_quiesce&&dependent_quiesce&&bus_idle&&peripheral_idle&&pb_idle&&dvi_idle&&audio_idle;
endmodule
