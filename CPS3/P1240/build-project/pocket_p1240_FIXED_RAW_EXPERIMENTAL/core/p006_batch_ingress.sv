// P004 ordered host-to-game CDC candidate around unchanged P003 receiver.
// All host inputs are SINGLE HOST-CLOCK pulses from APF command parser/data port.
// Common reset must also abort/drain external memory backend.
module p006_batch_ingress #(
    parameter int ASYNC_LG=6,
    parameter int LOADER_LG=5,
    parameter bit HOST_TIMING_SPLIT=0
)(
    input logic host_clk,sys_clk,reset,memory_ready,
    input logic host_reset_source,bridge_payload_select,
    input logic begin_valid,
    input logic [15:0] begin_slot,
    input logic [47:0] begin_size,
    input logic bridge_valid,
    input logic [31:0] bridge_addr,bridge_data,
    input logic host_finish,reset_enter,reset_exit,clear_session,
    output logic host_online,host_fault,host_setup,host_running,
    output logic begin_response,
    output logic [1:0] begin_status,
    output logic host_link_fault,
    output logic [ASYNC_LG:0] host_high_water,
    output logic mem_req,
    output logic [31:0] mem_addr,mem_data,
    output logic [127:0] mem_line,
    output logic [2:0] mem_count,
    input logic mem_retire,verify_valid,verify_ok,
    output logic verify_req,sys_game_reset,sys_setup,sys_fault,
    output logic [3:0] loader_fault_code,
    output logic [31:0] accepted_bytes,issued_bytes,retired_bytes,session_expected_bytes,
    output logic [1:0] id_session_match,id_accepted_match,id_issued_match,id_retired_match,
    output logic [LOADER_LG:0] loader_high_water
);
    localparam int DEPTH=1<<ASYNC_LG;
    localparam logic [2:0] E_BEGIN=0,E_WORD=1,E_FINISH=2,E_ENTER=3,E_EXIT=4,E_CLEAR=5,E_WORDFIN=6;
    // Async assert, two local rising-edge releases, common reset only.
    (* async_reg="true" *) logic [1:0] hr,sr;
    wire host_cold=HOST_TIMING_SPLIT?host_reset_source:reset;
    always_ff @(posedge host_clk or posedge host_cold)
        if(host_cold) hr<=2'b11; else hr<={hr[0],1'b0};
    always_ff @(posedge sys_clk or posedge reset)
        if(reset) sr<=2'b11; else sr<={sr[0],1'b0};
    wire host_reset=hr[1],sys_reset=sr[1];

    logic [66:0] fifo[DEPTH];
    logic [ASYNC_LG:0] wp,wg,rp,rg;
    (* async_reg="true" *) logic [ASYNC_LG:0] r1,r2,w1,w2;
    (* async_reg="true" *) logic online1,online2,link1,link2;
    function automatic logic [ASYNC_LG:0] gray(input logic [ASYNC_LG:0] p);
        return p^(p>>1);
    endfunction
    function automatic logic [ASYNC_LG:0] ungray(input logic [ASYNC_LG:0] g);
        logic [ASYNC_LG:0] b;
        b[ASYNC_LG]=g[ASYNC_LG];
        for(int i=ASYNC_LG-1;i>=0;i--) b[i]=b[i+1]^g[i];
        return b;
    endfunction
    wire full=(wg=={~r2[ASYNC_LG:ASYNC_LG-1],r2[ASYNC_LG-2:0]});
    wire empty=(rg==w2);
    wire [ASYNC_LG:0] used_after=wp+(ASYNC_LG+1)'(1)-ungray(r2);
    wire [ASYNC_LG:0] wnext=wp+(ASYNC_LG+1)'(1),rnext=rp+(ASYNC_LG+1)'(1);

    logic host_pending;
    logic response_toggle;
    logic [1:0] response_code;
    (* async_reg="true" *) logic resp1,resp2,resp3;
    (* async_reg="true" *) logic [1:0] code1,code2;
    logic seen_response;
    logic event_present,event_invalid;
    logic [66:0] event_word;
    always_comb begin
        // One command or data event per edge, except word+finish is atomic.
        event_present=begin_valid||bridge_valid||host_finish||reset_enter||reset_exit||clear_session;
        // 3-bit count of asserted event inputs (0..6); case equality
        // preserves $countones's treatment of X/Z in four-state simulation.
        event_invalid=({2'b00,(begin_valid===1'b1)}+
                       {2'b00,(bridge_valid===1'b1)}+
                       {2'b00,((host_finish&&!bridge_valid)===1'b1)}+
                       {2'b00,(reset_enter===1'b1)}+
                       {2'b00,(reset_exit===1'b1)}+
                       {2'b00,(clear_session===1'b1)}>3'd1);
        event_word='0;
        if(begin_valid) event_word={E_BEGIN,begin_slot,begin_size};
        else if(bridge_valid) event_word={host_finish?E_WORDFIN:E_WORD,bridge_addr,bridge_data};
        else if(host_finish) event_word={E_FINISH,64'b0};
        else if(reset_enter) event_word={E_ENTER,64'b0};
        else if(reset_exit) event_word={E_EXIT,64'b0};
        else if(clear_session) event_word={E_CLEAR,64'b0};
        host_online=online2&&!host_reset&&!host_cold;
        // Raw APF write selects data, independently from online/fault-gated valid.
        // An accepted BEGIN cannot coincide with a raw asset write: online is
        // required for begin_valid, and while online both events are rejected.
        // Nonpayload event tags do not consume head[63:0].
        if(HOST_TIMING_SPLIT) begin
            if(bridge_payload_select) event_word[63:0]={bridge_addr,bridge_data};
            else event_word[63:0]={begin_slot,begin_size};
        end
    end

    // Write and read a dual-clock RAM; payload remains stable until reader
    // copies into its registered head. Gray pointer bus requires physical CDC constraints.
    always_ff @(posedge host_clk) begin
        if(host_reset) begin
            wp<=0;wg<=0;r1<=0;r2<=0;online1<=0;online2<=0;
            host_link_fault<=0;host_high_water<=0;host_pending<=0;
            resp1<=0;resp2<=0;resp3<=0;seen_response<=0;code1<=0;code2<=0;
            begin_response<=0;begin_status<=2;
        end else begin
            r1<=rg;r2<=r1;online1<=!sys_reset;online2<=online1;
            resp1<=response_toggle;resp2<=resp1;resp3<=resp2;
            code1<=response_code;code2<=code1;
            begin_response<=0;
            if(resp3!=seen_response) begin
                seen_response<=resp3;host_pending<=0;
                begin_response<=1;begin_status<=code2;
            end
            if(event_present && !host_link_fault) begin
                if(!host_online || full || event_invalid || (begin_valid && host_pending))
                    host_link_fault<=1;
                else begin
                    fifo[wp[ASYNC_LG-1:0]]<=event_word;
                    wp<=wnext;wg<=gray(wnext);
                    if(used_after>host_high_water) host_high_water<=used_after;
                    if(begin_valid) host_pending<=1;
                end
            end
        end
    end

    logic [66:0] head;
    logic head_valid,consume,load_head;
    wire [2:0] tag=head[66:64];
    wire word_event=tag==E_WORD || tag==E_WORDFIN;
    logic loader_fault,loader_setup,loader_reset;
    logic [1:0] loader_begin_status;
    wire blocked=link2 || sys_reset || reset;
    // Exact queue occupancy credit, bypassed on loader_fault as before.
    logic credit;
    always_comb begin
        consume=head_valid&&!blocked&&(!word_event||credit||loader_fault);
        load_head=!blocked&&!empty&&(!head_valid||consume);
        sys_fault=link2||loader_fault;
        sys_setup=loader_setup&&!blocked;
        sys_game_reset=loader_reset||blocked;
    end
    always_ff @(posedge sys_clk) begin
        if(sys_reset) begin
            rp<=0;rg<=0;w1<=0;w2<=0;head_valid<=0;head<=0;
            link1<=0;link2<=0;response_toggle<=0;response_code<=0;
        end else begin
            w1<=wg;w2<=w1;link1<=host_link_fault;link2<=link1;
            if(load_head) begin
                head<=fifo[rp[ASYNC_LG-1:0]];head_valid<=1;
                rp<=rnext;rg<=gray(rnext);
            end else if(consume) head_valid<=0;
            if(consume && tag==E_BEGIN) begin
                response_toggle<=!response_toggle;
                response_code<=loader_begin_status;
            end
        end
    end

    // On a CDC link fault, stop consuming and force original loader through its
    // memory-not-ready fault path; outstanding backend request remains until retires.
    p025_batch_loader #(.FIFO_LG(LOADER_LG)) loader(
        .clk(sys_clk),.rst(sys_reset),.memory_ready(memory_ready&&!blocked),
        .begin_valid(consume&&tag==E_BEGIN),.begin_slot(head[63:48]),.begin_size(head[47:0]),
        .begin_status(loader_begin_status),
        .bridge_valid(consume&&word_event&&!loader_fault),.bridge_addr(head[63:32]),.bridge_data(head[31:0]),
        .host_finish(consume&&(tag==E_FINISH||tag==E_WORDFIN)&&!loader_fault),
        .reset_enter(consume&&tag==E_ENTER),.reset_exit(consume&&tag==E_EXIT),
        .clear_session(consume&&tag==E_CLEAR),
        .mem_req(mem_req),.mem_addr(mem_addr),.mem_data(mem_data),.mem_line(mem_line),.mem_count(mem_count),.mem_retire(mem_retire),
        .verify_req(verify_req),.verify_valid(verify_valid),.verify_ok(verify_ok),
        .setup_done(loader_setup),.game_reset(loader_reset),.fault(loader_fault),.fault_code(loader_fault_code),
        .accepted_bytes(accepted_bytes),.issued_bytes(issued_bytes),.retired_bytes(retired_bytes),.session_expected_bytes(session_expected_bytes),
        .id_session_match,.id_accepted_match,.id_issued_match,.id_retired_match,.fifo_credit(credit),.fifo_high_water(loader_high_water)
    );

    // Return stable levels to APF's direct host clock. Source link fault is local.
    (* async_reg="true" *) logic fault1,fault2,setup1,setup2,running1,running2;
    always_ff @(posedge host_clk) begin
        if(host_reset) begin fault1<=0;fault2<=0;setup1<=0;setup2<=0;running1<=0;running2<=0;end
        else begin
            fault1<=sys_fault;fault2<=fault1;setup1<=sys_setup;setup2<=setup1;
            running1<=!sys_game_reset;running2<=running1;
        end
    end
    assign host_fault=host_link_fault||fault2;
    assign host_setup=setup2&&!host_fault&&!host_reset;
    assign host_running=running2&&!host_fault&&!host_reset;
endmodule
