// EXPRO-02 family high-score NVRAM bridge.
// Profile is supplied by each MRA, so one RBF can safely support the different
// work-RAM bases/table lengths documented by MAME hiscore.dat and verified clones.
// The MiSTer NVRAM image is fixed at 100 bytes; shorter tables are zero padded.
// Research only; frozen B42 unchanged. Timeout cannot cancel the hps_io latched request.
module fantasia_hiscore #(
    parameter integer HOST_TIMEOUT_CYCLES = 480000000
)(
    input  logic        clk,
    input  logic        reset,
    input  logic [3:0]  profile,
    input  logic        save_req,
    input  logic        clear_req,

    input  logic        ioctl_download,
    input  logic        ioctl_upload,
    input  logic        ioctl_wr,
    input  logic [26:0] ioctl_addr,
    input  logic [15:0] ioctl_dout,
    input  logic [15:0] ioctl_index,
    output logic [15:0] ioctl_din,
    output logic        ioctl_upload_req,

    output logic        ram_req,
    input  logic        ram_grant,
    output logic [14:0] ram_addr,
    output logic        ram_bank,
    output logic        ram_wr,
    output logic [15:0] ram_wdata,
    output logic [1:0]  ram_be,
    input  logic [15:0] ram_rdata,
    output logic        busy_load,
    output logic        busy_save,
    output logic        save_done,
    output logic        save_refused,
    output logic        clear_done,
    output logic        restored,
    output logic        no_file
);

    localparam integer FILE_LEN = 100;
    localparam [15:0] NVRAM_INDEX = 16'd2;

    logic        profile_valid;
    logic        table_bank;
    logic [15:0] table_off;
    logic [7:0]  table_len;
    logic [7:0]  first_val, last_val;
    always_comb begin
        profile_valid = 1'b1; table_bank = 1'b0; table_off = 16'h25B6;
        table_len = 8'd99; first_val = 8'h30; last_val = 8'h20;
        unique case (profile)
            4'd1: ; // fantasia/fantsy95/supmodel: C/F physical bank0 +25B6, 99
            4'd2: begin table_len=8'd100; last_val=8'h00; end // fantsia2 family
            4'd3: begin table_len=8'd100; last_val=8'h31; end // galsnew family
            4'd4: begin table_bank=1'b1; table_len=8'd29; last_val=8'h53; end // missw96 family C00000
            4'd5: begin table_off=16'h25B7; table_len=8'd98; end // newfant/hotnight
            4'd6: ; // smissw C00000 is physical bank0
            4'd7: ; // missw02/supmodl2/wownfant F80000
            4'd8: begin table_off=16'h0502; table_len=8'd78; first_val=8'h4E; last_val=8'h41; end
            default: begin profile_valid=1'b0; table_bank=1'b0; table_off=16'd0; table_len=8'd0; first_val=8'd0; last_val=8'd0; end
        endcase
    end

    // Parity banking: exactly two 50-byte banks; upload pairs require only
    // one async read from each bank, including odd-address HPS transactions.
    // Preserve all 100 bytes, no block-memory inference assumed.
    logic [7:0] nvram_even [0:(FILE_LEN/2)-1];
    logic [7:0] nvram_odd  [0:(FILE_LEN/2)-1];
    logic loaded = 1'b0;
    logic save_req_d = 1'b0;
    logic clear_req_d = 1'b0;
    logic save_pending = 1'b0;
    logic clear_pending = 1'b0;
    logic [7:0] download_first = 8'h00;
    logic [7:0] download_last = 8'h00;
    logic upload_seen = 1'b0;
    logic table_ready = 1'b0;
    logic restored_r = 1'b0;
    logic [15:0] idx = 16'd0;
    logic [15:0] poll = 16'd0;
    logic [7:0] gate_first = 8'h00;
    logic [7:0] gate_last = 8'h00;
    typedef enum logic [4:0] {
        H_WAIT, H_CHK0_ADDR, H_CHK0_DATA, H_CHK1_ADDR, H_CHK1_DATA,
        H_INJ_ADDR, H_INJ_WRITE, H_IDLE,
        H_SNAP_ADDR, H_SNAP_DATA, H_REQ, H_WAIT_UPLOAD,
        H_CLEAR, H_CLEAR_REQ, H_CLEAR_WAIT, H_UPLOAD_DRAIN, H_VERIFY_ADDR, H_VERIFY_DATA
    } state_t;
    state_t state = H_WAIT;
    localparam integer TIMEOUT_W = HOST_TIMEOUT_CYCLES <= 1 ? 1 : $clog2(HOST_TIMEOUT_CYCLES);
    logic [TIMEOUT_W-1:0] upload_timeout = '0;
    logic upload_is_clear = 1'b0;
    logic [7:0] upload_table_len = 8'd0;
    logic [3:0] upload_profile = 4'd0;
    logic upload_owner_valid = 1'b0;
    // Every current MRA sends index 1, index 3, then index 0 before NVRAM.
    // Selector writes are a new game session even if the profile is unchanged.
    // Index-0 start is a fallback for loaders which do not resend selectors.
    wire rom_stream = ioctl_download && ioctl_index == 16'd0;
    logic rom_stream_d = 1'b0;
    wire session_mark = (rom_stream && !rom_stream_d) ||
                         (ioctl_download && ioctl_wr && ioctl_addr == 0 &&
                          (ioctl_index == 16'd1 || ioctl_index == 16'd3));
    wire dl_stream = ioctl_download && ioctl_index == NVRAM_INDEX;
    logic dl_stream_d = 1'b0;
    logic [6:0] dl_expected = 0;
    logic dl_bad = 1'b0;
    wire dl_buffer_free = (state == H_WAIT || state == H_CHK0_ADDR ||
                           state == H_CHK0_DATA || state == H_CHK1_ADDR ||
                           state == H_CHK1_DATA || state == H_IDLE);
    wire transfer_pending = state == H_REQ || state == H_WAIT_UPLOAD ||
                            state == H_CLEAR_REQ || state == H_CLEAR_WAIT || state == H_UPLOAD_DRAIN;
    wire nvram_upload = ioctl_upload && ioctl_index == NVRAM_INDEX;
    wire clear_event = clear_req && !clear_req_d;
    wire save_event = save_req && !save_req_d;
    wire can_accept_clear = clear_event && profile_valid && !busy_save && !transfer_pending && !dl_stream && !session_mark;
    wire check_state = state == H_WAIT || state == H_CHK0_ADDR || state == H_CHK0_DATA ||
                       state == H_CHK1_ADDR || state == H_CHK1_DATA || state == H_IDLE;
    wire [7:0] returned_len = transfer_pending ? upload_table_len : table_len;

    wire [15:0] table_byte_off = table_off + idx;
    wire [14:0] table_word_addr = table_byte_off[15:1];
    wire table_even = ~table_byte_off[0];
    wire [15:0] table_last_off = table_off + {8'd0, table_len} - 16'd1;
    wire table_last_even = ~table_last_off[0];
    wire [7:0] table_first_read_byte = table_off[0] ? ram_rdata[7:0] : ram_rdata[15:8];
    wire [7:0] table_last_read_byte = table_last_even ? ram_rdata[15:8] : ram_rdata[7:0];
    wire [7:0] table_read_byte = table_even ? ram_rdata[15:8] : ram_rdata[7:0];
    assign ram_bank = table_bank;
    wire [7:0] inject_byte = (idx < FILE_LEN) ?
                         (idx[0] ? nvram_odd[idx[6:1]] : nvram_even[idx[6:1]]) : 8'hxx;

    // A download at an odd address writes odd[pair] then even[pair+1].
    // A download at an even address writes even[pair] then odd[pair].
    // Decode valid address once, and decode each bank's 6-bit word address.
    wire dl_valid = dl_stream && ioctl_wr && dl_buffer_free &&
                    !transfer_pending && !session_mark &&
                    (ioctl_addr < FILE_LEN) && !ioctl_addr[0] &&
                    (ioctl_addr == (dl_stream_d ? {20'd0,dl_expected} : 27'd0)) &&
                    (!dl_stream_d || !dl_bad);
    wire dl_even_valid = dl_valid && (!ioctl_addr[0] || ioctl_addr < FILE_LEN-1);
    wire [5:0] odd_pair = ioctl_addr[6:1];
    wire [5:0] even_pair = odd_pair + {5'd0,ioctl_addr[0]};
    wire [7:0] dl_even_data = ioctl_addr[0] ? ioctl_dout[15:8] : ioctl_dout[7:0];
    wire [7:0] dl_odd_data  = ioctl_addr[0] ? ioctl_dout[7:0]  : ioctl_dout[15:8];
    wire internal_write = !reset && !session_mark && ((state == H_SNAP_DATA) || (state == H_CLEAR)) &&
                          (idx < FILE_LEN);
    wire [7:0] internal_data = (state == H_CLEAR) ? 8'h00 : table_read_byte;
    // Pad byte 99 only when it is outside the active profile table.
    // Length-100 profiles own this byte (profile 3 requires sentinel 8'h31).
    wire pad_last = !reset && !session_mark && (state == H_SNAP_DATA) && (idx == table_len-1) &&
                    (table_len < FILE_LEN);

    // Retain original NBA priority: download first, snapshot/clear second,
    // final-byte padding last. Different indices can write in the same cycle.
    genvar g;
    generate
    for (g=0; g<FILE_LEN/2; g=g+1) begin : nvram_pair
        always_ff @(posedge clk) begin
            if (dl_even_valid && even_pair == g) nvram_even[g] <= dl_even_data;
            if (dl_valid && odd_pair == g) nvram_odd[g] <= dl_odd_data;
            if (internal_write && idx[6:1] == g) begin
                if (idx[0]) nvram_odd[g] <= internal_data;
                else nvram_even[g] <= internal_data;
            end
            if (g==FILE_LEN/2-1 && pad_last) nvram_odd[g] <= 8'h00;
        end
    end
    endgenerate

    assign restored = restored_r;
    assign busy_load = (state == H_CHK0_ADDR) || (state == H_CHK0_DATA) ||
                       (state == H_CHK1_ADDR) || (state == H_CHK1_DATA) ||
                       (state == H_INJ_ADDR)  || (state == H_INJ_WRITE);
    assign busy_save = save_pending ||
                       (state == H_SNAP_ADDR) || (state == H_SNAP_DATA) ||
                        (state == H_VERIFY_ADDR) || (state == H_VERIFY_DATA) ||
                       (state == H_REQ) || (state == H_WAIT_UPLOAD) ||
                       clear_pending || (state == H_CLEAR) ||
                       (state == H_CLEAR_REQ) || (state == H_CLEAR_WAIT);

    always_comb begin
        ram_req = 1'b0;
        ram_addr = 15'd0;
        ram_wr = 1'b0;
        ram_wdata = 16'd0;
        ram_be = 2'b00;
        case (state)
            H_CHK0_ADDR: begin
                ram_req = 1'b1;
                ram_addr = table_off[15:1];
            end
            H_CHK1_ADDR: begin
                ram_req = 1'b1;
                ram_addr = table_last_off[15:1];
            end
            H_INJ_ADDR: begin
                ram_req = 1'b1;
                ram_addr = table_word_addr;
                ram_wr = 1'b1;
                ram_wdata = {inject_byte, inject_byte};
                ram_be = table_even ? 2'b10 : 2'b01;
            end
            H_SNAP_ADDR, H_VERIFY_ADDR: begin
                ram_req = 1'b1;
                ram_addr = table_word_addr;
            end
            default: ;
        endcase
        if (reset || !profile_valid || session_mark || dl_stream) begin
            ram_req = 1'b0;
            ram_wr = 1'b0;
        end
    end

    always_comb begin
        if (ioctl_addr < FILE_LEN) begin
            if (ioctl_addr[0]) begin
                if (ioctl_addr == FILE_LEN-1)
                    ioctl_din = {8'h00, nvram_odd[odd_pair]};
                else
                    ioctl_din = {nvram_even[even_pair], nvram_odd[odd_pair]};
            end else
                ioctl_din = {nvram_odd[odd_pair], nvram_even[even_pair]};
        end else ioctl_din = 16'h0000;
        // Exactly zero outside the selected snapshot length, including short
        // profiles. Freeze length while host owns or might still own a request.
        if (ioctl_addr >= returned_len) ioctl_din[7:0] = 8'h00;
        if (ioctl_addr + 27'd1 >= returned_len) ioctl_din[15:8] = 8'h00;
    end
    always_ff @(posedge clk) begin
        save_req_d <= save_req;
        clear_req_d <= clear_req;
        save_done <= 1'b0;
        save_refused <= 1'b0;
        clear_done <= 1'b0;
        no_file <= 1'b0;

        // Accept only a complete contiguous WIDE=1 100-byte file. Validate
        // payload at end-of-stream, not merely on seeing its terminal address.
        rom_stream_d <= rom_stream;
        dl_stream_d <= dl_stream;
        if (dl_stream && !dl_stream_d) begin
            dl_expected <= 0;
            dl_bad <= !dl_buffer_free || transfer_pending;
            if (dl_buffer_free && !transfer_pending) loaded <= 1'b0;
        end
        if (dl_stream && ioctl_wr) begin
            if (dl_valid) begin
                dl_expected <= 7'(ioctl_addr + 2);
                if (ioctl_addr == 0) begin
                    download_first <= ioctl_dout[7:0];
                    download_last <= 8'h00;
                end
                if (ioctl_addr == table_len-1) download_last <= ioctl_dout[7:0];
                if (ioctl_addr + 1'b1 == table_len-1) download_last <= ioctl_dout[15:8];
            end else dl_bad <= 1'b1;
        end
        if (!dl_stream && dl_stream_d && dl_buffer_free && !transfer_pending) begin
            loaded <= !dl_bad && dl_expected == FILE_LEN && profile_valid &&
                      download_first == first_val && download_last == last_val;
        end

        if (nvram_upload && transfer_pending) upload_seen <= 1'b1;

        if (session_mark) begin
            loaded <= 1'b0;
            restored_r <= 1'b0;
            table_ready <= 1'b0;
            idx <= 0;
            poll <= 0;
            save_pending <= 1'b0;
            clear_pending <= 1'b0;
            upload_owner_valid <= 1'b0;
            ioctl_upload_req <= 1'b0;
            if ((ioctl_upload_req || state == H_UPLOAD_DRAIN) &&
                !(upload_seen && !ioctl_upload)) state <= H_UPLOAD_DRAIN;
            else begin
                state <= H_WAIT;
                upload_seen <= 1'b0;
            end
        end else if (reset) begin
            state <= H_WAIT;
            idx <= 16'd0;
            poll <= 16'd0;
            table_ready <= 1'b0;
            restored_r <= 1'b0;
            save_pending <= 1'b0;
            clear_pending <= 1'b0;
            ioctl_upload_req <= 1'b0;
            // Game reset does not cancel the HPS request latch. Keep the
            // frozen buffer isolated until a known index-2 late upload ends.
            if ((ioctl_upload_req || state == H_UPLOAD_DRAIN) && !(upload_seen && !ioctl_upload)) begin
                state <= H_UPLOAD_DRAIN;
            end else upload_seen <= 1'b0;
        end else begin
            if (can_accept_clear) begin
                clear_pending <= 1'b1;
                save_pending <= 1'b0;
            end else if (clear_event) save_refused <= 1'b1;
            if (save_event && !can_accept_clear) begin
                if (profile_valid && table_ready && !busy_save && !transfer_pending && !dl_stream && !session_mark)
                    save_pending <= 1'b1;
                else save_refused <= 1'b1;
            end
            // Clearing the stored file does not require a ready live RAM
            // table. Finish an active injection first; no RAM writes on erase.
            if ((clear_pending || can_accept_clear) && check_state && !dl_stream) begin
                clear_pending <= 1'b0;
                save_pending <= 1'b0;
                idx <= 16'd0;
                loaded <= 1'b0; // buffer is about to become mutable
                state <= H_CLEAR;
            end else case (state)
                H_WAIT: begin
                    poll <= poll + 1'b1;
                    if (&poll && profile_valid && !dl_stream) state <= H_CHK0_ADDR;
                end

                H_CHK0_ADDR: if (ram_grant) state <= H_CHK0_DATA;
                H_CHK0_DATA: begin
                    gate_first <= table_first_read_byte;
                    state <= H_CHK1_ADDR;
                end

                H_CHK1_ADDR: if (ram_grant) state <= H_CHK1_DATA;
                H_CHK1_DATA: begin
                    gate_last <= table_last_read_byte;
                    if (!dl_stream && (gate_first == first_val) && (table_last_read_byte == last_val)) begin
                        table_ready <= 1'b1;
                        idx <= 16'd0;
                        if (loaded && !restored_r) state <= H_INJ_ADDR;
                        else begin
                            if (!loaded) no_file <= 1'b1;
                            state <= H_IDLE;
                        end
                    end else begin
                        state <= H_WAIT;
                    end
                end

                H_INJ_ADDR: if (ram_grant) state <= H_INJ_WRITE;
                H_INJ_WRITE: begin
                    if (idx == table_len-1) begin
                        restored_r <= 1'b1;
                        state <= H_IDLE;
                    end else begin
                        idx <= idx + 1'b1;
                        state <= H_INJ_ADDR;
                    end
                end

                H_IDLE: begin
                    // Destructive beta clear has highest priority once explicitly armed/confirmed.
                    if (clear_pending) begin
                        clear_pending <= 1'b0;
                        idx <= 16'd0;
                        loaded <= 1'b0;
                        state <= H_CLEAR;
                    end
                    // Manual save has priority over the automatic restore. A
                    // save pressed on the first idle cycle after an upload
                    // must not be overwritten by the newly-loaded restore.
                    else if (save_pending && !dl_stream) begin
                        save_pending <= 1'b0;
                        idx <= 16'd0;
                        loaded <= 1'b0; // never restore a torn snapshot after reset
                        state <= H_SNAP_ADDR;
                    end else if (loaded && !restored_r && table_ready && !dl_stream) begin
                        idx <= 16'd0;
                        state <= H_INJ_ADDR;
                    end
                end

                H_SNAP_ADDR: if (ram_grant) state <= H_SNAP_DATA;
                H_SNAP_DATA: begin
                    if (idx == table_len-1) begin
                        // Revalidate the actual collected snapshot, not the old
                        // table_ready probe. Invalidate a stale snapshot locally;
                        // never request an upload that would overwrite a good file
                        // with a table the boot restore itself would reject.
                        if (nvram_even[0] == first_val && table_read_byte == last_val) begin
                             idx <= 16'd0;
                             state <= H_VERIFY_ADDR;
                         end
                        else begin
                            save_refused <= 1'b1;
                            table_ready <= 1'b0;
                            poll <= 16'd0;
                            state <= H_WAIT;
                        end
                    end else begin
                        idx <= idx + 1'b1;
                        state <= H_SNAP_ADDR;
                    end
                end

                // A second, byte-exact read of the same current table.
                // Reject changes between passes rather than overwrite a good file.
                H_VERIFY_ADDR: if (ram_grant) state <= H_VERIFY_DATA;
                H_VERIFY_DATA: begin
                    if (table_read_byte != inject_byte) begin
                        save_refused <= 1'b1;
                        table_ready <= 1'b0;
                        poll <= 16'd0;
                        state <= H_WAIT;
                    end else if (idx == {8'd0,table_len}-16'd1) begin
                        state <= H_REQ;
                    end else begin
                        idx <= idx + 1'b1;
                        state <= H_VERIFY_ADDR;
                    end
                end

                H_REQ: begin
                    ioctl_upload_req <= 1'b1;
                    upload_seen <= 1'b0;
                    upload_timeout <= '0;
                    upload_is_clear <= 1'b0;
                    upload_owner_valid <= 1'b1;
                    upload_table_len <= table_len;
                    upload_profile <= profile;
                    loaded <= 1'b0;
                    state <= H_WAIT_UPLOAD;
                end
                H_WAIT_UPLOAD: begin
                    if (upload_seen && !ioctl_upload) begin
                        ioctl_upload_req <= 1'b0;
                        save_done <= 1'b1;
                        loaded <= 1'b1;
                        // The live table is the source of this snapshot, so
                        // do not immediately inject the same snapshot back
                        // into game RAM. A later reset clears restored_r and
                        // correctly re-arms the automatic boot restore.
                        restored_r <= 1'b1;
                        state <= H_IDLE;
                    end else if (upload_timeout == TIMEOUT_W'(HOST_TIMEOUT_CYCLES-1)) begin
                        ioctl_upload_req <= 1'b0;
                        save_refused <= 1'b1;
                        state <= H_UPLOAD_DRAIN;
                    end else upload_timeout <= upload_timeout + 1'b1;
                end

                H_CLEAR: begin
                    if (idx == FILE_LEN-1) state <= H_CLEAR_REQ;
                    else idx <= idx + 1'b1;
                end
                H_CLEAR_REQ: begin
                    loaded <= 1'b0;
                    restored_r <= 1'b0;
                    ioctl_upload_req <= 1'b1;
                    upload_seen <= 1'b0;
                    upload_timeout <= '0;
                    upload_is_clear <= 1'b1;
                    upload_owner_valid <= 1'b1;
                    upload_table_len <= 8'd100;
                    upload_profile <= profile;
                    state <= H_CLEAR_WAIT;
                end
                H_CLEAR_WAIT: begin
                    if (upload_seen && !ioctl_upload) begin
                        ioctl_upload_req <= 1'b0;
                        loaded <= 1'b0;
                        restored_r <= 1'b0;
                        clear_done <= 1'b1;
                        state <= H_WAIT;
                    end else if (upload_timeout == TIMEOUT_W'(HOST_TIMEOUT_CYCLES-1)) begin
                        ioctl_upload_req <= 1'b0;
                        save_refused <= 1'b1;
                        state <= H_UPLOAD_DRAIN;
                    end else upload_timeout <= upload_timeout + 1'b1;
                end
                H_UPLOAD_DRAIN: begin
                    // There is no cancellation ack from hps_io. A late request
                    // must get the same immutable data, not another score file.
                    if (upload_seen && !ioctl_upload) begin
                        upload_seen <= 1'b0;
                        loaded <= upload_owner_valid && !upload_is_clear && profile == upload_profile;
                        restored_r <= upload_owner_valid && !upload_is_clear && profile == upload_profile && table_ready;
                        if (upload_owner_valid && profile == upload_profile) begin
                            if (upload_is_clear) clear_done <= 1'b1;
                            else save_done <= 1'b1;
                        end
                        if (table_ready) state <= H_IDLE;
                        else state <= H_WAIT;
                    end
                end
                default: state <= H_WAIT;
            endcase
        end
    end
endmodule
