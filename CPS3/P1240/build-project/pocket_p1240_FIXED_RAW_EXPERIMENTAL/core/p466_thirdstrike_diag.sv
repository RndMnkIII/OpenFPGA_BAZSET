// Passive sys-clock telemetry for qualified raw 3S v2 only.
// Match p373_recorder enable/recording boundaries; hold sealed until next start.
// valid_sources [3:0] = prefill, selection, shadow, PCM (independent).
module p466_thirdstrike_diag(
 input logic clk,rst,enable,recording,game_running,thirdstrike,
 input logic [3:0] valid_sources,input logic prefill_enabled,select_locked,profile_valid,
 input logic [1:0] profile_id,
 input logic prefill_start,prefill_complete,prefill_abort,prefill_late,
 input logic fill_ack,input logic [15:0] fill_ack_bytes,
 input logic [10:0] shadow_used,input logic shadow_overflow,
 input logic pcm_deadline_miss,pcm_active,pcm_done,pcm_fault,runtime_fault,
 output logic [31:0] pf_bytes,pf_counts,shadow_audio,
 output logic [23:0] profile_audio
);
 logic [15:0] pcm_age;
 // Public telemetry is retained through diagnostic source reset; START
 // initializes all bits, and power-up values are never committed invalid.
 initial begin pf_bytes=0;pf_counts=0;shadow_audio=0;profile_audio=0;end
 wire [31:0] wide_sum={1'b0,pf_bytes[30:0]}+{16'b0,fill_ack_bytes};
 function automatic [7:0] sat8(input [7:0] n);
  sat8=(&n)?n:n+1'b1;
 endfunction
 function automatic [15:0] sat16(input [15:0] n);
  sat16=(&n)?n:n+1'b1;
 endfunction
 always_ff @(posedge clk)begin
  if(rst)begin pcm_age<=0;end
  else if(enable&&!recording)begin
   pf_bytes<=thirdstrike?{(valid_sources[3]&&prefill_enabled),31'b0}:0;
   pf_counts<=0;pcm_age<=0;
   shadow_audio<=thirdstrike?{16'b0,shadow_used,1'b0,1'b0,profile_valid,select_locked,shadow_overflow}:0;
   profile_audio<=thirdstrike?{runtime_fault,prefill_enabled,valid_sources[0],pcm_fault,valid_sources[2],valid_sources[1],(profile_valid?profile_id:2'b0),16'b0}:0;
  end else if(enable&&recording&&thirdstrike)begin
   // Each validity bit is sticky false when its source loses meaning during capture.
   pf_bytes[31]<=pf_bytes[31]&&valid_sources[3]&&prefill_enabled;
   profile_audio[21]<=profile_audio[21]&&valid_sources[0];
   profile_audio[19]<=profile_audio[19]&&valid_sources[2];
   profile_audio[18]<=profile_audio[18]&&valid_sources[1];
   profile_audio[23]<=profile_audio[23]||runtime_fault;
   profile_audio[20]<=profile_audio[20]||pcm_fault;
   if(valid_sources[1])begin
    shadow_audio[0]<=shadow_audio[0]||shadow_overflow;
    if(shadow_used>shadow_audio[15:5])shadow_audio[15:5]<=shadow_used;
   end
   if(game_running&&valid_sources[2])begin
    shadow_audio[1]<=shadow_audio[1]||select_locked;
    if(profile_valid)begin
     if(shadow_audio[2]&&profile_audio[17:16]!=profile_id)shadow_audio[3]<=1;
     shadow_audio[2]<=1;profile_audio[17:16]<=profile_id;
    end
   end
   if(prefill_enabled&&valid_sources[3])begin
    if(fill_ack)pf_bytes[30:0]<=wide_sum[31]?31'h7fffffff:wide_sum[30:0];
    if(prefill_start)pf_counts[7:0]<=sat8(pf_counts[7:0]);
    if(prefill_complete)pf_counts[15:8]<=sat8(pf_counts[15:8]);
    if(prefill_abort)pf_counts[23:16]<=sat8(pf_counts[23:16]);
    if(prefill_late)pf_counts[31:24]<=sat8(pf_counts[31:24]);
    if((fill_ack&&wide_sum[31])||(prefill_start&& &pf_counts[7:0])||
       (prefill_complete&& &pf_counts[15:8])||(prefill_abort&& &pf_counts[23:16])||
       (prefill_late&& &pf_counts[31:24]))shadow_audio[4]<=1;
   end
   if(game_running&&valid_sources[0])begin
    if(pcm_deadline_miss)begin
     shadow_audio[31:16]<=sat16(shadow_audio[31:16]);
     if(&shadow_audio[31:16])shadow_audio[4]<=1;
    end
    if(pcm_active)begin
     pcm_age<=sat16(pcm_age);
     if(pcm_age>=profile_audio[15:0])profile_audio[15:0]<=sat16(pcm_age);
     if(&pcm_age)shadow_audio[4]<=1;
    end
    if(pcm_done||!pcm_active)pcm_age<=0;
   end else pcm_age<=0;
  end
 end
endmodule

