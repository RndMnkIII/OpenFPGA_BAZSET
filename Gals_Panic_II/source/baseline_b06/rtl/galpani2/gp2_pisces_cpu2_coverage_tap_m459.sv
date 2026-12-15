// M459 SOURCE-ONLY: selected CPU2 accepted-DTACK -> M409 -> M451.
// Not selected into production U1867 files.qip. No fabricated PISCES ACK.
// A partial byte-lane pixel write is VALID only with externally proven
// post-merge 16-bit SDRAM value. Otherwise inhibit bitmap completion.
// This passive tap does not feed back into actual CPU2 DTACK or SDRAM.
module gp2_pisces_cpu2_coverage_tap_m459(
 input wire clk,reset,active,request_pending,task_param_match,
 input wire request_new_picture,
 input wire[23:0]decoded_dest_byte,
 input wire sub_as_n,sub_rw_n,sub_dtack_n,
 input wire[2:0]sub_fc,
 input wire[23:1]sub_word_addr,
 input wire[1:0]sub_byte_enable,
 input wire[15:0]sub_wdata,postmerge_word,
 input wire postmerge_valid,
 input wire cov_req,
 input wire[12:0]cov_byte_addr,
 output wire cov_ack,
 output wire[7:0]cov_data,
 output wire coverage_ready,coverage_scrubbing,
 output wire unsafe_for_reply,
 output wire lost_event,unresolved_partial_sticky,
 output wire partial_unresolved_event,
 output wire accepted_event,
 output wire[15:0]events_seen,
 output wire[15:0]accepted_pixels
);
wire raw_partial;
wire[15:0]ev_pixel;
wire ev_present;
wire cpu_data_fc=(sub_fc==3'b001 || sub_fc==3'b101);
wire sub_as_effective=sub_as_n || !cpu_data_fc;
reg partial_sticky=0;
assign unresolved_partial_sticky=partial_sticky;
gp2_bg15_mame_coverage_event_m409 event_decode(
 .clk(clk),.reset(reset),.active(active),
 .pending(request_pending),.task_param_match(task_param_match),
 .width_256(1'b1),.height_256(1'b1),
 .sub_as_n(sub_as_effective),.sub_dtack_n(sub_dtack_n),
 .sub_rw_n(sub_rw_n),.sub_word_addr(sub_word_addr),
 .decode_dest_byte(decoded_dest_byte),
 .byte_enable(sub_byte_enable),.write_data(sub_wdata),
 .merged_data(postmerge_word),.merged_valid(postmerge_valid),
 .accepted_event(accepted_event),.partial_unresolved(raw_partial),
 .coverage_pixel(ev_pixel),.pixel_present(ev_present),
 .total_covered_writes(accepted_pixels));
assign partial_unresolved_event=raw_partial;
always @(posedge clk)begin
 if(reset||!active)partial_sticky<=0;
 else if(request_new_picture)partial_sticky<=0;
 else if(raw_partial)partial_sticky<=1;
end
gp2_pisces_coverage_ram_m451 coverage_memory(
 .clk(clk),.reset(reset),.active(active),
 .clear_start(request_new_picture),
 .accepted_event(accepted_event),
 .coverage_pixel(ev_pixel),.pixel_present(ev_present),
 .clear_busy(coverage_scrubbing),.ready(coverage_ready),
 .lost_event(lost_event),.events_seen(events_seen),
 .cov_req(cov_req),.cov_byte_addr(cov_byte_addr),
 .cov_ack(cov_ack),.cov_data(cov_data));
// This is a FAIL-CLOSED no-reply condition; M431 or any replacement
// must qualify readiness with !unsafe_for_reply at every stage.
assign unsafe_for_reply=!coverage_ready||coverage_scrubbing||
                        lost_event||partial_sticky;
endmodule
