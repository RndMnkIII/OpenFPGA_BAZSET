// M1317: actual owner PANIC 1 image dest 0x4C0200 is the rightmost 256-column window.
// M1129 SOURCE ONLY: 45-bit skid register prevents false sticky overflow
// when 4096-full prebind FIFO pops and physical CPU pixel is ACKed on
// EXACT same clock. Same MAME source, original A6/UDS/LDS preservation,
// hardware M10K single-port no read/write same-address reliance.
// SOURCE ONLY, native Quartus and original ROM not yet verified.
// GP2V2 M1119 experimental 4096x45bit pre-task FIFO, no RBF signoff.
// GP2V2 M1098 PER-PHYSICAL-PACKET TASK IDENTITY BUFFER. SOURCE ONLY.
// Fixes proven M1097 old M1092 candidate mixed-A6 hang and wrong
// post-bound A6 accepted pixels. CPU ACK, original 19-bit physical BG15
// address, and per-pixel original A6 are preserved in 45-bit M10K.
// 1024 records x45 bits=46080 raw bits; compact image 786432 raw bits.
// No fabricated CPU2/SDRAM ACK or PISCES descriptor. Not a ROM trace.
// The queue can still overflow at 1025 before binding, fail-closed.
// This fixes only known source-level mistakes; not approved for RBF.
// GP2V2 M1064: private compact picture recorder. NOT FOR RBF.
// 19-bit original BG15 word source -> 1024-entry FULL-ADDRESS prebind
// FIFO (sync 21-bit BRAM) -> verified 256x256 MAME image gate ->
// 18-bit bit8-folded indexed last-write-wins 3x262144-bit RAM.
// Strictly drop prebind WRONG-A6 events only when R10 proves A6 task.
// Mixed prebind tasks / FIFO overflow / overlap fail closed. Preserve
// correct early writes while R10's seven physically ACKed reads run.
// Do not fabricate CPU2 acknowledgement, E000 reply or game progress.
// Full 256x256 M409 delta guard includes arbitrary EVEN decoder dest,
// provided the entire 256x256 rectangle fits BG15 region.
// RAM bits 786432 + 1024x21 = 807936 before RAM block packing,
// versus M1013 65536x21 = 1376256. Full native MAP/FIT required.
// This is a SOURCE-ONLY experiment, not the selected core.
//------------------------------------------------------------------
`timescale 1ns/1ps

module gp2_v2_m1064_verified_packed_picture (
 input wire clk,reset,active,new_picture,pending,
 input wire physical_ack_pixel,
 input wire[18:0] physical_word_index,
 input wire physical_present,
 input wire[23:0] physical_cpu_a6,
 input wire task_valid,task_complete,
 input wire[23:0] verified_task_a6,
 input wire[23:0] decoded_dest_byte,
 input wire consumer_ready_to_scan,
 output wire alias_request,
 output wire [23:0] alias_task,
 input wire alias_response_valid,alias_response_matches,
 input wire [23:0] alias_response_task,
 output wire known_rejected_task,
 output wire [23:0] rejected_task_a6,
 output wire incoming_may_match,
 output wire matched_write,
 output wire [23:0] matched_task,
 output wire unsafe, scrubbing,
 output wire replay_valid,
 output wire[18:0] replay_word_index,
 output wire replay_present,
 output wire replay_done,
 output wire[31:0] total_physical_writes,
 output wire[31:0] total_replay_emitted,
 output wire[15:0] scan_passes,
 output wire queue_empty,
 output wire[12:0] queue_depth,
 output wire prebind_fifo_overflow,
 output wire task_epoch_error
);
localparam integer QBITS=12,QSIZE=(1<<QBITS);
(* ramstyle="M10K" *)reg[44:0] queue_mem[0:QSIZE-1];
// queue packet: {early_flag, ACTUAL 24bit CPU2 A6 task, original 19bit BG15 address, present_bit}
reg[QBITS-1:0] wrptr=0,rdptr=0;
reg[QBITS:0] count=0;
reg[44:0] pipe_word=0;
reg pipe_valid=0;
// 45-bit lossless one-entry skid on FIFO full + simultaneous valid pop.
// No M10K read/write SAME-ADDRESS ambiguity; preserve original A6.
reg skid_valid=0;
reg[44:0] skid_word=0;
wire[44:0] raw_word={!task_valid,physical_cpu_a6,
  physical_word_index,physical_present};
reg queue_overflow=0;
// Every individually accepted pixel retains its own true A6.
reg task_epoch_bad=0;
reg[31:0]phys_write_count=0;
reg backend_started=0;
wire[18:0]source_raw=pipe_word[19:1];
wire source_pen=pipe_word[0];
wire[23:0] source_task_a6=pipe_word[43:20];
wire[18:0]word_dest=decoded_dest_byte[19:1];
wire dest_range=decoded_dest_byte>=24'h400000&&
 decoded_dest_byte<=24'h4c0200 && !decoded_dest_byte[0];
// The maximum image address uses 255 rows*512 words+255 pixels.
wire[19:0]image_last={1'b0,word_dest}+20'd130815;
wire legal_dest=task_valid&&dest_range&&image_last<20'h80000;
function automatic within_image(input[18:0]raw,input[18:0]base);
 reg[18:0]delta;
 begin
  delta=raw-base;
  within_image=(raw>=base)&&(delta<19'h20000)&&!delta[8];
 end
endfunction
wire accepted_raw=active&&pending&&physical_ack_pixel;
// Validate each contiguous task run against the proven parameter via
// actual SUB RAM reads. Stall the FIFO head while the validator is busy.
reg class_valid=0,class_matches=0;
reg [23:0] class_task=0;
wire initial_match=!class_valid&&source_task_a6==verified_task_a6;
wire class_hit=class_valid&&class_task==source_task_a6;
// A validated wrong-parameter run need not refill a drained FIFO.
// A different task or a new picture always re-enters validation.
assign known_rejected_task=active&&pending&&!new_picture&&task_valid&&class_valid&&!class_matches&&queue_empty;
assign rejected_task_a6=class_task;
wire skip_wrong=known_rejected_task&&physical_cpu_a6==class_task;
wire queue_ingress=accepted_raw&&!skip_wrong;
assign incoming_may_match=queue_ingress;
wire response_hit=alias_response_valid&&alias_response_task==source_task_a6;
wire class_known=initial_match||class_hit||response_hit;
wire class_accept=initial_match||(class_hit?class_matches:(response_hit&&alias_response_matches));
assign alias_request=active&&pending&&task_valid&&pipe_valid&&!new_picture&&!initial_match&&!class_hit;
assign alias_task=source_task_a6;
wire pipe_consume=pipe_valid&&task_valid&&class_known&&!new_picture;
wire pipe_good=pipe_consume&&!queue_overflow&&legal_dest&&class_accept&&within_image(source_raw,word_dest);
assign matched_write=pipe_good;
assign matched_task=source_task_a6;
always @(posedge clk) begin
 if(reset||!active||new_picture||!pending)begin class_valid<=0;class_matches<=0;class_task<=0;end
 else if(pipe_consume)begin class_valid<=1;class_matches<=class_accept;class_task<=source_task_a6;end
end
// Folded image addresses form a contiguous 64K interval, even for
// arbitrary even-byte origins crossing the physical 512-word row.
wire[17:0] packed_base={word_dest[18:9],word_dest[8] ? word_dest[7:0] : 8'd0};
wire[17:0] packed_absolute={source_raw[18:9],source_raw[7:0]};
wire[17:0] packed_delta=packed_absolute-packed_base;
wire[15:0] packed_input=packed_delta[15:0];
reg base_bound=0;
reg[18:0] bound_dest=0;
wire base_mismatch=base_bound&&pending&&task_valid&&bound_dest!=word_dest;
always @(posedge clk)begin
 if(reset||!active||new_picture)begin base_bound<=0;bound_dest<=0;end
 else if(pipe_good&&!base_bound)begin base_bound<=1;bound_dest<=word_dest;end
end
wire packed_write=pipe_good&&!new_picture&&!base_mismatch&&packed_delta[17:16]==0;
wire can_pop=(count!=0)&&task_valid&&!new_picture&&(!pipe_valid||pipe_consume);
// A simultaneous pop at physical FULL lets us store one new accepted
// packet in a REGISTER; never read/write the full M10K same address.
// When the RAM has a free address, advance held skid to FIFO first.
wire can_push=(skid_valid||queue_ingress)&&(count<13'd4096);
wire[44:0] push_word=skid_valid?skid_word:raw_word;
wire raw_requires_skid=queue_ingress &&
  (skid_valid || !can_push);
wire skid_capture_allowed=(!skid_valid && !can_push && can_pop) ||
  (skid_valid && can_push);
wire raw_overflow=raw_requires_skid&&!skid_capture_allowed;
wire[15:0]packed_local_output;
wire[17:0]packed_output=packed_base+{2'b0,packed_local_output};
wire backend_valid,backend_pen,backend_done,backend_unsafe;
wire backend_scrub,backend_bank;
wire[31:0]backend_accepted;
wire[31:0]backend_replay_scan;
// The subtraction's bit 8 is zero for exactly one of the two
// possible raw addresses. A borrow from the low byte determines which.
// Preserve the old recon1 fallback even for invalid/unqualified output.
wire recon_bit8=word_dest[8]^(packed_output[7:0]<word_dest[7:0]);
wire[18:0] reconstructed={packed_output[17:8],recon_bit8,packed_output[7:0]};
wire output_unambiguous=within_image(reconstructed,word_dest);
assign replay_word_index={packed_output[17:8],recon_bit8||!output_unambiguous,packed_output[7:0]};
assign replay_valid=backend_valid&&output_unambiguous&&!unsafe;
assign replay_present=backend_pen;
assign replay_done=backend_done&&!unsafe;
assign scrubbing=backend_scrub;
assign total_physical_writes=phys_write_count;
assign queue_empty=(count==0)&&!pipe_valid&&!skid_valid;
wire[12:0] queue_pending_records=count+{12'd0,skid_valid};
assign queue_depth=queue_pending_records;
// Dedicated independent sticky fault reason for tester HUD: exact FIFO
// overflow BEFORE the real task is validated, not inferred from unsafe.
assign prebind_fifo_overflow=queue_overflow;
assign task_epoch_error=task_epoch_bad;
assign total_replay_emitted=backend_replay_scan;
assign unsafe=queue_overflow||task_epoch_bad||base_mismatch||
 backend_unsafe|| (backend_valid&&!output_unambiguous);
wire scan_enable=consumer_ready_to_scan&&task_complete&&task_valid&&
 queue_empty&&!queue_ingress&&!backend_scrub&&!backend_started&&!unsafe;
gp2_v2_m1047_indexed_latest_pixel #(.INDEX_BITS(16)) packed_store (
 .clk(clk),.reset(reset),.active(active),
 .new_picture(new_picture),
 .accepted_pixel(packed_write),
 .accepted_word_index(packed_input),
 .pixel_present(source_pen),
 .start_scan(scan_enable),.unsafe(backend_unsafe),
 .scrub_busy(backend_scrub),.active_bank(backend_bank),
 .replay_valid(backend_valid),.replay_word_index(packed_local_output),
 .replay_pixel_present(backend_pen),.replay_done(backend_done),
 .total_accepted_writes(backend_accepted),
 .total_replay_emitted(backend_replay_scan),
 .extra_scan_passes(scan_passes));
always @(posedge clk)begin
 if(reset||!active||new_picture)begin
  wrptr<=0;rdptr<=0;count<=0;pipe_valid<=0;pipe_word<=0;
  skid_valid<=0;skid_word<=0;
  queue_overflow<=0;
  phys_write_count<=0;backend_started<=0;
  task_epoch_bad<=0;
  // The physical CPU write on the exact new-picture pulse is part
  // of the fresh image, never discard its first pixel.
  if(new_picture&&active&&physical_ack_pixel)begin
   queue_mem[0]<={1'b1,physical_cpu_a6,physical_word_index,physical_present};
   wrptr<=1;count<=1;
   phys_write_count<=1;
  end
 end else begin
  if(scan_enable)backend_started<=1;
  if(accepted_raw)begin
   if(phys_write_count!=32'hffffffff)
    phys_write_count<=phys_write_count+1'b1;
  end
  if(raw_overflow)queue_overflow<=1;
  if(can_push)begin
   queue_mem[wrptr]<=push_word;
   wrptr<=wrptr+1'b1;
  end
  // If RAM is full and it is popping OLD data now, a new physical
  // packet waits in skid. Then a free slot appears on next clock.
  // If skid already held an older event and that has just moved to
  // the RAM, transfer this clock's latest input into the skid.
  if(queue_ingress && raw_requires_skid && skid_capture_allowed)begin
   skid_word<=raw_word;skid_valid<=1;
  end else if(skid_valid && can_push)begin
   skid_valid<=0;
  end
  // Clocked BRAM read, one old read and one write per clock.
  // Writes during existing scan cause backend's dirty-rescan.
  if(can_pop||pipe_consume)pipe_valid<=can_pop;
  if(can_pop)begin
   pipe_word<=queue_mem[rdptr];
   rdptr<=rdptr+1'b1;
  end
  case({can_push,can_pop})
   2'b10:count<=count+1'b1;
   2'b01:count<=count-1'b1;
   default:count<=count;
  endcase
  // Every replay packet is individually checked against bound A6.
  // Wrong task writes cannot block true task completion or inflate count.
  // Any premature scan start or task cancellation must fail closed.
  if((pending && backend_started && !task_valid)||base_mismatch||(pipe_good&&packed_delta[17:16]!=0))task_epoch_bad<=1;
 end
end
endmodule
