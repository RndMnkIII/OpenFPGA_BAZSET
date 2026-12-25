// SPDX-License-Identifier: GPL-3.0-or-later
// P059 source-only CPU ROM cache prototype. P058 narrow bridge remains intact
// for all other clients. One-granule fast L0, direct-mapped BRAM-backed L1.
// Immutable ROM only: never attach to CPU-writable SDRAM or download writer.
// req pulse or held through response; addr stable until valid, one outstanding.
module seta_cpu_rom_cache #(
 parameter integer INDEX_BITS=9  // 512 lines default; 256 tested too
)(
 input logic clk, reset, inval,
 input logic req, input logic [25:0] addr,
 output logic valid, output logic [15:0] data,
 output logic g_req, output logic [25:0] g_addr,
 input logic g_valid, input logic [63:0] g_data
);
 localparam integer LINES=1<<INDEX_BITS;
 localparam integer TAG_BITS=23-INDEX_BITS;
 localparam integer REC_BITS=TAG_BITS+64;
 typedef enum logic [2:0] {B_IDLE,B_LOOKUP,B_WAIT,B_HIT,B_DRAIN} state_t;
 state_t state;
 logic [63:0] l0_data;
 logic [22:0] l0_tag, inflight;
 logic l0_valid, no_fill;
 logic [1:0] word_sel;
 wire [22:0] tag=addr[25:3];
 wire [INDEX_BITS-1:0] index_in=tag[INDEX_BITS-1:0];
 wire [INDEX_BITS-1:0] index_pending=inflight[INDEX_BITS-1:0];
 wire l0_hit=l0_valid && (tag==l0_tag) && !inval;
 // Sidecar validity reset/inval only, not the inferred RAM payload. 512 bits
 // worst-case; full tag includes every non-indexed address bit (no aliases).
 (* ramstyle="M10K" *) logic [REC_BITS-1:0] l1 [0:LINES-1];
 logic [REC_BITS-1:0] l1_q;
 logic [LINES-1:0] l1_valid;
 logic l1_valid_q;
 wire l1_hit=l1_valid_q && l1_q[REC_BITS-1:64]==inflight[22:INDEX_BITS]
                        && !inval && !no_fill;
 wire l1_read=(state==B_IDLE) && req && !l0_hit && !reset && !inval;
 wire fill=(state==B_WAIT) && g_valid && !inval && !no_fill && !reset;
 // Registered synchronous address/data read, unreset payload, separate write.
 always_ff @(posedge clk) begin
  if(l1_read) l1_q<=l1[index_in];
  if(fill) l1[index_pending]<={inflight[22:INDEX_BITS],g_data};
 end
 always_ff @(posedge clk or posedge reset) begin
  if(reset) begin l1_valid<='0; l1_valid_q<=1'b0; end
  else if(inval) begin l1_valid<='0; l1_valid_q<=1'b0; end
  else begin
   if(l1_read) l1_valid_q<=l1_valid[index_in];
   if(fill) l1_valid[index_pending]<=1'b1;
  end
 end
 assign g_addr={inflight,3'b0};
 assign g_req=(state==B_WAIT) && !reset;
 assign valid=!reset && (((state==B_HIT) && !inval) ||
                          ((state==B_WAIT) && g_valid));
 wire [63:0] selected=(state==B_HIT)?l0_data:g_data;
 assign data=selected[16*word_sel+:16];
 always_ff @(posedge clk or posedge reset) begin
  if(reset) begin
   state<=B_IDLE; l0_valid<=1'b0; inflight<='0; word_sel<='0;
   no_fill<=1'b0;
  end else begin
   if(inval) begin
    l0_valid<=1'b0;
    // A disappearing invalidate during a pending read cannot allow stale fill.
    if(state!=B_IDLE) no_fill<=1'b1;
   end
   case(state)
    B_IDLE: if(req) begin
     inflight<=tag; word_sel<=addr[2:1]; no_fill<=inval;
     if(l0_hit) state<=B_HIT;
     else if(inval) state<=B_WAIT;
     else state<=B_LOOKUP;
    end
    B_LOOKUP: if(l1_hit) begin
     // Keep BRAM tag comparison off consumer data path: promote to L0.
     l0_data<=l1_q[63:0]; l0_tag<=inflight; l0_valid<=1'b1;
     state<=B_HIT;
    end else state<=B_WAIT;
    B_WAIT: if(g_valid) begin
     if(fill) begin
      l0_data<=g_data; l0_tag<=inflight; l0_valid<=1'b1;
     end
     // Pulse contract as P058; additionally tolerate held-through-done req.
     if(req) state<=B_DRAIN; else state<=B_IDLE;
    end
    B_HIT: if(inval) state<=B_WAIT;
           else state<=B_DRAIN;
    B_DRAIN: if(!req) state<=B_IDLE;
    default: state<=B_IDLE;
   endcase
  end
 end
endmodule
