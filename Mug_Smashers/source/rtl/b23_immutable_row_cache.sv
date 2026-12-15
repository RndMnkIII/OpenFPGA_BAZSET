// B23 generic immutable row response cache: one exact-tag entry, no RAM primitive.
// No content or address interpretation; caller owns memory lifetime/coherent reset.
// Flush blocks new admission, invalidates line, and suppresses fill by any accepted
// pre-flush miss (even if it responds in the flush cycle). Existing accepted
// transactions still complete exactly once; old data is not cancelled.
// The producer must coordinate writes/reconfiguration with outstanding reads.
// Downstream response may coincide with downstream request acceptance.
// Synchronous reset discards all transactions; reset both ends together.
module b23_immutable_row_cache #(
    parameter integer TAG_W=18
)(
    input logic clk,rst,flush,
    input logic u_req_valid,
    input logic [TAG_W-1:0] u_req_tag,
    output logic u_req_ready,
    output logic u_rsp_valid,
    output logic [63:0] u_rsp_data,
    input logic u_rsp_ready,
    output logic d_req_valid,
    output logic [TAG_W-1:0] d_req_tag,
    input logic d_req_ready,
    input logic d_rsp_valid,
    input logic [63:0] d_rsp_data,
    output logic d_rsp_ready
);
    typedef enum logic [1:0] {IDLE,ISSUE,WAIT_RSP,RESP} state_t;
    state_t state;
    logic valid,fill_allowed;
    logic [TAG_W-1:0] cache_tag;
    logic [63:0] cache_data;
    wire hit=valid&&cache_tag==u_req_tag;
    wire response_accept=d_rsp_valid&&d_rsp_ready;
    assign u_req_ready=state==IDLE&&!flush&&!rst;
    assign u_rsp_valid=state==RESP&&!rst;
    // Cache data also holds the response, including after explicit invalidation.
    assign u_rsp_data=cache_data;
    assign d_req_valid=state==ISSUE&&!rst;
    assign d_req_tag=cache_tag;
    assign d_rsp_ready=!rst&&(state==WAIT_RSP||(state==ISSUE&&d_req_ready));
    always_ff @(posedge clk) begin
        if(rst)begin
            state<=IDLE;valid<=0;fill_allowed<=0;cache_tag<='0;cache_data<='0;
        end else begin
            if(flush)begin valid<=0;fill_allowed<=0;end
            case(state)
                IDLE:if(u_req_valid&&u_req_ready)begin
                    if(hit)state<=RESP;
                    else begin
                        cache_tag<=u_req_tag;valid<=0;fill_allowed<=1;state<=ISSUE;
                    end
                end
                ISSUE:if(d_req_ready)begin
                    if(response_accept)begin
                        state<=RESP;cache_data<=d_rsp_data;valid<=fill_allowed&&!flush;
                    end else state<=WAIT_RSP;
                end
                WAIT_RSP:if(response_accept)begin
                    state<=RESP;cache_data<=d_rsp_data;valid<=fill_allowed&&!flush;
                end
                RESP:if(u_rsp_ready)state<=IDLE;
                default:state<=IDLE;
            endcase
        end
    end
endmodule
