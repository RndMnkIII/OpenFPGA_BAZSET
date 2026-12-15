// B67 generic configurable exact-LRU immutable 64-bit response cache.
// True LRU: age 0 is most recently used, age WAYS-1 least recently used.
// Invalid ways are selected first. Tags/data are opaque to the cache.
// One accepted request at a time; misses drain through explicit flush.
// Flush blocks admission, invalidates all ways and suppresses a pre-flush fill.
// Accepted responses still complete exactly once (even if flushed); callers
// coordinate backing-data change with outstanding reads. Coordinated reset
// discards in-flight work. A response may coincide with downstream admission.
module b28_immutable_row_cache4 #(
    parameter integer TAG_W=18,
    parameter integer WAYS=5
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
    localparam integer WAY_W=$clog2(WAYS);
    logic [WAYS-1:0] valid;
    logic [TAG_W-1:0] tags[0:WAYS-1];
    logic [63:0] rows[0:WAYS-1];
    logic [WAY_W-1:0] age[0:WAYS-1];
    logic [WAY_W-1:0] selected,hit_way,victim;
    logic hit,fill_allowed;
    always_comb begin
        hit=0;hit_way=0;victim=0;
        for(integer i=0;i<WAYS;i=i+1)begin
            if(valid[i]&&tags[i]==u_req_tag)begin hit=1;hit_way=WAY_W'(i);end
            if(age[i]==WAY_W'(WAYS-1))victim=WAY_W'(i);
        end
        // Prefer lowest-numbered invalid way if any exists.
        for(integer i=WAYS-1;i>=0;i=i-1)
            if(!valid[i])victim=WAY_W'(i);
    end
    assign u_req_ready=state==IDLE&&!flush&&!rst;
    assign u_rsp_valid=state==RESP&&!rst;
    // No way can be modified by another request while RESP is held.
    assign u_rsp_data=rows[selected];
    assign d_req_valid=state==ISSUE&&!rst;
    assign d_req_tag=tags[selected];
    assign d_rsp_ready=!rst&&(state==WAIT_RSP||(state==ISSUE&&d_req_ready));
    wire response_accept=d_rsp_valid&&d_rsp_ready;
    wire fill=response_accept&&fill_allowed&&!flush;
    wire hit_accept=u_req_valid&&u_req_ready&&hit;
    wire touch=hit_accept||fill;
    wire [WAY_W-1:0] touch_way=hit_accept?hit_way:selected;
    always_ff @(posedge clk)begin
        if(rst)begin
            state<=IDLE;valid<=0;fill_allowed<=0;selected<=0;
            for(integer i=0;i<WAYS;i=i+1)begin
                age[i]<=WAY_W'(i);tags[i]<='0;rows[i]<=0;
            end
        end else begin
            if(flush)begin valid<=0;fill_allowed<=0;end
            // Exact recency permutation update; a touched way moves to MRU,
            // and all strictly newer ways shift one age toward LRU.
            if(touch)for(integer i=0;i<WAYS;i=i+1)begin
                if(WAY_W'(i)==touch_way)age[i]<=0;
                else if(age[i]<age[touch_way])age[i]<=age[i]+1'b1;
            end
            if(response_accept)begin
                rows[selected]<=d_rsp_data;
                valid[selected]<=fill;
            end
            case(state)
                IDLE:if(u_req_valid&&u_req_ready)begin
                    if(hit)begin selected<=hit_way;state<=RESP;end
                    else begin
                        selected<=victim;tags[victim]<=u_req_tag;
                        valid[victim]<=0;fill_allowed<=1;state<=ISSUE;
                    end
                end
                ISSUE:if(d_req_ready)begin
                    if(response_accept)state<=RESP;
                    else state<=WAIT_RSP;
                end
                WAIT_RSP:if(response_accept)state<=RESP;
                RESP:if(u_rsp_ready)state<=IDLE;
                default:state<=IDLE;
            endcase
        end
    end
    initial if(WAYS<4||WAYS>8)$fatal(1,"supported WAYS 4 through 8");
endmodule
