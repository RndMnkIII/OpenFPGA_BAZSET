// Generic one-clock dual-reader word memory, inference-friendly raw read ports.
// Same observable collision/hold contract as a synchronous write-first RAM.
// Explicit registered forwarding masks every same-address written byte,
// permitting raw RAM collision output to be don't-care (no_rw_check).
module mug_local_ram #(
 parameter integer ADDR_WIDTH=10
)(
 input logic clk,cpu_en,
 input logic [ADDR_WIDTH-1:0] cpu_addr,
 input logic [1:0] cpu_we,
 input logic [15:0] cpu_wdata,
 output logic [15:0] cpu_rdata,
 input logic scan_en,
 input logic [ADDR_WIDTH-1:0] scan_addr,
 output logic [15:0] scan_rdata
);
 localparam integer DEPTH=2**ADDR_WIDTH;
 (* ramstyle="M10K,no_rw_check" *) logic [7:0] mem_lo[0:DEPTH-1];
 (* ramstyle="M10K,no_rw_check" *) logic [7:0] mem_hi[0:DEPTH-1];
 logic [15:0] cpu_q,scan_q,cpu_forward_data,scan_forward_data;
 logic [1:0] cpu_forward,scan_forward;
 wire wr_lo=cpu_en&&cpu_we[0];
 wire wr_hi=cpu_en&&cpu_we[1];
 wire collision=(cpu_addr==scan_addr);
 // Raw synchronous read templates remain directly connected to memory.
 always @(posedge clk)begin
  if(wr_lo)mem_lo[cpu_addr]<=cpu_wdata[7:0];
  if(wr_hi)mem_hi[cpu_addr]<=cpu_wdata[15:8];
  if(cpu_en)begin
   cpu_q[7:0]<=mem_lo[cpu_addr];
   cpu_q[15:8]<=mem_hi[cpu_addr];
  end
  if(scan_en)begin
   scan_q[7:0]<=mem_lo[scan_addr];
   scan_q[15:8]<=mem_hi[scan_addr];
  end
 end
 // Forwarding flags/data belong to the same accepted read edge, not live
 // controls. Disabled read holds raw data AND its matching forwarding state.
 always @(posedge clk)begin
  if(cpu_en)begin
   cpu_forward<=cpu_we;
   cpu_forward_data<=cpu_wdata;
  end
  if(scan_en)begin
   scan_forward<={collision&&wr_hi,collision&&wr_lo};
   scan_forward_data<=cpu_wdata;
  end
 end
 assign cpu_rdata[7:0]=cpu_forward[0]?cpu_forward_data[7:0]:cpu_q[7:0];
 assign cpu_rdata[15:8]=cpu_forward[1]?cpu_forward_data[15:8]:cpu_q[15:8];
 assign scan_rdata[7:0]=scan_forward[0]?scan_forward_data[7:0]:scan_q[7:0];
 assign scan_rdata[15:8]=scan_forward[1]?scan_forward_data[15:8]:scan_q[15:8];
endmodule
