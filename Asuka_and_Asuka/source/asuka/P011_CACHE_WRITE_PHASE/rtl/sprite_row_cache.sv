// Four raw words per row. Requests toggle; completions remain high until
// the next request. Only the memory client reset may reset mem_req.
module sprite_row_cache #(parameter ENABLE=1'b1, parameter BURST_ENABLE=1'b0)(
    input clk, reset,
    input flush, // renderer reset / ROM download: invalidate and drain
    input req,
    input [23:1] addr,
    output reg ready,
    output reg [63:0] dout4,
    output reg mem_req,
    output reg [23:1] mem_addr,
    output reg mem_burst,
    input mem_ready,
    input [15:0] mem_dout,
    input [63:0] mem_dout4,
    output reg dbg_req_event,
    output reg dbg_hit_event,
    output reg dbg_miss_event,
    output reg dbg_resp_event,
    output reg dbg_publish_event,
    output reg [23:1] dbg_addr,
    output reg [63:0] dbg_data
);
    localparam [3:0] IDLE=0, LOOKUP=1, SELECT=2, ISSUE=3,
                     WAIT_LOW=4, WAIT_HIGH=5, PUBLISH=6;
    reg [3:0] state;
    reg seen_req, discard;
    reg [23:1] row_addr;
    // Four WORDS per row: index by row number, not by word number.
    wire [7:0] set_addr=row_addr[10:3];
    wire [12:0] row_tag=row_addr[23:11];
    reg [1:0] beat, victim;
    reg [63:0] refill;
    reg [255:0] valid [0:3];
    reg [1:0] replace_way [0:255];
    wire [76:0] bank_q [0:3];
    // Burst refills arrive already assembled on dout4; sequential refills
    // are assembled in refill.  The old write path always stored refill,
    // so burst rows were published to the cache as zero/stale data even
    // though the loader had received the correct four words.
    wire [63:0] publish_row = BURST_ENABLE ? dout4 : refill;
    // Retiming only the M10K write input, not the visible response.
    // The final sequential word/burst is registered on the preceding posedge.
    // Capture on the intervening negedge, then write on the original PUBLISH
    // posedge. No extra cache state, no additional cycle, no timing exception.
    reg [63:0] publish_row_ram;
    always @(negedge clk) publish_row_ram <= publish_row;
    wire store_row=(state==PUBLISH) && !flush && !discard && ENABLE;
    genvar w;
    generate for(w=0;w<4;w=w+1) begin : ways
        // Separate synchronous banks avoid a 1024:1 asynchronous data mux.
        (* ramstyle = "M10K, no_rw_check" *) reg [76:0] ram [0:255];
        reg [76:0] q;
        always @(posedge clk) begin
            q <= ram[set_addr];
            if(store_row && victim==2'(w)) ram[set_addr]<={row_tag,publish_row_ram};
        end
        assign bank_q[w]=q;
    end endgenerate
    reg hit;
    reg [1:0] hit_way, choice;
    reg empty_found;
    integer i;
    always @* begin
        hit=0; hit_way=0; empty_found=0; choice=replace_way[set_addr];
        for(integer j=0;j<4;j=j+1) begin
            if(valid[j][set_addr] && bank_q[j][76:64]==row_tag) begin
                hit=1; hit_way=2'(j);
            end
            if(!valid[j][set_addr] && !empty_found) begin
                choice=2'(j); empty_found=1;
            end
        end
    end
    always @(posedge clk) begin
        if(reset) begin
            seen_req<=0; ready<=0; dout4<=0; mem_req<=0; mem_addr<=0;
            state<=IDLE; discard<=0; row_addr<=0; beat<=0; victim<=0; refill<=0; mem_burst<=0;
            for(i=0;i<4;i=i+1) valid[i]<='0;
            for(i=0;i<256;i=i+1) replace_way[i]<=0;
            dbg_req_event<=0; dbg_hit_event<=0; dbg_miss_event<=0;
            dbg_resp_event<=0; dbg_publish_event<=0; dbg_addr<=0; dbg_data<=0;
        end else begin
            dbg_req_event<=0; dbg_hit_event<=0; dbg_miss_event<=0;
            dbg_resp_event<=0; dbg_publish_event<=0;
            case(state)
                IDLE: if(!flush && req!=seen_req) begin
                    seen_req<=req; ready<=0; row_addr<=addr;
                    discard<=0; beat<=0;
                    dbg_req_event<=1; dbg_addr<=addr;
                    state<=ENABLE ? LOOKUP : ISSUE;
                end
                LOOKUP: state<=SELECT;
                SELECT: if(hit) begin
                    dout4<=bank_q[hit_way][63:0]; ready<=1; state<=IDLE;
                    dbg_hit_event<=1; dbg_data<=bank_q[hit_way][63:0];
                end else begin
                    victim<=choice;
                    valid[choice][set_addr]<=0;
                    // Loader samples rd_burst on the same request edge.
                    // Publish it one state before toggling mem_req.
                    mem_burst<=BURST_ENABLE;
                    dbg_miss_event<=1;
                    state<=ISSUE;
                end
                ISSUE: begin
                    mem_addr<=row_addr+{21'd0,beat};
                    mem_req<=~mem_req;
                    state<=WAIT_LOW;
                end
                // Ready must clear for our request before it can complete.
                WAIT_LOW: if(!mem_ready) state<=WAIT_HIGH;
                WAIT_HIGH: if(mem_ready) begin
                    if(discard || flush) begin state<=IDLE; discard<=0; end
                    else if (BURST_ENABLE) begin
                        dout4<=mem_dout4; state<=PUBLISH;
                        dbg_resp_event<=1; dbg_data<=mem_dout4;
                    end else begin
                        case(beat)
                            0: refill[63:48]<=mem_dout;
                            1: refill[47:32]<=mem_dout;
                            2: refill[31:16]<=mem_dout;
                            3: refill[15:0]<=mem_dout;
                        endcase
                        if(beat==3) state<=PUBLISH;
                        else begin beat<=beat+2'd1; state<=ISSUE; end
                    end
                end
                PUBLISH: begin
                    if (!BURST_ENABLE) dout4<=refill;
                    ready<=1; state<=IDLE;
                    if(ENABLE) begin
                        valid[victim][set_addr]<=1;
                        replace_way[set_addr]<=victim+2'd1;
                    end
                    dbg_publish_event<=1; dbg_data<=publish_row;
                end
                default: state<=IDLE;
            endcase
            // The loader remains alive through a renderer reset/download.
            // Preserve its toggle and drain only an already-issued word.
            if(flush) begin
                ready<=0; seen_req<=req;
                for(i=0;i<4;i=i+1) valid[i]<='0;
                for(i=0;i<256;i=i+1) replace_way[i]<=0;
                if(state==WAIT_LOW || state==WAIT_HIGH) discard<=1;
                else begin
                    state<=IDLE; discard<=0;
                if(state==ISSUE) mem_req<=mem_req;
                    mem_burst<=0;
                end
            end
        end
    end
`ifndef SYNTHESIS
    always @(posedge clk) if(!reset && !flush && state==IDLE && req!=seen_req)
        assert(addr[2:1]==0) else $fatal(1,"unaligned sprite row %h",addr);
`endif
endmodule
