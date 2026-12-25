// Isolated P061 sound ROM byte/word bridge: accepted-address hold and 64-line full tag cache.
// Immutable ROM granules, direct mapped XOR index. Synchronous payload lookup and fill,
// valid bitmap invalidates without clearing payload RAM. Pending invalidation suppresses fill.
// Not staged into P060. One request outstanding, held address not required after acceptance.
module sdram_narrow_bridge #(
 parameter int WORD_BYTES=2
)(
 input logic clk, reset, inval,
 input logic req,
 input logic [25:0] addr,
 output logic valid,
 output logic [8*WORD_BYTES-1:0] data,
 output logic g_req,
 output logic [25:0] g_addr,
 input logic g_valid,
 input logic [63:0] g_data
);
 typedef enum logic [2:0] {B_IDLE,B_LOOK,B_WAIT,B_HIT,B_DRAIN} bstate_t;
 bstate_t bstate;
 function automatic [5:0] hash_tag(input [22:0] t);
  hash_tag = t[5:0] ^ t[10:5] ^ t[15:10] ^ t[20:15];
 endfunction
 // Include all tag bits for equality, including high bits omitted by hash.
 logic [86:0] lines[0:63];
 logic [63:0] line_valid;
 logic [86:0] lookup_payload;
 logic lookup_valid, fill_ok;
 logic [22:0] tag_inflight;
 logic [5:0] index_inflight;
 logic [1:0] word_sel;
 logic byte_sel;
 wire [5:0] lookup_index = hash_tag(addr[25:3]);
 wire do_fill = bstate==B_WAIT && g_valid && fill_ok && !inval;
 always_ff @(posedge clk) begin
  if(bstate==B_IDLE && req && !reset) lookup_payload<=lines[lookup_index];
  if(do_fill && !reset) lines[index_inflight]<={tag_inflight,g_data};
 end
 assign g_addr={tag_inflight,3'b000};
 assign g_req=(bstate==B_WAIT);
 assign valid=(bstate==B_WAIT && g_valid) || (bstate==B_HIT);
 wire [63:0] selected_granule=bstate==B_HIT ? lookup_payload[63:0] : g_data;
 wire [15:0] sel_word=selected_granule[16*word_sel +:16];
 generate
  if(WORD_BYTES==1) assign data=byte_sel ? sel_word[15:8] : sel_word[7:0];
  else assign data=sel_word;
 endgenerate
 always_ff @(posedge clk or posedge reset) begin
  if(reset) begin
   bstate<=B_IDLE;
   line_valid<='0;
   fill_ok<=1'b0;
   lookup_valid<=1'b0;
  end else begin
   if(inval) begin line_valid<='0;fill_ok<=1'b0;end
   else if(do_fill) line_valid[index_inflight]<=1'b1;
   case(bstate)
    B_IDLE: if(req) begin
     word_sel<=addr[2:1];byte_sel<=addr[0];
     tag_inflight<=addr[25:3];index_inflight<=lookup_index;
     lookup_valid<=line_valid[lookup_index];
     fill_ok<=!inval;
     bstate<=B_LOOK;
    end
    B_LOOK: if(lookup_valid && lookup_payload[86:64]==tag_inflight && fill_ok && !inval)
      bstate<=B_HIT;
     else bstate<=B_WAIT;
    B_WAIT: if(g_valid) begin
     if(req) bstate<=B_DRAIN;else bstate<=B_IDLE;
    end
    B_HIT: if(req) bstate<=B_DRAIN;else bstate<=B_IDLE;
    B_DRAIN: if(!req) bstate<=B_IDLE;
    default: bstate<=B_IDLE;
   endcase
  end
 end
endmodule
