// Experimental APF stream receiver, NOT CDC or final slot/physical driver.
// One normalized clock domain. All byte addresses are full 32 bits.
// A backend retirement must mean every byte of its word is durably committed.
module p025_batch_loader #(
    parameter logic [31:0] ALLOWED0=32'd46661664, ALLOWED1=32'd55050272, ALLOWED2=32'd67633184,
    parameter integer FIFO_LG = 5
)(
    input logic clk, rst, memory_ready,
    // Begin request is the normalized slot write command (0082).
    input logic begin_valid,
    input logic [15:0] begin_slot,
    input logic [47:0] begin_size,
    output logic [1:0] begin_status, // 0 accepted, 1 invalid, 2 busy
    input logic bridge_valid,
    input logic [31:0] bridge_addr, bridge_data,
    // No ready signal: APF bridge cannot stall. Overflow is a fatal error.
    input logic host_finish, // 008F, after all writes
    input logic reset_enter, reset_exit, // 0010 / 0011
    input logic clear_session, // abort/retry only after backend quiescent
    output logic mem_req,
    output logic [31:0] mem_addr, mem_data, // big-endian byte order unmodified
    output logic [127:0] mem_line,
    output logic [2:0] mem_count,
    input logic mem_retire,
    output logic verify_req,
    // External verifier: validates actual loader/header/asset integrity.
    input logic verify_valid, verify_ok,
    output logic setup_done, game_reset, fault,
    output logic [3:0] fault_code,
    output logic [31:0] accepted_bytes, issued_bytes, retired_bytes, session_expected_bytes,
    output logic [FIFO_LG:0] fifo_high_water
);
    localparam int DEPTH=1<<FIFO_LG;
    localparam logic [FIFO_LG:0] FULL_COUNT=(FIFO_LG+1)'(DEPTH);
    typedef enum logic [2:0] {IDLE,RECEIVE,DRAIN,VERIFY,READY,RUN,FAULT} phase_t;
    phase_t phase;
    logic [31:0] words[DEPTH];
    logic [FIFO_LG-1:0] rptr,wptr;
    logic [FIFO_LG:0] used,next_used;
    logic push,pop,active_stream,bad_addr;
    logic [31:0] next_accepted;
    logic [1:0] collected;
    logic bad;
    logic [3:0] reason;

    always_comb begin
        // A fresh command never reopens an active or failed transaction.
        if (begin_slot!=0 || begin_size[47:32]!=0 ||
           (begin_size[31:0]!=ALLOWED0 && begin_size[31:0]!=ALLOWED1 && begin_size[31:0]!=ALLOWED2) ||
            begin_size[31:0]<32 || begin_size[3:0]!=0) begin_status=1;
        else if(phase!=IDLE || !memory_ready || mem_req || mem_retire || clear_session)
            begin_status=2;
        else begin_status=0;

        active_stream=(phase==RECEIVE || phase==DRAIN);
        pop=active_stream && memory_ready && !mem_req && !mem_retire && used!=0 &&
            !clear_session;
        bad_addr=bridge_addr!=accepted_bytes || bridge_addr[1:0]!=0 ||
            accepted_bytes>=session_expected_bytes;
        push=(phase==RECEIVE) && bridge_valid && !bad_addr &&
            (used!=FULL_COUNT || pop) && memory_ready && !clear_session;
        next_accepted=accepted_bytes+(push?32'd4:32'd0);
        next_used=used+(push? (FIFO_LG+1)'(1): (FIFO_LG+1)'(0))-
                       (pop? (FIFO_LG+1)'(1): (FIFO_LG+1)'(0));
        bad=0;reason=0;
        if(phase!=IDLE && phase!=FAULT && !memory_ready) begin bad=1;reason=1; end
        else if(bridge_valid && phase!=FAULT &&
            (phase!=RECEIVE || bad_addr)) begin bad=1;reason=2; end
        else if(bridge_valid && phase==RECEIVE && !push) begin bad=1;reason=3; end
        else if(host_finish && phase!=FAULT &&
            (phase!=RECEIVE || next_accepted!=session_expected_bytes)) begin bad=1;reason=4; end
        else if(mem_retire && !mem_req && active_stream) begin bad=1;reason=5; end
        else if(phase==VERIFY && verify_valid && !verify_ok) begin bad=1;reason=6; end
        // No setup_done visibility or release after asynchronous host error
        // in this normalized interface (actual CDC/reset sequencing external).
        fault=(phase==FAULT);
        verify_req=(phase==VERIFY);
        setup_done=(phase==READY || phase==RUN) && memory_ready && !bad && !clear_session;
        game_reset=!(phase==RUN && memory_ready && !reset_enter && !bad && !clear_session);
    end

    always_ff @(posedge clk) begin
        if(rst) begin
            phase<=IDLE; session_expected_bytes<=0; mem_req<=0; mem_addr<=0;mem_data<=0;
            collected<=0;mem_line<=0;mem_count<=0;
            accepted_bytes<=0;issued_bytes<=0;retired_bytes<=0;
            rptr<=0;wptr<=0;used<=0;fifo_high_water<=0;fault_code<=0;
        end else begin
            // Do not cancel a launched memory operation even during an abort.
            // Retry only after this request retires and backend done falls.
            if(mem_req && mem_retire) begin
                mem_req<=0;
                retired_bytes<=retired_bytes+{27'b0,mem_count,2'b0};
            end
            if(clear_session) begin
                used<=0; rptr<=0;wptr<=0;collected<=0;
                if(mem_req || mem_retire) begin phase<=FAULT;fault_code<=7; end
                else begin
                    phase<=IDLE;fault_code<=0;session_expected_bytes<=0;
                    accepted_bytes<=0;issued_bytes<=0;retired_bytes<=0;fifo_high_water<=0;
                end
            end else if(bad) begin
                // Any queued, not-yet-issued bytes cease to be eligible.
                phase<=FAULT;fault_code<=reason;used<=0;rptr<=0;wptr<=0;collected<=0;
            end else begin
                if(begin_valid && begin_status==0) begin
                    phase<=RECEIVE;session_expected_bytes<=begin_size[31:0];accepted_bytes<=0;issued_bytes<=0;retired_bytes<=0;
                    used<=0;rptr<=0;wptr<=0;fifo_high_water<=0;fault_code<=0;collected<=0;
                end
                if(active_stream) begin
                    used<=next_used;
                    if(next_used>fifo_high_water) fifo_high_water<=next_used;
                    if(push) begin
                        words[wptr]<=bridge_data; wptr<=wptr+1'b1;
                        accepted_bytes<=next_accepted;
                    end
                    if(pop) begin
                        // Read one FIFO word per clock; never acknowledge gathering.
                        mem_line[collected*32+:32]<=words[rptr];
                        if(collected==0)begin mem_data<=words[rptr];mem_addr<=issued_bytes;end
                        if(issued_bytes<32)begin mem_count<=1;mem_req<=1;collected<=0;end
                        else if(collected==3)begin mem_count<=4;mem_req<=1;collected<=0;end
                        else collected<=collected+1'b1;
                        issued_bytes<=issued_bytes+32'd4;rptr<=rptr+1'b1;
                    end
                end
                if(phase==RECEIVE && host_finish) phase<=DRAIN;
                if(phase==DRAIN && used==0 && !mem_req && !mem_retire &&
                    retired_bytes==session_expected_bytes && issued_bytes==session_expected_bytes)
                    phase<=VERIFY;
                if(phase==VERIFY && verify_valid && verify_ok) phase<=READY;
                if(phase==READY && reset_exit && !reset_enter) phase<=RUN;
                if(phase==RUN && reset_enter) phase<=READY; // warm hold, memory retained
            end
        end
    end
endmodule
