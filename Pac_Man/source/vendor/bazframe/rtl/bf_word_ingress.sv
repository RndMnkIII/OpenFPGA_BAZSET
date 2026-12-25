// Single-clock, non-backpressurable 32-bit write capture for a neutral byte
// image session. Not a vendor bus decoder or physical memory controller.
//
// write_offset is an image-relative byte offset, NOT a bus/word address.
// write_mask[n] qualifies address write_offset+n, regardless of MSB_FIRST.
// Each word must cover the next four bytes, except the final word, which
// must have exactly the contiguous low-address mask for its remaining bytes.
// MSB_FIRST=0: data[7:0] is the lowest address. MSB_FIRST=1: data[31:24] is.
// An ingress cannot sustain an unrestricted word/cycle source against a
// byte/cycle sink; size FIFO_WORDS from verified host pacing/stall bounds.
// Overflow is a fatal session fault, never silent truncation or overwrite.
//
// session_start is a qualified one-cycle pulse (after old host/controller
// traffic has drained); it may not overlap any incoming write. Start before
// the source can send bytes. Session abort/overflow discards ONLY local FIFO
// contents: already forwarded writes still require external cancel/drain.
// fault_event is immediate for malformed framing/abort, and a registered
// pulse after overflow. The latter avoids byte_ready -> abort -> byte_ready
// feedback with a downstream loader. Overflow can forward an older valid
// nonterminal byte on the fault edge, but cannot accept the overflowing word.
// fault_code is sticky first fault (cleared by valid new start or reset).
// Invalidate image qualification on fault_event, including after last byte.
// session_done means all declared bytes were forwarded, NOT host transport
// complete, CRC correct or physical memory committed. Keep these independent.
module bf_word_ingress #(
    parameter integer ADDR_W=20,
    parameter integer FIFO_WORDS=4,
    parameter bit MSB_FIRST=0,
    // Default retains the public invalid-zero payload contract.
    // A private composed loader may consume raw lane data only on accept.
    parameter bit MASK_INVALID_DATA=1'b1
) (
    input wire clk,rst,
    input wire session_start,session_abort,
    input wire [31:0] expected_bytes,
    output wire session_ready,
    output reg session_active,session_done,
    input wire write_strobe,
    input wire [31:0] write_offset,write_data,
    input wire [3:0] write_mask,
    output wire write_accepted,
    output wire byte_valid,
    input wire byte_ready,
    output wire [7:0] byte_data,
    output wire byte_last,
    // Independent write/abort invalidation path; the caller must guarantee
    // that an accepted session_start cannot itself be malformed.
    output wire fault_event,write_abort,
    output reg [2:0] fault_code,
    output wire [31:0] bytes_captured,bytes_emitted
);
    localparam [31:0] CAPACITY=32'd1<<ADDR_W;
    localparam integer PTR_W=FIFO_WORDS<=1?1:$clog2(FIFO_WORDS);
    localparam integer COUNT_W=FIFO_WORDS<=1?1:$clog2(FIFO_WORDS+1);
    localparam [PTR_W-1:0] LAST_PTR=PTR_W'(FIFO_WORDS-1);
    localparam [COUNT_W-1:0] FULL_COUNT=COUNT_W'(FIFO_WORDS);
    localparam [2:0] BAD_START=1,BAD_WRITE=2,OVERFLOW=3,ABORTED=4;
    reg [31:0] fifo[0:FIFO_WORDS-1];
    reg [PTR_W-1:0] rd_ptr,wr_ptr;
    reg [COUNT_W-1:0] used;
    reg [1:0] lane;
    reg overflow_event;
    reg [ADDR_W:0] length_q,captured_q,emitted_q;
    wire [ADDR_W:0] remaining=length_q-captured_q;
    wire [3:0] needed_mask=remaining==1 ? 4'b0001 :
                           remaining==2 ? 4'b0011 :
                           remaining==3 ? 4'b0111 : 4'b1111;
    wire [ADDR_W:0] capture_count=remaining<4 ? remaining : (ADDR_W+1)'(4);
    assign bytes_captured=32'(captured_q);
    assign bytes_emitted=32'(emitted_q);
    assign session_ready=!rst && !session_active && !session_abort && !overflow_event;
    wire start_ok=session_start && session_ready && !write_strobe &&
                  expected_bytes!=0 && expected_bytes<=CAPACITY;
    wire framing_ok=session_active && captured_q<length_q &&
                    write_offset==bytes_captured && write_mask==needed_mask;
    wire final_byte=emitted_q==length_q-1'b1;
    wire raw_valid=!rst && session_active && used!=0;
    // Only a same-edge completed word bypasses a full-queue condition.
    // This is independent of fault_event, avoiding a combinational cycle.
    wire potential_pop=raw_valid && byte_ready && (lane==3 || final_byte);
    wire no_space=used==FULL_COUNT && !potential_pop;
    wire [2:0] immediate_fault=session_abort ? ABORTED :
                              session_start && !start_ok ? BAD_START :
                              write_strobe && !framing_ok ? BAD_WRITE : 3'd0;
    wire overflow_now=!rst && write_strobe && framing_ok && no_space &&
                      immediate_fault==0 && !overflow_event;
    wire [2:0] new_fault=immediate_fault!=0 ? immediate_fault :
                         overflow_now ? OVERFLOW : 3'd0;
    assign fault_event=!rst && (immediate_fault!=0 || overflow_event);
    // This output deliberately does not depend on session_start: composing
    // with a loader whose start_ready gates abort would otherwise form a loop.
    assign write_abort=!rst && (session_abort || (write_strobe && !framing_ok) || overflow_event);
    assign write_accepted=!rst && write_strobe && framing_ok && !fault_event && !overflow_now;
    assign byte_valid=raw_valid && !fault_event;
    assign byte_last=byte_valid && final_byte;
    wire [31:0] head=fifo[rd_ptr];
    reg [7:0] lane_data;
    always @* begin
        case(lane)
          2'd0: lane_data=MSB_FIRST ? head[31:24] : head[7:0];
          2'd1: lane_data=MSB_FIRST ? head[23:16] : head[15:8];
          2'd2: lane_data=MSB_FIRST ? head[15:8] : head[23:16];
          default: lane_data=MSB_FIRST ? head[7:0] : head[31:24];
        endcase
    end
    assign byte_data=MASK_INVALID_DATA ? (byte_valid ? lane_data : 8'd0) : lane_data;
    wire emit=byte_valid && byte_ready;
    wire pop=emit && (lane==3 || final_byte);
    initial begin
        if(ADDR_W<2 || ADDR_W>31) $fatal(1,"ADDR_W must be 2..31");
        if(FIFO_WORDS<1 || FIFO_WORDS>1024) $fatal(1,"FIFO_WORDS must be 1..1024");
    end
    // Payload FIFO is deliberately not reset; data is invisible unless valid.
    always @(posedge clk) begin
        if(write_accepted) fifo[wr_ptr]<=write_data;
    end
    always @(posedge clk) begin
        if(rst) begin
            rd_ptr<=0;wr_ptr<=0;used<=0;lane<=0;
            session_active<=0;session_done<=0;fault_code<=0;overflow_event<=0;
            captured_q<=0;emitted_q<=0;length_q<=0;
        end else if(new_fault!=0) begin
            rd_ptr<=0;wr_ptr<=0;used<=0;lane<=0;
            session_active<=0;session_done<=0;overflow_event<=overflow_now;
            // Overflow may coincide with one accepted older nonterminal byte.
            // Account for that genuine handshake; do not report its word lost.
            if(emit) emitted_q<=emitted_q+1'b1;
            if(fault_code==0) fault_code<=new_fault;
        end else if(start_ok) begin
            rd_ptr<=0;wr_ptr<=0;used<=0;lane<=0;
            session_active<=1;session_done<=0;fault_code<=0;overflow_event<=0;
            captured_q<=0;emitted_q<=0;length_q<=(ADDR_W+1)'(expected_bytes);
        end else begin
            overflow_event<=0;
            if(write_accepted) begin
                wr_ptr<=wr_ptr==LAST_PTR ? 0 : wr_ptr+1'b1;
                captured_q<=captured_q+capture_count;
            end
            if(emit) begin
                emitted_q<=emitted_q+1'b1;
                if(pop) begin
                    rd_ptr<=rd_ptr==LAST_PTR ? 0 : rd_ptr+1'b1;
                    lane<=0;
                end else lane<=lane+1'b1;
                if(final_byte) begin
                    session_active<=0;session_done<=1;
                end
            end
            case({write_accepted,pop})
              2'b10:used<=used+1'b1;
              2'b01:used<=used-1'b1;
              default:begin end
            endcase
        end
    end
endmodule
