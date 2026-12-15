// Asuka-family high-score persistence, using the proven single-port work-RAM model.
// Supports one or two discontiguous hiscore.dat blocks, packed into one NVRAM file.
module asuka_family_hiscore #(
    parameter [23:0] WORK_RAM_BASE = 24'h100000,
    parameter [23:0] B0_BASE = 24'h1031A0,
    parameter integer B0_LEN = 76,
    parameter [7:0] B0_FIRST = 8'h00,
    parameter [7:0] B0_LAST  = 8'h64,
    parameter [23:0] B1_BASE = 24'h000000,
    parameter integer B1_LEN = 0,
    parameter [7:0] B1_FIRST = 8'h00,
    parameter [7:0] B1_LAST  = 8'h00,
    parameter [7:0] NVRAM_INDEX = 8'd2,
    parameter integer POLL_BITS = 16
)(
    input logic clk, reset, save_req,
    input logic ioctl_download, ioctl_upload, ioctl_wr,
    input logic [24:0] ioctl_addr,
    input logic [7:0] ioctl_dout, ioctl_index,
    output logic [7:0] ioctl_din,
    output logic ioctl_upload_req,
    input logic wram_grant,
    output logic [12:0] wram_addr,
    output logic [7:0] wram_wdata,
    output logic wram_wr_hi, wram_wr_lo,
    input logic [15:0] wram_rdata,
    output logic busy_save, save_done, save_refused, restored
);
localparam integer TOTAL = B0_LEN + B1_LEN;
logic [7:0] nvram [0:127];typedef enum logic [3:0] {
    H_WAIT, H_CHK_ADDR, H_CHK_WAIT, H_CHK_DATA,
    H_INJ_ADDR, H_INJ_WR, H_IDLE,
    H_SNAP_ADDR, H_SNAP_WAIT, H_SNAP_DATA,
    H_REQ, H_WAIT_UP, H_SAVE
} hstate_t;
hstate_t state;
logic [15:0] idx;
logic [1:0] chk_i;
logic [POLL_BITS-1:0] poll;
logic loaded = 1'b0, table_ready, restored_r, save_pending, save_req_d;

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
wire [12:0] cur_word_idx = (cur_byte_addr - WORK_RAM_BASE) >> 1;
wire cur_even = ~cur_byte_addr[0];
wire [7:0] cur_byte = cur_even ? wram_rdata[15:8] : wram_rdata[7:0];
wire nv_dl = ioctl_download && (ioctl_index==NVRAM_INDEX) && ioctl_wr;

assign restored = restored_r;
assign busy_save = save_pending || (state==H_SNAP_ADDR) || (state==H_SNAP_WAIT) ||
                   (state==H_SNAP_DATA) || (state==H_REQ) ||
                   (state==H_WAIT_UP) || (state==H_SAVE);

always_ff @(posedge clk) begin
    save_req_d <= reset ? 1'b0 : save_req;
    if (ioctl_addr < TOTAL) ioctl_din <= nvram[ioctl_addr[6:0]];
    else                    ioctl_din <= 8'h00;
end

always_ff @(posedge clk) begin
    save_done <= 1'b0;
    save_refused <= 1'b0;
    if (nv_dl) begin
        if (ioctl_addr < TOTAL) nvram[ioctl_addr[6:0]] <= ioctl_dout;
        if (ioctl_addr == TOTAL-1) loaded <= 1'b1;
    end
    if (reset) begin
        state<=H_WAIT; idx<=0; chk_i<=0; poll<='0;
        table_ready<=0; restored_r<=0; save_pending<=0;
        wram_addr<=0; wram_wdata<=0; wram_wr_hi<=0; wram_wr_lo<=0;
        ioctl_upload_req<=0;
    end else begin
        if (save_req && !save_req_d) begin
            if (table_ready) save_pending <= 1'b1;
            else save_refused <= 1'b1;
        end
        case(state)        H_WAIT: begin
            poll <= poll + 1'b1;
            if (&poll) begin chk_i<=0; state<=H_CHK_ADDR; end
        end
        H_CHK_ADDR: begin wram_addr<=cur_word_idx; state<=H_CHK_WAIT; end
        H_CHK_WAIT: if (wram_grant) state<=H_CHK_DATA;
        H_CHK_DATA: begin
            if (cur_byte != chk_val_of(chk_i)) state<=H_WAIT;
            else if ((B1_LEN==0 && chk_i==1) || (B1_LEN!=0 && chk_i==3)) begin
                table_ready<=1'b1; idx<=0;
                if (loaded && !restored_r) state<=H_INJ_ADDR;
                else state<=H_IDLE;
            end else begin chk_i<=chk_i+1'b1; state<=H_CHK_ADDR; end
        end
        H_INJ_ADDR: begin
            wram_addr<=cur_word_idx; wram_wdata<=nvram[idx[6:0]];
            wram_wr_hi<=cur_even; wram_wr_lo<=~cur_even; state<=H_INJ_WR;
        end
        H_INJ_WR: if (wram_grant) begin
            wram_wr_hi<=0; wram_wr_lo<=0;
            if (idx==TOTAL-1) begin restored_r<=1'b1; state<=H_IDLE; end
            else begin idx<=idx+1'b1; state<=H_INJ_ADDR; end
        end
        H_IDLE: if (save_pending) begin save_pending<=0; idx<=0; state<=H_SNAP_ADDR; end
        H_SNAP_ADDR: begin wram_addr<=cur_word_idx; state<=H_SNAP_WAIT; end
        H_SNAP_WAIT: if (wram_grant) state<=H_SNAP_DATA;
        H_SNAP_DATA: begin
            nvram[idx[6:0]]<=cur_byte;
            if (idx==TOTAL-1) state<=H_REQ;
            else begin idx<=idx+1'b1; state<=H_SNAP_ADDR; end
        end
        H_REQ: begin ioctl_upload_req<=1'b1; state<=H_WAIT_UP; end
        H_WAIT_UP: if (ioctl_upload) begin ioctl_upload_req<=0; state<=H_SAVE; end
        H_SAVE: if (!ioctl_upload) begin save_done<=1'b1; state<=H_IDLE; end
        default: state<=H_WAIT;
        endcase
    end
end
endmodule