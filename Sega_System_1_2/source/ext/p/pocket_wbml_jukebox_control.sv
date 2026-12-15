// Isolated Pocket controller for original Japan New WBML only.
// Requires exact identity guard 1, not shared A2 mode. Synchronous mask writes.
// No sound assets or ROM patches; selected cue is the original sound ROM command.
module pocket_wbml_jukebox_control(
 input wire clk,reset,session_start,session_ready,transport_fault,
 input wire [1:0] wbml_variant,
 input wire option_write,requested_on,
 input wire [4:0] requested_track,
 input wire jukebox_busy,
 output wire music_allowed,jukebox_on,pause_request,sound_reset,
 output wire [4:0] selected_track,
 output reg [7:0] jukebox_id
);
 reg on_state;
 reg [4:0] track;
 assign music_allowed=!reset&&!session_start&&session_ready&&!transport_fault&&wbml_variant==2'd1;
 assign jukebox_on=music_allowed&&on_state;
 assign selected_track=music_allowed?track:5'd0;
 assign pause_request=music_allowed&&(jukebox_on||jukebox_busy);
 assign sound_reset=reset||session_start||!session_ready||transport_fault;
 always @(posedge clk)begin
  if(!music_allowed)begin on_state<=0;track<=0;end
  else if(option_write)begin
   if(!requested_on)begin on_state<=0;if(requested_track<=20)track<=requested_track;end
   else if(requested_track<=20)begin on_state<=1;track<=requested_track;end
  end
 end
 // Extracted exact A30 top command table; no new or inferred song identifiers.
 always @* case(selected_track)
 5'd0:jukebox_id=8'h03;
 5'd1:jukebox_id=8'h21;
 5'd2:jukebox_id=8'h05;
 5'd3:jukebox_id=8'h04;
 5'd4:jukebox_id=8'h2c;
 5'd5:jukebox_id=8'h20;
 5'd6:jukebox_id=8'h2e;
 5'd7:jukebox_id=8'h31;
 5'd8:jukebox_id=8'h34;
 5'd9:jukebox_id=8'h37;
 5'd10:jukebox_id=8'h23;
 5'd11:jukebox_id=8'h08;
 5'd12:jukebox_id=8'h09;
 5'd13:jukebox_id=8'h0a;
 5'd14:jukebox_id=8'h3c;
 5'd15:jukebox_id=8'h3a;
 5'd16:jukebox_id=8'h0c;
 5'd17:jukebox_id=8'h06;
 5'd18:jukebox_id=8'h07;
 5'd19:jukebox_id=8'h0d;
 5'd20:jukebox_id=8'h24;
 default:jukebox_id=8'h03;
 endcase
endmodule

