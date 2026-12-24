// Same-clock boot image -> masked 32-bit controller write adapter.
// One word of staging and at most one accepted command outstanding. The
// controller MUST respond exactly once, no earlier than the cycle following
// command acceptance. A successful response means the masked write is durable
// and ordered before subsequent reads. Request acceptance alone is not commit.
// Common cold reset may cancel traffic only if the physical controller is also
// reset/drained. Warm abort preserves any offered request, retires its response
// and prevents a new session from starting until the old transaction is done.
// Unsolicited responses quarantine the port: only common cold reset recovers.
// An untagged stale response coinciding with a legitimate outstanding command
// cannot be identified here: exact response ownership is a controller contract.
// No raw vendor pins or CDC. Address is an aligned IMAGE-RELATIVE byte offset;
// mask bit n writes address mem_addr+n, data[8*n +: 8]. Controller owns mapping.
module bf_boot_write_drain #(parameter integer ADDR_W=20)(
    input wire clk,cold_rst,memory_initialized,session_begin,
    input wire [31:0] image_bytes,
    input wire abort_load,
    output wire memory_accept_start,session_active,draining,quarantined,
    input wire wr_valid,
    output wire wr_ready,
    input wire [ADDR_W-1:0] wr_addr,
    input wire [7:0] wr_data,
    input wire commit_valid,
    output wire commit_ready,
    output wire mem_valid,
    input wire mem_ready,
    output wire [ADDR_W-1:0] mem_addr,
    output wire [31:0] mem_data,
    output wire [3:0] mem_mask,
    input wire mem_rsp_valid,
    output wire mem_rsp_ready,
    input wire mem_rsp_error,
    output reg fault_event,
    output reg [2:0] fault_code
);
    localparam [1:0] IDLE=0, PACK=1, SEND=2, WAIT_RSP=3;
    localparam [2:0] BAD_LENGTH=1, BAD_WRITE=2, BAD_COMMIT=3, ABORTED=4,
                     WRITE_ERROR=5, STRAY_RESPONSE=6, BAD_START=7;
    localparam [31:0] CAPACITY=32'd1<<ADDR_W;
    localparam [ADDR_W-1:0] WORD_ALIGN_MASK=~32'd3;
    reg [1:0] state;
    reg discard,quarantine;
    reg [ADDR_W:0] count_q,length_q;
    reg [ADDR_W-1:0] word_addr;
    reg [31:0] word_data;
    reg [3:0] word_mask;

    wire stop=abort_load || !memory_initialized;
    assign session_active=!cold_rst && state!=IDLE;
    assign quarantined=quarantine;
    assign memory_accept_start=!cold_rst && state==IDLE &&
                               !quarantine && !stop && !mem_rsp_valid;
    assign wr_ready=!cold_rst && state==PACK && !discard && !quarantine &&
                    !stop && !commit_valid && count_q<length_q;
    wire accepted=wr_valid && wr_ready;
    wire length_ok=image_bytes!=0 && image_bytes<=CAPACITY;
    wire stray=mem_rsp_valid && state!=WAIT_RSP;
    wire bad_start=session_begin && !memory_accept_start;
    wire bad_length=session_begin && memory_accept_start && !length_ok;
    wire live_session=state!=IDLE && !discard && !stop;
    wire bad_write=(state==IDLE && wr_valid) ||
                   (live_session && wr_valid && (count_q==length_q ||
                    (accepted && wr_addr!=count_q[ADDR_W-1:0])));
    wire bad_commit=(state==IDLE && commit_valid) ||
                    (live_session && commit_valid && count_q!=length_q);
    wire write_error=state==WAIT_RSP && mem_rsp_valid && mem_rsp_error;
    wire [2:0] local_fault=stray ? STRAY_RESPONSE :
        bad_start ? BAD_START : bad_length ? BAD_LENGTH :
        bad_write ? BAD_WRITE : bad_commit ? BAD_COMMIT :
        write_error ? WRITE_ERROR : 3'd0;
    // Keep the prioritized diagnostic encoder independent of fault presence.
    // These bitwise expressions implement exact four-state code nonzero
    // without a serialized priority-code mux in the cancellation path.
    function automatic fault_nonzero(input s,a,l,w,c,e);
        reg f2,f1,f0;
        begin
            f2=s|a|(~(l|w|c)&e);
            f1=s|a|(~l&(w|c));
            f0=(~s)&(a|l|((~w)&(c|e)));
            fault_nonzero=f2|f1|f0;
        end
    endfunction
    wire local_fault_present=fault_nonzero(stray,bad_start,bad_length,
                                           bad_write,bad_commit,write_error);
    wire cancel=stop || discard || quarantine || local_fault_present;
    wire response_retire=mem_rsp_valid && mem_rsp_ready;
    assign draining=!cold_rst && (state==SEND || state==WAIT_RSP) && cancel;
    // Never gate an already offered command with abort/fault/reset-of-client.
    assign mem_valid=!cold_rst && state==SEND;
    assign mem_addr=word_addr;
    assign mem_data=word_data;
    assign mem_mask=word_mask;
    assign mem_rsp_ready=!cold_rst && state==WAIT_RSP;
    // Both count agreement and an empty staging word are required; SEND and
    // WAIT_RSP cannot commit even with every byte accepted by this adapter.
    assign commit_ready=!cold_rst && state==PACK && !cancel &&
                        count_q==length_q && word_mask==0;

    initial if(ADDR_W<2 || ADDR_W>31)
        $fatal(1,"Invalid boot write drain address width");

    always @(posedge clk) begin
        if(cold_rst) begin
            state<=IDLE; discard<=0; quarantine<=0;
            count_q<=0; length_q<=0; word_addr<=0;word_data<=0;word_mask<=0;
            fault_event<=0;fault_code<=0;
        end else begin
            // Registered local fault notification: feeding it back as
            // abort_load cannot create a wr_ready/abort combinational loop.
            fault_event<=0;
            if(stray && !quarantine) begin
                quarantine<=1;
                fault_event<=1;
            end
            if(local_fault_present && (fault_code==0 ||
                                  (session_begin && memory_accept_start))) begin
                fault_code<=local_fault;
                fault_event<=1;
            end else if(stop && state!=IDLE && fault_code==0) begin
                fault_code<=ABORTED;
            end
            case(state)
              IDLE: begin
                  discard<=0;word_mask<=0;
                  // A new valid session clears historical fault evidence.
                  if(session_begin && memory_accept_start && length_ok &&
                     !local_fault_present) begin
                      state<=PACK;
                      count_q<=0;length_q<=(ADDR_W+1)'(image_bytes);
                      fault_code<=0;
                  end
              end
              PACK: begin
                  if(cancel || (commit_valid && commit_ready)) begin
                      state<=IDLE;discard<=0;word_mask<=0;
                  end else if(accepted) begin
                      count_q<=count_q+1'b1;
                      // Fixed little-endian lane mapping for portable memory;
                      // any vendor-specific lane permutation is downstream.
                      if(count_q[1:0]==0) begin
                          word_addr<=count_q[ADDR_W-1:0] & WORD_ALIGN_MASK;
                          word_data<={24'b0,wr_data};word_mask<=4'b0001;
                      end else begin
                          case(count_q[1:0])
                            2'd1: begin word_data[15:8]<=wr_data;word_mask[1]<=1;end
                            2'd2: begin word_data[23:16]<=wr_data;word_mask[2]<=1;end
                            default: begin word_data[31:24]<=wr_data;word_mask[3]<=1;end
                          endcase
                      end
                      if(count_q[1:0]==3 || count_q==length_q-1'b1)
                          state<=SEND;
                  end
              end
              SEND: begin
                  if(cancel) discard<=1;
                  if(mem_ready) state<=WAIT_RSP;
              end
              WAIT_RSP: begin
                  if(cancel) discard<=1;
                  if(response_retire) begin
                      word_mask<=0;
                      if(cancel) begin state<=IDLE;discard<=0;end
                      else state<=PACK;
                  end
              end
              default: state<=IDLE;
            endcase
        end
    end
endmodule
