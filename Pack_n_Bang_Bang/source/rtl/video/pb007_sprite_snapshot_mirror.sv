// SPDX-License-Identifier: GPL-3.0-only
// PB007 independent PROTOTYPE, not integrated into production/D007/D008.
// Exact raw sprite RAM snapshot at accepted capture edge. CPU live RAM is
// never stalled. Mirror tracks writes except while frozen for parser.
// After parse, live synchronous read port resynchronizes 4096 words,
// while CPU also writes the mirror through separate byte-wide port A.
// On copy-read OR copy-commit same-physical-word collision, retry that word.
// No vendor read-during-write or dual-write collision result is consumed.
`timescale 1ns/1ps
module pb007_sprite_snapshot_mirror (
 input wire clk,rst,initialized,
 input wire cpu_write,
 input wire [11:0] cpu_word,
 input wire [15:0] cpu_data,
 input wire cpu_uds,cpu_lds,
 input wire capture_start,parse_done,
 input wire [11:0] parser_word,
 output wire [15:0] parser_data,
 output wire capture_ready,capture_accept,frozen,sync_busy,
 output wire [11:0] live_video_word,
 input wire [15:0] live_video_data,
 // prototype telemetry; not intended to dictate production debug cost
 output reg [12:0] committed_words,
 output reg [15:0] retry_cycles
);
 localparam [1:0] TRACK=0,FROZEN=1,SYNC=2;
 reg [1:0] state;
 reg coherent;
 reg pending_valid,pending_read_collision;
 reg [11:0] pending_word;
 wire same_pending_write=cpu_write&&(cpu_word==pending_word);
 wire copy_commit=(state==SYNC)&&pending_valid&&!pending_read_collision&&!same_pending_write&&!rst&&initialized;
 wire final_commit=copy_commit&&(pending_word==12'hfff);
 wire [11:0] issue_word=!pending_valid?12'd0:(copy_commit?(pending_word+12'd1):pending_word);
 wire copy_issue=(state==SYNC)&&!final_commit&&!rst&&initialized;
 assign live_video_word=copy_issue?issue_word:12'd0;
 assign capture_ready=(state==TRACK)&&coherent&&initialized&&!rst;
 assign capture_accept=capture_start&&capture_ready;
 assign frozen=(state==FROZEN);
 assign sync_busy=(state==SYNC);
 // At exact capture edge CPU still writes live RAM, but not mirror.
 // During initialization both memories receive the SAME clear writes.
 wire mirror_cpu_we=cpu_write&&!rst&&(!initialized||state!=FROZEN)&&!capture_accept;
 // Explicit on-chip true dual-port RAM; two independent byte-write lanes.
 // Port A tracks CPU writes. Port B either writes a collision-free copy or
 // reads a frozen snapshot. No simultaneous same-address write/read is used.
 wire mirror_read = (state==FROZEN||capture_accept)&&!rst&&!copy_commit;
 wire [11:0] mirror_b_addr = copy_commit ? pending_word : parser_word;
 wire [7:0] parser_hi_q, parser_lo_q;
   altsyncram #(
     .operation_mode("BIDIR_DUAL_PORT"), .ram_block_type("M10K"),
     .intended_device_family("Cyclone V"), .width_a(8), .width_b(8),
     .widthad_a(12), .widthad_b(12), .numwords_a(4096), .numwords_b(4096),
     .width_byteena_a(1), .width_byteena_b(1),
     .address_reg_b("CLOCK0"), .indata_reg_b("CLOCK0"),
     .wrcontrol_wraddress_reg_b("CLOCK0"), .rdcontrol_reg_b("CLOCK0"),
     .byteena_reg_b("CLOCK0"), .outdata_reg_a("UNREGISTERED"),
     .outdata_reg_b("UNREGISTERED"), .read_during_write_mode_mixed_ports("DONT_CARE"),
     .power_up_uninitialized("TRUE"), .implement_in_les("OFF")
   ) ram_lo (
     .clock0(clk),


     .address_a(cpu_word), .address_b(mirror_b_addr),
     .data_a(cpu_data[7:0]), .data_b(live_video_data[7:0]),

     .wren_a(mirror_cpu_we && cpu_lds),
     .wren_b(copy_commit), .rden_a(1'b0), .rden_b(mirror_read),
     .q_a(), .q_b(parser_lo_q), .eccstatus()
   );
   altsyncram #(
     .operation_mode("BIDIR_DUAL_PORT"), .ram_block_type("M10K"),
     .intended_device_family("Cyclone V"), .width_a(8), .width_b(8),
     .widthad_a(12), .widthad_b(12), .numwords_a(4096), .numwords_b(4096),
     .width_byteena_a(1), .width_byteena_b(1),
     .address_reg_b("CLOCK0"), .indata_reg_b("CLOCK0"),
     .wrcontrol_wraddress_reg_b("CLOCK0"), .rdcontrol_reg_b("CLOCK0"),
     .byteena_reg_b("CLOCK0"), .outdata_reg_a("UNREGISTERED"),
     .outdata_reg_b("UNREGISTERED"), .read_during_write_mode_mixed_ports("DONT_CARE"),
     .power_up_uninitialized("TRUE"), .implement_in_les("OFF")
   ) ram_hi (
     .clock0(clk),


     .address_a(cpu_word), .address_b(mirror_b_addr),
     .data_a(cpu_data[15:8]), .data_b(live_video_data[15:8]),

     .wren_a(mirror_cpu_we && cpu_uds),
     .wren_b(copy_commit), .rden_a(1'b0), .rden_b(mirror_read),
     .q_a(), .q_b(parser_hi_q), .eccstatus()
   );
 assign parser_data={parser_hi_q,parser_lo_q};
 always @(posedge clk) begin
   if(rst||!initialized)begin
     state<=TRACK;coherent<=0;pending_valid<=0;pending_read_collision<=0;
     pending_word<=0;committed_words<=0;retry_cycles<=0;
   end else case(state)
     TRACK: begin
       // The live wrapper's initialized flag means full address-by-address
       // reset clear completed; the mirror tracked all of those writes.
       coherent<=1;
       if(capture_accept)begin
         state<=FROZEN;coherent<=0;
         committed_words<=0;retry_cycles<=0;
       end
     end
     FROZEN: if(parse_done)begin
       state<=SYNC;pending_valid<=0;pending_read_collision<=0;pending_word<=0;
     end
     SYNC: begin
       if(copy_commit)committed_words<=committed_words+13'd1;
       // failed pending writeback may be because read data was ambiguous,
       // or because current CPU mirror write owns the same word address.
       if(pending_valid&&!copy_commit)retry_cycles<=retry_cycles+16'd1;
       if(final_commit)begin
         state<=TRACK;coherent<=1;pending_valid<=0;pending_read_collision<=0;
       end else begin
         // Successful commit pipelines next live read. Failed commit
         // repeats pending address; no dropped or advanced word.
         pending_valid<=1;pending_word<=issue_word;
         pending_read_collision<=cpu_write&&(cpu_word==issue_word);
       end
     end
     default:begin state<=TRACK;coherent<=0;pending_valid<=0;end
   endcase
 end
endmodule
