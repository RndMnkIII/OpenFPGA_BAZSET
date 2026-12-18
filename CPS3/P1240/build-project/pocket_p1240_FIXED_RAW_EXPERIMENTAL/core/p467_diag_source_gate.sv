// Preserve identity and completed observations when runtime terminal occurs.
// This module is passive; no output participates in game or reset control.
module p467_diag_source_gate(
 input logic clk,rst,enable,recording,identity_verified,
 input logic selection_active,pcm_active_source,shadow_active_source,game_running,terminal,
 output logic capture_ts,
 output wire monitor_ts,selection_valid,pcm_valid,shadow_valid
);
 wire pause_after_verified_start=recording&&capture_ts&&(!game_running||terminal);
 assign monitor_ts=recording?capture_ts:identity_verified;
 assign selection_valid=selection_active||pause_after_verified_start;
 assign pcm_valid=pcm_active_source||pause_after_verified_start;
 assign shadow_valid=shadow_active_source||pause_after_verified_start;
 initial capture_ts=0;
 // Retain the sealed report's selector through reset. Only a new START
 // may change it, and host must have consumed the prior seal to START.
 always_ff @(posedge clk)begin
  if(!rst&&enable&&!recording)capture_ts<=identity_verified;
 end
endmodule
