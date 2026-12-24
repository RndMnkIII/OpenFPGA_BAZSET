// Chase H.Q. high-score persistence, using the proven single-port work-RAM model.
// Supports one or two discontiguous hiscore.dat blocks, packed into one NVRAM file.
module chasehq_hiscore #(
    parameter [23:0] WORK_RAM_BASE = 24'h100000,
    parameter [23:0] B0_BASE = 24'h101760,
    parameter integer B0_LEN = 160,
    parameter [7:0] B0_FIRST = 8'h20,
    parameter [7:0] B0_LAST  = 8'h24,
    parameter [23:0] B1_BASE = 24'h000000,
    parameter integer B1_LEN = 0,
    parameter [7:0] B1_FIRST = 8'h00,
    parameter [7:0] B1_LAST  = 8'h00,
    parameter [7:0] NVRAM_INDEX = 8'd2,
    parameter integer POLL_BITS = 16
)(
    input logic clk, reset, save_req,
    input logic cold_invalidate, // synchronous platform-only score epoch invalidation
    input logic ioctl_download, ioctl_upload, ioctl_wr,
    input logic [24:0] ioctl_addr,
    input logic [7:0] ioctl_dout, ioctl_index,
    output logic [7:0] ioctl_din,
    output logic ioctl_upload_req,
    input logic wram_grant,
    output logic [14:0] wram_addr,
    output logic [7:0] wram_wdata,
    output logic wram_wr_hi, wram_wr_lo,
    input logic [15:0] wram_rdata,
    output logic busy_save, save_done, save_refused, restored
);
localparam integer TOTAL = B0_LEN + B1_LEN;
(* ramstyle = "M10K" *) logic [7:0] nvram_upload [0:255];
(* ramstyle = "M10K" *) logic [7:0] nvram_inject [0:255];
logic [7:0] upload_q, inject_q;
logic upload_addr_valid_q, inject_valid_q;
logic [TOTAL-1:0] byte_valid;
 // Pipeline the validator independently of the existing BRAM write edge.
 logic validate_pending, validated_pending, validated_value;
 logic [7:0] validate_addr,validate_data,validated_addr;
typedef enum logic [3:0] {
    H_WAIT, H_CHK_ADDR, H_CHK_WAIT, H_CHK_DATA, H_CHK_EVAL,
    H_INJ_ADDR, H_INJ_WR, H_IDLE,
    H_SNAP_ADDR, H_SNAP_WAIT, H_SNAP_DATA, H_SNAP_STORE, H_SNAP_CHECK,
    H_REQ, H_WAIT_UP, H_SAVE
} hstate_t;
hstate_t state;
logic [15:0] idx;
logic [1:0] chk_i;
logic [POLL_BITS-1:0] poll;
logic loaded = 1'b0, table_ready, restored_r, save_pending, save_req_d;
logic [7:0] read_byte_q;

function automatic [23:0] byte_addr_of(input [15:0] off);
    if (off < B0_LEN) byte_addr_of = B0_BASE + off;
    else              byte_addr_of = B1_BASE + (off - B0_LEN);
endfunction
function automatic [23:0] chk_addr_of(input [1:0] c);
    case(c)
      2'd0: chk_addr_of = B0_BASE;
      2'd1: chk_addr_of = B0_BASE + B0_LEN - 1;
      2'd2: chk_addr_of = B1_BASE;
      default: chk_addr_of = B1_BASE + B1_LEN - 1;
    endcase
endfunction
function automatic [7:0] chk_val_of(input [1:0] c);
    case(c)
      2'd0: chk_val_of = B0_FIRST;
      2'd1: chk_val_of = B0_LAST;
      2'd2: chk_val_of = B1_FIRST;
      default: chk_val_of = B1_LAST;
    endcase
endfunction

wire checking = (state==H_CHK_ADDR)||(state==H_CHK_WAIT)||(state==H_CHK_DATA);
wire [23:0] cur_byte_addr = checking ? chk_addr_of(chk_i) : byte_addr_of(idx);
wire [14:0] cur_word_idx = (cur_byte_addr - WORK_RAM_BASE) >> 1;
wire cur_even = ~cur_byte_addr[0];
wire [7:0] cur_byte = cur_even ? wram_rdata[15:8] : wram_rdata[7:0];
wire nv_dl = ioctl_download && (ioctl_index==NVRAM_INDEX) && ioctl_wr;

// Never inject a stale/corrupt raw .nvm payload into live game RAM. MAME's
// hiscore.dat guards this exact block with the first/last sentinels 0x20/0x24.
// B02 adds a second, Chase-H.Q.-specific structural check from a live MAME
// dump: the table is ten 16-byte records; byte 5 and byte 15 of every record
// are 0x24 delimiters and bytes 6..11 are packed-BCD score/stage digits. This catches
// damaged/wrong saves whose outer sentinels happen to survive.
function automatic logic bcd_byte_valid(input logic [7:0] b);
    bcd_byte_valid = (b[7:4] <= 4'd9) && (b[3:0] <= 4'd9);
endfunction

// The five-byte rank field is static game data, not player-entered data.
// Rejecting any change here catches the exact failure visible in the supplied
// "BEST OFFICERS" corruption screenshot: headers remain sane while record
// text is replaced by stray glyphs. Records 1..9 are " 1ST "..." 9TH ";
// record 10 is "10TH ".
function automatic [7:0] expected_rank_byte(input integer rec, input integer pos);
    begin
        if (rec == 9) begin
            case (pos)
                0: expected_rank_byte = 8'h31; // 1
                1: expected_rank_byte = 8'h30; // 0
                2: expected_rank_byte = 8'h54; // T
                3: expected_rank_byte = 8'h48; // H
                default: expected_rank_byte = 8'h20;
            endcase
        end else begin
            case (pos)
                0: expected_rank_byte = 8'h20;
                1: expected_rank_byte = 8'h31 + rec[7:0];
                2: expected_rank_byte = (rec == 0) ? 8'h53 : // S
                                        (rec == 1) ? 8'h4e : // N
                                        (rec == 2) ? 8'h52 : // R
                                                     8'h54;  // T
                3: expected_rank_byte = (rec == 1 || rec == 2) ? 8'h44 : // D
                                                                       8'h54;  // T/H handled below
                default: expected_rank_byte = 8'h20;
            endcase
            if (pos == 3 && rec >= 3) expected_rank_byte = 8'h48; // H
        end
    end
endfunction

function automatic logic name_char_valid(input logic [7:0] b);
    // Chase H.Q. initials use uppercase letters plus blank/dot. Permit digits
    // too so a legitimate customized table is not rejected unnecessarily.
    name_char_valid = (b == 8'h20) || (b == 8'h2e) ||
                      ((b >= 8'h30) && (b <= 8'h39)) ||
                      ((b >= 8'h41) && (b <= 8'h5a));
endfunction

/* Pocket score transport guarantees mutually exclusive replay and snapshot.
 * Validity is maintained per committed data byte; complete transfers and
 * snapshots receive exactly the original per-record checks. Two replicated
 * synchronous memories preserve both registered read outputs. */
function automatic logic valid_at(input logic [7:0] off,input logic [7:0] b);
    logic v;
    begin
        v=1'b1;
        if(off==0) v=v&&(b==B0_FIRST);
        if(off==B0_LEN-1) v=v&&(b==B0_LAST);
        if(B1_LEN!=0&&off==B0_LEN) v=v&&(b==B1_FIRST);
        if(B1_LEN!=0&&off==TOTAL-1) v=v&&(b==B1_LAST);
        if(B0_LEN==160&&B1_LEN==0) begin
            case(off[3:0])
              0,1,2,3,4: v=v&&(b==expected_rank_byte(int'(off[7:4]),int'(off[3:0])));
              5,15: v=v&&(b==8'h24);
              6,7,8,9,10,11: v=v&&bcd_byte_valid(b);
              12,13,14: v=v&&name_char_valid(b);
              default: v=1'b0;
            endcase
        end
        valid_at=v;
    end
endfunction
wire snapshot_write=!reset&&(state==H_SNAP_STORE);
wire download_write=nv_dl&&(ioctl_addr<TOTAL);
wire score_write=!cold_invalidate&&(snapshot_write||download_write);
wire [7:0] score_write_addr=snapshot_write?idx[7:0]:ioctl_addr[7:0];
wire [7:0] score_write_data=snapshot_write?read_byte_q:ioctl_dout;
wire nvram_valid=&byte_valid;
 wire validation_busy=score_write||validate_pending||validated_pending;
always_ff @(posedge clk) begin
    if(cold_invalidate) begin
        byte_valid<='0;
        validate_pending<=1'b0;
        validated_pending<=1'b0;
    end else begin
        validate_pending<=score_write;
        validated_pending<=validate_pending;
        if(score_write) begin
            nvram_upload[score_write_addr]<=score_write_data;
            nvram_inject[score_write_addr]<=score_write_data;
            validate_addr<=score_write_addr;
            validate_data<=score_write_data;
        end
        if(validate_pending) begin
            validated_addr<=validate_addr;
            validated_value<=valid_at(validate_addr,validate_data);
        end
        if(validated_pending) byte_valid[validated_addr]<=validated_value;
    end
    upload_q<=nvram_upload[ioctl_addr[7:0]];
    upload_addr_valid_q<=!cold_invalidate&&(ioctl_addr<TOTAL);
    if(!reset&&state==H_INJ_ADDR) inject_q<=nvram_inject[idx[7:0]];
    if(reset||cold_invalidate) inject_valid_q<=1'b0;
    else if(state==H_INJ_ADDR) inject_valid_q<=1'b1;
end
assign ioctl_din=upload_addr_valid_q?upload_q:8'h00;
assign wram_wdata=inject_valid_q?inject_q:8'h00;

assign restored = restored_r;
assign busy_save = save_pending || (state==H_SNAP_ADDR) || (state==H_SNAP_WAIT) ||
                   (state==H_SNAP_DATA) || (state==H_SNAP_STORE) || (state==H_SNAP_CHECK) ||
                   (state==H_REQ) ||
                   (state==H_WAIT_UP) || (state==H_SAVE);

always_ff @(posedge clk) begin
    save_req_d <= (reset||cold_invalidate) ? 1'b0 : save_req;
end

always_ff @(posedge clk) begin
    save_done <= 1'b0;
    save_refused <= 1'b0;
    if(cold_invalidate) loaded<=1'b0;
    else if (nv_dl) begin
        // A new transfer invalidates the old buffer until the final byte has
        // arrived. This also prevents a short/aborted framework transfer from
        // reusing the tail of an older save.
        if (ioctl_addr == 0) loaded <= 1'b0;

        if (ioctl_addr == TOTAL-1) loaded <= 1'b1;
    end
    if (reset||cold_invalidate) begin
        state<=H_WAIT; idx<=0; chk_i<=0; poll<='0;
        table_ready<=0; restored_r<=0; save_pending<=0;
        wram_addr<=0; wram_wr_hi<=0; wram_wr_lo<=0;
        ioctl_upload_req<=0;
    end else begin
        // Never lose a user OSD save edge merely because the periodic
        // readiness poll has not completed yet. Latch it and let the normal
        // sentinel re-check decide when the live table is safe to snapshot.
        if (save_req && !save_req_d)
            save_pending <= 1'b1;
        case(state)        H_WAIT: begin
            poll <= poll + 1'b1;
            if (&poll) begin chk_i<=0; state<=H_CHK_ADDR; end
        end
        H_CHK_ADDR: begin wram_addr<=cur_word_idx; state<=H_CHK_WAIT; end
        H_CHK_WAIT: if (wram_grant) state<=H_CHK_DATA;
        // Capture the granted RAM response before the sentinel comparison.
        // This removes RAM read/write forwarding from the FSM decode path.
        H_CHK_DATA: begin read_byte_q<=cur_byte; state<=H_CHK_EVAL; end
        H_CHK_EVAL: begin
            if (read_byte_q != chk_val_of(chk_i)) begin
                table_ready<=1'b0;
                if (save_pending) begin
                    // Re-validation immediately before a manual save failed:
                    // never persist a table whose live sentinels have changed.
                    save_pending<=1'b0;
                    save_refused<=1'b1;
                    state<=H_IDLE;
                end else state<=H_WAIT;
            end
            else if ((B1_LEN==0 && chk_i==1) || (B1_LEN!=0 && chk_i==3)) begin
                table_ready<=1'b1; idx<=0;
                if (!save_pending && loaded && validation_busy) begin
                    // A completed replay may still have validation in flight.
                    state<=H_CHK_EVAL;
                end else if (save_pending) begin
                    // Manual saves are sentinel-checked at the instant of the
                    // request rather than trusting an old table_ready latch.
                    save_pending<=1'b0;
                    state<=H_SNAP_ADDR;
                end else if (loaded && nvram_valid && !restored_r) state<=H_INJ_ADDR;
                else begin
                    // Keep the game's freshly-created default table intact if
                    // the on-disk payload fails the MAME sentinel contract.
                    if (loaded && !nvram_valid) loaded <= 1'b0;
                    state<=H_IDLE;
                end
            end else begin chk_i<=chk_i+1'b1; state<=H_CHK_ADDR; end
        end
        H_INJ_ADDR: begin
            wram_addr<=cur_word_idx;
            wram_wr_hi<=cur_even; wram_wr_lo<=~cur_even; state<=H_INJ_WR;
        end
        H_INJ_WR: if (wram_grant) begin
            wram_wr_hi<=0; wram_wr_lo<=0;
            if (idx==TOTAL-1) begin restored_r<=1'b1; state<=H_IDLE; end
            else begin idx<=idx+1'b1; state<=H_INJ_ADDR; end
        end
        H_IDLE: if (save_pending) begin
            // Re-read MAME's first/last sentinels immediately before taking
            // the snapshot. table_ready may have been true for minutes while
            // gameplay continued, so it is not sufficient protection here.
            chk_i<=0;
            state<=H_CHK_ADDR;
        end
        H_SNAP_ADDR: begin wram_addr<=cur_word_idx; state<=H_SNAP_WAIT; end
        H_SNAP_WAIT: if (wram_grant) state<=H_SNAP_DATA;
        H_SNAP_DATA: begin read_byte_q<=cur_byte; state<=H_SNAP_STORE; end
        H_SNAP_STORE: begin

            // Validate after the final byte has committed.
            if (idx==TOTAL-1) state<=H_SNAP_CHECK;
            else begin idx<=idx+1'b1; state<=H_SNAP_ADDR; end
        end
        H_SNAP_CHECK: begin
            if (validation_busy) state<=H_SNAP_CHECK;
            else if (nvram_valid) state<=H_REQ;
            else begin
                // Never persist or re-use a table captured while the game was
                // in the middle of updating/sorting its high-score records.
                loaded<=1'b0;
                save_refused<=1'b1;
                state<=H_IDLE;
            end
        end
        H_REQ: begin
            // The snapshot in nvram[] is now a complete, sentinel-checked
            // table. Mark it available for a later soft reset even when this
            // was the first-ever save and no .nvm existed at boot.
            loaded<=1'b1;
            ioctl_upload_req<=1'b1;
            state<=H_WAIT_UP;
        end
        H_WAIT_UP: if (ioctl_upload) begin ioctl_upload_req<=0; state<=H_SAVE; end
        H_SAVE: if (!ioctl_upload) begin save_done<=1'b1; state<=H_IDLE; end
        default: state<=H_WAIT;
        endcase
    end
end
endmodule
