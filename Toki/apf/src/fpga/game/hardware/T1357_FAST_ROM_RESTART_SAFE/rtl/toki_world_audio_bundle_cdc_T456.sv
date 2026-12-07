// T456 - experimental coherent multi-bit stereo/audio control 60 MHz
// World game -> independent MiSTer audio clock 24.58 MHz.
// Two-stage synchronized req/ack; multibit held data stable until ack.
// No production Toki core changed; no blanket clock SDC waiver.
module toki_world_audio_bundle_cdc_T456 #(parameter integer WIDTH=42)(
input wire clk_game,clk_audio,reset_game,reset_audio,
input wire [WIDTH-1:0] game_payload,
// Preserve destination-coherent registers at the AUDIO clock edge.
(* preserve, altera_attribute="-name PRESERVE_REGISTER ON" *)
output reg [WIDTH-1:0] audio_payload={WIDTH{1'b0}},
output reg audio_payload_valid=1'b0
);
(* preserve, altera_attribute="-name PRESERVE_REGISTER ON" *)
reg [WIDTH-1:0] stable_payload={WIDTH{1'b0}};
// T531: Force a separate AUDIO clock capture stage. The control
// req_sync is two-flop synchronized; source holds stable_payload until
// ack_toggle returns. Add a physically preserved audio domain staging
// register BEFORE audio_payload, and acknowledge only after promotion.
(* preserve, altera_attribute="-name PRESERVE_REGISTER ON" *)
reg [WIDTH-1:0] t531_audio_stage={WIDTH{1'b0}};
(* preserve, altera_attribute="-name PRESERVE_REGISTER ON" *)
reg t531_stage_pending=1'b0;
(* preserve *) reg req_toggle=1'b0,ack_toggle=1'b0;
(* ASYNC_REG="TRUE", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
 reg ack_meta=1'b0,ack_sync=1'b0;
(* ASYNC_REG="TRUE", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
 reg req_meta=1'b0,req_sync=1'b0;
always @(posedge clk_game)begin
 if(reset_game)begin
  stable_payload<={WIDTH{1'b0}};req_toggle<=0;ack_meta<=0;ack_sync<=0;
 end else begin
  ack_meta<=ack_toggle;ack_sync<=ack_meta;
  if(req_toggle==ack_sync && game_payload!=stable_payload)begin
   stable_payload<=game_payload;
   req_toggle<=~req_toggle;
  end
 end
end
always @(posedge clk_audio)begin
 if(reset_audio)begin
  req_meta<=0;req_sync<=0;ack_toggle<=0;
  audio_payload<={WIDTH{1'b0}};
  t531_audio_stage<={WIDTH{1'b0}};
  t531_stage_pending<=1'b0;
  audio_payload_valid<=0;
 end else begin
  req_meta<=req_toggle;req_sync<=req_meta;
  audio_payload_valid<=0;
  if(t531_stage_pending)begin
   // All final audio side arithmetic must be fed by this second
   // AUDIO clock registered value, never combinational source data.
   audio_payload<=t531_audio_stage;
   audio_payload_valid<=1;
   ack_toggle<=req_sync;
   t531_stage_pending<=1'b0;
  end else if(req_sync!=ack_toggle)begin
   t531_audio_stage<=stable_payload;
   t531_stage_pending<=1'b1;
  end
 end
end
endmodule
