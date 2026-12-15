// SPDX-License-Identifier: GPL-3.0-or-later
// Rally 2 isolated candidate: coherent hardware snapshot at raster224.
// CPU writes go to the active bank; the frozen bank is read by the KC002
// parser at line240.  The frozen bank is cloned in blanking, with writes
// to as-yet-uncloned words winning over the background clone.
// No CPU stalls, no new clocks, no asynchronous memory read.
// BEFORE FIT: M10K inference / 4096 dirty flag cost and timing BLOCK release.
`timescale 1ns/1ps
`default_nettype none
module kaneko_rally2_coherent_sprite #(parameter integer EPOCH_BITS=16)(
 input wire clk, input wire rst, input wire warm_rst, input wire frame_start,
 input wire cpu_we, input wire [11:0] cpu_addr,
 input wire [15:0] cpu_data, input wire [1:0] cpu_be,
 input wire [11:0] render_addr, output logic [15:0] render_data,
 output wire busy
);
 (* ramstyle="M10K" *) logic [7:0] b0hi[0:4095], b0lo[0:4095];
 (* ramstyle="M10K" *) logic [7:0] b1hi[0:4095], b1lo[0:4095];
 // Original MAME0.289 gtmr2a frame1: 0 CPU sprite RAM writes, all
 // 4096 readable words are zero. By frame10 only 2564 words have been
 // written, so the other 1532 MUST remain zero; a simulation X is
 // not an acceptable substitute. Cyclone V M10K cells default to zero
 // in Quartus (device handbook 2.2.4). Specify it for reproducible
 // RTL and explicitly preserve M10K initialization without a reset-
 // time 4096-cycle DMA or any new game CPU stalls.
 integer init_n;
 initial begin
  for(init_n=0;init_n<4096;init_n=init_n+1)begin
   b0hi[init_n]=8'h00;b0lo[init_n]=8'h00;
   b1hi[init_n]=8'h00;b1lo[init_n]=8'h00;
  end
 end
 logic write_bank,render_bank,render_valid;
 // R2-086 isolated compact dirty-marker resource trial (not approved):
 // 16-bit marker epochs, modulo 2^16-1, with exhausted dirty entries
 // synchronously cleared as each clone word advances. Each complete clone
 // sweeps all 4096 entries, preventing latent markers from surviving a
 // 18-minute epoch rollover. No extra read ports, CPU stalls or clocks.
 // The experimental 3-bit parameter is for accelerated rollover RTL tests.
 // If a snapshot never completes over a full 18-minute rollover period, actual
 // sprite coherency was already lost; production qualification is still open.
 // IMPORTANT: final release requires original MAME/CRT and resource FIT.
 (* ramstyle="M10K" *) logic [EPOCH_BITS-1:0] dirty_hi_epoch[0:4095],dirty_lo_epoch[0:4095];
 reg [EPOCH_BITS-1:0] frame_epoch={{(EPOCH_BITS-1){1'b0}},1'b1};
 wire [EPOCH_BITS-1:0] epoch_next=(&frame_epoch)?EPOCH_BITS'(1):frame_epoch+EPOCH_BITS'(1);
 // Use a separately registered read output for M10K inference.
 // Same-address CPU write-through mux remains OUTSIDE the synchronous RAM
 // output register. Quartus17 rejects a conditional self-bypass on the RAM
 // output register as an asynchronous read circuit (Error 276007/276003).
 reg [EPOCH_BITS-1:0] dirty_hi_raw,dirty_lo_raw;
 reg [EPOCH_BITS-1:0] write_through_epoch;
 reg write_through_hi=1'b0,write_through_lo=1'b0;
 wire [EPOCH_BITS-1:0] dirty_hi_q=write_through_hi?write_through_epoch:dirty_hi_raw;
 wire [EPOCH_BITS-1:0] dirty_lo_q=write_through_lo?write_through_epoch:dirty_lo_raw;
 reg rst_prev=1'b0;
 integer epoch_init;
 initial for(epoch_init=0;epoch_init<4096;epoch_init=epoch_init+1)begin
  dirty_hi_epoch[epoch_init]='0;dirty_lo_epoch[epoch_init]='0;
 end
 logic [11:0] idx,clone_addr;
 logic [15:0] held_word;
 logic [7:0] q0hi,q0lo,q1hi,q1lo;
 logic read_bank_q,read_valid_q;
 wire [15:0] source_word=read_bank_q?{q1hi,q1lo}:{q0hi,q0lo};
 logic held;
 typedef enum logic [1:0] {IDLE, PRIME, COPY} state_t;
 state_t state;
 assign busy=(state!=IDLE);
 // The source read port is lent to the cloner only while COPY/PRIME
 // are active; the parser cannot start until line240 (16 scanlines).
 // Memory read latency is exactly one clk_sys edge.
 wire [11:0] raddr=(state==IDLE)?render_addr:clone_addr;
 // Each physical 4096x8 array has an UNCONDITIONAL synchronous read.
 // Select the registered outputs afterward; conditional indexing inside
 // the bank mux previously jeopardized inferred Cyclone-V M10K storage.
 // Neither read path changes the one-beat clone ordering.
 always_ff @(posedge clk) begin
  q0hi<=b0hi[raddr];q0lo<=b0lo[raddr];
  q1hi<=b1hi[raddr];q1lo<=b1lo[raddr];
  read_bank_q<=render_bank;read_valid_q<=render_valid;
 end
 always_comb render_data=read_valid_q?source_word:16'd0;
 // Both bank write ports have one source each clock. CPU always wins;
 // it never waits for the background clone to finish.
 // Preserve the real chip's live sprite RAM across 68000 soft reset.
 // Only a cold/ROM-unready reset reinitializes bank ownership.
 wire accepted_cpu_we=cpu_we&&!warm_rst;
 wire copying=(state==COPY);
 // If COPY advances at this edge, look up the NEXT word. A CPU write
 // stalls that advance, so lookup the current word instead. BRAM old-data
 // same-address hazards are bypassed explicitly below.
 wire [11:0] dirty_read_addr =
   (state==COPY && !accepted_cpu_we && idx!=12'hfff) ? clone_addr : idx;
 wire clone_hi=copying&&!accepted_cpu_we&&(dirty_hi_q!=frame_epoch);
 wire clone_lo=copying&&!accepted_cpu_we&&(dirty_lo_q!=frame_epoch);
 wire dirty_update=accepted_cpu_we && state!=IDLE && !rst &&
                  !(frame_start&&!warm_rst);
 wire scrub_active=copying&&!rst&&!frame_start&&!accepted_cpu_we;
 wire [11:0] dirty_write_addr=dirty_update?cpu_addr:idx;
 wire [EPOCH_BITS-1:0] dirty_write_val=dirty_update?frame_epoch:'0;
 wire dirty_hi_we=(dirty_update&&cpu_be[1])||scrub_active;
 wire dirty_lo_we=(dirty_update&&cpu_be[0])||scrub_active;
 always_ff @(posedge clk) begin
  rst_prev<=rst;
  if(rst && !rst_prev)frame_epoch<=epoch_next;
  else if(!rst && frame_start&&!warm_rst)frame_epoch<=epoch_next;
  dirty_hi_raw<=dirty_hi_epoch[dirty_read_addr];
  dirty_lo_raw<=dirty_lo_epoch[dirty_read_addr];
  // Forward only the coincident write/read word. BRAM reads are unconditional.
  write_through_hi<=dirty_update && cpu_be[1] && (cpu_addr==dirty_read_addr);
  write_through_lo<=dirty_update && cpu_be[0] && (cpu_addr==dirty_read_addr);
  write_through_epoch<=frame_epoch;
  // A single write address and one synchronous read register per RAM.
  // Quartus17 M10K may not infer a BRAM when alternative dynamic
  // write addresses appear in separate procedural assignments.
  if(dirty_hi_we)dirty_hi_epoch[dirty_write_addr]<=dirty_write_val;
  if(dirty_lo_we)dirty_lo_epoch[dirty_write_addr]<=dirty_write_val;
 end
 wire [15:0] clone_value=held?held_word:source_word;
 always_ff @(posedge clk) begin
  if(accepted_cpu_we)begin
   if(write_bank)begin
    if(cpu_be[1])b1hi[cpu_addr]<=cpu_data[15:8];
    if(cpu_be[0])b1lo[cpu_addr]<=cpu_data[7:0];
   end else begin
    if(cpu_be[1])b0hi[cpu_addr]<=cpu_data[15:8];
    if(cpu_be[0])b0lo[cpu_addr]<=cpu_data[7:0];
   end
  end else if(clone_hi||clone_lo)begin
   if(write_bank)begin
    if(clone_hi)b1hi[idx]<=clone_value[15:8];
    if(clone_lo)b1lo[idx]<=clone_value[7:0];
   end else begin
    if(clone_hi)b0hi[idx]<=clone_value[15:8];
    if(clone_lo)b0lo[idx]<=clone_value[7:0];
   end
  end
 end
 always_ff @(posedge clk)begin
  if(rst)begin
   state<=IDLE;write_bank<=1'b0;render_bank<=1'b0;
   render_valid<=1'b0;
   idx<=0;clone_addr<=0;held<=0;held_word<=0;
  end else if(frame_start&&!warm_rst)begin
   // This edge's CPU write is included in the bank being frozen:
   // all accepted writes AFTER this edge target the other bank.
   render_bank<=write_bank;write_bank<=~write_bank;
   render_valid<=1'b1;
   idx<=0;clone_addr<=0;held<=0;state<=PRIME;
  end else begin
   case(state)
    IDLE:begin end
    PRIME:begin clone_addr<=12'd1;state<=COPY;end
    COPY:begin
     if(accepted_cpu_we)begin
      if(!held)begin held_word<=source_word;held<=1'b1;end
     end else begin
      held<=0;
      // Skipped dirty words retain the CPU write and are NEVER
      // overwritten with an older frozen-bank word.
      if(idx==12'hfff)state<=IDLE;
      else begin idx<=idx+1'b1;clone_addr<=idx+12'd2;end
     end
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
