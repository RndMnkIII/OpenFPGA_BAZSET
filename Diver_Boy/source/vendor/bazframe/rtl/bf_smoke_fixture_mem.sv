// Tiny ORIGINAL synthetic fixture backing store for board smoke tests.
// No ROM preload, external memory pins, vendor IP or game data.
// Addresses are image-relative byte addresses for aligned 32-bit words.
// Mask bit n writes byte [8*n+:8] at addr+n; zero mask is a no-op.
// Every accepted request owns exactly one response on a later edge.
// Writes commit before that response can retire; errors never mutate data.
//
// Cold synchronous reset discards transactions and starts a zero scrub of
// one word per clock. No large array reset tree or read of uninitialized
// RAM; initialized goes high only after the final zero write. Keep reset
// common with attached clients. Warm abort/reload belongs to their drain
// protocol, not this memory reset. This is a fixture, not a game-sized
// memory controller or an external-memory timing benchmark.
module bf_smoke_fixture_mem #(
    parameter integer ADDR_W=4,
    parameter integer BYTES=16
)(
    input wire clk,rst,
    output reg initialized,
    input wire mem_valid,mem_write,
    input wire [ADDR_W-1:0] mem_addr,
    input wire [31:0] mem_wdata,
    input wire [3:0] mem_wmask,
    output wire mem_ready,
    output wire mem_rsp_valid,
    output reg mem_rsp_error,
    output reg [31:0] mem_rsp_rdata,
    input wire mem_rsp_ready
);
    // Clamp declaration size for invalid parameter diagnostics.
    localparam integer WORDS=(BYTES>=4 && BYTES<=256)?BYTES/4:1;
    localparam integer INDEX_W=(WORDS>1)?$clog2(WORDS):1;
    initial if(ADDR_W<2 || ADDR_W>31 || BYTES<4 || BYTES>256 ||
               (BYTES%4)!=0 || 64'(BYTES)>(64'd1<<ADDR_W))
        $fatal(1,"Invalid smoke fixture memory bounds");

    reg [31:0] storage[0:WORDS-1];
    reg [INDEX_W-1:0] scrub_index;
    reg pending;
    wire address_ok=mem_addr[1:0]==2'b00 && mem_addr<=ADDR_W'(BYTES-4);
    wire [INDEX_W-1:0] word_index=INDEX_W'(mem_addr>>2);

    assign mem_ready=!rst && initialized && !pending;
    assign mem_rsp_valid=!rst && pending;
    wire accept_req=mem_valid && mem_ready;
    wire accept_rsp=mem_rsp_valid && mem_rsp_ready;

    integer lane;
    always @(posedge clk) begin
        if(rst) begin
            initialized<=0;
            scrub_index<=0;
            pending<=0;
            mem_rsp_error<=0;
            mem_rsp_rdata<=0;
        end else if(!initialized) begin
            storage[scrub_index]<=32'b0;
            if(scrub_index==INDEX_W'(WORDS-1)) initialized<=1;
            else scrub_index<=scrub_index+1'b1;
        end else if(accept_req) begin
            pending<=1;
            mem_rsp_error<=!address_ok;
            mem_rsp_rdata<=32'b0;
            if(address_ok) begin
                if(mem_write) begin
                    for(lane=0;lane<4;lane=lane+1)
                        if(mem_wmask[lane])
                            storage[word_index][lane*8+:8]<=mem_wdata[lane*8+:8];
                end else mem_rsp_rdata<=storage[word_index];
            end
        end else if(accept_rsp) pending<=0;
    end
endmodule
