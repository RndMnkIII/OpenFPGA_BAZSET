// Original generic Pocket-oriented RAM primitive, no game logic or data.
// One read/write port A and independent read-only port B. Byte-write lanes.
// Port A read+write is read-first. Cross-port concurrent same-address
// read/write is deliberately unspecified: caller must serialize ownership.
// No whole-array reset or initialized assets; valid means an accepted read,
// NOT initialized contents. Caller must load/initialize data first.
module pocket_byte_ram #(
 parameter integer WORDS=13,
 parameter integer BYTES=4,
 parameter integer AW=(WORDS<=1 ? 1 : $clog2(WORDS))
)(
 input  wire a_clk, a_reset_n, a_read,
 input  wire [AW-1:0] a_addr,
 input  wire [BYTES*8-1:0] a_wdata,
 input  wire [BYTES-1:0] a_wmask,
 output wire [BYTES*8-1:0] a_rdata,
 output reg a_valid,
 input  wire b_clk, b_reset_n, b_read,
 input  wire [AW-1:0] b_addr,
 output wire [BYTES*8-1:0] b_rdata,
 output reg b_valid
);
 wire a_range=a_addr<WORDS;
 wire b_range=b_addr<WORDS;
 wire a_accept=a_reset_n && a_read && a_range;
 wire b_accept=b_reset_n && b_read && b_range;
 always @(posedge a_clk)
   a_valid<=a_accept;
 always @(posedge b_clk)
   b_valid<=b_accept;
 genvar lane;
 generate for(lane=0; lane<BYTES; lane=lane+1) begin : byte_lane
   (* ramstyle="M10K" *) reg [7:0] mem [0:WORDS-1];
   reg [7:0] qa,qb;
   always @(posedge a_clk) begin
     if(a_reset_n && a_range && a_wmask[lane])
       mem[a_addr]<=a_wdata[8*lane+:8];
     if(a_accept) qa<=mem[a_addr];
   end
   always @(posedge b_clk)
     if(b_accept) qb<=mem[b_addr];
   assign a_rdata[8*lane+:8]=qa;
   assign b_rdata[8*lane+:8]=qb;
 end endgenerate
endmodule
