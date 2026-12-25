// APF deferred slot discovery. Read-only boot-time scanner of the documented
// 32-entry ID/size table; independent of optional 008A runtime notifications.
// The core-side mf_datatable output is registered on CLOCK0 and simulation
// models vary; wait four uncontended HCLKs after every address/mux change.
`default_nettype none
module pr2_apf_table_scan (
    input wire hclk, reset,
    input wire ds_allcomplete,
    input wire host_table_wr,
    input wire ds_update,
    input wire diag_publish,
    input wire [31:0] table_q,
    output wire [9:0] table_addr,
    output wire scan_active,
    output reg [3:0] valid_mask,
    output reg table_valid,
    output reg snapshot_failed,
    output wire [7:0] recorder_word,
    output reg recorder_found,
    output wire [31:0] recorder_size
);
    reg complete_seen;
    reg reading_size;
    // The scanner visits only words 0..63. Store only reachable address
    // bits, a modulo-four setup delay, and the ID classification.
    reg [1:0] settle;
    reg [5:0] addr;
    assign table_addr={4'b0,addr};
    reg id_zero,id_required,id_recorder,id_hi_bad;
    reg [1:0] id_slot;
    reg [3:0] seen,bad;
    reg [19:0] locations,previous_locations;
    reg previous_full;
    reg previous_scan;
    reg [3:0] previous_mask;
    reg rec_seen,rec_bad,previous_rec_good;
    reg [5:0] rec_word,previous_rec_word,record_word;
    assign recorder_word={2'b0,record_word};
    reg rec_seen_next,rec_bad_next;
    reg [5:0] rec_word_next;
    // Only validated 0, 1024 or 1028 can reach the three size registers.
    // Preserve the exact external 32-bit bus and compare all 32 raw bits.
    reg [1:0] rec_size,rec_size_next,previous_rec_size,record_size;
    assign recorder_size={21'b0,record_size[1],7'b0,record_size[0],2'b0};

    // Whether the port mux must use table_addr when diagnostics are not writing.
    assign scan_active = complete_seen && !table_valid;

    // An all-zero pair is an unused entry. ID 0 is a real slot only when
    // its size (or a high ID-word field) is nonzero; never accept zero length.
    wire occupied = !id_zero || (table_q != 32'b0);
    wire required_id = occupied && id_required;
    wire [1:0] slot = id_slot;
    reg [31:0] expected;
    reg [3:0] seen_next,bad_next;
    reg [19:0] locations_next;
    always @* begin
        case (slot)
            2'd0: expected=32'd524288;
            2'd1: expected=32'd1081737216;
            2'd2: expected=32'd16675840;
            default: expected=32'd2560;
        endcase
        seen_next=seen;
        bad_next=bad;
        locations_next=locations;
        rec_seen_next=rec_seen;
        rec_bad_next=rec_bad;
        rec_word_next=rec_word;
        rec_size_next=rec_size;
        if(required_id) begin
            // Duplicates, wrong sizes, and 48-bit sizes for the four exact slots
            // fail closed. The 0/0 first-slot-like empty entries are ignored.
            if(seen[slot] || (id_hi_bad) || (table_q != expected))
                bad_next[slot]=1'b1;
            else
                locations_next[5*slot +: 5]=table_addr[5:1];
            seen_next[slot]=1'b1;
        end
        // Optional diagnostics recorder. Zero size means unopened output;
        // duplicate or oversized rows prevent recorder discovery only.
        if(id_recorder) begin
            if(rec_seen || id_hi_bad || (table_q!=0 && table_q!=1024 && table_q!=1028))
                rec_bad_next=1'b1;
            else begin
                rec_word_next=addr;
                rec_size_next={table_q[10],table_q[2]};
            end
            rec_seen_next=1'b1;
        end
    end
    wire [3:0] result_mask=seen_next & ~bad_next;
    wire rec_good=rec_seen_next && !rec_bad_next;

    always @(posedge hclk) begin
        if(reset) begin
            complete_seen<=0; addr<=0; reading_size<=0; settle<=0;
            id_zero<=1;id_required<=1;id_recorder<=0;id_hi_bad<=0;id_slot<=0; seen<=0; bad<=0; locations<=0; previous_locations<=0;
            previous_full<=0; previous_scan<=0; previous_mask<=0; snapshot_failed<=0; valid_mask<=0; table_valid<=0;
            rec_seen<=0; rec_bad<=0; rec_word<=0; previous_rec_good<=0;
            previous_rec_word<=0; record_word<=0; recorder_found<=0;
            rec_size<=0;previous_rec_size<=0;record_size<=0;
        end else begin
            if(ds_allcomplete) complete_seen<=1;
            // Raw host mutations invalidate all evidence. Port-A recorder size
            // publication is only an arbitration hazard, not a host mutation.
            if(host_table_wr || ds_update) begin
                addr<=0; reading_size<=0; settle<=0; id_zero<=1;id_required<=1;id_recorder<=0;id_hi_bad<=0;id_slot<=0;
                seen<=0; bad<=0; locations<=0; previous_full<=0;
                previous_locations<=0; previous_scan<=0; previous_mask<=0; snapshot_failed<=0; valid_mask<=0; table_valid<=0;
                rec_seen<=0; rec_bad<=0; rec_word<=0; previous_rec_good<=0;
                previous_rec_word<=0; record_word<=0; recorder_found<=0;
                rec_size<=0;previous_rec_size<=0;record_size<=0;
            end else if(scan_active) begin
                if(diag_publish) settle<=0;
                else if(settle != 3) settle<=settle+1'b1;
                else begin
                    settle<=0;
                    if(!reading_size) begin
                        id_zero<=table_q==32'b0;
                        id_required<=table_q[15:2]==14'b0;
                        id_recorder<=table_q[15:0]==16'd103;
                        id_hi_bad<=table_q[31:16]!=16'b0;
                        id_slot<=table_q[1:0];
                        addr<=addr+1'b1;
                        reading_size<=1'b1;
                    end else begin
                        reading_size<=0;
                        if(table_addr[5:1]==5'd31) begin
                            valid_mask<=result_mask;
                            // Separate coherent negative witness from full-success level.
                            snapshot_failed<=previous_scan && result_mask!=4'hf && previous_mask==result_mask;
                            previous_scan<=1;
                            previous_mask<=result_mask;
                            // Two full, matching slot-position passes require
                            // all four correct sizes and no duplicate required ID.
                            if(result_mask==4'hf && previous_full &&
                               locations_next==previous_locations) begin
                                table_valid<=1;
                            end
                            // Recorder discovery is independent of the four guest ROMs.
                            if(rec_good && previous_rec_good && rec_word_next==previous_rec_word &&
                               rec_size_next==previous_rec_size) begin
                                recorder_found<=1;
                                record_word<=rec_word_next;
                                record_size<=rec_size_next;
                            end
                            previous_rec_size<=rec_size_next;
                            previous_rec_good<=rec_good;
                            previous_rec_word<=rec_word_next;
                            previous_full<=result_mask==4'hf;
                            previous_locations<=locations_next;
                            addr<=0;
                            seen<=0; bad<=0; locations<=0;
                            rec_seen<=0; rec_bad<=0; rec_word<=0;rec_size<=0;
                        end else begin
                            seen<=seen_next;
                            bad<=bad_next;
                            locations<=locations_next;
                            rec_seen<=rec_seen_next; rec_bad<=rec_bad_next; rec_word<=rec_word_next;rec_size<=rec_size_next;
                            addr<=addr+1'b1;
                        end
                    end
                end
            end
        end
    end
endmodule
`default_nettype wire
