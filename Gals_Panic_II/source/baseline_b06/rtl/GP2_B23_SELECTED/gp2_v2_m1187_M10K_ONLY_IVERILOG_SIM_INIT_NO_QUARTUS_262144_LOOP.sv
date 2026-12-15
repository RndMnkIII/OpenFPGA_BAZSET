// GP2V2 M1150: Quartus17 M10K inference repair, one write-port per
// 262144bit validity/pen bank; SAME two-bank reset-safe epoch semantics.
// SOURCE ONLY. Selected M1131 native MAP not yet proof of M1150 fitting.
// M1088 soft-reset-safe active-bank RAM selector; no added M10K bits.
// M1078 18-bit Cyclone V MIF-backed bitmap initialization SOURCE ONLY.
// GP2V2 M1050 INDEXED LAST-WRITE-WINS DIRTY-RESCAN EXPERIMENT.
// Originally M1047: same RAM bits, additional dirty flag and scan counter.
// Late writes DURING a scan trigger another full scan once the prior pass
// completes; final bitmap reflects last writes even if earlier scan missed
// that address. Repeated pixel writes never allocate another RAM entry.
// A write AFTER replay_done remains unsafe: the real MCU may already reply.
// No board HLE/C000 timing or external SDRAM signoff here.
// Fixed BG15 full 0x400000..0x4fffff exact 19-bit word index; no hashing.
// Every accepted full pixel overwrites the previous pixel value at SAME
// framebuffer address; duplicate writes DO NOT consume more capacity.
// 3 independently M10K-inferred 1-bit RAMs (valid0, valid1, pen).
// The two valid banks alternate by picture, background-clear old bank.
// Requires task/A6 provenance and CPU post-merge 16-bit ACKed pixels from
// separate M1040/M598; this module does not fake any CPU ack or HLE reply.
// IMPORTANT not release-ready: fail-closed if next picture arrives before
// inactive bank scrub completes, or if writes occur during a scan.
// Scan MUST start after real CPU task completion, not merely A6 validated.
// This is a feasibility/behavior test only, not selected into the RBF.
`timescale 1ns/1ps

module gp2_v2_m1047_indexed_latest_pixel #(
 parameter integer INDEX_BITS=16
)(
 input wire clk,reset,active,
 input wire new_picture,
 input wire accepted_pixel,
 input wire[INDEX_BITS-1:0] accepted_word_index,
 input wire pixel_present,
 input wire start_scan,
 output reg unsafe=0,
 output reg scrub_busy=0,
 output reg active_bank=0,
 output reg replay_valid=0,
 output reg[INDEX_BITS-1:0] replay_word_index=0,
 output reg replay_pixel_present=0,
 output reg replay_done=0,
 output reg[31:0] total_accepted_writes=0,
 output reg[31:0] total_replay_emitted=0,
 output reg[15:0] extra_scan_passes=0
);
localparam integer DEPTH=1<<INDEX_BITS;
localparam[2:0] SC_IDLE=0,SC_READ=1,SC_CHECK=2,
                SC_EMIT=3,SC_GAP=4,SC_DONE=5;
(* ramstyle="M10K", ram_init_file="rtl/GP2_B23_SELECTED/gp2_m2359_zero_init_65536.mif" *) reg valid0[0:DEPTH-1];
(* ramstyle="M10K", ram_init_file="rtl/GP2_B23_SELECTED/gp2_m2359_zero_init_65536.mif" *) reg valid1[0:DEPTH-1];
(* ramstyle="M10K", ram_init_file="rtl/GP2_B23_SELECTED/gp2_m2359_zero_init_65536.mif" *) reg pen[0:DEPTH-1];
// M1187 native Quartus17 Error10106 verified: Quartus did NOT
// define "SYNTHESIS" for the old `ifndef SYNTHESIS simulation guard.
// The 262144-iteration initial loop reached the Quartus elaborator,
// above its hard 5000 iteration limit. __ICARUS__ is a verified
// built-in macro for Icarus tests but NOT for native Quartus synthesis.
// RAM power-on data still comes from unchanged .mif attributes.
`ifdef __ICARUS__
integer init_idx;
initial begin
 for(init_idx=0;init_idx<DEPTH;init_idx=init_idx+1)begin
  valid0[init_idx]=0;valid1[init_idx]=0;pen[init_idx]=0;
 end
end
`endif
reg scrub_bank=0;
reg[INDEX_BITS-1:0] scrub_addr=0;
reg[2:0] scan_state=SC_IDLE;
reg[INDEX_BITS-1:0] scan_addr=0,rd_addr=0;
reg rd_valid=0,rd_pen=0;
reg rescan_needed=0;
wire scan_live=(scan_state!=SC_IDLE && scan_state!=SC_DONE);
// M1150: one actual synchronously clocked WRITE PORT per SRAM array.
// Quartus 17 (10999) couldn't infer M1088 multiple scattered procedural
// writes to valid0; these explicit EN/ADDR/DATA muxes preserve timing.
// The set bank is always the current live bank (or NEXT live bank on
// new_picture); background scrub only targets the discarded other bank.
// Power-on MIF initializes all 3 banks; NO asynchronous RAM reset.
wire scrub_do=scrub_busy && (reset || !active || !new_picture);
wire set_do=(!reset && active && accepted_pixel);
wire set_bank=new_picture ? ~active_bank : active_bank;
wire valid0_set=set_do && !set_bank;
wire valid1_set=set_do && set_bank;
wire valid0_clear=scrub_do && !scrub_bank;
wire valid1_clear=scrub_do && scrub_bank;
wire valid0_we=valid0_set||valid0_clear;
wire valid1_we=valid1_set||valid1_clear;
wire[INDEX_BITS-1:0]valid0_wa=valid0_set ? accepted_word_index : scrub_addr;
wire[INDEX_BITS-1:0]valid1_wa=valid1_set ? accepted_word_index : scrub_addr;
wire valid0_wd=valid0_set;
wire valid1_wd=valid1_set;
// Synthesis sees precisely ONE independent 1R1W write per bit RAM.
// Pen is independent shared data, only updated by accepted pixel.
always @(posedge clk)begin
 if(valid0_we)valid0[valid0_wa]<=valid0_wd;
 if(valid1_we)valid1[valid1_wa]<=valid1_wd;
 if(set_do)pen[accepted_word_index]<=pixel_present;
end
always @(posedge clk)begin
 replay_valid<=0;
 if(reset||!active)begin
  unsafe<=0;
  // MEMORY CONTENTS SURVIVE USER SOFT RESET. Unlike the old M1078,
  // do not set active_bank=0: that would select a DIRTY bank1 for the
  // next picture and silently replay stale prior valid pixels.
  // Selector and scrub_bank retain their exact real bank identity.
  // Continue an in-progress OLD-bank clear even through reset/inactive;
  // never release its ready indication before it finishes.
  if(scrub_busy)begin
   if(scrub_addr=={INDEX_BITS{1'b1}})begin
    scrub_busy<=0;scrub_addr<=0;
   end else scrub_addr<=scrub_addr+1'b1;
  end
  scan_addr<=0;rd_addr<=0;rd_valid<=0;rd_pen<=0;
  scan_state<=SC_IDLE;replay_done<=0;rescan_needed<=0;
  extra_scan_passes<=0;
  replay_word_index<=0;replay_pixel_present<=0;
  total_accepted_writes<=0;total_replay_emitted<=0;
  // RAMs are FPGA power-on initialized; normal new_picture scrubs old bank.
 end else begin
  // Clearing the discarded bank is independent from writing the live bank.
  // Do not claim readiness for arbitrary immediate back-to-back pictures.
  if(scrub_busy && !new_picture)begin
   if(scrub_addr=={INDEX_BITS{1'b1}})begin
    scrub_busy<=0;scrub_addr<=0;
   end else scrub_addr<=scrub_addr+1'b1;
  end
  if(new_picture)begin
   unsafe<=scrub_busy; // Fresh epoch may recover only after inactive bank scrub finished.
   active_bank<=~active_bank;
   scrub_bank<=active_bank;
   scrub_busy<=1;
   scrub_addr<=0;
   scan_state<=SC_IDLE;replay_done<=0;replay_valid<=0;
   rescan_needed<=0;extra_scan_passes<=0;
   scan_addr<=0;total_replay_emitted<=0;
   total_accepted_writes<=0;
   // An ACK on the exact new-picture clock belongs to NEW bank.
   if(accepted_pixel)begin
    total_accepted_writes<=1;
   end
  end else begin
   if(accepted_pixel)begin
    // During scanning, a late write to an already scanned address
    // might be missed. Do not publish a success in that case.
    if(scan_live)rescan_needed<=1;
    if(scan_state==SC_DONE)begin
     rescan_needed<=1;
     if(replay_done)unsafe<=1;
    end
    if(total_accepted_writes!=32'hffffffff)
     total_accepted_writes<=total_accepted_writes+1'b1;
   end
   case(scan_state)
    SC_IDLE:if(start_scan)begin
     scan_addr<=0;replay_done<=0;
     scan_state<=SC_READ;total_replay_emitted<=0;
    end
    SC_READ:begin
     rd_addr<=scan_addr;
     rd_valid<=active_bank ? valid1[scan_addr]:valid0[scan_addr];
     rd_pen<=pen[scan_addr];
     scan_state<=SC_CHECK;
    end
    SC_CHECK:begin
     if(rd_valid)scan_state<=SC_EMIT;
     else if(scan_addr=={INDEX_BITS{1'b1}})scan_state<=SC_DONE;
     else begin scan_addr<=scan_addr+1'b1;scan_state<=SC_READ;end
    end
    SC_EMIT:begin
     replay_valid<=1;
     replay_word_index<=rd_addr;
     replay_pixel_present<=rd_pen;
     if(total_replay_emitted!=32'hffffffff)
      total_replay_emitted<=total_replay_emitted+1'b1;
     scan_state<=SC_GAP;
    end
    SC_GAP:begin
     if(scan_addr=={INDEX_BITS{1'b1}})scan_state<=SC_DONE;
     else begin scan_addr<=scan_addr+1'b1;scan_state<=SC_READ;end
    end
    SC_DONE:begin
     if(rescan_needed||accepted_pixel)begin
      // An accepted pixel may have changed an address already scanned.
      // Emit another complete pass before calling the bitmap stable.
      // The consumer's existing M451 set/clear is idempotent, so final
      // contents after a quiescent pass are last-write-wins.
      rescan_needed<=0;
      replay_done<=0;scan_addr<=0;scan_state<=SC_READ;
      if(extra_scan_passes!=16'hffff)
       extra_scan_passes<=extra_scan_passes+1'b1;
     end else replay_done<=1;
    end
    default:scan_state<=SC_IDLE;
   endcase
  end
 end
end
endmodule
