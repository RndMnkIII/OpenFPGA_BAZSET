// Experimental APF stream receiver, NOT CDC or final slot/physical driver.
// One normalized clock domain. All byte addresses are full 32 bits.
// A backend retirement must mean every byte of its word is durably committed.
module p025_batch_loader #(
    parameter logic [31:0] ALLOWED0=32'd46661664, ALLOWED1=32'd55050272, ALLOWED2=32'd67633184,
    parameter integer FIFO_LG = 5,
    parameter logic [31:0] ID_RAW_SIZE=32'd84410400, ID_HOT_SIZE=32'd85458976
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
    output logic [1:0] id_session_match,id_accepted_match,id_issued_match,id_retired_match,
    output logic fifo_credit,
    output logic [FIFO_LG:0] fifo_high_water
);
    // P1102b: all accepted byte sizes are word aligned and bounded by the
    // legal input-size set. Store only the significant word-address bits.
    // The public byte counters, full malformed-size/address checks, phases,
    // and exact retirement semantics remain unchanged.
    localparam [31:0] MAX_01=ALLOWED0>ALLOWED1?ALLOWED0:ALLOWED1;
    localparam [31:0] MAX_PAR=MAX_01>ALLOWED2?MAX_01:ALLOWED2;
    localparam [31:0] MAX_BYTES=MAX_PAR > 32'd84410400 ? MAX_PAR : 32'd84410400;
    localparam integer WORD_W=$clog2({1'b0,MAX_BYTES[31:2]}+31'd1);
    logic [WORD_W-1:0] accepted_words,issued_words,retired_words,expected_words,penultimate_words,mem_addr_words;
    logic [WORD_W-1:0] next_accepted_words,next_issued_words,next_retired_words;
    assign accepted_bytes={{(30-WORD_W){1'b0}},accepted_words,2'b0};
    assign issued_bytes={{(30-WORD_W){1'b0}},issued_words,2'b0};
    assign retired_bytes={{(30-WORD_W){1'b0}},retired_words,2'b0};
    assign session_expected_bytes={{(30-WORD_W){1'b0}},expected_words,2'b0};
    assign mem_addr={{(30-WORD_W){1'b0}},mem_addr_words,2'b0};
    assign next_issued_words=issued_words+1'b1;
    assign next_retired_words=retired_words+WORD_W'(mem_count);
    localparam int DEPTH=1<<FIFO_LG;
    localparam logic [FIFO_LG:0] FULL_COUNT=(FIFO_LG+1)'(DEPTH);
    typedef enum logic [2:0] {IDLE,RECEIVE,DRAIN,VERIFY,READY,RUN,FAULT} phase_t;
    phase_t phase;
    logic [31:0] words[DEPTH];
    logic [FIFO_LG-1:0] rptr,wptr;
    logic [FIFO_LG:0] used,next_used;
    // Equivalent to accepted-issued credit in all reachable non-FAULT states.
    // Full queue admission remains conservative even on a same-edge pop.
    assign fifo_credit=(used<FULL_COUNT);
    logic push,pop,active_stream,bad_addr;
    logic [31:0] next_accepted;
    // P620: terminal states are exact for aligned, bounded +4 admissions.
    // Keep the full address equality check; remove the variable magnitude
    // comparator and post-push adder from the common fault/control cone.
    logic accepted_at_end, accepted_is_last;
    wire [31:0] session_penultimate_addr={{(30-WORD_W){1'b0}},penultimate_words,2'b0};
    always_ff @(posedge clk) begin
      if(rst) begin
        accepted_at_end<=1; accepted_is_last<=0; penultimate_words<=0;
      end else if(clear_session) begin
        if(!mem_req&&!mem_retire) begin
          accepted_at_end<=1;accepted_is_last<=0;penultimate_words<=0;
        end
      end else if(!bad) begin
        if(begin_valid&&begin_status==0) begin
          accepted_at_end<=0;accepted_is_last<=0;
          penultimate_words<=begin_size[WORD_W+1:2]-WORD_W'(2);
        end else if(active_stream&&push) begin
          accepted_at_end<=accepted_is_last;
          accepted_is_last<=accepted_bytes==session_penultimate_addr;
        end
      end
    end
    logic [1:0] collected;
    logic bad,late_bad;
    logic [3:0] reason;

    always_comb begin
        // A fresh command never reopens an active or failed transaction.
        if (begin_slot!=0 || begin_size[47:32]!=0 ||
           (begin_size[31:0]!=ALLOWED0 && begin_size[31:0]!=ALLOWED1 && begin_size[31:0]!=ALLOWED2 && begin_size[31:0]!=32'd48758816 && begin_size[31:0]!=32'd50855968 && begin_size[31:0]!=32'd69730336 && begin_size[31:0]!=32'd73924640 && begin_size[31:0]!=32'd57147424 && begin_size[31:0]!=32'd84410400) ||
            begin_size[31:0]<32 || begin_size[3:0]!=0) begin_status=1;
        else if(phase!=IDLE || !memory_ready || mem_req || mem_retire || clear_session)
            begin_status=2;
        else begin_status=0;

        active_stream=(phase==RECEIVE || phase==DRAIN);
        pop=active_stream && memory_ready && !mem_req && !mem_retire && used!=0 &&
            !clear_session;
        bad_addr=bridge_addr!=accepted_bytes || bridge_addr[1:0]!=0 ||
            accepted_at_end;
        push=(phase==RECEIVE) && bridge_valid && !bad_addr &&
            (used!=FULL_COUNT || pop) && memory_ready && !clear_session;
        next_accepted_words=accepted_words+WORD_W'(push);
        next_accepted={{(30-WORD_W){1'b0}},next_accepted_words,2'b0};
        next_used=used+(push? (FIFO_LG+1)'(1): (FIFO_LG+1)'(0))-
                       (pop? (FIFO_LG+1)'(1): (FIFO_LG+1)'(0));
        bad=0;reason=0;
        if(phase!=IDLE && phase!=FAULT && !memory_ready) begin bad=1;reason=1; end
        else if(bridge_valid && phase!=FAULT &&
            (phase!=RECEIVE || bad_addr)) begin bad=1;reason=2; end
        else if(bridge_valid && phase==RECEIVE && !push) begin bad=1;reason=3; end
        else if(host_finish && phase!=FAULT &&
            (phase!=RECEIVE || !(push ? accepted_is_last : accepted_at_end))) begin bad=1;reason=4; end
        else if(mem_retire && !mem_req && active_stream) begin bad=1;reason=5; end
        else if(phase==VERIFY && verify_valid && !verify_ok) begin bad=1;reason=6; end
        // No setup_done visibility or release after asynchronous host error
        // in this normalized interface (actual CDC/reset sequencing external).
        fault=(phase==FAULT);
        verify_req=(phase==VERIFY);
        // In READY/RUN the RECEIVE/VERIFY-only fault terms cannot matter.
        // Keep immediate late command rejection and memory/reset hold; do not
        // route the wide accepted-count/address checks through the run interlock.
        late_bad=0;
        if(bridge_valid) late_bad=1;
        else if(host_finish) late_bad=1;
        setup_done=(phase==READY || phase==RUN) && memory_ready && !late_bad && !clear_session;
        game_reset=!(phase==RUN && memory_ready && !reset_enter && !late_bad && !clear_session);
    end

    // Match flags are updated with the exact same event and next value as
    // their full-width counters. No delayed sample, no relaxed fault gate.
    function automatic logic [1:0] id_match(input logic [31:0] n);
      return {n==ID_HOT_SIZE,n==ID_RAW_SIZE};
    endfunction
    always_ff @(posedge clk) begin
      if(rst)begin
        id_session_match<=id_match(0);id_accepted_match<=id_match(0);
        id_issued_match<=id_match(0);id_retired_match<=id_match(0);
      end else begin
        if(mem_req&&mem_retire)
          id_retired_match<=id_match({{(30-WORD_W){1'b0}},next_retired_words,2'b0});
        if(clear_session)begin
          if(!mem_req&&!mem_retire)begin
            id_session_match<=id_match(0);id_accepted_match<=id_match(0);
            id_issued_match<=id_match(0);id_retired_match<=id_match(0);
          end
        end else if(!bad)begin
          if(begin_valid&&begin_status==0)begin
            id_session_match<=id_match(begin_size[31:0]);id_accepted_match<=id_match(0);
            id_issued_match<=id_match(0);id_retired_match<=id_match(0);
          end
          if(active_stream)begin
            if(push)id_accepted_match<={accepted_bytes==(ID_HOT_SIZE-32'd4),accepted_bytes==(ID_RAW_SIZE-32'd4)};
            if(pop)id_issued_match<={issued_bytes==(ID_HOT_SIZE-32'd4),issued_bytes==(ID_RAW_SIZE-32'd4)};
          end
        end
      end
    end
    // Speculative FIFO payload capture only while no memory request
    // is outstanding. The original pop/phase/fault logic still
    // exclusively determines whether the word is committed/issued.
    // Faulted or cleared partial lines are never consumed; each new
    // four-word request overwrites every byte before mem_req rises.
    always_ff @(posedge clk) begin
      if(rst)mem_line<=0;
      else if(active_stream && !mem_req && !mem_retire && used!=0)
        mem_line[collected*32+:32]<=words[rptr];
    end
    always_ff @(posedge clk) begin
        if(rst) begin
            phase<=IDLE; expected_words<=0; mem_req<=0; mem_addr_words<=0;mem_data<=0;
            collected<=0;mem_count<=0;
            accepted_words<=0;issued_words<=0;retired_words<=0;
            rptr<=0;wptr<=0;used<=0;fifo_high_water<=0;fault_code<=0;
        end else begin
            // Do not cancel a launched memory operation even during an abort.
            // Retry only after this request retires and backend done falls.
            if(mem_req && mem_retire) begin
                mem_req<=0;
                retired_words<=next_retired_words;
            end
            if(clear_session) begin
                used<=0; rptr<=0;wptr<=0;collected<=0;
                if(mem_req || mem_retire) begin phase<=FAULT;fault_code<=7; end
                else begin
                    phase<=IDLE;fault_code<=0;expected_words<=0;
                    accepted_words<=0;issued_words<=0;retired_words<=0;fifo_high_water<=0;
                end
            end else if(bad) begin
                // Any queued, not-yet-issued bytes cease to be eligible.
                phase<=FAULT;fault_code<=reason;used<=0;rptr<=0;wptr<=0;collected<=0;
            end else begin
                if(begin_valid && begin_status==0) begin
                    phase<=RECEIVE;expected_words<=begin_size[WORD_W+1:2];accepted_words<=0;issued_words<=0;retired_words<=0;
                    used<=0;rptr<=0;wptr<=0;fifo_high_water<=0;fault_code<=0;collected<=0;
                end
                if(active_stream) begin
                    used<=next_used;
                    if(next_used>fifo_high_water) fifo_high_water<=next_used;
                    if(push) begin
                        words[wptr]<=bridge_data; wptr<=wptr+1'b1;
                        accepted_words<=next_accepted_words;
                    end
                    if(pop) begin
                        // Read one FIFO word per clock; never acknowledge gathering.
                        if(collected==0)begin mem_data<=words[rptr];mem_addr_words<=issued_words;end
                        if(issued_bytes<32)begin mem_count<=1;mem_req<=1;collected<=0;end
                        else if(collected==3)begin mem_count<=4;mem_req<=1;collected<=0;end
                        else collected<=collected+1'b1;
                        issued_words<=next_issued_words;rptr<=rptr+1'b1;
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
