// P001 isolated APF register + CDC for the original Japanese WBML jukebox.
// Register 0xF9100014 bit0=on, bits5:1=track (0..20), all other bits ignored.
// Host shadow is coherent APF RMW readback. Latest valid state coalesced in one
// bundled-data mailbox; reset/ready/fault/identity loss clears all pending writes.
module pocket_apf_wbml_jukebox_bridge #(
 parameter [31:0] CONTROL_ADDR=32'hf9100014,
                  TRACK_A_ADDR=32'hf9100018, TRACK_B_ADDR=32'hf910001c
)(
 input wire host_clk,sys_clk,epoch_reset,
 input wire host_fault,sys_fault,session_ready,
 input wire [1:0] wbml_variant,
 input wire bridge_rd,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 input wire jukebox_busy,
 output wire bridge_hit,output wire [31:0] bridge_rd_data,
 output wire eligible_host,music_allowed,jukebox_on,pause_request,
 output wire [4:0] selected_track,
 output wire [7:0] jukebox_id
);
 reg host_block=0,sys_block=0;
 always @(posedge host_clk or posedge epoch_reset)
  if(epoch_reset)host_block<=0;else if(host_fault)host_block<=1;
 always @(posedge sys_clk or posedge epoch_reset)
  if(epoch_reset)sys_block<=0;else if(sys_fault)sys_block<=1;
 wire authorized=session_ready&&(wbml_variant==2'd1);
 wire flush=epoch_reset||host_fault||sys_fault||host_block||sys_block||!authorized;
 wire host_reset,sys_reset;
 pocket_reset_release hr(.clk(host_clk),.assert_reset(flush),.local_reset(host_reset));
 pocket_reset_release sr(.clk(sys_clk),.assert_reset(flush),.local_reset(sys_reset));
 assign eligible_host=!flush&&!host_reset;
 reg [5:0] shadow=0,sent=0;
 wire tx_ready,rx_valid;
 wire signed [15:0] rx_unused,rx_word;
 wire tx_valid=eligible_host&&(shadow!=sent);
 wire ctrl_hit=bridge_addr==CONTROL_ADDR;
 wire track_a_hit=bridge_addr==TRACK_A_ADDR;
 wire track_b_hit=bridge_addr==TRACK_B_ADDR;
 assign bridge_hit=ctrl_hit||track_a_hit||track_b_hit;
 // APF lists each allow only 16 options. 0xff indicates selection belongs
 // to the other list (or no eligible session) and never changes shadow.
 assign bridge_rd_data=ctrl_hit?{26'd0,eligible_host?shadow:6'd0}:
   track_a_hit?(eligible_host&&shadow[5:1]<=14?{27'd0,shadow[5:1]}:32'hff):
   track_b_hit?(eligible_host&&shadow[5:1]>=15?{27'd0,shadow[5:1]}:32'hff):32'd0;
 always @(posedge host_clk or posedge flush)begin
  if(flush)begin shadow<=0;sent<=0;end
  else if(host_reset)begin shadow<=0;sent<=0;end
  else begin
   if(eligible_host&&bridge_wr&&bridge_hit)begin
    if(ctrl_hit)begin
     if(bridge_data[5:1]<=20)shadow<=bridge_data[5:0];
     else if(!bridge_data[0])shadow[0]<=0; // invalid track never prevents stopping
    end else if((track_a_hit&&bridge_data<=14)||
                (track_b_hit&&bridge_data>=15&&bridge_data<=20))
     shadow[5:1]<=bridge_data[4:0];
   end
   if(tx_valid&&tx_ready)sent<=shadow;
  end
 end
 pocket_stereo_mailbox option_mailbox(
  .src_clk(host_clk),.dst_clk(sys_clk),.reset(flush),
  .src_valid(tx_valid),.src_ready(tx_ready),.src_left(16'd0),.src_right({10'd0,shadow}),
  .dst_ready(1'b1),.dst_valid(rx_valid),.dst_left(rx_unused),.dst_right(rx_word)
 );
 // Local feature reset must NEVER reset ordinary game's sound path when ineligible.
 // Existing board reset controls the actual sound, same as B24; feature sound_reset unused.
 pocket_wbml_jukebox_control control(
  .clk(sys_clk),.reset(sys_reset||flush),.session_start(epoch_reset),.session_ready(session_ready),
  .transport_fault(flush),.wbml_variant(wbml_variant),.option_write(rx_valid&&!sys_reset&&!flush),
  .requested_on(rx_word[0]),.requested_track(rx_word[5:1]),.jukebox_busy(jukebox_busy),
  .music_allowed(music_allowed),.jukebox_on(jukebox_on),.pause_request(pause_request),
  .sound_reset(),.selected_track(selected_track),.jukebox_id(jukebox_id)
 );
endmodule

