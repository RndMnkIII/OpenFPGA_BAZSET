// SPDX-License-Identifier: GPL-3.0-or-later
// One 64KiB 16-bit byte-write working RAM bank, shared by mutually exclusive
// Family/TOYBOX/RALLY and Tier1 M68000 bus modes.
// CPU RAM: 32768 * 2 byte-wide arrays = 65536 original bytes.
// Old cores each instantiated their own copy, wasting >0.5Mbit of M10K.
// Reads are unconditional, synchronous (one 48MHz clk), as in BOTH donors.
// No asynchronous array reset; no FPGA LUT fallback from sliced word writes.
// The high-score writer is muxed by the FAMILY frontend before reaching here;
// its original CPU bus holds while that writer is granted.
module kaneko_unified_wram64k(
 input wire clk48,
 // Driven by the existing global VIEW2 scrub controller after any game swap.
 input wire scrub_enable,
 output wire scrub_complete,
 input wire family_active,
 input wire tier_active,
 input wire [14:0] family_addr,
 input wire [15:0] family_data,
 input wire family_we_hi,
 input wire family_we_lo,
 input wire [14:0] tier_addr,
 input wire [15:0] tier_data,
 input wire tier_we_hi,
 input wire tier_we_lo,
 output wire [15:0] family_q,
 output wire [15:0] tier_q
);
 wire use_tier=tier_active&&!family_active;
 wire [14:0] addr=use_tier?tier_addr:family_addr;
 wire [15:0] din=use_tier?tier_data:family_data;
 wire we_hi=use_tier?tier_we_hi:
             family_active?family_we_hi:1'b0;
 wire we_lo=use_tier?tier_we_lo:
             family_active?family_we_lo:1'b0;
 (* ramstyle="M10K" *) reg [7:0] mem_hi[0:32767];
 (* ramstyle="M10K" *) reg [7:0] mem_lo[0:32767];
 reg [7:0] q_hi,q_lo;
 reg [14:0] clear_addr=15'd0;
 reg clear_done=1'b0;
 assign scrub_complete=clear_done;
 // Exactly ONE physical write address per byte bank each cycle.
 // Original two distinct write statements force 524288 register flops
 // instead of true Cyclone-V M10K inferred dual-port memory.
 wire clear_write=scrub_enable&&!clear_done;
 wire [14:0] physical_write_addr=clear_write?clear_addr:addr;
 wire [7:0] physical_hi=clear_write?8'd0:din[15:8];
 wire [7:0] physical_lo=clear_write?8'd0:din[7:0];
 wire physical_we_hi=clear_write||(!scrub_enable&&we_hi);
 wire physical_we_lo=clear_write||(!scrub_enable&&we_lo);
 always @(posedge clk48) begin
    if(!scrub_enable) begin
      clear_addr<=15'd0;
      clear_done<=1'b0;
    end else if(!clear_done) begin
      if(clear_addr==15'd32767)clear_done<=1'b1;
      else clear_addr<=clear_addr+15'd1;
    end
    if(physical_we_hi)mem_hi[physical_write_addr]<=physical_hi;
    if(physical_we_lo)mem_lo[physical_write_addr]<=physical_lo;
    q_hi<=mem_hi[addr];
    q_lo<=mem_lo[addr];
 end
 wire [15:0] q={q_hi,q_lo};
 assign family_q=q;
 assign tier_q=q;
endmodule
